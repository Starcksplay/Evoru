import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'dart:ui';

import 'package:defer_pointer/defer_pointer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:keybinder/keybinder.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/canvas_image.dart';
import 'package:saber/components/canvas/finger_tap_drag_lasso.dart';
import 'package:saber/components/canvas/hud/canvas_hud.dart';
import 'package:saber/components/canvas/inner_canvas.dart';
import 'package:saber/components/canvas/interactive_canvas.dart';
import 'package:saber/components/canvas/palm_rejection.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/extensions/change_notifier_extensions.dart';
import 'package:saber/data/extensions/matrix4_extensions.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/pages/editor/editor.dart';
import 'package:vector_math/vector_math_64.dart';

class CanvasGestureDetector extends StatefulWidget {
  new({
    super.key,
    required this.filePath,
    required this.isDrawGesture,
    this.onInteractionEnd,
    required this.onDrawStart,
    required this.onDrawUpdate,
    required this.onDrawEnd,
    this.onDrawCancel,
    this.onQuickTap,
    this.onStylusTap,
    this.fingerLassoAllowed,
    this.fingerLassoBlockedAt,
    this.imageInteractionAt,
    this.onFingerLassoStart,
    this.onFingerLassoUpdate,
    this.onFingerLassoEnd,
    this.onFingerLassoCancel,
    required this.updatePointerData,
    required this.onHovering,
    this.onHoverPosition,
    required this.onHoveringEnd,
    required this.onStylusButtonChanged,
    required this.undo,
    required this.redo,
    required this.pages,
    required this.initialPageIndex,
    this.initialScrollY,
    required this.pageBuilder,
    required this.placeholderPageBuilder,
    required this.isTextEditing,
    TransformationController? transformationController,
  }) : _ownsTransformationController = transformationController == null,
       _transformationController =
           transformationController ?? TransformationController();

  final String filePath;

  final bool Function(ScaleStartDetails scaleDetails) isDrawGesture;
  final ValueChanged<ScaleEndDetails>? onInteractionEnd;
  final ValueChanged<ScaleStartDetails> onDrawStart;
  final ValueChanged<ScaleUpdateDetails> onDrawUpdate;
  final ValueChanged<ScaleEndDetails> onDrawEnd;
  final VoidCallback? onDrawCancel;
  final ValueChanged<Offset>? onQuickTap;
  final ValueChanged<Offset>? onStylusTap;

  /// Extra gate for tap+drag finger lasso, on top of the user pref.
  /// The editor disables it while finger drawing is on or while the
  /// eraser/recolor pen is active: a finger scribble must draw/erase,
  /// never turn into a temporary lasso that steals the tool.
  final bool Function()? fingerLassoAllowed;

  /// Position gate (global coords): true when the finger lands on
  /// an editable shape body/handle, so tap+drag lasso must not
  /// steal the touch. Empty cell interiors return false.
  final bool Function(Offset globalPos)? fingerLassoBlockedAt;

  /// Position gate (global coords): true when a single pointer lands on an
  /// active/interactive [CanvasImage] (or its handles/lock chip), locking
  /// page pan so dragging a photo never scrolls the canvas.
  final bool Function(Offset globalPos)? imageInteractionAt;
  final void Function(Offset startGlobalPos, Offset currentGlobalPos)?
      onFingerLassoStart;
  final ValueChanged<Offset>? onFingerLassoUpdate;
  final ValueChanged<Offset>? onFingerLassoEnd;
  final VoidCallback? onFingerLassoCancel;

  /// Called when the pressure of the stylus changes.
  /// The [pressure] value is normalized into a range of 0 to 1.
  final void Function(PointerDeviceKind kind, double? pressure)
  updatePointerData;
  final VoidCallback onHovering;
  final ValueChanged<Offset>? onHoverPosition;
  final VoidCallback onHoveringEnd;
  final ValueChanged<bool> onStylusButtonChanged;

  final VoidCallback undo;
  final VoidCallback redo;

  final List<EditorPage> pages;
  final int? initialPageIndex;
  final double? initialScrollY;
  final Widget Function(BuildContext context, int pageIndex) pageBuilder;
  final Widget Function(BuildContext context, int pageIndex)
  placeholderPageBuilder;

  final bool Function() isTextEditing;

  final bool _ownsTransformationController;
  final TransformationController _transformationController;

  @override
  State<CanvasGestureDetector> createState() => CanvasGestureDetectorState();

  static const kMinScale = 0.3;
  static const kMaxScale = 10.0;

  static double getTopOfPage({
    required int pageIndex,
    required List<EditorPage> pages,
    required double screenWidth,
  }) {
    if (pageIndex <= 0) return 0;

    double top = 0;

    for (int i = 0; i < pageIndex && i < pages.length; i++) {
      final pageSize = pages[i].size;

      /// Since we use a FittedBox, the actual width of the page
      /// is the minimum of the page width and the screen width.
      final pageWidthFitted = min(pageSize.width, screenWidth);

      top += 16;
      top += pageSize.height * (pageWidthFitted / pageSize.width);
    }

    return top;
  }

