import 'dart:math' as math;
import 'dart:ui';
import 'package:saber/components/canvas/shape_ai.dart';

sealed class DetectedShape;

class DetectedLine extends DetectedShape {
  final Offset start;
  final Offset end;
  new(this.start, this.end);
}

class DetectedArrow extends DetectedShape {
  final Offset start;
  final Offset end;
  new(this.start, this.end);
}

class DetectedChevron extends DetectedShape {
  final Offset arm1;
  final Offset tip;
  final Offset arm2;
  new(this.arm1, this.tip, this.arm2);
}

/// Sirve tanto para círculos perfectos (width == height) como para óvalos estirados.
class DetectedOval extends DetectedShape {
  final Rect rect;
  new(this.rect);
}

class DetectedRect extends DetectedShape {
  final Rect rect;
  new(this.rect);
}

class DetectedPolygon extends DetectedShape {
  final List<Offset> vertices;
  new(this.vertices);
}

class DetectedParabola extends DetectedShape {
  final List<Offset> points;
  new(this.points);
}

class DetectedSine extends DetectedShape {
  final List<Offset> points;
  new(this.points);
}

enum DelimiterKind { brace, bracket, paren }

/// Math delimiter (`{`, `[`, `(` and mirrors, vertical or horizontal).
/// [start]/[end] are the two tips; [depth] is signed: the perpendicular
/// distance from the chord start->end to the spine/peak/belly, measured
/// on perp = (-u.dy, u.dx) where u = (end-start)/span. Drawing the same
/// delimiter in the opposite direction flips u and perp, so the sign
/// flips with it and the rendered shape is identical.
class DetectedDelimiter extends DetectedShape {
  final DelimiterKind kind;
  final Offset start;
  final Offset end;
  final double depth;
  new(this.kind, this.start, this.end, this.depth);
}

class MultiStrokeArrowMatch {
  /// Canonical shaft endpoints (tip angle-snapped): used only when the
  /// automatic arrow mold setting replaces the head with the standard
  /// symmetric arrowhead (22% of the shaft, ±32°).
  final Offset tail;
  final Offset tip;

  /// The head exactly as drawn: real arm endpoints and vertex of the
  /// '<' (for 3 strokes, the real far wing endpoints and the midpoint
  /// of the two near wing ends). Used by default, so connecting a
  /// shaft to a '<' keeps its real size and angle.
  final Offset arm1;
  final Offset headTip;
  final Offset arm2;
  final int consumedStrokeCount;

  const new({
    required this.tail,
    required this.tip,
    required this.arm1,
    required this.headTip,
    required this.arm2,
    required this.consumedStrokeCount,
  });
}

class ShapeRecognizer {
  static double _hypot(double x, double y) => math.sqrt(x * x + y * y);

  static const minShapeSpanPx = 60.0;
  static const holdToSnapMinLineLenPx = 18.0;
  static const liftMinTapIgnorePx = 18.0;
  static const liftMinLineLenPx = 18.0;
  static const liftMinArrowShaftLenPx = 24.0;

  /// Shape recognition executed on pen-up ONLY when the user enabled
  /// the "Auto-shapes on lift" toolbar toggle (`evoruAutoShapeOnLift == true`,
  /// OFF by default).
  ///
  /// Because the user explicitly turned the toggle ON to draw shapes
  /// (and turns it OFF to write), this is a real "Shapes Mode": there
  /// are NO anti-handwriting filters here. A small `o`, a square, a
  /// letter-`u`-shaped parabola or a `{` all convert. The only guards
  /// left are a tiny anti-tap minimum (~18 screen px) and
  /// [isScratchLike], so scratch-to-erase never becomes a shape.
  /// Every size gate is in screen px divided by [scale], so the same
  /// on-screen shape recognizes identically at 50/100/250/600% zoom.
  ///
  /// [isTouch] (finger, `PointerDeviceKind.touch`) only widens the
  /// noise/deviation tolerances a little and cleans the stroke first
  /// (see [_prepareTouchLiftPoints]); it never lowers a size minimum
  /// and never lets a scratch through. It defaults to false, so
  /// stylus and every existing caller/test keep the exact old path.
  static DetectedShape? recognizeOnLift(
    List<Offset> rawPoints, {
    required bool enabled,
    double scale = 1.0,
    bool isTouch = false,
  }) {
    if (!enabled) return null;
    if (rawPoints.length < 2) return null;

    final safeScale = scale.clamp(0.10, 10.0);
    // Anti-tap and scratch are judged on the RAW stroke, before any
    // touch cleanup, so trimming/smoothing can never launder a tap
    // or a tachado into a shape. The size minimums below are the
    // same for finger and stylus: touch only loosens noise/deviation
    // tolerances, never how short a stroke may be.
    if (_pathLength(rawPoints) < liftMinTapIgnorePx / safeScale) return null;

    // Finger strokes wobble more than stylus strokes and often end
    // with a small lift-off jerk. Touch gets a cleaned copy (tail
    // jerk trimmed, 3-point smoothing) plus slightly wider deviation
    // tolerances (factor 1.30, capped per shape in the helpers).
    // Stylus (isTouch == false, the default) evaluates the raw points
    // with factor 1.0, exactly as before; Hold-to-Snap ([recognize])
    // never passes a factor, so it is unchanged too.
    final pts = isTouch ? _prepareTouchLiftPoints(rawPoints) : rawPoints;
    final toleranceFactor = isTouch ? 1.30 : 1.0;

    final pathLen = _pathLength(pts);
    final start = pts.first;
    final end = pts.last;
    final chord = (end - start).distance;
    final bounds = _computeBounds(pts);
    final diag = _hypot(bounds.width, bounds.height);
    // A finger circle/rect often stops a bit farther from its start:
    // closure gap 25% -> 30% of the diagonal, touch only. An open arc
    // (C, 270-320 degrees) still has a far larger chord/diag ratio.
    // Human square: corner gap/overshoot can leave chord ~0.32*diag.
    // A C arc that open has chord/diag far larger, and the rect fit
    // below still demands points near all four corners.
    final isClosed = chord <= diag * (isTouch ? 0.36 : 0.32);
    final closedSized =
        isClosed && diag >= 18.0 / safeScale && pathLen >= 18.0 / safeScale;

    // 1. Closed shapes (circle/oval, rect/square, triangle), any size
    //    above the anti-tap minimum.
    var closedTried = false;
    if (isTouch && closedSized) {
      closedTried = true;
      final closed = _fitClosedShape(
        pts,
        bounds,
        diag,
        safeScale,
        toleranceFactor: toleranceFactor,
      );
      if (closed != null) return closed;
    } else if (!isTouch && closedSized) {
      // A smooth hand-drawn square/rect with gently bowed sides has a
      // clean single-perimeter pathLen (ratio < 1.05) and fits all 4
      // corners; check it before isScratchLike so bowed vertical edges
      // cannot trip the scribble guard, while jagged/noisy rects and
      // multi-pass tachados (ratio >= 1.05) still go through isScratchLike.
      final perim = 2.0 * (bounds.width + bounds.height);
      if (perim > 0 && pathLen / perim < 1.05) {
        final rect = _fitRect(pts, bounds, diag, pathLen, safeScale,
            toleranceFactor: toleranceFactor);
        if (rect != null) return rect;
      }
    }
    // Scratch-to-erase must never become any shape in Shapes Mode.
    if (isScratchLike(rawPoints, scale: safeScale)) return null;
    if (!closedTried && closedSized) {
      final closed = _fitClosedShape(
        pts,
        bounds,
        diag,
        safeScale,
        toleranceFactor: toleranceFactor,
      );
      if (closed != null) return closed;
    }

    // 2. Math delimiters { [ ( before arrow/line/parabola/chevron: a
    //    shallow '(' passes the line test and a vertical '(' is a
    //    sideways parabola to tryFitParabola. Touch tolerance applies
    //    to the brace (llave) checks only; bracket/paren keep theirs.
    final delimiter = tryFitDelimiter(
      pts,
      scale: safeScale,
      shapesMode: true,
      toleranceFactor: toleranceFactor,
    );
    if (delimiter != null) return delimiter;

    // 3. Single-stroke arrow BEFORE line: a shaft+head can pass the
    //    line straightness test on its chord.
    final arrow = _tryFitSingleStrokeArrow(
      pts,
      minShaftLen: liftMinArrowShaftLenPx / safeScale,
      scale: safeScale,
      toleranceFactor: toleranceFactor,
    );
    if (arrow != null) return arrow;

    // 4. Open straight line.
    if (chord >= liftMinLineLenPx / safeScale &&
        (pathLen / chord) <= (isTouch ? 1.15 : 1.12)) {
      final maxAllowedPerp =
          math.max(2.8 / safeScale, chord * 0.08) * toleranceFactor;
      bool allClose = true;
      for (int i = 1; i < pts.length - 1; i++) {
        if (distPointToSegment(pts[i], start, end) > maxAllowedPerp) {
          allClose = false;
          break;
        }
      }
      if (allClose) {
        return DetectedLine(start, snapAngle(start, end, scale: safeScale));
      }
    }

    if (pts.length < 6) return null;

    // 5. Open math curves BEFORE chevron: a shallow parabola's arms are
    //    straight enough to be stolen as a V chevron. The parabola fit
    //    itself rejects sharp V corners, so real chevrons fall through.
    //    No touch tolerance here (only the smoothing above): loosening
    //    curves would blur the parabola/chevron/line boundaries.
    if (!isClosed && diag >= 18.0 / safeScale && pathLen >= 18.0 / safeScale) {
      final sine = tryFitSineWave(pts, scale: safeScale, shapesMode: true);
      if (sine != null) return sine;
      final dbl =
          tryFitDoubleParabola(pts, scale: safeScale, shapesMode: true);
      if (dbl != null) return dbl;
      final parabola =
          tryFitParabola(pts, scale: safeScale, shapesMode: true);
      if (parabola != null) return parabola;
    }

    // 6. Chevron / arrowhead (<, >, ^, v).
    final chevron = _tryFitChevron(
      pts,
      minArmLen: 12.0 / safeScale,
      scale: safeScale,
      toleranceFactor: toleranceFactor,
    );
    if (chevron != null) return chevron;

    return null;
  }

  /// 0 at the stylus factor (1.0), 1 at the touch factor (1.30).
  /// Lets a threshold move by a fixed amount for touch while staying
  /// exactly at its original value for every existing caller.
  static double _touchAmount(double toleranceFactor) =>
      ((toleranceFactor - 1.0) / 0.30).clamp(0.0, 1.0);

  /// Touch-only cleanup before [recognizeOnLift] evaluates a finger
  /// stroke. Two steps, in this order so the jerk cannot contaminate
  /// its neighbours through the smoothing:
  ///
  /// 1. Trim the lift-off jerk: up to 3 trailing points whose segment
  ///    turns abruptly against the previous segment (cos < 0.55, i.e.
  ///    more than ~57 degrees), as long as the trimmed length stays
  ///    within the last 8% of the stroke. A long final leg (arrow
  ///    wing, chevron arm, brace hook sampled densely) either turns
  ///    gradually or exceeds that budget, so it is kept; a short
  ///    overshoot past a rect/triangle corner is exactly what goes.
  /// 2. 3-point moving-average smoothing, weighted [1, 2, 1] / 4 so
  ///    corners/peaks/tips are rounded less than with a plain mean,
  ///    preserving the first and last points exactly.
  static List<Offset> _prepareTouchLiftPoints(List<Offset> rawPoints) {
    if (rawPoints.length < 8) return rawPoints;
    final pts = List<Offset>.of(rawPoints);
    final trimBudget = _pathLength(pts) * 0.08;
    var trimmedLen = 0.0;
    var trimmed = 0;
    while (trimmed < 3 && pts.length > 8) {
      final lastSeg = pts.last - pts[pts.length - 2];
      final prevSeg = pts[pts.length - 2] - pts[pts.length - 3];
      final lastLen = lastSeg.distance;
      if (lastLen < 1e-6) {
        // Duplicate lift-off sample: no geometry, just drop it.
        pts.removeLast();
        trimmed++;
        continue;
      }
      if (trimmedLen + lastLen > trimBudget) break;
      final prevLen = prevSeg.distance;
      if (prevLen < 1e-6) break;
      final cos = (lastSeg.dx * prevSeg.dx + lastSeg.dy * prevSeg.dy) /
          (lastLen * prevLen);
      if (cos >= 0.55) break;
      trimmedLen += lastLen;
      pts.removeLast();
      trimmed++;
    }
    if (pts.length < 5) return pts;
    return [
      pts.first,
      for (int i = 1; i < pts.length - 1; i++)
        (pts[i - 1] + pts[i] * 2.0 + pts[i + 1]) / 4.0,
      pts.last,
    ];
  }

  /// Closed-shape fit shared by Shapes Mode and Hold-to-Snap: micro-AI
  /// classification (scale-invariant features) with geometric fallbacks
  /// so a crisp small circle/square/triangle converts even when the AI
  /// is borderline. All absolute tolerances are screen px / [safeScale].
  static DetectedShape? _fitClosedShape(
    List<Offset> rawPoints,
    Rect bounds,
    double diag,
    double safeScale, {
    double toleranceFactor = 1.0,
  }) {
    final pathLen = _pathLength(rawPoints);
    final pred = ShapeAI.predict(rawPoints, minConfidence: 0.68);
    switch (pred.kind) {
      case ShapeKind.oval:
        final oval = _tryFitOvalOrCircle(rawPoints, bounds,
            scale: safeScale, toleranceFactor: toleranceFactor);
        if (oval != null) return oval;
      case ShapeKind.rect:
        final rect = _fitRect(rawPoints, bounds, diag, pathLen, safeScale,
            toleranceFactor: toleranceFactor);
        if (rect != null) return rect;
      case ShapeKind.triangle:
        final tri = _tryFitStrictTriangle(rawPoints, diag,
            scale: safeScale, toleranceFactor: toleranceFactor);
        if (tri != null) return tri;
      case ShapeKind.line:
      case ShapeKind.arrow:
      case ShapeKind.none:
        break;
    }
    // Geometric fallbacks, most specific first.
    final tri = _tryFitStrictTriangle(rawPoints, diag,
        scale: safeScale, toleranceFactor: toleranceFactor);
    if (tri != null) return tri;
    final rect = _fitRect(rawPoints, bounds, diag, pathLen, safeScale,
        toleranceFactor: toleranceFactor);
    if (rect != null) return rect;
    return _tryFitOvalOrCircle(rawPoints, bounds,
        scale: safeScale, toleranceFactor: toleranceFactor);
  }

