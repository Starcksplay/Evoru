import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:saber/data/evoru_build_config.dart';
import 'package:saber/data/tools/_tool.dart';
import 'package:saber/data/tools/eraser.dart';
import 'package:saber/data/tools/pen.dart';
import 'package:saber/data/tools/select.dart';

class StylusKeyEvent {
  const new({
    required this.keyCode,
    required this.action,
    this.repeatCount = 0,
    this.eventTime = 0,
  });

  final int keyCode;
  final String action; // 'down' or 'up'
  final int repeatCount;
  final int eventTime;

  bool get isDown => action == 'down';
  bool get isUp => action == 'up';
}

/// Platform bridge for Lenovo Tab Pen Plus Bluetooth key events (keyCodes 600–604).
class StylusButtonService {
  new _();

  static final instance = StylusButtonService._();
  static const _channel = MethodChannel(
    'com.starcksplay.evoru/stylus_button',
  );

  void Function(StylusKeyEvent event)? _listener;

  Future<void> attach(void Function(StylusKeyEvent event) listener) async {
    _listener = listener;
    if (!kIsWeb && Platform.isAndroid) {
      _channel.setMethodCallHandler(_handleMethodCall);
      try {
        await _channel.invokeMethod<bool>('setActive', {'active': true});
      } on MissingPluginException {
        // Ignore in VM tests or non-Android hosts
      }
    }
  }

  Future<void> detach([void Function(StylusKeyEvent event)? listener]) async {
    // If a specific listener is passed, ignore stale detaches from a previous
    // route whose dispose() ran after a new route already attached.
    if (listener != null && _listener != listener) return;
    _listener = null;
    if (!kIsWeb && Platform.isAndroid) {
      _channel.setMethodCallHandler(null);
      try {
        await _channel.invokeMethod<bool>('setActive', {'active': false});
      } on MissingPluginException {
        // Ignore in VM tests or non-Android hosts
      }
    }
  }

  Future<dynamic> _handleMethodCall(MethodCall call) async {
    if (call.method != 'onStylusKeyEvent') return null;
    final args = call.arguments;
    if (args is! Map) return null;
    final keyCode = args['keyCode'] as int?;
    final action = args['action'] as String?;
    if (keyCode == null || action == null) return null;
    final event = StylusKeyEvent(
      keyCode: keyCode,
      action: action,
      repeatCount: (args['repeatCount'] as int?) ?? 0,
      eventTime: (args['eventTime'] as int?) ?? 0,
    );
    _listener?.call(event);
    return null;
  }
}

/// Pure state machine for Lenovo Tab Pen Plus Bluetooth button events (600–604).
///
/// - `604` (button held while touching screen) and `603` (long press):
///   Temporary hold-to-erase. Supports both:
///   - Case A (`down` followed by `up`): keeps Eraser while held; on `up`, restores
///     previous tool immediately, or waits for [onStrokeEnded] if currently erasing.
///   - Case B (Lenovo quirk: `up` arrives without prior `down`): activates temporary
///     Eraser and restores previous tool as soon as the current erase stroke ends,
///     or after [upOnlyTimeout] (~1200 ms) if the user never touched the screen.
/// - `601` (double click): toggles Lasso ([Select]) and restores previous pen/tool.
/// - `600` (single click): no-op by default to avoid accidental triggers.
class LenovoStylusButtonController {
  new({
    required this.getCurrentTool,
    required this.setCurrentTool,
    required this.isActivelyDrawing,
    Tool Function()? createEraser,
    Tool Function()? getLassoTool,
    Tool Function()? getFallbackPen,
    this.upOnlyTimeout = const Duration(milliseconds: 1200),
    this.onBeforeActivateTempEraser,
  }) : _createEraser = createEraser ?? (() => Eraser()),
       _getLassoTool = getLassoTool ?? (() => Select.currentSelect),
       _getFallbackPen = getFallbackPen ?? (() => Pen.currentPen);

  static final log = Logger('LenovoStylusButtonController');

  final Tool Function() getCurrentTool;
  final void Function(Tool tool) setCurrentTool;
  final bool Function() isActivelyDrawing;
  final Tool Function() _createEraser;
  final Tool Function() _getLassoTool;
  final Tool Function() _getFallbackPen;
  final Duration upOnlyTimeout;
  final VoidCallback? onBeforeActivateTempEraser;

  Tool? _toolBeforeStylusEraser;
  Tool? _toolBeforeLassoToggle;
  final _heldEraserKeyCodes = <int>{};
  var _pendingRestoreAfterStroke = false;
  var _seenDown601 = false;
  Timer? _upOnlyRestoreTimer;

