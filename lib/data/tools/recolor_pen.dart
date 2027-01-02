import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/_circle_stroke.dart';
import 'package:saber/components/canvas/_rectangle_stroke.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/data/tools/_tool.dart';
import 'package:sbn/change.dart';
import 'package:sbn/tool_id.dart';

/// Sensitive point-by-point ink recoloring brush (letter by letter).
///
/// Reuses precise vertex/segment distance checks (not just bounding-box hits)
/// and groups all strokes recolored during a single drag into one Undo/Redo
/// [HistoricColorChange] entry without modifying the `.sbn2` format.
class RecolorPen extends Tool {
  new _();

  static final currentRecolorPen = RecolorPen._();

  /// Fixed default hit-test radius in logical canvas pixels, calibrated for
  /// letter-by-letter precision without a size slider in the UI.
  static const defaultRadius = 9.0;

  /// Target color applied to strokes touched by the brush tip.
  Color color = Colors.red;

  /// Fixed default tip radius in logical canvas pixels.
  double get size => defaultRadius;

  final Map<Stroke, Change<Color>> _pendingChanges = {};
  final Map<EditableShape, Change<Color>> _pendingShapeChanges = {};

  @override
  ToolId get toolId => ToolId.fountainPen;

  /// Checks [strokes] against the brush tip at [position] (and along the drag
  /// segment from [previousPosition] to [position] when provided), recoloring
  /// any touched stroke immediately for live repainting.
  ///
  /// Returns true if at least one stroke changed color.
  bool recolorAt(
    Offset position,
    List<Stroke> strokes, {
    Offset? previousPosition,
    double? radiusOverride,
    List<EditableShape> shapes = const [],
  }) {
    if (!position.dx.isFinite || !position.dy.isFinite) return false;
    final radius = (radiusOverride ?? size).isFinite
        ? math.max(0.0, radiusOverride ?? size)
        : size;
    final from = previousPosition != null &&
            previousPosition.dx.isFinite &&
            previousPosition.dy.isFinite
        ? previousPosition
        : position;
    final segBounds = Rect.fromPoints(from, position).inflate(radius + 2.0);
    bool anyChanged = false;

    for (final stroke in strokes) {
      if (stroke.color == color) continue;
      try {
        final halfStroke = stroke.options.size * 0.5;
        if (!segBounds.overlaps(stroke.fastBounds.inflate(halfStroke))) {
          continue;
        }
        final effectiveRadius = radius + stroke.options.size * 0.35;
        if (_strokeTouchedBySegment(stroke, from, position, effectiveRadius)) {
          final existing = _pendingChanges[stroke];
          _pendingChanges[stroke] = Change<Color>(
            previous: existing?.previous ?? stroke.color,
            current: color,
          );
          stroke.color = color;
          anyChanged = true;
        }
      } catch (_) {
        // One malformed stroke must never trap the whole drag.
        continue;
      }
    }

    if (shapes.isNotEmpty) {
      anyChanged = _recolorShapesAt(from, position, segBounds, radius, shapes) ||
          anyChanged;
    }
    return anyChanged;
  }

  /// Recolors every [EditableShape] touched by the brush segment.
  /// Touching one piece of a linked two-piece arrow recolors both
  /// pieces, even when the touched piece already has the target color.
  bool _recolorShapesAt(
    Offset from,
    Offset to,
    Rect segBounds,
    double radius,
    List<EditableShape> shapes,
  ) {
    final touched = <EditableShape>{};
    for (final shape in shapes) {
      try {
        final tolerance = radius + shape.strokeWidth * 0.5;
        final bounds = shape.bounds;
        if (bounds.left.isFinite &&
            bounds.top.isFinite &&
            bounds.right.isFinite &&
            bounds.bottom.isFinite &&
            !segBounds.inflate(tolerance).overlaps(bounds)) {
          continue;
        }
        if (_shapeTouchedBySegment(shape, from, to, tolerance)) {
          touched.add(shape);
        }
      } catch (_) {
        continue;
      }
    }
    if (touched.isEmpty) return false;

    // Expand to linked partners (shaft <-> chevron head).
    final toRecolor = <EditableShape>{...touched};
    for (final shape in touched) {
      final link = shape.linkId;
      // Arrow pieces recolor together; a table piece recolors alone.
      if (link == null || link.startsWith('table_')) continue;
      for (final other in shapes) {
        if (other.linkId == link) toRecolor.add(other);
      }
    }

    var anyChanged = false;
    for (final shape in toRecolor) {
      if (shape.color == color) continue;
      final existing = _pendingShapeChanges[shape];
      _pendingShapeChanges[shape] = Change<Color>(
        previous: existing?.previous ?? shape.color,
        current: color,
      );
      shape.color = color;
      anyChanged = true;
    }
    return anyChanged;
  }