  static DetectedRect? _fitRect(
    List<Offset> rawPoints,
    Rect bounds,
    double diag,
    double pathLen,
    double safeScale, {
    double toleranceFactor = 1.0,
  }) {
    if (bounds.width < 8.0 / safeScale || bounds.height < 8.0 / safeScale) {
      return null;
    }
    final perim = 2.0 * (bounds.width + bounds.height);
    final ratio = pathLen / math.max(1.0 / safeScale, perim);
    // Touch: a finger rect may stop short of closing (ratio a bit
    // under 0.78) or wobble its perimeter longer (up to ~1.43).
    // Human perimeter: stopping short of the closing corner drops
    // the ratio toward ~0.70; overshooting a corner and wobbling
    // pushes it toward ~1.45. Circle perimeter ratio is ~0.785, so
    // this gate alone never decides: corner coverage below does.
    if (ratio < 0.68 || ratio > 1.45) {
      return null;
    }
    if (!_fitsRectEdgesStrictly(rawPoints, bounds, diag,
            scale: safeScale, toleranceFactor: toleranceFactor) &&
        !_fitsRectEdgesHuman(rawPoints, bounds, diag, scale: safeScale)) {
      return null;
    }
    final w = bounds.width;
    final h = bounds.height;
    final aspect = w / math.max(1e-6, h);
    if (aspect >= 0.85 && aspect <= 1.18) {
      final side = (w + h) * 0.5;
      return DetectedRect(
        Rect.fromCenter(center: bounds.center, width: side, height: side),
      );
    }
    return DetectedRect(bounds);
  }

  /// Detects a single-stroke arrow: a straight shaft from [start] to the
  /// farthest point [tip], followed by a barbed arrowhead folding back from [tip].
  static DetectedArrow? _tryFitSingleStrokeArrow(
    List<Offset> rawPoints, {
    required double minShaftLen,
    double scale = 1.0,
    double toleranceFactor = 1.0,
  }) {
    final safeScale = scale.clamp(0.10, 10.0);
    if (rawPoints.length < 6) return null;

    final start = rawPoints.first;
    var maxDist = 0.0;
    for (int i = 1; i < rawPoints.length; i++) {
      final d = (rawPoints[i] - start).distance;
      if (d > maxDist) maxDist = d;
    }
    // Use the FIRST peak near maxDist as the arrow tip: when drawing a
    // 1-stroke arrow (shaft -> wing1 -> back to tip -> wing2), returning
    // to the tip can slightly overshoot by 1-2px of wobble, which would
    // otherwise swallow wing1 into the shaft and drop twoWings.
    final peakFloor = maxDist - math.max(12.0 / safeScale, maxDist * 0.08);
    int tipIdx = 0;
    double shaftLen = 0.0;
    var enteredPeak = false;
    for (int i = 1; i < rawPoints.length; i++) {
      final d = (rawPoints[i] - start).distance;
      if (d >= peakFloor) {
        enteredPeak = true;
        if (d > shaftLen) {
          shaftLen = d;
          tipIdx = i;
        }
      } else if (enteredPeak) {
        break;
      }
    }

    // Must have a meaningful shaft and an arrowhead drawn after reaching the tip
    if (shaftLen < minShaftLen) return null;
    if (tipIdx < 2 || tipIdx >= rawPoints.length - 2) return null;

    final tip = rawPoints[tipIdx];
    final shaftPts = rawPoints.sublist(0, tipIdx + 1);
    final shaftPathLen = _pathLength(shaftPts);
    if (shaftPathLen <= 0.0 ||
        (shaftLen / shaftPathLen) < 0.80 / math.min(toleranceFactor, 1.07)) {
      return null;
    }

    final maxShaftDev = math.max(10.0 / safeScale, shaftLen * 0.15) *
        math.min(toleranceFactor, 1.25);
    for (int i = 1; i < tipIdx; i++) {
      if (distPointToSegment(rawPoints[i], start, tip) > maxShaftDev) {
        return null;
      }
    }

    // Analyze arrowhead segment after tip
    final headPts = rawPoints.sublist(tipIdx);
    final headPathLen = _pathLength(headPts);
    if (headPathLen < math.max(8.0 / safeScale, shaftLen * 0.07)) return null;
    if (headPathLen > shaftLen * 1.25 * math.min(toleranceFactor, 1.12)) {
      return null;
    }

    final dir = _normalize(tip - start);
    final maxHeadRadius = math.max(64.0 / safeScale, shaftLen * 0.70);
    double maxLateral = 0.0;
    double minBackProj = 0.0;

    for (int i = 1; i < headPts.length; i++) {
      final rel = headPts[i] - tip;
      if (rel.distance > maxHeadRadius) return null;
      final projAlongShaft = rel.dx * dir.dx + rel.dy * dir.dy;
      if (projAlongShaft < minBackProj) minBackProj = projAlongShaft;
      final lateral = (rel.dx * dir.dy - rel.dy * dir.dx).abs();
      if (lateral > maxLateral) maxLateral = lateral;
    }

    // Arrowhead must fold backward from tip and flare laterally off the shaft
    if (minBackProj > -math.max(4.0 / safeScale, shaftLen * 0.04)) return null;
    if (maxLateral < math.max(4.0 / safeScale, shaftLen * 0.04)) return null;

    // A lone '<' must stay a chevron, never become an arrow. In a '<'
    // the "shaft" is just the first arm and the "head" is the second
    // arm, so both are about the same length. A real one-stroke arrow
    // ('<-') has a shaft that clearly dominates the head, or a head
    // with points on BOTH sides of the shaft axis (two wings).
    var headSidePos = false;
    var headSideNeg = false;
    for (int i = 1; i < headPts.length; i++) {
      final rel = headPts[i] - tip;
      final lateral = rel.dx * dir.dy - rel.dy * dir.dx;
      if (lateral > shaftLen * 0.05) headSidePos = true;
      if (lateral < -shaftLen * 0.05) headSideNeg = true;
    }
    final twoWings = headSidePos && headSideNeg;
    if (!twoWings) return null;

    return DetectedArrow(start, snapAngle(start, tip, scale: safeScale));
  }

  /// Recognizes 2-stroke (shaft + V-head in either order) or 3-stroke
  /// (shaft + wing1 + wing2) hand-drawn arrows. The match carries both
  /// the canonical shaft endpoints `tail -> tip` (for the opt-in arrow
  /// mold) and the head exactly as drawn (`arm1`/`headTip`/`arm2`),
  /// which is what gets connected by default.
  /// Maximum time between the first and last stroke of a multi-stroke
  /// arrow. A line drawn next to an old '<' must NOT become an arrow:
  /// shaft and head have to be drawn as one gesture, within 5 seconds.
  static const arrowStrokeWindow = Duration(seconds: 5);

  static bool _withinArrowWindow(List<DateTime?>? times, int count) {
    if (times == null) return true; // legacy callers/tests without times
    if (times.length < count) return false;
    final used = times.sublist(times.length - count);
    if (used.any((t) => t == null)) return false;
    var earliest = used.first!;
    var latest = used.first!;
    for (final t in used) {
      if (t!.isBefore(earliest)) earliest = t;
      if (t.isAfter(latest)) latest = t;
    }
    return latest.difference(earliest) <= arrowStrokeWindow;
  }

  static MultiStrokeArrowMatch? tryRecognizeMultiStrokeArrow(
    List<List<Offset>> recentStrokes, {
    double scale = 1.0,
    List<DateTime?>? strokeTimes,
  }) {
    if (recentStrokes.length < 2) return null;
    final safeScale = scale.clamp(0.10, 10.0);
    final minShaftLen = 20.0 / safeScale;
    final minWingLen = 6.0 / safeScale;
    bool hasDelimiter(List<List<Offset>> strokes) {
      for (final stroke in strokes) {
        if (tryFitDelimiter(stroke, scale: safeScale, shapesMode: true) !=
            null) {
          return true;
        }
      }
      return false;
    }

    // 1. Check 3-stroke arrow: [shaft, wing1, wing2]
    if (recentStrokes.length >= 3 && _withinArrowWindow(strokeTimes, 3)) {
      final s0 = recentStrokes[recentStrokes.length - 3];
      final s1 = recentStrokes[recentStrokes.length - 2];
      final s2 = recentStrokes[recentStrokes.length - 1];
      if (!hasDelimiter([s0, s1, s2])) {
        final shaft = _tryFitStraightSegment(s0, minLen: minShaftLen, scale: safeScale);
        final w1 = _tryFitStraightSegment(s1, minLen: minWingLen, scale: safeScale);
        final w2 = _tryFitStraightSegment(s2, minLen: minWingLen, scale: safeScale);
        if (shaft != null && w1 != null && w2 != null) {
          final (pA, pB) = shaft;
          final shaftLen = (pB - pA).distance;
          final w1Len = (w1.$2 - w1.$1).distance;
          final w2Len = (w2.$2 - w2.$1).distance;
          if (w1Len <= shaftLen * 0.95 && w2Len <= shaftLen * 0.95) {
            final tipTol = math.max(36.0 / safeScale, shaftLen * 0.22);
            for (final (tail, tip) in [(pA, pB), (pB, pA)]) {
              final u = _normalize(tip - tail);
              final back = Offset(-u.dx, -u.dy);
              final d1a = (w1.$1 - tip).distance;
              final d1b = (w1.$2 - tip).distance;
              final near1Dist = math.min(d1a, d1b);
              final near1 = d1a <= d1b ? w1.$1 : w1.$2;
              final far1 = d1a <= d1b ? w1.$2 : w1.$1;

              final d2a = (w2.$1 - tip).distance;
              final d2b = (w2.$2 - tip).distance;
              final near2Dist = math.min(d2a, d2b);
              final near2 = d2a <= d2b ? w2.$1 : w2.$2;
              final far2 = d2a <= d2b ? w2.$2 : w2.$1;

              if (near1Dist <= tipTol && near2Dist <= tipTol) {
                final minW = math.min(w1Len, w2Len);
                final maxW = math.max(w1Len, w2Len);
                if (minW / maxW < 0.22) continue;
                final v1 = far1 - tip;
                final v2 = far2 - tip;
                final dot1 = v1.dx * back.dx + v1.dy * back.dy;
                final dot2 = v2.dx * back.dx + v2.dy * back.dy;
                final cross1 = u.dx * v1.dy - u.dy * v1.dx;
                final cross2 = u.dx * v2.dy - u.dy * v2.dx;
                final wingCos =
                    (v1.dx * v2.dx + v1.dy * v2.dy) / (w1Len * w2Len);
                // Reject T-bars / collinear wings (wingCos <= -0.82) and L/K/7 shapes
                if (dot1 > w1Len * 0.12 &&
                    dot2 > w2Len * 0.12 &&
                    wingCos > -0.93 &&
                    cross1 * cross2 < 0) {
                  return MultiStrokeArrowMatch(
                    tail: tail,
                    tip: snapAngle(tail, tip, scale: safeScale),
                    arm1: far1,
                    headTip: (near1 + near2) / 2,
                    arm2: far2,
                    consumedStrokeCount: 3,
                  );
                }
              }
            }
          }
        }
      }
    }

    // 2. Check 2-stroke arrow: [shaft, V-head] or [V-head, shaft]
    if (!_withinArrowWindow(strokeTimes, 2)) return null;
    final prev = recentStrokes[recentStrokes.length - 2];
    final curr = recentStrokes[recentStrokes.length - 1];
    if (hasDelimiter([prev, curr])) return null;
    final match =
        _matchShaftAndVHead(prev, curr, safeScale: safeScale, minShaftLen: minShaftLen, minArmLen: minWingLen) ??
        _matchShaftAndVHead(curr, prev, safeScale: safeScale, minShaftLen: minShaftLen, minArmLen: minWingLen);
    return match;
  }

  static MultiStrokeArrowMatch? _matchShaftAndVHead(
    List<Offset> shaftPts,
    List<Offset> headPts, {
    required double safeScale,
    required double minShaftLen,
    required double minArmLen,
  }) {
    final shaft = _tryFitStraightSegment(shaftPts, minLen: minShaftLen, scale: safeScale);
    if (shaft == null) return null;
    final head = _tryExtractVHeadArms(headPts, minArmLen: minArmLen);
    if (head == null) return null;

    final (pA, pB) = shaft;
    final shaftLen = (pB - pA).distance;
    final (arm1, vertex, arm2) = head;
    final arm1Len = (arm1 - vertex).distance;
    final arm2Len = (arm2 - vertex).distance;
    if (arm1Len > shaftLen * 0.95 || arm2Len > shaftLen * 0.95) return null;

    final tipTol = math.max(36.0 / safeScale, shaftLen * 0.22);
    final dA = (vertex - pA).distance;
    final dB = (vertex - pB).distance;
    final Offset tail;
    final Offset tip;
    if (dB <= dA && dB <= tipTol) {
      tail = pA;
      tip = pB;
    } else if (dA <= tipTol) {
      tail = pB;
      tip = pA;
    } else {
      return null;
    }

    final u = _normalize(tip - tail);
    final back = Offset(-u.dx, -u.dy);
    final v1 = arm1 - vertex;
    final v2 = arm2 - vertex;
    final minArm = math.min(arm1Len, arm2Len);
    final maxArm = math.max(arm1Len, arm2Len);
    if (minArm / maxArm < 0.22) return null;
    final dot1 = v1.dx * back.dx + v1.dy * back.dy;
    final dot2 = v2.dx * back.dx + v2.dy * back.dy;
    final cross1 = u.dx * v1.dy - u.dy * v1.dx;
    final cross2 = u.dx * v2.dy - u.dy * v2.dx;
    final wingCos = (v1.dx * v2.dx + v1.dy * v2.dy) / (arm1Len * arm2Len);
    // Reject T-bars (nearly collinear wings), L/7 corners, and K stems
    if (dot1 > arm1Len * 0.12 &&
        dot2 > arm2Len * 0.12 &&
        wingCos > -0.93 &&
        cross1 * cross2 < 0) {
      return MultiStrokeArrowMatch(
        tail: tail,
        tip: snapAngle(tail, tip, scale: safeScale),
        arm1: arm1,
        headTip: vertex,
        arm2: arm2,
        consumedStrokeCount: 2,
      );
    }
    return null;
  }

  static (Offset, Offset)? _tryFitStraightSegment(
    List<Offset> pts, {
    required double minLen,
    double scale = 1.0,
  }) {
    final safeScale = scale.clamp(0.10, 10.0);
    if (pts.length < 2) return null;
    final a = pts.first;
    final b = pts.last;
    final chord = (b - a).distance;
    if (chord < minLen) return null;
    final pathLen = _pathLength(pts);
    if (pathLen <= 1e-6 || (chord / pathLen) < 0.55) return null;
    final maxPerp = math.max(9.0 / safeScale, chord * 0.20);
    for (int i = 1; i < pts.length - 1; i++) {
      if (distPointToSegment(pts[i], a, b) > maxPerp) return null;
    }
    return (a, b);
  }

