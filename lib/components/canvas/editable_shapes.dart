// ignore_for_file: deprecated_member_use
import 'dart:math' as math;
import 'dart:ui';
import 'package:fixnum/fixnum.dart';
import 'shape_recognizer.dart';

enum SnapKind { none, vertex, edge, angle }

class SnapResult {
  final Offset point;
  final SnapKind kind;
  const SnapResult(this.point, this.kind);
}

class ShapeEditDelta {
  final String id;
  final Map<String, dynamic> beforeJson;
  final Map<String, dynamic> afterJson;
  const ShapeEditDelta({
    required this.id,
    required this.beforeJson,
    required this.afterJson,
  });
}

abstract class EditableShape {
  final String id;
  Color color;
  double strokeWidth;
  bool squareCaps;

  EditableShape({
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

  void moveHandle(int handleIndex, Offset newPos);
  void translate(Offset delta);
  bool hitTestBody(Offset pt, double tolerance);
  void paint(Canvas canvas, Paint paint);

  Map<String, dynamic> toJson();
  EditableShape clone() => EditableShape.fromJson(toJson())!;

  static const double defaultMiterLimit = 4.0;
  static const double acuteJoinFallbackRad = 30.0 * math.pi / 180.0;
  static const double arrowWingAngleRad = 30.0 * math.pi / 180.0;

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

  /// Returns the shaft endpoint; arrows end directly at [end] because the shaft
  /// is painted with [StrokeCap.butt] underneath the mitered `±30°` V-head.
  static Offset computeRetractedShaftEnd(
    Offset start,
    Offset end, {
    required double strokeWidth,
    required bool squareCaps,
  }) => end;

  /// Computes symmetric arrowhead wings with identical length
  /// (`clamp(L * 0.22, min(strokeWidth * 3.5, L * 0.42), L * 0.42)`) and exact
  /// `±30°` angle relative to the reverse shaft vector.
  static (Offset, Offset) computeSymmetricArrowWings(
    Offset start,
    Offset end, {
    double strokeWidth = 4.0,
  }) {
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len <= 1e-6) return (end, end);
    final safeStroke = math.max(0.5, strokeWidth);
    final maxWing = len * 0.42;
    final minWing = math.min(safeStroke * 3.5, maxWing);
    final headLen = (len * 0.22).clamp(minWing, maxWing);
    final ang = math.atan2(dy, dx);
    final wing1 = Offset(
      end.dx - headLen * math.cos(ang - arrowWingAngleRad),
      end.dy - headLen * math.sin(ang - arrowWingAngleRad),
    );
    final wing2 = Offset(
      end.dx - headLen * math.cos(ang + arrowWingAngleRad),
      end.dy - headLen * math.sin(ang + arrowWingAngleRad),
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
        );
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
        );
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
        );
      default:
        return null;
    }
  }
}

class EditableLine extends EditableShape {
  Offset start;
  Offset end;
  bool isArrow;

  EditableLine({
    required super.id,
    required this.start,
    required this.end,
    required super.color,
    required super.strokeWidth,
    super.squareCaps,
    this.isArrow = false,
  });

  /// Computes the two arrowhead wing endpoints at [end] for arrow lines
  /// with identical length and ±30° angle relative to the reverse shaft.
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
  void moveHandle(int handleIndex, Offset newPos) {
    if (handleIndex == 0) start = newPos;
    if (handleIndex == 1) end = newPos;
  }

  @override
  void translate(Offset delta) {
    start += delta;
    end += delta;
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

  @override
  void paint(Canvas canvas, Paint paint) {
    if (isArrow) {
      paint
        ..color = color
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.butt
        ..strokeJoin = StrokeJoin.miter;
      canvas.drawLine(start, end, paint);

      final (wing1, wing2) = computeArrowWings();
      paint
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.miter
        ..strokeMiterLimit = EditableShape.defaultMiterLimit;
      final headPath = Path()
        ..moveTo(wing1.dx, wing1.dy)
        ..lineTo(end.dx, end.dy)
        ..lineTo(wing2.dx, wing2.dy);
      canvas.drawPath(headPath, paint);
      return;
    }
    paint
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeMiterLimit = EditableShape.defaultMiterLimit
      ..strokeCap = squareCaps ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = squareCaps ? StrokeJoin.miter : StrokeJoin.round;
    canvas.drawLine(start, end, paint);
  }

  @override
  Map<String, dynamic> toJson() => {
        'type': 'line',
        'id': id,
        'color': color.value,
        'strokeWidth': strokeWidth,
        if (squareCaps) 'squareCaps': true,
        if (isArrow) 'isArrow': true,
        'x1': start.dx,
        'y1': start.dy,
        'x2': end.dx,
        'y2': end.dy,
      };
}

class EditableRect extends EditableShape {
  Rect rect;

