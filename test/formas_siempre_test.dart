import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';

List<Offset> parabola(double w, double d,
    {bool down = false, double tilt = 0, double noise = 1.5, bool stems = false}) {
  final pts = <Offset>[];
  for (int i = 0; i <= 40; i++) {
    final x = -1 + 2 * i / 40;
    var y = d * x * x;
    if (stems && x.abs() > 0.8) y += (x.abs() - 0.8) * d * 1.2;
    final px = x * w / 2 + math.sin(i * 1.7) * noise;
    final py = (down ? -y : y) + math.cos(i * 2.3) * noise;
    pts.add(Offset(px * math.cos(tilt) - py * math.sin(tilt),
        px * math.sin(tilt) + py * math.cos(tilt)));
  }
  return pts;
}

List<Offset> seg(Offset a, Offset b, {double wobble = 2}) => [
      for (int i = 0; i <= 20; i++)
        Offset.lerp(a, b, i / 20)! +
            Offset(math.sin(i * 2.1) * wobble, math.cos(i * 1.3) * wobble),
    ];

void main() {
  group('parabola siempre', () {
    for (final (w, d) in [(220.0, 70.0), (160.0, 90.0), (120.0, 110.0), (300.0, 50.0)]) {
      test('auto ${w}x$d', () {
        expect(
            ShapeRecognizer.recognizeOnLift(parabola(w, d), enabled: true),
            isA<DetectedParabola>());
      });
    }
    test('invertida, inclinada, con tallos, zoom 2.59', () {
      expect(ShapeRecognizer.recognizeOnLift(parabola(200, 80, down: true), enabled: true),
          isA<DetectedParabola>());
      expect(ShapeRecognizer.recognizeOnLift(parabola(200, 80, tilt: 0.18), enabled: true),
          isA<DetectedParabola>());
      expect(ShapeRecognizer.recognizeOnLift(parabola(180, 80, stems: true), enabled: true),
          isA<DetectedParabola>());
      final small = parabola(200, 80).map((p) => p / 2.59).toList();
      expect(ShapeRecognizer.recognizeOnLift(small, enabled: true, scale: 2.59),
          isA<DetectedParabola>());
    });
    test('Modo Formas: u chica SI se convierte (sin filtro anti-letras)', () {
      expect(ShapeRecognizer.recognizeOnLift(parabola(36, 52), enabled: true),
          isA<DetectedParabola>());
    });
    test('manteniendo, parabola chica si', () {
      expect(ShapeRecognizer.recognize(parabola(90, 45)), isA<DetectedParabola>());
    });
  });

  group('flecha siempre', () {
    test('palo + V despareja y lejos', () {
      final m = ShapeRecognizer.tryRecognizeMultiStrokeArrow([
        seg(const Offset(0, 0), const Offset(220, 6)),
        [...seg(const Offset(196, -34), const Offset(238, 4)),
         ...seg(const Offset(238, 4), const Offset(202, 26)).skip(1)],
      ]);
      expect(m, isNotNull);
    });
    test('V primero, palo despues', () {
      final m = ShapeRecognizer.tryRecognizeMultiStrokeArrow([
        [...seg(const Offset(196, -34), const Offset(238, 4)),
         ...seg(const Offset(238, 4), const Offset(202, 26)).skip(1)],
        seg(const Offset(0, 0), const Offset(220, 6)),
      ]);
      expect(m, isNotNull);
    });
    test('palo + dos alas torcidas', () {
      final m = ShapeRecognizer.tryRecognizeMultiStrokeArrow([
        seg(const Offset(0, 0), const Offset(220, 0)),
        seg(const Offset(228, 2), const Offset(192, -30)),
        seg(const Offset(224, -2), const Offset(200, 22)),
      ]);
      expect(m, isNotNull);
      expect(m!.consumedStrokeCount, 3);
    });
    test('un solo trazo palo-alas', () {
      final pts = [
        ...seg(const Offset(0, 0), const Offset(220, 0)),
        ...seg(const Offset(220, 0), const Offset(190, -26)).skip(1),
        ...seg(const Offset(190, -26), const Offset(220, 0)).skip(1),
        ...seg(const Offset(220, 0), const Offset(192, 24)).skip(1),
      ];
      expect(ShapeRecognizer.recognizeOnLift(pts, enabled: true),
          isA<DetectedArrow>());
    });
  });

  group('handles costados', () {
    test('parabola: estirar costado X no mueve vertice ni otro costado', () {
      final p = EditableParabola(
          id: 'p', left: const Offset(0, 0), apex: const Offset(100, 80),
          right: const Offset(200, 0), color: const Color(0xFF000000),
          strokeWidth: 3);
      p.moveHandle(0, const Offset(-60, 0));
      expect(p.apex, const Offset(100, 80));
      expect(p.right, const Offset(200, 0));
      p.moveHandle(2, const Offset(280, 0));
      expect(p.left, const Offset(-60, 0));
      expect(p.apex, const Offset(100, 80));
    });
    test('flecha: estirar punta de ala espeja la otra (opcion espejo ON)', () {
      final a = EditableArrow(
          id: 'a', tail: const Offset(0, 0), tip: const Offset(220, 0),
          color: const Color(0xFF000000), strokeWidth: 3);
      expect(a.handles.length, 4);
      a.moveHandle(2, const Offset(170, -55), mirrorHandles: true);
      final (w1, w2) = a.wings;
      expect((w1 - a.tip).distance, closeTo((w2 - a.tip).distance, 0.01));
      expect(w1.dy, closeTo(-w2.dy, 0.01));
      expect((w1 - a.tip).distance, greaterThan(50));
      final clone = a.clone() as EditableArrow;
      expect(clone.headLen, a.headLen);
      expect(clone.wingAngleRad, a.wingAngleRad);
    });
    test('lapiz puede agarrar handle de costado', () {
      final c = EditableShapesController();
      final p = EditableParabola(
          id: 'p', left: const Offset(0, 0), apex: const Offset(100, 80),
          right: const Offset(200, 0), color: const Color(0xFF000000),
          strokeWidth: 3);
      c.addShape(p);
      expect(c.onPointerDown(const Offset(4, 3), 1.0, PointerDeviceKind.stylus),
          isTrue);
      expect(c.activeHandleIndex, 0);
    });
  });
}
