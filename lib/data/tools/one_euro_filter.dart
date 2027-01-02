import 'dart:math' as math;

/// Lightweight, allocation-free 2D One Euro Filter for real-time stylus stabilization.
///
/// Calibrated for Saber/Evoru page coordinates (~1000 px page width):
/// - Cost: O(1) per pointer event, zero heap allocations.
/// - Numerical safety: clamps `dt` to `[1/240s, 0.1s]` so duplicate timestamps or pauses
///   never produce `NaN`, `Infinity`, or jumps.
/// - Total bypass: when `stabilization <= 0.0`, returns the raw `(x, y)` untouched.
class OneEuroFilter2D {
  static const double _minDt = 1.0 / 240.0;
  static const _maxDt = 0.1;
  static const double _defaultDt = 1.0 / 120.0;
  static const _dCutoff = 1.0;

  var _hasPrev = false;
  var _lastTimeSec = 0.0;
  var _prevX = 0.0;
  var _prevY = 0.0;
  var _prevDx = 0.0;
  var _prevDy = 0.0;

  void reset() {
    _hasPrev = false;
    _lastTimeSec = 0.0;
    _prevX = 0.0;
    _prevY = 0.0;
    _prevDx = 0.0;
    _prevDy = 0.0;
  }

  /// Maps normalized `stabilization` in `[0.0, 1.0]` to `(minCutoff, beta)`
  /// tuned for ~1000px page coordinates:
  /// - `0.30`: paper-like anti-jitter (`minCutoff ~ 1.6 Hz, beta ~ 0.0038`)
  /// - `0.70`: strong silky smoothing (`minCutoff ~ 0.41 Hz, beta ~ 0.00060`)
  /// - `1.00`: maximum short-rope curve stabilization (`minCutoff ~ 0.15 Hz, beta ~ 0.00015`)
  static double _clampUnit(double value) =>
      value.isFinite ? value.clamp(0.0, 1.0) : 0.0;

  static ({double minCutoff, double beta}) paramsForStabilization(
    double stabilization,
  ) {
    final s = _clampUnit(stabilization);
    final minCutoff = 4.5 * math.pow(0.033, s).toDouble();
    final beta = 0.015 * math.pow(0.01, s).toDouble();
    return (minCutoff: minCutoff, beta: beta);
  }

  static double _alpha(double cutoff, double dt) {
    final tau = 1.0 / (2.0 * math.pi * cutoff);
    return 1.0 / (1.0 + tau / dt);
  }

  /// Filters `(x, y)` at [timestampSec] with [stabilization] in `[0.0, 1.0]`.
  /// Returns `(x, y)` unmodified when `stabilization <= 0.0`.
  (double, double) filter(
    double x,
    double y,
    double timestampSec, {
    required double stabilization,
  }) {
    if (!x.isFinite || !y.isFinite) {
      return _hasPrev ? (_prevX, _prevY) : (0.0, 0.0);
    }

    final s = _clampUnit(stabilization);
    if (s <= 0.0) {
      _hasPrev = true;
      if (timestampSec.isFinite) _lastTimeSec = timestampSec;
      _prevX = x;
      _prevY = y;
      _prevDx = 0.0;
      _prevDy = 0.0;
      return (x, y);
    }

    if (!_hasPrev) {
      _hasPrev = true;
      _lastTimeSec = timestampSec.isFinite ? timestampSec : 0.0;
      _prevX = x;
      _prevY = y;
      _prevDx = 0.0;
      _prevDy = 0.0;
      return (x, y);
    }

    final rawDt = timestampSec.isFinite ? timestampSec - _lastTimeSec : _defaultDt;
    final dt = (!rawDt.isFinite || rawDt <= 0.0)
        ? _defaultDt
        : rawDt.clamp(_minDt, _maxDt);
    if (timestampSec.isFinite && timestampSec > _lastTimeSec) {
      _lastTimeSec = timestampSec;
    } else {
      _lastTimeSec += dt;
    }

    final aD = _alpha(_dCutoff, dt);
    final dx = (x - _prevX) / dt;
    final dy = (y - _prevY) / dt;
    final edx = _prevDx + aD * (dx - _prevDx);
    final edy = _prevDy + aD * (dy - _prevDy);
    _prevDx = edx;
    _prevDy = edy;

    final params = paramsForStabilization(s);
    final cutoffX = params.minCutoff + params.beta * edx.abs();
    final cutoffY = params.minCutoff + params.beta * edy.abs();

    final ax = _alpha(cutoffX, dt);
    final ay = _alpha(cutoffY, dt);

    final fx = _prevX + ax * (x - _prevX);
    final fy = _prevY + ay * (y - _prevY);
    _prevX = fx;
    _prevY = fy;
    return (fx, fy);
  }
}

/// Pure-Dart mapping from user-facing `[0.0, 1.0]` sliders to `perfect_freehand`
/// `StrokeOptions` parameters (compatible with standard `.sbn2` serialization).
class PenStrokeTuning {
  final double stabilization;
  final double pressureSensitivity;
  final double taper;

  const new({
    required this.stabilization,
    required this.pressureSensitivity,
    required this.taper,
  });