  static void scrollToPage({
    required int pageIndex,
    required List<EditorPage> pages,
    required double screenWidth,
    required TransformationController transformationController,
  }) {
    final topOfPage = -CanvasGestureDetector.getTopOfPage(
      pageIndex: pageIndex,
      pages: pages,
      screenWidth: screenWidth,
    );
    transformationController.value = Matrix4.translationValues(
      0,
      // Slight upwards offset so that the page is not flush with the top of the screen
      topOfPage + 50,
      0,
    );
  }

  static int getPageIndex({
    required double scrollY,
    required List<EditorPage> pages,
    required double screenWidth,
  }) {
    if (scrollY <= 0) return 0;

    double top = 0;

    for (int i = 0; i < pages.length; i++) {
      final pageSize = pages[i].size;

      /// Since we use a FittedBox, the actual width of the page
      /// is the minimum of the page width and the screen width.
      final pageWidthFitted = min(pageSize.width, screenWidth);

      top += 16;
      top += pageSize.height * (pageWidthFitted / pageSize.width);

      if (top > scrollY) return i;
    }

    return pages.length - 1;
  }
}

class CanvasGestureDetectorState extends State<CanvasGestureDetector> {
  late var containerBounds = const BoxConstraints();

  /// If zooming is locked, this is the zoom level.
  /// Otherwise, this is null.
  late double? zoomLockedValue = stows.lastZoomLock.value
      ? widget._transformationController.value.approxScale
      : null;

  /// Whether single-finger panning is locked.
  /// Two-finger panning is always enabled.
  late bool singleFingerPanLock = stows.lastSingleFingerPanLock.value;

  /// Whether panning is locked to being horizontal or vertical.
  /// Otherwise, panning can be done in any (i.e. diagonal) direction.
  late bool axisAlignedPanLock = stows.lastAxisAlignedPanLock.value;

  void zoomIn() => widget._transformationController.value =
      setZoom(
        scaleDelta: 0.1,
        transformation: widget._transformationController.value,
        containerBounds: containerBounds,
      ) ??
      widget._transformationController.value;
  void zoomOut() => widget._transformationController.value =
      setZoom(
        scaleDelta: -0.1,
        transformation: widget._transformationController.value,
        containerBounds: containerBounds,
      ) ??
      widget._transformationController.value;
  @visibleForTesting
  static Matrix4? setZoom({
    required double scaleDelta,
    required Matrix4 transformation,
    required BoxConstraints containerBounds,
  }) {
    final oldScale = transformation.approxScale;
    final newScale = oldScale + scaleDelta;

    if (newScale < CanvasGestureDetector.kMinScale) return null;
    if (newScale > CanvasGestureDetector.kMaxScale) return null;

    final center = Vector3(
      containerBounds.maxWidth / 2,
      containerBounds.maxHeight / 2,
      0,
    );
    final translation =
        (transformation.getTranslation() - center) * (newScale / oldScale) +
        center;

    return Matrix4.translation(translation)
      ..scaleByDouble(newScale, newScale, newScale, 1);
  }

  final Map<AxisDirection, Timer> _arrowKeyPanTimers = {};
  void arrowKeyPan(AxisDirection direction, bool pressed) {
    _arrowKeyPanTimers.remove(direction)?.cancel();
    if (!pressed) return;

    // arrow keys are used to navigate around text
    if (widget.isTextEditing()) return;

    _arrowKeyPanNow(direction);

    // Wait for 200ms, then pan every 100ms
    const ms100 = Duration(milliseconds: 100);
    const ms200 = Duration(milliseconds: 200);
    _arrowKeyPanTimers[direction] = Timer(ms200, () {
      _arrowKeyPanTimers[direction] = Timer.periodic(ms100, (_) {
        _arrowKeyPanNow(direction);
      });
    });
  }

  void _arrowKeyPanNow(AxisDirection direction) {
    final transformation = widget._transformationController.value;
    const panAmount = 50.0;

    transformation.leftTranslateByDouble(
      switch (direction) {
        .left => panAmount,
        .right => -panAmount,
        .up => 0.0,
        .down => 0.0,
      },
      switch (direction) {
        .left => 0.0,
        .right => 0.0,
        .up => panAmount,
        .down => -panAmount,
      },
      0,
      1,
    );
    widget._transformationController.notifyListenersPlease();
  }

