import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/prefs.dart';

void main() {
  setUpAll(() {
    FlavorConfig.setup();
  });
  List<Offset> makeStraightLine(Offset start, Offset end, {int steps = 20}) {
    return [
      for (int i = 0; i <= steps; i++)
        Offset.lerp(start, end, i / steps)!,
    ];
  }

  List<Offset> makeTriangle(Offset a, Offset b, Offset c, {int perEdge = 15}) {
    return [
      for (int i = 0; i < perEdge; i++) Offset.lerp(a, b, i / perEdge)!,
      for (int i = 0; i < perEdge; i++) Offset.lerp(b, c, i / perEdge)!,
      for (int i = 0; i <= perEdge; i++) Offset.lerp(c, a, i / perEdge)!,
    ];
  }

  List<Offset> makeCursiveLetterStroke() {
    // Small ~32x24px cursive 'e'-like loop
    final pts = <Offset>[];
    for (int i = 0; i <= 24; i++) {
      final t = i / 24.0;
      final angle = t * math.pi * 1.75;
      final x = 100.0 + t * 24.0 + math.cos(angle) * 8.0;
      final y = 100.0 - math.sin(angle) * 11.0;
      pts.add(Offset(x, y));
    }
    return pts;
  }

  group('Auto-shapes on lift (ShapeRecognizer.recognizeOnLift)', () {
    test('evoruAutoShapeOnLift defaults to false', () {
      expect(stows.evoruAutoShapeOnLift.defaultValue, isFalse);
    });

    test('never converts when enabled is false', () {
      final line = makeStraightLine(const Offset(20, 50), const Offset(280, 52));
      final triangle = makeTriangle(
        const Offset(100, 20),
        const Offset(20, 180),
        const Offset(180, 180),
      );

      expect(
        ShapeRecognizer.recognizeOnLift(line, enabled: false),
        isNull,
        reason: 'Must never convert a line when auto-shapes on lift is OFF',
      );
      expect(
        ShapeRecognizer.recognizeOnLift(triangle, enabled: false),
        isNull,
        reason: 'Must never convert a triangle when auto-shapes on lift is OFF',
      );
    });

    test('converts a long straight line when enabled is true', () {
      final line = makeStraightLine(const Offset(20, 100), const Offset(240, 103));
      final detected = ShapeRecognizer.recognizeOnLift(line, enabled: true);

      expect(detected, isA<DetectedLine>());
    });

    test('converts a clear triangle when enabled is true', () {
      final triangle = makeTriangle(
        const Offset(150, 30),
        const Offset(60, 180),
        const Offset(240, 180),
      );
      final detected = ShapeRecognizer.recognizeOnLift(triangle, enabled: true);

      expect(detected, isA<DetectedPolygon>());
      expect((detected as DetectedPolygon).vertices, hasLength(3));
    });

    test('does NOT alter a tiny tap or cursive stroke when disabled', () {
      final cursive = makeCursiveLetterStroke();
      expect(
        ShapeRecognizer.recognizeOnLift(cursive, enabled: false),
        isNull,
        reason: 'Cursive handwriting is untouched when Auto-shapes is OFF',
      );
      final tinyTap = makeStraightLine(
        const Offset(100, 100),
        const Offset(110, 102),
        steps: 6,
      );
      expect(
        ShapeRecognizer.recognizeOnLift(tinyTap, enabled: true),
        isNull,
        reason: 'Tiny taps (< 18px) must never convert even in Shapes Mode',
      );
    });
  });
}