  static bool _shapeTouchedBySegment(
    EditableShape shape,
    Offset from,
    Offset to,
    double tolerance,
  ) {
    bool polylineTouched(List<Offset> points, {bool closed = false}) {
      if (points.isEmpty) return false;
      if (points.length == 1) {
        return _distPointToSegment(points.first, from, to) <= tolerance;
      }
      for (var i = 1; i < points.length; i++) {
        if (_distSegmentToSegment(points[i - 1], points[i], from, to) <=
            tolerance) {
          return true;
        }
      }
      return closed &&
          _distSegmentToSegment(points.last, points.first, from, to) <=
              tolerance;
    }

    if (shape is EditableArrow) {
      // snapSegments only carries the shaft; the wings must paint too.
      final (wing1, wing2) = shape.wings;
      return _distSegmentToSegment(shape.start, shape.end, from, to) <=
              tolerance ||
          _distSegmentToSegment(wing1, shape.end, from, to) <= tolerance ||
          _distSegmentToSegment(shape.end, wing2, from, to) <= tolerance;
    }
    final segments = shape.snapSegments;
    if (segments.isNotEmpty) {
      for (final (a, b) in segments) {
        if (_distSegmentToSegment(a, b, from, to) <= tolerance) return true;
      }
      return false;
    }
    if (shape is EditableCurveShape) {
      return polylineTouched(shape.samplePoints());
    }
    if (shape is EditableDelimiter) {
      return polylineTouched(shape.samplePoints());
    }
    if (shape is EditableOval) {
      return polylineTouched(
        shape.samplePerimeterPoints(segments: 72),
        closed: true,
      );
    }
    // Fallback: sample the brush segment against the shape's own
    // point hit-test (step well under the tolerance so a fast drag
    // cannot jump over the shape).
    final distance = (to - from).distance;
    final step = math.max(1.0, tolerance * 0.75);
    final steps = math.min(256, math.max(1, (distance / step).ceil()));
    for (var i = 0; i <= steps; i++) {
      final point = Offset.lerp(from, to, i / steps)!;
      if (shape.hitTestBody(point, tolerance)) return true;
    }
    return false;
  }

  /// Finalizes the current drag and returns the grouped color changes
  /// (`{stroke: Change(previous, current)}`) for a single History action.
  /// Finalizes the drag for strokes AND shapes in one grouped change.
  /// Hosts should prefer this over [onDragEnd] so shape recolors are
  /// recorded in the same single Undo/Redo step.
  ({
    Map<Stroke, Change<Color>> strokes,
    Map<EditableShape, Change<Color>> shapes,
  }) finishDrag() {
    final strokeResult = <Stroke, Change<Color>>{
      for (final entry in _pendingChanges.entries)
        if (entry.value.previous != entry.value.current)
          entry.key: entry.value,
    };
    final shapeResult = <EditableShape, Change<Color>>{
      for (final entry in _pendingShapeChanges.entries)
        if (entry.value.previous != entry.value.current)
          entry.key: entry.value,
    };
    _pendingChanges.clear();
    _pendingShapeChanges.clear();
    return (strokes: strokeResult, shapes: shapeResult);
  }

  Map<Stroke, Change<Color>> onDragEnd() => finishDrag().strokes;