  EditableRect({
    required super.id,
    required this.rect,
    required super.color,
    required super.strokeWidth,
    super.squareCaps,
  });

  @override
  List<Offset> get handles => [
        rect.topLeft,
        rect.topRight,
        rect.bottomRight,
        rect.bottomLeft,
      ];

  @override
  List<(Offset, Offset)> get snapSegments => [
        (rect.topLeft, rect.topRight),
        (rect.topRight, rect.bottomRight),
        (rect.bottomRight, rect.bottomLeft),
        (rect.bottomLeft, rect.topLeft),
      ];

  @override
  void moveHandle(int handleIndex, Offset newPos) {
    final opp = handles[(handleIndex + 2) % 4];
    rect = Rect.fromPoints(opp, newPos);
  }

  @override
  void translate(Offset delta) {
    rect = rect.shift(delta);
  }

  @override
  Rect get bounds => rect;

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
    paint
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = squareCaps ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = squareCaps ? StrokeJoin.miter : StrokeJoin.round;
    canvas.drawRect(rect, paint);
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
      };
}

class EditableOval extends EditableShape {
  Rect rect;

  EditableOval({
    required super.id,
    required this.rect,
    required super.color,
    required super.strokeWidth,
    super.squareCaps,
  });

  static double _hypot(double x, double y) => math.sqrt(x * x + y * y);

  @override
  List<Offset> get handles => [
        rect.centerRight,
        rect.centerLeft,
        rect.bottomCenter,
        rect.topCenter,
      ];

  @override
  List<Offset> get snapVertices => [rect.center, ...handles];

  @override
  void moveHandle(int handleIndex, Offset newPos) {
    const minSize = 16.0;
    switch (handleIndex) {
      case 0:
        rect = Rect.fromLTRB(rect.left, rect.top, math.max(rect.left + minSize, newPos.dx), rect.bottom);
        break;
      case 1:
        rect = Rect.fromLTRB(math.min(rect.right - minSize, newPos.dx), rect.top, rect.right, rect.bottom);
        break;
      case 2:
        rect = Rect.fromLTRB(rect.left, rect.top, rect.right, math.max(rect.top + minSize, newPos.dy));
        break;
      case 3:
        rect = Rect.fromLTRB(rect.left, math.min(rect.bottom - minSize, newPos.dy), rect.right, rect.bottom);
        break;
    }
  }

  @override
  void translate(Offset delta) {
    rect = rect.shift(delta);
  }

  @override
  Rect get bounds => rect;

