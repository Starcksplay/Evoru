import 'dart:math';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_dollar_unistroke_recognizer/one_dollar_unistroke_recognizer.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:sbn/has_size.dart';

class RectangleStroke extends Stroke {
  Rect rect;
  double rotation = 0;

  new({
    required super.color,
    required super.pressureEnabled,
    required super.options,
    required super.pageIndex,
    required super.page,
    required super.toolId,
    required this.rect,
    this.rotation = 0,
  }) {
    options.isComplete = true;
  }

  factory fromJson(
    Map<String, dynamic> json, {
    required int fileVersion,
    required int pageIndex,
    required HasSize page,
  }) {
    assert(json['shape'] == 'rect');
    assert(json['i'] == pageIndex || json['i'] == null);

    final Color color;
    switch (json['c']) {
      case (final int value):
        color = Color(value);
      case (final Int64 value):
        color = Color(value.toInt());
      case null:
        color = Stroke.defaultColor;
      default:
        throw Exception(
          'Invalid color value: (${json['c'].runtimeType}) ${json['c']}',
        );
    }

    return RectangleStroke(
      color: color,
      pressureEnabled: json['pe'] ?? Stroke.defaultPressureEnabled,
      options: StrokeOptions.fromJson(json),
      pageIndex: pageIndex,
      page: page,
      toolId: .parsePenType(json['ty'], fallback: .shapePen),
      rotation: (json['rot'] as num?)?.toDouble() ?? 0,
      rect: .fromLTWH(
        (json['rl'] as num?)?.toDouble() ?? 0.0,
        (json['rt'] as num?)?.toDouble() ?? 0.0,
        (json['rw'] as num?)?.toDouble() ?? 0.0,
        (json['rh'] as num?)?.toDouble() ?? 0.0,
      ),
    );
  }
  @override
  Map<String, dynamic> toJson() {
    return {
      'shape': 'rect',
      'i': pageIndex,
      'rl': rect.left,
      'rt': rect.top,
      'rw': rect.width,
      'rh': rect.height,
      if (rotation != 0) 'rot': rotation,
      'pe': pressureEnabled,
      'c': color.toARGB32(),
    }..addAll(options.toJson());
  }

  @override
  bool get isEmpty => rect.isEmpty;
  @override
  int get length => 64;

  /// A list of points that form the rectangle's perimeter.
  /// Each side has 16/N points.
  @override
  List<Offset> getPolygon({required StrokeQuality quality}) {
    final numPoints = length / 4 ~/ quality.N;
    final pts = <Offset>[
      for (int i = 0; i < numPoints; ++i)
        Offset(rect.left, rect.top + rect.height * i / numPoints),
      for (int i = 0; i < numPoints; ++i)
        Offset(rect.left + rect.width * i / numPoints, rect.bottom),
      for (int i = 0; i < numPoints; ++i)
        Offset(rect.right, rect.bottom - rect.height * i / numPoints),
      for (int i = 0; i < numPoints; ++i)
        Offset(rect.right - rect.width * i / numPoints, rect.top),
    ];
    if (rotation == 0) return pts;
    final c = cos(rotation), sn = sin(rotation), ctr = rect.center;
    return [
      for (final q in pts)
        ctr + Offset((q.dx-ctr.dx)*c-(q.dy-ctr.dy)*sn,
            (q.dx-ctr.dx)*sn+(q.dy-ctr.dy)*c),
    ];
  }

  List<Offset> _rotatedCorners() {
    final corners = [
      rect.topLeft,
      rect.bottomLeft,
      rect.bottomRight,
      rect.topRight,
    ];
    if (rotation == 0) return corners;
    final c = cos(rotation), sn = sin(rotation), ctr = rect.center;
    return [
      for (final q in corners)
        ctr +
            Offset(
              (q.dx - ctr.dx) * c - (q.dy - ctr.dy) * sn,
              (q.dx - ctr.dx) * sn + (q.dy - ctr.dy) * c,
            ),
    ];
  }

  /// Returns a [Path] with four lines for each side of the rectangle.
  @override
  Path getPath(List<Offset> polygon, {bool smooth = true}) =>
      Path()..addPolygon(_rotatedCorners(), true);

  @override
  @Deprecated('Cannot add points to a rectangle stroke.')
  bool addPoint(Offset point, [double? pressure, double minDistance = 0]) {
    throw UnsupportedError('Cannot add points to a rectangle stroke.');
  }

  @override
  @Deprecated('Cannot pop points from a rectangle stroke.')
  void popFirstPoint() {
    throw UnsupportedError('Cannot pop points from a rectangle stroke.');
  }

  @override
  void optimisePoints({double thresholdMultiplier = 0}) {
    // no-op
  }

  @override
  String toSvgPath() {
    return 'M${rect.left},${rect.top} '
        'L${rect.right},${rect.top} '
        'L${rect.right},${rect.bottom} '
        'L${rect.left},${rect.bottom} '
        'Z';
  }

  @override
  double get maxY {
    if (rotation == 0) return rect.bottom;
    double best = double.negativeInfinity;
    for (final c in _rotatedCorners()) {
      if (c.dy > best) best = c.dy;
    }
    return best;
  }

  @override
  Rect get fastBounds {
    if (rotation == 0) return rect.inflate(options.size * 0.5);
    final pts = _rotatedCorners();
    var r = Rect.fromPoints(pts.first, pts.first);
    for (final q in pts) {
      r = r.expandToInclude(Rect.fromPoints(q, q));
    }
    return r.inflate(options.size * 0.5);
  }

  @override
  void shift(Offset offset) {
    rect = rect.shift(offset);
    super.shift(offset);
  }

  @override
  void rotateAround(Offset pivot, double angleRad) {
    final c = cos(angleRad), sn = sin(angleRad);
    final d = rect.center - pivot;
    final center = pivot + Offset(d.dx*c-d.dy*sn, d.dx*sn+d.dy*c);
    rect = Rect.fromCenter(center: center, width: rect.width, height: rect.height);
    rotation += angleRad;
    markPolygonNeedsUpdating();
  }

  @override
  void resizeBounds(Rect oldBounds, Rect newBounds) {
    final sx = oldBounds.width.abs() < 1.0 ? 1.0 : newBounds.width / oldBounds.width;
    final sy = oldBounds.height.abs() < 1.0 ? 1.0 : newBounds.height / oldBounds.height;
    final relCenter = rect.center - oldBounds.topLeft;
    final nextCenter = Offset(
      newBounds.left + relCenter.dx * sx,
      newBounds.top + relCenter.dy * sy,
    );
    final nextW = max(4.0, rect.width * sx.abs());
    final nextH = max(4.0, rect.height * sy.abs());
    rect = Rect.fromCenter(center: nextCenter, width: nextW, height: nextH);
    markPolygonNeedsUpdating();
  }

  @override
  @Deprecated('We already know the shape is a rectangle.')
  RecognizedUnistroke detectShape() {
    return RecognizedUnistroke(
      DefaultUnistrokeNames.rectangle,
      1,
      originalPoints: lowQualityPolygon,
      referenceUnistrokes: default$1Unistrokes,
    );
  }

  @override
  @Deprecated('We already know the shape is a rectangle.')
  bool isStraightLine([int minLength = 0]) => false;

  @override
  RectangleStroke copy() => RectangleStroke(
    color: color,
    pressureEnabled: pressureEnabled,
    options: options.copyWith(),
    pageIndex: pageIndex,
    page: page,
    toolId: toolId,
    rect: rect,
    rotation: rotation,
  );
}