  /// Aborts the drag, restoring every live-recolored stroke/shape to
  /// its pre-drag color and clearing all pending state. Used on
  /// pointer cancel / tool switch / exception so pending changes can
  /// never leak into the next gesture.
  void cancelDrag() {
    for (final entry in _pendingChanges.entries) {
      entry.key.color = entry.value.previous;
    }
    for (final entry in _pendingShapeChanges.entries) {
      entry.key.color = entry.value.previous;
    }
    _pendingChanges.clear();
    _pendingShapeChanges.clear();
  }

  bool get hasPendingChanges =>
      _pendingChanges.isNotEmpty || _pendingShapeChanges.isNotEmpty;

  static bool _strokeTouchedBySegment(
    Stroke stroke,
    Offset from,
    Offset to,
    double radius,
  ) {
    if (stroke is CircleStroke) {
      final dFrom = (from - stroke.center).distance;
      final dTo = (to - stroke.center).distance;
      final dMin = _distPointToSegment(stroke.center, from, to);
      final dMax = dFrom > dTo ? dFrom : dTo;
      return dMin <= stroke.radius + radius && dMax >= stroke.radius - radius;
    }

    if (stroke is RectangleStroke) {
      final r = stroke.rect;
      final rawCorners = [
        r.topLeft,
        r.topRight,
        r.bottomRight,
        r.bottomLeft,
      ];
      final corners = stroke.rotation == 0
          ? rawCorners
          : [
              for (final q in rawCorners)
                EditableShape.rotatePoint(q, r.center, stroke.rotation),
            ];
      for (int i = 0; i < 4; i++) {
        if (_distSegmentToSegment(
              corners[i],
              corners[(i + 1) % 4],
              from,
              to,
            ) <=
            radius) {
          return true;
        }
      }
      return false;
    }

    final pts = stroke.rawCenterPoints;
    if (pts.isNotEmpty) {
      if (pts.length == 1) {
        return _distPointToSegment(pts.first, from, to) <= radius;
      }
      for (int i = 0; i < pts.length - 1; i++) {
        if (_distSegmentToSegment(pts[i], pts[i + 1], from, to) <= radius) {
          return true;
        }
      }
      return false;
    }

    // Fallback to lowQualityPolygon (same strategy as Eraser)
    final poly = stroke.lowQualityPolygon;
    if (poly.isEmpty) return false;
    final int verticesToSkip = switch (poly.length) {
      < 100 => 0,
      < 1000 => 1,
      _ => 2,
    };
    for (int i = 0; i < poly.length; i += verticesToSkip + 1) {
      if (_distPointToSegment(poly[i], from, to) <= radius) return true;
    }
    return false;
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

  static double _cross(Offset a, Offset b, Offset c) =>
      (b.dx - a.dx) * (c.dy - a.dy) - (b.dy - a.dy) * (c.dx - a.dx);

  static bool _onSegment(Offset a, Offset b, Offset p) {
    const eps = 1e-6;
    return p.dx >= math.min(a.dx, b.dx) - eps &&
        p.dx <= math.max(a.dx, b.dx) + eps &&
        p.dy >= math.min(a.dy, b.dy) - eps &&
        p.dy <= math.max(a.dy, b.dy) + eps;
  }

  static bool _segsIntersect(Offset a, Offset b, Offset c, Offset d) {
    const eps = 1e-9;
    final d1 = _cross(c, d, a);
    final d2 = _cross(c, d, b);
    final d3 = _cross(a, b, c);
    final d4 = _cross(a, b, d);
    if (((d1 > eps && d2 < -eps) || (d1 < -eps && d2 > eps)) &&
        ((d3 > eps && d4 < -eps) || (d3 < -eps && d4 > eps))) {
      return true;
    }
    if (d1.abs() <= eps && _onSegment(c, d, a)) return true;
    if (d2.abs() <= eps && _onSegment(c, d, b)) return true;
    if (d3.abs() <= eps && _onSegment(a, b, c)) return true;
    if (d4.abs() <= eps && _onSegment(a, b, d)) return true;
    return false;
  }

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
}
