import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/flavor_config.dart';

List<Offset> _segment(Offset a, Offset b, {int steps = 10}) => [
  for (int i = 0; i <= steps; i++) Offset.lerp(a, b, i / steps)!,
];

double _angleDeg(Offset a, Offset b) {
  final cos =
      (a.dx * b.dx + a.dy * b.dy) / (a.distance * b.distance);
  return math.acos(cos.clamp(-1.0, 1.0)) * 180 / math.pi;
}

void _expectCanonicalArrow(Offset tail, Offset tip, {required bool square}) {
  final stroke = Stroke.createCanonicalArrow(
    tail: tail,
    tip: tip,
    color: const Color(0xFF000000),
    strokeWidth: 6,
    squareCaps: square,
    page: EditorPage(),
  );
  final geom = stroke.vectorArrowGeometry;
  expect(geom, isNotNull);
  final w1 = geom!.wing1 - geom.tip;
  final w2 = geom.wing2 - geom.tip;
  expect(w1.distance, closeTo(w2.distance, 1e-4));
  final u = (geom.tip - geom.start) / (geom.tip - geom.start).distance;
  final back = Offset(-u.dx, -u.dy);
  expect(_angleDeg(w1, back), closeTo(32, 0.05));
  expect(_angleDeg(w2, back), closeTo(32, 0.05));
  // Shaft retracted behind tip, even accounting for a square cap.
  final retract =
      (geom.tip - geom.retractedShaftEnd).dx * u.dx +
      (geom.tip - geom.retractedShaftEnd).dy * u.dy;
  expect(retract, greaterThan(3.0)); // > strokeWidth / 2
}