  static const fountainDefaults = PenStrokeTuning(
    stabilization: 0.25,
    pressureSensitivity: 0.60,
    taper: 0.25,
  );

  static const ballpointDefaults = PenStrokeTuning(
    stabilization: 0.25,
    pressureSensitivity: 0.0,
    taper: 0.0,
  );

  static const pencilDefaults = PenStrokeTuning(
    stabilization: 0.15,
    pressureSensitivity: 0.45,
    taper: 0.15,
  );

  static double _unit(double v) => v.isFinite ? v.clamp(0.0, 1.0) : 0.0;

  /// Low, bounded `streamline` (`0.04 - 0.22`) so real-time stabilization is
  /// handled by [OneEuroFilter2D] without late curve-shifting on pen-up.
  double get streamline => (0.04 + _unit(stabilization) * 0.18);

  /// Bounded `smoothing` (`0.05 - 0.30`) for crisp edges without distorting corners.
  double get smoothing => (0.05 + _unit(stabilization) * 0.25);

  /// `thinning` in `[0.0, 0.85]` so 0% is uniform ballpoint and 100% has clear,
  /// expressive pressure variation.
  double get thinning => (_unit(pressureSensitivity) * 0.85);

  /// Whether stylus/velocity pressure should affect stroke width.
  bool get pressureEnabled => _unit(pressureSensitivity) > 0.01;

  /// Whether start/end tapering is enabled.
  bool get taperEnabled => _unit(taper) > 0.01;

  /// Desired `customTaper` length in page units (`4.0 - 42.0`).
  /// Dynamically capped to `30%` of stroke length inside `Stroke.getPolygon`
  /// so short accents/dots never vanish while longer strokes show crisp tapered tips.
  double? get customTaper =>
      taperEnabled ? (4.0 + _unit(taper) * 38.0) : null;

  /// Resolves the effective stroke parameters for [kind].
  ///
  /// When [experimentalEnabled] is `false`, completely ignores the user's
  /// experimental sliders and returns the exact native defaults for [kind]
  /// with `stabilization: 0.0` (100% bypass of [OneEuroFilter2D]).
  ResolvedPenParams resolve(
    TunablePenKind kind, {
    required bool experimentalEnabled,
  }) {
    if (!experimentalEnabled) {
      return nativeDefaultsFor(kind);
    }
    return ResolvedPenParams(
      stabilization: stabilization.clamp(0.0, 1.0),
      pressureEnabled: pressureEnabled,
      thinning: thinning,
      smoothing: smoothing,
      streamline: streamline,
      simulatePressure: pressureEnabled,
      taperEnabled: taperEnabled,
      customTaper: customTaper,
    );
  }

  /// Original native (non-experimental) parameters for each handwriting pen.
  /// Matches `Pen.fountainPenOptions`, `Pen.ballpointPenOptions`, and `Pen.pencilOptions`.
  static ResolvedPenParams nativeDefaultsFor(TunablePenKind kind) {
    switch (kind) {
      case TunablePenKind.fountainPen:
        return const ResolvedPenParams(
          stabilization: 0.0,
          pressureEnabled: true,
          thinning: 0.45,
          smoothing: 0.10,
          streamline: 0.05,
          simulatePressure: true,
          taperEnabled: false,
          customTaper: null,
        );
      case TunablePenKind.ballpointPen:
        return const ResolvedPenParams(
          stabilization: 0.0,
          pressureEnabled: false,
          thinning: 0.0,
          smoothing: 0.10,
          streamline: 0.05,
          simulatePressure: true,
          taperEnabled: false,
          customTaper: null,
        );
      case TunablePenKind.pencil:
        return const ResolvedPenParams(
          stabilization: 0.0,
          pressureEnabled: true,
          thinning: 0.35,
          smoothing: 0.08,
          streamline: 0.05,
          simulatePressure: true,
          taperEnabled: true,
          customTaper: 1.0,
        );
    }
  }
}

enum TunablePenKind { fountainPen, ballpointPen, pencil }

class ResolvedPenParams {
  final double stabilization;
  final bool pressureEnabled;
  final double thinning;
  final double smoothing;
  final double streamline;
  final bool simulatePressure;
  final bool taperEnabled;
  final double? customTaper;

  const new({
    required this.stabilization,
    required this.pressureEnabled,
    required this.thinning,
    required this.smoothing,
    required this.streamline,
    required this.simulatePressure,
    required this.taperEnabled,
    required this.customTaper,
  });

  @override
  bool operator ==(Object other) =>
      other is ResolvedPenParams &&
      other.stabilization == stabilization &&
      other.pressureEnabled == pressureEnabled &&
      other.thinning == thinning &&
      other.smoothing == smoothing &&
      other.streamline == streamline &&
      other.simulatePressure == simulatePressure &&
      other.taperEnabled == taperEnabled &&
      other.customTaper == customTaper;

  @override
  int get hashCode => Object.hash(
    stabilization,
    pressureEnabled,
    thinning,
    smoothing,
    streamline,
    simulatePressure,
    taperEnabled,
    customTaper,
  );
}