  static (Offset, Offset, Offset)? _tryExtractVHeadArms(
    List<Offset> pts, {
    required double minArmLen,
  }) {
    if (pts.length < 3) return null;
    final start = pts.first;
    final end = pts.last;
    if ((end - start).distance < minArmLen * 0.35) return null;
    int tipIdx = -1;
    double maxPerp = 0.0;
    for (int i = 1; i < pts.length - 1; i++) {
      final d = distPointToSegment(pts[i], start, end);
      if (d > maxPerp) {
        maxPerp = d;
        tipIdx = i;
      }
    }
    if (tipIdx <= 0 || tipIdx >= pts.length - 1) return null;
    final tip = pts[tipIdx];
    final arm1Len = (tip - start).distance;
    final arm2Len = (end - tip).distance;
    if (arm1Len < minArmLen || arm2Len < minArmLen) return null;

    final arm1Path = _pathLength(pts.sublist(0, tipIdx + 1));
    final arm2Path = _pathLength(pts.sublist(tipIdx));
    if (arm1Path <= 1e-6 || arm2Path <= 1e-6) return null;
    if (arm1Len / arm1Path < 0.70 || arm2Len / arm2Path < 0.70) return null;
    return (start, tip, end);
  }

  /// Detects an open chevron / arrowhead (`<`, `>`, `^`, `v`, or rotated)
  /// formed by two straight arms meeting at a corner vertex [tip].
  static DetectedChevron? _tryFitChevron(
    List<Offset> rawPoints, {
    required double minArmLen,
    double scale = 1.0,
    double toleranceFactor = 1.0,
  }) {
    final safeScale = scale.clamp(0.10, 10.0);
    if (rawPoints.length < 5) return null;

    final start = rawPoints.first;
    final end = rawPoints.last;
    final openGap = (end - start).distance;
    // Must be open (not a closed triangle/circle)
    if (openGap < minArmLen * 0.45) return null;

    // Find vertex with maximum perpendicular distance from chord start->end
    int tipIdx = -1;
    double maxPerp = 0.0;
    for (int i = 1; i < rawPoints.length - 1; i++) {
      final d = distPointToSegment(rawPoints[i], start, end);
      if (d > maxPerp) {
        maxPerp = d;
        tipIdx = i;
      }
    }
    if (tipIdx <= 1 || tipIdx >= rawPoints.length - 2) return null;

    final tip = rawPoints[tipIdx];
    final arm1Len = (tip - start).distance;
    final arm2Len = (end - tip).distance;
    if (arm1Len < minArmLen || arm2Len < minArmLen) return null;

    // Arms should be reasonably balanced (prevents long shafts with tiny hooks)
    final minArm = math.min(arm1Len, arm2Len);
    final maxArm = math.max(arm1Len, arm2Len);
    if (minArm / maxArm < 0.26) return null;

    // Corner angle between ~25° and ~130°
    final u1 = _normalize(start - tip);
    final u2 = _normalize(end - tip);
    final dot = u1.dx * u2.dx + u1.dy * u2.dy;
    if (dot < -0.65 || dot > 0.90) return null;

    // Both arms must be straight
    final arm1Pts = rawPoints.sublist(0, tipIdx + 1);
    final arm2Pts = rawPoints.sublist(tipIdx);
    final arm1Path = _pathLength(arm1Pts);
    final arm2Path = _pathLength(arm2Pts);
    if (arm1Path <= 0.0 || arm2Path <= 0.0) return null;
    final minArmStraightness = 0.82 / math.min(toleranceFactor, 1.04);
    if (arm1Len / arm1Path < minArmStraightness ||
        arm2Len / arm2Path < minArmStraightness) {
      return null;
    }

    // A parabola arm bulges away from its chord segment; a '<' arm is
    // straight. 8% (was 12%) keeps smooth curves out of the chevron.
    final maxDev1 = math.max(5.0 / safeScale, arm1Len * 0.08) *
        math.min(toleranceFactor, 1.20);
    for (int i = 1; i < tipIdx; i++) {
      if (distPointToSegment(rawPoints[i], start, tip) > maxDev1) return null;
    }
    final maxDev2 = math.max(5.0 / safeScale, arm2Len * 0.08) *
        math.min(toleranceFactor, 1.20);
    for (int i = tipIdx + 1; i < rawPoints.length - 1; i++) {
      if (distPointToSegment(rawPoints[i], tip, end) > maxDev2) return null;
    }

    return symmetrizeChevron(start, tip, end);
  }

  /// Normalizes a chevron (`<`, `>`, `^`, `v`) so both arms have identical
  /// length `L = (|A-V| + |B-V|) / 2`, symmetric half-angle `theta` clamped to
  /// `[22°, 65°]`, and bisector softly snapped within `12°` to H/V/45° axes.
  static DetectedChevron symmetrizeChevron(
    Offset rawArm1,
    Offset tip,
    Offset rawArm2,
  ) {
    final v1 = rawArm1 - tip;
    final v2 = rawArm2 - tip;
    final len1 = v1.distance;
    final len2 = v2.distance;
    final avgLen = (len1 + len2) * 0.5;
    if (avgLen <= 1e-6) return DetectedChevron(rawArm1, tip, rawArm2);

    final u1 = _normalize(v1);
    final u2 = _normalize(v2);
    final bisectorRaw = u1 + u2;
    if (bisectorRaw.distance <= 1e-6) {
      return DetectedChevron(rawArm1, tip, rawArm2);
    }

    final b = _normalize(bisectorRaw);
    double bisectorAngle = math.atan2(b.dy, b.dx);
    const axisStep = math.pi / 4.0; // horizontal, vertical, and 45° diagonals
    const snapTolerance = 12.0 * math.pi / 180.0;
    final nearestAxis = (bisectorAngle / axisStep).round() * axisStep;
    if ((bisectorAngle - nearestAxis).abs() <= snapTolerance) {
      bisectorAngle = nearestAxis;
    }

    final dot = (u1.dx * u2.dx + u1.dy * u2.dy).clamp(-1.0, 1.0);
    const minTheta = 22.0 * math.pi / 180.0;
    const maxTheta = 65.0 * math.pi / 180.0;
    final theta = (math.acos(dot) * 0.5).clamp(minTheta, maxTheta);

    final snappedB = Offset(math.cos(bisectorAngle), math.sin(bisectorAngle));
    final cross = snappedB.dx * u1.dy - snappedB.dy * u1.dx;
    final sign = cross >= 0 ? 1.0 : -1.0;

    final ang1 = bisectorAngle + sign * theta;
    final ang2 = bisectorAngle - sign * theta;
    final symArm1 = Offset(
      tip.dx + math.cos(ang1) * avgLen,
      tip.dy + math.sin(ang1) * avgLen,
    );
    final symArm2 = Offset(
      tip.dx + math.cos(ang2) * avgLen,
      tip.dy + math.sin(ang2) * avgLen,
    );
    return DetectedChevron(symArm1, tip, symArm2);
  }


  /// Looser rect fit for a hand-drawn square/rect: bowed sides and a
  /// corner overshoot may stray farther from the ideal edges than
  /// [_fitsRectEdgesStrictly] allows, but a real rect still visits
  /// all four corners and keeps most points near an edge. Corner
  /// tolerance MUST stay below 0.146*diag: that is exactly how near
  /// an inscribed circle gets to the corners, so anything wider
  /// steals circles/ovals whose ShapeAI confidence fell under 0.68.
  /// A triangle misses one corner entirely.
  static bool _fitsRectEdgesHuman(
    List<Offset> pts,
    Rect bounds,
    double diag, {
    double scale = 1.0,
  }) {
    final safeScale = scale.clamp(0.10, 10.0);
    if (pts.length < 8) return false;
    final corners = [
      bounds.topLeft,
      bounds.topRight,
      bounds.bottomRight,
      bounds.bottomLeft,
    ];
    // 0.12*diag with a small absolute floor, hard-capped at
    // 0.135*diag so the floor can never cross the circle's
    // 0.146*diag corner distance on small shapes.
    final cornerTol = math.min(
      math.max(10.0 / safeScale, diag * 0.12),
      diag * 0.135,
    );
    for (final corner in corners) {
      var nearest = double.infinity;
      for (final p in pts) {
        nearest = math.min(nearest, (p - corner).distance);
      }
      if (nearest > cornerTol) return false;
    }
    final nearTol = math.max(12.0 / safeScale, diag * 0.10);
    final maxTol = math.max(20.0 / safeScale, diag * 0.18);
    var near = 0;
    var sumDist = 0.0;
    var sumEllipseErr = 0.0;
    var sumRectErr = 0.0;
    final rx = bounds.width * 0.5;
    final ry = bounds.height * 0.5;
    for (final p in pts) {
      if (rx > 0 && ry > 0) {
        final nx = (p.dx - bounds.center.dx) / rx;
        final ny = (p.dy - bounds.center.dy) / ry;
        sumEllipseErr += (_hypot(nx, ny) - 1.0).abs();
        sumRectErr +=
            math.min((1.0 - nx.abs()).abs(), (1.0 - ny.abs()).abs());
      }
      final d = math.min(
        math.min(
          distPointToSegment(p, bounds.topLeft, bounds.topRight),
          distPointToSegment(p, bounds.topRight, bounds.bottomRight),
        ),
        math.min(
          distPointToSegment(p, bounds.bottomRight, bounds.bottomLeft),
          distPointToSegment(p, bounds.bottomLeft, bounds.topLeft),
        ),
      );
      if (d > maxTol) return false;
      if (d <= nearTol) near++;
      sumDist += d;
    }
    if (near / pts.length < 0.82) return false;
    // Ellipse guard: if it fits an ellipse clearly better than the
    // rect edges, it is a circle/oval, never a human rect. Same
    // comparison _tryFitOvalOrCircle uses, mirrored.
    final ellipseErr = sumEllipseErr / pts.length;
    final rectErr = sumRectErr / pts.length;
    if (ellipseErr < 0.20 && ellipseErr < rectErr * 0.95) return false;
    return (sumDist / pts.length) <=
        math.max(7.0 / safeScale, diag * 0.065);
  }

  static bool _fitsRectEdgesStrictly(
    List<Offset> pts,
    Rect bounds,
    double diag, {
    double scale = 1.0,
    double toleranceFactor = 1.0,
  }) {
    final safeScale = scale.clamp(0.10, 10.0);
    // Capped at 1.15, not the full touch 1.30: a circle's farthest
    // point sits ~0.146 * side from the rect edges (diag * 0.103 for
    // a square), so 0.08 * 1.15 = 0.092 of diag still rejects it and
    // a finger oval cannot be stolen as a rectangle.
    final edgeFactor = math.min(toleranceFactor, 1.15);
    final maxAllowed = math.max(9.0 / safeScale, diag * 0.08) * edgeFactor;
    double sumDist = 0.0;
    for (final p in pts) {
      final dTop = distPointToSegment(p, bounds.topLeft, bounds.topRight);
      final dRight = distPointToSegment(p, bounds.topRight, bounds.bottomRight);
      final dBottom = distPointToSegment(
        p,
        bounds.bottomRight,
        bounds.bottomLeft,
      );
      final dLeft = distPointToSegment(p, bounds.bottomLeft, bounds.topLeft);
      final d = math.min(math.min(dTop, dRight), math.min(dBottom, dLeft));
      if (d > maxAllowed) return false;
      sumDist += d;
    }
    return (sumDist / pts.length) <=
        math.max(4.5 / safeScale, diag * 0.04) * edgeFactor;
  }

  static DetectedPolygon? _tryFitStrictTriangle(
    List<Offset> rawPoints,
    double diag, {
    double scale = 1.0,
    double toleranceFactor = 1.0,
  }) {
    final safeScale = scale.clamp(0.10, 10.0);
    final edgeFactor = math.min(toleranceFactor, 1.25);
    final sampled = _resample(rawPoints, 64);
    final simplified =
        _rdp(sampled, math.max(6.0 / safeScale, diag * 0.06) * edgeFactor);
    final verts = _extractCleanClosedVertices(simplified, diag);
    if (verts.length < 3 || verts.length > 4) return null;
    final triVerts = verts.length == 3 ? verts : _reduceToThreeVertices(verts);
    if (triVerts.length != 3) return null;

    // Every edge must be substantial (non-degenerate triangle)
    final e0 = (triVerts[1] - triVerts[0]).distance;
    final e1 = (triVerts[2] - triVerts[1]).distance;
    final e2 = (triVerts[0] - triVerts[2]).distance;
    final minEdge = diag * 0.30;
    if (e0 < minEdge || e1 < minEdge || e2 < minEdge) return null;

    final maxAllowed = math.max(10.0 / safeScale, diag * 0.08) * edgeFactor;
    double sumDist = 0.0;
    for (final p in rawPoints) {
      final d0 = distPointToSegment(p, triVerts[0], triVerts[1]);
      final d1 = distPointToSegment(p, triVerts[1], triVerts[2]);
      final d2 = distPointToSegment(p, triVerts[2], triVerts[0]);
      final d = math.min(d0, math.min(d1, d2));
      if (d > maxAllowed) return null;
      sumDist += d;
    }
    if ((sumDist / rawPoints.length) >
        math.max(5.0 / safeScale, diag * 0.04) * edgeFactor) {
      return null;
    }
    return DetectedPolygon(triVerts);
  }

