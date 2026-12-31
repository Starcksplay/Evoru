import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:material_ui/material_ui.dart' hide Color;
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';
import 'package:saber/data/tools/select.dart';
import 'package:sbn/has_size.dart';
import 'package:sbn/tool_id.dart';

Stroke _rotStroke(List<Offset> pts) => Stroke(
      color: _black,
      pressureEnabled: false,
      options: StrokeOptions(size: 4),
      pageIndex: 0,
      page: const HasSize(Size(1000, 1000)),
      toolId: ToolId.fountainPen,
    )..addPoints(pts);

// Tests de los puntos 4 y 5 (retroceso al desconectar flecha con
// doble toque + llave { realista). Archivo extensible: los helpers
// de arriba son compartidos y cada punto tiene su grupo; otros
// grupos se agregan dentro de main() sin tocar estos.

const _black = Color(0xFF000000);

/// Densifica una polilínea de puntos "a mano" y le agrega temblor
/// determinístico. Los delimitadores de este archivo se dibujan
/// así, nunca desde `EditableDelimiter.samplePoints()`: reconocer
/// el propio modelo no prueba nada sobre la mano real.
List<Offset> handStroke(List<Offset> pts, {double noise = 0.8}) {
  final out = <Offset>[];
  var i = 0;
  for (int s = 0; s < pts.length - 1; s++) {
    for (int k = 0; k < 20; k++) {
      final p = Offset.lerp(pts[s], pts[s + 1], k / 20)!;
      out.add(p + Offset(math.sin(i * 1.7) * noise, math.cos(i * 2.3) * noise));
      i++;
    }
  }
  out.add(pts.last);
  return out;
}

void doubleTapAt(EditableShapesController ctrl, Offset at,
    {double zoom = 1.0}) {
  ctrl.onPointerDown(at, zoom, PointerDeviceKind.touch);
  ctrl.onPointerDown(at, zoom, PointerDeviceKind.touch);
  ctrl.onPointerUp();
}

/// Flecha de dos piezas ya enlazada: palo [start]->[tip] y cabeza
/// '<' natural con el pico en [tip]. Devuelve (ctrl, shaft, head).
(EditableShapesController, EditableLine, EditableChevron) linkedArrow({
  Offset start = const Offset(0, 100),
  Offset tip = const Offset(200, 100),
}) {
  final ctrl = EditableShapesController();
  final shaft = EditableLine(
    id: 'shaft',
    start: start,
    end: tip,
    color: _black,
    strokeWidth: 3,
  );
  final head = EditableChevron(
    id: 'head',
    arm1: tip + const Offset(-34, -30),
    tip: tip,
    arm2: tip + const Offset(-28, 34),
    color: _black,
    strokeWidth: 3,
  );
  ctrl.shapes.addAll([shaft, head]);
  ctrl.linkArrowPieces(shaft, head);
  expect(shaft.end, head.tip);
  expect(shaft.linkId, head.linkId);
  return (ctrl, shaft, head);
}

