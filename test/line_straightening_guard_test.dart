import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';
import 'package:saber/data/tools/one_euro_filter.dart';

List<Offset> _linePts(Offset a, Offset b, int steps) => [
  for (int i = 0; i <= steps; i++)
    Offset(
      a.dx + (b.dx - a.dx) * (i / steps),
      a.dy + (b.dy - a.dy) * (i / steps),
    ),
];

void main() {
  group('Auto-straighten & ShapeRecognizer handwriting guards', () {
    test('short letter strokes (l, 1, t, -, /) are NEVER auto-straightened', () {
      // 30px vertical stem like 'l' or '1'
      final shortL = _linePts(const Offset(100, 100), const Offset(100, 130), 10);
      expect(Stroke.isGeometricallyLongStraightLine(shortL), isFalse);

      // 45px horizontal dash or crossbar of 't'
      final shortDash = _linePts(const Offset(100, 100), const Offset(145, 100), 12);
      expect(Stroke.isGeometricallyLongStraightLine(shortDash), isFalse);

      // 80px slanted slash (still below 120px auto-straighten threshold)
      final mediumSlash = _linePts(const Offset(100, 100), const Offset(155, 155), 16);
      expect(Stroke.isGeometricallyLongStraightLine(mediumSlash), isFalse);
    });

    test('curved handwriting strokes (even long ones) are NEVER auto-straightened', () {
      // 160px wide wave / cursive word stroke
      final cursive = [
        for (int i = 0; i <= 32; i++)
          Offset(100.0 + i * 5.0, 200.0 + math.sin(i * 0.45) * 18.0),
      ];
      expect(Stroke.isGeometricallyLongStraightLine(cursive), isFalse);

      // 140px arc / letter 'C'
      final arc = [
        for (int i = 0; i <= 24; i++)
          Offset(
            200.0 + math.cos(0.4 + i * 0.1) * 70.0,
            200.0 + math.sin(0.4 + i * 0.1) * 70.0,
          ),
      ];
      expect(Stroke.isGeometricallyLongStraightLine(arc), isFalse);
    });

    test('long intentional straight line (>= 120px) is accepted', () {
      final longUnderline = _linePts(
        const Offset(100, 300),
        const Offset(280, 302),
        24,
      );
      expect(Stroke.isGeometricallyLongStraightLine(longUnderline), isTrue);
    });

    test('ShapeRecognizer rejects tiny strokes (< 18px) and small loops (< 60px)', () {
      // Tiny 12px tick (< holdToSnapMinLineLenPx = 18px)
      final smallL = _linePts(const Offset(50, 50), const Offset(50, 62), 10);
      expect(ShapeRecognizer.recognize(smallL), isNull);

      // Small 30px 'o'
      final smallO = [
        for (int i = 0; i <= 20; i++)
          Offset(
            100.0 + math.cos(i * 2 * math.pi / 20) * 15.0,
            100.0 + math.sin(i * 2 * math.pi / 20) * 15.0,
          ),
      ];
      expect(ShapeRecognizer.recognize(smallO), isNull);
    });

    test('native pen defaults have zero stabilization and minimal streamline for hand fidelity', () {
      for (final kind in TunablePenKind.values) {
        final native = PenStrokeTuning.nativeDefaultsFor(kind);
        expect(native.stabilization, equals(0.0));
        expect(native.streamline, lessThanOrEqualTo(0.05));
        expect(native.smoothing, lessThanOrEqualTo(0.10));
      }
    });
  });
}