  /// Priority order (Shape Pen / explicit Hold-to-Snap):
  /// 1. Closed shapes (`circle`/`oval`, `rect`, `triangle`)
  /// 2. Straight `line`
  /// 3. `arrow`
  /// 4. `sine` (≥ 3 alternating extrema)
  /// 5. `parabola` (1 extremum)
  static DetectedShape? recognize(List<Offset> rawPoints, {double scale = 1.0}) {
    final safeScale = scale.clamp(0.10, 10.0);
    if (rawPoints.length < 2) return null;
    // Scratch-to-erase never snaps, even when holding.
    if (isScratchLike(rawPoints, scale: safeScale)) return null;

    final pathLen = _pathLength(rawPoints);
    final start = rawPoints.first;
    final end = rawPoints.last;
    final chord = (end - start).distance;
    final bounds = rawPoints.length >= 5 ? _computeBounds(rawPoints) : null;
    final diag = bounds != null ? _hypot(bounds.width, bounds.height) : 0.0;

    // 1. Closed shapes first (circle/oval, rect, triangle). Hold keeps
    //    its larger minimum: it coexists with handwriting.
    if (bounds != null &&
        diag >= minShapeSpanPx / safeScale &&
        pathLen >= minShapeSpanPx / safeScale &&
        chord <= diag * 0.30) {
      final closed = _fitClosedShape(rawPoints, bounds, diag, safeScale);
      if (closed != null) return closed;
    }

    // 2. Math delimiters { [ ( before arrow/line/parabola/chevron.
    final delimiter = tryFitDelimiter(rawPoints, scale: safeScale);
    if (delimiter != null) return delimiter;

    // Arrow BEFORE line (see recognizeOnLift).
    final arrowFirst = _tryFitSingleStrokeArrow(
      rawPoints,
      minShaftLen: 32.0 / safeScale,
      scale: safeScale,
    );
    if (arrowFirst != null) return arrowFirst;

    // 3. Straight line (>= 18 screen px, discarding taps)
    if (chord >= holdToSnapMinLineLenPx / safeScale &&
        pathLen >= holdToSnapMinLineLenPx / safeScale &&
        (chord / pathLen) >= 0.90) {
      final maxAllowedPerp = math.max(6.0 / safeScale, chord * 0.08);
      bool allClose = true;
      for (int i = 1; i < rawPoints.length - 1; i++) {
        if (distPointToSegment(rawPoints[i], start, end) > maxAllowedPerp) {
          allClose = false;
          break;
        }
      }
      if (allClose) {
        return DetectedLine(start, snapAngle(start, end, scale: safeScale));
      }
    }

    if (rawPoints.length < 5 || bounds == null) return null;

    // 4. Open math curves BEFORE chevron (see recognizeOnLift).
    if (diag >= 36.0 / safeScale &&
        pathLen >= 36.0 / safeScale &&
        chord > diag * 0.16) {
      final sine = tryFitSineWave(rawPoints, scale: safeScale);
      if (sine != null) return sine;
      final dbl = tryFitDoubleParabola(rawPoints, scale: safeScale);
      if (dbl != null) return dbl;
      final parabola = tryFitParabola(rawPoints, scale: safeScale);
      if (parabola != null) return parabola;
    }

    // 5. Chevron (<, >, ^, v)
    final geomChevron = _tryFitChevron(
      rawPoints,
      minArmLen: 16.0 / safeScale,
      scale: safeScale,
    );
    if (geomChevron != null) return geomChevron;

    if (diag < minShapeSpanPx / safeScale) return null;
    if (pathLen < minShapeSpanPx / safeScale) return null;

    // Fallback Micro-IA classification for open-ish shapes
    final pred = ShapeAI.predict(rawPoints, minConfidence: 0.68);
    switch (pred.kind) {
      case ShapeKind.line:
        if (chord < holdToSnapMinLineLenPx / safeScale ||
            (chord / pathLen) < 0.90) {
          return null;
        }
        final maxAllowedPerp = math.max(8.0 / safeScale, chord * 0.06);
        for (int i = 1; i < rawPoints.length - 1; i++) {
          if (distPointToSegment(rawPoints[i], start, end) > maxAllowedPerp) {
            return null;
          }
        }
        return DetectedLine(start, snapAngle(start, end, scale: safeScale));

      case ShapeKind.arrow:
        Offset tip = end;
        double maxDist = -1.0;
        for (final p in rawPoints) {
          final d = (p - start).distance;
          if (d > maxDist) {
            maxDist = d;
            tip = p;
          }
        }
        return DetectedArrow(start, snapAngle(start, tip, scale: safeScale));

      case ShapeKind.oval:
        return _tryFitOvalOrCircle(rawPoints, bounds, scale: safeScale) ??
            DetectedOval(bounds);

      case ShapeKind.rect:
        return _fitRect(rawPoints, bounds, diag, pathLen, safeScale) ??
            DetectedRect(bounds);

      case ShapeKind.triangle:
        final sampled = _resample(rawPoints, 64);
        final simplified =
            _rdp(sampled, math.max(6.0 / safeScale, diag * 0.06));
        final verts = _extractCleanClosedVertices(simplified, diag);
        if (verts.length < 3) return null;
        if (verts.length == 3) return DetectedPolygon(verts);
        return DetectedPolygon(_reduceToThreeVertices(verts));

      case ShapeKind.none:
        return null;
    }
  }

  /// Solves a 3x3 linear system `A * x = b` via Gaussian elimination with
  /// partial pivoting. Returns `null` when singular/ill-conditioned.
  static List<double>? _solve3x3(List<List<double>> a, List<double> b) {
    final m = [
      [a[0][0], a[0][1], a[0][2], b[0]],
      [a[1][0], a[1][1], a[1][2], b[1]],
      [a[2][0], a[2][1], a[2][2], b[2]],
    ];
    for (int col = 0; col < 3; col++) {
      int pivot = col;
      double maxVal = m[col][col].abs();
      for (int row = col + 1; row < 3; row++) {
        final v = m[row][col].abs();
        if (v > maxVal) {
          maxVal = v;
          pivot = row;
        }
      }
      if (maxVal < 1e-10) return null;
      if (pivot != col) {
        final tmp = m[col];
        m[col] = m[pivot];
        m[pivot] = tmp;
      }
      final div = m[col][col];
      for (int j = col; j < 4; j++) {
        m[col][j] /= div;
      }
      for (int row = 0; row < 3; row++) {
        if (row == col) continue;
        final factor = m[row][col];
        for (int j = col; j < 4; j++) {
          m[row][j] -= factor * m[col][j];
        }
      }
    }
    return [m[0][3], m[1][3], m[2][3]];
  }

  /// Downsamples a raw point list to at most [maxPoints] evenly spaced samples
  /// so curve fitting is always bounded in time and memory on high-Hz styluses.
  static List<Offset> _downsamplePoints(List<Offset> pts, {int maxPoints = 160}) {
    if (pts.length <= maxPoints) return pts;
    final out = <Offset>[];
    final step = (pts.length - 1) / (maxPoints - 1);
    for (int i = 0; i < maxPoints; i++) {
      out.add(pts[(i * step).round().clamp(0, pts.length - 1)]);
    }
    return out;
  }


  /// Scratch-to-erase scribble: many rapid direction reversals along
  /// the main axis, or many self-crossings. Such a stroke must erase
  /// (or stay ink), never snap into a sine/parabola.
  static bool isScratchLike(List<Offset> rawPoints, {double scale = 1.0}) {
    final safeScale = scale.clamp(0.10, 10.0);
    if (rawPoints.length < 8) return false;
    final pts = _downsamplePoints(rawPoints, maxPoints: 120);
    final bounds = _computeBounds(pts);
    final horizontal = bounds.width >= bounds.height;
    final span = horizontal ? bounds.width : bounds.height;
    if (span <= 0) return false;
    // Hysteresis prevents 1-2px hand jitter near a parabola apex or
    // smooth bowed square edges from counting as scribble reversals,
    // while keeping dense noisy scribbles and tachados rejected.
    final hyst = math.max(3.5 / safeScale, span * 0.035);
    var reversals = 0;
    var lastSign = 0;
    var extremum = horizontal ? pts.first.dx : pts.first.dy;
    var backtrack = 0.0;
    var forward = 0.0;
    for (int i = 1; i < pts.length; i++) {
      final cur = horizontal ? pts[i].dx : pts[i].dy;
      final prev = horizontal ? pts[i - 1].dx : pts[i - 1].dy;
      final step = cur - prev;
      if (step > 0) {
        forward += step;
      } else if (step < 0) {
        backtrack += -step;
      }
      if (lastSign == 0) {
        if ((cur - extremum).abs() >= hyst) {
          lastSign = cur > extremum ? 1 : -1;
          extremum = cur;
        }
      } else if (lastSign > 0) {
        if (cur > extremum) {
          extremum = cur;
        } else if (extremum - cur >= hyst) {
          reversals++;
          lastSign = -1;
          extremum = cur;
        }
      } else {
        if (cur < extremum) {
          extremum = cur;
        } else if (cur - extremum >= hyst) {
          reversals++;
          lastSign = 1;
          extremum = cur;
        }
      }
    }
    // Tachado: goes back over itself several times (direction-symmetric).
    final reverseTravel = math.min(forward, backtrack);
    return reversals >= 4 && reverseTravel > span * 0.8;
  }

  /// Two same-side parabolas in one stroke (\u222a\u222a or \u2229\u2229, like |sin x|):
  /// two apexes on the same side with a junction extremum between them
  /// (a local max at the top of \u222a\u222a, a local min under \u2229\u2229).
  /// Returns a [DetectedSine] whose points carry that junction, so the
  /// editable shape exposes it as a handle.
  static DetectedSine? tryFitDoubleParabola(List<Offset> rawPoints,
      {double scale = 1.0, bool shapesMode = false}) {
    final safeScale = scale.clamp(0.10, 10.0);
    if (rawPoints.length < 18) return null;
    if (isScratchLike(rawPoints, scale: safeScale)) return null;
    final pts = _downsamplePoints(rawPoints, maxPoints: 160);
    final start = pts.first;
    final end = pts.last;
    final axis = end - start;
    final axisLen = axis.distance;
    if (axisLen < (shapesMode ? 48.0 : 80.0) / safeScale) return null;
    final u = axis / axisLen;
    final perp = Offset(-u.dy, u.dx);
    final sArr = <double>[];
    final vArr = <double>[];
    for (final p in pts) {
      final rel = p - start;
      sArr.add(rel.dx * u.dx + rel.dy * u.dy);
      vArr.add(rel.dx * perp.dx + rel.dy * perp.dy);
    }
    // Mostly monotonic along the axis.
    var mono = 0, total = 0;
    for (int i = 1; i < sArr.length; i++) {
      final ds = sArr[i] - sArr[i - 1];
      if (ds.abs() < 1e-4) continue;
      total++;
      if (ds >= -axisLen * 0.02) mono++;
    }
    if (total < 8 || mono / total < 0.85) return null;
    final vMin = vArr.reduce(math.min);
    final vMax = vArr.reduce(math.max);
    final vSpan = vMax - vMin;
    if (vSpan < (shapesMode ? 12.0 : 24.0) / safeScale) return null;
    // Smooth v.
    final n = vArr.length;
    final sm = List<double>.filled(n, 0.0);
    for (int i = 0; i < n; i++) {
      sm[i] = (vArr[math.max(0, i - 1)] + 2 * vArr[i] + vArr[math.min(n - 1, i + 1)]) / 4;
    }
    // Apex side: whichever extreme is farther from the chord (v=0 at ends).
    final apexIsMax = vMax.abs() >= vMin.abs();
    bool isApex(int i) => apexIsMax
        ? sm[i] >= sm[i - 1] && sm[i] >= sm[i + 1] && sm[i] > vSpan * 0.55 + vMin
        : sm[i] <= sm[i - 1] && sm[i] <= sm[i + 1] && sm[i] < vMax - vSpan * 0.55;
    final apexIdx = <int>[];
    for (int i = 1; i < n - 1; i++) {
      if (!isApex(i)) continue;
      if (apexIdx.isNotEmpty && (sArr[i] - sArr[apexIdx.last]).abs() < axisLen * 0.18) {
        final better = apexIsMax ? sm[i] > sm[apexIdx.last] : sm[i] < sm[apexIdx.last];
        if (better) apexIdx[apexIdx.length - 1] = i;
      } else {
        apexIdx.add(i);
      }
    }
    if (apexIdx.length != 2) return null;
    // Junction: opposite extremum between the apexes, near the chord.
    var jIdx = -1;
    var jVal = apexIsMax ? double.infinity : double.negativeInfinity;
    for (int i = apexIdx[0]; i <= apexIdx[1]; i++) {
      if (apexIsMax ? sm[i] < jVal : sm[i] > jVal) {
        jVal = sm[i];
        jIdx = i;
      }
    }
    if (jIdx <= apexIdx[0] || jIdx >= apexIdx[1]) return null;
    // Junction must come back at least 45% of the depth toward the chord.
    final depth = apexIsMax ? vMax - jVal : jVal - vMin;
    if (depth < vSpan * 0.45) return null;
    // Rebuild as two symmetric parabolas anchored continuously at the junction jS.
    Offset world(double s, double v) => start + u * s + perp * v;
    final out = <Offset>[];
    final jS = sArr[jIdx];
    final h1 = math.max(1e-6, jS - sArr[apexIdx[0]]);
    final apexS0 = jS - h1;
    final apexV0 = sm[apexIdx[0]];
    for (int i = 0; i <= 28; i++) {
      final t = i / 28;
      final s = (jS - 2 * h1) + 2 * h1 * t;
      final x = (s - apexS0) / h1;
      final v = apexV0 + (jVal - apexV0) * x * x;
      out.add(world(s, v));
    }
    final h2 = math.max(1e-6, sArr[apexIdx[1]] - jS);
    final apexS1 = jS + h2;
    final apexV1 = sm[apexIdx[1]];
    for (int i = 1; i <= 28; i++) {
      final t = i / 28;
      final s = jS + 2 * h2 * t;
      final x = (s - apexS1) / h2;
      final v = apexV1 + (jVal - apexV1) * x * x;
      out.add(world(s, v));
    }
    return DetectedSine(out);
  }

