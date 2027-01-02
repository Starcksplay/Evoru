import 'dart:math' as math;
import 'dart:ui';

import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_circle_stroke.dart';
import 'package:saber/components/canvas/_rectangle_stroke.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/_tool.dart';
import 'package:sbn/tool_id.dart';

enum EraserMode { stroke, precise }

double square(double x) => x * x;
double sqrDistanceBetween(Offset p1, Offset p2) =>
    square(p1.dx - p2.dx) + square(p1.dy - p2.dy);

class Eraser extends Tool {
  double size;
  EraserMode mode;

  List<Stroke> _erased = [];
  final List<Stroke> _preciseRemovedOriginals = [];
  final Set<Stroke> _preciseAddedFragments = {};

  new({double? size, EraserMode? mode})
    : size = size ?? stows.lastEraserSize.value,
      mode = mode ?? stows.eraserMode.value;

  @override
  ToolId get toolId => .eraser;

  /// Returns any [strokes] that are close to the given [eraserPos] (whole-stroke mode).
  List<Stroke> checkForOverlappingStrokes(
    Offset eraserPos,
    List<Stroke> strokes, {
    double? radiusOverride,
  }) {
    final effectiveSqrSize = square(radiusOverride ?? size);
    final List<Stroke> overlapping = [];
    for (int i = 0; i < strokes.length; i++) {
      final stroke = strokes[i];
      if (_shouldStrokeBeErased(eraserPos, stroke, effectiveSqrSize)) {
        overlapping.add(stroke);
        _erased.add(stroke);
      }
    }
    return overlapping;
  }

  /// Vector precise erasing along segment [from] -> [to] with [radius].
  /// Splits intersecting strokes into independent surviving fragments and tracks
  /// original strokes vs. new fragments for single-step Undo/Redo.
  /// Returns true if any stroke was modified.
  bool checkAndSplitPrecise(
    Offset from,
    Offset to,
    double radius,
    List<Stroke> pageStrokes,
  ) {
    if (!from.dx.isFinite ||
        !from.dy.isFinite ||
        !to.dx.isFinite ||
        !to.dy.isFinite ||
        !radius.isFinite ||
        radius <= 0) {
      return false;
    }
    final segBounds = Rect.fromPoints(from, to).inflate(radius + 2.0);
    final maxSegStep = math.max(2.0, radius * 0.5);
    bool anyModified = false;

    final snapshot = List<Stroke>.from(pageStrokes);
    for (final stroke in snapshot) {
      if (stroke is CircleStroke || stroke is RectangleStroke) {
        final effectiveRadius = radius + stroke.options.size * 0.35;
        bool hitShape = false;
        if (stroke is CircleStroke) {
          final dFrom = (from - stroke.center).distance;
          final dTo = (to - stroke.center).distance;
          final dMin = _distPointToSegment(stroke.center, from, to);
          final dMax = math.max(dFrom, dTo);
          hitShape = dMin <= stroke.radius + effectiveRadius &&
              dMax >= stroke.radius - effectiveRadius;
        } else if (stroke is RectangleStroke) {
          final poly = stroke.lowQualityPolygon;
          for (int i = 0; i < poly.length; i++) {
            if (_distSegmentToSegment(
                  poly[i],
                  poly[(i + 1) % poly.length],
                  from,
                  to,
                ) <=
                effectiveRadius) {
              hitShape = true;
              break;
            }
          }
        }
        if (hitShape) {
          final insertIdx = pageStrokes.indexOf(stroke);
          if (insertIdx != -1) {
            pageStrokes.removeAt(insertIdx);
            _preciseRemovedOriginals.add(stroke);
            anyModified = true;
          }
        }
        continue;
      }
      if (stroke.points.isEmpty) continue;

      final halfStroke = stroke.options.size * 0.5;
      final strokeBounds = _computePointsBounds(stroke.points).inflate(halfStroke);
      if (!segBounds.overlaps(strokeBounds)) continue;

      final effectiveRadius = radius + stroke.options.size * 0.35;
      final isIntentionalDot =
          stroke.points.length <= 2 &&
          stroke.points.first.distanceSquaredTo(stroke.points.last) <= 4.0;

      // Quick check if any segment actually comes near the eraser segment
      if (!_strokeIntersectsSegment(stroke.points, from, to, effectiveRadius)) {
        continue;
      }

      // Subdivide long segments (> radius * 0.5) so fast lines cut cleanly
      final subdivided = _subdividePoints(stroke.points, maxSegStep);

      final fragments = <List<PointVector>>[];
      var currentRun = <PointVector>[];
      bool erasedAnyPoint = false;

      for (final pt in subdivided) {
        final d = _distPointToSegment(Offset(pt.x, pt.y), from, to);
        if (d <= effectiveRadius) {
          erasedAnyPoint = true;
          if (currentRun.isNotEmpty) {
            fragments.add(currentRun);
            currentRun = <PointVector>[];
          }
        } else {
          currentRun.add(pt);
        }
      }
      if (currentRun.isNotEmpty) {
        fragments.add(currentRun);
      }

      if (!erasedAnyPoint) continue;

      anyModified = true;
      final insertIdx = pageStrokes.indexOf(stroke);
      if (insertIdx == -1) continue;
      pageStrokes.removeAt(insertIdx);

      // Track original stroke for single-step Undo/Redo
      if (_preciseAddedFragments.contains(stroke)) {
        _preciseAddedFragments.remove(stroke);
      } else {
        _preciseRemovedOriginals.add(stroke);
      }

      int offset = 0;
      for (final run in fragments) {
        // Discard tiny fragments (< 2 points) unless it was an intentional dot
        if (run.length < 2 && !isIntentionalDot) continue;
        final frag = Stroke(
          color: stroke.color,
          pressureEnabled: stroke.pressureEnabled,
          options: stroke.options.copyWith(
            isComplete: true,
          ),
          pageIndex: stroke.pageIndex,
          page: stroke.page,
          toolId: stroke.toolId,
        )
          ..drawnCoordinateScale = stroke.drawnCoordinateScale
          ..points.addAll(run)
          ..markPolygonNeedsUpdating();
        pageStrokes.insert(insertIdx + offset, frag);
        _preciseAddedFragments.add(frag);
        offset++;
      }
    }

    return anyModified;
  }

