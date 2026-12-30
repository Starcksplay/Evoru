import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/editable_shapes.dart';

double angleDeg(Offset a, Offset b) {
  final cos =
      (a.dx * b.dx + a.dy * b.dy) / (a.distance * b.distance);
  return math.acos(cos.clamp(-1.0, 1.0)) * 180 / math.pi;
}

void expectUnifiedSharp(EditableArrow arrow) {
  final g = arrow.arrowGeometry!;
  final u = g.unit;
  // Wings equal, symmetric +-32 degrees, anchored at the same tip.
  expect((g.wing1 - g.tip).distance,
      closeTo((g.wing2 - g.tip).distance, 1e-9));
  expect(angleDeg(g.wing1 - g.tip, -u), closeTo(32, 1e-6));
  expect(angleDeg(g.wing2 - g.tip, -u), closeTo(32, 1e-6));
  // No shaft/taper point passes the tip along the axis: sharp, no
  // protruding shaft corners.
  for (final p in [g.tail, g.join, ...g.taperPolygon]) {
    final along = (p - g.tip).dx * u.dx + (p - g.tip).dy * u.dy;
    expect(along, lessThanOrEqualTo(1e-9));
  }
  // Taper welds shaft to tip: polygon apex is exactly the tip and its
  // base is exactly shaft width at the join.
  expect(g.taperPolygon[1], g.tip);
  expect((g.taperPolygon[0] - g.taperPolygon[2]).distance,
      closeTo(arrow.strokeWidth, 1e-9));
  // Join is behind the tip, inside the head.
  expect((g.tip - g.join).distance, greaterThan(0));
}

void main() {
  test('left-pointing crooked arrow is one sharp piece', () {
    final arrow = EditableArrow(
      id: 'a1',
      tail: const Offset(300, 104),
      tip: const Offset(100, 98),
      color: const Color(0xFF000000),
      strokeWidth: 4,
      squareCaps: true,
    );
    expectUnifiedSharp(arrow);
  });

  test('stretching handles keeps symmetry and sharp tip', () {
    final arrow = EditableArrow(
      id: 'a2',
      tail: const Offset(0, 0),
      tip: const Offset(200, 0),
      color: const Color(0xFF000000),
      strokeWidth: 3,
    );
    arrow.moveHandle(1, const Offset(80, 160));
    expectUnifiedSharp(arrow);
    arrow.moveHandle(0, const Offset(-50, -40));
    expectUnifiedSharp(arrow);
    arrow.scaleAround(Offset.zero, 2.59, 2.59); // 259% zoom scale
    expectUnifiedSharp(arrow);
  });

  test('serialization round-trip keeps unified arrow', () {
    final arrow = EditableArrow(
      id: 'a3',
      tail: const Offset(10, 20),
      tip: const Offset(-90, 24),
      color: const Color(0xFF112233),
      strokeWidth: 5,
      squareCaps: true,
    );
    final restored = EditableShape.fromJson(arrow.toJson());
    expect(restored, isA<EditableArrow>());
    expectUnifiedSharp(restored! as EditableArrow);
  });
}