  /// Fits a quadratic curve `y = a*x^2 + b*x + c` via 3x3 least-squares
  /// regression in a chord-aligned frame (supports slight tilt and opening up
  /// `∪` or down `∩`), rejecting closed loops, nearly straight lines, and sharp
  /// `V` corners.
  static DetectedParabola? tryFitParabola(List<Offset> rawPoints,
      {double scale = 1.0, bool shapesMode = false}) {
    final safeScale = scale.clamp(0.10, 10.0);
    try {
      if (rawPoints.length < 6) return null;
      final pts = _downsamplePoints(rawPoints, maxPoints: 160);
      for (final p in pts) {
        if (!p.dx.isFinite || !p.dy.isFinite) return null;
      }

      final bounds = _computeBounds(pts);
      final w = bounds.width;
      final h = bounds.height;
      final diag = _hypot(w, h);
      if (!diag.isFinite || diag < (shapesMode ? 18.0 : 28.0) / safeScale) return null;

      final start = pts.first;
      final end = pts.last;
      final axis = end - start;
      final axisLen = axis.distance;
      // Reject closed shapes
      if (!axisLen.isFinite || axisLen < diag * 0.25) return null;

      // Chord-aligned frame (s along u, v along perp) so slight hand tilt works
      final u = Offset(axis.dx / axisLen, axis.dy / axisLen);
      final perp = Offset(-u.dy, u.dx);
      final n = pts.length;
      final sArr = List<double>.filled(n, 0.0);
      final vArr = List<double>.filled(n, 0.0);
      double vMin = double.infinity;
      double vMax = double.negativeInfinity;
      for (int i = 0; i < n; i++) {
        final rel = pts[i] - start;
        final s = rel.dx * u.dx + rel.dy * u.dy;
        final v = rel.dx * perp.dx + rel.dy * perp.dy;
        if (!s.isFinite || !v.isFinite) return null;
        sArr[i] = s;
        vArr[i] = v;
        if (v < vMin) vMin = v;
        if (v > vMax) vMax = v;
      }
      final vSpan = vMax - vMin;
      if (axisLen < (shapesMode ? 16.0 : 20.0) / safeScale ||
          vSpan < (shapesMode ? 8.0 : 12.0) / safeScale) {
        return null;
      }
      // Shapes Mode has no anti-letter gate: a 'u' IS a parabola there
      // (the user turned Auto-shapes ON to draw shapes). The geometric
      // discriminators below (quadratic fit, sharp-V rejection) are
      // the only filters, in both modes.

      // Soft monotonicity along u (allows minor inward hooks at tips while
      // rejecting O, 6, closed loops, and scribbles)
      int monoSteps = 0;
      int totalSteps = 0;
      final backTol = math.max(3.0 / safeScale, axisLen * 0.06);
      for (int i = 1; i < n; i++) {
        final ds = sArr[i] - sArr[i - 1];
        if (ds.abs() < 1e-4) continue;
        totalSteps++;
        if (ds >= -backTol) monoSteps++;
      }
      if (totalSteps < 4 || (monoSteps / totalSteps) < 0.62) return null;

      // Normalize s to [-1, 1] for numerical stability
      final sMid = axisLen * 0.5;
      final sHalf = axisLen * 0.5;
      if (sHalf < 1e-4) return null;

      double s0 = 0, s1 = 0, s2 = 0, s3 = 0, s4 = 0;
      double sy = 0, sxy = 0, sx2y = 0;
      for (int i = 0; i < n; i++) {
        final x = (sArr[i] - sMid) / sHalf;
        final x2 = x * x;
        final y = vArr[i];
        s0 += 1.0;
        s1 += x;
        s2 += x2;
        s3 += x2 * x;
        s4 += x2 * x2;
        sy += y;
        sxy += x * y;
        sx2y += x2 * y;
      }

      final quadCoeffs = _solve3x3(
        [
          [s4, s3, s2],
          [s3, s2, s1],
          [s2, s1, s0],
        ],
        [sx2y, sxy, sy],
      );
      if (quadCoeffs == null) return null;
      final a = quadCoeffs[0];
      final b = quadCoeffs[1];
      final c = quadCoeffs[2];

      if (!a.isFinite || !b.isFinite || !c.isFinite) return null;
      if (a.abs() < vSpan * 0.10) return null;
      final vxNorm = -b / (2.0 * a);
      if (!vxNorm.isFinite || vxNorm < -1.20 || vxNorm > 1.20) return null;

      // Linear baseline RMSE
      final denomLin = s0 * s2 - s1 * s1;
      if (denomLin.abs() < 1e-9) return null;
      final lm = (s0 * sxy - s1 * sy) / denomLin;
      final lb = (sy - lm * s1) / s0;

      double quadSq = 0.0;
      double linSq = 0.0;
      for (int i = 0; i < n; i++) {
        final x = (sArr[i] - sMid) / sHalf;
        final qy = a * x * x + b * x + c;
        final ly = lm * x + lb;
        final dq = vArr[i] - qy;
        final dl = vArr[i] - ly;
        quadSq += dq * dq;
        linSq += dl * dl;
      }
      final quadRmse = math.sqrt(quadSq / n);
      final linRmse = math.sqrt(linSq / n);

      if (!quadRmse.isFinite || !linRmse.isFinite || linRmse < 1e-4) return null;
      if (quadRmse >= (shapesMode ? 0.90 : 0.78) * linRmse) return null;
      if (quadRmse / diag >= (shapesMode ? 0.19 : 0.15)) return null;

      // Reject sharp 'V' corners: compare against piecewise-linear V anchored at extreme v
      int vIdx = 0;
      double bestExtreme = a > 0 ? double.infinity : double.negativeInfinity;
      for (int i = 0; i < n; i++) {
        final v = vArr[i];
        if ((a > 0 && v < bestExtreme) || (a < 0 && v > bestExtreme)) {
          bestExtreme = v;
          vIdx = i;
        }
      }
      final vPt = pts[vIdx];
      double vSq = 0.0;
      for (int i = 0; i < n; i++) {
        final p = pts[i];
        final d = i <= vIdx
            ? distPointToSegment(p, start, vPt)
            : distPointToSegment(p, vPt, end);
        vSq += d * d;
      }
      final vRmse = math.sqrt(vSq / n);
      if (vRmse < quadRmse * 0.62) return null;

      // Sharp-vertex discriminator: a '<' has a pointed corner and two
      // straight arms; a parabola is smooth with no corner. If the
      // piecewise-linear V explains the stroke about as well as the
      // quadratic AND the arms are straight AND the vertex angle is
      // pointed, it is a chevron, not a parabola -- in both modes.
      {
        final u1 = _normalize(start - vPt);
        final u2 = _normalize(end - vPt);
        final cosAngle =
            (u1.dx * u2.dx + u1.dy * u2.dy).clamp(-1.0, 1.0);
        final vertexAngleDeg = math.acos(cosAngle) * 180.0 / math.pi;
        final armsStraight = vRmse <= math.max(3.0 / safeScale, diag * 0.035);
        if (vertexAngleDeg <= 135.0 &&
            armsStraight &&
            vRmse <= quadRmse * 1.05) {
          return null;
        }
      }

      // Also check fit residual specifically near the vertex
      double nearVertSq = 0.0;
      int nearCount = 0;
      for (int i = 0; i < n; i++) {
        final x = (sArr[i] - sMid) / sHalf;
        if ((x - vxNorm).abs() <= 0.25) {
          final qy = a * x * x + b * x + c;
          final dq = vArr[i] - qy;
          nearVertSq += dq * dq;
          nearCount++;
        }
      }
      if (nearCount >= 2) {
        final nearRmse = math.sqrt(nearVertSq / nearCount);
        final nearLimit = shapesMode
            ? math.max(9.0 / safeScale, diag * 0.13)
            : diag * 0.11;
        if (!nearRmse.isFinite || nearRmse > nearLimit) return null;
      }

      // Always symmetric and STRAIGHT: if one side was drawn shorter,
      // lengthen the short side to match the long one, and rectify
      // the axis to a clean horizontal/vertical direction so hand
      // noise in the endpoints cannot tilt the whole parabola
      // ("salen torcidas"). In Shapes Mode the axis always rectifies
      // to the nearest cardinal direction; when holding (explicit
      // intention) a clear diagonal tilt (25-65 degrees) is kept.
      final sVertex = sArr[vIdx];
      final half = math.max(sVertex, axisLen - sVertex);
      final vVertex = vArr[vIdx];
      var uClean = u;
      final tilt = math.atan2(u.dy.abs(), u.dx.abs());
      final nearHorizontal = tilt <= 25.0 * math.pi / 180.0;
      final nearVertical = tilt >= 65.0 * math.pi / 180.0;
      if (shapesMode || nearHorizontal || nearVertical) {
        uClean = tilt <= math.pi / 4
            ? Offset(u.dx < 0 ? -1 : 1, 0)
            : Offset(0, u.dy < 0 ? -1 : 1);
      }
      final perpClean = Offset(-uClean.dy, uClean.dx);
      // Depth: vertex distance to the chord, opening toward the chord.
      final depth = vVertex.abs();
      final openingSign = vVertex <= 0 ? 1.0 : -1.0;
      // Keep the opening on the same side after rectification.
      final perpSign =
          (perpClean.dx * perp.dx + perpClean.dy * perp.dy) < 0 ? -1.0 : 1.0;
      // Odd sample count so index (sampleCount ~/ 2) lands exactly on xn = 0 (the vertex).
      const sampleCount = 57;
      final out = <Offset>[];
      for (int i = 0; i < sampleCount; i++) {
        final t = i / (sampleCount - 1);
        final along = -half + 2 * half * t;
        final xn = half <= 1e-6 ? 0.0 : along / half;
        // Parabola through vertex (xn=0) and endpoints (xn=+/-1).
        final across = openingSign * perpSign * depth * xn * xn;
        final p = vPt + uClean * along + perpClean * across;
        if (!p.dx.isFinite || !p.dy.isFinite) return null;
        out.add(p);
      }
      return DetectedParabola(out);
    } catch (_) {
      return null;
    }
  }

  /// Fits a sinusoid `y = y0 + c1*sin(ω*x) + c2*cos(ω*x)` in the frame aligned
  /// with `u = normalize(last - first)` (supports tilted waves naturally).
  ///
  /// Requires mostly monotonic progress along `u`, at least 3 alternating
  /// extrema (≥ 2 zero crossings of the detrended signal) with consistent peak
  /// amplitudes, and tight normalized RMSE relative to wave amplitude (`< 0.12`).
  static DetectedSine? tryFitSineWave(
    List<Offset> rawPoints, {
    double scale = 1.0,
    bool shapesMode = false,
  }) {
    final safeScale = scale.clamp(0.10, 10.0);
    try {
      if (rawPoints.length < 12) return null;
      rawPoints = _downsamplePoints(rawPoints, maxPoints: 160);
      for (final p in rawPoints) {
        if (!p.dx.isFinite || !p.dy.isFinite) return null;
      }
    final start = rawPoints.first;
    final end = rawPoints.last;
    final axis = end - start;
    final axisLen = axis.distance;
    final minAxisScreenPx = shapesMode ? 40.0 : 60.0;
    if (!axisLen.isFinite || axisLen < minAxisScreenPx / safeScale) return null;

    final u = Offset(axis.dx / axisLen, axis.dy / axisLen);
    final perp = Offset(-u.dy, u.dx);

    // Project points onto (s along u, v along perp)
    final sArr = <double>[];
    final vArr = <double>[];
    for (final p in rawPoints) {
      final rel = p - start;
      sArr.add(rel.dx * u.dx + rel.dy * u.dy);
      vArr.add(rel.dx * perp.dx + rel.dy * perp.dy);
    }

    // Must progress mostly monotonically along u (rejects loops, S-shapes)
    int monoSteps = 0;
    int totalSteps = 0;
    final backTol = math.max(1.5 / safeScale, axisLen * 0.025);
    for (int i = 1; i < sArr.length; i++) {
      final ds = sArr[i] - sArr[i - 1];
      if (ds.abs() < 1e-4) continue;
      totalSteps++;
      if (ds >= -backTol) monoSteps++;
    }
    if (totalSteps < 8 || (monoSteps / totalSteps) < 0.82) return null;

    final n = sArr.length;
    // Linear detrend: v(s) = m*s + b
    double sumS = 0, sumV = 0, sumSS = 0, sumSV = 0;
    for (int i = 0; i < n; i++) {
      sumS += sArr[i];
      sumV += vArr[i];
      sumSS += sArr[i] * sArr[i];
      sumSV += sArr[i] * vArr[i];
    }
    final denomLin = n * sumSS - sumS * sumS;
    if (denomLin.abs() < 1e-9) return null;
    final lm = (n * sumSV - sumS * sumV) / denomLin;
    final lb = (sumV - lm * sumS) / n;

    final dArr = <double>[];
    double maxAbsD = 0.0;
    double linSq = 0.0;
    for (int i = 0; i < n; i++) {
      final d = vArr[i] - (lm * sArr[i] + lb);
      dArr.add(d);
      linSq += d * d;
      if (d.abs() > maxAbsD) maxAbsD = d.abs();
    }
    final linRmse = math.sqrt(linSq / n);
    if (maxAbsD < math.max((shapesMode ? 6.0 : 8.0) / safeScale, axisLen * 0.04)) return null;

    // Smooth detrended signal slightly (3-tap moving average) to avoid noise extrema
    final sm = List<double>.filled(n, 0.0);
    for (int i = 0; i < n; i++) {
      final prev = dArr[math.max(0, i - 1)];
      final curr = dArr[i];
      final next = dArr[math.min(n - 1, i + 1)];
      sm[i] = (prev + 2.0 * curr + next) * 0.25;
    }

    // Count zero crossings of detrended signal
    int zeroCrossings = 0;
    int lastSign = 0;
    final zEps = maxAbsD * 0.10;
    for (final y in sm) {
      if (y.abs() < zEps) continue;
      final sign = y > 0 ? 1 : -1;
      if (lastSign != 0 && sign != lastSign) zeroCrossings++;
      lastSign = sign;
    }
    // One full sin(x) period has a single detrended zero crossing and
    // exactly 2 extrema (one max, one min); requiring 2 crossings / 3
    // extrema rejected the canonical single-period wave.
    if (zeroCrossings < 1) return null;

    // Find alternating extrema with prominence >= 25% of maxAbsD
    final extrema = <(int idx, double val, int kind)>[];
    for (int i = 1; i < n - 1; i++) {
      final isMax = sm[i] >= sm[i - 1] && sm[i] >= sm[i + 1] && sm[i] > maxAbsD * 0.25;
      final isMin = sm[i] <= sm[i - 1] && sm[i] <= sm[i + 1] && sm[i] < -maxAbsD * 0.25;
      if (!isMax && !isMin) continue;
      final kind = isMax ? 1 : -1;
      if (extrema.isEmpty) {
        extrema.add((i, sm[i], kind));
      } else if (extrema.last.$3 == kind) {
        if ((kind == 1 && sm[i] > extrema.last.$2) ||
            (kind == -1 && sm[i] < extrema.last.$2)) {
          extrema[extrema.length - 1] = (i, sm[i], kind);
        }
      } else {
        extrema.add((i, sm[i], kind));
      }
    }
    if (extrema.length < 2) return null;
    // A tachado zigzag has many tight extrema; a wave the user means
    // has a few wide ones. Cap extrema and require wavelength room.
    if (extrema.length > 7) return null;

    // Check consistent peak amplitudes
    double minPeak = double.infinity;
    double maxPeak = 0.0;
    for (final ex in extrema) {
      final a = ex.$2.abs();
      if (a < minPeak) minPeak = a;
      if (a > maxPeak) maxPeak = a;
    }
    if (maxPeak <= 1e-4 || (minPeak / maxPeak) < 0.40) return null;

    // Estimate initial frequency omega from average spacing between alternating extrema (half-period)
    double halfPeriodSum = 0.0;
    for (int i = 1; i < extrema.length; i++) {
      halfPeriodSum += (sArr[extrema[i].$1] - sArr[extrema[i - 1].$1]).abs();
    }
    final avgHalfPeriod = halfPeriodSum / (extrema.length - 1);
    if (avgHalfPeriod < 5.0 / safeScale) return null;
    // Scratch zigzags are tall and tight; sin(x) halves are wider
    // than the amplitude. Keeps tachar-para-borrar out of sine.
    if (avgHalfPeriod < maxAbsD * 0.9) return null;
    final omega0 = math.pi / avgHalfPeriod;

    // Linear least-squares solver for y = y0 + c1*sin(omega*s) + c2*cos(omega*s)
    (double y0, double c1, double c2, double rmse)? fitAtOmega(double omega) {
      double sSin = 0, sCos = 0, sSin2 = 0, sCos2 = 0, sSinCos = 0;
      double sY = 0, sYSin = 0, sYCos = 0;
      for (int i = 0; i < n; i++) {
        final si = math.sin(omega * sArr[i]);
        final ci = math.cos(omega * sArr[i]);
        final yi = vArr[i];
        sSin += si;
        sCos += ci;
        sSin2 += si * si;
        sCos2 += ci * ci;
        sSinCos += si * ci;
        sY += yi;
        sYSin += yi * si;
        sYCos += yi * ci;
      }
      final coeffs = _solve3x3(
        [
          [n.toDouble(), sSin, sCos],
          [sSin, sSin2, sSinCos],
          [sCos, sSinCos, sCos2],
        ],
        [sY, sYSin, sYCos],
      );
      if (coeffs == null) return null;
      double sq = 0.0;
      for (int i = 0; i < n; i++) {
        final pred = coeffs[0] +
            coeffs[1] * math.sin(omega * sArr[i]) +
            coeffs[2] * math.cos(omega * sArr[i]);
        final err = vArr[i] - pred;
        sq += err * err;
      }
      return (coeffs[0], coeffs[1], coeffs[2], math.sqrt(sq / n));
    }

    // Coarse search [0.65 * omega0, 1.35 * omega0], then fine search around best
    double bestOmega = omega0;
    var bestFit = fitAtOmega(omega0);
    for (int k = 0; k <= 24; k++) {
      final w = omega0 * (0.65 + 0.70 * (k / 24.0));
      final fit = fitAtOmega(w);
      if (fit != null && (bestFit == null || fit.$4 < bestFit.$4)) {
        bestFit = fit;
        bestOmega = w;
      }
    }
    if (bestFit == null) return null;
    final coarseBest = bestOmega;
    for (int k = -5; k <= 5; k++) {
      final w = coarseBest * (1.0 + 0.08 * (k / 5.0));
      final fit = fitAtOmega(w);
      if (fit != null && fit.$4 < bestFit!.$4) {
        bestFit = fit;
        bestOmega = w;
      }
    }

    final (y0, c1, c2, sinRmse) = bestFit!;
    final waveAmp = _hypot(c1, c2);
    if (waveAmp < math.max((shapesMode ? 6.0 : 8.0) / safeScale, axisLen * 0.04)) return null;
    if ((sinRmse / waveAmp) >= 0.15) return null;
    if (linRmse > 1e-4 && sinRmse >= 0.40 * linRmse) return null;

    // Ensure sine beats a simple parabola in the rotated (s, v) frame
    double qs0 = 0, qs1 = 0, qs2 = 0, qs3 = 0, qs4 = 0;
    double qsy = 0, qsxy = 0, qsx2y = 0;
    final sHalf = math.max(1.0, axisLen * 0.5);
    for (int i = 0; i < n; i++) {
      final xn = (sArr[i] - sHalf) / sHalf;
      final x2 = xn * xn;
      final yi = vArr[i];
      qs0 += 1.0;
      qs1 += xn;
      qs2 += x2;
      qs3 += x2 * xn;
      qs4 += x2 * x2;
      qsy += yi;
      qsxy += xn * yi;
      qsx2y += x2 * yi;
    }
    final qCoeffs = _solve3x3(
      [
        [qs4, qs3, qs2],
        [qs3, qs2, qs1],
        [qs2, qs1, qs0],
      ],
      [qsx2y, qsxy, qsy],
    );
    if (qCoeffs != null) {
      double qSq = 0.0;
      for (int i = 0; i < n; i++) {
        final xn = (sArr[i] - sHalf) / sHalf;
        final qy = qCoeffs[0] * xn * xn + qCoeffs[1] * xn + qCoeffs[2];
        final err = vArr[i] - qy;
        qSq += err * err;
      }
      final quadRmse = math.sqrt(qSq / n);
      if (quadRmse > 1e-4 && sinRmse >= 0.55 * quadRmse) return null;
    }

    // Resample 80 smooth points along fitted sinusoid back into world space
    const sampleCount = 80;
    final out = <Offset>[];
    for (int i = 0; i < sampleCount; i++) {
      final s = axisLen * (i / (sampleCount - 1));
      final v = y0 + c1 * math.sin(bestOmega * s) + c2 * math.cos(bestOmega * s);
      final wx = start.dx + u.dx * s + perp.dx * v;
      final wy = start.dy + u.dy * s + perp.dy * v;
      if (!wx.isFinite || !wy.isFinite) return null;
      out.add(Offset(wx, wy));
    }
    return DetectedSine(out);
    } catch (_) {
      return null;
    }
  }

