import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';
import 'package:saber/data/flavor_config.dart';

void main() {
  setUpAll(FlavorConfig.setup);

  // Hand square: bowed sides, corner overshoot, and a closing gap
  // (starts partway along the top edge, stops short of the start).
  List<Offset> humanSquare() {
    final pts = <Offset>[];
    void edge(Offset a, Offset b, Offset bow) {
      for (int i = 0; i < 16; i++) {
        final t = i / 16;
        pts.add(Offset.lerp(a, b, t)! + bow * math.sin(t * math.pi));
      }
    }

    edge(const Offset(140, 100), const Offset(312, 104),
        const Offset(0, 14)); // top, overshoots right corner
    edge(const Offset(312, 104), const Offset(300, 300),
        const Offset(-16, 0)); // right, bowed in
    edge(const Offset(300, 300), const Offset(102, 292),
        const Offset(0, -15)); // bottom, bowed in
    edge(const Offset(102, 292), const Offset(100, 118),
        const Offset(15, 0)); // left, bowed in, stops short
    pts.add(const Offset(108, 104));
    return pts;
  }

  List<Offset> circle() => [
        for (int i = 0; i <= 48; i++)
          Offset(200 + 95 * math.cos(i / 48 * 2 * math.pi),
              200 + 95 * math.sin(i / 48 * 2 * math.pi)),
      ];

  test('human square converts on lift (stylus and finger)', () {
    expect(
      ShapeRecognizer.recognizeOnLift(humanSquare(), enabled: true),
      isA<DetectedRect>(),
    );
    expect(
      ShapeRecognizer.recognizeOnLift(humanSquare(),
          enabled: true, isTouch: true),
      isA<DetectedRect>(),
    );
  });

  test('noisy finger oval is not stolen as rect', () {
    // Uneven finger oval: radial wobble + uneven angular spacing,
    // the case where ShapeAI can drop under 0.68 and the geometric
    // fallback runs _fitRect before _tryFitOvalOrCircle. Corner
    // tolerance must stay under the circle's 0.146*diag corner
    // distance and the ellipse guard must reject it as rect.
    final pts = <Offset>[];
    for (int i = 0; i <= 36; i++) {
      final a = i / 36 * 2 * math.pi + 0.05 * math.sin(i * 2.7);
      final r = 1 + 0.055 * math.sin(i * 3.1) + 0.03 * math.cos(i * 5.3);
      pts.add(Offset(200 + 110 * r * math.cos(a), 200 + 85 * r * math.sin(a)));
    }
    final d = ShapeRecognizer.recognizeOnLift(pts,
        enabled: true, isTouch: true);
    expect(d, isNot(isA<DetectedRect>()));
    final d2 = ShapeRecognizer.recognizeOnLift(circle(),
        enabled: true, isTouch: true);
    expect(d2, isNot(isA<DetectedRect>()));
  });

  test('circle is not stolen as rect', () {
    final d = ShapeRecognizer.recognizeOnLift(circle(), enabled: true);
    expect(d, isNot(isA<DetectedRect>()));
  });

  test('failed closed scribble returns null so stroke stays erasable', () {
    // Open scribble that fits nothing: recognizer must say null and
    // the editor/whiteboard then commit the raw stroke (safety net
    // around the whole conversion), never a ghost.
    final pts = <Offset>[
      for (int i = 0; i <= 40; i++)
        Offset(100 + i * 4.0, 200 + 60 * math.sin(i * 0.9)),
    ];
    expect(ShapeRecognizer.recognizeOnLift(pts, enabled: true), isNull);
  });
}