  var _setupKeybindings = false;
  late Keybinding _ctrlPlus, _ctrlEquals, _ctrlMinus;
  late Keybinding _leftKey, _rightKey, _upKey, _downKey;
  void _assignKeybindings() {
    _ctrlPlus = Keybinding([
      KeyCode.ctrl,
      KeyCode.from(LogicalKeyboardKey.add),
    ], inclusive: true);
    _ctrlEquals = Keybinding([
      KeyCode.ctrl,
      KeyCode.from(LogicalKeyboardKey.equal),
    ], inclusive: true);
    _ctrlMinus = Keybinding([
      KeyCode.ctrl,
      KeyCode.from(LogicalKeyboardKey.minus),
    ], inclusive: true);
    Keybinder.bind(_ctrlPlus, zoomIn);
    Keybinder.bind(_ctrlEquals, zoomIn);
    Keybinder.bind(_ctrlMinus, zoomOut);

    _leftKey = Keybinding([
      KeyCode.from(LogicalKeyboardKey.arrowLeft),
    ], inclusive: true);
    _rightKey = Keybinding([
      KeyCode.from(LogicalKeyboardKey.arrowRight),
    ], inclusive: true);
    _upKey = Keybinding([
      KeyCode.from(LogicalKeyboardKey.arrowUp),
    ], inclusive: true);
    _downKey = Keybinding([
      KeyCode.from(LogicalKeyboardKey.arrowDown),
    ], inclusive: true);
    Keybinder.bind(_leftKey, (bool pressed) => arrowKeyPan(.left, pressed));
    Keybinder.bind(_rightKey, (bool pressed) => arrowKeyPan(.right, pressed));
    Keybinder.bind(_upKey, (bool pressed) => arrowKeyPan(.up, pressed));
    Keybinder.bind(_downKey, (bool pressed) => arrowKeyPan(.down, pressed));

    _setupKeybindings = true;
  }

  void _removeKeybindings() {
    if (!_setupKeybindings) return;
    _setupKeybindings = false;

    Keybinder.remove(_ctrlPlus);
    Keybinder.remove(_ctrlEquals);
    Keybinder.remove(_ctrlMinus);

    Keybinder.remove(_leftKey);
    Keybinder.remove(_rightKey);
    Keybinder.remove(_upKey);
    Keybinder.remove(_downKey);
    _arrowKeyPanTimers.forEach((_, timer) => timer.cancel());
    _arrowKeyPanTimers.clear();
  }

  var _didInitTransform = false;
  var _imagePointerLock = false;
  int? _imagePointerId;

