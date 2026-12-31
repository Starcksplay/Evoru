import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';
import 'package:saber/data/prefs.dart';

List<Offset> seg(Offset a, Offset b, {double wobble = 1.5}) => [
      for (int i = 0; i <= 20; i++)
        Offset.lerp(a, b, i / 20)! +
            Offset(math.sin(i * 2.1) * wobble, math.cos(i * 1.3) * wobble),
    ];

List<Offset> chevron(Offset arm1, Offset tip, Offset arm2) => [
      ...seg(arm1, tip),
      ...seg(tip, arm2).skip(1),
    ];

/// Letter 'u': vertical stems + flat-ish bottom.
List<Offset> letterU(double w, double h) {
  final pts = <Offset>[];
  for (int i = 0; i <= 12; i++) {
    pts.add(Offset(0, h * i / 12)); // left stem down
  }
  for (int i = 1; i <= 16; i++) {
    final t = i / 16;
    pts.add(Offset(w * t, h - 6 * math.sin(t * math.pi))); // bottom
  }
  for (int i = 1; i <= 12; i++) {
    pts.add(Offset(w, h - h * i / 12)); // right stem up
  }
  return pts;
}

List<Offset> parabolaPts(double w, double d, {double cx = 0, double top = 0}) => [
      for (int i = 0; i <= 40; i++)
        () {
          final x = -1 + 2 * i / 40;
          return Offset(cx + x * w / 2, top + d * (1 - x * x));
        }(),
    ];