  /// Normalized delimiter profile: `(t, v)` samples where t runs
  /// 0..1 along start->end and v is the fraction of [DetectedDelimiter.depth]
  /// toward the spine/peak/belly. Shared by recognition (residual
  /// against the model) and by `EditableDelimiter.samplePoints()`
  /// (screen + PDF), so what is recognized is exactly what is drawn.
  /// Bracket is the exact 4-vertex polyline; brace/paren are sampled
  /// from cubic Beziers in the (t, v) frame (49/33 points).
  static List<(double, double)> delimiterProfile(DelimiterKind kind) {
    switch (kind) {
      case DelimiterKind.bracket:
        return const [(0.0, 0.0), (0.0, 1.0), (1.0, 1.0), (1.0, 0.0)];
      case DelimiterKind.brace:
        return _sampleCubics(const [
          // (p0, c1, c2, p1) per segment, classic math brace as it
          // is actually written: the stroke leaves each tip sideways
          // (horizontal hook for a vertical brace: t stays ~0 while
          // v climbs to the spine), runs along the flat spine/lomo
          // at v = 0.52 until t = 0.36, then rises to the sharp
          // central peak (0.50, 1.0); mirrored on the second half.
          ((0.0, 0.0), (0.0, 0.42), (0.08, 0.52), (0.22, 0.52)),
          ((0.22, 0.52), (0.29, 0.52), (0.36, 0.52), (0.36, 0.52)),
          ((0.36, 0.52), (0.44, 0.55), (0.465, 0.80), (0.50, 1.0)),
          ((0.50, 1.0), (0.535, 0.80), (0.56, 0.55), (0.64, 0.52)),
          ((0.64, 0.52), (0.64, 0.52), (0.71, 0.52), (0.78, 0.52)),
          ((0.78, 0.52), (0.92, 0.52), (1.0, 0.42), (1.0, 0.0)),
        ]);
      case DelimiterKind.paren:
        return _sampleCubics(const [
          ((0.0, 0.0), (0.14, 0.56), (0.30, 1.0), (0.50, 1.0)),
          ((0.50, 1.0), (0.70, 1.0), (0.86, 0.56), (1.0, 0.0)),
        ]);
    }
  }

  static List<(double, double)> _sampleCubics(
    List<((double, double), (double, double), (double, double), (double, double))>
        segments,
  ) {
    final out = <(double, double)>[];
    // Segment endpoints included so the brace peak (t = 0.5, v = 1)
    // is a real sample on the mid handle: 33 samples for the paren
    // (2 segments), 49 for the brace (6 segments).
    final perSegment = segments.length == 2 ? 16 : 8;
    for (final (p0, c1, c2, p1) in segments) {
      for (int i = 0; i <= perSegment; i++) {
        if (out.isNotEmpty && i == 0) continue;
        final t = i / perSegment;
        final mt = 1.0 - t;
        final a = mt * mt * mt;
        final b = 3 * mt * mt * t;
        final c = 3 * mt * t * t;
        final d = t * t * t;
        out.add((
          a * p0.$1 + b * c1.$1 + c * c2.$1 + d * p1.$1,
          a * p0.$2 + b * c1.$2 + c * c2.$2 + d * p1.$2,
        ));
      }
    }
    return out;
  }

  /// Profile v fraction at axis position [t] (brace/paren only; the
  /// bracket profile is not a function of t).
  static double _delimiterProfileV(DelimiterKind kind, double t) {
    final profile = delimiterProfile(kind);
    if (t <= profile.first.$1) return profile.first.$2;
    for (int i = 1; i < profile.length; i++) {
      if (t <= profile[i].$1) {
        final (t0, v0) = profile[i - 1];
        final (t1, v1) = profile[i];
        if (t1 - t0 <= 1e-9) return v1;
        return v0 + (v1 - v0) * (t - t0) / (t1 - t0);
      }
    }
    return profile.last.$2;
  }

  /// Fits a math delimiter (`{ } [ ] ( )`, vertical or horizontal).
  /// Runs after the scratch guard in both pipelines. Bracket first
  /// (two square corners are unambiguous), then brace (central peak
  /// is more specific than a smooth belly), then paren.
  static DetectedDelimiter? tryFitDelimiter(
    List<Offset> rawPoints, {
    double scale = 1.0,
    bool shapesMode = false,
    double toleranceFactor = 1.0,
  }) {
    final safeScale = scale.clamp(0.10, 10.0);
    if (rawPoints.length < 8) return null;
    if (isScratchLike(rawPoints, scale: safeScale)) return null;
    final frame = _DelimiterFrame.of(rawPoints);
    if (frame == null) return null;
    if (frame.span < 12.0 / safeScale) return null;
    // Mostly monotonic along the axis (tips -> spine -> tips still
    // advances; a loop or scribble does not).
    var mono = 0;
    var total = 0;
    for (int i = 1; i < frame.t.length; i++) {
      final dt = frame.t[i] - frame.t[i - 1];
      if (dt.abs() < 1e-4) continue;
      total++;
      if (dt >= -0.02) mono++;
    }
    if (total < 6 || mono / total < 0.80) return null;
    // 'Montana de 3' brace (epsilon / 3): two bellies to the same
    // side with a central indent, at ANY size (no minimum-size
    // filter beyond the anti-tap span above), in both Auto-shapes
    // and Hold-to-Snap. Checked before the classic size gates and
    // before bracket/paren so the bellies are never stolen.
    final threeBrace =
        _tryFitThreeBrace(frame, safeScale, toleranceFactor);
    if (threeBrace != null) return threeBrace;
    if (frame.span < (shapesMode ? 28.0 : 36.0) / safeScale) return null;
    if (frame.depth.abs() < 6.0 / safeScale) return null;
    // One-sided excursion: sine/scratch cross to the other side.
    // Up to 0.35 of depth is tolerated ONLY for a brace: a hand
    // '{' often starts/ends with a tiny curl or overshoot past
    // the tip line. Bracket/paren keep the firmer 0.30 bound, so
    // sine (excursion ~1.0x depth) stays rejected for everything.
    // Touch widens only the brace side of this gate: past 0.30 the
    // stroke can still only become a brace, never a bracket/paren,
    // and a sine (excursion ~1.0x depth) stays rejected for all.
    if (frame.oppositeExcursion >
        frame.depth.abs() * 0.35 * math.min(toleranceFactor, 1.30)) {
      return null;
    }
    if (frame.oppositeExcursion > frame.depth.abs() * 0.30) {
      return _tryFitBrace(frame, safeScale, toleranceFactor);
    }

    // Brace before bracket: a real brace with a marked central
    // peak must not be stolen by the bracket corner search. The
    // reverse steal is impossible: a '[' has flat-spine shoulders
    // ~0.95+ of depth and no peak drop, both firm brace rejects.
    return _tryFitBrace(frame, safeScale, toleranceFactor) ??
        _tryFitBracket(frame, safeScale) ??
        _tryFitParen(frame, safeScale);
  }

  static DetectedDelimiter? _tryFitBracket(
      _DelimiterFrame f, double safeScale) {
    final ratio = f.depth.abs() / f.span;
    // Tall brackets and squat 2x2-matrix brackets alike: patitas
    // (and depth) may run 0.06-0.55 of the tip-to-tip span.
    if (ratio < 0.06 || ratio > 0.55) return null;
    double angleAt(Offset a, Offset v, Offset b) {
      final u1 = _normalize(a - v);
      final u2 = _normalize(b - v);
      final dot = (u1.dx * u2.dx + u1.dy * u2.dy).clamp(-1.0, 1.0);
      return math.acos(dot) * 180.0 / math.pi;
    }

    // Do not depend on RDP leaving exactly 4 hard vertices: a fast
    // hand rounds both corners, so search the two main corners
    // (first bend toward the spine at t in -0.15..0.32, second at
    // t in 0.68..1.15) that best fit the 3-segment bracket
    // polyline. The ranges extend past the tips (t = 0 / 1) so a
    // straight 90-degree '[' whose corners sit exactly at t = 0/1,
    // or one whose patitas open slightly (corners a bit beyond the
    // tips along the axis), is not rejected on the t bound alone;
    // the flat-spine guard below still rejects paren/parabola
    // bellies, brace peaks and C curves. L has only one bend and
    // '<' bends in the middle: both fail the guards below.
    final pts = _resample(f.pts, 72);
    final tip1 = pts.first;
    final tip2 = pts.last;
    (Offset, Offset, double)? best;
    for (int i = 1; i < pts.length - 1; i++) {
      final corner1 = pts[i];
      final t1 = f.tOf(corner1);
      if (t1 < -0.15 || t1 > 0.28) continue;
      final v1 = f.vOf(corner1);
      if (v1 * f.depth <= 0 || v1.abs() < f.depth.abs() * 0.55) continue;
      final leg1 = (corner1 - tip1).distance / f.span;
      if (leg1 < 0.06 || leg1 > 0.55) continue;
      for (int j = i + 1; j < pts.length - 1; j++) {
        final corner2 = pts[j];
        final t2 = f.tOf(corner2);
        if (t2 < 0.72 || t2 > 1.15) continue;
        final v2 = f.vOf(corner2);
        if (v2 * f.depth <= 0 || v2.abs() < f.depth.abs() * 0.55) continue;
        final leg2 = (tip2 - corner2).distance / f.span;
        if (leg2 < 0.06 || leg2 > 0.55) continue;
        if ((corner2 - corner1).distance < f.span * 0.34) continue;
        final a1 = angleAt(tip1, corner1, corner2);
        final a2 = angleAt(corner1, corner2, tip2);
        if (a1 < 55.0 || a1 > 122.0 || a2 < 55.0 || a2 > 122.0) continue;
        final spineDir = _normalize(corner2 - corner1);
        if ((spineDir.dx * f.u.dx + spineDir.dy * f.u.dy).abs() < 0.84) {
          continue;
        }
        var legsOk = true;
        for (final legDir in [
          _normalize(corner1 - tip1),
          _normalize(tip2 - corner2),
        ]) {
          if ((legDir.dx * f.u.dx + legDir.dy * f.u.dy).abs() > 0.62) {
            legsOk = false;
          }
        }
        if (!legsOk) continue;
        // The spine itself must be flat: between the corners the
        // depth stays at the corners' depth. A paren/parabola
        // belly, a brace peak or a C keeps deepening past it.
        final spineV = (v1 + v2) / 2;
        var spineFlat = true;
        for (final p in pts) {
          final tp = f.tOf(p);
          if (tp <= t1 + 0.05 || tp >= t2 - 0.05) continue;
          if ((f.vOf(p) - spineV).abs() >
              math.max(5.0 / safeScale, f.depth.abs() * 0.10)) {
            spineFlat = false;
            break;
          }
        }
        if (!spineFlat) continue;
        var sq = 0.0;
        var maxDev = 0.0;
        for (final p in pts) {
          final d = math.min(
            distPointToSegment(p, tip1, corner1),
            math.min(
              distPointToSegment(p, corner1, corner2),
              distPointToSegment(p, corner2, tip2),
            ),
          );
          sq += d * d;
          if (d > maxDev) maxDev = d;
        }
        final rms = math.sqrt(sq / pts.length);
        if (rms > math.max(6.5 / safeScale, f.span * 0.065)) continue;
        if (maxDev > math.max(13.0 / safeScale, f.span * 0.13)) continue;
        final score = rms + maxDev * 0.25;
        if (best == null || score < best.$3) {
          best = (corner1, corner2, score);
        }
      }
    }
    if (best == null) return null;
    final v1 = f.vOf(best.$1);
    final v2 = f.vOf(best.$2);
    return f.finish(DelimiterKind.bracket, (v1 + v2) / 2);
  }

