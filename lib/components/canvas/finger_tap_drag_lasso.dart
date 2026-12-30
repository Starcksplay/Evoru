import 'dart:ui';

enum FingerLassoActionType { none, start, update, end, cancel }

class FingerLassoAction {
  const FingerLassoAction._(
    this.type, {
    this.startPosition,
    this.currentPosition,
  });

  static const FingerLassoAction none = FingerLassoAction._(
    FingerLassoActionType.none,
  );
  static const FingerLassoAction cancel = FingerLassoAction._(
    FingerLassoActionType.cancel,
  );

  factory FingerLassoAction.start(Offset startPos, Offset currentPos) =>
      FingerLassoAction._(
        FingerLassoActionType.start,
        startPosition: startPos,
        currentPosition: currentPos,
      );

  factory FingerLassoAction.update(Offset currentPos) => FingerLassoAction._(
    FingerLassoActionType.update,
    currentPosition: currentPos,
  );

  factory FingerLassoAction.end(Offset endPos) => FingerLassoAction._(
    FingerLassoActionType.end,
    currentPosition: endPos,
  );

  final FingerLassoActionType type;
  final Offset? startPosition;
  final Offset? currentPosition;
}

enum _FingerLassoState { idle, firstDown, secondDownWaitingForDrag, activeLasso }

/// Pure state machine for the 1-finger "Tap + Drag → Instant Lasso" gesture
/// (Google Maps 1-finger zoom style).
///
/// Anti-conflict rules:
/// - Only tracks single-finger [PointerDeviceKind.touch] (ignores stylus, mouse, multi-touch).
/// - Ignores touches while stylus is hovering or within [stylusCooldownMs] (400 ms) of stylus use.
/// - Ignores touches inside [edgeDeadZonePx] (24 logical px) of screen edges.
/// - Disabled when [isTextEditing] is true or [enabled] is false.
/// - Normal 1-finger drag scrolls immediately without delay.
/// - Double-tap without dragging > [dragActivationThresholdPx] (10 px) does NOT activate lasso.
/// - Adding a 2nd finger cancels immediately so 2-finger pinch-zoom works.
class FingerTapDragLassoDetector {
  static const double edgeDeadZonePx = 24.0;
  static const int stylusCooldownMs = 400;
  static const int firstTapMaxDurationMs = 280;
  static const double firstTapMaxMovePx = 16.0;
  static const int secondTapMaxDelayMs = 380;
  static const double secondTapMaxDistancePx = 44.0;
  static const double dragActivationThresholdPx = 10.0;

  _FingerLassoState _state = _FingerLassoState.idle;
  final Set<int> _activeTouchPointers = <int>{};

  int? _trackedPointerId;
  Offset? _firstDownPos;
  int _firstDownMs = 0;
  bool _firstExceededMove = false;

  Offset? _firstTapUpPos;
  int? _firstTapUpMs;

  Offset? _secondDownPos;

  int _lastStylusActivityMs = -1000000;

  bool get isLassoActive => _state == _FingerLassoState.activeLasso;
  bool get isAwaitingSecondDrag =>
      _state == _FingerLassoState.secondDownWaitingForDrag;

  void setStylusHovering(bool hovering, int timestampMs) {
    // Only refresh the stylus activity timestamp while actively hovering;
    // never hold a sticky boolean because Android does not fire a synthesized
    // hover event when the stylus leaves hover range (only PointerExitEvent).
    if (hovering) {
      _lastStylusActivityMs = timestampMs;
    }
  }

  void recordStylusActivity(int timestampMs) {
    _lastStylusActivityMs = timestampMs;
  }

  void reset() {
    _state = _FingerLassoState.idle;
    _trackedPointerId = null;
    _firstDownPos = null;
    _firstExceededMove = false;
    _firstTapUpPos = null;
    _firstTapUpMs = null;
    _secondDownPos = null;
    _activeTouchPointers.clear();
  }

