import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/_circle_stroke.dart';
import 'package:saber/components/canvas/_rectangle_stroke.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/data/tools/_tool.dart';
import 'package:sbn/change.dart';
import 'package:sbn/tool_id.dart';

/// Sensitive point-by-point ink recoloring brush (letter by letter).
///
/// Reuses precise vertex/segment distance checks (not just bounding-box hits)
/// and groups all strokes recolored during a single drag into one Undo/Redo
/// [HistoricColorChange] entry without modifying the `.sbn2` format.
class RecolorPen extends Tool {
  RecolorPen._();

  static final RecolorPen currentRecolorPen = RecolorPen._();

  /// Fixed default hit-test radius in logical canvas pixels, calibrated for
  /// letter-by-letter precision without a size slider in the UI.
  static const double defaultRadius = 9.0;

  /// Target color applied to strokes touched by the brush tip.
  Color color = Colors.red;

  /// Fixed default tip radius in logical canvas pixels.
  double get size => defaultRadius;

  final Map<Stroke, Change<Color>> _pendingChanges = {};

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
  }) {
    final radius = radiusOverride ?? size;
    final from = previousPosition ?? position;
    final segBounds = Rect.fromPoints(from, position).inflate(radius + 2.0);
    bool anyChanged = false;

    for (final stroke in strokes) {
      if (stroke.color == color) continue;

      final halfStroke = stroke.options.size * 0.5;
      if (!segBounds.overlaps(stroke.fastBounds.inflate(halfStroke))) {
        continue;
      }

      final effectiveRadius = radius + stroke.options.size * 0.35;
      if (_strokeTouchedBySegment(stroke, from, position, effectiveRadius)) {
        final existing = _pendingChanges[stroke];
        if (existing == null) {
          _pendingChanges[stroke] = Change<Color>(
            previous: stroke.color,
            current: color,
          );
        } else {
          _pendingChanges[stroke] = Change<Color>(
            previous: existing.previous,
            current: color,
          );
        }
        stroke.color = color;
        anyChanged = true;
      }
    }

    return anyChanged;
  }

  /// Finalizes the current drag and returns the grouped color changes
  /// (`{stroke: Change(previous, current)}`) for a single History action.
  Map<Stroke, Change<Color>> onDragEnd() {
    final result = <Stroke, Change<Color>>{};
    for (final entry in _pendingChanges.entries) {
      if (entry.value.previous != entry.value.current) {
        result[entry.key] = entry.value;
      }
    }
    _pendingChanges.clear();
    return result;
  }

  static bool _strokeTouchedBySegment(
    Stroke stroke,
    Offset from,
    Offset to,
    double radius,
  ) {
    if (stroke is CircleStroke) {
      final dFrom = ((from - stroke.center).distance - stroke.radius).abs();
      if (dFrom <= radius) return true;
      final dTo = ((to - stroke.center).distance - stroke.radius).abs();
      if (dTo <= radius) return true;
      // Check closest point on segment to circle center
      final distCenter = _distPointToSegment(stroke.center, from, to);
      return (distCenter - stroke.radius).abs() <= radius;
    }

    if (stroke is RectangleStroke) {
      final r = stroke.rect;
      final edges = [
        (r.topLeft, r.topRight),
        (r.topRight, r.bottomRight),
        (r.bottomRight, r.bottomLeft),
        (r.bottomLeft, r.topLeft),
      ];
      for (final (a, b) in edges) {
        if (_distSegmentToSegment(a, b, from, to) <= radius) return true;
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