  /// 'Montana de 3' brace: a continuous vertical stroke with two
  /// bellies bulging to the SAME side and a central indent back
  /// toward the chord (shape of epsilon / 3). Bellies to the left
  /// read as '{', bellies to the right as '}' (the signed depth
  /// carries the side, exactly like a classic brace peak).
  /// Signature in normalized depth w(t) = v/depth: two maxima in
  /// the quarter bands (>= 0.72) and a clear valley between them
  /// (at least 0.22 below the smaller belly). That separates it
  /// from '(' / C / parabola (one central belly, no valley), '['
  /// (flat spine, valley ~1), '<' (central peak) and L (axis not
  /// vertical, one belly). No size filter: only relative ratios.
  static DetectedDelimiter? _tryFitThreeBrace(
      _DelimiterFrame f, double safeScale,
      [double toleranceFactor = 1.0]) {
    // Vertical stroke only (axis within ~35 degrees of vertical).
    if (f.u.dy.abs() < 0.819) return null;
    if (f.depth.abs() < 2.5 / safeScale) return null;
    final ratio = f.depth.abs() / f.span;
    if (ratio < 0.08 || ratio > 0.60) return null;
    if (f.oppositeExcursion >
        f.depth.abs() * 0.35 * math.min(toleranceFactor, 1.30)) {
      return null;
    }
    double w(double t) => f.vAtT(t) / f.depth;
    double maxW(double a, double b) {
      var m = -double.infinity;
      for (var t = a; t <= b + 1e-9; t += 0.02) {
        m = math.max(m, w(t));
      }
      return m;
    }

    double minW(double a, double b) {
      var m = double.infinity;
      for (var t = a; t <= b + 1e-9; t += 0.02) {
        m = math.min(m, w(t));
      }
      return m;
    }

    final belly1 = maxW(0.12, 0.42);
    final belly2 = maxW(0.58, 0.88);
    // Touch: one belly drawn a bit smaller/flatter than the other.
    final touchAmt = _touchAmount(toleranceFactor);
    if (belly1 < 0.72 - 0.05 * touchAmt ||
        belly2 < 0.72 - 0.05 * touchAmt) {
      return null;
    }
    final valley = minW(0.40, 0.60);
    if (valley > math.min(belly1, belly2) - (0.22 - 0.04 * touchAmt)) {
      return null;
    }
    // Indent may touch the chord but must not cross far past it
    // (that is a sine/scratch crossing to the other side).
    if (valley < -0.20) return null;
    // Bellies must rise clearly from the tips: a flat spine '['
    // is already deep at the tips' neighbourhood and has no
    // valley; a '<' peaks in the middle instead.
    if (belly1 < w(0.04) + 0.12 - 0.03 * touchAmt ||
        belly2 < w(0.96) + 0.12 - 0.03 * touchAmt) {
      return null;
    }
    return f.finish(DelimiterKind.brace, f.depth);
  }

  static DetectedDelimiter? _tryFitBrace(_DelimiterFrame f, double safeScale,
      [double toleranceFactor = 1.0]) {
    final ratio = f.depth.abs() / f.span;
    // Human braces: nobody draws them symmetric or with a print
    // cusp. Very thin and very wide braces both count; the
    // shoulder/peak-drop/chord guards below (not a narrow ratio
    // cap) keep parabolas and parens out.
    if (ratio < 0.06 || ratio > 0.55) return null;
    // The peak may sit well off centre (one half drawn bigger).
    if (f.peakT < 0.20 || f.peakT > 0.80) return null;
    // Asymmetric shoulders are the main hand rejection: one half
    // wider or flatter than the other. Require only a small
    // individual prominence (0.10) plus a clear AVERAGE peak
    // prominence (0.14), shoulders in a wide 0.18..0.90 band.
    final shoulder1 = f.shoulderAvg(0);
    final shoulder2 = f.shoulderAvg(1);
    if (shoulder1 < 0.18 || shoulder1 > 0.90) return null;
    if (shoulder2 < 0.18 || shoulder2 > 0.90) return null;
    final prominenceFactor = math.min(toleranceFactor, 1.25);
    if (1.0 - shoulder1 < 0.10 / prominenceFactor ||
        1.0 - shoulder2 < 0.10 / prominenceFactor) {
      return null;
    }
    if (1.0 - (shoulder1 + shoulder2) / 2 < 0.14 / prominenceFactor) {
      return null;
    }
    // Rounded peak allowed: at hand speed the central point is
    // smoothed, not a live corner, so the angle bound is 168.
    if (f.angleAtPeak(0.12) > 168.0 + 4.0 * _touchAmount(toleranceFactor)) {
      return null;
    }
    // What still separates a brace from '(' / C / a parabola
    // belly at that loose angle is the peak DROP: 0.10 of span
    // either side of the peak, a brace has already fallen back
    // toward its shoulders (drop >= ~0.17 measured), while a
    // smooth belly is still at ~0.95 of depth (drop <= ~0.05).
    // Without this, loosening the angle to 168 would steal '('.
    // Touch lowers it to 0.065 (a finger peak is rounder/flatter),
    // still above a smooth belly's ~0.05, and the angle guard above
    // (172 max) still rejects '(' / C outright.
    final drop10 = 1.0 -
        (f.vAtT(math.max(0.0, f.peakT - 0.10)) +
                f.vAtT(math.min(1.0, f.peakT + 0.10))) /
            2 /
            f.depth;
    if (drop10 < 0.10 - 0.035 * _touchAmount(toleranceFactor)) return null;
    // Not two straight '<' arms: a real brace bows away from the
    // tip->peak chords in the middle band (shoulders/hooks), a
    // chevron lies on them (~0.04). The upper bound is wide for
    // fast braces with soft or exaggerated hooks. (A '3' never
    // reaches here: _tryFitThreeBrace claims it first.)
    final chordDev = f.chordDeviationMid();
    // chordDev bounds are NOT loosened for touch: the lower bound keeps
    // straight/wobbly '<' chevrons (~0..0.075) out, while the upper bound
    // keeps noisy '(' bellies (chordDev ~0.41+) out.
    if (chordDev < 0.080 || chordDev > 0.40) return null;
    // Hooks may leave the tips fully sideways (horizontal hooks
    // read ~1.0) or curl a little past the tip line: only reject
    // a gross sign inversion at the tips.
    final headDir = _normalize(f.pointAtT(0.06) - f.pts.first);
    final tailDir = _normalize(f.pts.last - f.pointAtT(0.94));
    final sign = f.depth >= 0 ? 1.0 : -1.0;
    final headPerp = (headDir.dx * f.perp.dx + headDir.dy * f.perp.dy) * sign;
    final tailPerp = (tailDir.dx * f.perp.dx + tailDir.dy * f.perp.dy) * sign;
    final hookLimit = 0.25 + 0.35 * _touchAmount(toleranceFactor);
    if (headPerp < -hookLimit || tailPerp > hookLimit) return null;
    final profileFactor = math.min(toleranceFactor, 1.25);
    if (!f.matchesProfile(DelimiterKind.brace, safeScale,
        rmsPx: 14.0 * profileFactor,
        rmsSpan: 0.16 * profileFactor,
        maxPx: 28.0 * profileFactor,
        maxSpan: 0.30 * profileFactor)) {
      return null;
    }
    return f.finish(DelimiterKind.brace, f.depth);
  }

  static DetectedDelimiter? _tryFitParen(_DelimiterFrame f, double safeScale) {
    final ratio = f.depth.abs() / f.span;
    // A vertical arc in notes is almost always '(' / ')', even a
    // deep one (ratio up to 0.34). A horizontal arc is ambiguous
    // with a shallow parabola / letter u, so it stays capped at
    // 0.24 AND must have fuller (circular-arc) shoulders than a
    // parabola's ~0.59, which keeps ∪/∩ going to DetectedParabola.
    final isVertical = f.u.dy.abs() >= 0.819; // within 35° of vertical
    if (ratio < 0.07 || ratio > (isVertical ? 0.34 : 0.24)) return null;
    if (f.peakT < 0.35 || f.peakT > 0.65) return null;
    // Circular arcs read shoulderAvg ~0.76 and full hand arcs
    // ~0.65-0.75, but a real hand '(' drawn as a thin vertical arc
    // can read as low as ~0.54-0.62 (close to a quadratic sideways
    // parabola's ~0.59; a '<' is ~0.36). So the floor drops to
    // 0.54 ONLY for thin vertical arcs (isVertical && ratio
    // <= 0.22), where '(' is the unambiguous reading. Horizontal
    // arcs (ambiguous with a shallow parabola / letter u) and deep
    // arcs (ratio > 0.22) keep the 0.62 floor, so ∪/∩ and deep
    // sideways parabolas still go to DetectedParabola. The soft
    // paren profile ((0,0), (0.14,0.56), (0.30,1.0), (0.50,1.0))
    // in delimiterProfile matches those lower shoulders.
    final shoulderFloor = (isVertical && ratio <= 0.22) ? 0.54 : 0.62;
    final shoulder1 = f.shoulderAvg(0);
    final shoulder2 = f.shoulderAvg(1);
    if (shoulder1 < shoulderFloor || shoulder1 > 0.84) return null;
    if (shoulder2 < shoulderFloor || shoulder2 > 0.84) return null;
    // Smooth belly, no live corner (a '<' point is well under).
    if (f.angleAtPeak(0.12) < 122.0) return null;
    // A '(' leaves its tips diagonally; a C hooks them sideways
    // and is already deep a few percent into the stroke. Firm C
    // rejection on both readings.
    final headDir = _normalize(f.pointAtT(0.06) - f.pts.first);
    final tailDir = _normalize(f.pts.last - f.pointAtT(0.94));
    final sign = f.depth >= 0 ? 1.0 : -1.0;
    final headPerp = (headDir.dx * f.perp.dx + headDir.dy * f.perp.dy) * sign;
    final tailPerp = (tailDir.dx * f.perp.dx + tailDir.dy * f.perp.dy) * sign;
    if (headPerp > 0.985 || tailPerp < -0.985) return null;
    if (f.vAtT(0.04) / f.depth > 0.52) return null;
    if (f.vAtT(0.96) / f.depth > 0.52) return null;
    if (!f.matchesProfile(DelimiterKind.paren, safeScale,
        rmsPx: 7.5, rmsSpan: 0.09, maxPx: 15.0, maxSpan: 0.18)) {
      return null;
    }
    return f.finish(DelimiterKind.paren, f.depth);
  }

  static List<Offset> _reduceToThreeVertices(List<Offset> verts) {
    final out = List<Offset>.from(verts);
    while (out.length > 3) {
      int removeIdx = 0;
      double minScore = double.infinity;
      for (int i = 0; i < out.length; i++) {
        final prev = out[(i - 1 + out.length) % out.length];
        final curr = out[i];
        final next = out[(i + 1) % out.length];
        // Área del triángulo formado por prev-curr-next: menor = más colineal
        final area = ((curr.dx - prev.dx) * (next.dy - prev.dy) -
                (curr.dy - prev.dy) * (next.dx - prev.dx))
            .abs();
        if (area < minScore) {
          minScore = area;
          removeIdx = i;
        }
      }
      out.removeAt(removeIdx);
    }
    return out;
  }

  /// Imán solo a horizontal/vertical (0° / 90°, sin 45°), tolerancia ~10°
  static Offset snapAngle(Offset p1, Offset p2,
      {double toleranceRad = 0.175, double scale = 1.0}) {
    final safeScale = scale.clamp(0.10, 10.0);
    final dx = p2.dx - p1.dx;
    final dy = p2.dy - p1.dy;
    final len = _hypot(dx, dy);
    if (len < 10.0 / safeScale) return p2;

    final ang = math.atan2(dy, dx);
    const step = math.pi / 2.0;
    final nearest = (ang / step).round() * step;
    if ((ang - nearest).abs() <= toleranceRad) {
      return Offset(p1.dx + math.cos(nearest) * len, p1.dy + math.sin(nearest) * len);
    }
    return p2;
  }