  static bool _isInEdgeDeadZone(Offset pos, Size screenSize) {
    if (screenSize.width <= 0 || screenSize.height <= 0) return false;
    return pos.dx < edgeDeadZonePx ||
        pos.dx > screenSize.width - edgeDeadZonePx ||
        pos.dy < edgeDeadZonePx ||
        pos.dy > screenSize.height - edgeDeadZonePx;
  }

  FingerLassoAction onPointerDown({
    required int pointerId,
    required PointerDeviceKind kind,
    required Offset position,
    required int timestampMs,
    required Size screenSize,
    required bool enabled,
    required bool isTextEditing,
  }) {
    final isStylus =
        kind == PointerDeviceKind.stylus ||
        kind == PointerDeviceKind.invertedStylus;
    if (isStylus) {
      _lastStylusActivityMs = timestampMs;
      final wasActive = _state == _FingerLassoState.activeLasso;
      _state = _FingerLassoState.idle;
      _trackedPointerId = null;
      _firstTapUpMs = null;
      _firstTapUpPos = null;
      _activeTouchPointers.clear();
      return wasActive ? FingerLassoAction.cancel : FingerLassoAction.none;
    }

    if (!enabled || isTextEditing) {
      if (_state != _FingerLassoState.idle || _firstTapUpMs != null) {
        final wasActive = _state == _FingerLassoState.activeLasso;
        reset();
        return wasActive ? FingerLassoAction.cancel : FingerLassoAction.none;
      }
      return FingerLassoAction.none;
    }

    if (kind != PointerDeviceKind.touch) {
      return FingerLassoAction.none;
    }

    _activeTouchPointers.add(pointerId);

    // Multi-touch cancels immediately so 2-finger zoom/pan works seamlessly.
    if (_activeTouchPointers.length > 1) {
      final wasActive = _state == _FingerLassoState.activeLasso;
      _state = _FingerLassoState.idle;
      _trackedPointerId = null;
      _firstTapUpMs = null;
      _firstTapUpPos = null;
      return wasActive ? FingerLassoAction.cancel : FingerLassoAction.none;
    }

    // Palm / stylus cooldown guard (covers both active hover and recent writing)
    if ((timestampMs - _lastStylusActivityMs) < stylusCooldownMs) {
      _state = _FingerLassoState.idle;
      _trackedPointerId = null;
      _firstTapUpMs = null;
      _firstTapUpPos = null;
      return FingerLassoAction.none;
    }

    // Screen edge dead zone guard
    if (_isInEdgeDeadZone(position, screenSize)) {
      _state = _FingerLassoState.idle;
      _trackedPointerId = null;
      _firstTapUpMs = null;
      _firstTapUpPos = null;
      return FingerLassoAction.none;
    }

    // Check if this is the 2nd tap within the time and distance window
    if (_firstTapUpMs != null && _firstTapUpPos != null) {
      final delayMs = timestampMs - _firstTapUpMs!;
      final dist = (position - _firstTapUpPos!).distance;
      if (delayMs >= 0 &&
          delayMs <= secondTapMaxDelayMs &&
          dist <= secondTapMaxDistancePx) {
        _state = _FingerLassoState.secondDownWaitingForDrag;
        _trackedPointerId = pointerId;
        _secondDownPos = position;
        _firstTapUpMs = null;
        _firstTapUpPos = null;
        return FingerLassoAction.none;
      }
    }

    // Otherwise, start tracking potential 1st tap
    _firstTapUpMs = null;
    _firstTapUpPos = null;
    _state = _FingerLassoState.firstDown;
    _trackedPointerId = pointerId;
    _firstDownPos = position;
    _firstDownMs = timestampMs;
    _firstExceededMove = false;
    return FingerLassoAction.none;
  }

