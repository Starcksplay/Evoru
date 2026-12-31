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

  /// Transient (never persisted): when this shape was created in this
  /// session. Loaded shapes stay null, so an old '<' can never combine
  /// with a line drawn later into an arrow (5-second window).
  DateTime? createdAt;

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

  void moveHandle(int handleIndex, Offset newPos, {bool mirrorHandles = false});
  void translate(Offset delta);
  bool hitTestBody(Offset pt, double tolerance);
  void paint(Canvas canvas, Paint paint);

  Map<String, dynamic> toJson();
  EditableShape clone() => EditableShape.fromJson(toJson())!;

  static const double defaultMiterLimit = 4.0;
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

  const ArrowGeometry._(this.tail, this.tip, this.unit, this.perp,
      this.wing1, this.wing2, this.join, this.strokeWidth);

  factory ArrowGeometry.from(Offset tail, Offset tip,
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
  void moveHandle(int handleIndex, Offset newPos, {bool mirrorHandles = false}) {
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
  void moveHandle(int handleIndex, Offset newPos, {bool mirrorHandles = false}) {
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

  EditableArrow({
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
      final newLen = rel.distance.clamp(6.0, shaftLen * 0.85);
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
  final double apexU;
  final double apexV;

  EditableCurveShape({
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
  EditableParabola({
    required super.id,
    required super.left,
    required super.apex,
    required super.right,
    required super.color,
    required super.strokeWidth,
    super.squareCaps,
  });

  factory EditableParabola.fromPoints({
    required String id,
    required List<Offset> points,
    required Color color,
    required double strokeWidth,
    bool squareCaps = false,
  }) {
    // Always symmetric: lengthen the short side to the long side.
    final apexPt = EditableCurveShape.apexOf(points);
    final axis = points.last - points.first;
    final axisLen = axis.distance;
    var leftPt = points.first;
    var rightPt = points.last;
    if (axisLen > 1e-6) {
      final u = axis / axisLen;
      final perp = Offset(-u.dy, u.dx);
      double sOf(Offset q) =>
          (q - points.first).dx * u.dx + (q - points.first).dy * u.dy;
      double vOf(Offset q) =>
          (q - points.first).dx * perp.dx + (q - points.first).dy * perp.dy;
      final apexS = sOf(apexPt);
      final half = math.max(apexS, axisLen - apexS);
      final endV = math.max(vOf(leftPt), vOf(rightPt)) ==
              vOf(leftPt)
          ? vOf(leftPt)
          : vOf(rightPt);
      // Endpoint height: the farther-from-apex side's height.
      final longEndV =
          apexS >= axisLen - apexS ? vOf(leftPt) : vOf(rightPt);
      final v = longEndV == 0 ? endV : longEndV;
      leftPt = points.first + u * (apexS - half) + perp * v;
      rightPt = points.first + u * (apexS + half) + perp * v;
    }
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

  EditableSine({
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

  factory EditableSine.fromPoints({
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
      final out = <Offset>[];
      for (int seg = 0; seg < nodes.length - 1; seg++) {
        final p0 = nodes[seg];
        final p1 = nodes[seg + 1];
        // Horizontal tangent at extrema, chord tangent at endpoints.
        final m0 = seg == 0
            ? Offset(p1.dx - p0.dx, 0)
            : Offset((p1.dx - nodes[seg - 1].dx) / 2, 0);
        final m1 = seg == nodes.length - 2
            ? Offset(p1.dx - p0.dx, 0)
            : Offset((nodes[seg + 2].dx - p0.dx) / 2, 0);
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
        left + chord * p.dx + ampVector * (p.dy / apexV),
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


class EditableShapesController {
  final List<EditableShape> shapes = [];

  /// Mirror/sync side handles (arrow wing tips, parabola sides).
  /// Driven by the `evoruMirrorShapeHandles` setting, OFF by default:
  /// each handle moves independently unless the user enables it.
  bool mirrorHandles = false;
  final List<Map<String, dynamic>> _unknownShapesJson = [];
  EditableShape? selectedShape;
  int? activeHandleIndex;
  bool isDraggingBody = false;
  Offset? lastDragPos;
  SnapResult? lastSnap;

  Map<String, dynamic>? _beforeEditJson;
  bool _didModifyInDrag = false;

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
    activeHandleIndex = null;
    isDraggingBody = false;
    lastSnap = null;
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
  void addShape(EditableShape shape) {
    if (!shapes.any((s) => s.id == shape.id)) {
      shape.createdAt ??= DateTime.now();
      shapes.add(shape);
    }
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
        (parabola.left, parabola.apex, (parabola.right + other.right) / 2,
            other.apex, other.left),
        (other.right, other.apex, (other.left + parabola.left) / 2,
            parabola.apex, parabola.right),
        (parabola.right, parabola.apex, (parabola.left + other.left) / 2,
            other.apex, other.right),
      ];
      final gaps = [
        (other.right - parabola.left).distance,
        (parabola.right - other.left).distance,
        (other.right - parabola.right).distance,
        (parabola.right - other.right).distance,
        (other.left - parabola.left).distance,
        (parabola.left - other.left).distance,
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
    final isStylus = kind == PointerDeviceKind.stylus ||
        kind == PointerDeviceKind.invertedStylus;
    // Generous handle grab radius (screen px) for finger AND stylus:
    // previously the stylus cleared the selection and could never grab
    // a handle, so side/wing handles felt like they did not exist.
    final handleTol = 34.0 / zoom;
    final bodyTol = 24.0 / zoom;
    if (isStylus) {
      // Stylus grabs handles only (drawing over a shape body still
      // writes). Check selected shape first, then any shape's handles.
      final ordered = <EditableShape>[
        if (selectedShape != null) selectedShape!,
        ...shapes.reversed.where((s) => s != selectedShape),
      ];
      for (final s in ordered) {
        final hs = s.handles;
        for (int i = 0; i < hs.length; i++) {
          if ((worldPos - hs[i]).distance <= handleTol) {
            selectedShape = s;
            activeHandleIndex = i;
            isDraggingBody = false;
            lastSnap = null;
            _beforeEditJson = s.toJson();
            _didModifyInDrag = false;
            return true;
          }
        }
      }
      selectedShape = null;
      activeHandleIndex = null;
      isDraggingBody = false;
      lastSnap = null;
      return false;
    }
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
      shape.moveHandle(activeHandleIndex!, snap.point, mirrorHandles: mirrorHandles);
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
      final r = 11.0 / zoom;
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