void main() {
  setUpAll(FlavorConfig.setup);

  group('Canonical arrow ±32°', () {
    test('crooked 1-stroke arrow pointing LEFT', () {
      final pts = <Offset>[
        ..._segment(const Offset(320, 100), const Offset(120, 104), steps: 14),
        // Long wing hugging the shaft, then short wide wing (the bug).
        ..._segment(const Offset(120, 104), const Offset(185, 88), steps: 6)
            .skip(1),
        ..._segment(const Offset(185, 88), const Offset(121, 103), steps: 4)
            .skip(1),
        ..._segment(const Offset(121, 103), const Offset(140, 140), steps: 4)
            .skip(1),
      ];
      final detected = ShapeRecognizer.recognizeOnLift(pts, enabled: true);
      expect(detected, isA<DetectedArrow>());
      final arrow = detected as DetectedArrow;
      expect(arrow.end.dx, lessThan(arrow.start.dx)); // points left
      _expectCanonicalArrow(arrow.start, arrow.end, square: true);
      _expectCanonicalArrow(arrow.start, arrow.end, square: false);
    });

    test('2-stroke shaft + V and 3-stroke shaft + wings, pointing left', () {
      final shaft = _segment(
        const Offset(340, 200),
        const Offset(140, 200),
        steps: 12,
      );
      final v = <Offset>[
        ..._segment(const Offset(185, 160), const Offset(138, 202), steps: 6),
        ..._segment(const Offset(138, 202), const Offset(168, 232), steps: 6)
            .skip(1),
      ];
      final m2 = ShapeRecognizer.tryRecognizeMultiStrokeArrow([shaft, v]);
      expect(m2, isNotNull);
      expect(m2!.consumedStrokeCount, 2);
      _expectCanonicalArrow(m2.tail, m2.tip, square: true);

      final wing1 = _segment(
        const Offset(138, 198),
        const Offset(190, 168),
        steps: 6,
      );
      final wing2 = _segment(
        const Offset(144, 204),
        const Offset(172, 238),
        steps: 6,
      );
      final m3 = ShapeRecognizer.tryRecognizeMultiStrokeArrow([
        shaft,
        wing1,
        wing2,
      ]);
      expect(m3, isNotNull);
      expect(m3!.consumedStrokeCount, 3);
      _expectCanonicalArrow(m3.tail, m3.tip, square: false);
    });

    test('EditableLine arrow wings are ±32° with retracted shaft', () {
      final arrow = EditableLine(
        id: 'a',
        start: const Offset(300, 100),
        end: const Offset(100, 100),
        color: const Color(0xFF000000),
        strokeWidth: 8,
        squareCaps: true,
        isArrow: true,
      );
      final (w1, w2) = arrow.computeArrowWings();
      expect(
        (w1 - arrow.end).distance,
        closeTo((w2 - arrow.end).distance, 1e-6),
      );
      // Reverse shaft is +X for a left-pointing arrow.
      expect(_angleDeg(w1 - arrow.end, const Offset(1, 0)), closeTo(32, 0.01));
      expect(_angleDeg(w2 - arrow.end, const Offset(1, 0)), closeTo(32, 0.01));
      expect(arrow.computeShaftEnd().dx, closeTo(100 + 8 * 0.55, 0.01));
    });
  });

  group('Parabola', () {
    List<Offset> parabolaPts({double scale = 1.0}) {
      final rnd = math.Random(7);
      return [
        for (int i = 0; i <= 40; i++)
          Offset(
            (i / 40 * 240) / scale,
            (150 - 120 * math.pow(i / 20 - 1, 2) +
                    (rnd.nextDouble() - 0.5) * 3) /
                scale,
          ),
      ];
    }

    test('y=x² with noise is fitted, not stolen as chevron', () {
      final detected = ShapeRecognizer.recognizeOnLift(
        parabolaPts(),
        enabled: true,
      );
      expect(detected, isA<DetectedParabola>());
      expect((detected as DetectedParabola).points.length, greaterThan(20));
    });

    test('same on-screen parabola works at 259% and 1000% zoom', () {
      for (final zoom in [2.59, 10.0]) {
        final detected = ShapeRecognizer.recognizeOnLift(
          parabolaPts(scale: zoom),
          enabled: true,
          scale: zoom,
        );
        expect(detected, isA<DetectedParabola>(), reason: 'zoom $zoom');
      }
    });


    test("letter 'u' is NOT a parabola in auto-on-lift, small parabola "
        'snaps on hold', () {
      // Handwritten u: vertical stems + round bottom, letter size and big.
      List<Offset> letterU(double w, double h) => [
            for (int i = 0; i <= 10; i++) Offset(0, h * 0.55 * i / 10),
            for (int i = 1; i <= 20; i++)
              Offset(w / 2 + w / 2 * math.cos(math.pi + i / 20 * math.pi),
                  h * 0.55 + h * 0.45 * math.sin(i / 20 * math.pi)),
            for (int i = 1; i <= 10; i++)
              Offset(w, h * 0.55 * (1 - i / 10)),
          ];
      for (final (w, h) in [(44.0, 60.0), (90.0, 110.0)]) {
        final detected =
            ShapeRecognizer.recognizeOnLift(letterU(w, h), enabled: true);
        expect(detected, isNot(isA<DetectedParabola>()),
            reason: 'u ${w}x$h must stay handwriting');
      }
      // Small intentional parabola: hold (explicit) snaps it...
      final small = [
        for (int i = 0; i <= 30; i++)
          Offset(i / 30 * 64, 28 * math.pow(i / 15 - 1, 2).toDouble()),
      ];
      expect(ShapeRecognizer.recognize(small), isA<DetectedParabola>());
      // ...auto-on-lift leaves it alone (below strict size gate).
      expect(ShapeRecognizer.recognizeOnLift(small, enabled: true),
          isNot(isA<DetectedParabola>()));
    });

    test('straight line and circle are not parabolas', () {
      final line = _segment(
        const Offset(0, 100),
        const Offset(240, 104),
        steps: 30,
      );
      expect(ShapeRecognizer.tryFitParabola(line), isNull);
      final circle = [
        for (int i = 0; i <= 48; i++)
          Offset(
            120 + 90 * math.cos(i / 48 * 2 * math.pi),
            120 + 90 * math.sin(i / 48 * 2 * math.pi),
          ),
      ];
      expect(ShapeRecognizer.tryFitParabola(circle), isNull);
    });
  });

  group('Sine wave sin(x)', () {
    List<Offset> sinePts({double periods = 1, double scale = 1.0}) {
      final rnd = math.Random(11);
      return [
        for (int i = 0; i <= 60; i++)
          Offset(
            (i / 60 * 280) / scale,
            (120 -
                    55 * math.sin(i / 60 * periods * 2 * math.pi) +
                    (rnd.nextDouble() - 0.5) * 3) /
                scale,
          ),
      ];
    }

    test('single-period sin(x) with noise is fitted', () {
      final detected = ShapeRecognizer.recognizeOnLift(
        sinePts(),
        enabled: true,
      );
      expect(detected, isA<DetectedSine>());
    });

    test('two periods at 259% zoom', () {
      final detected = ShapeRecognizer.recognizeOnLift(
        sinePts(periods: 2, scale: 2.59),
        enabled: true,
        scale: 2.59,
      );
      expect(detected, isA<DetectedSine>());
    });

    test('parabola and line are not sine waves', () {
      final parabola = [
        for (int i = 0; i <= 40; i++)
          Offset(i / 40 * 240, 150 - 120 * math.pow(i / 20 - 1, 2).toDouble()),
      ];
      expect(ShapeRecognizer.tryFitSineWave(parabola), isNull);
      final line = _segment(
        const Offset(0, 100),
        const Offset(280, 102),
        steps: 40,
      );
      expect(ShapeRecognizer.tryFitSineWave(line), isNull);
    });
  });
}