void main() {
  group('punto 4: retroceso del palo al desconectar con doble toque', () {
    test('desconecta y retrae shaft.end 15/zoom; cabeza y start quietos',
        () {
      final (ctrl, shaft, head) = linkedArrow();
      final arm1 = head.arm1;
      final arm2 = head.arm2;

      doubleTapAt(ctrl, head.tip);

      expect(head.linkId, isNull);
      expect(shaft.linkId, isNull);
      // Palo de 200 a zoom 1: retrocede min(15, 200*0.20) = 15.
      expect(shaft.end, const Offset(185, 100));
      expect((head.tip - shaft.end).distance, closeTo(15, 1e-9));
      expect(shaft.start, const Offset(0, 100));
      expect(head.tip, const Offset(200, 100));
      expect(head.arm1, arm1);
      expect(head.arm2, arm2);
    });

    test('reconectar con doble toque devuelve shaft.end == head.tip', () {
      final (ctrl, shaft, head) = linkedArrow();
      final arm1 = head.arm1;
      final arm2 = head.arm2;

      doubleTapAt(ctrl, head.tip);
      expect(shaft.linkId, isNull);
      expect(shaft.end, isNot(head.tip));

      // La brecha de 15 queda dentro de la tolerancia de reconexión
      // (32/zoom): el doble toque en el pico vuelve a enlazar.
      doubleTapAt(ctrl, head.tip);
      expect(head.linkId, isNotNull);
      expect(shaft.linkId, head.linkId);
      expect(shaft.end, head.tip);
      expect(head.arm1, arm1);
      expect(head.arm2, arm2);
    });

    test('el retroceso escala con el zoom: 15/zoom', () {
      final (ctrl2, shaft2, head2) = linkedArrow();
      expect(ctrl2.unlinkArrowPieces(head2, zoom: 2.0), isTrue);
      expect(shaft2.end.dx, closeTo(200 - 7.5, 1e-9));
      expect(shaft2.end.dy, 100);

      final (ctrl05, shaft05, head05) = linkedArrow();
      expect(ctrl05.unlinkArrowPieces(shaft05, zoom: 0.5), isTrue);
      expect(shaft05.end.dx, closeTo(200 - 30, 1e-9));
      expect(head05.tip, const Offset(200, 100));
    });

    test('palo corto: manda el tope del 20% del largo', () {
      final (ctrl, shaft, head) = linkedArrow(
        start: const Offset(150, 100),
        tip: const Offset(200, 100),
      );
      // Largo 50 a zoom 1: min(15, 50*0.20) = 10, no 15.
      doubleTapAt(ctrl, head.tip);
      expect(shaft.end, const Offset(190, 100));
      expect(shaft.start, const Offset(150, 100));
    });

    test('retrae a lo largo del palo, también en diagonal', () {
      final (ctrl, shaft, head) = linkedArrow(
        start: Offset.zero,
        tip: const Offset(120, 90), // largo 150, dirección (0.8, 0.6)
      );
      expect(ctrl.unlinkArrowPieces(head), isTrue);
      expect(shaft.end.dx, closeTo(120 - 0.8 * 15, 1e-9));
      expect(shaft.end.dy, closeTo(90 - 0.6 * 15, 1e-9));
      expect(shaft.start, Offset.zero);
      expect(head.tip, const Offset(120, 90));
    });

    test('sin pareja no desconecta ni mueve nada', () {
      final ctrl = EditableShapesController();
      final lone = EditableLine(
        id: 'lone',
        start: const Offset(0, 0),
        end: const Offset(100, 0),
        color: _black,
        strokeWidth: 3,
      );
      ctrl.shapes.add(lone);
      expect(ctrl.unlinkArrowPieces(lone), isFalse);
      expect(lone.end, const Offset(100, 0));
    });
  });

  group('punto 5: delimitadores a mano alzada realista', () {
    // Llave { escrita como se escribe: ganchos horizontales en las
    // puntas, lomo plano y pico corrido a t ~= 0.42 (no centrado).
    const braceHand = [
      Offset(101, 19),
      Offset(92, 19.5),
      Offset(86, 23),
      Offset(84.5, 32),
      Offset(85, 44),
      Offset(83, 56),
      Offset(76, 65),
      Offset(70, 70.5), // pico: t = (70.5-19)/120 ~= 0.43
      Offset(77, 78),
      Offset(84, 88),
      Offset(85.5, 102),
      Offset(85, 116),
      Offset(87, 128),
      Offset(93, 136),
      Offset(101, 139),
    ];

    test('llave { con pico en t=0.42 y ganchos horizontales', () {
      final pts = handStroke(braceHand, noise: 0.7);
      final d = ShapeRecognizer.tryFitDelimiter(pts, shapesMode: true);
      expect(d, isNotNull);
      expect(d!.kind, DelimiterKind.brace);
      expect(d.depth, greaterThan(0)); // pico a la izquierda: {

      final lifted = ShapeRecognizer.recognizeOnLift(pts, enabled: true);
      expect(lifted, isA<DetectedDelimiter>());
      expect((lifted as DetectedDelimiter).kind, DelimiterKind.brace);
    });

    test('llave } espejo y llave dibujada de abajo hacia arriba', () {
      final mirror = handStroke(
        [for (final p in braceHand) Offset(200 - p.dx, p.dy)],
        noise: 0.7,
      );
      final dMirror =
          ShapeRecognizer.tryFitDelimiter(mirror, shapesMode: true);
      expect(dMirror?.kind, DelimiterKind.brace);
      expect(dMirror!.depth, lessThan(0));

      final reversed = handStroke(braceHand.reversed.toList(), noise: 0.7);
      final dReversed =
          ShapeRecognizer.tryFitDelimiter(reversed, shapesMode: true);
      expect(dReversed?.kind, DelimiterKind.brace);
    });

    test('llave con pico bien corrido (t ~= 0.33) también entra', () {
      const bracePeak33 = [
        Offset(101, 19),
        Offset(92, 19.5),
        Offset(86, 23),
        Offset(84.5, 32),
        Offset(84, 44),
        Offset(78, 51),
        Offset(70, 59), // pico: t = (59-19)/120 ~= 0.33
        Offset(78, 69),
        Offset(84.5, 83),
        Offset(85, 116),
        Offset(87, 128),
        Offset(93, 136),
        Offset(101, 139),
      ];
      final d = ShapeRecognizer.tryFitDelimiter(
        handStroke(bracePeak33, noise: 0.7),
        shapesMode: true,
      );
      expect(d?.kind, DelimiterKind.brace);
    });

    test('corchete [ con temblor y esquinas redondeadas, ambos lados', () {
      const bracketHand = [
        Offset(100, 20),
        Offset(90, 20.5),
        Offset(82, 22),
        Offset(78.5, 27), // esquina redondeada, no ángulo vivo
        Offset(78, 40),
        Offset(79, 70),
        Offset(78, 105),
        Offset(78.5, 128),
        Offset(82, 136),
        Offset(90, 139),
        Offset(100, 140),
      ];
      final left = ShapeRecognizer.tryFitDelimiter(
        handStroke(bracketHand, noise: 1.1),
        shapesMode: true,
      );
      expect(left?.kind, DelimiterKind.bracket);
      expect(left!.depth, greaterThan(0));

      final right = ShapeRecognizer.tryFitDelimiter(
        handStroke(
          [for (final p in bracketHand) Offset(200 - p.dx, p.dy)],
          noise: 1.1,
        ),
        shapesMode: true,
      );
      expect(right?.kind, DelimiterKind.bracket);
      expect(right!.depth, lessThan(0));
    });

    test('paréntesis ( humano, ambos lados, sin volverse llave', () {
      const parenHand = [
        Offset(101, 20),
        Offset(92, 27),
        Offset(84, 42),
        Offset(79, 62),
        Offset(77.5, 82),
        Offset(80, 104),
        Offset(86, 122),
        Offset(94, 134),
        Offset(101, 140),
      ];
      final left = ShapeRecognizer.tryFitDelimiter(
        handStroke(parenHand, noise: 0.9),
        shapesMode: true,
      );
      expect(left?.kind, DelimiterKind.paren);
      expect(left!.depth, greaterThan(0));

      final right = ShapeRecognizer.tryFitDelimiter(
        handStroke(
          [for (final p in parenHand) Offset(200 - p.dx, p.dy)],
          noise: 0.9,
        ),
        shapesMode: true,
      );
      expect(right?.kind, DelimiterKind.paren);
      expect(right!.depth, lessThan(0));
    });

    group('negativos: no robar C / L / < / parábolas / sin(x)', () {
      void expectNoDelimiter(List<Offset> pts, String name) {
        expect(
          ShapeRecognizer.tryFitDelimiter(pts, shapesMode: true),
          isNull,
          reason: '$name no debe convertirse en delimitador',
        );
      }

      test('C con ganchos y C plena no son paréntesis', () {
        expectNoDelimiter(
          handStroke(const [
            Offset(108, 38),
            Offset(96, 24),
            Offset(82, 26),
            Offset(74, 45),
            Offset(72, 80),
            Offset(76, 112),
            Offset(88, 130),
            Offset(104, 128),
            Offset(110, 116),
          ], noise: 0.7),
          'C con ganchos',
        );
        expectNoDelimiter(
          handStroke(const [
            Offset(104, 26),
            Offset(88, 30),
            Offset(78, 52),
            Offset(76, 80),
            Offset(80, 108),
            Offset(92, 128),
            Offset(104, 134),
          ], noise: 0.7),
          'C plena',
        );
      });

      test('L no es corchete ni llave', () {
        expectNoDelimiter(
          handStroke(const [
            Offset(85, 20),
            Offset(84, 70),
            Offset(85, 132),
            Offset(92, 137),
            Offset(116, 138),
          ], noise: 0.7),
          'L',
        );
      });

      test('< profundo, playo y asimétrico sigue siendo chevron', () {
        expectNoDelimiter(
          handStroke(
              const [Offset(90, 20), Offset(30, 80), Offset(90, 140)],
              noise: 1.0),
          '< profundo',
        );
        expectNoDelimiter(
          handStroke(
              const [Offset(100, 20), Offset(70, 80), Offset(100, 140)],
              noise: 1.0),
          '< playo',
        );
        expectNoDelimiter(
          handStroke(
              const [Offset(95, 20), Offset(48, 70), Offset(95, 140)],
              noise: 1.0),
          '< asimétrico',
        );
        final lifted = ShapeRecognizer.recognizeOnLift(
          handStroke(
              const [Offset(90, 20), Offset(30, 80), Offset(90, 140)],
              noise: 1.0),
          enabled: true,
        );
        expect(lifted, isA<DetectedChevron>());
      });

      test('parábolas: ratio >= 0.34 firme, y la playa tampoco', () {
        // De costado, depth/span = 41/120 ~= 0.34.
        expectNoDelimiter(
          [
            for (int i = 0; i <= 40; i++)
              Offset(
                100 - 41 * (1 - math.pow(i / 20 - 1, 2).toDouble()),
                20.0 + i * 3,
              ),
          ],
          'parábola de costado ratio 0.34',
        );
        // De costado, depth/span = 30/120 = 0.25.
        expectNoDelimiter(
          [
            for (int i = 0; i <= 40; i++)
              Offset(
                100 - 30 * (1 - math.pow(i / 20 - 1, 2).toDouble()),
                20.0 + i * 3,
              ),
          ],
          'parábola de costado ratio 0.25',
        );
        // En U, depth/span = 45/90 = 0.50: sigue siendo parábola.
        final u = [
          for (int i = 0; i <= 40; i++)
            Offset(100 + (i / 40 - 0.5) * 90,
                70 + 45 * math.pow(i / 20 - 1, 2).toDouble()),
        ];
        expectNoDelimiter(u, 'parábola en U ratio 0.50');
        expect(
          ShapeRecognizer.recognizeOnLift(u, enabled: true),
          isA<DetectedParabola>(),
        );
      });

      test('sin(x) completo y medio seno no son delimitadores', () {
        final sine = [
          for (int i = 0; i <= 40; i++)
            Offset(20.0 + i * 4, 80 + 28 * math.sin(i / 40 * 2 * math.pi)),
        ];
        expectNoDelimiter(sine, 'sin(x)');
        expect(
          ShapeRecognizer.recognizeOnLift(sine, enabled: true),
          isNot(isA<DetectedDelimiter>()),
        );
        // Arco de medio seno: hombros ~0.53, panza suave.
        expectNoDelimiter(
          [
            for (int i = 0; i <= 40; i++)
              Offset(100 - 26 * math.sin(i / 40 * math.pi), 20.0 + i * 3),
          ],
          'medio seno',
        );
      });
    });
  });


  group('delimitadores a mano real (recalibrado beta.21)', () {
    List<Offset> circularParen(double ratio) => [
          for (int i = 0; i <= 60; i++)
            Offset(
              100 -
                  120 *
                      ratio *
                      math.sqrt(
                          math.max(0.0, 1 - math.pow(i / 30 - 1, 2))),
              20.0 + i * 2,
            ),
        ];

    test('paréntesis arco circular puro ratio 0.12/0.16/0.22/0.28', () {
      for (final ratio in [0.12, 0.16, 0.22, 0.28]) {
        final d = ShapeRecognizer.tryFitDelimiter(circularParen(ratio),
            shapesMode: true);
        expect(d?.kind, DelimiterKind.paren, reason: 'ratio $ratio');
        final lifted = ShapeRecognizer.recognizeOnLift(circularParen(ratio),
            enabled: true);
        expect(lifted, isA<DetectedDelimiter>(), reason: 'ratio $ratio');
        expect((lifted as DetectedDelimiter).kind, DelimiterKind.paren);
      }
    });

    // Llave como dos curvas S suaves, sin lomo plano: hombros ~0.48
    // de la profundidad y pico central.
    List<Offset> braceS(double ratio, {double peak = 0.5}) {
      double g(double tt) {
        final s = tt < 0.5 ? tt : 1 - tt;
        return s < 0.25
            ? 0.48 * math.sin(s / 0.25 * math.pi / 2)
            : 0.48 + 0.52 * math.pow((s - 0.25) / 0.25, 1.5).toDouble();
      }

      return [
        for (int i = 0; i <= 80; i++)
          Offset(
            100 -
                120 *
                    ratio *
                    g(i / 80 <= peak
                        ? i / 80 / peak * 0.5
                        : 0.5 + 0.5 * (i / 80 - peak) / (1 - peak)),
            20.0 + i * 1.5,
          ),
      ];
    }

    test('llave S suave, ancha ratio 0.38 y ganchos horizontales', () {
      for (final pts in [braceS(0.25), braceS(0.38), braceS(0.25, peak: 0.42)]) {
        final d =
            ShapeRecognizer.tryFitDelimiter(pts, shapesMode: true);
        expect(d?.kind, DelimiterKind.brace);
      }
      final hooks = handStroke(const [
        Offset(100, 20),
        Offset(84, 21),
        Offset(80, 28),
        Offset(82, 45),
        Offset(80, 60),
        Offset(70, 80),
        Offset(80, 100),
        Offset(82, 115),
        Offset(80, 132),
        Offset(84, 139),
        Offset(100, 140),
      ], noise: 0.7);
      expect(
        ShapeRecognizer.tryFitDelimiter(hooks, shapesMode: true)?.kind,
        DelimiterKind.brace,
      );
    });

    test('corchete rápido esquinas redondeadas y matriz 2x2 ratio 0.48',
        () {
      final rounded = handStroke(const [
        Offset(100, 20),
        Offset(88, 20),
        Offset(80, 24),
        Offset(76, 34),
        Offset(75, 55),
        Offset(76, 85),
        Offset(75, 110),
        Offset(77, 128),
        Offset(83, 137),
        Offset(92, 140),
        Offset(100, 140),
      ], noise: 1.0);
      expect(
        ShapeRecognizer.tryFitDelimiter(rounded, shapesMode: true)?.kind,
        DelimiterKind.bracket,
      );
      final matrix = handStroke(const [
        Offset(100, 40),
        Offset(80, 40),
        Offset(68, 45),
        Offset(62, 56),
        Offset(61.6, 80),
        Offset(62, 104),
        Offset(68, 115),
        Offset(80, 120),
        Offset(100, 120),
      ], noise: 0.8);
      expect(
        ShapeRecognizer.tryFitDelimiter(matrix, shapesMode: true)?.kind,
        DelimiterKind.bracket,
      );
    });

    test('negativos intactos: < L C sin(x) tachado parábolas', () {
      void noDelim(List<Offset> pts, String name) => expect(
            ShapeRecognizer.tryFitDelimiter(pts, shapesMode: true),
            isNull,
            reason: name,
          );
      noDelim(
          handStroke(const [Offset(100, 20), Offset(70, 80), Offset(100, 140)],
              noise: 1.0),
          '<');
      noDelim(
          handStroke(const [
            Offset(85, 20),
            Offset(84, 70),
            Offset(85, 132),
            Offset(92, 137),
            Offset(116, 138),
          ], noise: 0.7),
          'L');
      noDelim(
          handStroke(const [
            Offset(104, 26),
            Offset(88, 30),
            Offset(78, 52),
            Offset(76, 80),
            Offset(80, 108),
            Offset(92, 128),
            Offset(104, 134),
          ], noise: 0.7),
          'C');
      noDelim(
          [
            for (int i = 0; i <= 40; i++)
              Offset(20.0 + i * 4, 80 + 28 * math.sin(i / 40 * 2 * math.pi)),
          ],
          'sin(x)');
      // Tachado ida y vuelta: nunca delimitador ni forma al soltar.
      final scratch = handStroke(const [
        Offset(30, 80),
        Offset(130, 74),
        Offset(34, 86),
        Offset(132, 78),
        Offset(36, 90),
        Offset(128, 84),
      ], noise: 0.5);
      noDelim(scratch, 'tachado');
      expect(ShapeRecognizer.recognizeOnLift(scratch, enabled: true),
          isNot(isA<DetectedDelimiter>()));
      for (final ratio in [0.30, 0.50]) {
        final parabola = [
          for (int i = 0; i <= 60; i++)
            Offset(20.0 + i * 2,
                20 + 120 * ratio * (1 - math.pow(i / 30 - 1, 2).toDouble())),
        ];
        noDelim(parabola, 'parábola ∪ ratio $ratio');
        expect(ShapeRecognizer.recognizeOnLift(parabola, enabled: true),
            isA<DetectedParabola>(),
            reason: 'parábola ∪ ratio $ratio');
      }
    });
  });

  // Otros grupos (puntos siguientes) se agregan acá.
  group('rotation', () {
    test('stroke rotateAround 90/360 preserves dimensions', () {
      final s = _rotStroke([const Offset(0, 0), const Offset(100, 0)]);
      s.rotateAround(Offset.zero, math.pi / 2);
      expect(s.points.last.x, closeTo(0, 1e-6));
      expect(s.points.last.y, closeTo(100, 1e-6));
      s.rotateAround(Offset.zero, math.pi * 1.5);
      expect(s.points.last.x, closeTo(100, 1e-6));
      expect(s.points.last.y, closeTo(0, 1e-6));
    });

    test('all editable shapes rotate and round-trip JSON', () {
      final shapes = <EditableShape>[
        EditableLine(
            id: 'l',
            start: const Offset(0, 0),
            end: const Offset(100, 0),
            color: _black,
            strokeWidth: 3),
        EditableChevron(
            id: 'c',
            arm1: const Offset(80, -20),
            tip: const Offset(100, 0),
            arm2: const Offset(80, 20),
            color: _black,
            strokeWidth: 3)
          ..linkId = 'link1',
        EditableArrow(
            id: 'a',
            tail: const Offset(0, 50),
            tip: const Offset(100, 50),
            color: _black,
            strokeWidth: 3),
        EditableRect(
            id: 'r',
            rect: const Rect.fromLTWH(0, 0, 100, 40),
            color: _black,
            strokeWidth: 3),
        EditableOval(
            id: 'o',
            rect: const Rect.fromLTWH(0, 0, 100, 40),
            color: _black,
            strokeWidth: 3),
        EditablePolygon(
            id: 'p',
            vertices: [
              const Offset(0, 0),
              const Offset(100, 0),
              const Offset(50, 80)
            ],
            color: _black,
            strokeWidth: 3),
        EditableParabola(
            id: 'pa',
            left: const Offset(0, 0),
            apex: const Offset(50, 60),
            right: const Offset(100, 0),
            color: _black,
            strokeWidth: 3),
        EditableDelimiter(
            id: 'd',
            kind: DelimiterKind.brace,
            start: const Offset(0, 0),
            end: const Offset(0, 100),
            depth: 30,
            color: _black,
            strokeWidth: 3),
      ];
      for (final shape in shapes) {
        final before = shape.bounds;
        shape.rotateAround(const Offset(50, 50), math.pi / 4);
        final clone = EditableShape.fromJson(shape.toJson())!;
        expect(clone.bounds.width, closeTo(shape.bounds.width, 1e-6),
            reason: shape.id);
        expect(clone.bounds.height, closeTo(shape.bounds.height, 1e-6),
            reason: shape.id);
        shape.rotateAround(const Offset(50, 50), -math.pi / 4);
        expect(shape.bounds.width, closeTo(before.width, 1e-4),
            reason: shape.id);
        expect(shape.bounds.height, closeTo(before.height, 1e-4),
            reason: shape.id);
      }
      expect(shapes[1].linkId, 'link1');
    });

    test('snapRotationAngle only within 4 degrees of 45 multiples', () {
      expect(Select.snapRotationAngle(44 * math.pi / 180),
          closeTo(math.pi / 4, 1e-9));
      expect(Select.snapRotationAngle(30 * math.pi / 180),
          closeTo(30 * math.pi / 180, 1e-9));
    });
  });

  group('rectangular selection', () {
    test('captures inside, leaves outside', () {
      final select = Select.currentSelect
        ..unselect()
        ..rectangleMode = true;
      final inside = _rotStroke([const Offset(10, 10), const Offset(20, 20)]);
      final outside =
          _rotStroke([const Offset(500, 500), const Offset(520, 520)]);
      final controller = EditableShapesController()
        ..addShape(EditableLine(
            id: 'in',
            start: const Offset(30, 30),
            end: const Offset(60, 30),
            color: _black,
            strokeWidth: 3))
        ..addShape(EditableLine(
            id: 'out',
            start: const Offset(600, 600),
            end: const Offset(660, 600),
            color: _black,
            strokeWidth: 3));
      select.onDragStart(const Offset(0, 0), 0);
      select.onDragUpdate(const Offset(100, 100));
      select.onDragEnd([inside, outside], const [], controller);
      expect(select.selectResult.strokes, [inside]);
      expect(select.selectResult.shapes.map((s) => s.id), ['in']);
      select.rectangleMode = false;
      select.unselect();
    });
  });
}
