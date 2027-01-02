// ignore_for_file: deprecated_member_use
import 'dart:math' as math;
import 'dart:ui';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:saber/components/canvas/shape_recognizer.dart';
import 'package:saber/data/extensions/color_extensions.dart';

/// Lightweight repaint signal for the editable-shapes layer only.
///
/// The A4 canvas passes this as the `repaint` listenable of the shapes
/// `CustomPainter` (in its own `RepaintBoundary`), so dragging a shape
/// repaints just the shapes and never the dry ink underneath. The
/// controller notifies it at the END of
/// [EditableShapesController.onPointerMove], after a linked arrow's
/// shaft and head have both been updated, so a
/// listener always observes `shaft.end == head.tip`.
class ShapesRepaintNotifier extends ChangeNotifier {
  var _disposed = false;

  void notify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    super.dispose();
  }
}

/// --- Adaptive handles + A4 hard walls (pure, testable) ---
/// Visual handle radius in SCREEN px. Shrinks for small shapes / close
/// handles so circles stop covering the shape; floor 4.5, cap 11.
/// This is ONLY the painted size: grab tolerances never use it.
double adaptiveHandleRadiusScreen({
  required List<Offset> handlePositions,
  required Rect bounds,
  required double zoom,
}) {
  final safeZoom = zoom.isFinite && zoom > 0 ? zoom : 1.0;
  final span = bounds.width.isFinite && bounds.height.isFinite
      ? math.max(bounds.width.abs(), bounds.height.abs())
      : 0.0;
  var limit = span * safeZoom * 0.18;
  if (handlePositions.length >= 2) {
    var minDist = double.infinity;
    for (var i = 0; i < handlePositions.length; i++) {
      for (var j = i + 1; j < handlePositions.length; j++) {
        final d = (handlePositions[i] - handlePositions[j]).distance;
        if (d.isFinite && d < minDist) minDist = d;
      }
    }
    if (minDist.isFinite) {
      limit = math.min(limit, minDist * safeZoom * 0.28);
    }
  }
  return math.min(11.0, limit).clamp(4.5, 11.0);
}

/// Visual handle radius in WORLD units (paint with this).
double adaptiveHandleRadius({
  required List<Offset> handlePositions,
  required Rect bounds,
  required double zoom,
}) {
  final safeZoom = zoom.isFinite && zoom > 0 ? zoom : 1.0;
  return adaptiveHandleRadiusScreen(
        handlePositions: handlePositions,
        bounds: bounds,
        zoom: safeZoom,
      ) /
      safeZoom;
}

/// Index of the NEAREST handle within [tolerance] of [pos], or null.
/// Ties keep the earliest index. Grab radius itself is unchanged.
int? nearestHandleIndex(List<Offset> handles, Offset pos, double tolerance) {
  int? best;
  var bestDist = tolerance;
  for (var i = 0; i < handles.length; i++) {
    final d = (pos - handles[i]).distance;
    if (d.isFinite && d <= tolerance && (best == null || d < bestDist)) {
      best = i;
      bestDist = d;
    }
  }
  return best;
}

Offset clampPointToPage(Offset point, Rect page) => Offset(
      point.dx.clamp(page.left, page.right),
      point.dy.clamp(page.top, page.bottom),
    );

/// Per-axis hard wall: [delta] reduced so [bounds] cannot cross [page]
/// on either axis (slides along the other). Content already outside
/// (legacy) is not yanked in: it just cannot go further out that way,
/// and an axis wider/taller than the page is frozen on that axis.
Offset clampDeltaToPage(
  Rect bounds,
  Offset delta,
  Rect page, {
  bool clampX = true,
  bool clampY = true,
}) {
  var dx = delta.dx;
  var dy = delta.dy;
  if (clampX && dx.isFinite) {
    dx = dx.clamp(
      -math.max(0.0, bounds.left - page.left),
      math.max(0.0, page.right - bounds.right),
    );
  }
  if (clampY && dy.isFinite) {
    dy = dy.clamp(
      -math.max(0.0, bounds.top - page.top),
      math.max(0.0, page.bottom - bounds.bottom),
    );
  }
  return Offset(dx, dy);
}

/// Translation that pushes [bounds] back inside [page] (0 if inside).
/// If it does not fit on an axis, aligns that axis to the page start.
Offset pushInDeltaToPage(Rect bounds, Rect page) {
  double axis(double start, double end, double pageStart, double pageEnd) {
    if (end - start >= pageEnd - pageStart) return pageStart - start;
    if (start < pageStart) return pageStart - start;
    if (end > pageEnd) return pageEnd - end;
    return 0.0;
  }

  return Offset(
    axis(bounds.left, bounds.right, page.left, page.right),
    axis(bounds.top, bounds.bottom, page.top, page.bottom),
  );
}

/// Total amount [bounds] sticks out of [page] (0 when fully inside).
double pageOverflowAmount(Rect bounds, Rect page) =>
    math.max(0.0, page.left - bounds.left) +
    math.max(0.0, bounds.right - page.right) +
    math.max(0.0, page.top - bounds.top) +
    math.max(0.0, bounds.bottom - page.bottom);

enum SnapKind { none, vertex, edge, angle }

class SnapResult {
  final Offset point;
  final SnapKind kind;
  const new(this.point, this.kind);
}

class ShapeEditDelta {
  final String id;
  final Map<String, dynamic> beforeJson;
  final Map<String, dynamic> afterJson;

  /// Other shapes changed by the same gesture (table group: the
  /// rect plus its divider lines), so one Undo restores all.
  final List<ShapeEditDelta> extraEdits;
  const new({
    required this.id,
    required this.beforeJson,
    required this.afterJson,
    this.extraEdits = const [],
  });
}

abstract class EditableShape {
  final String id;
  Color color;
  double strokeWidth;
  bool squareCaps;

  /// Transient (never persisted): when this shape was created in this
  /// session. Loaded shapes stay null, so an old '<' can never combine
  /// with a line drawn later into an arrow (5-second window).
  DateTime? createdAt;

  /// Link group id, persisted as 'link' (older versions ignore the
  /// unknown key). Two kinds: 'link_...' = two-piece arrow (shaft
  /// [EditableLine] + head [EditableChevron] joined at the joint);
  /// 'table_...' = quick table, in two flavours sharing the link:
  /// one [EditableRect] + its internal divider [EditableLine]s
  /// snapped wall to wall, or a lines-only grid of horizontal /
  /// vertical [EditableLine]s that cross or T-touch each other (no
  /// rect). Null = standalone shape.
  String? linkId;

  new({
    required this.id,
    required this.color,
    required this.strokeWidth,
    this.squareCaps = false,
  });

  List<Offset> get handles;
  List<Offset> get snapVertices => handles;
  List<(Offset, Offset)> get snapSegments => const [];
  Rect get bounds;
  List<Offset> samplePerimeterPoints();
  void scaleAround(Offset pivot, double sx, double sy);

  static Offset scalePoint(Offset p, Offset pivot, double sx, double sy) => Offset(
        pivot.dx + (p.dx - pivot.dx) * sx,
        pivot.dy + (p.dy - pivot.dy) * sy,
      );

  void moveHandle(int handleIndex, Offset newPos, {bool mirrorHandles = false});
  void translate(Offset delta);
  void rotateAround(Offset pivot, double angleRad);
  static Offset rotatePoint(Offset p, Offset pivot, double angleRad) {
    final c = math.cos(angleRad), sn = math.sin(angleRad);
    final d = p - pivot;
    return pivot + Offset(d.dx * c - d.dy * sn, d.dx * sn + d.dy * c);
  }
  bool hitTestBody(Offset pt, double tolerance);
  void paint(Canvas canvas, Paint paint);

  Map<String, dynamic> toJson();
  EditableShape clone() => EditableShape.fromJson(toJson())!;

  static double _finiteOr(double value, double fallback) =>
      value.isFinite ? value : fallback;

  static Offset _finiteOffset(Offset point, Offset fallback) => Offset(
        _finiteOr(point.dx, fallback.dx),
        _finiteOr(point.dy, fallback.dy),
      );

  static Rect _finiteRect(Rect rect, Offset fallback) {
    var result = Rect.fromLTRB(
      _finiteOr(rect.left, fallback.dx - 20),
      _finiteOr(rect.top, fallback.dy - 20),
      _finiteOr(rect.right, fallback.dx + 20),
      _finiteOr(rect.bottom, fallback.dy + 20),
    );
    if (result.width < 1 || result.height < 1) {
      result = Rect.fromCenter(
        center: _finiteOffset(result.center, fallback),
        width: math.max(10, result.width.abs()),
        height: math.max(10, result.height.abs()),
      );
    }
    return result;
  }

  static bool _rectIsFinite(Rect rect) =>
      rect.left.isFinite &&
      rect.top.isFinite &&
      rect.right.isFinite &&
      rect.bottom.isFinite;

  /// Replaces NaN/Infinity geometry with finite values around [fallback].
  /// Returns true when anything had to be repaired. This never throws: a
  /// single malformed shape must not be able to trap a gesture or a paint.
  bool sanitizeGeometry(Offset fallback) {
    var changed = false;
    Offset fixPoint(Offset point) {
      final fixed = _finiteOffset(point, fallback);
      if (fixed != point) changed = true;
      return fixed;
    }

    if (!strokeWidth.isFinite || strokeWidth <= 0) {
      strokeWidth = 3;
      changed = true;
    } else if (strokeWidth > 64) {
      strokeWidth = 64;
      changed = true;
    }

    final shape = this;
    if (shape is EditableArrow) {
      shape.start = fixPoint(shape.start);
      shape.end = fixPoint(shape.end);
      double? fixPositive(double? value) {
        if (value == null) return null;
        if (!value.isFinite || value <= 0) {
          changed = true;
          return null;
        }
        return value;
      }

      double? fixAngle(double? value) {
        if (value == null || value.isFinite) return value;
        changed = true;
        return null;
      }

      shape.headLen = fixPositive(shape.headLen);
      shape.headLen1 = fixPositive(shape.headLen1);
      shape.headLen2 = fixPositive(shape.headLen2);
      shape.wingAngleRad = fixAngle(shape.wingAngleRad);
      shape.wingAngle1Rad = fixAngle(shape.wingAngle1Rad);
      shape.wingAngle2Rad = fixAngle(shape.wingAngle2Rad);
    } else if (shape is EditableLine) {
      shape.start = fixPoint(shape.start);
      shape.end = fixPoint(shape.end);
    } else if (shape is EditableRect) {
      final fixed = _finiteRect(shape.rect, fallback);
      if (fixed != shape.rect) changed = true;
      shape.rect = fixed;
      if (!shape.rotation.isFinite) {
        shape.rotation = 0;
        changed = true;
      }
    } else if (shape is EditableOval) {
      final fixed = _finiteRect(shape.rect, fallback);
      if (fixed != shape.rect) changed = true;
      shape.rect = fixed;
      if (!shape.rotation.isFinite) {
        shape.rotation = 0;
        changed = true;
      }
    } else if (shape is EditablePolygon) {
      try {
        if (shape.vertices.isEmpty) {
          shape.vertices.addAll([
            fallback + const Offset(-20, 15),
            fallback + const Offset(0, -20),
            fallback + const Offset(20, 15),
          ]);
          changed = true;
        }
        for (var i = 0; i < shape.vertices.length; i++) {
          shape.vertices[i] = fixPoint(shape.vertices[i]);
        }
      } catch (_) {
        // Const vertex list: leave it; clampGroupToRect skips non-finite
        // bounds instead of throwing.
      }
    } else if (shape is EditableChevron) {
      shape.arm1 = fixPoint(shape.arm1);
      shape.tip = fixPoint(shape.tip);
      shape.arm2 = fixPoint(shape.arm2);
    } else if (shape is EditableDelimiter) {
      shape.start = fixPoint(shape.start);
      shape.end = fixPoint(shape.end);
      if (!shape.depth.isFinite) {
        shape.depth = 24;
        changed = true;
      }
    } else if (shape is EditableCurveShape) {
      shape.left = fixPoint(shape.left);
      shape.apex = fixPoint(shape.apex);
      shape.right = fixPoint(shape.right);
      if (!shape.apexU.isFinite || shape.apexU < 0 || shape.apexU > 1) {
        shape.apexU = _finiteOr(shape.apexU, 0.5).clamp(0.0, 1.0);
        changed = true;
      }
      var maxAbsNormalizedY = 0.0;
      try {
        for (var i = 0; i < shape.normalizedPoints.length; i++) {
          final point = shape.normalizedPoints[i];
          final fixed = Offset(
            _finiteOr(point.dx, 0).clamp(-0.5, 1.5),
            _finiteOr(point.dy, 0).clamp(-2.0, 2.0),
          );
          if (fixed != point) changed = true;
          shape.normalizedPoints[i] = fixed;
          maxAbsNormalizedY = math.max(maxAbsNormalizedY, fixed.dy.abs());
        }
      } catch (_) {
        for (final point in shape.normalizedPoints) {
          if (point.dy.isFinite) {
            maxAbsNormalizedY = math.max(maxAbsNormalizedY, point.dy.abs());
          }
        }
      }
      // A near-zero apexV makes samplePoints() divide by ~0 and explode
      // far outside the page (the huge-sine lockup). Re-anchor it to the
      // template's real peak so the regenerated curve stays bounded.
      if (!shape.apexV.isFinite || shape.apexV.abs() < 0.02) {
        final sign = shape.apexV.isFinite && shape.apexV < 0 ? -1.0 : 1.0;
        shape.apexV = sign * math.max(0.02, maxAbsNormalizedY);
        changed = true;
      }
      if (shape is EditableSine) {
        try {
          for (var i = 0; i < shape.extrema.length; i++) {
            shape.extrema[i] = fixPoint(shape.extrema[i]);
          }
        } catch (_) {}
      }
    }
    return changed;
  }

  /// Scales (only down) and translates this shape so its bounds and
  /// handles lie inside [pageRect]. Used for newly created A4 shapes;
  /// the infinite whiteboard never calls this. Returns true if changed.
  bool clampToRect(Rect pageRect) => clampGroupToRect([this], pageRect);

  /// Group version of [clampToRect]: every shape gets the same
  /// scale/translate, so a linked arrow's shaft and head stay joined.
  static bool clampGroupToRect(List<EditableShape> shapes, Rect pageRect) {
    if (shapes.isEmpty || pageRect.isEmpty || !_rectIsFinite(pageRect)) {
      return false;
    }
    var changed = false;
    for (final shape in shapes) {
      try {
        changed = shape.sanitizeGeometry(pageRect.center) || changed;
      } catch (_) {}
    }

    Rect? combinedBounds() {
      Rect? combined;
      for (final shape in shapes) {
        try {
          final bounds = shape.bounds;
          if (!_rectIsFinite(bounds)) continue;
          combined = combined?.expandToInclude(bounds) ?? bounds;
        } catch (_) {}
      }
      return combined;
    }

    var combined = combinedBounds();
    if (combined == null) return changed;
    const eps = 0.01;
    bool inside(Rect rect) =>
        rect.left >= pageRect.left - eps &&
        rect.top >= pageRect.top - eps &&
        rect.right <= pageRect.right + eps &&
        rect.bottom <= pageRect.bottom + eps;
    if (inside(combined)) return changed;

    var scale = 1.0;
    if (combined.width > pageRect.width && combined.width > 0) {
      scale = math.min(scale, pageRect.width / combined.width);
    }
    if (combined.height > pageRect.height && combined.height > 0) {
      scale = math.min(scale, pageRect.height / combined.height);
    }
    if (scale < 1 && scale.isFinite && scale > 0) {
      final pivot = combined.topLeft;
      for (final shape in shapes) {
        try {
          // Rect/Oval scaleAround refuses results under 10px on either
          // axis, which would leave a huge-but-thin shape unclamped.
          if (shape is EditableRect) {
            shape.rect = Rect.fromPoints(
              scalePoint(shape.rect.topLeft, pivot, scale, scale),
              scalePoint(shape.rect.bottomRight, pivot, scale, scale),
            );
          } else if (shape is EditableOval) {
            shape.rect = Rect.fromPoints(
              scalePoint(shape.rect.topLeft, pivot, scale, scale),
              scalePoint(shape.rect.bottomRight, pivot, scale, scale),
            );
          } else {
            shape.scaleAround(pivot, scale, scale);
          }
        } catch (_) {}
      }
      changed = true;
      combined = combinedBounds() ?? combined;
    }

    final dx = combined.width <= pageRect.width
        ? (combined.left < pageRect.left
            ? pageRect.left - combined.left
            : combined.right > pageRect.right
                ? pageRect.right - combined.right
                : 0.0)
        : pageRect.left - combined.left;
    final dy = combined.height <= pageRect.height
        ? (combined.top < pageRect.top
            ? pageRect.top - combined.top
            : combined.bottom > pageRect.bottom
                ? pageRect.bottom - combined.bottom
                : 0.0)
        : pageRect.top - combined.top;
    if (dx != 0 || dy != 0) {
      for (final shape in shapes) {
        try {
          shape.translate(Offset(dx, dy));
        } catch (_) {}
      }
      changed = true;
    }

    // Last resort: pull any still-outside handle back onto the page so
    // every handle stays reachable, whatever the shape type.
    for (final shape in shapes) {
      try {
        final handles = shape.handles;
        for (var i = 0; i < handles.length; i++) {
          final handle = handles[i];
          if (!handle.dx.isFinite || !handle.dy.isFinite) continue;
          final clamped = Offset(
            handle.dx.clamp(pageRect.left, pageRect.right),
            handle.dy.clamp(pageRect.top, pageRect.bottom),
          );
          if (clamped != handle) {
            shape.moveHandle(i, clamped);
            changed = true;
          }
        }
      } catch (_) {}
    }
    return changed;
  }

  static const defaultMiterLimit = 4.0;
  static const double acuteJoinFallbackRad = 30.0 * math.pi / 180.0;
  static const double arrowWingAngleRad = 32.0 * math.pi / 180.0;

  /// Computes the interior angle (radians) at vertex [v] between [a] and [b].
  static double vertexAngleRad(Offset a, Offset v, Offset b) {
    final v1 = a - v;
    final v2 = b - v;
    final d1 = v1.distance;
    final d2 = v2.distance;
    if (d1 <= 1e-6 || d2 <= 1e-6) return math.pi;
    final dot = ((v1.dx * v2.dx + v1.dy * v2.dy) / (d1 * d2)).clamp(-1.0, 1.0);
    return math.acos(dot);
  }

  /// Resolves a clean [StrokeJoin] for a vertex: miter (with limit 4.0) when
  /// [squareCaps] is enabled, falling back to bevel on ultra-acute angles < 30°.
  static StrokeJoin resolveVertexJoin(
    Offset a,
    Offset v,
    Offset b,
    bool squareCaps,
  ) {
    if (!squareCaps) return StrokeJoin.round;
    return vertexAngleRad(a, v, b) < acuteJoinFallbackRad
        ? StrokeJoin.bevel
        : StrokeJoin.miter;
  }

  /// Returns the shaft endpoint retracted behind [end] along `-u` by
  /// `0.55 * strokeWidth` (capped at 40% of the shaft) so even a square cap
  /// (`+0.5 * strokeWidth`) never protrudes past the V-head vertex.
  static Offset computeRetractedShaftEnd(
    Offset start,
    Offset end, {
    required double strokeWidth,
    required bool squareCaps,
  }) {
    final delta = end - start;
    final len = delta.distance;
    if (len <= 1e-6) return end;
    final retreat = math.min(strokeWidth * 0.55, len * 0.4);
    return end - delta / len * retreat;
  }

  /// Computes symmetric arrowhead wings with identical length
  /// (`clamp(L * 0.22, min(strokeWidth * 3.5, L * 0.42), L * 0.42)`) and exact
  /// `±32°` angle relative to the reverse shaft vector.
  static (Offset, Offset) computeSymmetricArrowWings(
    Offset start,
    Offset end, {
    double strokeWidth = 4.0,
    double? headLenOverride,
    double? wingAngleRad,
  }) {
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len <= 1e-6) return (end, end);
    final safeStroke = math.max(0.5, strokeWidth);
    final maxWing = len * 0.42;
    final minWing = math.min(safeStroke * 3.5, maxWing);
    final headLen = headLenOverride ?? (len * 0.22).clamp(minWing, maxWing);
    final wingAngle = wingAngleRad ?? arrowWingAngleRad;
    final ang = math.atan2(dy, dx);
    final wing1 = Offset(
      end.dx - headLen * math.cos(ang - wingAngle),
      end.dy - headLen * math.sin(ang - wingAngle),
    );
    final wing2 = Offset(
      end.dx - headLen * math.cos(ang + wingAngle),
      end.dy - headLen * math.sin(ang + wingAngle),
    );
    return (wing1, wing2);
  }

  static Color _parseColor(dynamic v) {
    if (v is int) return Color(v);
    if (v is Int64) return Color(v.toInt());
    if (v is num) return Color(v.toInt());
    return const Color(0xFF000000);
  }

  static double _parseDouble(dynamic v, [double fallback = 0.0]) {
    if (v is num) return v.toDouble();
    if (v is Int64) return v.toDouble();
    return fallback;
  }

  static EditableShape? fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String?;
    final id = (json['id'] as String?) ?? DateTime.now().microsecondsSinceEpoch.toString();
    final color = _parseColor(json['color']);
    final strokeWidth = _parseDouble(json['strokeWidth'], 3.0);
    final squareCaps = json['squareCaps'] == true;

    switch (type) {
      case 'line':
        return EditableLine(
          id: id,
          start: Offset(_parseDouble(json['x1']), _parseDouble(json['y1'])),
          end: Offset(_parseDouble(json['x2']), _parseDouble(json['y2'])),
          color: color,
          strokeWidth: strokeWidth,
          squareCaps: squareCaps,
          isArrow: json['isArrow'] == true,
        )..linkId = json['link'] as String?;
      case 'rect':
        return EditableRect(
          id: id,
          rect: Rect.fromLTRB(
            _parseDouble(json['l']),
            _parseDouble(json['t']),
            _parseDouble(json['r']),
            _parseDouble(json['b']),
          ),
          color: color,
          strokeWidth: strokeWidth,
          squareCaps: squareCaps,
          rotation: _parseDouble(json['rot']),
        )..linkId = json['link'] as String?;
      case 'oval':
        return EditableOval(
          id: id,
          rect: Rect.fromLTRB(
            _parseDouble(json['l']),
            _parseDouble(json['t']),
            _parseDouble(json['r']),
            _parseDouble(json['b']),
          ),
          color: color,
          strokeWidth: strokeWidth,
          squareCaps: squareCaps,
          rotation: _parseDouble(json['rot']),
        );
      case 'polygon':
        final rawVerts = (json['verts'] as List?) ?? const [];
        final verts = <Offset>[];
        for (final v in rawVerts) {
          if (v is List && v.length >= 2) {
            verts.add(Offset(_parseDouble(v[0]), _parseDouble(v[1])));
          }
        }
        if (verts.length < 3) return null;
        return EditablePolygon(
          id: id,
          vertices: verts,
          color: color,
          strokeWidth: strokeWidth,
          squareCaps: squareCaps,
        );
      case 'chevron':
        return EditableChevron(
          id: id,
          arm1: Offset(_parseDouble(json['ax1']), _parseDouble(json['ay1'])),
          tip: Offset(_parseDouble(json['tx']), _parseDouble(json['ty'])),
          arm2: Offset(_parseDouble(json['ax2']), _parseDouble(json['ay2'])),
          color: color,
          strokeWidth: strokeWidth,
          squareCaps: squareCaps,
        )..linkId = json['link'] as String?;
      case 'arrow':
        return EditableArrow(
          id: id,
          tail: Offset(_parseDouble(json['x1']), _parseDouble(json['y1'])),
          tip: Offset(_parseDouble(json['x2']), _parseDouble(json['y2'])),
          color: color,
          strokeWidth: strokeWidth,
          squareCaps: squareCaps,
          headLen: json['headLen'] is num ? _parseDouble(json['headLen']) : null,
          wingAngleRad: json['wingAngle'] is num
              ? _parseDouble(json['wingAngle'])
              : null,
          headLen1: json['headLen1'] is num ? _parseDouble(json['headLen1']) : null,
          headLen2: json['headLen2'] is num ? _parseDouble(json['headLen2']) : null,
          wingAngle1Rad: json['wingAngle1'] is num
              ? _parseDouble(json['wingAngle1'])
              : null,
          wingAngle2Rad: json['wingAngle2'] is num
              ? _parseDouble(json['wingAngle2'])
              : null,
        );
      case 'parabola':
      case 'sine':
        final rawPts = (json['pts'] as List?) ?? const [];
        final norm = <Offset>[];
        for (final v in rawPts) {
          if (v is List && v.length >= 2) {
            norm.add(Offset(_parseDouble(v[0]), _parseDouble(v[1])));
          }
        }
        if (json.containsKey('x1')) {
          // 3-handle format: left / apex / right.
          final left = Offset(_parseDouble(json['x1']), _parseDouble(json['y1']));
          final apex = Offset(_parseDouble(json['ax']), _parseDouble(json['ay']));
          final right = Offset(_parseDouble(json['x2']), _parseDouble(json['y2']));
          return type == 'parabola'
              ? EditableParabola(
                  id: id, left: left, apex: apex, right: right,
                  color: color, strokeWidth: strokeWidth,
                  squareCaps: squareCaps)
              : EditableSine(
                  id: id, left: left, apex: apex, right: right,
                  normalizedPoints: norm,
                  apexU: _parseDouble(json['apexU'], 0.5),
                  apexV: _parseDouble(json['apexV'], 1.0),
                  periods: _parseDouble(json['periods'], 1.0),
                  extrema: [
                    for (final v in (json['extrema'] as List?) ?? const [])
                      if (v is List && v.length >= 2)
                        Offset(_parseDouble(v[0]), _parseDouble(v[1])),
                  ],
                  color: color, strokeWidth: strokeWidth,
                  squareCaps: squareCaps);
        }
        // Legacy 4-corner box format: rebuild world points, re-derive
        // the 3 handles from them.
        if (norm.length < 3) return null;
        final rect = Rect.fromLTRB(
          _parseDouble(json['l']), _parseDouble(json['t']),
          _parseDouble(json['r']), _parseDouble(json['b']),
        );
        final world = [
          for (final q in norm)
            Offset(rect.left + q.dx * rect.width,
                rect.top + q.dy * rect.height),
        ];
        return type == 'parabola'
            ? EditableParabola.fromPoints(
                id: id, points: world, color: color,
                strokeWidth: strokeWidth, squareCaps: squareCaps)
            : EditableSine.fromPoints(
                id: id, points: world, color: color,
                strokeWidth: strokeWidth, squareCaps: squareCaps);
      case 'delimiter':
        final kind = DelimiterKind.values.asNameMap()[json['kind']];
        final dStart = Offset(_parseDouble(json['x1']), _parseDouble(json['y1']));
        final dEnd = Offset(_parseDouble(json['x2']), _parseDouble(json['y2']));
        final dDepth = _parseDouble(json['depth']);
        if (kind == null ||
            !dDepth.isFinite ||
            (dEnd - dStart).distance <= 1e-6) {
          return null;
        }
        return EditableDelimiter(
          id: id,
          kind: kind,
          start: dStart,
          end: dEnd,
          depth: dDepth,
          color: color,
          strokeWidth: strokeWidth,
          squareCaps: squareCaps,
        );
      default:
        return null;
    }
  }
}


/// Unified arrow geometry: shaft and head are ONE continuous, sharp piece.
///
/// The old rendering drew the shaft as a separate full-width line ending at
/// the tip and the V-head on top of it. The shaft's flat/square end corners
/// poked out sideways past the wings ("el palito sobresale") and the two
/// pieces looked loose. Here the shaft tapers into the head: full width
/// until [join], then a filled taper to the exact [tip], with the V-head
/// stroked over it with a miter join. Nothing extends past [tip] along the
/// axis except the miter point of the V itself, which is the sharp point.
class ArrowGeometry {
  final Offset tail;
  final Offset tip;
  final Offset unit; // tail -> tip
  final Offset perp;
  final Offset wing1;
  final Offset wing2;
  final Offset join; // where the shaft starts tapering into the head
  final double strokeWidth;