  /// Returns the strokes that have been erased during this drag (whole-stroke mode).
  List<Stroke> onDragEnd() {
    final List<Stroke> erased = _erased;
    _erased = [];
    return erased;
  }

  /// Returns (removedOriginals, addedFragments) accumulated across the entire
  /// precise-eraser drag so they can be recorded as a single Undo/Redo step.
  (List<Stroke> removed, List<Stroke> added) onPreciseDragEnd() {
    final removed = List<Stroke>.from(_preciseRemovedOriginals);
    final added = List<Stroke>.from(_preciseAddedFragments);
    _preciseRemovedOriginals.clear();
    _preciseAddedFragments.clear();
    return (removed, added);
  }

  static Rect _computePointsBounds(List<PointVector> pts) {
    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;
    for (final p in pts) {
      if (p.x < minX) minX = p.x;
      if (p.y < minY) minY = p.y;
      if (p.x > maxX) maxX = p.x;
      if (p.y > maxY) maxY = p.y;
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  static bool _strokeIntersectsSegment(
    List<PointVector> pts,
    Offset from,
    Offset to,
    double radius,
  ) {
    if (pts.length == 1) {
      return _distPointToSegment(Offset(pts.first.x, pts.first.y), from, to) <=
          radius;
    }
    for (int i = 0; i < pts.length - 1; i++) {
      final a = Offset(pts[i].x, pts[i].y);
      final b = Offset(pts[i + 1].x, pts[i + 1].y);
      if (_distSegmentToSegment(a, b, from, to) <= radius) return true;
    }
    return false;
  }

  static List<PointVector> _subdividePoints(
    List<PointVector> pts,
    double maxStep,
  ) {
    if (pts.length < 2) return List<PointVector>.from(pts);
    final out = <PointVector>[pts.first];
    for (int i = 1; i < pts.length; i++) {
      final a = pts[i - 1];
      final b = pts[i];
      final dx = b.x - a.x;
      final dy = b.y - a.y;
      final dist = math.sqrt(dx * dx + dy * dy);
      if (dist > maxStep) {
        final steps = math.min(512, (dist / maxStep).ceil());
        for (int s = 1; s < steps; s++) {
          final t = s / steps;
          final pA = a.pressure;
          final pB = b.pressure;
          final p = (pA != null && pB != null)
              ? (pA + (pB - pA) * t)
              : (pA ?? pB);
          out.add(PointVector(a.x + dx * t, a.y + dy * t, p));
        }
      }
      out.add(b);
    }
    return out;
  }

  static double _distPointToSegment(Offset p, Offset a, Offset b) {
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    final len2 = dx * dx + dy * dy;
    if (len2 == 0.0) return (p - a).distance;
    final t = (((p.dx - a.dx) * dx + (p.dy - a.dy) * dy) / len2).clamp(
      0.0,
      1.0,
    );
    return (p - Offset(a.dx + t * dx, a.dy + t * dy)).distance;
  }

  static bool _ccw(Offset a, Offset b, Offset c) =>
      (c.dy - a.dy) * (b.dx - a.dx) > (b.dy - a.dy) * (c.dx - a.dx);

  static bool _segsIntersect(Offset a, Offset b, Offset c, Offset d) =>
      (_ccw(a, c, d) != _ccw(b, c, d)) && (_ccw(a, b, c) != _ccw(a, b, d));

  static double _distSegmentToSegment(
    Offset a,
    Offset b,
    Offset c,
    Offset d,
  ) {
    if (_segsIntersect(a, b, c, d)) return 0.0;
    return math.min(
      math.min(_distPointToSegment(a, c, d), _distPointToSegment(b, c, d)),
      math.min(_distPointToSegment(c, a, b), _distPointToSegment(d, a, b)),
    );
  }

  static bool _shouldStrokeBeErased(
    Offset eraserPos,
    Stroke stroke,
    double sqrSize,
  ) {
    if (stroke.length <= 3) {
      if (stroke.lowQualityPath.contains(eraserPos)) return true;
    }

    /// skip checking every few vertices for performance
    final int verticesToSkip = switch (stroke.lowQualityPolygon.length) {
      < 100 => 0,
      < 1000 => 1,
      _ => 2,
    };

    for (
      int i = 0;
      i < stroke.lowQualityPolygon.length;
      i += verticesToSkip + 1
    ) {
      final Offset strokeVertex = stroke.lowQualityPolygon[i];
      if (sqrDistanceBetween(strokeVertex, eraserPos) <= sqrSize) return true;
    }
    return false;
  }
}