  void _onCanvasImageInteractingChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    widget._transformationController.addListener(onTransformChanged);
    CanvasImage.isInteractingNotifier.addListener(
      _onCanvasImageInteractingChanged,
    );
    _assignKeybindings();
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitTransform) {
      _didInitTransform = true;
      setInitialTransform();
    }
  }

  /// When the widget is created, we still have an empty coreInfo.
  /// Wait for note to be loaded before setting the initial transform.
  @override
  void didUpdateWidget(CanvasGestureDetector oldWidget) {
    if (oldWidget.initialPageIndex != widget.initialPageIndex ||
        oldWidget.initialScrollY != widget.initialScrollY ||
        oldWidget.filePath != widget.filePath) {
      setInitialTransform();
    }
    super.didUpdateWidget(oldWidget);
  }

  /// Sets the initial transform so that we're scrolled to the correct page.
  /// Has no effect if note hasn't yet loaded or if the user has already scrolled.
  void setInitialTransform() {
    // wait for note to be loaded
    if (widget.filePath.isEmpty) return;

    // don't override user's scroll
    if (!widget._transformationController.value.isIdentity()) return;

    final transformCacheItem = CanvasTransformCache.get(widget.filePath);

    if (transformCacheItem != null) {
      // if we're opening the same note, restore the last transform
      widget._transformationController.value = transformCacheItem.transform;
      if (zoomLockedValue != null) {
        zoomLockedValue = transformCacheItem.transform.approxScale;
      }
    } else if (widget.initialScrollY != null &&
        widget.initialScrollY! < 0 &&
        widget.pages.isNotEmpty) {
      final screenWidth = MediaQuery.sizeOf(context).width;
      final totalHeight = CanvasGestureDetector.getTopOfPage(
        pageIndex: widget.pages.length,
        pages: widget.pages,
        screenWidth: screenWidth,
      );
      final clampedY = widget.initialScrollY!.clamp(-totalHeight, 0.0);
      widget._transformationController.value = Matrix4.translationValues(
        0,
        clampedY,
        0,
      );
    } else if (widget.initialPageIndex != null) {
      // if we're opening a different note, scroll to the last recorded page
      CanvasGestureDetector.scrollToPage(
        pageIndex: widget.initialPageIndex!,
        pages: widget.pages,
        screenWidth: MediaQuery.sizeOf(context).width,
        transformationController: widget._transformationController,
      );
    }
  }

  Timer? _snapZoomTimer;

  /// Corrects the transform if it's out of bounds.
  /// If the scale is less than 1, centers the pages horizontally.
  /// Otherwise, prevents the user from scrolling past the edges.
  void onTransformChanged() {
    final scale = widget._transformationController.value.approxScale;
    final translation = widget._transformationController.value.getTranslation();

    double adjustmentX = 0;
    double adjustmentY = 0;

    // snap to 1.0x zoom
    _snapZoomTimer?.cancel();
    final diffFrom1 = (scale - 1).abs();
    // allow 0.001 leeway for floating point error
    if (diffFrom1 < 0.05 && diffFrom1 > 0.001)
      _snapZoomTimer = Timer(const Duration(milliseconds: 200), resetZoom);

    if (!containerBounds.hasBoundedWidth || containerBounds.maxWidth <= 0) {
      return;
    }

    if (scale < 1) {
      // horizontally center pages if zoomed out
      final center = containerBounds.maxWidth * (1 - scale) / 2;
      adjustmentX = center - translation.x;
    } else {
      // if zoomed in, don't allow scrolling past the edges
      late final minX = containerBounds.maxWidth * (1 - scale);
      if (translation.x > 0) {
        adjustmentX = -translation.x;
      } else if (translation.x < minX) {
        adjustmentX = minX - translation.x;
      }

      if (translation.y > 0) {
        adjustmentY = -translation.y;
      }
    }

    if (adjustmentX.abs() > 0.1 || adjustmentY.abs() > 0.1) {
      widget._transformationController.value.leftTranslateByDouble(
        adjustmentX,
        adjustmentY,
        0,
        1,
      );
    }
  }

  /// Resets the zoom level to 1.0x
  void resetZoom() {
    final transformation = widget._transformationController.value;
    final scale = transformation.approxScale;
    if (scale == 1) return;

    widget._transformationController.value =
        setZoom(
          scaleDelta: 1 - scale,
          transformation: transformation,
          containerBounds: containerBounds,
        ) ??
        transformation;
  }

  int? _pointerDownId;
  Offset? _pointerDownPos;
  var _pointerDownTimeMs = 0;
  var _pointerExceededTapSlop = false;

  // Separate tracking for stylus so resting palm/touch events never clobber taps
  int? _stylusDownPointerId;
  Offset? _stylusDownPos;
  var _stylusDownTimeMs = 0;
  double _stylusMaxMoveDist = 0;
  var _stylusDrawStarted = false;

  // 1-finger Tap + Drag -> Instant Lasso detector
  final _fingerLassoDetector = FingerTapDragLassoDetector();
  var _fingerLassoActive = false;
  bool get isFingerLassoActive => _fingerLassoActive;
  Matrix4? _preSecondTapTransform;

  bool get _fingerLassoEnabled =>
      stows.evoruFingerTapDragLassoEnabled.value &&
      (widget.fingerLassoAllowed?.call() ??
          !stows.editorFingerDrawing.value);

  /// Hard reset used on tool switches: the active flag can never stay
  /// stuck on (which would disable pan and every draw gesture).
  void resetFingerLasso() {
    _fingerLassoDetector.reset();
    _preSecondTapTransform = null;
    _imagePointerId = null;
    final needsSetState = _fingerLassoActive || _imagePointerLock;
    if (needsSetState) {
      if (mounted) {
        setState(() {
          _fingerLassoActive = false;
          _imagePointerLock = false;
        });
      } else {
        _fingerLassoActive = false;
        _imagePointerLock = false;
      }
    }
  }

  void _handleFingerLassoAction(FingerLassoAction action) {
    try {
      _handleFingerLassoActionImpl(action);
    } catch (_) {
      // Never let a lasso callback wedge pan/draw for later gestures.
      final wasActive = _fingerLassoActive;
      resetFingerLasso();
      if (wasActive) {
        try {
          widget.onFingerLassoCancel?.call();
        } catch (_) {}
      }
    }
  }

  void _handleFingerLassoActionImpl(FingerLassoAction action) {
    switch (action.type) {
      case FingerLassoActionType.none:
        return;
      case FingerLassoActionType.start:
        if (_preSecondTapTransform != null) {
          widget._transformationController.value = _preSecondTapTransform!;
          _preSecondTapTransform = null;
        }
        if (!_fingerLassoActive) {
          setState(() => _fingerLassoActive = true);
        }
        widget.onFingerLassoStart?.call(
          action.startPosition!,
          action.currentPosition!,
        );
      case FingerLassoActionType.update:
        widget.onFingerLassoUpdate?.call(action.currentPosition!);
      case FingerLassoActionType.end:
        if (_fingerLassoActive) {
          setState(() => _fingerLassoActive = false);
        }
        _preSecondTapTransform = null;
        widget.onFingerLassoEnd?.call(action.currentPosition!);
      case FingerLassoActionType.cancel:
        if (_fingerLassoActive) {
          setState(() => _fingerLassoActive = false);
        }
        _preSecondTapTransform = null;
        widget.onFingerLassoCancel?.call();
    }
  }

  final Set<int> _ignoredTouchPointers = {};
  var _touchCount = 0;
  int? _palmSnapshotPointer;
  var _palmSnapshotMs = 0;
  Matrix4? _palmSnapshot;

  /// Palm touched down before the stylus: undo accidental scroll/zoom.
  void _rollbackPalmPan() {
    final snap = _palmSnapshot;
    if (snap != null &&
        _palmSnapshotPointer != null &&
        _touchCount == 1 &&
        DateTime.now().millisecondsSinceEpoch - _palmSnapshotMs <=
            StylusPalmGuard.palmFirstWindowMs) {
      widget._transformationController.value = snap;
    }
    _palmSnapshot = null;
    _palmSnapshotPointer = null;
  }

  void _touchEnded(PointerEvent event) {
    if (event.kind != PointerDeviceKind.touch) return;
    if (_touchCount > 0) _touchCount--;
    if (event.pointer == _palmSnapshotPointer) {
      _palmSnapshot = null;
      _palmSnapshotPointer = null;
    }
  }

  void _listenerPointerEvent(PointerEvent event) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final isStylus =
        event.kind == PointerDeviceKind.stylus ||
        event.kind == PointerDeviceKind.invertedStylus;
    final fingerLassoEnabled = _fingerLassoEnabled;

    if (event is PointerDownEvent) {
      if (isStylus) {
        StylusPalmGuard.stylusDown(event.pointer);
        _rollbackPalmPan();
      } else if (event.kind == PointerDeviceKind.touch) {
        if (StylusPalmGuard.stylusBusy ||
            PalmRejection.isHugePalm(event)) {
          _ignoredTouchPointers.add(event.pointer);
        } else if (_palmSnapshotPointer == null && _touchCount == 0) {
          _palmSnapshotPointer = event.pointer;
          _palmSnapshotMs = nowMs;
          _palmSnapshot = widget._transformationController.value.clone();
        } else {
          _palmSnapshotPointer = null;
          _palmSnapshot = null;
        }
        _touchCount++;
      }
      if (_touchCount <= 1 &&
          (widget.imageInteractionAt?.call(event.position) ?? false)) {
        _imagePointerId = event.pointer;
        if (!_imagePointerLock) {
          if (mounted) {
            setState(() => _imagePointerLock = true);
          } else {
            _imagePointerLock = true;
          }
        }
      } else if (_touchCount >= 2 && _imagePointerLock) {
        _imagePointerId = null;
        if (mounted) {
          setState(() => _imagePointerLock = false);
        } else {
          _imagePointerLock = false;
        }
      }
      {
        final action = _fingerLassoDetector.onPointerDown(
          pointerId: event.pointer,
          kind: event.kind,
          position: event.position,
          timestampMs: nowMs,
          screenSize: MediaQuery.sizeOf(context),
          enabled: fingerLassoEnabled &&
              !(event.kind == PointerDeviceKind.touch &&
                  (widget.fingerLassoBlockedAt?.call(event.position) ??
                      false)),
          isTextEditing: widget.isTextEditing(),
        );
        if (_fingerLassoDetector.isAwaitingSecondDrag) {
          _preSecondTapTransform =
              widget._transformationController.value.clone();
        }
        _handleFingerLassoAction(action);
      }
      if (isStylus) {
        _stylusDownPointerId = event.pointer;
        _stylusDownPos = event.position;
        _stylusDownTimeMs = nowMs;
        _stylusMaxMoveDist = 0;
        _stylusDrawStarted = false;
      } else if (_touchCount <= 1) {
        _pointerDownId = event.pointer;
        _pointerDownPos = event.position;
        _pointerDownTimeMs = nowMs;
        _pointerExceededTapSlop = false;
      } else {
        // Multi-touch: cancel single-finger quick tap tracking
        _pointerDownId = null;
        _pointerDownPos = null;
        _pointerExceededTapSlop = true;
      }
    } else if (event is PointerMoveEvent) {
      if (isStylus) {
        StylusPalmGuard.stylusMove();
      }
      {
        final action = _fingerLassoDetector.onPointerMove(
          pointerId: event.pointer,
          kind: event.kind,
          position: event.position,
          timestampMs: nowMs,
          enabled: fingerLassoEnabled,
          isTextEditing: widget.isTextEditing(),
        );
        _handleFingerLassoAction(action);
      }
      if (isStylus && event.pointer == _stylusDownPointerId && _stylusDownPos != null) {
        final dist = (event.position - _stylusDownPos!).distance;
        if (dist > _stylusMaxMoveDist) _stylusMaxMoveDist = dist;
      } else if (!isStylus &&
          event.pointer == _pointerDownId &&
          _pointerDownPos != null) {
        if ((event.position - _pointerDownPos!).distance > 18.0) {
          _pointerExceededTapSlop = true;
        }
      }
    }
    if (isStylus && (event is PointerDownEvent || event is PointerMoveEvent)) {
      _detectStylusButton(event);
    }

    final double? pressure;
    if (isStylus) {
      if (event.pressureMin != event.pressureMax) {
        pressure = _inverseLerp(
          event.pressure,
          min: event.pressureMin,
          max: event.pressureMax,
        );
      } else {
        // Detected as stylus, but no pressure values
        pressure = null;
      }
    } else {
      pressure = null;
    }
    widget.updatePointerData(event.kind, pressure);

    if (isStylus &&
        stows.autoDisableFingerDrawingWhenStylusDetected.value &&
        // Don't change if the user has a fixed value for finger drawing
        !stows.hideFingerDrawingToggle.value) {
      stows.editorFingerDrawing.value = false;
    }
  }

  var stylusButtonWasPressed = false;

  void _listenerPointerHoverEvent(PointerEvent event) {
    if (event.kind != .stylus && event.kind != .invertedStylus) return;

    // Apparently flutter synthesizes a hover event on pointer down,
    // so these are used to detect when hovering ends
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (event.synthesized) {
      if (stows.evoruFingerTapDragLassoEnabled.value) {
        _fingerLassoDetector.setStylusHovering(false, nowMs);
      }
      StylusPalmGuard.stylusHover(false);
      widget.onHoveringEnd();
    } else {
      final wasHovering = StylusPalmGuard.isHovering;
      StylusPalmGuard.stylusHover(true);
      if (!wasHovering) {
        _rollbackPalmPan();
      }
      if (stows.evoruFingerTapDragLassoEnabled.value) {
        _fingerLassoDetector.setStylusHovering(true, nowMs);
      }
      widget.onHovering();
      widget.onHoverPosition?.call(event.position);
    }

    _detectStylusButton(event);
  }

  void _listenerPointerExitEvent(PointerExitEvent event) {
    if (event.kind != .stylus && event.kind != .invertedStylus) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (stows.evoruFingerTapDragLassoEnabled.value) {
      _fingerLassoDetector.setStylusHovering(false, nowMs);
    }
    StylusPalmGuard.stylusHover(false);
    widget.onHoveringEnd();
  }

  void _detectStylusButton(PointerEvent event) {
    final pressed =
        (event.buttons &
                (kSecondaryButton |
                    kTertiaryButton |
                    kPrimaryStylusButton |
                    kSecondaryStylusButton)) !=
            0 ||
        event.kind == .invertedStylus;
    if (stylusButtonWasPressed != pressed) {
      stylusButtonWasPressed = pressed;
      widget.onStylusButtonChanged(pressed);
    }
  }

  void _listenerPointerUpEvent(PointerEvent event) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final wasIgnoredTouch = _ignoredTouchPointers.remove(event.pointer);
    _touchEnded(event);
    if (_imagePointerLock &&
        (event.pointer == _imagePointerId || _touchCount == 0)) {
      _imagePointerId = null;
      if (mounted) {
        setState(() => _imagePointerLock = false);
      } else {
        _imagePointerLock = false;
      }
    }
    if (event.kind == PointerDeviceKind.stylus ||
        event.kind == PointerDeviceKind.invertedStylus) {
      StylusPalmGuard.stylusUp(event.pointer);
    }
    final wasFingerLassoActive = _fingerLassoActive;
    {
      // Always run, even if the pref/tool changed mid-gesture: this is
      // what clears _fingerLassoActive on pointer-up.
      final action = _fingerLassoDetector.onPointerUp(
        pointerId: event.pointer,
        kind: event.kind,
        position: event.position,
        timestampMs: nowMs,
        enabled: _fingerLassoEnabled,
        isTextEditing: widget.isTextEditing(),
      );
      _handleFingerLassoAction(action);
      if (wasFingerLassoActive && !_fingerLassoDetector.isLassoActive) {
        // Belt and braces against any detector/flag desync.
        if (_fingerLassoActive && mounted) {
          setState(() => _fingerLassoActive = false);
        } else {
          _fingerLassoActive = false;
        }
      }
    }
    final isStylus =
        event.kind == PointerDeviceKind.stylus ||
        event.kind == PointerDeviceKind.invertedStylus;
    if (isStylus && event.pointer == _stylusDownPointerId && _stylusDownPos != null) {
      final finalDist = (event.position - _stylusDownPos!).distance;
      if (finalDist > _stylusMaxMoveDist) _stylusMaxMoveDist = finalDist;
      final elapsed = nowMs - _stylusDownTimeMs;

      if (!_stylusDrawStarted && _stylusMaxMoveDist < 12.0 && elapsed < 800) {
        widget.onStylusTap?.call(event.position);
      }
      _stylusDownPointerId = null;
      _stylusDownPos = null;
      _stylusDrawStarted = false;
    } else if (!isStylus &&
        event.pointer == _pointerDownId &&
        !wasIgnoredTouch &&
        !wasFingerLassoActive &&
        _pointerDownPos != null &&
        !_pointerExceededTapSlop) {
      final elapsed = nowMs - _pointerDownTimeMs;
      if (elapsed < 400 && (event.position - _pointerDownPos!).distance <= 18) {
        widget.onQuickTap?.call(event.position);
      }
      _pointerDownId = null;
      _pointerDownPos = null;
    } else if (!isStylus && event.pointer == _pointerDownId) {
      _pointerDownId = null;
      _pointerDownPos = null;
    }

    widget.updatePointerData(event.kind, null);
    if (stylusButtonWasPressed) {
      stylusButtonWasPressed = false;
      widget.onStylusButtonChanged(false);
    }
  }

  void _listenerPointerCancelEvent(PointerEvent event) {
    final wasIgnoredTouch = _ignoredTouchPointers.remove(event.pointer);
    // A cancelled finger draw must reach the editor even when it
    // was not a finger lasso: otherwise the live stroke stays
    // painted with no model entry and the eraser cannot reach it.
    if (event.kind == PointerDeviceKind.touch && !wasIgnoredTouch) {
      try {
        widget.onDrawCancel?.call();
      } catch (_) {}
    }
    _touchEnded(event);
    if (_imagePointerLock &&
        (event.pointer == _imagePointerId || _touchCount == 0)) {
      _imagePointerId = null;
      if (mounted) {
        setState(() => _imagePointerLock = false);
      } else {
        _imagePointerLock = false;
      }
    }
    if (event.kind == PointerDeviceKind.stylus ||
        event.kind == PointerDeviceKind.invertedStylus) {
      StylusPalmGuard.stylusUp(event.pointer);
    }
    {
      final action = _fingerLassoDetector.onPointerCancel(
        pointerId: event.pointer,
        kind: event.kind,
        timestampMs: DateTime.now().millisecondsSinceEpoch,
      );
      _handleFingerLassoAction(action);
      if (!_fingerLassoDetector.isLassoActive && _fingerLassoActive) {
        if (mounted) {
          setState(() => _fingerLassoActive = false);
        } else {
          _fingerLassoActive = false;
        }
        try {
          widget.onFingerLassoCancel?.call();
        } catch (_) {}
      }
    }
    if (event.pointer == _stylusDownPointerId) {
      _stylusDownPointerId = null;
      _stylusDownPos = null;
      _stylusDrawStarted = false;
    }
    if (event.pointer == _pointerDownId) {
      _pointerDownId = null;
      _pointerDownPos = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    StylusPalmGuard.viewportSize = screenSize;

    return Stack(
      children: [
        MouseRegion(
          onExit: _listenerPointerExitEvent,
          child: Listener(
            onPointerDown: _listenerPointerEvent,
            onPointerMove: _listenerPointerEvent,
            onPointerUp: _listenerPointerUpEvent,
            onPointerCancel: _listenerPointerCancelEvent,
            onPointerHover: _listenerPointerHoverEvent,
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints containerBounds) {
                this.containerBounds = containerBounds;

                return CanvasDeferredPointerScope(
                  child: DeferredPointerHandler(
                    child: InteractiveCanvasViewer.builder(
                      minScale: zoomLockedValue ?? CanvasGestureDetector.kMinScale,
                      maxScale: zoomLockedValue ?? CanvasGestureDetector.kMaxScale,
                      panEnabled:
                          !singleFingerPanLock &&
                          !_fingerLassoActive &&
                          !_imagePointerLock &&
                          !CanvasImage.isInteractingNotifier.value,
                      panAxis: axisAlignedPanLock ? .aligned : .free,

                      // Smoother scrolling fling gesture than the default
                      interactionEndFrictionCoefficient: 0.1,

                      // we need a non-zero boundary margin so we can zoom out
                      // past the size of the page (for minScale < 1)
                      boundaryMargin: .symmetric(
                        vertical: 0,
                        horizontal: screenSize.width * 2,
                      ),

                      transformationController: widget._transformationController,

                      isDrawGesture: widget.isDrawGesture,
                      onInteractionEnd: widget.onInteractionEnd,
                      onDrawStart: (ScaleStartDetails details) {
                        if (_stylusDownPointerId != null) {
                          _stylusDrawStarted = true;
                        }
                        widget.onDrawStart(details);
                      },
                      onDrawUpdate: widget.onDrawUpdate,
                      onDrawEnd: widget.onDrawEnd,

                      builder: (BuildContext context, Quad viewport) {
                        return _PagesBuilder(
                          pages: widget.pages,
                          pageBuilder: widget.pageBuilder,
                          placeholderPageBuilder: widget.placeholderPageBuilder,
                          boundingBox: _axisAlignedBoundingBox(viewport),
                          containerWidth: containerBounds.maxWidth,
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        Positioned.fill(
          child: CanvasHud(
            transformationController: widget._transformationController,
            zoomLock: zoomLockedValue != null,
            setZoomLock: (bool zoomLock) => setState(() {
              zoomLockedValue = zoomLock
                  ? widget._transformationController.value.approxScale
                  : null;
              stows.lastZoomLock.value = zoomLock;
            }),
            resetZoom: zoomLockedValue != null ? null : resetZoom,
            singleFingerPanLock: singleFingerPanLock,
            setSingleFingerPanLock: (bool singleFingerPanLock) => setState(() {
              this.singleFingerPanLock = singleFingerPanLock;
              stows.lastSingleFingerPanLock.value = singleFingerPanLock;
            }),
            axisAlignedPanLock: axisAlignedPanLock,
            setAxisAlignedPanLock: (bool axisAlignedPanLock) => setState(() {
              this.axisAlignedPanLock = axisAlignedPanLock;
              stows.lastAxisAlignedPanLock.value = axisAlignedPanLock;
            }),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _snapZoomTimer?.cancel();
    CanvasTransformCache.add(
      widget.filePath,
      widget._transformationController.value,
    );
    widget._transformationController.removeListener(onTransformChanged);
    CanvasImage.isInteractingNotifier.removeListener(
      _onCanvasImageInteractingChanged,
    );
    if (widget._ownsTransformationController) {
      widget._transformationController.dispose();
    }
    _removeKeybindings();
    super.dispose();
  }

  /// Returns the axis aligned bounding box for the given Quad,
  /// which might not be axis aligned.
  /// From https://api.flutter.dev/flutter/widgets/InteractiveViewer/builder.html
  static Rect _axisAlignedBoundingBox(Quad quad) {
    final List<Vector3> points = [
      quad.point0,
      quad.point1,
      quad.point2,
      quad.point3,
    ];

    final left = points.map((point) => point.x).reduce(min);
    final right = points.map((point) => point.x).reduce(max);
    final top = points.map((point) => point.y).reduce(min);
    final bottom = points.map((point) => point.y).reduce(max);

    return .fromLTRB(left, top, right, bottom);
  }
}

class _PagesBuilder extends StatelessWidget {
  const new({
    required this.pages,
    required this.pageBuilder,
    required this.placeholderPageBuilder,
    required this.boundingBox,
    required this.containerWidth,
  });

  final List<EditorPage> pages;
  final Widget Function(BuildContext context, int pageIndex) pageBuilder;
  final Widget Function(BuildContext context, int pageIndex)
  placeholderPageBuilder;
  final Rect boundingBox;
  final double containerWidth;

  @override
  Widget build(BuildContext context) {
    final List<Widget> children = [
      const SizedBox.square(dimension: Editor.gapBetweenPages),
      const SizedBox.square(dimension: Editor.gapBetweenPages),
    ];

    double topOfPage = Editor.gapBetweenPages * 2;
    for (int pageIndex = 0; pageIndex < pages.length; pageIndex++) {
      final page = pages[pageIndex];
      final pageWidth = min(
        page.size.width,
        containerWidth,
      ); // because of FittedBox
      final pageHeight = pageWidth / page.size.width * page.size.height;
      final bottomOfPage = topOfPage + pageHeight;

      final isFocused = page.quill.focusNode.hasFocus;
      final isInViewport =
          boundingBox.bottom >= topOfPage && boundingBox.top <= bottomOfPage;
      final shouldRender = isFocused || isInViewport;

      page.isRendered = shouldRender;
      children.add(
        shouldRender
            ? pageBuilder(context, pageIndex)
            : placeholderPageBuilder(context, pageIndex),
      );

      children.add(const SizedBox.square(dimension: Editor.gapBetweenPages));

      topOfPage = bottomOfPage + Editor.gapBetweenPages;
    }

    children.add(const SizedBox.square(dimension: Editor.gapBetweenPages));
    return Column(children: children);
  }
}

@visibleForTesting
class CanvasTransformCache {
  static const _maxCacheSize = 5;
  static final _cache = LinkedList<CanvasTransformCacheItem>();

  new _();

  static void add(String filePath, Matrix4 transform) {
    for (final entry in _cache) {
      if (entry.filePath != filePath) continue;
      entry.unlink();
      break;
    }
    _cache.add(CanvasTransformCacheItem(filePath, transform));

    if (_cache.length > _maxCacheSize) {
      _cache.first.unlink();
    }
  }

  static CanvasTransformCacheItem? get(String filePath) {
    try {
      return _cache.firstWhere((item) => item.filePath == filePath);
    } on StateError {
      return null;
    }
  }

  @visibleForTesting
  static void clear() {
    _cache.clear();
  }
}

@visibleForTesting
base class CanvasTransformCacheItem
    extends LinkedListEntry<CanvasTransformCacheItem> {
  final String filePath;
  final Matrix4 transform;

  new(this.filePath, this.transform);
}

double _inverseLerp(num value, {required num min, required num max}) {
  assert(max >= min, 'Max ($max) must be >= min ($min)');
  if (max == min) return 0.0;
  final clamped = value.clamp(min, max);
  return (clamped - min) / (max - min);
}