void main() {
  group('1. flecha solo dentro de 5 segundos y cerca', () {
    final shaft = seg(const Offset(0, 0), const Offset(220, 0));
    final head = chevron(
        const Offset(192, -28), const Offset(224, 0), const Offset(192, 28));
    final t0 = DateTime(2026, 12, 31, 2, 0, 0);

    test('palo + <- cerca, dentro de 5 s: flecha', () {
      final m = ShapeRecognizer.tryRecognizeMultiStrokeArrow(
        [shaft, head],
        strokeTimes: [t0, t0.add(const Duration(seconds: 3))],
      );
      expect(m, isNotNull);
    });

    test('linea al lado de un < viejo (mas de 5 s): no', () {
      final m = ShapeRecognizer.tryRecognizeMultiStrokeArrow(
        [head, shaft],
        strokeTimes: [t0, t0.add(const Duration(seconds: 30))],
      );
      expect(m, isNull);
    });

    test('sin timestamp (tinta vieja cargada): no', () {
      final m = ShapeRecognizer.tryRecognizeMultiStrokeArrow(
        [shaft, head],
        strokeTimes: [null, t0],
      );
      expect(m, isNull);
    });

    test('linea lejos del <: no, aunque sea enseguida', () {
      final farShaft = seg(const Offset(0, 160), const Offset(220, 160));
      final m = ShapeRecognizer.tryRecognizeMultiStrokeArrow(
        [farShaft, head],
        strokeTimes: [t0, t0.add(const Duration(seconds: 1))],
      );
      expect(m, isNull);
    });
  });

  group('2. opcion espejo, default apagada', () {
    test('default apagada en prefs', () {
      expect(stows.evoruMirrorShapeHandles.value, isFalse);
    });

    test('flecha: sin espejo se mueve solo una punta del <', () {
      final a = EditableArrow(
          id: 'a',
          tail: const Offset(0, 0),
          tip: const Offset(220, 0),
          color: const Color(0xFF000000),
          strokeWidth: 3);
      final (_, w2before) = a.wings;
      a.moveHandle(2, const Offset(160, -60)); // mirrorHandles defaults false
      final (w1, w2) = a.wings;
      expect((w1 - a.tip).distance, greaterThan(60));
      expect(w2, w2before); // other wing untouched
    });

    test('flecha: con espejo se mueven las dos juntas', () {
      final a = EditableArrow(
          id: 'a',
          tail: const Offset(0, 0),
          tip: const Offset(220, 0),
          color: const Color(0xFF000000),
          strokeWidth: 3);
      a.moveHandle(2, const Offset(160, -60), mirrorHandles: true);
      final (w1, w2) = a.wings;
      expect((w1 - a.tip).distance, closeTo((w2 - a.tip).distance, 0.01));
      expect(w1.dy, closeTo(-w2.dy, 0.01));
    });

    test('parabola: sin espejo costados independientes, con espejo sincronizados',
        () {
      EditableParabola make() => EditableParabola(
          id: 'p',
          left: const Offset(0, 0),
          apex: const Offset(100, 80),
          right: const Offset(200, 0),
          color: const Color(0xFF000000),
          strokeWidth: 3);
      final p1 = make();
      p1.moveHandle(0, const Offset(-60, 0));
      expect(p1.right, const Offset(200, 0));
      final p2 = make();
      p2.moveHandle(0, const Offset(-60, 0), mirrorHandles: true);
      expect(p2.right.dx, closeTo(260, 0.01));
      expect(p2.right.dy, closeTo(0, 0.01));
    });
  });

  group('3. Modo Formas: u se convierte, parabola simetrica', () {
    test('u con autoformas prendido se hace parabola (Modo Formas)', () {
      for (final (w, h) in [(44.0, 60.0), (90.0, 110.0), (140.0, 150.0)]) {
        expect(
          ShapeRecognizer.recognizeOnLift(letterU(w, h), enabled: true),
          isA<DetectedParabola>(),
          reason: 'u ${w}x$h',
        );
      }
    });

    test('parabola de verdad en automatico si', () {
      expect(
        ShapeRecognizer.recognizeOnLift(parabolaPts(200, 80), enabled: true),
        isA<DetectedParabola>(),
      );
    });

    test('parabola asimetrica: el lado chico se alarga al grande', () {
      // Apex off-center: left side 60, right side 140.
      // Hand-drawn: apex at x=0, left side 60 wide, right side 140,
      // both endpoints at the same height.
      final pts = <Offset>[];
      for (int i = 0; i <= 40; i++) {
        final x = -60 + 200 * i / 40;
        final side = x < 0 ? 60.0 : 140.0;
        pts.add(Offset(x, 80 * (1 - (x / side) * (x / side))));
      }
      final d = ShapeRecognizer.tryFitParabola(pts);
      expect(d, isNotNull);
      final left = d!.points.first;
      final right = d.points.last;
      final apex = d.points.reduce((a, b) => a.dy > b.dy ? a : b);
      expect((apex.dx - left.dx).abs(),
          closeTo((right.dx - apex.dx).abs(), 2.0));
      expect(left.dy, closeTo(right.dy, 2.0));
    });
  });

  group('4. dos parabolas conectadas y tachado', () {
    test('conectar parabola con otra: union es maximo con handle', () {
      final c = EditableShapesController();
      final p1 = EditableParabola(
          id: 'p1',
          left: const Offset(0, 0),
          apex: const Offset(100, 80),
          right: const Offset(200, 0),
          color: const Color(0xFF000000),
          strokeWidth: 3);
      c.addShape(p1);
      final p2 = EditableParabola(
          id: 'p2',
          left: const Offset(204, 2),
          apex: const Offset(304, 82),
          right: const Offset(404, 2),
          color: const Color(0xFF000000),
          strokeWidth: 3);
      final connected = c.tryConnectParabola(p2, tolerance: 40, id: 's1');
      expect(connected, isNotNull);
      final (sine, removed) = connected!;
      expect(removed.id, 'p1');
      // left, apex1, junction, apex2, right
      expect(sine.handles.length, 5);
      final junction = sine.handles[2];
      expect(junction.dx, closeTo(202, 3));
      expect(junction.dy, closeTo(1, 3)); // top = local maximum
      // Junction handle is draggable and curve passes through it.
      sine.moveHandle(2, const Offset(202, -30));
      expect(sine.handles[2], const Offset(202, -30));
      expect(
          sine.samplePoints().any((q) => (q - const Offset(202, -30)).distance < 1),
          isTrue);
      // Survives save/load.
      final restored = EditableShape.fromJson(sine.toJson()) as EditableSine;
      expect(restored.handles.length, 5);
      expect(restored.extrema.length, 3);
    });

    test('una sola trazo ∪∪ se reconoce con union', () {
      final pts = [
        ...parabolaPts(180, 70, cx: 90),
        ...parabolaPts(180, 70, cx: 270).skip(1),
      ];
      final d = ShapeRecognizer.recognizeOnLift(pts, enabled: true);
      expect(d, isA<DetectedSine>());
      final shape = EditableSine.fromPoints(
          id: 's',
          points: (d as DetectedSine).points,
          color: const Color(0xFF000000),
          strokeWidth: 3);
      expect(shape.extrema.length, 3);
      expect(shape.handles.length, 5);
    });

    test('tachado para borrar no se convierte en sinusoide ni parabola', () {
      // Rapid back-and-forth scribble over a word.
      final pts = <Offset>[];
      for (int i = 0; i <= 120; i++) {
        final t = i / 120;
        pts.add(Offset(200 * (0.5 - 0.5 * math.cos(t * math.pi * 10)),
            30 * math.sin(t * math.pi * 10)));
      }
      expect(ShapeRecognizer.isScratchLike(pts), isTrue);
      expect(ShapeRecognizer.recognizeOnLift(pts, enabled: true), isNull);
      // Tight vertical zigzag.
      final zig = <Offset>[
        for (int i = 0; i <= 60; i++)
          Offset(i * 4.0, (i % 2 == 0) ? 0 : 60),
      ];
      expect(ShapeRecognizer.recognizeOnLift(zig, enabled: true),
          isNot(isA<DetectedSine>()));
    });
  });
}