  @visibleForTesting
  Tool? get toolBeforeStylusEraser => _toolBeforeStylusEraser;

  @visibleForTesting
  bool get isTempEraserActive => _toolBeforeStylusEraser != null;

  void handleKeyEvent(StylusKeyEvent event) {
    if (kEvoruBetaBuild) {
      log.info(
        'StylusKey: code=${event.keyCode} action=${event.action} repeat=${event.repeatCount}',
      );
    }

    switch (event.keyCode) {
      case 600:
        // Single click: no action by default to avoid accidental triggers.
        return;
      case 601:
        _handleDoubleClick(event);
        return;
      case 603:
      case 604:
        _handleHoldToErase(event);
        return;
      default:
        return;
    }
  }

  void _handleDoubleClick(StylusKeyEvent event) {
    if (event.isDown) {
      if (event.repeatCount > 0) return;
      _seenDown601 = true;
      _toggleLasso();
    } else if (event.isUp) {
      if (_seenDown601) {
        _seenDown601 = false;
      } else {
        // Lenovo up-only quirk for double click
        _toggleLasso();
      }
    }
  }

  void _toggleLasso() {
    final savedBeforeEraser = _toolBeforeStylusEraser;
    _cancelTempEraserState();
    final current = getCurrentTool();
    if (current is Select) {
      final prev = _toolBeforeLassoToggle ?? _getFallbackPen();
      _toolBeforeLassoToggle = null;
      setCurrentTool(prev);
    } else {
      _toolBeforeLassoToggle =
          current is Eraser ? (savedBeforeEraser ?? _getFallbackPen()) : current;
      setCurrentTool(_getLassoTool());
    }
  }

  void _handleHoldToErase(StylusKeyEvent event) {
    if (event.isDown) {
      _upOnlyRestoreTimer?.cancel();
      _upOnlyRestoreTimer = null;
      _heldEraserKeyCodes.add(event.keyCode);
      _pendingRestoreAfterStroke = false;
      _activateTempEraser();
    } else if (event.isUp) {
      final hadDown = _heldEraserKeyCodes.remove(event.keyCode);
      if (hadDown) {
        // Case A: matching down -> up
        if (_heldEraserKeyCodes.isNotEmpty) return;
        if (isActivelyDrawing()) {
          _pendingRestoreAfterStroke = true;
        } else {
          _restoreFromTempEraser();
        }
      } else {
        // Case B: Lenovo quirk (up arrives without prior down)
        _activateTempEraser();
        _pendingRestoreAfterStroke = true;
        _upOnlyRestoreTimer?.cancel();
        _upOnlyRestoreTimer = Timer(upOnlyTimeout, () {
          _upOnlyRestoreTimer = null;
          if (!isActivelyDrawing() && _heldEraserKeyCodes.isEmpty) {
            _pendingRestoreAfterStroke = false;
            _restoreFromTempEraser();
          }
        });
      }
    }
  }

  void _activateTempEraser() {
    onBeforeActivateTempEraser?.call();
    final current = getCurrentTool();
    if (current is! Eraser) {
      _toolBeforeStylusEraser ??= current;
      setCurrentTool(_createEraser());
    }
  }

  void _restoreFromTempEraser() {
    _upOnlyRestoreTimer?.cancel();
    _upOnlyRestoreTimer = null;
    final prev = _toolBeforeStylusEraser;
    _toolBeforeStylusEraser = null;
    if (prev != null && getCurrentTool() is Eraser) {
      setCurrentTool(prev);
    }
  }

  void _cancelTempEraserState() {
    _upOnlyRestoreTimer?.cancel();
    _upOnlyRestoreTimer = null;
    _heldEraserKeyCodes.clear();
    _pendingRestoreAfterStroke = false;
    _toolBeforeStylusEraser = null;
  }

  /// Call when the user starts drawing/erasing a stroke on the canvas.
  void onStrokeStarted() {
    // If we were waiting for a touch in Case B (up-only), cancel the idle timer
    // so we don't restore mid-stroke; onStrokeEnded() will restore cleanly.
    if (_upOnlyRestoreTimer != null) {
      _upOnlyRestoreTimer?.cancel();
      _upOnlyRestoreTimer = null;
    }
  }

  /// Call when the user lifts the stylus / finishes the current stroke.
  void onStrokeEnded() {
    if (_pendingRestoreAfterStroke && _heldEraserKeyCodes.isEmpty) {
      _pendingRestoreAfterStroke = false;
      _restoreFromTempEraser();
    }
  }

  void dispose() {
    _upOnlyRestoreTimer?.cancel();
    _upOnlyRestoreTimer = null;
  }
}