  const new _(this.tail, this.tip, this.unit, this.perp,
      this.wing1, this.wing2, this.join, this.strokeWidth);

  factory from(Offset tail, Offset tip,
      {required double strokeWidth,
      double? headLen,
      double? wingAngleRad,
      (Offset, Offset)? wingsOverride}) {
    final delta = tip - tail;
    final len = delta.distance;
    final unit = len <= 1e-6 ? const Offset(1, 0) : delta / len;
    final perp = Offset(-unit.dy, unit.dx);
    final (w1, w2) = wingsOverride ??
        EditableShape.computeSymmetricArrowWings(tail, tip,
            strokeWidth: strokeWidth,
            headLenOverride: headLen,
            wingAngleRad: wingAngleRad);
    // Taper starts just behind the tip so the shaft stays full-width in open
    // air and welds cleanly into the V-head with no pinch or side ears.
    final taperLen = math.min(strokeWidth * 1.0, len * 0.45);
    final join = tip - unit * taperLen;
    return ArrowGeometry._(
        tail, tip, unit, perp, w1, w2, join, strokeWidth);
  }

  double get halfWidth => strokeWidth / 2;

  /// Filled taper polygon: join±halfWidth -> tip. This is what welds the
  /// shaft to the head with no gap and no protruding corners.
  List<Offset> get taperPolygon => [
        join + perp * halfWidth,
        tip,
        join - perp * halfWidth,
      ];

  /// Centerline points of the whole arrow as one continuous piece.
  List<Offset> get centerline => [tail, join, tip, wing1];
  List<Offset> get headPolyline => [wing1, tip, wing2];

  /// Paints the arrow as a single visual piece.
  void paint(Canvas canvas, Color color, {required bool squareCaps}) {
    final strokePaint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = squareCaps ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = StrokeJoin.miter
      ..strokeMiterLimit = EditableShape.defaultMiterLimit;
    // 1) Shaft up to the taper join: use butt cap at join so it never
    //    protrudes sideways; honor squareCaps only at the tail end.
    final shaftStart = squareCaps ? tail - unit * halfWidth : tail;
    final shaftPaint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = squareCaps ? StrokeCap.butt : StrokeCap.round
      ..strokeJoin = StrokeJoin.miter
      ..strokeMiterLimit = EditableShape.defaultMiterLimit;
    if (squareCaps) {
      canvas.drawLine(shaftStart, join, shaftPaint);
    } else {
      // Round cap at tail + flat butt seam at join (draw tiny tail cap circle)
      canvas.drawCircle(
        tail,
        halfWidth,
        Paint()
          ..color = color
          ..style = PaintingStyle.fill,
      );
      canvas.drawLine(
        tail,
        join,
        shaftPaint..strokeCap = StrokeCap.butt,
      );
    }
    // 2) Filled taper welding shaft into the exact tip.
    final taper = Path()
      ..moveTo(taperPolygon[0].dx, taperPolygon[0].dy)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(taperPolygon[2].dx, taperPolygon[2].dy)
      ..close();
    canvas.drawPath(
        taper,
        Paint()
          ..color = color
          ..style = PaintingStyle.fill);
    // 3) V-head with miter join: the sharp point.
    final head = Path()
      ..moveTo(wing1.dx, wing1.dy)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(wing2.dx, wing2.dy);
    canvas.drawPath(head, strokePaint);
  }
}

class EditableLine extends EditableShape {
  Offset start;
  Offset end;
  bool isArrow;

  new({
    required super.id,
    required this.start,
    required this.end,
    required super.color,
    required super.strokeWidth,
    super.squareCaps,
    this.isArrow = false,
  });

  /// Computes the two arrowhead wing endpoints at [end] for arrow lines
  /// with identical length and ±32° angle relative to the reverse shaft.
  (Offset, Offset) computeArrowWings() =>
      EditableShape.computeSymmetricArrowWings(
        start,
        end,
        strokeWidth: strokeWidth,
      );

  /// Returns the shaft endpoint retracted slightly behind [end] when [isArrow]
  /// is true so the shaft never protrudes past the V-head vertex.
  Offset computeShaftEnd() => isArrow
      ? EditableShape.computeRetractedShaftEnd(
          start,
          end,
          strokeWidth: strokeWidth,
          squareCaps: squareCaps,
        )
      : end;

  @override
  List<Offset> get handles => [start, end];

  @override
  List<Offset> get snapVertices => [
        start,
        end,
        Offset((start.dx + end.dx) * 0.5, (start.dy + end.dy) * 0.5),
      ];

  @override
  List<(Offset, Offset)> get snapSegments => [(start, end)];

  @override
  void moveHandle(int handleIndex, Offset newPos, {bool mirrorHandles = false}) {
    if (handleIndex == 0) start = newPos;
    if (handleIndex == 1) end = newPos;
  }

  @override
  void translate(Offset delta) {
    start += delta;
    end += delta;
  }

  @override
  void rotateAround(Offset pivot, double angleRad) {
    start = EditableShape.rotatePoint(start, pivot, angleRad);
    end = EditableShape.rotatePoint(end, pivot, angleRad);
  }

  @override
  Rect get bounds => Rect.fromPoints(start, end);

  @override
  List<Offset> samplePerimeterPoints() => [
        for (int i = 0; i <= 6; i++) Offset.lerp(start, end, i / 6.0)!,
      ];

  @override
  void scaleAround(Offset pivot, double sx, double sy) {
    start = EditableShape.scalePoint(start, pivot, sx, sy);
    end = EditableShape.scalePoint(end, pivot, sx, sy);
  }

  @override
  bool hitTestBody(Offset pt, double tolerance) {
    return ShapeRecognizer.distPointToSegment(pt, start, end) <= tolerance;
  }

  /// Unified geometry when this line is an arrow (null otherwise).
  ArrowGeometry? get arrowGeometry => isArrow
      ? ArrowGeometry.from(start, end,
          strokeWidth: strokeWidth,
          headLen: this is EditableArrow ? (this as EditableArrow).headLen : null,
          wingAngleRad:
              this is EditableArrow ? (this as EditableArrow).wingAngleRad : null,
          wingsOverride:
              this is EditableArrow ? (this as EditableArrow).wings : null)
      : null;

  @override
  void paint(Canvas canvas, Paint paint) {
    if (isArrow) {
      // One continuous sharp piece: tapered shaft welded into the V-head.
      arrowGeometry!.paint(canvas, color, squareCaps: squareCaps);
      return;
    }
    paint
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeMiterLimit = EditableShape.defaultMiterLimit
      ..strokeCap = squareCaps ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = squareCaps ? StrokeJoin.miter : StrokeJoin.round;
    var drawEnd = end;
    if (linkId != null && !linkId!.startsWith('table_') && squareCaps) {
      final d = end - start;
      final len = d.distance;
      if (len > 1e-6) {
        final u = d / len;
        final retract = math.min(strokeWidth * 0.55, len * 0.4);
        drawEnd = end - u * retract;
      }
    }
    canvas.drawLine(start, drawEnd, paint);
  }

  @override
  Map<String, dynamic> toJson() => {
        'type': 'line',
        'id': id,
        'color': color.value,
        'strokeWidth': strokeWidth,
        if (squareCaps) 'squareCaps': true,
        if (isArrow) 'isArrow': true,
        if (linkId != null) 'link': linkId,
        'x1': start.dx,
        'y1': start.dy,
        'x2': end.dx,
        'y2': end.dy,
      };
}

class EditableRect extends EditableShape {
  Rect rect;
  double rotation = 0;

  new({
    required super.id,
    required this.rect,
    this.rotation = 0,
    required super.color,
    required super.strokeWidth,
    super.squareCaps,
  });

  @override
  List<Offset> get handles => [
        for (final c in [
          rect.topLeft,
          rect.topRight,
          rect.bottomRight,
          rect.bottomLeft,
        ])
          EditableShape.rotatePoint(c, rect.center, rotation),
      ];

  @override
  List<(Offset, Offset)> get snapSegments => [
        (handles[0], handles[1]),
        (handles[1], handles[2]),
        (handles[2], handles[3]),
        (handles[3], handles[0]),
      ];

  /// Outer lateral/side midpoints in order: top (4), right (5), bottom (6), left (7).
  List<Offset> get sideHandles {
    final h = handles;
    return [
      Offset.lerp(h[0], h[1], 0.5)!,
      Offset.lerp(h[1], h[2], 0.5)!,
      Offset.lerp(h[2], h[3], 0.5)!,
      Offset.lerp(h[3], h[0], 0.5)!,
    ];
  }

  @override
  void moveHandle(int handleIndex, Offset newPos, {bool mirrorHandles = false}) {
    final oldCenter = rect.center;
    final local = EditableShape.rotatePoint(newPos, oldCenter, -rotation);
    final Rect nextLocal;
    if (handleIndex >= 4 && handleIndex <= 7) {
      const minSide = 10.0;
      nextLocal = switch (handleIndex) {
        4 => Rect.fromLTRB(
            rect.left,
            math.min(local.dy, rect.bottom - minSide),
            rect.right,
            rect.bottom,
          ),
        5 => Rect.fromLTRB(
            rect.left,
            rect.top,
            math.max(local.dx, rect.left + minSide),
            rect.bottom,
          ),
        6 => Rect.fromLTRB(
            rect.left,
            rect.top,
            rect.right,
            math.max(local.dy, rect.top + minSide),
          ),
        _ => Rect.fromLTRB(
            math.min(local.dx, rect.right - minSide),
            rect.top,
            rect.right,
            rect.bottom,
          ),
      };
    } else {
      final corners = [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft];
      nextLocal = Rect.fromPoints(corners[(handleIndex + 2) % 4], local);
    }
    if (rotation == 0) {
      rect = nextLocal;
      return;
    }
    final worldCenter = oldCenter +
        EditableShape.rotatePoint(nextLocal.center - oldCenter, Offset.zero, rotation);
    rect = Rect.fromCenter(
      center: worldCenter,
      width: nextLocal.width,
      height: nextLocal.height,
    );
  }

  @override
  void translate(Offset delta) {
    rect = rect.shift(delta);
  }

  @override
  void rotateAround(Offset pivot, double angleRad) {
    final center = EditableShape.rotatePoint(rect.center, pivot, angleRad);
    rect = Rect.fromCenter(
        center: center, width: rect.width, height: rect.height);
    rotation += angleRad;
  }

  @override
  Rect get bounds {
    if (rotation == 0) return rect;
    final pts = handles;
    var r = Rect.fromPoints(pts.first, pts.first);
    for (final q in pts) {
      r = r.expandToInclude(Rect.fromPoints(q, q));
    }
    return r;
  }

  @override
  List<Offset> samplePerimeterPoints() => [
        for (final (a, b) in snapSegments) ...[a, Offset.lerp(a, b, 0.5)!],
      ];

  @override
  void scaleAround(Offset pivot, double sx, double sy) {
    final next = Rect.fromPoints(
      EditableShape.scalePoint(rect.topLeft, pivot, sx, sy),
      EditableShape.scalePoint(rect.bottomRight, pivot, sx, sy),
    );
    if (next.width >= 10 && next.height >= 10) rect = next;
  }

  @override
  bool hitTestBody(Offset pt, double tolerance) {
    for (final (a, b) in snapSegments) {
      if (ShapeRecognizer.distPointToSegment(pt, a, b) <= tolerance) return true;
    }
    return false;
  }

  @override
  void paint(Canvas canvas, Paint paint) {
    if (!rect.left.isFinite ||
        !rect.top.isFinite ||
        !rect.right.isFinite ||
        !rect.bottom.isFinite ||
        !rotation.isFinite) {
      return;
    }
    paint
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = squareCaps ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = squareCaps ? StrokeJoin.miter : StrokeJoin.round;
    canvas.save();
    try {
      canvas.translate(rect.center.dx, rect.center.dy);
      canvas.rotate(rotation);
      canvas.translate(-rect.center.dx, -rect.center.dy);
      canvas.drawRect(rect, paint);
    } finally {
      canvas.restore();
    }
  }

  @override
  Map<String, dynamic> toJson() => {
        'type': 'rect',
        'id': id,
        'color': color.value,
        'strokeWidth': strokeWidth,
        if (squareCaps) 'squareCaps': true,
        'l': rect.left,
        't': rect.top,
        'r': rect.right,
        'b': rect.bottom,
        if (rotation != 0) 'rot': rotation,
        if (linkId != null) 'link': linkId,
      };
}

class EditableOval extends EditableShape {
  Rect rect;
  double rotation = 0;

  new({
    required super.id,
    required this.rect,
    this.rotation = 0,
    required super.color,
    required super.strokeWidth,
    super.squareCaps,
  });

  static double _hypot(double x, double y) => math.sqrt(x * x + y * y);

  @override
  List<Offset> get handles => [
        for (final c in [
          rect.centerRight,
          rect.centerLeft,
          rect.bottomCenter,
          rect.topCenter,
        ])
          EditableShape.rotatePoint(c, rect.center, rotation),
      ];

  @override
  List<Offset> get snapVertices => [rect.center, ...handles];

  @override
  void moveHandle(int handleIndex, Offset newPos, {bool mirrorHandles = false}) {
    final oldCenter = rect.center;
    final local = EditableShape.rotatePoint(newPos, oldCenter, -rotation);
    const minSize = 16.0;
    var nextLocal = rect;
    switch (handleIndex) {
      case 0:
        nextLocal = Rect.fromLTRB(rect.left, rect.top, math.max(rect.left + minSize, local.dx), rect.bottom);
      case 1:
        nextLocal = Rect.fromLTRB(math.min(rect.right - minSize, local.dx), rect.top, rect.right, rect.bottom);
      case 2:
        nextLocal = Rect.fromLTRB(rect.left, rect.top, rect.right, math.max(rect.top + minSize, local.dy));
      case 3:
        nextLocal = Rect.fromLTRB(rect.left, math.min(rect.bottom - minSize, local.dy), rect.right, rect.bottom);
    }
    if (rotation == 0) {
      rect = nextLocal;
      return;
    }
    final worldCenter = oldCenter +
        EditableShape.rotatePoint(nextLocal.center - oldCenter, Offset.zero, rotation);
    rect = Rect.fromCenter(
      center: worldCenter,
      width: nextLocal.width,
      height: nextLocal.height,
    );
  }

  @override
  void translate(Offset delta) {
    rect = rect.shift(delta);
  }

  @override
  void rotateAround(Offset pivot, double angleRad) {
    final center = EditableShape.rotatePoint(rect.center, pivot, angleRad);
    rect = Rect.fromCenter(
        center: center, width: rect.width, height: rect.height);
    rotation += angleRad;
  }

  @override
  Rect get bounds {
    if (rotation == 0) return rect;
    final rx = rect.width * 0.5;
    final ry = rect.height * 0.5;
    final c = math.cos(rotation);
    final s = math.sin(rotation);
    final hx = math.sqrt((rx * c) * (rx * c) + (ry * s) * (ry * s));
    final hy = math.sqrt((rx * s) * (rx * s) + (ry * c) * (ry * c));
    return Rect.fromCenter(center: rect.center, width: hx * 2, height: hy * 2);
  }

  @override
  List<Offset> samplePerimeterPoints({int segments = 12}) {
    final cx = rect.center.dx, cy = rect.center.dy;
    final rx = rect.width * 0.5, ry = rect.height * 0.5;
    return [
      for (int i = 0; i < segments; i++)
        EditableShape.rotatePoint(
          Offset(
            cx + rx * math.cos(i * math.pi * 2 / segments),
            cy + ry * math.sin(i * math.pi * 2 / segments),
          ),
          rect.center,
          rotation,
        ),
    ];
  }

  @override
  void scaleAround(Offset pivot, double sx, double sy) {
    final next = Rect.fromPoints(
      EditableShape.scalePoint(rect.topLeft, pivot, sx, sy),
      EditableShape.scalePoint(rect.bottomRight, pivot, sx, sy),
    );
    if (next.width >= 10 && next.height >= 10) rect = next;
  }

  @override
  bool hitTestBody(Offset pt, double tolerance) {
    final rx = rect.width * 0.5;
    final ry = rect.height * 0.5;
    if (rx < 1.0 || ry < 1.0) return false;

    final local = EditableShape.rotatePoint(pt, rect.center, -rotation);
    final dx = local.dx - rect.center.dx;
    final dy = local.dy - rect.center.dy;
    final ang = math.atan2(dy, dx);
    final denom = _hypot(ry * math.cos(ang), rx * math.sin(ang));
    if (denom == 0.0) return false;

    final rAtAng = (rx * ry) / denom;
    return (_hypot(dx, dy) - rAtAng).abs() <= tolerance;
  }

  @override
  void paint(Canvas canvas, Paint paint) {
    if (!rect.left.isFinite ||
        !rect.top.isFinite ||
        !rect.right.isFinite ||
        !rect.bottom.isFinite ||
        !rotation.isFinite) {
      return;
    }
    paint
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    canvas.save();
    try {
      canvas.translate(rect.center.dx, rect.center.dy);
      canvas.rotate(rotation);
      canvas.translate(-rect.center.dx, -rect.center.dy);
      canvas.drawOval(rect, paint);
    } finally {
      canvas.restore();
    }
  }

  @override
  Map<String, dynamic> toJson() => {
        'type': 'oval',
        'id': id,
        'color': color.value,
        'strokeWidth': strokeWidth,
        if (squareCaps) 'squareCaps': true,
        'l': rect.left,
        't': rect.top,
        'r': rect.right,
        'b': rect.bottom,
        if (rotation != 0) 'rot': rotation,
      };
}

class EditablePolygon extends EditableShape {
  final List<Offset> vertices;
  Path? _cachedPath;

  new({
    required super.id,
    required this.vertices,
    required super.color,
    required super.strokeWidth,
    super.squareCaps,
  });

  void clearCachedPath() {
    _cachedPath = null;
  }

  @override
  List<Offset> get handles => vertices;

  @override
  List<(Offset, Offset)> get snapSegments {
    final segs = <(Offset, Offset)>[];
    for (int i = 0; i < vertices.length; i++) {
      segs.add((vertices[i], vertices[(i + 1) % vertices.length]));
    }
    return segs;
  }

  @override
  void moveHandle(int handleIndex, Offset newPos, {bool mirrorHandles = false}) {
    if (handleIndex >= 0 && handleIndex < vertices.length) {
      vertices[handleIndex] = newPos;
      _cachedPath = null;
    }
  }

  @override
  void translate(Offset delta) {
    for (int i = 0; i < vertices.length; i++) {
      vertices[i] += delta;
    }
    _cachedPath = _cachedPath?.shift(delta);
  }

  @override
  void rotateAround(Offset pivot, double angleRad) {
    for (int i = 0; i < vertices.length; i++) {
      vertices[i] = EditableShape.rotatePoint(vertices[i], pivot, angleRad);
    }
    _cachedPath = null;
  }

