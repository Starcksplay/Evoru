import 'dart:math';

import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_dollar_unistroke_recognizer/one_dollar_unistroke_recognizer.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:sbn/has_size.dart';

class CircleStroke extends Stroke {
  Offset center;
  double radius;

  new({
    required super.color,
    required super.pressureEnabled,
    required super.options,
    required super.pageIndex,
    required super.page,
    required super.toolId,
    required this.center,
    required this.radius,
  }) {
    options.isComplete = true;
  }

  factory fromJson(
    Map<String, dynamic> json, {
    required int fileVersion,
    required int pageIndex,
    required HasSize page,
  }) {
    assert(json['shape'] == 'circle');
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

    return CircleStroke(
      color: color,
      pressureEnabled: json['pe'] ?? Stroke.defaultPressureEnabled,
      options: StrokeOptions.fromJson(json),
      pageIndex: pageIndex,
      page: page,
      toolId: .parsePenType(json['ty'], fallback: .shapePen),
      center: Offset(
        (json['cx'] as num?)?.toDouble() ?? 0.0,
        (json['cy'] as num?)?.toDouble() ?? 0.0,
      ),
      radius: (json['r'] as num?)?.toDouble() ?? 0.0,
    );
  }
  @override
  Map<String, dynamic> toJson() {
    return {
      'shape': 'circle',
      'i': pageIndex,
      'cx': center.dx,
      'cy': center.dy,
      'r': radius,
      'pe': pressureEnabled,
      'c': color.toARGB32(),
    }..addAll(options.toJson());
  }

  @override
  bool get isEmpty => radius <= 0;
  @override
  int get length => 24;

  /// A list of 24/N points that form a circle
  /// with [center] and [radius].
  @override
  List<Offset> getPolygon({required StrokeQuality quality}) {
    final numPoints = 24 ~/ quality.N;
    return List.generate(numPoints, (i) => i / numPoints * 2 * pi)
        .map((radians) => Offset(cos(radians), sin(radians)))
        .map((unitDir) => unitDir * radius + center)
        .toList();
  }

  /// Returns a [Path] that forms a circle with [center] and [radius].
  @override
  Path getPath(List<Offset> polygon, {bool smooth = true}) =>
      Path()..addOval(Rect.fromCircle(center: center, radius: radius));

  @override
  @Deprecated('Cannot add points to a circle stroke.')
  bool addPoint(Offset point, [double? pressure, double minDistance = 0]) {
    throw UnsupportedError('Cannot add points to a circle stroke.');
  }

  @override
  @Deprecated('Cannot pop points from a circle stroke.')
  void popFirstPoint() {
    throw UnsupportedError('Cannot pop points from a circle stroke.');
  }

  @override
  void optimisePoints({double thresholdMultiplier = 0}) {
    // no-op
  }

  @override
  String toSvgPath() {
    return 'M${center.dx},${center.dy} m${-radius},0 a$radius,$radius 0 1,0 ${radius * 2},0 a$radius,$radius 0 1,0 ${-radius * 2},0';
  }

  @override
  double get maxY {
    return center.dy + radius;
  }

  @override
  Rect get fastBounds =>
      Rect.fromCircle(center: center, radius: radius).inflate(options.size * 0.5);

  @override
  void shift(Offset offset) {
    center += offset;
    super.shift(offset);
  }

  @override
  void rotateAround(Offset pivot, double angleRad) {
    final c = cos(angleRad), sn = sin(angleRad);
    final d = center - pivot;
    center = pivot + Offset(d.dx * c - d.dy * sn, d.dx * sn + d.dy * c);
    markPolygonNeedsUpdating();
  }

  @override
  void resizeBounds(Rect oldBounds, Rect newBounds) {
    final sx = oldBounds.width.abs() < 1.0 ? 1.0 : newBounds.width / oldBounds.width;
    final sy = oldBounds.height.abs() < 1.0 ? 1.0 : newBounds.height / oldBounds.height;
    final rel = center - oldBounds.topLeft;
    center = Offset(
      newBounds.left + rel.dx * sx,
      newBounds.top + rel.dy * sy,
    );
    final avgScale = (sx.abs() + sy.abs()) * 0.5;
    radius = max(4.0, radius * avgScale);
    markPolygonNeedsUpdating();
  }

  @override
  @Deprecated('We already know the shape is a circle.')
  RecognizedUnistroke detectShape() {
    return RecognizedUnistroke(
      DefaultUnistrokeNames.circle,
      1,
      originalPoints: lowQualityPolygon,
      referenceUnistrokes: default$1Unistrokes,
    );
  }

  @override
  @Deprecated('We already know the shape is a circle.')
  bool isStraightLine([int minLength = 0]) => false;

  @override
  CircleStroke copy() => CircleStroke(
    color: color,
    pressureEnabled: pressureEnabled,
    options: options.copyWith(),
    pageIndex: pageIndex,
    page: page,
    toolId: toolId,
    center: center,
    radius: radius,
  );
}