  FingerLassoAction onPointerMove({
    required int pointerId,
    required PointerDeviceKind kind,
    required Offset position,
    required int timestampMs,
    required bool enabled,
    required bool isTextEditing,
  }) {
    final isStylus =
        kind == PointerDeviceKind.stylus ||
        kind == PointerDeviceKind.invertedStylus;
    if (isStylus) {
      _lastStylusActivityMs = timestampMs;
      return FingerLassoAction.none;
    }

    if (!enabled || isTextEditing) {
      if (_state == _FingerLassoState.activeLasso) {
        reset();
        return FingerLassoAction.cancel;
      }
      return FingerLassoAction.none;
    }

    if (kind != PointerDeviceKind.touch || pointerId != _trackedPointerId) {
      return FingerLassoAction.none;
    }

    if (_activeTouchPointers.length > 1) {
      final wasActive = _state == _FingerLassoState.activeLasso;
      _state = _FingerLassoState.idle;
      _trackedPointerId = null;
      return wasActive ? FingerLassoAction.cancel : FingerLassoAction.none;
    }

    switch (_state) {
      case _FingerLassoState.idle:
        return FingerLassoAction.none;
      case _FingerLassoState.firstDown:
        if (_firstDownPos != null &&
            (position - _firstDownPos!).distance > firstTapMaxMovePx) {
          _firstExceededMove = true;
          _state = _FingerLassoState.idle;
          _trackedPointerId = null;
        }
        return FingerLassoAction.none;
      case _FingerLassoState.secondDownWaitingForDrag:
        if (_secondDownPos != null &&
            (position - _secondDownPos!).distance > dragActivationThresholdPx) {
          _state = _FingerLassoState.activeLasso;
          return FingerLassoAction.start(_secondDownPos!, position);
        }
        return FingerLassoAction.none;
      case _FingerLassoState.activeLasso:
        return FingerLassoAction.update(position);
    }
  }

  FingerLassoAction onPointerUp({
    required int pointerId,
    required PointerDeviceKind kind,
    required Offset position,
    required int timestampMs,
    required bool enabled,
    required bool isTextEditing,
  }) {
    final isStylus =
        kind == PointerDeviceKind.stylus ||
        kind == PointerDeviceKind.invertedStylus;
    if (isStylus) {
      _lastStylusActivityMs = timestampMs;
      return FingerLassoAction.none;
    }

    if (kind != PointerDeviceKind.touch) {
      return FingerLassoAction.none;
    }

    _activeTouchPointers.remove(pointerId);

    if (!enabled || isTextEditing) {
      if (_state == _FingerLassoState.activeLasso) {
        reset();
        return FingerLassoAction.cancel;
      }
      return FingerLassoAction.none;
    }

    if (pointerId != _trackedPointerId) {
      return FingerLassoAction.none;
    }

    final prevState = _state;
    _state = _FingerLassoState.idle;
    _trackedPointerId = null;

    switch (prevState) {
      case _FingerLassoState.idle:
        return FingerLassoAction.none;
      case _FingerLassoState.firstDown:
        final durationMs = timestampMs - _firstDownMs;
        final dist = _firstDownPos != null
            ? (position - _firstDownPos!).distance
            : double.infinity;
        if (!_firstExceededMove &&
            durationMs >= 0 &&
            durationMs <= firstTapMaxDurationMs &&
            dist <= firstTapMaxMovePx) {
          _firstTapUpMs = timestampMs;
          _firstTapUpPos = position;
        }
        return FingerLassoAction.none;
      case _FingerLassoState.secondDownWaitingForDrag:
        // Lifted without dragging > 10 px: normal double tap, do NOT activate lasso.
        return FingerLassoAction.none;
      case _FingerLassoState.activeLasso:
        return FingerLassoAction.end(position);
    }
  }

  FingerLassoAction onPointerCancel({
    required int pointerId,
    required PointerDeviceKind kind,
    required int timestampMs,
  }) {
    if (kind == PointerDeviceKind.touch) {
      _activeTouchPointers.remove(pointerId);
    }
    if (pointerId == _trackedPointerId) {
      final wasActive = _state == _FingerLassoState.activeLasso;
      _state = _FingerLassoState.idle;
      _trackedPointerId = null;
      _firstTapUpMs = null;
      _firstTapUpPos = null;
      return wasActive ? FingerLassoAction.cancel : FingerLassoAction.none;
    }
    return FingerLassoAction.none;
  }
}