  /// Detecta círculos y óvalos comparando el ajuste contra elipse vs. rectángulo.
  /// Al normalizar por rx y ry funciona igual para círculos redondos y estirados.
  static DetectedOval? _tryFitOvalOrCircle(List<Offset> pts, Rect bounds,
      {double scale = 1.0, double toleranceFactor = 1.0}) {
    final safeScale = scale.clamp(0.10, 10.0);
    final rx = bounds.width * 0.5;
    final ry = bounds.height * 0.5;
    if (rx < 5.0 / safeScale || ry < 5.0 / safeScale) return null;

    // Evita confundir una línea ida y vuelta muy finita con un óvalo
    final minAxis = math.min(rx, ry);
    final maxAxis = math.max(rx, ry);
    if (minAxis / maxAxis < 0.18) return null;

    final cx = bounds.center.dx;
    final cy = bounds.center.dy;

    // Verificamos que el trazo dé casi toda la vuelta (al menos 7 de 8 octantes)
    int octantMask = 0;
    double sumEllipseErr = 0.0;
    double sumRectErr = 0.0;

    for (final p in pts) {
      final nx = (p.dx - cx) / rx;
      final ny = (p.dy - cy) / ry;

      final ang = math.atan2(ny, nx);
      final oct = (((ang + math.pi) / (2 * math.pi)) * 8).floor().clamp(0, 7);
      octantMask |= (1 << oct);

      // Error contra elipse ideal (en la elipse, hypot(nx, ny) == 1.0)
      final d = _hypot(nx, ny);
      sumEllipseErr += (d - 1.0).abs();

      // Error contra rectángulo ideal (en los bordes, |nx| == 1 o |ny| == 1)
      final distEdgeX = (1.0 - nx.abs()).abs();
      final distEdgeY = (1.0 - ny.abs()).abs();
      sumRectErr += math.min(distEdgeX, distEdgeY);
    }

    int octantsHit = 0;
    for (int b = 0; b < 8; b++) {
      if ((octantMask & (1 << b)) != 0) octantsHit++;
    }
    if (octantsHit < 7) return null;

    final ellipseErr = sumEllipseErr / pts.length;
    final rectErr = sumRectErr / pts.length;

    // Si ajusta mucho mejor a elipse que a rectángulo y el error es bajo -> círculo u óvalo.
    // Touch raises only the absolute error cap (0.16 -> 0.20); the
    // ellipse-vs-rect comparison is unchanged, so a finger rectangle
    // (rectErr ~ 0) still cannot be stolen as an oval.
    if (ellipseErr < 0.16 * math.min(toleranceFactor, 1.25) &&
        ellipseErr < rectErr * 0.95) {
      final ratio = rx / ry;
      // Si es casi redondo, lo endereza a círculo exacto
      if (ratio >= 0.84 && ratio <= 1.19) {
        final r = (rx + ry) * 0.5;
        return DetectedOval(Rect.fromCircle(center: bounds.center, radius: r));
      }
      // Si está estirado, mantiene el óvalo exacto
      return DetectedOval(bounds);
    }

    return null;
  }

  static List<Offset> _resample(List<Offset> pts, int targetCount) {
    final totalLen = _pathLength(pts);
    if (totalLen <= 0.0 || pts.length < 2) return List<Offset>.from(pts);

    final step = totalLen / (targetCount - 1);
    final out = <Offset>[pts.first];
    double acc = 0.0;
    Offset prev = pts.first;

    for (int i = 1; i < pts.length; i++) {
      final curr = pts[i];
      double segLen = (curr - prev).distance;
      while (acc + segLen >= step && out.length < targetCount) {
        final t = (step - acc) / segLen;
        final nx = prev.dx + t * (curr.dx - prev.dx);
        final ny = prev.dy + t * (curr.dy - prev.dy);
        final nextPt = Offset(nx, ny);
        out.add(nextPt);
        prev = nextPt;
        segLen = (curr - prev).distance;
        acc = 0.0;
      }
      acc += segLen;
      prev = curr;
    }

    while (out.length < targetCount) {
      out.add(pts.last);
    }
    return out;
  }

  static List<Offset> _extractCleanClosedVertices(List<Offset> pts, double diag) {
    if (pts.length <= 2) return pts;
    final verts = List<Offset>.from(pts);

    if ((verts.first - verts.last).distance < diag * 0.16) {
      verts[0] = Offset(
        (verts.first.dx + verts.last.dx) * 0.5,
        (verts.first.dy + verts.last.dy) * 0.5,
      );
      verts.removeLast();
    }

    bool changed = true;
    while (changed && verts.length > 3) {
      changed = false;
      for (int i = 0; i < verts.length; i++) {
        final nextIdx = (i + 1) % verts.length;
        if ((verts[i] - verts[nextIdx]).distance < diag * 0.10) {
          verts[i] = Offset(
            (verts[i].dx + verts[nextIdx].dx) * 0.5,
            (verts[i].dy + verts[nextIdx].dy) * 0.5,
          );
          verts.removeAt(nextIdx);
          changed = true;
          break;
        }
      }
    }

    changed = true;
    while (changed && verts.length > 3) {
      changed = false;
      for (int i = 0; i < verts.length; i++) {
        final prev = verts[(i - 1 + verts.length) % verts.length];
        final curr = verts[i];
        final next = verts[(i + 1) % verts.length];
        final u1 = _normalize(curr - prev);
        final u2 = _normalize(next - curr);
        if (u1.dx * u2.dx + u1.dy * u2.dy > 0.88) {
          verts.removeAt(i);
          changed = true;
          break;
        }
      }
    }

    return verts;
  }

  static List<Offset> _rdp(List<Offset> pts, double eps) {
    if (pts.length <= 2) return pts;
    double maxDist = 0;
    int index = 0;
    final end = pts.length - 1;

    for (int i = 1; i < end; i++) {
      final d = distPointToSegment(pts[i], pts[0], pts[end]);
      if (d > maxDist) {
        maxDist = d;
        index = i;
      }
    }

    if (maxDist > eps) {
      final left = _rdp(pts.sublist(0, index + 1), eps);
      final right = _rdp(pts.sublist(index), eps);
      return [...left.sublist(0, left.length - 1), ...right];
    }
    return [pts.first, pts.last];
  }

  static double distPointToSegment(Offset p, Offset a, Offset b) {
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    final len2 = dx * dx + dy * dy;
    if (len2 == 0) return (p - a).distance;
    final t = (((p.dx - a.dx) * dx + (p.dy - a.dy) * dy) / len2).clamp(0.0, 1.0);
    return (p - Offset(a.dx + t * dx, a.dy + t * dy)).distance;
  }

  static double _pathLength(List<Offset> pts) {
    double len = 0;
    for (int i = 1; i < pts.length; i++) {
      len += (pts[i] - pts[i - 1]).distance;
    }
    return len;
  }

  static Rect _computeBounds(List<Offset> pts) {
    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;
    for (final p in pts) {
      if (p.dx < minX) minX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy > maxY) maxY = p.dy;
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  static Offset _normalize(Offset v) {
    final d = v.distance;
    return d == 0 ? Offset.zero : Offset(v.dx / d, v.dy / d);
  }
}

/// Chord-aligned frame for delimiter fitting: t along start->end
/// (0..1), v perpendicular (signed, on perp = (-u.dy, u.dx)).
class _DelimiterFrame {
  final List<Offset> pts;
  final Offset start;
  final Offset end;
  final Offset u;
  final Offset perp;
  final double span;
  final List<double> t;
  final List<double> v;

  /// Farthest v from the chord (signed): spine/peak/belly depth.
  final double depth;
  final double peakT;
  final double oppositeExcursion;

  new _(this.pts, this.start, this.end, this.u, this.perp,
      this.span, this.t, this.v, this.depth, this.peakT,
      this.oppositeExcursion);

  static _DelimiterFrame? of(List<Offset> rawPoints) {
    final pts = ShapeRecognizer._downsamplePoints(rawPoints, maxPoints: 160);
    final start = pts.first;
    final end = pts.last;
    final axis = end - start;
    final span = axis.distance;
    if (!span.isFinite || span <= 1e-6) return null;
    final u = axis / span;
    final perp = Offset(-u.dy, u.dx);
    final t = <double>[];
    final v = <double>[];
    var depth = 0.0;
    var peakT = 0.0;
    for (final p in pts) {
      final rel = p - start;
      final ti = (rel.dx * u.dx + rel.dy * u.dy) / span;
      final vi = rel.dx * perp.dx + rel.dy * perp.dy;
      if (!ti.isFinite || !vi.isFinite) return null;
      t.add(ti);
      v.add(vi);
      if (vi.abs() > depth.abs()) {
        depth = vi;
        peakT = ti;
      }
    }
    var opposite = 0.0;
    for (final vi in v) {
      final opp = depth >= 0 ? -vi : vi;
      if (opp > opposite) opposite = opp;
    }
    return _DelimiterFrame._(
        pts, start, end, u, perp, span, t, v, depth, peakT, opposite);
  }

  double tOf(Offset p) {
    final rel = p - start;
    return (rel.dx * u.dx + rel.dy * u.dy) / span;
  }

  double vOf(Offset p) {
    final rel = p - start;
    return rel.dx * perp.dx + rel.dy * perp.dy;
  }

  /// Interpolated v at axis position [targetT].
  double vAtT(double targetT) {
    for (int i = 1; i < t.length; i++) {
      if (t[i] >= targetT) {
        final dt = t[i] - t[i - 1];
        if (dt.abs() <= 1e-9) return v[i];
        final f = (targetT - t[i - 1]) / dt;
        return v[i - 1] + (v[i] - v[i - 1]) * f.clamp(0.0, 1.0);
      }
    }
    return v.last;
  }

  Offset pointAtT(double targetT) {
    for (int i = 1; i < t.length; i++) {
      if (t[i] >= targetT) {
        final dt = t[i] - t[i - 1];
        if (dt.abs() <= 1e-9) return pts[i];
        final f = ((targetT - t[i - 1]) / dt).clamp(0.0, 1.0);
        return Offset.lerp(pts[i - 1], pts[i], f)!;
      }
    }
    return pts.last;
  }

  /// Interior angle (degrees) at the peak between the points at
  /// peakT +/- [dt]: sharp for a brace cusp / '<', smooth for '('.
  double angleAtPeak(double dt) {
    final peak = pointAtT(peakT);
    final a = pointAtT(math.max(0.0, peakT - dt));
    final b = pointAtT(math.min(1.0, peakT + dt));
    final u1 = ShapeRecognizer._normalize(a - peak);
    final u2 = ShapeRecognizer._normalize(b - peak);
    final dot = (u1.dx * u2.dx + u1.dy * u2.dy).clamp(-1.0, 1.0);
    return math.acos(dot) * 180.0 / math.pi;
  }

  /// Maps an actual axis position to profile-t piecewise around
  /// the real peak: [0, peakT] -> [0, 0.5] and [peakT, 1] ->
  /// [0.5, 1]. A hand brace peaking at t = 0.42 is then compared
  /// against the symmetric profile without penalising the shift.
  /// The peak is clamped to the accepted 0.20..0.80 band.
  double remapT(double actualT) {
    final peak = peakT.clamp(0.20, 0.80);
    final tt = actualT.clamp(0.0, 1.0);
    return tt <= peak
        ? 0.5 * tt / peak
        : 0.5 + 0.5 * (tt - peak) / (1.0 - peak);
  }

  /// Inverse of [remapT]: the actual t where profile-t [profileT]
  /// lands for this stroke's peak.
  double _actualT(double profileT) {
    final peak = peakT.clamp(0.20, 0.80);
    return profileT <= 0.5
        ? profileT / 0.5 * peak
        : peak + (profileT - 0.5) / 0.5 * (1.0 - peak);
  }

  /// Mean v/depth over the shoulder band (profile t 0.14/0.18/0.22
  /// on side 0, mirrored on side 1), sampled at the remapped
  /// positions so an off-centre peak does not skew the reading.
  /// Averaging keeps one noisy sample from flipping the guard.
  double shoulderAvg(int side) {
    var sum = 0.0;
    for (final profileT in const [0.14, 0.18, 0.22]) {
      final pt = side == 0 ? profileT : 1.0 - profileT;
      sum += vAtT(_actualT(pt)) / depth;
    }
    return sum / 3.0;
  }

  /// Max |v - tip->peak chord| / |depth| over the middle band
  /// (t 0.18..0.82, peak neighbourhood excluded): ~0 for straight
  /// '<' arms, ~0.09-0.26 for a brace's shoulders/hooks, ~0.25+
  /// for a parabola/paren belly.
  double chordDeviationMid() {
    var dev = 0.0;
    for (int i = 0; i < pts.length; i++) {
      final ti = t[i];
      if (ti < 0.18 || ti > 0.82 || (ti - peakT).abs() < 0.05) continue;
      if (peakT <= 0.0 || peakT >= 1.0) continue;
      final expected = depth *
          (ti <= peakT ? ti / peakT : (1.0 - ti) / (1.0 - peakT));
      final d = (v[i] - expected).abs() / depth.abs();
      if (d > dev) dev = d;
    }
    return dev;
  }

  bool matchesProfile(
    DelimiterKind kind,
    double safeScale, {
    double rmsPx = 5.5,
    double rmsSpan = 0.065,
    double maxPx = 12.0,
    double maxSpan = 0.14,
  }) {
    var sq = 0.0;
    var maxDev = 0.0;
    for (int i = 0; i < pts.length; i++) {
      final expected =
          depth * ShapeRecognizer._delimiterProfileV(kind, remapT(t[i]));
      final dev = (v[i] - expected).abs();
      sq += dev * dev;
      if (dev > maxDev) maxDev = dev;
    }
    final rms = math.sqrt(sq / pts.length);
    // Hand-sized tolerance (brace/paren): a real hand wobbles a
    // few px around the model even when the shape is unambiguous.
    // The specific guards (ratio/shoulder/cusp/hook) carry the
    // rejections; this only checks overall profile agreement.
    return rms <= math.max(rmsPx / safeScale, span * rmsSpan) &&
        maxDev <= math.max(maxPx / safeScale, span * maxSpan);
  }

  /// Canonical result: axis rectified to exact vertical/horizontal
  /// when within 20 degrees of it, tips symmetric around the chord
  /// midpoint, depth re-projected on the clean perpendicular.
  DetectedDelimiter finish(DelimiterKind kind, double rawDepth) {
    final mid = (start + end) / 2;
    var uClean = u;
    final tilt = math.atan2(u.dy.abs(), u.dx.abs());
    const rectify = 20.0 * math.pi / 180.0;
    if (tilt <= rectify || tilt >= math.pi / 2 - rectify) {
      uClean = tilt <= math.pi / 4
          ? Offset(u.dx < 0 ? -1 : 1, 0)
          : Offset(0, u.dy < 0 ? -1 : 1);
    }
    final perpClean = Offset(-uClean.dy, uClean.dx);
    final peakPoint = mid + perp * rawDepth;
    final rel = peakPoint - mid;
    final cleanDepth = rel.dx * perpClean.dx + rel.dy * perpClean.dy;
    return DetectedDelimiter(
      kind,
      mid - uClean * (span / 2),
      mid + uClean * (span / 2),
      cleanDepth,
    );
  }
}