  @override
  List<Offset> samplePerimeterPoints() {
    final cx = rect.center.dx, cy = rect.center.dy;
    final rx = rect.width * 0.5, ry = rect.height * 0.5;
    return [
      for (int i = 0; i < 12; i++)
        Offset(
          cx + rx * math.cos(i * math.pi * 2 / 12),
          cy + ry * math.sin(i * math.pi * 2 / 12),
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

    final dx = pt.dx - rect.center.dx;
    final dy = pt.dy - rect.center.dy;
    final ang = math.atan2(dy, dx);
    final denom = _hypot(ry * math.cos(ang), rx * math.sin(ang));
    if (denom == 0.0) return false;

    final rAtAng = (rx * ry) / denom;
    return (_hypot(dx, dy) - rAtAng).abs() <= tolerance;
  }

  @override
  void paint(Canvas canvas, Paint paint) {
    paint
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawOval(rect, paint);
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
      };
}

class EditablePolygon extends EditableShape {
  final List<Offset> vertices;
  Path? _cachedPath;

  EditablePolygon({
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
  void moveHandle(int handleIndex, Offset newPos) {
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

  EditableChevron({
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
  void moveHandle(int handleIndex, Offset newPos) {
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
        'ax1': arm1.dx,
        'ay1': arm1.dy,
        'tx': tip.dx,
        'ty': tip.dy,
        'ax2': arm2.dx,
        'ay2': arm2.dy,
      };
}

class EditableShapesController {
  final List<EditableShape> shapes = [];
  EditableShape? selectedShape;
  int? activeHandleIndex;
  bool isDraggingBody = false;
  Offset? lastDragPos;
  SnapResult? lastSnap;

  Map<String, dynamic>? _beforeEditJson;
  bool _didModifyInDrag = false;

  bool get isInteracting => activeHandleIndex != null || isDraggingBody;

  // --- SERIALIZACIÓN (PARA GUARDADO DE SABER) ---
  List<Map<String, dynamic>> toJson() => [for (final s in shapes) s.toJson()];

  void loadFromJson(List<dynamic>? rawList) {
    shapes.clear();
    selectedShape = null;
    activeHandleIndex = null;
    isDraggingBody = false;
    lastSnap = null;
    if (rawList == null) return;
    for (final item in rawList) {
      if (item is Map) {
        try {
          final parsed = EditableShape.fromJson(Map<String, dynamic>.from(item));
          if (parsed != null) shapes.add(parsed);
        } catch (_) {
          // Ignore malformed shape so it never prevents opening the note
        }
      }
    }
  }

  // --- HELPERS PARA UNDO / REDO Y GOMA ---
  void addShape(EditableShape shape) {
    if (!shapes.any((s) => s.id == shape.id)) {
      shapes.add(shape);
    }
  }

  /// Magnetically snaps a newly created [EditableChevron] (`<` / `>`) onto a
  /// nearby [EditableLine] endpoint (or snaps a newly created [EditableLine]'s
  /// endpoint onto a nearby [EditableChevron.tip]) to seamlessly form an arrow.
  bool snapNewShapeToNeighbors(EditableShape shape, {double snapRadius = 28.0}) {
    if (shape is EditableChevron) {
      Offset? bestTarget;
      double bestDist = snapRadius;
      for (final other in shapes) {
        if (other.id == shape.id) continue;
        if (other is EditableLine) {
          for (final endPt in [other.start, other.end]) {
            final d = (shape.tip - endPt).distance;
            if (d < bestDist) {
              bestDist = d;
              bestTarget = endPt;
            }
          }
        }
      }
      if (bestTarget != null) {
        shape.translate(bestTarget - shape.tip);
        return true;
      }
    } else if (shape is EditableLine) {
      bool snapped = false;
      for (final other in shapes) {
        if (other.id == shape.id) continue;
        if (other is EditableChevron) {
          final dStart = (shape.start - other.tip).distance;
          final dEnd = (shape.end - other.tip).distance;
          if (dEnd <= snapRadius && dEnd <= dStart) {
            shape.end = other.tip;
            snapped = true;
          } else if (dStart <= snapRadius) {
            shape.start = other.tip;
            snapped = true;
          }
        }
      }
      return snapped;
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
    shapes.removeWhere((s) => s.id == id);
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
    return removed;
  }

  List<EditableShape> findShapesInLasso(
    Path lassoPath, {
    List<Offset> lassoPolygon = const [],
    double hitTolerance = 6.0,
  }) {
    final lassoBounds = lassoPath.getBounds();
    final matched = <EditableShape>[];
    for (final s in shapes) {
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
    return matched;
  }

  void beginLiveAdjustAfterSnap(EditableShape shape, {int? handleIndex}) {
    selectedShape = shape;
    activeHandleIndex = handleIndex;
    isDraggingBody = false;
    lastDragPos = null;
    lastSnap = null;
    _beforeEditJson = null;
    _didModifyInDrag = false;
  }

  bool onPointerDown(Offset worldPos, double zoom, PointerDeviceKind kind) {
    if (kind == PointerDeviceKind.stylus || kind == PointerDeviceKind.invertedStylus) {
      selectedShape = null;
      activeHandleIndex = null;
      isDraggingBody = false;
      lastSnap = null;
      return false;
    }

    final handleTol = 26.0 / zoom;
    final bodyTol = 20.0 / zoom;
    lastSnap = null;
    _beforeEditJson = null;
    _didModifyInDrag = false;

    if (selectedShape != null) {
      final handles = selectedShape!.handles;
      for (int i = 0; i < handles.length; i++) {
        if ((worldPos - handles[i]).distance <= handleTol) {
          activeHandleIndex = i;
          isDraggingBody = false;
          _beforeEditJson = selectedShape!.toJson();
          return true;
        }
      }
    }

    for (int i = shapes.length - 1; i >= 0; i--) {
      if (shapes[i].hitTestBody(worldPos, bodyTol)) {
        selectedShape = shapes[i];
        activeHandleIndex = null;
        isDraggingBody = true;
        lastDragPos = worldPos;
        _beforeEditJson = selectedShape!.toJson();
        return true;
      }
    }

    selectedShape = null;
    activeHandleIndex = null;
    isDraggingBody = false;
    return false;
  }

  bool onPointerMove(Offset worldPos, double zoom) {
    final shape = selectedShape;
    if (shape == null) return false;

    if (activeHandleIndex != null) {
      Offset? anchor;
      if (shape is EditableLine) {
        anchor = activeHandleIndex == 0 ? shape.end : shape.start;
      }
      final snap = findSnapPoint(
        rawPos: worldPos,
        excludeId: shape.id,
        zoom: zoom,
        angleAnchor: anchor,
      );
      lastSnap = snap;
      shape.moveHandle(activeHandleIndex!, snap.point);
      _didModifyInDrag = true;
      return true;
    }

    if (isDraggingBody && lastDragPos != null) {
      final delta = worldPos - lastDragPos!;
      if (delta.distance > 0.1) _didModifyInDrag = true;
      shape.translate(delta);
      lastDragPos = worldPos;

      if (shape is EditableLine) {
        for (final pt in [shape.start, shape.end]) {
          final snap = findSnapPoint(
            rawPos: pt,
            excludeId: shape.id,
            zoom: zoom,
            allowEdgeSnap: false,
          );
          if (snap.kind == SnapKind.vertex) {
            shape.translate(snap.point - pt);
            lastSnap = snap;
            break;
          }
        }
      } else if (shape is EditableChevron) {
        final snap = findSnapPoint(
          rawPos: shape.tip,
          excludeId: shape.id,
          zoom: zoom,
          allowEdgeSnap: false,
        );
        if (snap.kind == SnapKind.vertex) {
          shape.translate(snap.point - shape.tip);
          lastSnap = snap;
        }
      }
      return true;
    }

    return false;
  }

  /// Llamar al soltar el dedo. Devuelve ShapeEditDelta si la forma se movió/estiró (para Undo + guardar).
  ShapeEditDelta? onPointerUp() {
    ShapeEditDelta? delta;
    if (_didModifyInDrag && _beforeEditJson != null && selectedShape != null) {
      delta = ShapeEditDelta(
        id: selectedShape!.id,
        beforeJson: _beforeEditJson!,
        afterJson: selectedShape!.toJson(),
      );
    }
    activeHandleIndex = null;
    isDraggingBody = false;
    lastDragPos = null;
    lastSnap = null;
    _beforeEditJson = null;
    _didModifyInDrag = false;
    return delta;
  }

  SnapResult findSnapPoint({
    required Offset rawPos,
    required String excludeId,
    required double zoom,
    Offset? angleAnchor,
    bool allowEdgeSnap = true,
  }) {
    final vertexRadius = 20.0 / zoom;
    final edgeRadius = 14.0 / zoom;

    Offset? bestVertex;
    double bestDist = vertexRadius;
    for (final s in shapes) {
      if (s.id == excludeId) continue;
      for (final v in s.snapVertices) {
        final d = (rawPos - v).distance;
        if (d < bestDist) {
          bestDist = d;
          bestVertex = v;
        }
      }
    }
    if (bestVertex != null) return SnapResult(bestVertex, SnapKind.vertex);

    if (allowEdgeSnap) {
      Offset? bestEdgePt;
      double bestEdgeDist = edgeRadius;
      for (final s in shapes) {
        if (s.id == excludeId) continue;
        for (final (a, b) in s.snapSegments) {
          final proj = _projectOnSegment(rawPos, a, b);
          final d = (rawPos - proj).distance;
          if (d < bestEdgeDist) {
            bestEdgeDist = d;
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
      );
      if (angled != rawPos) return SnapResult(angled, SnapKind.angle);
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

  void paintOverlay(Canvas canvas, double zoom) {
    if (shapes.isEmpty && selectedShape == null && lastSnap == null) return;
    final paint = Paint()..isAntiAlias = true;
    for (final s in shapes) {
      s.paint(canvas, paint);
    }

    final sel = selectedShape;
    if (sel != null) {
      final r = 8.0 / zoom;
      final fill = Paint()..color = const Color(0xFFFFFFFF);
      final ring = Paint()
        ..color = const Color(0xFF2563EB)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5 / zoom;
      for (final h in sel.handles) {
        canvas.drawCircle(h, r, fill);
        canvas.drawCircle(h, r, ring);
      }
    }

    if (lastSnap != null && (lastSnap!.kind == SnapKind.vertex || lastSnap!.kind == SnapKind.edge)) {
      final snapPaint = Paint()
        ..color = const Color(0xFF16A34A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5 / zoom;
      canvas.drawCircle(lastSnap!.point, 12.0 / zoom, snapPaint);
    }
  }
}