  @override
  Rect get bounds {
    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;
    for (final v in vertices) {
      if (v.dx < minX) minX = v.dx;
      if (v.dy < minY) minY = v.dy;
      if (v.dx > maxX) maxX = v.dx;
      if (v.dy > maxY) maxY = v.dy;
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  @override
  List<Offset> samplePerimeterPoints() => [
        for (final (a, b) in snapSegments) ...[a, Offset.lerp(a, b, 0.5)!],
      ];

  @override
  void scaleAround(Offset pivot, double sx, double sy) {
    for (int i = 0; i < vertices.length; i++) {
      vertices[i] = EditableShape.scalePoint(vertices[i], pivot, sx, sy);
    }
    _cachedPath = null;
  }

  @override
  bool hitTestBody(Offset pt, double tolerance) {
    for (final (a, b) in snapSegments) {
      if (ShapeRecognizer.distPointToSegment(pt, a, b) <= tolerance) return true;
    }
    return false;
  }

  @override
  void paint(Canvas canvas, Paint paint) {
    if (vertices.length < 2) return;
    paint
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = squareCaps ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = squareCaps ? StrokeJoin.miter : StrokeJoin.round;
    var path = _cachedPath;
    if (path == null) {
      path = Path()..moveTo(vertices[0].dx, vertices[0].dy);
      for (int i = 1; i < vertices.length; i++) {
        path.lineTo(vertices[i].dx, vertices[i].dy);
      }
      path.close();
      _cachedPath = path;
    }
    canvas.drawPath(path, paint);
  }

  @override
  Map<String, dynamic> toJson() => {
        'type': 'polygon',
        'id': id,
        'color': color.value,
        'strokeWidth': strokeWidth,
        if (squareCaps) 'squareCaps': true,
        'verts': [for (final v in vertices) [v.dx, v.dy]],
      };
}

/// Open chevron / arrowhead (`<`, `>`, `^`, `v`) with 3 editable handles
/// (`arm1`, `tip`, `arm2`) that snaps magnetically to line endpoints to form arrows.
class EditableChevron extends EditableShape {
  Offset arm1;
  Offset tip;
  Offset arm2;

  new({
    required super.id,
    required this.arm1,
    required this.tip,
    required this.arm2,
    required super.color,
    required super.strokeWidth,
    super.squareCaps,
  });

  @override
  List<Offset> get handles => [arm1, tip, arm2];

  @override
  List<Offset> get snapVertices => [tip, arm1, arm2];

  @override
  List<(Offset, Offset)> get snapSegments => [(arm1, tip), (tip, arm2)];

  @override
  void moveHandle(int handleIndex, Offset newPos, {bool mirrorHandles = false}) {
    if (handleIndex == 0) arm1 = newPos;
    if (handleIndex == 1) tip = newPos;
    if (handleIndex == 2) arm2 = newPos;
  }

  @override
  void translate(Offset delta) {
    arm1 += delta;
    tip += delta;
    arm2 += delta;
  }

  @override
  void rotateAround(Offset pivot, double angleRad) {
    arm1 = EditableShape.rotatePoint(arm1, pivot, angleRad);
    tip = EditableShape.rotatePoint(tip, pivot, angleRad);
    arm2 = EditableShape.rotatePoint(arm2, pivot, angleRad);
  }

  @override
  Rect get bounds {
    final minX = math.min(arm1.dx, math.min(tip.dx, arm2.dx));
    final minY = math.min(arm1.dy, math.min(tip.dy, arm2.dy));
    final maxX = math.max(arm1.dx, math.max(tip.dx, arm2.dx));
    final maxY = math.max(arm1.dy, math.max(tip.dy, arm2.dy));
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  @override
  List<Offset> samplePerimeterPoints() => [
        arm1,
        Offset.lerp(arm1, tip, 0.5)!,
        tip,
        Offset.lerp(tip, arm2, 0.5)!,
        arm2,
      ];

  @override
  void scaleAround(Offset pivot, double sx, double sy) {
    arm1 = EditableShape.scalePoint(arm1, pivot, sx, sy);
    tip = EditableShape.scalePoint(tip, pivot, sx, sy);
    arm2 = EditableShape.scalePoint(arm2, pivot, sx, sy);
  }

  @override
  bool hitTestBody(Offset pt, double tolerance) {
    return ShapeRecognizer.distPointToSegment(pt, arm1, tip) <= tolerance ||
        ShapeRecognizer.distPointToSegment(pt, tip, arm2) <= tolerance;
  }

  @override
  void paint(Canvas canvas, Paint paint) {
    paint
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeMiterLimit = EditableShape.defaultMiterLimit
      ..strokeCap = squareCaps ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = EditableShape.resolveVertexJoin(
        arm1,
        tip,
        arm2,
        squareCaps,
      );
    final path = Path()
      ..moveTo(arm1.dx, arm1.dy)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(arm2.dx, arm2.dy);
    canvas.drawPath(path, paint);
  }

  @override
  Map<String, dynamic> toJson() => {
        'type': 'chevron',
        'id': id,
        'color': color.value,
        'strokeWidth': strokeWidth,
        if (squareCaps) 'squareCaps': true,
        if (linkId != null) 'link': linkId,
        'ax1': arm1.dx,
        'ay1': arm1.dy,
        'tx': tip.dx,
        'ty': tip.dy,
        'ax2': arm2.dx,
        'ay2': arm2.dy,
      };
}

/// Math delimiter (`{ } [ ] ( )`, vertical or horizontal) with
/// 3 handles `[start, midHandle, end]`: the two tips and the
/// spine/peak/belly midpoint. [depth] is signed (see
/// [DetectedDelimiter]): dragging [midHandle] across the chord flips
/// the delimiter (`{`<->`}`, `[`<->`]`, `(`<->`)`), dragging a tip
/// stretches/rotates it keeping the profile proportions exact, so
/// bracket legs and the brace peak never deform.
class EditableDelimiter extends EditableShape {
  DelimiterKind kind;
  Offset start;
  Offset end;
  double depth;

  new({
    required super.id,
    required this.kind,
    required this.start,
    required this.end,
    required this.depth,
    required super.color,
    required super.strokeWidth,
    super.squareCaps,
  });

  double get span => (end - start).distance;
  Offset get _u => span <= 1e-6 ? const Offset(0, 1) : (end - start) / span;
  Offset get _perp {
    final u = _u;
    return Offset(-u.dy, u.dx);
  }

  Offset get midHandle => (start + end) / 2 + _perp * depth;
  bool get hasSharpCorners => kind == DelimiterKind.bracket;

  @override
  List<Offset> get handles => [start, midHandle, end];

  @override
  List<(Offset, Offset)> get snapSegments {
    final pts = samplePoints();
    final step = hasSharpCorners ? 1 : 3;
    return [
      for (int i = step; i < pts.length; i += step) (pts[i - step], pts[i]),
    ];
  }

  /// Polyline of the delimiter, identical on screen and in PDF:
  /// bracket = exact 4 vertices (90-degree corners), brace/paren =
  /// Bezier samples (49/33) with the brace peak exactly on
  /// [midHandle].
  List<Offset> samplePoints() {
    final u = _u;
    final perp = _perp;
    final s = span;
    return [
      for (final (t, v) in ShapeRecognizer.delimiterProfile(kind))
        start + u * (s * t) + perp * (depth * v),
    ];
  }

  @override
  void moveHandle(int handleIndex, Offset newPos,
      {bool mirrorHandles = false}) {
    if (handleIndex == 0) start = newPos;
    if (handleIndex == 2) end = newPos;
    if (handleIndex == 1) {
      // Only depth changes; the peak stays centered (t = 0.5), so the
      // delimiter is always symmetric. Crossing the chord flips it,
      // but never collapse to a flat line.
      final rel = newPos - (start + end) / 2;
      final perp = _perp;
      var d = rel.dx * perp.dx + rel.dy * perp.dy;
      final minD = math.max(3.0, span * 0.04);
      if (d.abs() < minD) {
        final sign = d == 0 ? (depth < 0 ? -1.0 : 1.0) : d.sign;
        d = sign * minD;
      }
      depth = d;
    }
  }

  @override
  void translate(Offset delta) {
    start += delta;
    end += delta;
  }

  @override
  void rotateAround(Offset pivot, double angleRad) {
    start = EditableShape.rotatePoint(start, pivot, angleRad);
    end = EditableShape.rotatePoint(end, pivot, angleRad);
  }

  @override
  void scaleAround(Offset pivot, double sx, double sy) {
    final mid = midHandle;
    start = EditableShape.scalePoint(start, pivot, sx, sy);
    end = EditableShape.scalePoint(end, pivot, sx, sy);
    final mid2 = EditableShape.scalePoint(mid, pivot, sx, sy);
    final rel = mid2 - (start + end) / 2;
    final perp = _perp;
    depth = rel.dx * perp.dx + rel.dy * perp.dy;
  }

  @override
  Rect get bounds {
    var r = Rect.fromPoints(start, start);
    for (final p in samplePoints()) {
      r = r.expandToInclude(Rect.fromPoints(p, p));
    }
    return r;
  }

  @override
  List<Offset> samplePerimeterPoints() {
    final pts = samplePoints();
    if (pts.length <= 12) return pts;
    return [
      for (int i = 0; i < 12; i++) pts[(i * (pts.length - 1) / 11).round()],
    ];
  }

  @override
  bool hitTestBody(Offset pt, double tolerance) {
    final pts = samplePoints();
    for (int i = 1; i < pts.length; i++) {
      if (ShapeRecognizer.distPointToSegment(pt, pts[i - 1], pts[i]) <=
          tolerance) {
        return true;
      }
    }
    return false;
  }

  @override
  void paint(Canvas canvas, Paint paint) {
    final pts = samplePoints();
    paint
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeMiterLimit = EditableShape.defaultMiterLimit
      ..strokeCap = squareCaps ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = hasSharpCorners ? StrokeJoin.miter : StrokeJoin.round;
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  Map<String, dynamic> toJson() => {
        'type': 'delimiter',
        'kind': kind.name,
        'id': id,
        'color': color.value,
        'strokeWidth': strokeWidth,
        if (squareCaps) 'squareCaps': true,
        'x1': start.dx,
        'y1': start.dy,
        'x2': end.dx,
        'y2': end.dy,
        'depth': depth,
      };
}

/// Canonical arrow as a first-class editable shape (like rect/oval).
/// Only [tail] and [tip] are stored; wings are always regenerated
/// symmetric at ±32° with equal length, so stretching/rotating via
/// the two handles (or selection scale) can never deform the head.
class EditableArrow extends EditableLine {
  /// Custom head size/angle set by dragging a wing-tip handle of the
  /// '<'. Null = canonical (22% of shaft, ±32°). Dragging one wing tip
  /// mirrors the other, so the head always stays symmetric.
  double? headLen;
  double? wingAngleRad;

  /// Per-wing overrides, set when the mirror-handles setting is OFF
  /// (the default): dragging one tip of the '<' moves only that wing.
  /// When the setting is ON, both wings are set together (mirror).
  double? headLen1;
  double? headLen2;
  double? wingAngle1Rad;
  double? wingAngle2Rad;

  new({
    required super.id,
    required Offset tail,
    required Offset tip,
    required super.color,
    required super.strokeWidth,
    super.squareCaps,
    this.headLen,
    this.wingAngleRad,
    this.headLen1,
    this.headLen2,
    this.wingAngle1Rad,
    this.wingAngle2Rad,
  }) : super(start: tail, end: tip, isArrow: true);

  Offset get tail => start;
  set tail(Offset v) => start = v;
  Offset get tip => end;
  set tip(Offset v) => end = v;

  /// Wing endpoints, regenerated from tail->tip on every read.
  /// Per-wing overrides win; otherwise canonical symmetric wings.
  (Offset, Offset) get wings {
    final (c1, c2) = EditableShape.computeSymmetricArrowWings(
      start,
      end,
      strokeWidth: strokeWidth,
      headLenOverride: headLen,
      wingAngleRad: wingAngleRad,
    );
    Offset wing(Offset canonical, double? len, double? ang, int side) {
      if (len == null && ang == null) return canonical;
      final shaft = end - start;
      final shaftLen = shaft.distance;
      if (shaftLen <= 1e-6) return canonical;
      final baseAng = math.atan2(shaft.dy, shaft.dx);
      final a = ang ?? wingAngleRad ?? EditableShape.arrowWingAngleRad;
      final l = len ?? headLen ?? (canonical - end).distance;
      final dir = side == 0 ? baseAng - a : baseAng + a;
      return Offset(end.dx - l * math.cos(dir), end.dy - l * math.sin(dir));
    }

    return (
      wing(c1, headLen1, wingAngle1Rad, 0),
      wing(c2, headLen2, wingAngle2Rad, 1),
    );
  }

  /// Handles: tail, tip, and BOTH wing tips of the '<' so the head can
  /// be stretched sideways. Dragging a wing tip sets head length and
  /// angle from the tip; the other wing mirrors it automatically.
  @override
  List<Offset> get handles {
    final (w1, w2) = wings;
    return [start, end, w1, w2];
  }

  @override
  void moveHandle(int handleIndex, Offset newPos, {bool mirrorHandles = false}) {
    if (handleIndex == 0) {
      start = newPos;
      return;
    }
    if (handleIndex == 1) {
      end = newPos;
      return;
    }
    if (handleIndex == 2 || handleIndex == 3) {
      final shaftLen = (end - start).distance;
      if (shaftLen <= 1e-6) return;
      final rel = newPos - end;
      final maxLen = math.max(6.0, shaftLen * 0.85);
      final minLen = math.min(6.0, shaftLen * 0.85);
      final newLen = rel.distance.clamp(minLen, maxLen);
      final u = (end - start) / shaftLen;
      final back = Offset(-u.dx, -u.dy);
      final cosA = ((rel.dx * back.dx + rel.dy * back.dy) /
              math.max(1e-6, rel.distance))
          .clamp(-1.0, 1.0);
      final newAng = math.acos(cosA).clamp(
        12.0 * math.pi / 180.0,
        65.0 * math.pi / 180.0,
      );
      if (mirrorHandles) {
        // Setting ON: both tips of the '<' move together, symmetric.
        headLen = newLen;
        wingAngleRad = newAng;
        headLen1 = headLen2 = newLen;
        wingAngle1Rad = wingAngle2Rad = newAng;
      } else if (handleIndex == 2) {
        headLen1 = newLen;
        wingAngle1Rad = newAng;
      } else {
        headLen2 = newLen;
        wingAngle2Rad = newAng;
      }
    }
  }

  @override
  void scaleAround(Offset pivot, double sx, double sy) {
    super.scaleAround(pivot, sx, sy);
    final f = (sx.abs() + sy.abs()) / 2;
    if (headLen != null) headLen = headLen! * f;
    if (headLen1 != null) headLen1 = headLen1! * f;
    if (headLen2 != null) headLen2 = headLen2! * f;
  }

  @override
  Rect get bounds {
    final (w1, w2) = wings;
    var r = Rect.fromPoints(start, end);
    r = r.expandToInclude(Rect.fromPoints(w1, w1));
    r = r.expandToInclude(Rect.fromPoints(w2, w2));
    return r;
  }

  @override
  bool hitTestBody(Offset pt, double tolerance) {
    if (super.hitTestBody(pt, tolerance)) return true;
    final (w1, w2) = wings;
    return ShapeRecognizer.distPointToSegment(pt, w1, end) <= tolerance ||
        ShapeRecognizer.distPointToSegment(pt, end, w2) <= tolerance;
  }

  @override
  Map<String, dynamic> toJson() => {
        'type': 'arrow',
        'id': id,
        'color': color.value,
        'strokeWidth': strokeWidth,
        if (squareCaps) 'squareCaps': true,
        'isArrow': true,
        'x1': start.dx,
        'y1': start.dy,
        'x2': end.dx,
        'y2': end.dy,
        if (headLen != null) 'headLen': headLen,
        if (wingAngleRad != null) 'wingAngle': wingAngleRad,
        if (headLen1 != null) 'headLen1': headLen1,
        if (headLen2 != null) 'headLen2': headLen2,
        if (wingAngle1Rad != null) 'wingAngle1': wingAngle1Rad,
        if (wingAngle2Rad != null) 'wingAngle2': wingAngle2Rad,
      };
}

/// Base for open math curves (parabola / sine) as editable shapes.
///
/// THREE handles, as requested: [left], [apex] (parabola vertex / sine
/// peak) and [right]. There is no fourth corner handle: the old design
/// stretched a bounding box with 4 corners like a rect, which moved the
/// whole curve when you only wanted to deepen it. Here moveHandle moves
/// ONLY that point; the other two stay exactly where they were, and the
/// curve is regenerated through the three points on every paint.
abstract class EditableCurveShape extends EditableShape {
  Offset left;
  Offset apex;
  Offset right;

  /// Sine template in chord frame (u along left->right 0..1, v = signed
  /// deviation / axis length). Empty for parabola (pure 3-point curve).
  final List<Offset> normalizedPoints;
  // Mutable so sanitizeGeometry() can repair a degenerate template
  // (apexV ~ 0) instead of letting samplePoints() explode off-page.
  double apexU;
  double apexV;

  new({
    required super.id,
    required this.left,
    required this.apex,
    required this.right,
    this.normalizedPoints = const [],
    this.apexU = 0.5,
    this.apexV = 1.0,
    required super.color,
    required super.strokeWidth,
    super.squareCaps,
  });

  String get curveType;

  /// Point on [points] farthest from the first->last chord (vertex/peak).
  static Offset apexOf(List<Offset> points) {
    var best = points[points.length ~/ 2];
    var bestD = -1.0;
    for (final p in points) {
      final d = ShapeRecognizer.distPointToSegment(p, points.first, points.last);
      if (d > bestD) {
        bestD = d;
        best = p;
      }
    }
    return best;
  }

  List<Offset> samplePoints();

  @override
  List<Offset> get handles => [left, apex, right];

  @override
  void moveHandle(int handleIndex, Offset newPos, {bool mirrorHandles = false}) {
    // Default (mirror setting OFF): only the dragged handle moves;
    // the other two stay put.
    final oldChord = right - left;
    if (handleIndex == 0) left = newPos;
    if (handleIndex == 1) apex = newPos;
    if (handleIndex == 2) right = newPos;
    if (mirrorHandles && (handleIndex == 0 || handleIndex == 2)) {
      // Setting ON: the other side mirrors across the axis through
      // the apex, so both sides stay the same width and height.
      final len = oldChord.distance;
      if (len > 1e-6) {
        final u = oldChord / len;
        final rel = newPos - apex;
        final along = rel.dx * u.dx + rel.dy * u.dy;
        final mirrored = apex + (rel - u * (2 * along));
        if (handleIndex == 0) {
          right = mirrored;
        } else {
          left = mirrored;
        }
      }
    }
  }

  @override
  void translate(Offset delta) {
    left += delta;
    apex += delta;
    right += delta;
  }

  @override
  void rotateAround(Offset pivot, double angleRad) {
    left = EditableShape.rotatePoint(left, pivot, angleRad);
    apex = EditableShape.rotatePoint(apex, pivot, angleRad);
    right = EditableShape.rotatePoint(right, pivot, angleRad);
  }

  /// Bounding box of the regenerated curve (kept for bounds/export code;
  /// it is derived, not a set of handles).
  Rect get rect {
    final pts = samplePoints();
    var minX = double.infinity, minY = double.infinity;
    var maxX = double.negativeInfinity, maxY = double.negativeInfinity;
    for (final p in pts) {
      minX = math.min(minX, p.dx);
      minY = math.min(minY, p.dy);
      maxX = math.max(maxX, p.dx);
      maxY = math.max(maxY, p.dy);
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  @override
  Rect get bounds => rect;

  @override
  List<Offset> samplePerimeterPoints() {
    final pts = samplePoints();
    if (pts.length <= 12) return pts;
    return [
      for (int i = 0; i < 12; i++)
        pts[(i * (pts.length - 1) / 11).round()],
    ];
  }

  @override
  void scaleAround(Offset pivot, double sx, double sy) {
    left = EditableShape.scalePoint(left, pivot, sx, sy);
    apex = EditableShape.scalePoint(apex, pivot, sx, sy);
    right = EditableShape.scalePoint(right, pivot, sx, sy);
  }

  @override
  bool hitTestBody(Offset pt, double tolerance) {
    final pts = samplePoints();
    for (int i = 1; i < pts.length; i++) {
      if (ShapeRecognizer.distPointToSegment(pt, pts[i - 1], pts[i]) <=
          tolerance) {
        return true;
      }
    }
    return false;
  }

  @override
  void paint(Canvas canvas, Paint paint) {
    final pts = samplePoints();
    if (pts.length < 2) return;
    paint
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = squareCaps ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  Map<String, dynamic> toJson() => {
        'type': curveType,
        'id': id,
        'color': color.value,
        'strokeWidth': strokeWidth,
        if (squareCaps) 'squareCaps': true,
        'x1': left.dx,
        'y1': left.dy,
        'ax': apex.dx,
        'ay': apex.dy,
        'x2': right.dx,
        'y2': right.dy,
        'apexU': apexU,
        'apexV': apexV,
        'pts': [for (final p in normalizedPoints) [p.dx, p.dy]],
      };
}

class EditableParabola extends EditableCurveShape {
  new({
    required super.id,
    required super.left,
    required super.apex,
    required super.right,
    required super.color,
    required super.strokeWidth,
    super.squareCaps,
  });

  factory fromPoints({
    required String id,
    required List<Offset> points,
    required Color color,
    required double strokeWidth,
    bool squareCaps = false,
    bool rectifyAxis = true,
  }) {
    // Straightened + always symmetric. The old version kept the raw
    // first->last chord as the axis, so noisy endpoints tilted the
    // whole parabola ("salen torcidas"). Now the axis is rectified to
    // the nearest clean direction (horizontal/vertical) when the
    // drawn chord is within ~25 degrees of it, the apex stays where
    // it was drawn, endpoints land at the same height, and the short
    // side is lengthened to match the long side.
    final apexPt = EditableCurveShape.apexOf(points);
    final chord = points.last - points.first;
    var u = chord.distance <= 1e-6
        ? const Offset(1, 0)
        : chord / chord.distance;
    if (rectifyAxis) {
      final angle = math.atan2(u.dy.abs(), u.dx.abs());
      if (angle <= 25.0 * math.pi / 180.0) {
        u = Offset(u.dx < 0 ? -1 : 1, 0);
      } else if (angle >= 65.0 * math.pi / 180.0) {
        u = Offset(0, u.dy < 0 ? -1 : 1);
      }
      // Between 25 and 65 degrees the tilt looks intentional: keep it.
    }
    final perp = Offset(-u.dy, u.dx);
    double along(Offset q) =>
        (q - apexPt).dx * u.dx + (q - apexPt).dy * u.dy;
    double across(Offset q) =>
        (q - apexPt).dx * perp.dx + (q - apexPt).dy * perp.dy;
    final half = math.max(along(points.first).abs(),
        along(points.last).abs());
    // Endpoint height from the farther side, so the short side is
    // lengthened up to the long side instead of shrinking the curve.
    final endAcross = across(points.first).abs() >=
            across(points.last).abs()
        ? across(points.first)
        : across(points.last);
    final leftPt = apexPt - u * half + perp * endAcross;
    final rightPt = apexPt + u * half + perp * endAcross;
    return EditableParabola(
      id: id,
      left: leftPt,
      apex: apexPt,
      right: rightPt,
      color: color,
      strokeWidth: strokeWidth,
      squareCaps: squareCaps,
    );
  }

  /// Quadratic Bezier through left/apex/right: control point chosen so
  /// the curve passes exactly through [apex] at t=0.5. Moving the apex
  /// deepens/shifts the vertex; endpoints do not move.
  @override
  List<Offset> samplePoints() {
    final control = apex * 2 - (left + right) * 0.5;
    return [
      for (int i = 0; i <= 56; i++)
        () {
          final t = i / 56;
          final a = (1 - t) * (1 - t);
          final b = 2 * (1 - t) * t;
          final c = t * t;
          return Offset(
            a * left.dx + b * control.dx + c * right.dx,
            a * left.dy + b * control.dy + c * right.dy,
          );
        }(),
    ];
  }

  @override
  String get curveType => 'parabola';
}

class EditableSine extends EditableCurveShape {
  /// Number of full periods in the template; preserved when stretching
  /// (moving right changes wavelength, apex changes amplitude).
  final double periods;

  /// Connected-parabolas mode: alternating extrema with handles,
  /// e.g. [apex1, junction, apex2] for \u222a\u222a where the junction is a
  /// local maximum (or [apex1, junction, apex2] under \u2229\u2229, junction a
  /// local minimum). Empty = classic 3-handle sine template.
  final List<Offset> extrema;

  new({
    required super.id,
    required super.left,
    required super.apex,
    required super.right,
    required super.normalizedPoints,
    required super.apexU,
    required super.apexV,
    required super.color,
    required super.strokeWidth,
    super.squareCaps,
    this.periods = 1.0,
    this.extrema = const [],
  });

  factory fromPoints({
    required String id,
    required List<Offset> points,
    required Color color,
    required double strokeWidth,
    bool squareCaps = false,
  }) {
    final start = points.first;
    final end = points.last;
    final axis = end - start;
    final axisLen = math.max(1e-6, axis.distance);
    final u = axis / axisLen;
    final perp = Offset(-u.dy, u.dx);
    final template = [
      for (final p in points)
        Offset(
          ((p - start).dx * u.dx + (p - start).dy * u.dy) / axisLen,
          ((p - start).dx * perp.dx + (p - start).dy * perp.dy) / axisLen,
        ),
    ];
    var apexIdx = 0;
    for (int i = 1; i < template.length; i++) {
      if (template[i].dy.abs() > template[apexIdx].dy.abs()) apexIdx = i;
    }
    var crossings = 0;
    var lastSign = 0;
    for (final p in template) {
      if (p.dy.abs() < 0.02) continue;
      final sign = p.dy > 0 ? 1 : -1;
      if (lastSign != 0 && sign != lastSign) crossings++;
      lastSign = sign;
    }
    // Double-parabola (\u222a\u222a / \u2229\u2229): two same-side apexes with a
    // junction extremum between them gets real handles for all three.
    final extrema = _doubleParabolaExtrema(points, template);
    return EditableSine(
      id: id,
      left: start,
      apex: extrema.isNotEmpty ? extrema.first : points[apexIdx],
      right: end,
      normalizedPoints: template,
      apexU: template[apexIdx].dx,
      apexV: template[apexIdx].dy,
      periods: math.max(0.5, (crossings + 1) / 2),
      extrema: extrema,
      color: color,
      strokeWidth: strokeWidth,
      squareCaps: squareCaps,
    );
  }

  static List<Offset> _doubleParabolaExtrema(
      List<Offset> points, List<Offset> template) {
    if (points.length < 18) return const [];
    var vMin = double.infinity, vMax = double.negativeInfinity;
    for (final q in template) {
      vMin = math.min(vMin, q.dy);
      vMax = math.max(vMax, q.dy);
    }
    final span = vMax - vMin;
    if (span < 0.05) return const [];
    final apexIsMax = vMax.abs() >= vMin.abs();
    // Double-parabolas stay on ONE side of the chord (unlike a 2-period
    // sine wave, which oscillates symmetrically to both sides).
    if (apexIsMax ? vMin < -span * 0.18 : vMax > span * 0.18) return const [];
    // Apexes are far from chord on same side; junction returns near it.
    final apexIdx = <int>[];
    for (int i = 1; i < template.length - 1; i++) {
      final v = template[i].dy;
      final isApex = apexIsMax
          ? v >= template[i - 1].dy && v >= template[i + 1].dy && v > vMin + span * 0.55
          : v <= template[i - 1].dy && v <= template[i + 1].dy && v < vMax - span * 0.55;
      if (!isApex) continue;
      if (apexIdx.isNotEmpty &&
          (template[i].dx - template[apexIdx.last].dx).abs() < 0.18) {
        final better = apexIsMax
            ? v > template[apexIdx.last].dy
            : v < template[apexIdx.last].dy;
        if (better) apexIdx[apexIdx.length - 1] = i;
      } else {
        apexIdx.add(i);
      }
    }
    if (apexIdx.length != 2) return const [];
    var jIdx = -1;
    var jVal = apexIsMax ? double.infinity : double.negativeInfinity;
    for (int i = apexIdx[0]; i <= apexIdx[1]; i++) {
      if (apexIsMax ? template[i].dy < jVal : template[i].dy > jVal) {
        jVal = template[i].dy;
        jIdx = i;
      }
    }
    if (jIdx <= apexIdx[0] || jIdx >= apexIdx[1]) return const [];
    final depth = apexIsMax ? vMax - jVal : jVal - vMin;
    if (depth < span * 0.45) return const [];
    return [points[apexIdx[0]], points[jIdx], points[apexIdx[1]]];
  }

  @override
  List<Offset> get handles =>
      extrema.isEmpty ? super.handles : [left, ...extrema, right];

  @override
  void moveHandle(int handleIndex, Offset newPos,
      {bool mirrorHandles = false}) {
    if (extrema.isEmpty) {
      super.moveHandle(handleIndex, newPos, mirrorHandles: mirrorHandles);
      return;
    }
    final oldChord = right - left;
    if (handleIndex == 0) {
      left = newPos;
    } else if (handleIndex == extrema.length + 1) {
      right = newPos;
    } else if (handleIndex >= 1 && handleIndex <= extrema.length) {
      extrema[handleIndex - 1] = newPos;
      if (handleIndex == 1) apex = newPos;
    }
    if (mirrorHandles && (handleIndex == 0 || handleIndex == extrema.length + 1)) {
      final len = oldChord.distance;
      if (len > 1e-6) {
        final u = oldChord / len;
        final rel = newPos - extrema[extrema.length ~/ 2];
        final along = rel.dx * u.dx + rel.dy * u.dy;
        final mirrored = extrema[extrema.length ~/ 2] + (rel - u * (2 * along));
        if (handleIndex == 0) {
          right = mirrored;
        } else {
          left = mirrored;
        }
      }
    }
  }

  @override
  void translate(Offset delta) {
    super.translate(delta);
    for (int i = 0; i < extrema.length; i++) {
      extrema[i] += delta;
    }
  }

  @override
  void rotateAround(Offset pivot, double angleRad) {
    super.rotateAround(pivot, angleRad);
    for (int i = 0; i < extrema.length; i++) {
      extrema[i] = EditableShape.rotatePoint(extrema[i], pivot, angleRad);
    }
  }

  @override
  void scaleAround(Offset pivot, double sx, double sy) {
    super.scaleAround(pivot, sx, sy);
    for (int i = 0; i < extrema.length; i++) {
      extrema[i] = EditableShape.scalePoint(extrema[i], pivot, sx, sy);
    }
  }

  /// Template mapped onto the left->right chord, scaled so the peak
  /// lands exactly on [apex]. Moving apex changes amplitude only;
  /// moving an endpoint changes wavelength; periods never change.
  /// In connected mode the curve is a smooth Hermite spline through
  /// left, every extremum (horizontal tangent: real max/min handles,
  /// including the junction) and right.
  @override
  List<Offset> samplePoints() {
    if (extrema.isNotEmpty) {
      final nodes = [left, ...extrema, right];
      final chord = right - left;
      final chordLen = chord.distance;
      final u = chordLen > 1e-6 ? chord / chordLen : const Offset(1, 0);
      Offset tangentAlongChord(Offset d) {
        final proj = d.dx * u.dx + d.dy * u.dy;
        return u * proj;
      }
      final out = <Offset>[];
      for (int seg = 0; seg < nodes.length - 1; seg++) {
        final p0 = nodes[seg];
        final p1 = nodes[seg + 1];
        // Chord-aligned tangent at extrema/endpoints (works in any orientation/rotation).
        final m0 = seg == 0
            ? tangentAlongChord(p1 - p0)
            : tangentAlongChord((p1 - nodes[seg - 1]) / 2);
        final m1 = seg == nodes.length - 2
            ? tangentAlongChord(p1 - p0)
            : tangentAlongChord((nodes[seg + 2] - p0) / 2);
        for (int i = 0; i <= 20; i++) {
          if (seg > 0 && i == 0) continue;
          final t = i / 20;
          final t2 = t * t;
          final t3 = t2 * t;
          final h00 = 2 * t3 - 3 * t2 + 1;
          final h10 = t3 - 2 * t2 + t;
          final h01 = -2 * t3 + 3 * t2;
          final h11 = t3 - t2;
          out.add(Offset(
            h00 * p0.dx + h10 * m0.dx + h01 * p1.dx + h11 * m1.dx,
            h00 * p0.dy + h10 * m0.dy + h01 * p1.dy + h11 * m1.dy,
          ));
        }
      }
      return out;
    }
    if (normalizedPoints.isEmpty || apexV.abs() < 1e-6) {
      return [left, apex, right];
    }
    final chord = right - left;
    final ampVector = apex - (left + chord * apexU);
    return [
      for (final p in normalizedPoints)
        // Clamp the template ratio: a degenerate apexV must never send
        // sampled points to enormous/NaN coordinates (paint/hit lockup).
        left +
            chord * (p.dx.isFinite ? p.dx.clamp(-0.5, 1.5) : 0.0) +
            ampVector *
                (p.dy.isFinite && apexV.isFinite && apexV.abs() >= 1e-6
                    ? (p.dy / apexV).clamp(-4.0, 4.0)
                    : 0.0),
    ];
  }

  @override
  String get curveType => 'sine';

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        'periods': periods,
        if (extrema.isNotEmpty)
          'extrema': [for (final e in extrema) [e.dx, e.dy]],
      };
}



/// Splits a canonical [EditableArrow] into its two separate, connected
/// pieces: shaft line + chevron head, joined at the tip. This is the
/// only way arrows are created now: a '<' alone stays a chevron, and an
/// arrow is literally those two editable shapes linked together.
/// The chevron keeps the arrow's id so existing history ops that
/// add/remove by that id keep working (removeById drops both pieces).
(EditableLine, EditableChevron) arrowPieces(EditableArrow arrow) {
  final (w1, w2) = arrow.wings;
  final link = 'link_${arrow.id}';
  final shaft = EditableLine(
    id: '${arrow.id}_shaft',
    start: arrow.tail,
    end: arrow.tip,
    color: arrow.color,
    strokeWidth: arrow.strokeWidth,
    squareCaps: arrow.squareCaps,
  )
    ..linkId = link
    ..createdAt = arrow.createdAt;
  final head = EditableChevron(
    id: arrow.id,
    arm1: w1,
    tip: arrow.tip,
    arm2: w2,
    color: arrow.color,
    strokeWidth: arrow.strokeWidth,
    squareCaps: arrow.squareCaps,
  )
    ..linkId = link
    ..createdAt = arrow.createdAt;
  return (shaft, head);
}

class EditableShapesController {
  final List<EditableShape> shapes = [];

  /// Repaint signal for the shapes layer only (see [ShapesRepaintNotifier]).
  /// Notified once per [onPointerMove] after the geometry is fully updated
  /// (both pieces of a linked arrow included) and once on [onPointerUp].
  /// Callers must NOT also repaint the dry layer per move; they sync/save
  /// once when the pointer is released.
  final repaint = ShapesRepaintNotifier();

  void dispose() => repaint.dispose();

  /// Mirror/sync side handles (arrow wing tips, parabola sides).
  /// Driven by the `evoruMirrorShapeHandles` setting, OFF by default:
  /// each handle moves independently unless the user enables it.
  var mirrorHandles = false;

  /// Replace a connected '<' head with the standard symmetric mold
  /// (22% of the shaft, ±32°) instead of keeping the head exactly as
  /// drawn. Driven by the `evoruCanonicalArrowMold` setting, OFF by
  /// default: connecting shaft and '<' keeps its real size and angle.
  var canonicalArrowMold = false;

  /// A4 hard walls: when set (editor passes the full page rect, no
  /// inner margin), handle/body drags cannot leave it but can reach
  /// the exact sheet edge. Null = infinite whiteboard, completely
  /// free (including negative coordinates).
  Rect? pageBounds;
  final List<Map<String, dynamic>> _unknownShapesJson = [];
  EditableShape? selectedShape;
  int? activeHandleIndex;
  var isDraggingBody = false;
  Offset? lastDragPos;
  SnapResult? lastSnap;

  Map<String, dynamic>? _beforeEditJson;
  var _didModifyInDrag = false;

  /// Before-json of every table-group shape, captured lazily on the
  /// first move of a drag (geometry still untouched then), so the
  /// group edit undoes as one.
  Map<String, Map<String, dynamic>>? _beforeGroupJson;

  // Two-level table selection (reference/node style): first tap
  // selects the whole table, a second simple tap on one stick
  // isolates it; dragging the isolated stick (or its filled
  // button) detaches it. No fast double-tap timing is involved.
  String? _isolatedTableLineId;
  String? _pendingIsolateLineId;
  String? get isolatedTableLineId => _isolatedTableLineId;
  Offset? _snapPreviewPoint;
  String? _snapPreviewTargetId;
  Offset? get snapPreviewPoint => _snapPreviewPoint;
  String? get snapPreviewTargetId => _snapPreviewTargetId;
  var _draggingTableLineButton = false;
  var _buttonDragIsolated = false;
  var _lastZoom = 1.0;
  final List<(EditableLine, int)> _buttonFollowers = [];

  void _clearSnapPreview() {
    _snapPreviewPoint = null;
    _snapPreviewTargetId = null;
  }

  /// Clears shape/table selection and any snap preview.
  void deselect() {
    selectedShape = null;
    _isolatedTableLineId = null;
    _pendingIsolateLineId = null;
    _clearSnapPreview();
    activeHandleIndex = null;
    isDraggingBody = false;
    _draggingTableLineButton = false;
    _buttonFollowers.clear();
    repaint.notify();
  }

  // Double-tap on a two-piece arrow joint toggles the connection:
  // linked pieces disconnect, unlinked pieces reconnect.
  DateTime? _lastJointTapAt;
  Offset? _lastJointTapPos;


  // Magnetic correction applied by the last body-drag frame. The
  // next frame's raw delta must undo it before translating, or the
  // candidate point never accumulates distance from the snap target:
  // each small frame moved the head by delta and snap pulled it
  // straight back to the shaft end, so a just-disconnected '<' felt
  // glued to the shaft forever (the whiteboard "double-tap does not
  // release" bug). With the correction undone, dragging >20-28
  // screen px separates the pieces and coming back re-snaps.
  Offset _lastBodySnapCorrection = Offset.zero;

  // Vertex-snap hysteresis for the current drag (see findSnapPoint):
  // the held target is kept until the pointer clearly leaves it, so the
  // handle does not flicker/jump between two nearby vertices frame to frame.
  final Map<Object, SnapResult> _heldVertexSnaps = {};

  void _clearHeldSnap() => _heldVertexSnaps.clear();

  /// True only when the most recent [onPointerDown] call toggled a
  /// two-piece arrow link (disconnect or reconnect). Hosts read this
  /// right after a claimed pointer-down to fire haptics and mark the
  /// document dirty / schedule autosave; it is reset on every
  /// [onPointerDown] call.
  var didToggleArrowLinkOnLastPointerDown = false;

  /// True when the most recent [onPointerDown] detached a table
  /// line (kept for hosts: haptics + dirty/autosave).
  var didDetachTableLineOnLastPointerDown = false;

  bool get isInteracting => activeHandleIndex != null || isDraggingBody;

  // --- SERIALIZACIÓN (PARA GUARDADO DE SABER) ---
  List<Map<String, dynamic>> toJson() => [
        for (final s in shapes) s.toJson(),
        for (final raw in _unknownShapesJson) Map<String, dynamic>.from(raw),
      ];

  void loadFromJson(List<dynamic>? rawList) {
    shapes.clear();
    _unknownShapesJson.clear();
    selectedShape = null;
    _isolatedTableLineId = null;
    _pendingIsolateLineId = null;
    _clearSnapPreview();
    activeHandleIndex = null;
    isDraggingBody = false;
    lastSnap = null;
    _clearHeldSnap();
    if (rawList == null) return;
    for (final item in rawList) {
      if (item is Map) {
        final copy = Map<String, dynamic>.from(item);
        try {
          final parsed = EditableShape.fromJson(copy);
          if (parsed != null) {
            shapes.add(parsed);
          } else {
            _unknownShapesJson.add(copy);
          }
        } catch (_) {
          // Preserve unknown/malformed shape JSON so saving never deletes it
          _unknownShapesJson.add(copy);
        }
      }
    }
  }

  // --- HELPERS PARA UNDO / REDO Y GOMA ---
  /// Adds [shape]. An [EditableArrow] is never stored as one piece:
  /// it is split into a linked shaft line + chevron head (see
  /// [arrowPieces]) and the head becomes the selection. Returns the
  /// shape that represents the addition (the head for arrows).
  EditableShape addShape(EditableShape shape, {Rect? clampToPageRect}) {
    // Only creation sites pass a page rect (A4); undo/redo/move/duplicate
    // and the infinite whiteboard add shapes exactly as they are.
    if (clampToPageRect != null) {
      shape.clampToRect(clampToPageRect);
    }
    if (shape is EditableArrow) {
      shape.createdAt ??= DateTime.now();
      final (shaft, head) = arrowPieces(shape);
      for (final piece in [shaft, head]) {
        if (!shapes.any((s) => s.id == piece.id)) shapes.add(piece);
      }
      selectedShape = head;
      return head;
    }
    if (!shapes.any((s) => s.id == shape.id)) {
      shape.createdAt ??= DateTime.now();
      shapes.add(shape);
    }
    return shape;
  }

  /// The other piece of a two-piece arrow, or null if standalone.
  /// Table links are groups, not arrow pairs: no partner.
  EditableShape? partnerOf(EditableShape shape) {
    final link = shape.linkId;
    if (link == null || link.startsWith('table_')) return null;
    for (final s in shapes) {
      if (s.id != shape.id && s.linkId == link) return s;
    }
    return null;
  }

  /// Joint point of a linked piece (line end / chevron tip).
  static Offset? jointOf(EditableShape shape) => switch (shape) {
        EditableChevron(:final tip) => tip,
        EditableLine(:final end) => end,
        _ => null,
      };

  /// Connects [shaft] and [head] into a two-piece arrow: the shaft end
  /// is aligned to the head tip and both share a linkId.
  void linkArrowPieces(EditableLine shaft, EditableChevron head) {
    final link = 'link_${head.id}';
    shaft
      ..end = head.tip
      ..linkId = link;
    head.linkId = link;
  }

  /// Disconnects a two-piece arrow. Only called from the double-tap
  /// gesture on the joint; dragging never disconnects.
  ///
  /// The shaft end retracts toward the shaft start by
  /// `min(15.0 / zoom, shaftLen * 0.20)` so the release is visible
  /// (a small gap opens at the joint) without the shaft jumping
  /// away: the gap stays well inside the reconnect tolerance
  /// (32.0 / zoom), so a double-tap on the tip still reconnects and
  /// [applyRelinkArrowPieces] restores `shaft.end == head.tip`.
  /// The head (arm1/tip/arm2) and `shaft.start` never move.
  /// [zoom] is the host scale at the gesture; it defaults to 1.0
  /// for direct callers that have no scale handy.
  bool unlinkArrowPieces(EditableShape shape, {double zoom = 1.0}) {
    final partner = partnerOf(shape);
    if (partner == null) {
      if (shape.linkId != null && !_isTableLink(shape.linkId)) {
        shape.linkId = null;
        return true;
      }
      return false;
    }
    final shaft = shape is EditableLine
        ? shape
        : (partner is EditableLine ? partner : null);
    final head = shape is EditableChevron
        ? shape
        : (partner is EditableChevron ? partner : null);
    if (shaft != null && head != null) {
      final shaftLen = (shaft.end - shaft.start).distance;
      if (shaftLen > 1e-6) {
        final safeZoom = zoom.isFinite && zoom > 0 ? zoom : 1.0;
        final retract = math.min(15.0 / safeZoom, shaftLen * 0.20);
        shaft.end -= (shaft.end - shaft.start) / shaftLen * retract;
      }
    }
    shape.linkId = null;
    partner.linkId = null;
    return true;
  }

  /// Finds the unlinked shaft + head pair a double-tap at [point]
  /// would reconnect, or null if there is none. Pure search: it does
  /// not mutate any shape.
  ///
  /// The head is a standalone [EditableChevron] (`linkId == null`)
  /// whose tip is within [jointTol] of [point]; the shaft is a
  /// standalone plain [EditableLine] (`!isArrow && linkId == null`)
  /// with either endpoint (`start` or `end`) within [shaftTol] of
  /// that tip. Unlike the automatic snap-on-draw linking, there is
  /// NO 5-second window here and `createdAt == null` (loaded/old
  /// ink) is fine: reconnecting is an explicit user gesture. When
  /// several pairs qualify, the head whose tip is nearest [point]
  /// wins, then the shaft whose nearest endpoint is nearest the tip.
  static (EditableLine, EditableChevron)? findRelinkableArrowPieces(
    List<EditableShape> shapes,
    Offset point, {
    required double jointTol,
    required double shaftTol,
  }) {
    final heads = <(double, EditableChevron)>[
      for (final s in shapes)
        if (s is EditableChevron &&
            s.linkId == null &&
            (s.tip - point).distance <= jointTol)
          ((s.tip - point).distance, s),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    for (final (_, head) in heads) {
      EditableLine? bestShaft;
      var bestDist = double.infinity;
      for (final s in shapes) {
        if (s is! EditableLine || s.isArrow || s.linkId != null) continue;
        final d = math.min(
          (s.start - head.tip).distance,
          (s.end - head.tip).distance,
        );
        if (d <= shaftTol && d < bestDist) {
          bestDist = d;
          bestShaft = s;
        }
      }
      if (bestShaft != null) return (bestShaft, head);
    }
    return null;
  }

  /// Reconnects [shaft] and [head] (see [findRelinkableArrowPieces]):
  /// if the shaft endpoint near the tip was its `start`, the shaft is
  /// flipped so `end` is the joint, then `shaft.end` is aligned to
  /// `head.tip` and both share a linkId. The head is kept exactly as
  /// drawn (natural '<', no canonical mold): arm1/tip/arm2 untouched.
  static void applyRelinkArrowPieces(
    EditableLine shaft,
    EditableChevron head,
  ) {
    if ((shaft.start - head.tip).distance <
        (shaft.end - head.tip).distance) {
      final tail = shaft.end;
      shaft
        ..start = tail
        ..end = head.tip;
    }
    final link = 'link_${head.id}';
    shaft
      ..end = head.tip
      ..linkId = link;
    head.linkId = link;
  }

  /// Adds a recognized multi-stroke arrow as its two connected pieces
  /// and returns them as (shaft, head), with the head selected.
  ///
  /// Default ([canonicalArrowMold] off): the head is the '<' exactly
  /// as drawn ([MultiStrokeArrowMatch.arm1]/`headTip`/`arm2`, real
  /// size and angle) and the shaft end is aligned exactly to its tip,
  /// whichever order the strokes were drawn in. With the mold on, the
  /// head is replaced by the standard symmetric arrowhead (22% of the
  /// shaft, ±32°) via [EditableArrow]/[arrowPieces], as before.
  (EditableLine, EditableChevron) addMultiStrokeArrow(
    MultiStrokeArrowMatch match, {
    required String id,
    required Color color,
    required double strokeWidth,
    bool squareCaps = false,
    Rect? clampToPageRect,
  }) {
    if (canonicalArrowMold) {
      final head = addShape(
        EditableArrow(
          id: id,
          tail: match.tail,
          tip: match.tip,
          color: color,
          strokeWidth: strokeWidth,
          squareCaps: squareCaps,
        ),
        clampToPageRect: clampToPageRect,
      ) as EditableChevron;
      return (partnerOf(head) as EditableLine, head);
    }
    final shaft = EditableLine(
      id: '${id}_shaft',
      start: match.tail,
      end: match.headTip,
      color: color,
      strokeWidth: strokeWidth,
      squareCaps: squareCaps,
    );
    final head = EditableChevron(
      id: id,
      arm1: match.arm1,
      tip: match.headTip,
      arm2: match.arm2,
      color: color,
      strokeWidth: strokeWidth,
      squareCaps: squareCaps,
    );
    if (clampToPageRect != null) {
      // Same transform for both pieces: the joint stays joined.
      EditableShape.clampGroupToRect([shaft, head], clampToPageRect);
    }
    addShape(shaft);
    addShape(head);
    linkArrowPieces(shaft, head);
    selectedShape = head;
    return (shaft, head);
  }

  /// Applies the standard symmetric mold to [head] for [shaft]
  /// (22% of the shaft, ±32°). Only called when the pieces are being
  /// connected and [canonicalArrowMold] is on.
  void _applyArrowMold(EditableLine shaft, EditableChevron head) {
    final (w1, w2) = EditableShape.computeSymmetricArrowWings(
      shaft.start,
      shaft.end,
      strokeWidth: head.strokeWidth,
    );
    head
      ..arm1 = w1
      ..tip = shaft.end
      ..arm2 = w2;
  }

  bool _withinLinkWindow(EditableShape other) {
    final at = other.createdAt;
    if (at == null) return false; // loaded/old ink never auto-links
    return DateTime.now().difference(at) <= const Duration(seconds: 5);
  }

  /// Connects a freshly drawn [parabola] to an existing parabola that
  /// shares an endpoint (within [tolerance]) and opens the same way
  /// (\u222a+\u222a or \u2229+\u2229), forming ONE sine-like shape whose junction
  /// is a real maximum/minimum handle. Returns (sine, removedParabola)
  /// or null. The old parabola is removed from the controller; the
  /// caller records history and adds the sine.
  (EditableSine, EditableParabola)? tryConnectParabola(
    EditableParabola parabola, {
    required double tolerance,
    required String id,
  }) {
    final vB = parabola.apex - (parabola.left + parabola.right) / 2;

    for (final other in shapes.whereType<EditableParabola>().toList()) {
      if (other.id == parabola.id) continue;
      final vA = other.apex - (other.left + other.right) / 2;
      if (vA.dx * vB.dx + vA.dy * vB.dy <= 0) {
        continue;
      }
      // Four endpoint pairings; build the left->right chain.
      final combos = <(Offset, Offset, Offset, Offset, Offset)>[
        // (left, apexA, junction, apexB, right)
        (other.left, other.apex, (other.right + parabola.left) / 2,
            parabola.apex, parabola.right),
        (parabola.left, parabola.apex, (parabola.right + other.left) / 2,
            other.apex, other.right),
        (other.left, other.apex, (other.right + parabola.right) / 2,
            parabola.apex, parabola.left),
        (other.right, other.apex, (other.left + parabola.left) / 2,
            parabola.apex, parabola.right),
      ];
      final gaps = [
        (other.right - parabola.left).distance,
        (parabola.right - other.left).distance,
        (other.right - parabola.right).distance,
        (other.left - parabola.left).distance,
      ];
      var best = -1;
      var bestGap = tolerance;
      for (int i = 0; i < gaps.length; i++) {
        if (gaps[i] <= bestGap) {
          bestGap = gaps[i];
          best = i;
        }
      }
      if (best < 0) continue;
      final (left, apexA, junction, apexB, right) = combos[best];
      removeById(other.id);
      final sine = EditableSine(
        id: id,
        left: left,
        apex: apexA,
        right: right,
        normalizedPoints: const [],
        apexU: 0.25,
        apexV: 1.0,
        periods: 1.0,
        extrema: [apexA, junction, apexB],
        color: parabola.color,
        strokeWidth: parabola.strokeWidth,
        squareCaps: parabola.squareCaps,
      );
      return (sine, other);
    }
    return null;
  }


  // --- QUICK TABLE ('table_' link: rect + dividers, or lines only) ---

  static bool _isTableLink(String? link) =>
      link != null && link.startsWith('table_');

  static var _cloneCounter = 0;

  /// Deep-clones [source] shapes with brand-new unique IDs and remaps every
  /// `linkId` (`table_*` / `link_*`) to a brand-new unique `linkId`, preserving
  /// internal group links inside the cloned set while keeping copied tables
  /// strictly independent of existing tables.
  static List<EditableShape> cloneShapesWithFreshIds(
    List<EditableShape> source, {
    Offset offset = Offset.zero,
    String prefix = 'dup',
  }) {
    final nowMicros = DateTime.now().microsecondsSinceEpoch;
    final batchId = ++_cloneCounter;
    final linkIdMap = <String, String>{};
    final clones = <EditableShape>[];
    for (int i = 0; i < source.length; i++) {
      final json = source[i].toJson();
      json['id'] = '${prefix}_${nowMicros}_${batchId}_$i';
      final oldLink = json['link'] as String?;
      if (oldLink != null) {
        final isTable = oldLink.startsWith('table_');
        json['link'] = linkIdMap.putIfAbsent(
          oldLink,
          () => isTable
              ? 'table_${prefix}_${nowMicros}_${batchId}_${linkIdMap.length}'
              : 'link_${prefix}_${nowMicros}_${batchId}_${linkIdMap.length}',
        );
      }
      final copy = EditableShape.fromJson(json);
      if (copy != null) {
        if (offset != Offset.zero) {
          copy.translate(offset);
        }
        clones.add(copy);
      }
    }
    return clones;
  }

  /// The table rect [shape] belongs to: itself for the rect, the
  /// rect sharing its table link for a divider line, else null.
  EditableRect? _tableRectOf(EditableShape shape) {
    if (!_isTableLink(shape.linkId)) return null;
    if (shape is EditableRect) return shape;
    for (final s in shapes) {
      if (s is EditableRect && s.linkId == shape.linkId) return s;
    }
    return null;
  }

  /// Divider lines of the table with [link] (rect not included).
  List<EditableLine> _tableLines(String link) => [
        for (final s in shapes)
          if (s is EditableLine && s.linkId == link) s,
      ];

  /// True when [link] is a lines-only table: a 'table_' group with
  /// no [EditableRect] in it. Rect tables keep their own rules
  /// (divider slides, rect moves the group, resize re-stretches).
  bool _isLinesOnlyTableLink(String? link) {
    if (!_isTableLink(link)) return false;
    return !shapes.any((s) => s is EditableRect && s.linkId == link);
  }

  /// Shapes that move together when [shape] is dragged: the whole
  /// table (rect dragged, or any line of a lines-only table), both
  /// arrow pieces, else just [shape]. Painters use it to keep the
  /// group in the live layer (and out of the dry layer) on the
  /// infinite whiteboard.
  List<EditableShape> dragGroupOf(EditableShape shape) {
    final group = _tableGroupOf(shape);
    if (group.length > 1) return group;
    final partner = partnerOf(shape);
    return partner == null ? group : [shape, partner];
  }

  /// Drag group of a table member. Rect table: the whole group
  /// only when the rect itself is dragged; a divider slides alone
  /// inside the rect. Lines-only table: every line of the group,
  /// whichever line is grabbed, so the block moves as one.
  List<EditableShape> _tableGroupOf(EditableShape shape) {
    if (!_isTableLink(shape.linkId)) return [shape];
    if (shape.id == _isolatedTableLineId) return [shape];
    // Level 1: any piece drags the whole table (rect + dividers,
    // or every line of a lines-only grid). A single divider/row
    // moves inside the table only via its filled button.
    return [
      for (final s in shapes)
        if (s.linkId == shape.linkId) s,
    ];
  }

  /// Existing shapes mutated atomically during the most recent
  /// [snapNewShapeToNeighbors] call (e.g. table rows/columns auto-extended
  /// when adding a new outer column/row), so callers can record a single
  /// Undo/Redo step.
  List<ShapeEditDelta> lastSnapSideEffects = const [];

  /// All pieces of the currently selected table, or empty.
  List<EditableShape> get _selectedTableGroup {
    final sel = selectedShape;
    if (sel == null || !_isTableLink(sel.linkId)) return const [];
    return [
      for (final s in shapes)
        if (s.linkId == sel.linkId) s,
    ];
  }

  /// Returns the clean, deduplicated outer hollow handles (`○`) for [group]
  /// (defaults to [_selectedTableGroup]).
  ///
  /// - Level 2 (isolated single line): both endpoints of that line.
  /// - Rect table (Level 1): ONLY the 4 outer lateral/side midpoints of the
  ///   [EditableRect] (`handleIndex` 4..7); zero corner or interior dots.
  /// - Lines-only table (Level 1): ONLY outer boundary endpoints along each
  ///   line's axis, deduplicated within 4 px so meeting border lines at corners
  ///   never stack overlapping hollow circles, and NEVER at interior crossings
  ///   (`+`) or interior T-junctions.
  List<({EditableShape shape, int handleIndex, Offset position})>
  tableHollowHandles({List<EditableShape>? group}) {
    final members = group ?? _selectedTableGroup;
    if (members.isEmpty) return const [];
    final isolated = group == null ? _isolatedTableLineId : null;
    if (isolated != null) {
      for (final g in members) {
        if (g is EditableLine && g.id == isolated) {
          return [
            (shape: g, handleIndex: 0, position: g.start),
            (shape: g, handleIndex: 1, position: g.end),
          ];
        }
      }
      return const [];
    }

    for (final g in members) {
      if (g is EditableRect) {
        final sides = g.sideHandles;
        return [
          for (var i = 0; i < sides.length; i++)
            if (sides[i].dx.isFinite && sides[i].dy.isFinite)
              (shape: g, handleIndex: 4 + i, position: sides[i]),
        ];
      }
    }

    final lines = <EditableLine>[
      for (final g in members)
        if (g is EditableLine) g,
    ];
    if (lines.isEmpty) return const [];

    var minX = double.infinity;
    var maxX = -double.infinity;
    var minY = double.infinity;
    var maxY = -double.infinity;
    for (final l in lines) {
      for (final pt in [l.start, l.end]) {
        if (!pt.dx.isFinite || !pt.dy.isFinite) continue;
        if (pt.dx < minX) minX = pt.dx;
        if (pt.dx > maxX) maxX = pt.dx;
        if (pt.dy < minY) minY = pt.dy;
        if (pt.dy > maxY) maxY = pt.dy;
      }
    }
    if (!minX.isFinite || !maxX.isFinite || !minY.isFinite || !maxY.isFinite) {
      return const [];
    }

    const boundaryTol = 6.0;
    const dedupTol = 4.0;
    final result =
        <({EditableShape shape, int handleIndex, Offset position})>[];
    for (final l in lines) {
      final isH = _nearAxisHorizontal(l);
      for (var idx = 0; idx < 2; idx++) {
        final pt = idx == 0 ? l.start : l.end;
        if (!pt.dx.isFinite || !pt.dy.isFinite) continue;
        final bool onOuterBoundary;
        if (isH == true) {
          onOuterBoundary =
              (pt.dx - minX).abs() <= boundaryTol ||
              (pt.dx - maxX).abs() <= boundaryTol;
        } else if (isH == false) {
          onOuterBoundary =
              (pt.dy - minY).abs() <= boundaryTol ||
              (pt.dy - maxY).abs() <= boundaryTol;
        } else {
          onOuterBoundary =
              (pt.dx - minX).abs() <= boundaryTol ||
              (pt.dx - maxX).abs() <= boundaryTol ||
              (pt.dy - minY).abs() <= boundaryTol ||
              (pt.dy - maxY).abs() <= boundaryTol;
        }
        if (!onOuterBoundary) continue;
        if (result.any((h) => (h.position - pt).distance <= dedupTol)) {
          continue;
        }
        result.add((shape: l, handleIndex: idx, position: pt));
      }
    }
    return result;
  }

  static Offset? _segmentIntersection(
    Offset a1,
    Offset a2,
    Offset b1,
    Offset b2,
  ) {
    final r = a2 - a1;
    final s = b2 - b1;
    final denom = r.dx * s.dy - r.dy * s.dx;
    if (denom.abs() < 1e-9) return null;
    final qp = b1 - a1;
    final t = (qp.dx * s.dy - qp.dy * s.dx) / denom;
    final u = (qp.dx * r.dy - qp.dy * r.dx) / denom;
    if (t < -1e-9 || t > 1 + 1e-9 || u < -1e-9 || u > 1 + 1e-9) {
      return null;
    }
    return a1 + r * t.clamp(0.0, 1.0).toDouble();
  }

  /// Centre of the filled (●) move button of a table [line]: its
  /// midpoint, shifted along the line when the midpoint sits on an
  /// intersection/endpoint so the two handle kinds never overlap.
  Offset tableLineButtonCenter(EditableLine line, {double zoom = 1.0}) {
    final blockers = <Offset>[line.start, line.end];
    for (final s in shapes) {
      if (s is EditableLine && s.id != line.id && s.linkId == line.linkId) {
        final hit = _segmentIntersection(line.start, line.end, s.start, s.end);
        if (hit != null) blockers.add(hit);
      }
    }
    Offset? best;
    var bestScore = -1.0;
    for (final f in const [0.5, 0.38, 0.62, 0.3, 0.7, 0.22, 0.78]) {
      final c = Offset.lerp(line.start, line.end, f)!;
      var score = double.infinity;
      for (final b in blockers) {
        score = math.min(score, (c - b).distance);
      }
      // Prefer the midpoint unless it is crowded.
      final weighted = score - (f - 0.5).abs() * 24.0 / zoom;
      if (weighted > bestScore) {
        bestScore = weighted;
        best = c;
      }
    }
    return best!;
  }

  /// True when a finger landing at [pos] is on a shape body, a
  /// hollow handle or a filled table button: the finger-lasso
  /// gesture must not steal that touch. The empty interior of a
  /// table cell returns false, so lassoing text inside still works.
  bool hitTestShapeForFingerLasso(Offset pos, double zoom) {
    final safeZoom = zoom.isFinite && zoom > 0 ? zoom : 1.0;
    for (final s in _selectedTableGroup) {
      if (s is EditableLine &&
          (_isolatedTableLineId == null || s.id == _isolatedTableLineId) &&
          (pos - tableLineButtonCenter(s, zoom: safeZoom)).distance <=
              28.0 / safeZoom) {
        return true;
      }
    }
    for (final h in tableHollowHandles()) {
      if ((pos - h.position).distance <= 34.0 / safeZoom) return true;
    }
    for (final s in shapes) {
      if (!_isTableLink(s.linkId) &&
          s.handles.any((h) => (pos - h).distance <= 34.0 / safeZoom)) {
        return true;
      }
      if (s.hitTestBody(pos, 24.0 / safeZoom)) return true;
    }
    return false;
  }


  /// Snaps a freshly drawn near-horizontal/vertical [line] inside an
  /// existing axis-aligned [EditableRect] into a table divider:
  /// stretched exactly wall to wall and linked with the rect's
  /// table linkId (assigning `'table_<rect.id>'` when the rect has
  /// none yet). Qualifies when the line crosses at least ~65% of
  /// the interior width/height, or its ends land near opposite
  /// walls. Returns true when snapped.
  bool _snapLineIntoTable(EditableLine line, double snapRadius) {
    // A linked arrow shaft ('link_...') is never stolen into a table.
    if (line.isArrow || line.linkId != null) return false;
    final dx = (line.end.dx - line.start.dx).abs();
    final dy = (line.end.dy - line.start.dy).abs();
    final horizontal = dy <= dx * 0.36;
    final vertical = dx <= dy * 0.36;
    if (!horizontal && !vertical) return false;
    EditableRect? best;
    var bestArea = double.infinity;
    for (final s in shapes) {
      if (s is! EditableRect || s.id == line.id) continue;
      if (s.rotation != 0) continue;
      if (s.linkId != null && !_isTableLink(s.linkId)) continue;
      final r = s.rect;
      if (r.width < 20 || r.height < 20) continue;
      final ok = horizontal
          ? _lineSpansRect(line, r, snapRadius, horizontal: true)
          : _lineSpansRect(line, r, snapRadius, horizontal: false);
      if (!ok) continue;
      final area = r.width * r.height;
      if (area < bestArea) {
        bestArea = area;
        best = s;
      }
    }
    if (best == null) return false;
    final rect = best;
    final r = rect.rect;
    rect.linkId ??= 'table_${rect.id}';
    line.linkId = rect.linkId;
    if (horizontal) {
      final y = ((line.start.dy + line.end.dy) / 2)
          .clamp(r.top + 2, r.bottom - 2)
          .toDouble();
      final leftToRight = line.start.dx <= line.end.dx;
      line.start = Offset(leftToRight ? r.left : r.right, y);
      line.end = Offset(leftToRight ? r.right : r.left, y);
    } else {
      final x = ((line.start.dx + line.end.dx) / 2)
          .clamp(r.left + 2, r.right - 2)
          .toDouble();
      final topToBottom = line.start.dy <= line.end.dy;
      line.start = Offset(x, topToBottom ? r.top : r.bottom);
      line.end = Offset(x, topToBottom ? r.bottom : r.top);
    }
    return true;
  }

  bool _lineSpansRect(
    EditableLine line,
    Rect r,
    double snapRadius, {
    required bool horizontal,
  }) {
    final overshoot = math.max(snapRadius * 1.5, 12.0);
    if (horizontal) {
      final y = (line.start.dy + line.end.dy) / 2;
      if (y <= r.top + 2 || y >= r.bottom - 2) return false;
      final lo = math.min(line.start.dx, line.end.dx);
      final hi = math.max(line.start.dx, line.end.dx);
      if (lo < r.left - overshoot || hi > r.right + overshoot) return false;
      final covered =
          (math.min(hi, r.right) - math.max(lo, r.left)) / r.width;
      final endsNearWalls = (lo - r.left).abs() <= snapRadius &&
          (hi - r.right).abs() <= snapRadius;
      return covered >= 0.65 || endsNearWalls;
    } else {
      final x = (line.start.dx + line.end.dx) / 2;
      if (x <= r.left + 2 || x >= r.right - 2) return false;
      final lo = math.min(line.start.dy, line.end.dy);
      final hi = math.max(line.start.dy, line.end.dy);
      if (lo < r.top - overshoot || hi > r.bottom + overshoot) return false;
      final covered =
          (math.min(hi, r.bottom) - math.max(lo, r.top)) / r.height;
      final endsNearWalls = (lo - r.top).abs() <= snapRadius &&
          (hi - r.bottom).abs() <= snapRadius;
      return covered >= 0.65 || endsNearWalls;
    }
  }

  /// Near-axis orientation of [line]: true = near-horizontal,
  /// false = near-vertical, null = diagonal or degenerate. Same
  /// 0.36 ratio (~20 degrees) as the rect-divider snap.
  static bool? _nearAxisHorizontal(EditableLine line) {
    final dx = (line.end.dx - line.start.dx).abs();
    final dy = (line.end.dy - line.start.dy).abs();
    if (dx <= 1e-6 && dy <= 1e-6) return null;
    if (dy <= dx * 0.36) return true;
    if (dx <= dy * 0.36) return false;
    return null;
  }

  /// Endpoints [line] would have straightened to 0/90 degrees,
  /// keeping each endpoint's along-axis coordinate and the line's
  /// mean cross-axis coordinate (so length and centre barely move).
  static (Offset, Offset) _straightenedEnds(
    EditableLine line,
    bool horizontal,
  ) {
    if (horizontal) {
      final y = (line.start.dy + line.end.dy) / 2;
      return (Offset(line.start.dx, y), Offset(line.end.dx, y));
    }
    final x = (line.start.dx + line.end.dx) / 2;
    return (Offset(x, line.start.dy), Offset(x, line.end.dy));
  }

  static void _straightenLine(EditableLine line, bool horizontal) {
    final (a, b) = _straightenedEnds(line, horizontal);
    line.start = a;
    line.end = b;
  }

  /// Distance between two segments: 0 when they cross, else the
  /// smallest endpoint-to-segment distance (T gap / corner gap).
  static double _segmentDistance(
    Offset a1,
    Offset a2,
    Offset b1,
    Offset b2,
  ) {
    double cross(Offset o, Offset p, Offset q) =>
        (p.dx - o.dx) * (q.dy - o.dy) - (p.dy - o.dy) * (q.dx - o.dx);
    final d1 = cross(b1, b2, a1);
    final d2 = cross(b1, b2, a2);
    final d3 = cross(a1, a2, b1);
    final d4 = cross(a1, a2, b2);
    if (((d1 > 0 && d2 < 0) || (d1 < 0 && d2 > 0)) &&
        ((d3 > 0 && d4 < 0) || (d3 < 0 && d4 > 0))) {
      return 0;
    }
    return math.min(
      math.min(
        ShapeRecognizer.distPointToSegment(a1, b1, b2),
        ShapeRecognizer.distPointToSegment(a2, b1, b2),
      ),
      math.min(
        ShapeRecognizer.distPointToSegment(b1, a1, a2),
        ShapeRecognizer.distPointToSegment(b2, a1, a2),
      ),
    );
  }

  /// Lines-only table: a freshly drawn near-horizontal/vertical
  /// [line] (not an arrow, not already linked, and not snapped
  /// into a rect as a divider) that crosses, T-touches or
  /// corner-touches at least one perpendicular plain line within
  /// [snapRadius] forms / joins a table grid with it.
  ///
  /// Only the new [line] is straightened to exactly 0/90 degrees
  /// and pegged/aligned; lines already in the table keep their
  /// exact start/end (only their linkId may merge). Everything
  /// that joins shares one `'table_<id>'` linkId; touching two
  /// existing lines-only groups merges them into one. An endpoint
  /// forming a T (or a corner) is pegged exactly onto the
  /// perpendicular, and the new line's endpoints align with the
  /// same-side endpoints of parallel table lines when they land
  /// within `snapRadius * 1.5`. Arrow pieces ('link_...', arrow
  /// lines) and rect-table dividers never join: a rect table
  /// keeps its own rules, and a shaft drawn to a fresh '<' tip
  /// still becomes an arrow instead of a table row.
  bool _snapLineIntoLineTable(EditableLine line, double snapRadius) {
    if (line.isArrow || line.linkId != null) return false;
    // Generous table snap: an endpoint landing up to 52 world px
    // short of a perpendicular is stretched onto it, and a short
    // overshoot past it is trimmed back onto it. Crossing clearly
    // beyond that radius stays a grid crossing (+ / #).
    final tableSnapRadius = math.max(snapRadius, 52.0);
    final horizontal = _nearAxisHorizontal(line);
    if (horizontal == null) return false;
    // A '<' drawn moments ago whose tip is at an endpoint of this
    // line wins: the line is its shaft, not a table row.
    for (final s in shapes) {
      if (s is EditableChevron &&
          s.linkId == null &&
          _withinLinkWindow(s) &&
          math.min((line.start - s.tip).distance,
                  (line.end - s.tip).distance) <=
              snapRadius) {
        return false;
      }
    }
    bool eligible(EditableShape s) =>
        s is EditableLine &&
        s.id != line.id &&
        !s.isArrow &&
        (s.linkId == null || _isLinesOnlyTableLink(s.linkId));
    final (n1, n2) = _straightenedEnds(line, horizontal);
    final perpendiculars = <EditableLine>[];
    for (final s in shapes) {
      if (!eligible(s)) continue;
      final other = s as EditableLine;
      if (_nearAxisHorizontal(other) != !horizontal) continue;
      final (o1, o2) = _straightenedEnds(other, !horizontal);
      if (_segmentDistance(n1, n2, o1, o2) <= tableSnapRadius) {
        perpendiculars.add(other);
      }
    }
    if (perpendiculars.isEmpty) {
      return _snapLineBesideTable(line, horizontal, snapRadius);
    }
    // Parallel table lines: already in a touched group, or plain
    // lines touching a touched perpendicular (e.g. loaded ink
    // that never got linked). They join too, so the block move
    // cannot leave a row/column behind; unrelated parallels
    // elsewhere on the page are not grabbed.
    final touchedLinks = <String>{
      for (final m in perpendiculars)
        if (_isTableLink(m.linkId)) m.linkId!,
    };
    final parallels = <EditableLine>[];
    for (final s in shapes) {
      if (!eligible(s) || perpendiculars.contains(s)) continue;
      final other = s as EditableLine;
      if (_nearAxisHorizontal(other) != horizontal) continue;
      final inTouchedGroup =
          other.linkId != null && touchedLinks.contains(other.linkId);
      final (o1, o2) = _straightenedEnds(other, horizontal);
      final touchesPerpendicular = perpendiculars.any((m) {
        final (m1, m2) = _straightenedEnds(m, !horizontal);
        return _segmentDistance(o1, o2, m1, m2) <= tableSnapRadius;
      });
      if (inTouchedGroup || touchesPerpendicular) parallels.add(other);
    }
    // If the new line sits strictly outside ONE existing lines-only table's
    // outer wall (a narrow new column/row drawn within tableSnapRadius of the
    // outer wall without crossing existing perpendiculars), snap its span
    // flush with the table and auto-extend all existing perpendicular lines of
    // that single table to meet it (never merging two separate tables).
    if (touchedLinks.length == 1 && parallels.isNotEmpty) {
      final existingLink = touchedLinks.single;
      final existingPar = <EditableLine>[
        for (final s in shapes)
          if (s is EditableLine &&
              s.id != line.id &&
              !s.isArrow &&
              s.linkId == existingLink &&
              _nearAxisHorizontal(s) == horizontal)
            s,
      ];
      final existingPerp = <EditableLine>[
        for (final s in shapes)
          if (s is EditableLine &&
              s.id != line.id &&
              !s.isArrow &&
              s.linkId == existingLink &&
              _nearAxisHorizontal(s) == !horizontal)
            s,
      ];
      if (existingPar.isNotEmpty && existingPerp.isNotEmpty) {
        final cNew = _crossOf(line, horizontal);
        var parLo = double.infinity;
        var parHi = -double.infinity;
        var spanLo = double.infinity;
        var spanHi = -double.infinity;
        for (final p in existingPar) {
          final c = _crossOf(p, horizontal);
          parLo = math.min(parLo, c);
          parHi = math.max(parHi, c);
          final a1 = horizontal ? p.start.dx : p.start.dy;
          final a2 = horizontal ? p.end.dx : p.end.dy;
          spanLo = math.min(spanLo, math.min(a1, a2));
          spanHi = math.max(spanHi, math.max(a1, a2));
        }
        var perpLo = double.infinity;
        var perpHi = -double.infinity;
        for (final p in existingPerp) {
          final a1 = !horizontal ? p.start.dx : p.start.dy;
          final a2 = !horizontal ? p.end.dx : p.end.dy;
          perpLo = math.min(perpLo, math.min(a1, a2));
          perpHi = math.max(perpHi, math.max(a1, a2));
        }
        final outerLo = math.min(parLo, perpLo);
        final outerHi = math.max(parHi, perpHi);
        final lineALo = math.min(
          horizontal ? line.start.dx : line.start.dy,
          horizontal ? line.end.dx : line.end.dy,
        );
        final lineAHi = math.max(
          horizontal ? line.start.dx : line.start.dy,
          horizontal ? line.end.dx : line.end.dy,
        );
        final overlap = math.min(lineAHi, spanHi) - math.max(lineALo, spanLo);
        final hasSpanOverlap =
            spanHi > spanLo &&
            overlap >= 0.5 * math.min(lineAHi - lineALo, spanHi - spanLo);
        if (hasSpanOverlap && (cNew > outerHi + 2.0 || cNew < outerLo - 2.0)) {
          _straightenLine(line, horizontal);
          _setCross(line, horizontal, cNew);
          _setAlongRange(line, horizontal, spanLo, spanHi);
          line.linkId = existingLink;
          _extendTablePerpendicularsForOuterLine(
            existingLink,
            line,
            horizontal,
          );
          return true;
        }
      }
    }

    // One link for all: keep an existing group's link when there
    // is one (merging any other touched groups into it), else
    // name the new group after the line that created it.
    String? canonical;
    for (final m in [...perpendiculars, ...parallels]) {
      if (_isTableLink(m.linkId)) {
        canonical = m.linkId;
        break;
      }
    }
    canonical ??= 'table_${line.id}';
    final mergeLinks = <String>{
      ...touchedLinks,
      for (final p in parallels)
        if (_isTableLink(p.linkId)) p.linkId!,
    };
    for (final s in shapes) {
      if (s.linkId != null && mergeLinks.contains(s.linkId)) {
        s.linkId = canonical;
      }
    }
    // Existing lines are 100% still: never straighten, extend or
    // trim them. Only the new line moves; neighbours just link.
    _straightenLine(line, horizontal);
    for (final m in perpendiculars) {
      m.linkId = canonical;
    }
    for (final p in parallels) {
      p.linkId = canonical;
    }
    line.linkId = canonical;

    double axisOf(Offset p) => horizontal ? p.dx : p.dy;
    Offset withAxis(Offset p, double axis) =>
        horizontal ? Offset(axis, p.dy) : Offset(p.dx, axis);

    // Peg a T / corner endpoint of the new line exactly onto a
    // perpendicular of the table (including already-joined table walls
    // that the raw stroke stopped slightly short of). A small overshoot
    // past the perpendicular is pulled back onto it, so the table edge is
    // flush and symmetrical; a crossing endpoint far past it is left.
    // When the endpoint is near two perpendiculars (narrow column), peg
    // to the outermost one on that side so the inner one stays crossed.
    final allTablePerps = <EditableLine>[
      ...perpendiculars,
      for (final s in shapes)
        if (s is EditableLine &&
            s.id != line.id &&
            !s.isArrow &&
            s.linkId == canonical &&
            _nearAxisHorizontal(s) == !horizontal &&
            !perpendiculars.contains(s))
          s,
    ];
    final pegged = <int>{};
    for (var i = 0; i < 2; i++) {
      final end = i == 0 ? line.start : line.end;
      final other = i == 0 ? line.end : line.start;
      final isLo = axisOf(end) <= axisOf(other);
      EditableLine? best;
      for (final m in allTablePerps) {
        final d = ShapeRecognizer.distPointToSegment(end, m.start, m.end);
        final mCross = _crossOf(m, !horizontal);
        final mSpanLo = math.min(
          horizontal ? m.start.dy : m.start.dx,
          horizontal ? m.end.dy : m.end.dx,
        );
        final mSpanHi = math.max(
          horizontal ? m.start.dy : m.start.dx,
          horizontal ? m.end.dy : m.end.dx,
        );
        final lineCross = _crossOf(line, horizontal);
        final axisDist = (axisOf(end) - mCross).abs();
        final nearAlongRail =
            axisDist <= tableSnapRadius &&
            lineCross >= mSpanLo - tableSnapRadius &&
            lineCross <= mSpanHi + tableSnapRadius;
        if (d > tableSnapRadius && !nearAlongRail) continue;
        if (best == null ||
            (isLo
                ? _crossOf(m, !horizontal) < _crossOf(best, !horizontal)
                : _crossOf(m, !horizontal) > _crossOf(best, !horizontal))) {
          best = m;
        }
      }
      if (best == null) continue;
      final moved = withAxis(end, _crossOf(best, !horizontal));
      // Never collapse the line onto one perpendicular.
      if ((moved - other).distance < 8.0) continue;
      if (i == 0) {
        line.start = moved;
      } else {
        line.end = moved;
      }
      pegged.add(i);
    }
    // Existing perpendiculars are NOT pegged/extended/trimmed
    // onto the new line: they stay exactly where they were.
    // Align each unpegged endpoint with the same-side endpoint of
    // a parallel table line within max(snapRadius * 1.5, tableSnapRadius),
    // without shortening the line back across a perpendicular it crossed.
    final alignTol = math.max(snapRadius * 1.5, tableSnapRadius);
    final crossedAxes = [
      for (final m in perpendiculars) _crossOf(m, !horizontal),
    ];
    for (var i = 0; i < 2; i++) {
      if (pegged.contains(i)) continue;
      final end = i == 0 ? line.start : line.end;
      final other = i == 0 ? line.end : line.start;
      final isLo = axisOf(end) <= axisOf(other);
      double? bestAxis;
      var bestDiff = alignTol;
      for (final p in parallels) {
        final pAxis = isLo
            ? math.min(axisOf(p.start), axisOf(p.end))
            : math.max(axisOf(p.start), axisOf(p.end));
        final diff = (pAxis - axisOf(end)).abs();
        if (diff <= bestDiff) {
          bestDiff = diff;
          bestAxis = pAxis;
        }
      }
      if (bestAxis == null) continue;
      final moved = withAxis(end, bestAxis);
      if ((moved - other).distance < 8.0) continue;
      final lo = math.min(axisOf(moved), axisOf(other));
      final hi = math.max(axisOf(moved), axisOf(other));
      final origLo = math.min(axisOf(end), axisOf(other));
      final origHi = math.max(axisOf(end), axisOf(other));
      final disconnects = crossedAxes.any((a) =>
          (a >= origLo && a <= origHi) && (a < lo || a > hi));
      if (disconnects) continue;
      if (i == 0) {
        line.start = moved;
      } else {
        line.end = moved;
      }
    }
    _normalizeLineTable(canonical, line, math.max(snapRadius, 28.0));
    return true;
  }

  static double _crossOf(EditableLine l, bool horizontal) => horizontal
      ? (l.start.dy + l.end.dy) / 2
      : (l.start.dx + l.end.dx) / 2;

  static void _setCross(EditableLine l, bool horizontal, double c) {
    if (horizontal) {
      l.start = Offset(l.start.dx, c);
      l.end = Offset(l.end.dx, c);
    } else {
      l.start = Offset(c, l.start.dy);
      l.end = Offset(c, l.end.dy);
    }
  }

  /// Forces [l] (axis-aligned) to span exactly [lo]..[hi] on its own
  /// axis, keeping its start/end direction.
  static void _setAlongRange(
    EditableLine l,
    bool horizontal,
    double lo,
    double hi,
  ) {
    double ax(Offset p) => horizontal ? p.dx : p.dy;
    Offset wa(Offset p, double v) =>
        horizontal ? Offset(v, p.dy) : Offset(p.dx, v);
    final startIsLo = ax(l.start) <= ax(l.end);
    final s = wa(l.start, startIsLo ? lo : hi);
    final e = wa(l.end, startIsLo ? hi : lo);
    l.start = s;
    l.end = e;
  }

  /// Pulls each end of [l] onto [lo] / [hi] when it is within [tol].
  static void _alignAlongEnds(
    EditableLine l,
    bool horizontal,
    double lo,
    double hi,
    double tol,
  ) {
    double ax(Offset p) => horizontal ? p.dx : p.dy;
    Offset wa(Offset p, double v) =>
        horizontal ? Offset(v, p.dy) : Offset(p.dx, v);
    final startIsLo = ax(l.start) <= ax(l.end);
    var loP = startIsLo ? l.start : l.end;
    var hiP = startIsLo ? l.end : l.start;
    if ((ax(loP) - lo).abs() <= tol) loP = wa(loP, lo);
    if ((ax(hiP) - hi).abs() <= tol) hiP = wa(hiP, hi);
    if (ax(hiP) - ax(loP) < 8.0) return;
    l.start = startIsLo ? loP : hiP;
    l.end = startIsLo ? hiP : loP;
  }

  /// When rows/columns were already almost evenly spaced (every
  /// gap within 22% of the mean), centres only [extra] on the even
  /// spacing. Existing lines never move.
  static void _equalizeSpacingOf(
    List<EditableLine> sorted,
    bool horizontal,
    EditableLine extra,
  ) {
    final n = sorted.length;
    if (n < 3) return;
    final index = sorted.indexOf(extra);
    if (index <= 0 || index >= n - 1) return;
    final first = _crossOf(sorted.first, horizontal);
    final last = _crossOf(sorted.last, horizontal);
    final mean = (last - first) / (n - 1);
    if (mean <= 1e-6) return;
    for (var i = 1; i < n; i++) {
      final gap = _crossOf(sorted[i], horizontal) -
          _crossOf(sorted[i - 1], horizontal);
      if ((gap - mean).abs() > mean * 0.22) return;
    }
    _setCross(extra, horizontal, first + mean * index);
  }

  /// Symmetry pass of a lines-only table: evens the spacing of rows
  /// and columns, and flushes every row to the outer columns (every
  /// column to the outer rows) when its ends are within 1.5x the
  /// snap radius. [extra] is the line being added (not yet in the
  /// controller).
  void _normalizeLineTable(
    String link,
    EditableLine? extra,
    double snapRadius,
  ) {
    final lines = <EditableLine>[
      for (final l in _tableLines(link))
        if (l.id != extra?.id) l,
      ?extra,
    ];
    final hs = <EditableLine>[];
    final vs = <EditableLine>[];
    for (final l in lines) {
      final h = _nearAxisHorizontal(l);
      if (h == true) {
        hs.add(l);
      } else if (h == false) {
        vs.add(l);
      }
    }
    if (hs.isEmpty || vs.isEmpty) return;
    hs.sort((a, b) => _crossOf(a, true).compareTo(_crossOf(b, true)));
    vs.sort((a, b) => _crossOf(a, false).compareTo(_crossOf(b, false)));
    // Only the line being added may move here. Existing rows and
    // columns keep their exact coordinates: no equalizing their
    // spacing and no flushing their ends.
    if (extra == null) return;
    final tol = snapRadius * 1.5;
    final extraHorizontal = _nearAxisHorizontal(extra);
    if (extraHorizontal == true) {
      _equalizeSpacingOf(hs, true, extra);
      if (vs.length >= 2) {
        _alignAlongEnds(extra, true, _crossOf(vs.first, false),
            _crossOf(vs.last, false), tol);
      }
    } else if (extraHorizontal == false) {
      _equalizeSpacingOf(vs, false, extra);
      if (hs.length >= 2) {
        _alignAlongEnds(extra, false, _crossOf(hs.first, true),
            _crossOf(hs.last, true), tol);
      }
    }
  }

  /// A new near-axis [line] that touches nothing but sits beside (or
  /// inside the span of) an existing lines-only table, parallel to
  /// its rows/columns and overlapping at least half of the table's
  /// extent, becomes the next row/column: it takes the table's exact
  /// extent and lands on the table's even spacing when within 35%
  /// of it. Existing perpendiculars do NOT grow to reach it.
  bool _snapLineBesideTable(
    EditableLine line,
    bool horizontal,
    double r,
  ) {
    final (n1, n2) = _straightenedEnds(line, horizontal);
    double ax(Offset p) => horizontal ? p.dx : p.dy;
    final c0 = horizontal ? n1.dy : n1.dx;
    final aLo = math.min(ax(n1), ax(n2));
    final aHi = math.max(ax(n1), ax(n2));
    final links = <String>{
      for (final s in shapes)
        if (s is EditableLine &&
            !s.isArrow &&
            _isLinesOnlyTableLink(s.linkId))
          s.linkId!,
    };
    String? bestLink;
    var bestD = double.infinity;
    var bestCLo = 0.0;
    var bestCHi = 0.0;
    double? bestAvg;
    var bestTLo = 0.0;
    var bestTHi = 0.0;
    for (final link in links) {
      final par = <EditableLine>[];
      final perp = <EditableLine>[];
      for (final l in _tableLines(link)) {
        if (l.isArrow) continue;
        final h = _nearAxisHorizontal(l);
        if (h == horizontal) {
          par.add(l);
        } else if (h == !horizontal) {
          perp.add(l);
        }
      }
      if (par.isEmpty || perp.isEmpty) continue;
      EditableLine? nearest;
      var nd = double.infinity;
      for (final p in par) {
        final d = (_crossOf(p, horizontal) - c0).abs();
        if (d < nd) {
          nd = d;
          nearest = p;
        }
      }
      // The new line copies the extent of its nearest neighbour.
      final near = nearest!;
      final tLo = math.min(ax(near.start), ax(near.end));
      final tHi = math.max(ax(near.start), ax(near.end));
      if (tHi - tLo < 1.0) continue;
      final overlap = math.min(aHi, tHi) - math.max(aLo, tLo);
      if (overlap < 0.5 * math.min(aHi - aLo, tHi - tLo)) continue;
      var cLo = double.infinity;
      var cHi = -double.infinity;
      var dmin = double.infinity;
      for (final p in par) {
        final c = _crossOf(p, horizontal);
        cLo = math.min(cLo, c);
        cHi = math.max(cHi, c);
        dmin = math.min(dmin, (c - c0).abs());
      }
      final avg = par.length >= 2 ? (cHi - cLo) / (par.length - 1) : null;
      final gapMax = math.max(r * 2, (avg ?? r * 2) * 1.4);
      if (c0 < cLo - gapMax || c0 > cHi + gapMax) continue;
      // Drawn right on top of an existing row/column: not a new one.
      if (dmin < r * 0.5) continue;
      if (dmin < bestD) {
        bestD = dmin;
        bestLink = link;
        bestCLo = cLo;
        bestCHi = cHi;
        bestAvg = avg;
        bestTLo = tLo;
        bestTHi = tHi;
      }
    }
    final link = bestLink;
    if (link == null) return false;
    var c = c0;
    final avg = bestAvg;
    if (avg != null && avg > 1e-6) {
      if (c > bestCHi) {
        final t = bestCHi + avg;
        if ((c - t).abs() <= avg * 0.35) c = t;
      } else if (c < bestCLo) {
        final t = bestCLo - avg;
        if ((c - t).abs() <= avg * 0.35) c = t;
      }
    }
    _straightenLine(line, horizontal);
    _setCross(line, horizontal, c);
    _setAlongRange(line, horizontal, bestTLo, bestTHi);
    line.linkId = link;
    // Auto-extend every existing perpendicular line of this table continuously
    // in place to meet the new outer column/row so outer hollow handles move
    // cleanly to the new boundary and disappear from the previous wall.
    _extendTablePerpendicularsForOuterLine(link, line, horizontal);
    _normalizeLineTable(link, line, r);
    return true;
  }

  /// Auto-extends every existing perpendicular line of table [link]
  /// continuously in place to meet a newly added outer column/row [newLine]
  /// (outside the table's low or high boundary), recording before/after JSON
  /// deltas in [lastSnapSideEffects] for single-step Undo/Redo.
  void _extendTablePerpendicularsForOuterLine(
    String link,
    EditableLine newLine,
    bool newIsHorizontal,
  ) {
    final perpHorizontal = !newIsHorizontal;
    final perps = <EditableLine>[
      for (final s in shapes)
        if (s is EditableLine &&
            s.id != newLine.id &&
            !s.isArrow &&
            s.linkId == link &&
            _nearAxisHorizontal(s) == perpHorizontal)
          s,
    ];
    if (perps.isEmpty) return;

    final c = _crossOf(newLine, newIsHorizontal);
    double ax(Offset p) => perpHorizontal ? p.dx : p.dy;

    var perpLo = double.infinity;
    var perpHi = -double.infinity;
    for (final p in perps) {
      perpLo = math.min(perpLo, math.min(ax(p.start), ax(p.end)));
      perpHi = math.max(perpHi, math.max(ax(p.start), ax(p.end)));
    }
    var parLo = double.infinity;
    var parHi = -double.infinity;
    for (final s in shapes) {
      if (s is! EditableLine ||
          s.id == newLine.id ||
          s.isArrow ||
          s.linkId != link) {
        continue;
      }
      if (_nearAxisHorizontal(s) != newIsHorizontal) continue;
      final sc = _crossOf(s, newIsHorizontal);
      parLo = math.min(parLo, sc);
      parHi = math.max(parHi, sc);
    }
    final outerLo = parLo.isFinite ? math.min(perpLo, parLo) : perpLo;
    final outerHi = parHi.isFinite ? math.max(perpHi, parHi) : perpHi;

    final extendsHigh = c > outerHi + 2.0;
    final extendsLow = c < outerLo - 2.0;
    if (!extendsHigh && !extendsLow) return;

    final edits = <ShapeEditDelta>[];
    for (final p in perps) {
      final beforeJson = p.toJson();
      final pLo = math.min(ax(p.start), ax(p.end));
      final pHi = math.max(ax(p.start), ax(p.end));
      final nextLo = extendsLow ? math.min(pLo, c) : pLo;
      final nextHi = extendsHigh ? math.max(pHi, c) : pHi;
      if ((nextLo - pLo).abs() > 1e-4 || (nextHi - pHi).abs() > 1e-4) {
        _setAlongRange(p, perpHorizontal, nextLo, nextHi);
        edits.add(
          ShapeEditDelta(
            id: p.id,
            beforeJson: beforeJson,
            afterJson: p.toJson(),
          ),
        );
      }
    }
    if (edits.isNotEmpty) {
      lastSnapSideEffects = edits;
    }
  }

  /// After a rect handle drag resized the table from [oldRect] to
  /// its new bounds, re-stretch every divider wall to wall keeping
  /// its relative position inside the rect.
  void _relayoutTableLines(EditableRect rect, Rect oldRect) {
    if (!_isTableLink(rect.linkId) || rect.rotation != 0) return;
    final r = rect.rect;
    for (final line in _tableLines(rect.linkId!)) {
      final horizontal =
          (line.end.dy - line.start.dy).abs() <=
              (line.end.dx - line.start.dx).abs();
      if (horizontal) {
        final frac = oldRect.height <= 1e-6
            ? 0.5
            : (((line.start.dy + line.end.dy) / 2 - oldRect.top) /
                    oldRect.height)
                .clamp(0.0, 1.0)
                .toDouble();
        final y = r.top + frac * r.height;
        final leftToRight = line.start.dx <= line.end.dx;
        line.start = Offset(leftToRight ? r.left : r.right, y);
        line.end = Offset(leftToRight ? r.right : r.left, y);
      } else {
        final frac = oldRect.width <= 1e-6
            ? 0.5
            : (((line.start.dx + line.end.dx) / 2 - oldRect.left) /
                    oldRect.width)
                .clamp(0.0, 1.0)
                .toDouble();
        final x = r.left + frac * r.width;
        final topToBottom = line.start.dy <= line.end.dy;
        line.start = Offset(x, topToBottom ? r.top : r.bottom);
        line.end = Offset(x, topToBottom ? r.bottom : r.top);
      }
    }
  }


  /// Strict re-attachment of a dragged loose [line]: only real
  /// contact counts (segment distance <= 12 screen px, i.e.
  /// `12.0 / zoom` world units). Unlike a freshly drawn line there
  /// is NO generous 52px magnet and NO beside-the-table grab: a
  /// line dropped 20-45px away stays exactly where it was left.
  /// Existing lines/rects never move; only [line] may peg an
  /// endpoint onto the contact point and take the table link.
  bool _strictReattachLine(EditableLine line, double zoom) {
    if (line.isArrow || line.linkId != null) return false;
    final radius = 12.0 / (zoom.isFinite && zoom > 0 ? zoom : 1.0);
    // Rect table: both endpoints must really touch opposite walls
    // from inside; then the line stretches exactly wall to wall.
    final horizontal = _nearAxisHorizontal(line);
    if (horizontal != null) {
      for (final s in shapes) {
        if (s is! EditableRect || s.rotation != 0) continue;
        if (s.linkId != null && !_isTableLink(s.linkId)) continue;
        final r = s.rect;
        final lo = horizontal
            ? math.min(line.start.dx, line.end.dx)
            : math.min(line.start.dy, line.end.dy);
        final hi = horizontal
            ? math.max(line.start.dx, line.end.dx)
            : math.max(line.start.dy, line.end.dy);
        final cross = horizontal
            ? (line.start.dy + line.end.dy) / 2
            : (line.start.dx + line.end.dx) / 2;
        final wallLo = horizontal ? r.left : r.top;
        final wallHi = horizontal ? r.right : r.bottom;
        final crossLo = horizontal ? r.top : r.left;
        final crossHi = horizontal ? r.bottom : r.right;
        if ((lo - wallLo).abs() <= radius &&
            (hi - wallHi).abs() <= radius &&
            cross > crossLo &&
            cross < crossHi) {
          s.linkId ??= 'table_${s.id}';
          line.linkId = s.linkId;
          _straightenLine(line, horizontal);
          _setAlongRange(line, horizontal, wallLo, wallHi);
          return true;
        }
      }
    }
    // Lines table / loose perpendicular: nearest real contact.
    EditableLine? best;
    var bestDist = radius;
    for (final s in shapes) {
      if (s is! EditableLine || s.id == line.id || s.isArrow) continue;
      if (s.linkId != null && !_isLinesOnlyTableLink(s.linkId)) continue;
      final d = _segmentDistance(line.start, line.end, s.start, s.end);
      if (d <= bestDist) {
        bestDist = d;
        best = s;
      }
    }
    if (best == null) return false;
    final target = best;
    // Peg a near endpoint exactly onto the target segment (the
    // target itself does not move 1px); a crossing line keeps its
    // geometry and simply links.
    for (var i = 0; i < 2; i++) {
      final end = i == 0 ? line.start : line.end;
      final proj = _projectOnSegment(end, target.start, target.end);
      if ((end - proj).distance <= radius &&
          (proj - (i == 0 ? line.end : line.start)).distance >= 8.0) {
        if (i == 0) {
          line.start = proj;
        } else {
          line.end = proj;
        }
      }
    }
    final link = target.linkId ?? 'table_${target.id}';
    target.linkId = link;
    line.linkId = link;
    return true;
  }

  /// Live snap preview while dragging a hollow endpoint: nearest
  /// other line / table border within strict contact radius.
  void _updateSnapPreview(EditableLine line, int handleIndex, double zoom) {
    _clearSnapPreview();
    // Already-linked table members resize inside their own table and must
    // never show a reattach snap halo onto another table.
    if (line.linkId != null && line.id != _isolatedTableLineId) return;
    final radius = 12.0 / (zoom.isFinite && zoom > 0 ? zoom : 1.0);
    final end = handleIndex == 0 ? line.start : line.end;
    var bestDist = radius;
    for (final s in shapes) {
      if (s.id == line.id) continue;
      if (line.linkId != null &&
          s.linkId == line.linkId &&
          line.id != _isolatedTableLineId) {
        continue;
      }
      final segments = <(Offset, Offset)>[
        if (s is EditableLine && !s.isArrow) (s.start, s.end),
        if (s is EditableRect) ...s.snapSegments,
      ];
      for (final (a, b) in segments) {
        final proj = _projectOnSegment(end, a, b);
        final d = (end - proj).distance;
        if (d <= bestDist) {
          bestDist = d;
          _snapPreviewPoint = proj;
          _snapPreviewTargetId = s.id;
        }
      }
    }
  }

  /// Checks whether a newly drawn plain [incoming] line continues an existing
  /// collinear table line (same axis orientation, close cross-axis, starting
  /// near or overlapping an endpoint and extending further). When matched,
  /// extends the existing [EditableLine] in place (preserving its id, linkId,
  /// color and strokeWidth) and returns `(mergedLine, beforeJson)` so callers
  /// can record a single-step Undo/Redo edit instead of adding a second piece.
  (EditableLine, Map<String, dynamic>)? tryMergeContinuationLine(
    EditableLine incoming, {
    double snapRadius = 28.0,
  }) {
    if (incoming.isArrow) return null;
    final horizontal = _nearAxisHorizontal(incoming);
    if (horizontal == null) return null;
    final r = snapRadius.isFinite && snapRadius > 0 ? snapRadius : 28.0;
    final crossTol = math.max(r * 0.65, 18.0);
    double ax(Offset p) => horizontal ? p.dx : p.dy;
    final iLo = math.min(ax(incoming.start), ax(incoming.end));
    final iHi = math.max(ax(incoming.start), ax(incoming.end));
    if (iHi - iLo < 4.0) return null;
    final iCross = _crossOf(incoming, horizontal);

    EditableLine? best;
    var bestScore = double.infinity;
    for (final s in shapes) {
      if (s is! EditableLine || s.id == incoming.id || s.isArrow) continue;
      if (!_isTableLink(s.linkId)) continue;
      if (_nearAxisHorizontal(s) != horizontal) continue;
      final eCross = _crossOf(s, horizontal);
      final crossDist = (iCross - eCross).abs();
      if (crossDist > crossTol) continue;
      final eLo = math.min(ax(s.start), ax(s.end));
      final eHi = math.max(ax(s.start), ax(s.end));
      final newLo = math.min(eLo, iLo);
      final newHi = math.max(eHi, iHi);
      final extensionGain = (eLo - newLo) + (newHi - eHi);
      if (extensionGain < 8.0) continue;
      // Gap > 0 means small space before endpoint; <= 0 means overlap/touch.
      final gap = math.max(iLo - eHi, eLo - iHi);
      if (gap > r) continue;
      final score = crossDist + math.max(0.0, gap);
      if (score < bestScore) {
        bestScore = score;
        best = s;
      }
    }
    if (best == null) return null;

    final beforeJson = best.toJson();
    final eCross = _crossOf(best, horizontal);
    final eLo = math.min(ax(best.start), ax(best.end));
    final eHi = math.max(ax(best.start), ax(best.end));
    var newLo = math.min(eLo, iLo);
    var newHi = math.max(eHi, iHi);

    final wallSnap = math.max(r, 52.0);
    final midSnap = math.max(r * 0.85, 24.0);
    final rect = _tableRectOf(best);
    if (rect != null && rect.rotation == 0) {
      final wallLo = horizontal ? rect.rect.left : rect.rect.top;
      final wallHi = horizontal ? rect.rect.right : rect.rect.bottom;
      final wallMid = (wallLo + wallHi) * 0.5;
      if (newLo < eLo) {
        if ((newLo - wallLo).abs() <= wallSnap) {
          newLo = wallLo;
        } else if ((newLo - wallMid).abs() <= midSnap) {
          newLo = wallMid;
        }
      }
      if (newHi > eHi) {
        if ((newHi - wallHi).abs() <= wallSnap) {
          newHi = wallHi;
        } else if ((newHi - wallMid).abs() <= midSnap) {
          newHi = wallMid;
        }
      }
      // Also align with matching endpoints of neighboring parallel lines in the same rect table.
      for (final s in shapes) {
        if (s is! EditableLine || s.id == best.id || s.linkId != best.linkId) {
          continue;
        }
        if (_nearAxisHorizontal(s) != horizontal) continue;
        final sLo = math.min(ax(s.start), ax(s.end));
        final sHi = math.max(ax(s.start), ax(s.end));
        if (newLo < eLo && (newLo - sLo).abs() <= wallSnap) newLo = sLo;
        if (newHi > eHi && (newHi - sHi).abs() <= wallSnap) newHi = sHi;
      }
      newLo = newLo.clamp(wallLo, wallHi).toDouble();
      newHi = newHi.clamp(wallLo, wallHi).toDouble();
    } else if (_isTableLink(best.linkId)) {
      // Collect perpendicular rails & neighboring parallel endpoints of the same table.
      final perpCoords = <double>[];
      final parLoEnds = <double>[];
      final parHiEnds = <double>[];
      for (final s in shapes) {
        if (s is! EditableLine || s.id == best.id || s.linkId != best.linkId) {
          continue;
        }
        final sh = _nearAxisHorizontal(s);
        if (sh == !horizontal) {
          final pSpanLo = math.min(
            horizontal ? s.start.dy : s.start.dx,
            horizontal ? s.end.dy : s.end.dx,
          );
          final pSpanHi = math.max(
            horizontal ? s.start.dy : s.start.dx,
            horizontal ? s.end.dy : s.end.dx,
          );
          if (eCross < pSpanLo - wallSnap || eCross > pSpanHi + wallSnap) {
            continue;
          }
          perpCoords.add(_crossOf(s, !horizontal));
        } else if (sh == horizontal) {
          parLoEnds.add(math.min(ax(s.start), ax(s.end)));
          parHiEnds.add(math.max(ax(s.start), ax(s.end)));
        }
      }

      double snapExtendedEnd(double val, List<double> parallelEnds) {
        double? bestTarget;
        var bestDist = wallSnap;
        for (final p in perpCoords) {
          final d = (val - p).abs();
          if (d <= bestDist) {
            bestDist = d;
            bestTarget = p;
          }
        }
        for (final pe in parallelEnds) {
          final d = (val - pe).abs();
          if (d < bestDist) {
            bestDist = d;
            bestTarget = pe;
          }
        }
        if (bestTarget != null) return bestTarget;
        if (perpCoords.length >= 2) {
          perpCoords.sort();
          final mid = (perpCoords.first + perpCoords.last) * 0.5;
          if ((val - mid).abs() <= midSnap) return mid;
        }
        return val;
      }

      if (newLo < eLo) newLo = snapExtendedEnd(newLo, parLoEnds);
      if (newHi > eHi) newHi = snapExtendedEnd(newHi, parHiEnds);
    }

    _setCross(best, horizontal, eCross);
    _setAlongRange(best, horizontal, newLo, newHi);
    repaint.notify();
    return (best, beforeJson);
  }

  /// Magnetically snaps a newly created [EditableChevron] (`<` / `>`) onto a
  /// nearby [EditableLine] endpoint (or snaps a newly created [EditableLine]'s
  /// endpoint onto a nearby [EditableChevron.tip]) to seamlessly form an arrow.
  ///
  /// When the two pieces are actually connected (drawn within 5 s), the
  /// '<' stays exactly where and how it was drawn and the shaft end is
  /// aligned exactly to its tip (flipping the shaft if it was drawn
  /// tip-first), unless [canonicalArrowMold] replaces the head with the
  /// standard symmetric mold. Snapping onto old/already-linked ink only
  /// aligns magnetically, as before, and never connects.
  bool snapNewShapeToNeighbors(EditableShape shape, {double snapRadius = 28.0}) {
    lastSnapSideEffects = const [];
    // Quick table first: a line drawn across an existing rect
    // becomes its divider instead of hunting for a chevron tip;
    // failing that, a line crossing / T-touching a perpendicular
    // plain line forms a lines-only table with it.
    if (shape is EditableLine &&
        (_snapLineIntoTable(shape, snapRadius) ||
            _snapLineIntoLineTable(shape, snapRadius))) {
      return true;
    }
    if (shape is EditableChevron) {
      EditableLine? bestLine;
      Offset? bestTarget;
      double bestDist = snapRadius;
      for (final other in shapes) {
        if (other.id == shape.id) continue;
        if (other is EditableLine && !_isTableLink(other.linkId)) {
          for (final endPt in [other.start, other.end]) {
            final d = (shape.tip - endPt).distance;
            if (d < bestDist) {
              bestDist = d;
              bestTarget = endPt;
              bestLine = other;
            }
          }
        }
      }
      if (bestLine == null || bestTarget == null) return false;
      final shaft = bestLine;
      // '<' drawn right after a line, near its end (or start): connect
      // the two pieces. An old line never grabs a new '<' (5 s window).
      if (!shaft.isArrow &&
          shaft.linkId == null &&
          _withinLinkWindow(shaft)) {
        if ((shaft.start - shape.tip).distance <
            (shaft.end - shape.tip).distance) {
          // Shaft drawn tip-first: flip so end is the joint.
          final tail = shaft.end;
          shaft
            ..start = tail
            ..end = shape.tip;
        }
        linkArrowPieces(shaft, shape);
        if (canonicalArrowMold) _applyArrowMold(shaft, shape);
      } else {
        shape.translate(bestTarget - shape.tip);
      }
      return true;
    } else if (shape is EditableLine) {
      EditableChevron? bestHead;
      double bestDist = snapRadius;
      for (final other in shapes) {
        if (other.id == shape.id) continue;
        if (other is EditableChevron) {
          final d = math.min(
            (shape.start - other.tip).distance,
            (shape.end - other.tip).distance,
          );
          if (d <= bestDist) {
            bestDist = d;
            bestHead = other;
          }
        }
      }
      if (bestHead == null) return false;
      final head = bestHead;
      if ((shape.start - head.tip).distance <
          (shape.end - head.tip).distance) {
        // Shaft drawn tip-first: flip so end is the joint.
        final tail = shape.end;
        shape
          ..start = tail
          ..end = head.tip;
      } else {
        shape.end = head.tip;
      }
      if (head.linkId == null && _withinLinkWindow(head)) {
        linkArrowPieces(shape, head);
        if (canonicalArrowMold) _applyArrowMold(shape, head);
      }
      return true;
    }
    return false;
  }

  bool removeById(String id) {
    if (selectedShape?.id == id) {
      selectedShape = null;
      activeHandleIndex = null;
      isDraggingBody = false;
    }
    final before = shapes.length;
    // Removing one piece of a two-piece arrow removes both, so undo of
    // an arrow creation (recorded under the head id) leaves no orphan
    // shaft behind.
    EditableShape? target;
    for (final s in shapes) {
      if (s.id == id) { target = s; break; }
    }
    final link = target?.linkId;
    if (_isTableLink(link)) {
      // Removing the table rect removes its dividers with it;
      // removing one divider / lines-only table line removes only
      // that line. A lines-only table left with a single line is
      // no longer a table: its link is cleared below.
      if (target is EditableRect) {
        shapes.removeWhere((s) => s.linkId == link);
      } else {
        shapes.removeWhere((s) => s.id == id);
        _clearSoloLineTableLink(link);
      }
    } else {
      shapes.removeWhere(
          (s) => s.id == id || (link != null && s.linkId == link));
    }
    if (selectedShape != null && !shapes.contains(selectedShape)) {
      deselect();
    }
    if (_isolatedTableLineId != null &&
        !shapes.any((s) => s.id == _isolatedTableLineId)) {
      _isolatedTableLineId = null;
    }
    return shapes.length != before;
  }

  void replaceFromJson(Map<String, dynamic> json) {
    final updated = EditableShape.fromJson(json);
    if (updated == null) return;
    final idx = shapes.indexWhere((s) => s.id == updated.id);
    if (idx != -1) {
      shapes[idx] = updated;
      if (selectedShape?.id == updated.id) selectedShape = updated;
    } else {
      shapes.add(updated);
    }
  }

  /// A lines-only table reduced to one remaining line is just a
  /// plain line again: clear its dangling table link. (A rect
  /// left alone keeps its link, so the next divider reuses it.)
  void _clearSoloLineTableLink(String? link) {
    if (!_isLinesOnlyTableLink(link)) return;
    final lines = _tableLines(link!);
    if (lines.length == 1) lines.single.linkId = null;
  }

  /// If a table rect was erased, its dividers become plain lines
  /// again instead of keeping a dangling table link. Erasing
  /// lines of a lines-only table down to one clears that last
  /// line's link the same way.
  void _clearOrphanTableLinks(List<EditableShape> removed) {
    final tableLinks = <String>{
      for (final s in removed)
        if (_isTableLink(s.linkId)) s.linkId!,
    };
    for (final link in tableLinks) {
      final rectErased =
          removed.any((s) => s is EditableRect && s.linkId == link);
      if (rectErased) {
        for (final line in _tableLines(link)) {
          line.linkId = null;
        }
      } else {
        _clearSoloLineTableLink(link);
      }
    }
    // Also clear orphaned non-table (arrow) links so the surviving piece can
    // still relink or join tables instead of staying stuck with a dead linkId.
    final arrowLinks = <String>{
      for (final s in removed)
        if (s.linkId != null && !_isTableLink(s.linkId)) s.linkId!,
    };
    for (final link in arrowLinks) {
      for (final s in shapes) {
        if (s.linkId == link) {
          s.linkId = null;
        }
      }
    }
    if (_isolatedTableLineId != null &&
        !shapes.any((s) => s.id == _isolatedTableLineId)) {
      _isolatedTableLineId = null;
    }
  }

  /// Borra las formas tocadas por la goma en worldPos y devuelve las borradas (para Undo).
  List<EditableShape> eraseAt(Offset worldPos, double radius) {
    final removed = <EditableShape>[];
    for (int i = shapes.length - 1; i >= 0; i--) {
      final s = shapes[i];
      if (s.hitTestBody(worldPos, radius + s.strokeWidth * 0.5)) {
        removed.add(s);
        if (selectedShape?.id == s.id) {
          selectedShape = null;
          activeHandleIndex = null;
          isDraggingBody = false;
        }
        shapes.removeAt(i);
      }
    }
    _clearOrphanTableLinks(removed);
    return removed;
  }

  /// Borra las formas que cruza una lista de puntos (sirve para tachón / scribble-to-erase).
  List<EditableShape> eraseAlongPoints(List<Offset> pts, double tolerance) {
    final removed = <EditableShape>[];
    for (int i = shapes.length - 1; i >= 0; i--) {
      final s = shapes[i];
      bool hit = false;
      for (final p in pts) {
        if (s.hitTestBody(p, tolerance)) {
          hit = true;
          break;
        }
      }
      if (hit) {
        removed.add(s);
        if (selectedShape?.id == s.id) {
          selectedShape = null;
          activeHandleIndex = null;
          isDraggingBody = false;
        }
        shapes.removeAt(i);
      }
    }
    _clearOrphanTableLinks(removed);
    return removed;
  }

  /// Coverage ratio required to select a whole table via lasso or box select.
  static const kTableLassoCoverageThreshold = 0.80;

  static List<Offset> _tableMemberSamplePoints(EditableShape member) {
    if (member is EditableLine) {
      return [
        for (var i = 0; i <= 4; i++)
          Offset.lerp(member.start, member.end, i / 4.0)!,
      ];
    }
    if (member is EditableRect) {
      final h = member.handles;
      return [
        ...h,
        for (var i = 0; i < h.length; i++)
          Offset.lerp(h[i], h[(i + 1) % h.length], 0.5)!,
      ];
    }
    final pts = member.samplePerimeterPoints();
    return pts.isNotEmpty ? pts : member.handles;
  }

  /// Returns true when at least 80% of [members]' sampled geometry points
  /// (or at least 80% of its individual members) lie inside [containsPoint].
  static bool isTableGroupCovered(
    List<EditableShape> members,
    bool Function(Offset pt) containsPoint,
  ) {
    if (members.isEmpty) return false;
    var totalPts = 0;
    var insidePts = 0;
    var membersInside = 0;
    for (final m in members) {
      final pts = _tableMemberSamplePoints(m);
      if (pts.isEmpty) continue;
      var mInside = 0;
      for (final p in pts) {
        if (containsPoint(p)) mInside++;
      }
      totalPts += pts.length;
      insidePts += mInside;
      if (mInside / pts.length >= kTableLassoCoverageThreshold) {
        membersInside++;
      }
    }
    if (totalPts == 0) return false;
    return (insidePts / totalPts) >= kTableLassoCoverageThreshold ||
        (membersInside / members.length) >= kTableLassoCoverageThreshold;
  }

  List<EditableShape> findShapesInLasso(
    Path lassoPath, {
    List<Offset> lassoPolygon = const [],
    double hitTolerance = 6.0,
  }) {
    final lassoBounds = lassoPath.getBounds();
    final matched = <EditableShape>[];
    final tableGroups = <String, List<EditableShape>>{};
    for (final s in shapes) {
      if (_isTableLink(s.linkId)) {
        (tableGroups[s.linkId!] ??= <EditableShape>[]).add(s);
        continue;
      }
      if (!lassoBounds.overlaps(s.bounds.inflate(hitTolerance))) continue;
      final pts = s.samplePerimeterPoints();
      bool hit = false;
      for (final p in pts) {
        if (lassoPath.contains(p)) {
          hit = true;
          break;
        }
      }
      if (!hit && lassoPolygon.length >= 2) {
        for (final p in lassoPolygon) {
          if (s.hitTestBody(p, hitTolerance)) {
            hit = true;
            break;
          }
        }
      }
      if (hit) {
        matched.add(s);
      }
    }
    for (final members in tableGroups.values) {
      var groupTouchesBounds = false;
      for (final m in members) {
        if (lassoBounds.overlaps(m.bounds.inflate(hitTolerance))) {
          groupTouchesBounds = true;
          break;
        }
      }
      if (!groupTouchesBounds) continue;
      if (isTableGroupCovered(members, lassoPath.contains)) {
        matched.addAll(members);
      }
    }
    return matched;
  }

  /// Which handle (if any) live-adjusts while the pen is still down
  /// after Hold-to-Snap converted the stroke at [penEnd].
  ///
  /// A standalone chevron never live-adjusts: the pen ends on arm2
  /// (handle 2), so grabbing the tip (handle 1) would teleport it onto
  /// arm2 and collapse the '<' into a '7'. Any other shape only
  /// live-adjusts the handle actually under the pen (within
  /// `24.0 / scale`); in particular a shaft flipped by
  /// [snapNewShapeToNeighbors] live-adjusts its tail (handle 0), not
  /// the joint. No handle under the pen means no live adjust.
  static int? liveAdjustHandleIndex(
    EditableShape added,
    Offset penEnd,
    double scale,
  ) {
    if (added is EditableChevron && added.linkId == null) return null;
    // A table divider just snapped wall to wall: live-adjusting an
    // endpoint while the pen is still down would detach it.
    if (_isTableLink(added.linkId)) return null;
    // A delimiter's pen ends on the final tip (handle 2). Never grab
    // the mid handle here: with a small span it can be the closest
    // handle and live-adjusting it would collapse/flip the depth
    // while the pen is still down. Stretching the tip is safe.
    if (added is EditableDelimiter) {
      return (added.handles[2] - penEnd).distance <= 24.0 / scale ? 2 : null;
    }
    int? best;
    double bestDist = 24.0 / scale;
    final handles = added.handles;
    for (int i = 0; i < handles.length; i++) {
      final d = (handles[i] - penEnd).distance;
      if (d <= bestDist) {
        bestDist = d;
        best = i;
      }
    }
    return best;
  }

  void beginLiveAdjustAfterSnap(EditableShape shape, {int? handleIndex}) {
    selectedShape = shape;
    activeHandleIndex = handleIndex;
    isDraggingBody = false;
    lastDragPos = null;
    lastSnap = null;
    _clearHeldSnap();
    _beforeEditJson = null;
    _beforeGroupJson = null;
    _didModifyInDrag = false;
  }

  /// [drawingTool] = a pen-like tool is active: drawing wins over
  /// grabbing shapes. Only an explicit, precise touch on a handle of
  /// the already-selected shape grabs it; touching near (or on) any
  /// other shape just starts a new stroke. This stops the shaft of a
  /// new arrow from selecting/moving the head it is drawn next to.
  /// With the Select tool (or finger while finger-drawing is off)
  /// [drawingTool] is false and shapes grab as before.
  bool onPointerDown(
    Offset worldPos,
    double zoom,
    PointerDeviceKind kind, {
    bool drawingTool = false,
  }) {
    _clearHeldSnap();
    _beforeGroupJson = null;
    _lastBodySnapCorrection = Offset.zero;
    didToggleArrowLinkOnLastPointerDown = false;
    didDetachTableLineOnLastPointerDown = false;
    // Double-tap on the joint of a two-piece arrow toggles the
    // connection: linked pieces disconnect (the ONLY way to
    // disconnect; dragging a piece always keeps the connection) and
    // unlinked pieces reconnect. This runs before the drawingTool
    // branch so the toggling tap is claimed for finger and stylus
    // alike and never leaves an ink dot.
    final jointTol = 28.0 / zoom;
    EditableShape? linkedPiece;
    for (final s in shapes) {
      if (s.linkId == null || _isTableLink(s.linkId)) continue;
      final joint = jointOf(s);
      if (joint == null || (worldPos - joint).distance > jointTol) continue;
      linkedPiece = s;
      break;
    }
    // No linked joint under the tap: maybe a disconnected shaft +
    // '<' pair whose tip is under the tap and whose shaft endpoint
    // is within 32.0 / zoom of that tip. No 5 s window and
    // createdAt == null is fine (explicit gesture, not auto-link).
    final relinkPair = linkedPiece == null
        ? findRelinkableArrowPieces(
            shapes,
            worldPos,
            jointTol: jointTol,
            shaftTol: 32.0 / zoom,
          )
        : null;
    if (linkedPiece != null || relinkPair != null) {
      final now = DateTime.now();
      final isDoubleTap = _lastJointTapAt != null &&
          now.difference(_lastJointTapAt!) <=
              const Duration(milliseconds: 450) &&
          _lastJointTapPos != null &&
          (worldPos - _lastJointTapPos!).distance <= jointTol;
      _lastJointTapAt = now;
      _lastJointTapPos = worldPos;
      if (isDoubleTap) {
        _lastJointTapAt = null;
        _lastJointTapPos = null;
        if (linkedPiece != null) {
          final partner = partnerOf(linkedPiece);
          // Select the '<' head (not whichever piece came first in
          // the list): the tail handle disappears and the head's 3
          // handles show, confirming the release visually, and the
          // head is ready to drag away on its own. Snapshot BOTH
          // pieces so Undo restores the shaft link & retraction too.
          final head = linkedPiece is EditableChevron
              ? linkedPiece
              : (partner is EditableChevron ? partner : linkedPiece);
          _beforeEditJson = head.toJson();
          _beforeGroupJson = {
            linkedPiece.id: linkedPiece.toJson(),
            if (partner != null) partner.id: partner.toJson(),
          };
          unlinkArrowPieces(linkedPiece, zoom: zoom);
          selectedShape = head;
        } else {
          final (shaft, head) = relinkPair!;
          _beforeEditJson = head.toJson();
          _beforeGroupJson = {
            shaft.id: shaft.toJson(),
            head.id: head.toJson(),
          };
          // Keeps the natural '<' exactly as drawn (no mold).
          applyRelinkArrowPieces(shaft, head);
          selectedShape = head;
        }
        activeHandleIndex = null;
        isDraggingBody = false;
        lastSnap = null;
        _didModifyInDrag = true;
        didToggleArrowLinkOnLastPointerDown = true;
        return true;
      }
      // First tap of a possible double-tap, stylus + drawing tool,
      // one of the pieces selected, in the annulus between the
      // precise handle grab (18.0 / zoom, handled below) and the
      // joint radius: claim it so it cannot start an ink dot.
      // Without a selected piece this does not apply, so drawing a
      // shaft starting at the head tip still works as before.
      if (drawingTool && selectedShape != null) {
        final pieces = <EditableShape?>[
          if (linkedPiece != null) ...[
            linkedPiece,
            partnerOf(linkedPiece),
          ] else ...[
            relinkPair!.$1,
            relinkPair.$2,
          ],
        ];
        if (pieces.contains(selectedShape)) {
          final explicitTol = 18.0 / zoom;
          final wouldGrabHandle = pieces.whereType<EditableShape>().any(
                (p) =>
                    p.handles.any(
                      (h) => (worldPos - h).distance <= explicitTol,
                    ) ||
                    (p is EditableLine &&
                        p.hitTestBody(worldPos, explicitTol)),
              );
          if (!wouldGrabHandle) {
            if (relinkPair != null) selectedShape = relinkPair.$2;
            activeHandleIndex = null;
            isDraggingBody = false;
            lastSnap = null;
            _beforeEditJson = null;
            _didModifyInDrag = false;
            return true;
          }
        }
      }
    }
    // Two-level table selection. First tap on any table piece
    // selects the whole table; a second simple tap on one stick
    // isolates it (dragging it then detaches it). Filled buttons
    // and hollow endpoints of the selected table win over body
    // taps. Drawing tools keep drawing: only precise handles of
    // the already-selected shape grab in that mode (below).
    final isStylus = kind == PointerDeviceKind.stylus ||
        kind == PointerDeviceKind.invertedStylus;
    if (!drawingTool && !isStylus) {
      _lastZoom = zoom;
      final tableTol = 28.0 / zoom;
      final selGroup = _selectedTableGroup;
      final selLink = selGroup.isEmpty ? null : selGroup.first.linkId;
      EditableLine? buttonLine;
      var bestButtonDist = 28.0 / zoom;
      for (final g in selGroup) {
        if (g is! EditableLine) continue;
        if (_isolatedTableLineId != null &&
            g.id != _isolatedTableLineId) {
          continue;
        }
        final d =
            (worldPos - tableLineButtonCenter(g, zoom: zoom)).distance;
        if (d <= bestButtonDist) {
          bestButtonDist = d;
          buttonLine = g;
        }
      }
      if (buttonLine != null) {
        selectedShape = buttonLine;
        activeHandleIndex = null;
        isDraggingBody = true;
        _draggingTableLineButton = true;
        _buttonDragIsolated = _isolatedTableLineId == buttonLine.id;
        lastDragPos = worldPos;
        lastSnap = null;
        _beforeEditJson = buttonLine.toJson();
        _beforeGroupJson = {
          for (final g in selGroup) g.id: g.toJson(),
        };
        _buttonFollowers.clear();
        if (!_buttonDragIsolated) {
          // Perpendicular endpoints resting on this line follow it.
          for (final g in selGroup) {
            if (g is! EditableLine || g.id == buttonLine.id) continue;
            if (_nearAxisHorizontal(g) ==
                _nearAxisHorizontal(buttonLine)) {
              continue;
            }
            for (var i = 0; i < 2; i++) {
              final pt = i == 0 ? g.start : g.end;
              if (ShapeRecognizer.distPointToSegment(
                      pt, buttonLine.start, buttonLine.end) <=
                  2.5) {
                _buttonFollowers.add((g, i));
              }
            }
          }
        }
        _didModifyInDrag = false;
        repaint.notify();
        return true;
      }
      // Hollow handles of the selected table: strictly aligned with
      // tableHollowHandles() (4 outer sides on rect tables; outer lateral ends
      // deduplicated on lines-only tables; both ends on Level 2 isolated line).
      if (selGroup.isNotEmpty) {
        (EditableShape, int)? bestEnd;
        var bestEndDist = 34.0 / zoom;
        for (final h in tableHollowHandles()) {
          final d = (worldPos - h.position).distance;
          if (d <= bestEndDist) {
            bestEndDist = d;
            bestEnd = (h.shape, h.handleIndex);
          }
        }
        if (bestEnd != null) {
          final (grabbed, index) = bestEnd;
          selectedShape = grabbed;
          activeHandleIndex = index;
          isDraggingBody = false;
          lastSnap = null;
          _beforeEditJson = grabbed.toJson();
          _beforeGroupJson = {
            for (final g in selGroup) g.id: g.toJson(),
          };
          _didModifyInDrag = false;
          repaint.notify();
          return true;
        }
      }
      // Body tap on a table piece.
      EditableShape? piece;
      var bestPieceDist = double.infinity;
      for (final g in shapes) {
        if (!_isTableLink(g.linkId)) continue;
        if (!g.hitTestBody(worldPos, tableTol)) continue;
        final d = g is EditableLine
            ? ShapeRecognizer.distPointToSegment(worldPos, g.start, g.end)
            : tableTol;
        if (d < bestPieceDist) {
          bestPieceDist = d;
          piece = g;
        }
      }
      if (piece != null) {
        final sameTable = selLink != null && piece.linkId == selLink;
        if (sameTable && piece is EditableLine) {
          // Second tap on a stick: only PENDING isolation. It
          // activates on pointer-up if this was a simple tap;
          // dragging now must move the whole table (level 1) or
          // keep the previous isolation, never rip this stick out
          // by accident.
          _pendingIsolateLineId = piece.id;
        } else {
          _isolatedTableLineId = null;
          _pendingIsolateLineId = null;
        }
        selectedShape = piece;
        activeHandleIndex = null;
        isDraggingBody = true;
        lastDragPos = worldPos;
        lastSnap = null;
        _beforeEditJson = piece.toJson();
        _beforeGroupJson = {
          for (final g in shapes)
            if (g.linkId == piece.linkId) g.id: g.toJson(),
        };
        _didModifyInDrag = false;
        repaint.notify();
        return true;
      }
    }
    if (drawingTool) {
      final sel = selectedShape;
      if (sel != null) {
        final explicitTol = 18.0 / zoom;
        // Nearest handle wins across BOTH pieces (same grab radius as
        // before; only the choice among overlapping handles changes).
        final partner = partnerOf(sel);
        final candidates = <(EditableShape, int, Offset)>[
          for (int i = 0; i < sel.handles.length; i++)
            (sel, i, sel.handles[i]),
          if (sel is EditableChevron && partner is EditableLine)
            (partner, 0, partner.start),
          if (sel is EditableLine && partner is EditableChevron)
            for (int i = 0; i < partner.handles.length; i++)
              if (i != 1) (partner, i, partner.handles[i]),
        ];
        final nearest = nearestHandleIndex(
          [for (final c in candidates) c.$3],
          worldPos,
          explicitTol,
        );
        if (nearest != null) {
          final (shape, index, _) = candidates[nearest];
          selectedShape = shape;
          activeHandleIndex = index;
          isDraggingBody = false;
          lastSnap = null;
          _beforeEditJson = shape.toJson();
          _didModifyInDrag = false;
          return true;
        }
        if (partner != null) {
          final shaft = sel is EditableLine
              ? sel
              : (partner is EditableLine ? partner : null);
          if (shaft != null && shaft.hitTestBody(worldPos, explicitTol)) {
            activeHandleIndex = null;
            isDraggingBody = true;
            lastDragPos = worldPos;
            lastSnap = null;
            _beforeEditJson = sel.toJson();
            _didModifyInDrag = false;
            return true;
          }
        }
      }
      // Draw, don't grab: clear the selection so handles vanish and
      // the new stroke starts cleanly next to existing shapes.
      selectedShape = null;
      _isolatedTableLineId = null;
      _clearSnapPreview();
      activeHandleIndex = null;
      isDraggingBody = false;
      lastSnap = null;
      return false;
    }
    // Generous handle grab radius (screen px) for finger AND stylus:
    // previously the stylus cleared the selection and could never grab
    // a handle, so side/wing handles felt like they did not exist.
    final handleTol = 34.0 / zoom;
    final bodyTol = 24.0 / zoom;
    if (isStylus) {
      // Stylus grabs handles only (drawing over a shape body still
      // writes). Check selected shape first, then any shape's handles.
      final ordered = <EditableShape>[
        ?selectedShape,
        ...shapes.reversed.where((s) => s != selectedShape),
      ];
      final seenTableLinks = <String>{};
      final candidates = <(EditableShape, int, Offset)>[];
      for (final s in ordered) {
        if (_isTableLink(s.linkId)) {
          if (!seenTableLinks.add(s.linkId!)) continue;
          final group = [
            for (final g in shapes)
              if (g.linkId == s.linkId) g,
          ];
          for (final h in tableHollowHandles(group: group)) {
            candidates.add((h.shape, h.handleIndex, h.position));
          }
        } else {
          for (int i = 0; i < s.handles.length; i++) {
            candidates.add((s, i, s.handles[i]));
          }
        }
      }
      final nearest = nearestHandleIndex(
        [for (final c in candidates) c.$3],
        worldPos,
        handleTol,
      );
      if (nearest != null) {
        final (shape, index, _) = candidates[nearest];
        selectedShape = shape;
        activeHandleIndex = index;
        isDraggingBody = false;
        lastSnap = null;
        _beforeEditJson = shape.toJson();
        _didModifyInDrag = false;
        return true;
      }
      selectedShape = null;
      _isolatedTableLineId = null;
      _clearSnapPreview();
      activeHandleIndex = null;
      isDraggingBody = false;
      lastSnap = null;
      return false;
    }
    lastSnap = null;
    _beforeEditJson = null;
    _didModifyInDrag = false;

    if (selectedShape != null) {
      // Include the linked partner's extra painted handles (tail /
      // wings) and pick the nearest, same 34/zoom grab radius.
      final sel = selectedShape!;
      final partner = partnerOf(sel);
      final candidates = <(EditableShape, int, Offset)>[
        for (int i = 0; i < sel.handles.length; i++)
          (sel, i, sel.handles[i]),
        if (sel is EditableChevron && partner is EditableLine)
          (partner, 0, partner.start),
        if (sel is EditableLine && partner is EditableChevron)
          for (int i = 0; i < partner.handles.length; i++)
            if (i != 1) (partner, i, partner.handles[i]),
      ];
      final nearest = nearestHandleIndex(
        [for (final c in candidates) c.$3],
        worldPos,
        handleTol,
      );
      if (nearest != null) {
        final (shape, index, _) = candidates[nearest];
        selectedShape = shape;
        activeHandleIndex = index;
        isDraggingBody = false;
        _beforeEditJson = shape.toJson();
        return true;
      }
    }

    for (int i = shapes.length - 1; i >= 0; i--) {
      if (shapes[i].hitTestBody(worldPos, bodyTol)) {
        if (!_isTableLink(shapes[i].linkId)) _isolatedTableLineId = null;
        selectedShape = shapes[i];
        activeHandleIndex = null;
        isDraggingBody = true;
        lastDragPos = worldPos;
        _beforeEditJson = selectedShape!.toJson();
        return true;
      }
    }

    selectedShape = null;
    _isolatedTableLineId = null;
    _clearSnapPreview();
    activeHandleIndex = null;
    isDraggingBody = false;
    return false;
  }

  bool onPointerMove(Offset worldPos, double zoom) {
    _lastZoom = zoom;
    final shape = selectedShape;
    if (shape == null) return false;
    // Snapshot full linked group (table block OR 2-piece arrow partner)
    // before the first modification of this drag, so Undo/Redo restores
    // every mutated piece atomically via extraEdits.
    if (_beforeGroupJson == null) {
      final group = dragGroupOf(shape);
      if (group.length > 1) {
        _beforeGroupJson = {
          for (final g in group) g.id: g.toJson(),
        };
      }
    }

    if (activeHandleIndex != null) {
      Offset? anchor;
      if (shape is EditableLine) {
        anchor = activeHandleIndex == 0 ? shape.end : shape.start;
      } else if (shape is EditableDelimiter && activeHandleIndex != 1) {
        anchor = activeHandleIndex == 0 ? shape.end : shape.start;
      }
      final isLinesOnlyTableMember = shape is EditableLine &&
          shape.id != _isolatedTableLineId &&
          _isLinesOnlyTableLink(shape.linkId);
      final snap = ((shape is EditableLine &&
                  !shape.isArrow &&
                  shape.linkId == null) ||
              isLinesOnlyTableMember)
          ? SnapResult(worldPos, SnapKind.none)
          : findSnapPoint(
              rawPos: worldPos,
              excludeId: shape.id,
              zoom: zoom,
              angleAnchor: anchor,
              snapKey: '${shape.id}:handle:$activeHandleIndex',
            );
      // A4 hard wall: the dragged handle itself stops at the page
      // edge (snap target included); the partner push-in below keeps
      // the rest of a linked arrow / mirrored wing inside too.
      final wall = pageBounds;
      var target =
          wall == null ? snap.point : clampPointToPage(snap.point, wall);
      // Divider handle drag: the endpoint stays glued to its wall
      // and slides along it; the row/column stays wall to wall.
      final dividerRect = shape is EditableLine &&
              shape.id != _isolatedTableLineId
          ? _tableRectOf(shape)
          : null;
      final dividerHorizontal = shape is EditableLine &&
          (shape.end.dy - shape.start.dy).abs() <=
              (shape.end.dx - shape.start.dx).abs();
      if (dividerRect != null && shape is EditableLine) {
        final r = dividerRect.rect;
        final dragged = activeHandleIndex == 0 ? shape.start : shape.end;
        if (dividerHorizontal) {
          final lo = r.top + 2;
          final hi = r.bottom - 2;
          final clampedY = lo < hi
              ? target.dy.clamp(lo, hi).toDouble()
              : (r.top + r.bottom) * 0.5;
          target = Offset(dragged.dx, clampedY);
        } else {
          final lo = r.left + 2;
          final hi = r.right - 2;
          final clampedX = lo < hi
              ? target.dx.clamp(lo, hi).toDouble()
              : (r.left + r.right) * 0.5;
          target = Offset(clampedX, dragged.dy);
        }
      }
      // Lines-only table handle: the endpoint only lengthens /
      // shortens its line along its own axis, never tilts it and
      // never flips it past the other endpoint. Snap cleanly onto
      // perpendicular rails, matching parallel endpoints, or table
      // midpoint so table lines never end up floating short.
      var axisConstrained = false;
      var snappedTableEndpoint = false;
      if (shape is EditableLine &&
          shape.id != _isolatedTableLineId &&
          dividerRect == null &&
          _isLinesOnlyTableLink(shape.linkId)) {
        final horizontal = (shape.end.dy - shape.start.dy).abs() <=
            (shape.end.dx - shape.start.dx).abs();
        final dragged =
            activeHandleIndex == 0 ? shape.start : shape.end;
        final other = activeHandleIndex == 0 ? shape.end : shape.start;
        final minLength =
            math.min(8.0, (dragged - other).distance);
        final safeZoom = zoom.isFinite && zoom > 0 ? zoom : 1.0;
        final snapTol = math.max(26.0 / safeZoom, 14.0);
        final midTol = math.max(16.0 / safeZoom, 10.0);
        final lineCross = horizontal ? other.dy : other.dx;

        final perpCoords = <double>[];
        final parallelEnds = <double>[];
        for (final s in shapes) {
          if (s is! EditableLine ||
              s.id == shape.id ||
              s.linkId != shape.linkId) {
            continue;
          }
          final sh = _nearAxisHorizontal(s);
          if (sh == !horizontal) {
            final spanLo = math.min(
              horizontal ? s.start.dy : s.start.dx,
              horizontal ? s.end.dy : s.end.dx,
            );
            final spanHi = math.max(
              horizontal ? s.start.dy : s.start.dx,
              horizontal ? s.end.dy : s.end.dx,
            );
            if (lineCross >= spanLo - snapTol * 1.5 &&
                lineCross <= spanHi + snapTol * 1.5) {
              perpCoords.add(_crossOf(s, !horizontal));
            }
          } else if (sh == horizontal) {
            parallelEnds.add(
              horizontal
                  ? math.min(s.start.dx, s.end.dx)
                  : math.min(s.start.dy, s.end.dy),
            );
            parallelEnds.add(
              horizontal
                  ? math.max(s.start.dx, s.end.dx)
                  : math.max(s.start.dy, s.end.dy),
            );
          }
        }

        double snapAxisCoord(double raw) {
          double? best;
          var bestDist = snapTol;
          for (final p in perpCoords) {
            final d = (raw - p).abs();
            if (d <= bestDist) {
              bestDist = d;
              best = p;
            }
          }
          for (final pe in parallelEnds) {
            final d = (raw - pe).abs();
            if (d < bestDist) {
              bestDist = d;
              best = pe;
            }
          }
          if (best != null) {
            snappedTableEndpoint = true;
            return best;
          }
          if (perpCoords.length >= 2) {
            perpCoords.sort();
            final mid = (perpCoords.first + perpCoords.last) * 0.5;
            if ((raw - mid).abs() <= midTol) {
              snappedTableEndpoint = true;
              return mid;
            }
          }
          return raw;
        }

        if (horizontal) {
          var x = snapAxisCoord(target.dx);
          if (dragged.dx > other.dx) {
            x = math.max(x, other.dx + minLength);
          } else if (dragged.dx < other.dx) {
            x = math.min(x, other.dx - minLength);
          }
          target = Offset(x, other.dy);
        } else {
          var y = snapAxisCoord(target.dy);
          if (dragged.dy > other.dy) {
            y = math.max(y, other.dy + minLength);
          } else if (dragged.dy < other.dy) {
            y = math.min(y, other.dy - minLength);
          }
          target = Offset(other.dx, y);
        }
        axisConstrained = true;
      }
      lastSnap = snappedTableEndpoint
          ? SnapResult(target, SnapKind.edge)
          : ((wall == null && !axisConstrained) || target == snap.point
                ? snap
                : SnapResult(target, SnapKind.none));
      final partner = partnerOf(shape);
      final jointBefore = jointOf(shape);
      final shaftBefore = shape is EditableLine
          ? shape
          : (partner is EditableLine ? partner : null);
      final headBefore = shape is EditableChevron
          ? shape
          : (partner is EditableChevron ? partner : null);
      double? oldShaftAngle;
      Offset? v1Before;
      Offset? v2Before;
      if (shaftBefore != null && headBefore != null) {
        final vec = shaftBefore.end - shaftBefore.start;
        if (vec.distance > 1e-6) {
          oldShaftAngle = math.atan2(vec.dy, vec.dx);
        }
        v1Before = headBefore.arm1 - headBefore.tip;
        v2Before = headBefore.arm2 - headBefore.tip;
      }
      Offset rotVec(Offset v, double a) {
        final c = math.cos(a);
        final s = math.sin(a);
        return Offset(v.dx * c - v.dy * s, v.dx * s + v.dy * c);
      }

      _lastJointTapAt = null;
      _lastJointTapPos = null;
      final oldTableRect =
          shape is EditableRect && _isTableLink(shape.linkId)
              ? shape.rect
              : null;
      // Prevent axis-aligned rect-table side/corner drags from collapsing or
      // inverting past interior dividers (keep >= 14 px per row/column band).
      if (oldTableRect != null &&
          shape is EditableRect &&
          shape.rotation == 0 &&
          activeHandleIndex != null) {
        const minBandGap = 14.0;
        var hDividers = 0;
        var vDividers = 0;
        for (final l in _tableLines(shape.linkId!)) {
          final isH = _nearAxisHorizontal(l);
          if (isH == true) {
            hDividers++;
          } else if (isH == false) {
            vDividers++;
          }
        }
        final minW = math.min(
          oldTableRect.width,
          math.max(24.0, (vDividers + 1) * minBandGap),
        );
        final minH = math.min(
          oldTableRect.height,
          math.max(24.0, (hDividers + 1) * minBandGap),
        );
        if (activeHandleIndex! >= 4 && activeHandleIndex! <= 7) {
          target = switch (activeHandleIndex!) {
            4 => Offset(
                target.dx,
                math.min(target.dy, oldTableRect.bottom - minH),
              ),
            5 => Offset(
                math.max(target.dx, oldTableRect.left + minW),
                target.dy,
              ),
            6 => Offset(
                target.dx,
                math.max(target.dy, oldTableRect.top + minH),
              ),
            _ => Offset(
                math.min(target.dx, oldTableRect.right - minW),
                target.dy,
              ),
          };
        } else {
          final corners = [
            oldTableRect.topLeft,
            oldTableRect.topRight,
            oldTableRect.bottomRight,
            oldTableRect.bottomLeft,
          ];
          final opp = corners[(activeHandleIndex! + 2) % 4];
          final dragIsLeft = activeHandleIndex == 0 || activeHandleIndex == 3;
          final dragIsTop = activeHandleIndex == 0 || activeHandleIndex == 1;
          final clampedX = dragIsLeft
              ? math.min(target.dx, opp.dx - minW)
              : math.max(target.dx, opp.dx + minW);
          final clampedY = dragIsTop
              ? math.min(target.dy, opp.dy - minH)
              : math.max(target.dy, opp.dy + minH);
          target = Offset(clampedX, clampedY);
        }
      }
      shape.moveHandle(activeHandleIndex!, target, mirrorHandles: mirrorHandles);
      if (oldTableRect != null && shape is EditableRect) {
        _relayoutTableLines(shape, oldTableRect);
      }
      if (dividerRect != null && shape is EditableLine) {
        // Other endpoint follows on the perpendicular axis so the
        // divider never tilts or detaches from the opposite wall.
        if (dividerHorizontal) {
          if (activeHandleIndex == 0) {
            shape.end = Offset(shape.end.dx, shape.start.dy);
          } else {
            shape.start = Offset(shape.start.dx, shape.end.dy);
          }
        } else {
          if (activeHandleIndex == 0) {
            shape.end = Offset(shape.start.dx, shape.end.dy);
          } else {
            shape.start = Offset(shape.end.dx, shape.start.dy);
          }
        }
      }
      // Two-piece arrow behaviors:
      // 1) Tip/joint drag (head handle 1 or shaft handle 1): compass around
      //    fixed shaft.start, rotating both wings cleanly by dAngle.
      // 2) Tail drag (shaft handle 0): keep head.tip fixed and rotate both
      //    wings around head.tip by shaft dAngle.
      // 3) Wing drag with mirrorHandles ON: reflect opposite wing across shaft axis.
      if (shaftBefore != null && headBefore != null) {
        if (activeHandleIndex == 1 && jointBefore != null) {
          final jointAfter = target;
          shaftBefore.end = jointAfter;
          headBefore.tip = jointAfter;
          final newVec = jointAfter - shaftBefore.start;
          if (oldShaftAngle != null &&
              newVec.distance > 1e-6 &&
              v1Before != null &&
              v2Before != null) {
            final newAngle = math.atan2(newVec.dy, newVec.dx);
            final dAngle = newAngle - oldShaftAngle;
            headBefore.arm1 = jointAfter + rotVec(v1Before, dAngle);
            headBefore.arm2 = jointAfter + rotVec(v2Before, dAngle);
          } else if (v1Before != null && v2Before != null) {
            headBefore.arm1 = jointAfter + v1Before;
            headBefore.arm2 = jointAfter + v2Before;
          }
        } else if (shape is EditableLine && activeHandleIndex == 0) {
          final newVec = shaftBefore.end - shaftBefore.start;
          if (oldShaftAngle != null &&
              newVec.distance > 1e-6 &&
              v1Before != null &&
              v2Before != null) {
            final newAngle = math.atan2(newVec.dy, newVec.dx);
            final dAngle = newAngle - oldShaftAngle;
            headBefore.arm1 = headBefore.tip + rotVec(v1Before, dAngle);
            headBefore.arm2 = headBefore.tip + rotVec(v2Before, dAngle);
          }
        } else if (shape is EditableChevron &&
            mirrorHandles &&
            (activeHandleIndex == 0 || activeHandleIndex == 2)) {
          final axis = shaftBefore.end - shaftBefore.start;
          final axisLen = axis.distance;
          if (axisLen > 1e-6) {
            final u = axis / axisLen;
            final w =
                (activeHandleIndex == 0 ? shape.arm1 : shape.arm2) - shape.tip;
            final proj = w.dx * u.dx + w.dy * u.dy;
            final mirrored = u * (2.0 * proj) - w;
            if (activeHandleIndex == 0) {
              shape.arm2 = shape.tip + mirrored;
            } else {
              shape.arm1 = shape.tip + mirrored;
            }
          }
        }
      }
      if (wall != null) {
        // Resulting-position wall: rotating wings / mirrored handles
        // can push the partner (or this shape's bulge) past an edge
        // even with the dragged point clamped. Push the whole piece
        // pair back in as one, so the joint never splits.
        var combined = shape.bounds;
        final p = partnerOf(shape);
        if (p != null) combined = combined.expandToInclude(p.bounds);
        for (final g in _tableGroupOf(shape)) {
          combined = combined.expandToInclude(g.bounds);
        }
        final push = pushInDeltaToPage(combined, wall);
        if (push != Offset.zero) {
          for (final g in _tableGroupOf(shape)) {
            g.translate(push);
          }
          p?.translate(push);
        }
      }
      if (shape is EditableLine && !shape.isArrow) {
        _updateSnapPreview(shape, activeHandleIndex!, zoom);
      } else {
        _clearSnapPreview();
      }
      _didModifyInDrag = true;
      // Notify only now, after shaft + head (compass/tail/wing) are both
      // updated for this frame: listeners never see a split joint, and the
      // shapes layer repaints without touching the dry ink.
      repaint.notify();
      return true;
    }

    if (isDraggingBody && lastDragPos != null) {
      final delta = worldPos - lastDragPos!;
      if (delta.distance > 0.1) _didModifyInDrag = true;
      // A real drag is not a tap: it must not count toward a
      // double-tap that would relink the pieces just separated.
      if (delta.distance > 4.0 / zoom) {
        _lastJointTapAt = null;
        _lastJointTapPos = null;
      }
      // Undo last frame's snap correction first so the candidate
      // accumulates real distance from the snap target (see
      // _lastBodySnapCorrection): otherwise a disconnected head
      // stays glued to the shaft end frame after frame.
      var rawDelta = delta - _lastBodySnapCorrection;
      final wall = pageBounds;
      // Table body drag: the rect moves its whole group and any
      // line of a lines-only table moves its whole block (both
      // clamped as one against the A4 walls below); a divider
      // slides only on its perpendicular axis, clamped inside the
      // rect, staying glued wall to wall.
      // Filled-button drag: move only this line inside the table
      // (cross-axis), followers keep their resting endpoint pegged.
      // Isolated button/body drag: detach and move freely alone.
      if (_draggingTableLineButton && shape is EditableLine) {
        if (_buttonDragIsolated) {
          if (delta.distance > 0.1 && _isTableLink(shape.linkId)) {
            final oldLink = shape.linkId;
            shape.linkId = null;
            _clearSoloLineTableLink(oldLink);
            didDetachTableLineOnLastPointerDown = true;
          }
          var d = rawDelta;
          if (wall != null) {
            d = clampDeltaToPage(shape.bounds, d, wall);
          }
          shape.translate(d);
          lastDragPos = worldPos;
          _lastBodySnapCorrection = Offset.zero;
          lastSnap = null;
          repaint.notify();
          return true;
        }
        final horizontal = _nearAxisHorizontal(shape) ?? true;
        var cross = horizontal ? rawDelta.dy : rawDelta.dx;
        final rect = _tableRectOf(shape);
        if (rect != null) {
          final r = rect.rect;
          final cur = horizontal ? shape.start.dy : shape.start.dx;
          final lo = (horizontal ? r.top : r.left) + 2;
          final hi = (horizontal ? r.bottom : r.right) - 2;
          final next = lo < hi
              ? (cur + cross).clamp(lo, hi).toDouble()
              : (lo + hi) * 0.5;
          cross = next - cur;
        } else if (_isTableLink(shape.linkId)) {
          // Lines-only table: clamp cross-axis so:
          // 1) An interior line cannot escape perpendicular rails not in
          //    _buttonFollowers.
          // 2) A dragged border with _buttonFollowers cannot cross past any
          //    interior parallel line (or collapse/invert its follower rails),
          //    preserving at least 14 px spacing so no interior row/column is
          //    ever left stranded outside the table.
          const minParallelGap = 14.0;
          final cur = horizontal ? shape.start.dy : shape.start.dx;
          var lo = -double.infinity;
          var hi = double.infinity;
          final followerIds = {
            for (final (f, _) in _buttonFollowers) f.id,
          };
          var nonFollowerLo = double.infinity;
          var nonFollowerHi = -double.infinity;
          var perpCount = 0;
          for (final s in shapes) {
            if (s is! EditableLine ||
                s.id == shape.id ||
                s.linkId != shape.linkId) {
              continue;
            }
            final sh = _nearAxisHorizontal(s);
            if (sh == !horizontal && !followerIds.contains(s.id)) {
              perpCount++;
              final a = horizontal ? s.start.dy : s.start.dx;
              final b = horizontal ? s.end.dy : s.end.dx;
              nonFollowerLo = math.min(nonFollowerLo, math.min(a, b));
              nonFollowerHi = math.max(nonFollowerHi, math.max(a, b));
            }
          }
          if (perpCount >= 1 && nonFollowerLo < nonFollowerHi) {
            lo = math.max(lo, nonFollowerLo);
            hi = math.min(hi, nonFollowerHi);
          }
          if (_buttonFollowers.isNotEmpty) {
            for (final (f, idx) in _buttonFollowers) {
              final fixedCross = horizontal
                  ? (idx == 0 ? f.end.dy : f.start.dy)
                  : (idx == 0 ? f.end.dx : f.start.dx);
              if (cur < fixedCross) {
                hi = math.min(hi, fixedCross - minParallelGap);
              } else if (cur > fixedCross) {
                lo = math.max(lo, fixedCross + minParallelGap);
              }
            }
            for (final s in shapes) {
              if (s is! EditableLine ||
                  s.id == shape.id ||
                  s.linkId != shape.linkId) {
                continue;
              }
              if (_nearAxisHorizontal(s) != horizontal) continue;
              final pCross = _crossOf(s, horizontal);
              if (pCross > cur) {
                hi = math.min(hi, pCross - minParallelGap);
              } else if (pCross < cur) {
                lo = math.max(lo, pCross + minParallelGap);
              }
            }
          }
          if (lo.isFinite || hi.isFinite) {
            final safeLo = lo.isFinite ? lo : -double.infinity;
            final safeHi = hi.isFinite ? hi : double.infinity;
            final next = safeLo <= safeHi
                ? (cur + cross).clamp(safeLo, safeHi).toDouble()
                : cur;
            cross = next - cur;
          }
        }
        var d = horizontal ? Offset(0, cross) : Offset(cross, 0);
        if (wall != null) {
          var combined = shape.bounds;
          for (final (f, _) in _buttonFollowers) {
            combined = combined.expandToInclude(f.bounds);
          }
          d = clampDeltaToPage(combined, d, wall);
        }
        shape.translate(d);
        for (final (f, idx) in _buttonFollowers) {
          // Peg the resting endpoint's cross coordinate to the
          // moved line; its other coordinate/rest never moves.
          if (horizontal) {
            if (idx == 0) {
              f.start = Offset(f.start.dx, shape.start.dy);
            } else {
              f.end = Offset(f.end.dx, shape.start.dy);
            }
          } else {
            if (idx == 0) {
              f.start = Offset(shape.start.dx, f.start.dy);
            } else {
              f.end = Offset(shape.start.dx, f.end.dy);
            }
          }
        }
        lastDragPos = worldPos;
        _lastBodySnapCorrection = Offset.zero;
        lastSnap = null;
        repaint.notify();
        return true;
      }
      if (shape.id == _isolatedTableLineId &&
          shape is EditableLine &&
          delta.distance > 0.1 &&
          _isTableLink(shape.linkId)) {
        final oldLink = shape.linkId;
        shape.linkId = null;
        _clearSoloLineTableLink(oldLink);
        didDetachTableLineOnLastPointerDown = true;
      }
      final tableGroup = _tableGroupOf(shape);
      final dividerRect =
          shape is EditableLine ? _tableRectOf(shape) : null;
      if (wall != null) {
        // Combined bounds of the pair/group: whichever piece hits
        // the wall stops that axis, the other axis keeps sliding.
        var combined = shape.bounds;
        final p = partnerOf(shape);
        if (p != null) combined = combined.expandToInclude(p.bounds);
        for (final g in tableGroup) {
          combined = combined.expandToInclude(g.bounds);
        }
        rawDelta = clampDeltaToPage(combined, rawDelta, wall);
      }
      for (final g in tableGroup) {
        g.translate(rawDelta);
      }
      // Moving one piece of a two-piece arrow moves the other with it.
      partnerOf(shape)?.translate(rawDelta);
      lastDragPos = worldPos;

      // Magnetic vertex snap for the body: evaluate the candidate points
      // (line start/end, chevron tip) and apply the SMALLEST correction,
      // to both pieces, before notifying. The linked partner is excluded
      // inside findSnapPoint, so the joint never snaps onto itself.
      final candidatePts = dividerRect != null || tableGroup.length > 1
          ? const <(String, Offset)>[]
          : switch (shape) {
              EditableLine(:final start, :final end) => [
                ('start', start),
                ('end', end),
              ],
              EditableChevron(:final tip) => [('tip', tip)],
              EditableDelimiter(
                :final start,
                :final end,
                :final midHandle
              ) =>
                [
                  ('start', start),
                  ('mid', midHandle),
                  ('end', end),
                ],
              _ => const <(String, Offset)>[],
            };
      SnapResult? bestSnap;
      Offset? bestCorrection;
      for (final (name, pt) in candidatePts) {
        final snap = findSnapPoint(
          rawPos: pt,
          excludeId: shape.id,
          zoom: zoom,
          allowEdgeSnap: false,
          snapKey: '${shape.id}:body:$name',
        );
        if (snap.kind != SnapKind.vertex) continue;
        final correction = snap.point - pt;
        if (bestCorrection == null ||
            correction.distanceSquared < bestCorrection.distanceSquared) {
          bestSnap = snap;
          bestCorrection = correction;
        }
      }
      var appliedCorrection = bestCorrection;
      if (bestSnap != null && appliedCorrection != null) {
        if (wall != null) {
          // Whole block, not just the grabbed line: the magnetic
          // correction must not push another table line (or the
          // rect's dividers) through the A4 wall.
          var combined = shape.bounds;
          final p = partnerOf(shape);
          if (p != null) combined = combined.expandToInclude(p.bounds);
          for (final g in tableGroup) {
            combined = combined.expandToInclude(g.bounds);
          }
          appliedCorrection =
              clampDeltaToPage(combined, appliedCorrection, wall);
        }
        partnerOf(shape)?.translate(appliedCorrection);
        for (final g in tableGroup) {
          g.translate(appliedCorrection);
        }
      }
      _lastBodySnapCorrection = appliedCorrection ?? Offset.zero;
      lastSnap = bestSnap;
      repaint.notify();
      return true;
    }

    return false;
  }

  static bool _shapesTouchForTable(
    EditableShape a,
    EditableShape b, {
    double tolerance = 8.0,
  }) {
    if (a is EditableLine && b is EditableLine) {
      return _segmentDistance(a.start, a.end, b.start, b.end) <= tolerance;
    }
    if (a is EditableLine && b is EditableRect) {
      return b.snapSegments.any(
        (seg) => _segmentDistance(a.start, a.end, seg.$1, seg.$2) <= tolerance,
      );
    }
    if (a is EditableRect && b is EditableLine) {
      return a.snapSegments.any(
        (seg) => _segmentDistance(b.start, b.end, seg.$1, seg.$2) <= tolerance,
      );
    }
    return false;
  }

  /// Post-drag connectivity safety net for a table [link]: inspects the
  /// connected components under `_segmentDistance <= 8.0` and automatically
  /// detaches (`linkId = null`) any stranded line disconnected from the main
  /// table component so no floating line can remain linked.
  bool _detachDisconnectedTableLines(String link) {
    if (!_isTableLink(link)) return false;
    final members = <EditableShape>[
      for (final s in shapes)
        if (s.linkId == link) s,
    ];
    if (members.length <= 1) {
      _clearSoloLineTableLink(link);
      return false;
    }

    final visited = <int>{};
    final components = <List<EditableShape>>[];
    for (var i = 0; i < members.length; i++) {
      if (visited.contains(i)) continue;
      final comp = <EditableShape>[];
      final queue = <int>[i];
      visited.add(i);
      while (queue.isNotEmpty) {
        final cur = queue.removeLast();
        comp.add(members[cur]);
        for (var j = 0; j < members.length; j++) {
          if (visited.contains(j)) continue;
          if (_shapesTouchForTable(members[cur], members[j], tolerance: 8.0)) {
            visited.add(j);
            queue.add(j);
          }
        }
      }
      components.add(comp);
    }
    if (components.length <= 1) return false;

    List<EditableShape> mainComp = components.first;
    for (final comp in components.skip(1)) {
      final compHasRect = comp.any((s) => s is EditableRect);
      final mainHasRect = mainComp.any((s) => s is EditableRect);
      if (compHasRect && !mainHasRect) {
        mainComp = comp;
      } else if (compHasRect == mainHasRect) {
        if (comp.length > mainComp.length ||
            (comp.length == mainComp.length &&
                selectedShape != null &&
                comp.contains(selectedShape))) {
          mainComp = comp;
        }
      }
    }

    final mainIds = {for (final s in mainComp) s.id};
    _beforeGroupJson ??= {};
    for (final m in members) {
      _beforeGroupJson!.putIfAbsent(m.id, () => m.toJson());
    }
    var detachedAny = false;
    for (final m in members) {
      if (!mainIds.contains(m.id) && m is EditableLine) {
        m.linkId = null;
        detachedAny = true;
      }
    }
    if (detachedAny) {
      _clearSoloLineTableLink(link);
    }
    return detachedAny;
  }

  /// Llamar al soltar el dedo. Devuelve ShapeEditDelta si la forma se movió/estiró (para Undo + guardar).
  ShapeEditDelta? onPointerUp() {
    // Shrinking or dragging a table border/handle/rect: verify connectivity of
    // the table's linkId so no stranded/floating line can ever remain linked.
    final sel = selectedShape;
    var detachedByShrink = false;
    if ((activeHandleIndex != null || _draggingTableLineButton) &&
        sel != null &&
        _isTableLink(sel.linkId)) {
      final tableLink = sel.linkId!;
      if (sel is EditableLine &&
          (_draggingTableLineButton ||
              _isLinesOnlyTableLink(tableLink) ||
              sel.id == _isolatedTableLineId)) {
        final touches = shapes.any((s) {
          if (s.id == sel.id || s.linkId != tableLink) return false;
          return _shapesTouchForTable(sel, s, tolerance: 8.0);
        });
        if (!touches) {
          _beforeGroupJson ??= {};
          for (final g in shapes) {
            if (g.linkId == tableLink && g.id != sel.id) {
              _beforeGroupJson!.putIfAbsent(g.id, () => g.toJson());
            }
          }
          sel.linkId = null;
          _clearSoloLineTableLink(tableLink);
          detachedByShrink = true;
          _didModifyInDrag = true;
        }
      }
      if (_detachDisconnectedTableLines(tableLink)) {
        detachedByShrink = true;
        _didModifyInDrag = true;
      }
    }
    ShapeEditDelta? delta;
    final upShape = selectedShape;
    // Strict re-attachment: a dragged loose line only re-joins on
    // real contact (<= 12 screen px), never by generous proximity
    // and never beside-the-table. The generous 52px magnet stays
    // exclusive to freshly drawn lines (snapNewShapeToNeighbors).
    if (_didModifyInDrag &&
        !detachedByShrink &&
        (isDraggingBody || activeHandleIndex != null) &&
        upShape is EditableLine &&
        upShape.linkId == null &&
        !upShape.isArrow) {
      _beforeGroupJson ??= {};
      for (final g in shapes) {
        if (g.id != upShape.id) {
          _beforeGroupJson!.putIfAbsent(g.id, () => g.toJson());
        }
      }
      // Halo preview: peg the dragged endpoint exactly on contact (avoid zero-length collapse).
      if (_snapPreviewPoint != null && activeHandleIndex != null) {
        final otherEnd = activeHandleIndex == 0 ? upShape.end : upShape.start;
        if ((_snapPreviewPoint! - otherEnd).distance >= 8.0) {
          if (activeHandleIndex == 0) {
            upShape.start = _snapPreviewPoint!;
          } else {
            upShape.end = _snapPreviewPoint!;
          }
        }
      }
      if (_strictReattachLine(upShape, _lastZoom)) {
        _isolatedTableLineId = null;
      }
    }
    if (_didModifyInDrag && _beforeEditJson != null && selectedShape != null) {
      final extras = <ShapeEditDelta>[];
      final beforeGroup = _beforeGroupJson;
      if (beforeGroup != null) {
        for (final entry in beforeGroup.entries) {
          if (entry.key == selectedShape!.id) continue;
          for (final g in shapes) {
            if (g.id != entry.key) continue;
            final after = g.toJson();
            if (after.toString() != entry.value.toString()) {
              extras.add(ShapeEditDelta(
                id: g.id,
                beforeJson: entry.value,
                afterJson: after,
              ));
            }
          }
        }
      }
      delta = ShapeEditDelta(
        id: selectedShape!.id,
        beforeJson: _beforeEditJson!,
        afterJson: selectedShape!.toJson(),
        extraEdits: extras,
      );
    }
    _beforeGroupJson = null;
    activeHandleIndex = null;
    isDraggingBody = false;
    _draggingTableLineButton = false;
    _buttonDragIsolated = false;
    _buttonFollowers.clear();
    _clearSnapPreview();
    if (!_didModifyInDrag && _pendingIsolateLineId != null) {
      // Simple second tap released without dragging: level 2.
      _isolatedTableLineId = _pendingIsolateLineId;
      repaint.notify();
    }
    _pendingIsolateLineId = null;
    if (selectedShape != null && !_isTableLink(selectedShape!.linkId)) {
      _isolatedTableLineId = null;
    }
    lastDragPos = null;
    lastSnap = null;
    _lastBodySnapCorrection = Offset.zero;
    _clearHeldSnap();
    _beforeEditJson = null;
    _didModifyInDrag = false;
    // Final shapes-layer repaint (snap ring cleared); the caller syncs
    // the dry layer / history / save once here, not per move.
    repaint.notify();
    return delta;
  }

  /// Magnetic snap for a dragged point. Vertex (20 screen px) wins over
  /// edge (14 screen px), which wins over horizontal/vertical angle snap.
  ///
  /// Fluidez / no abrupt jumps:
  /// - The excluded shape's linked partner is excluded too: the joint of a
  ///   two-piece arrow must never snap onto itself (that made the joint
  ///   stick to its old position and made body-drag snap a no-op, because
  ///   `shaft.end == head.tip` was always at distance 0).
  /// - Out-of-range shapes are rejected by axis/AABB checks before any
  ///   sqrt or projection, so a page full of far-away shapes costs only a
  ///   few comparisons per move. (`bounds` is deliberately NOT used as the
  ///   pre-check: for parabola/sine it regenerates the sampled curve.)
  /// - With a [snapKey] (one per dragged handle/body point), a held vertex
  ///   target is kept while the pointer stays within 1.4x the acquire
  ///   radius, unless another vertex is clearly closer (< 0.55x the held
  ///   distance): no frame-to-frame flicker between nearby vertices.
  /// - Angle snap is capped at the same 20-screen-px displacement as
  ///   vertex snap; on a long line the raw 0.10 rad tolerance would
  ///   otherwise teleport the endpoint by ~0.1 * length in one frame.
  SnapResult findSnapPoint({
    required Offset rawPos,
    required String excludeId,
    required double zoom,
    Offset? angleAnchor,
    bool allowEdgeSnap = true,
    Object? snapKey,
  }) {
    final vertexRadius = 20.0 / zoom;
    final edgeRadius = 14.0 / zoom;

    // Exclude the dragged shape AND its linked partner (see above).
    String? excludeLinkId;
    for (final s in shapes) {
      if (s.id == excludeId) {
        excludeLinkId = s.linkId;
        break;
      }
    }
    bool isExcluded(EditableShape s) =>
        s.id == excludeId ||
        (excludeLinkId != null && s.linkId == excludeLinkId);

    Offset? bestVertex;
    double bestDistSq = vertexRadius * vertexRadius;
    for (final s in shapes) {
      if (isExcluded(s)) continue;
      for (final v in s.snapVertices) {
        final dx = rawPos.dx - v.dx;
        if (dx > vertexRadius || dx < -vertexRadius) continue;
        final dy = rawPos.dy - v.dy;
        if (dy > vertexRadius || dy < -vertexRadius) continue;
        final distSq = dx * dx + dy * dy;
        if (distSq < bestDistSq) {
          bestDistSq = distSq;
          bestVertex = v;
        }
      }
    }

    if (snapKey != null) {
      final held = _heldVertexSnaps[snapKey];
      if (held != null) {
        final heldDist = (rawPos - held.point).distance;
        final clearlyBetter =
            bestVertex != null && math.sqrt(bestDistSq) < heldDist * 0.55;
        if (heldDist <= vertexRadius * 1.4 && !clearlyBetter) {
          return held;
        }
        _heldVertexSnaps.remove(snapKey);
      }
      if (bestVertex != null) {
        final result = SnapResult(bestVertex, SnapKind.vertex);
        _heldVertexSnaps[snapKey] = result;
        return result;
      }
    } else if (bestVertex != null) {
      return SnapResult(bestVertex, SnapKind.vertex);
    }

    if (allowEdgeSnap) {
      Offset? bestEdgePt;
      double bestEdgeDistSq = edgeRadius * edgeRadius;
      for (final s in shapes) {
        if (isExcluded(s)) continue;
        for (final (a, b) in s.snapSegments) {
          // AABB reject: no projection for segments out of range.
          if (rawPos.dx < math.min(a.dx, b.dx) - edgeRadius ||
              rawPos.dx > math.max(a.dx, b.dx) + edgeRadius ||
              rawPos.dy < math.min(a.dy, b.dy) - edgeRadius ||
              rawPos.dy > math.max(a.dy, b.dy) + edgeRadius) {
            continue;
          }
          final proj = _projectOnSegment(rawPos, a, b);
          final distSq = (rawPos - proj).distanceSquared;
          if (distSq < bestEdgeDistSq) {
            bestEdgeDistSq = distSq;
            bestEdgePt = proj;
          }
        }
      }
      if (bestEdgePt != null) return SnapResult(bestEdgePt, SnapKind.edge);
    }

    if (angleAnchor != null) {
      final angled = ShapeRecognizer.snapAngle(
        angleAnchor,
        rawPos,
        toleranceRad: 0.10,
        scale: zoom,
      );
      if (angled != rawPos && (angled - rawPos).distance <= vertexRadius) {
        return SnapResult(angled, SnapKind.angle);
      }
    }

    return SnapResult(rawPos, SnapKind.none);
  }

  Offset _projectOnSegment(Offset p, Offset a, Offset b) {
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    final len2 = dx * dx + dy * dy;
    if (len2 == 0) return a;
    final t = (((p.dx - a.dx) * dx + (p.dy - a.dy) * dy) / len2).clamp(0.0, 1.0);
    return Offset(a.dx + t * dx, a.dy + t * dy);
  }

  void releaseDerivedCaches() {
    for (final s in shapes) {
      if (s is EditablePolygon) {
        s.clearCachedPath();
      }
    }
  }

  /// Paints shape bodies + selection handles + snap ring.
  ///
  /// With [onlySelectedAndPartner] (whiteboard live layer) only the
  /// selected shape's drag group is painted (arrow pair, rect table
  /// or lines-only table block): during a drag the dry layer skips
  /// exactly that group, so the moving shapes are painted once per
  /// frame in the live layer and the dry ink is never repainted.
  /// The A4 shapes layer leaves it off and paints every shape (still
  /// without touching the dry ink layer underneath).
  void paintOverlay(
    Canvas canvas,
    double zoom, {
    bool onlySelectedAndPartner = false,
    Rect? visibleBounds,
    bool invert = false,
  }) {
    if (shapes.isEmpty && selectedShape == null && lastSnap == null) return;
    final safeZoom = zoom.isFinite && zoom > 0 ? zoom : 1.0;
    final sel = selectedShape;
    final selPartner = sel == null ? null : partnerOf(sel);
    final paint = Paint()..isAntiAlias = true;
    final liveGroup =
        sel == null ? const <EditableShape>[] : dragGroupOf(sel);
    for (final s in shapes) {
      if (onlySelectedAndPartner && !liveGroup.contains(s)) continue;
      if (visibleBounds != null && !liveGroup.contains(s)) {
        final pad = s.strokeWidth + 8.0;
        if (!s.bounds.inflate(pad).overlaps(visibleBounds)) continue;
      }
      final origColor = s.color;
      final origWidth = s.strokeWidth;
      // Guard corrupt legacy shapes (e.g. 0x00000000 alpha or non-finite width)
      // and reset Paint + Canvas saveCount per shape so no state ever leaks.
      final safeBaseColor =
          origColor.toARGB32() == 0 ? const Color(0xFF000000) : origColor;
      final safeWidth =
          origWidth.isFinite && origWidth > 0 ? origWidth : 2.0;
      s.color = invert ? safeBaseColor.withInversion(true) : safeBaseColor;
      s.strokeWidth = safeWidth;
      paint
        ..color = s.color
        ..strokeWidth = safeWidth
        ..style = PaintingStyle.stroke
        ..colorFilter = null
        ..maskFilter = null
        ..shader = null
        ..blendMode = BlendMode.srcOver
        ..isAntiAlias = true;
      final saveCount = canvas.getSaveCount();
      try {
        s.paint(canvas, paint);
      } catch (_) {
        // One malformed/huge shape must never blank or trap the layer.
        continue;
      } finally {
        while (canvas.getSaveCount() > saveCount) {
          canvas.restore();
        }
        s.color = origColor;
        s.strokeWidth = origWidth;
      }
    }

    // Two-level table overlay: blue highlight, hollow circles at
    // endpoints/intersections, filled move button per line.
    final tableGroup = _selectedTableGroup;
    if (sel != null && tableGroup.isNotEmpty) {
      final isolated = _isolatedTableLineId;
      final highlighted = [
        for (final g in tableGroup)
          if (isolated == null || g.id == isolated) g,
      ];
      final blue = Paint()
        ..color = const Color(0xFF2563EB).withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.miter;
      for (final g in highlighted) {
        blue.strokeWidth = g.strokeWidth + 3.0 / safeZoom;
        if (g is EditableLine) {
          canvas.drawLine(g.start, g.end, blue);
        } else if (g is EditableRect) {
          if (g.rotation == 0) {
            canvas.drawRect(g.rect, blue);
          } else {
            canvas.save();
            canvas.translate(g.rect.center.dx, g.rect.center.dy);
            canvas.rotate(g.rotation);
            canvas.translate(-g.rect.center.dx, -g.rect.center.dy);
            canvas.drawRect(g.rect, blue);
            canvas.restore();
          }
        }
      }
      final lines = [
        for (final g in highlighted)
          if (g is EditableLine) g,
      ];
      final hollowHandles = tableHollowHandles();
      // Compact, discrete outer lateral hollow circles (○) — strictly aligned
      // with hit-testing (no corner clutter, no interior crossings/T-junctions).
      final rHollow = 5.5 / safeZoom;
      final fill = Paint()..color = const Color(0xFFFFFFFF);
      final hollowRing = Paint()
        ..color = const Color(0xFF2563EB)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8 / safeZoom;
      for (final h in hollowHandles) {
        canvas.drawCircle(h.position, rHollow, fill);
        canvas.drawCircle(h.position, rHollow, hollowRing);
      }
      final filled = Paint()..color = const Color(0xFF2563EB);
      final filledRing = Paint()
        ..color = const Color(0xFF2563EB)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2 / safeZoom;
      for (final l in lines) {
        final c = tableLineButtonCenter(l, zoom: safeZoom);
        canvas.drawCircle(c, 8.5 / safeZoom, filled);
        canvas.drawCircle(c, 8.5 / safeZoom, filledRing);
      }
    }

    // Snap halo: big translucent blue disc + highlighted target.
    if (_snapPreviewPoint != null) {
      final halo = Paint()
        ..color = const Color(0xFF2563EB).withValues(alpha: 0.25);
      canvas.drawCircle(_snapPreviewPoint!, 26.0 / safeZoom, halo);
      final ring = Paint()
        ..color = const Color(0xFF2563EB)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5 / safeZoom;
      canvas.drawCircle(_snapPreviewPoint!, 12.0 / safeZoom, ring);
      for (final g in shapes) {
        if (g.id != _snapPreviewTargetId) continue;
        final targetPaint = Paint()
          ..color = const Color(0xFF2563EB)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = g.strokeWidth + 3.0 / safeZoom;
        if (g is EditableLine) {
          canvas.drawLine(g.start, g.end, targetPaint);
        } else if (g is EditableRect) {
          canvas.save();
          if (g.rotation != 0) {
            canvas.translate(g.rect.center.dx, g.rect.center.dy);
            canvas.rotate(g.rotation);
            canvas.translate(-g.rect.center.dx, -g.rect.center.dy);
          }
          canvas.drawRect(g.rect, targetPaint);
          canvas.restore();
        }
      }
    }

    if (sel != null && tableGroup.isEmpty) {
      // Every painted handle of the pair (incl. the 4th tail / wing
      // handles) shares one adaptive visual radius; grab tolerance
      // in onPointerDown is untouched.
      final extra = <Offset>[
        if (sel is EditableChevron && selPartner is EditableLine)
          selPartner.start,
        if (sel is EditableLine && selPartner is EditableChevron) ...[
          selPartner.arm1,
          selPartner.arm2,
        ],
      ];
      final positions = [
        for (final h in [...sel.handles, ...extra])
          if (h.dx.isFinite && h.dy.isFinite) h,
      ];
      var combinedBounds = sel.bounds;
      if (selPartner != null && extra.isNotEmpty) {
        combinedBounds = combinedBounds.expandToInclude(selPartner.bounds);
      }
      final rScreen = adaptiveHandleRadiusScreen(
        handlePositions: positions,
        bounds: combinedBounds,
        zoom: safeZoom,
      );
      final r = rScreen / safeZoom;
      final fill = Paint()..color = const Color(0xFFFFFFFF);
      final ring = Paint()
        ..color = const Color(0xFF2563EB)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, 2.5 * rScreen / 11.0) / safeZoom;
      for (final h in positions) {
        canvas.drawCircle(h, r, fill);
        canvas.drawCircle(h, r, ring);
      }
    }

    if (lastSnap != null && (lastSnap!.kind == SnapKind.vertex || lastSnap!.kind == SnapKind.edge)) {
      final snapPaint = Paint()
        ..color = const Color(0xFF16A34A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5 / safeZoom;
      canvas.drawCircle(lastSnap!.point, 12.0 / safeZoom, snapPaint);
    }
  }
}
