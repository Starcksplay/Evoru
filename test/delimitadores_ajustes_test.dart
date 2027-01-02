import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';

// Ajustes puntuales sobre la recalibración de delimitadores a mano
// real (beta.21):
//  1. _tryFitBracket busca las esquinas en t -0.15..0.32 y
//     0.68..1.15 (antes 0.03..0.32 / 0.68..0.97), para que un '['
//     recto de 90° con las esquinas en t = 0/1, o con las patitas
//     apenas abiertas, no se rechace por el borde de t. La guarda
//     de lomo plano sigue en ±max(5.0/safeScale, depth.abs()*0.13).
//  2. _tryFitParen baja el piso de hombros a 0.54 solo para arcos
//     verticales finos (isVertical && ratio <= 0.22); los arcos
//     horizontales o profundos mantienen shoulderFloor = 0.62 con
//     el perfil suave ((0,0), (0.14,0.56), (0.30,1.0), (0.50,1.0)),
//     así las parábolas ∪/∩ no se roban como paréntesis.

/// Densifica una polilínea de puntos "a mano" y le agrega temblor
/// determinístico (copia mínima del helper de
/// lazo_rotar_rect_limpiar_a4_test.dart, que no es importable sin
/// arrastrar todo su main()).
List<Offset> _handStroke(List<Offset> pts, {double noise = 0.8}) {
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

void main() {
  group('ajuste 1: bracket esquinas en t=0/1 y patitas abiertas', () {
    test('[ recto 90° con esquinas en t=0/1 detecta bracket', () {
      // Puntas (100,20)/(100,140), esquinas (70,20)/(70,140): sobre
      // el eje punta->punta las esquinas caen en t = 0 y t = 1.
      final pts = _handStroke(const [
        Offset(100, 20),
        Offset(70, 20),
        Offset(70, 140),
        Offset(100, 140),
      ], noise: 0.6);
      expect(
        ShapeRecognizer.tryFitDelimiter(pts, shapesMode: true)?.kind,
        DelimiterKind.bracket,
      );
    });

    test('[ patitas apenas abiertas detecta bracket', () {
      // Puntas corridas hacia el centro: las esquinas quedan más
      // allá de las puntas sobre el eje (t ≈ -0.08 y t ≈ 1.08),
      // dentro del rango nuevo -0.15..0.32 / 0.68..1.15.
      final inward = _handStroke(const [
        Offset(102, 28),
        Offset(70, 20),
        Offset(70, 140),
        Offset(102, 132),
      ], noise: 0.6);
      expect(
        ShapeRecognizer.tryFitDelimiter(inward, shapesMode: true)?.kind,
        DelimiterKind.bracket,
        reason: 'patitas abiertas hacia el centro',
      );
      // Y abiertas hacia afuera (puntas más allá de las esquinas).
      final outward = _handStroke(const [
        Offset(102, 12),
        Offset(70, 20),
        Offset(70, 140),
        Offset(102, 148),
      ], noise: 0.6);
      expect(
        ShapeRecognizer.tryFitDelimiter(outward, shapesMode: true)?.kind,
        DelimiterKind.bracket,
        reason: 'patitas abiertas hacia afuera',
      );
    });
  });

  group('ajuste 2: paren vertical fino con hombros 0.54..0.62', () {
    // Arco vertical fino como el '(' real a mano: perfil apenas
    // más lleno que una cuadrática lateral, shoulderAvg ≈ 0.60,
    // o sea entre el piso nuevo 0.54 (solo vertical fino) y el
    // piso 0.62 que se mantiene para horizontal/profundo. Con el
    // piso viejo de 0.62 este arco se rechazaba.
    List<Offset> thinVerticalParen(double ratio) => [
          for (int i = 0; i <= 60; i++)
            Offset(
              100 -
                  120 *
                      ratio *
                      math
                          .pow(1 - math.pow(i / 30 - 1, 2), 0.95)
                          .toDouble(),
              20.0 + i * 2,
            ),
        ];

    test('( vertical fino ratio<=0.22 hombros 0.54..0.62 es paren', () {
      for (final ratio in [0.18, 0.21]) {
        final pts = thinVerticalParen(ratio);
        expect(
          ShapeRecognizer.tryFitDelimiter(pts, shapesMode: true)?.kind,
          DelimiterKind.paren,
          reason: 'ratio $ratio',
        );
        final lifted =
            ShapeRecognizer.recognizeOnLift(pts, enabled: true);
        expect(lifted, isA<DetectedDelimiter>(), reason: 'ratio $ratio');
        expect((lifted as DetectedDelimiter).kind, DelimiterKind.paren);
      }
    });

    test('negativo: parábola horizontal/profunda sigue parábola', () {
      // La misma forma de hombros ≈0.59 pero horizontal: el piso
      // sigue siendo 0.62, no se roba como paréntesis ni con ratio
      // fino (0.18) ni profunda (0.50); al soltar es parábola.
      for (final ratio in [0.18, 0.50]) {
        final parabola = [
          for (int i = 0; i <= 60; i++)
            Offset(20.0 + i * 2,
                20 + 120 * ratio * (1 - math.pow(i / 30 - 1, 2).toDouble())),
        ];
        expect(
          ShapeRecognizer.tryFitDelimiter(parabola, shapesMode: true),
          isNull,
          reason: 'parábola horizontal ratio $ratio',
        );
        expect(
          ShapeRecognizer.recognizeOnLift(parabola, enabled: true),
          isA<DetectedParabola>(),
          reason: 'parábola horizontal ratio $ratio',
        );
      }
      // Vertical pero profunda (ratio 0.30 > 0.22) con hombros
      // ≈0.59: tampoco entra por el piso 0.54, que es solo para
      // arcos verticales finos.
      final deepVertical = [
        for (int i = 0; i <= 60; i++)
          Offset(100 - 120 * 0.30 * (1 - math.pow(i / 30 - 1, 2).toDouble()),
              20.0 + i * 2),
      ];
      expect(
        ShapeRecognizer.tryFitDelimiter(deepVertical, shapesMode: true),
        isNull,
        reason: 'vertical profundo ratio 0.30',
      );
    });
  });

  group('llave humana: asimétrica, redondeada, flaquita y ancha', () {
    // '{' vertical paramétrica: puntas en x=100, pico a la
    // izquierda a `depth` px, span 120 (y 20..140). Hombros en
    // fracción del depth, pico en peakY, con o sin redondeo.
    List<Offset> braceStroke({
      double depth = 36,
      double peakY = 80,
      double asym = 0,
      bool roundPeak = false,
    }) {
      final pk = (peakY - 20) / 120;
      final sv1 = 0.52 + asym;
      final sv2 = 0.52 - asym;
      return [
        for (int i = 0; i <= 120; i++)
          () {
            final tt = i / 120;
            double vv;
            if (tt < pk) {
              if (tt < 0.08) {
                vv = sv1 * math.pow(tt / 0.08, 0.6).toDouble();
              } else if (tt < pk - 0.14) {
                vv = sv1;
              } else {
                final fr = (tt - (pk - 0.14)) / 0.14;
                vv = sv1 +
                    (1 - sv1) *
                        (roundPeak
                            ? math.pow(math.sin(fr * math.pi / 2), 2).toDouble()
                            : math.pow(fr, 1.5).toDouble());
              }
            } else {
              if (tt > 0.92) {
                vv = sv2 * math.pow((1 - tt) / 0.08, 0.6).toDouble();
              } else if (tt > pk + 0.14) {
                vv = sv2;
              } else {
                final fr = (tt - pk) / 0.14;
                vv = 1 -
                    (1 - sv2) *
                        (roundPeak
                            ? math.pow(math.sin(fr * math.pi / 2), 2).toDouble()
                            : math.pow(fr, 0.7).toDouble());
              }
            }
            return Offset(100 - depth * vv, 20 + 120 * tt);
          }(),
      ];
    }

    test('llave asimétrica (mitad superior más grande) es brace', () {
      // Pico corrido a peakT 0.42, hombros 0.67 / 0.37: con la
      // exigencia vieja de prominencia >= 0.18 por hombro y
      // peakT 0.25..0.75 simétrico esto costaba; ahora entra por
      // prominencia individual >= 0.10 y promedio >= 0.14.
      final pts = braceStroke(peakY: 70, asym: 0.15);
      expect(
        ShapeRecognizer.tryFitDelimiter(pts, shapesMode: true)?.kind,
        DelimiterKind.brace,
      );
    });

    test('llave rápida con pico redondeado es brace', () {
      final pts = braceStroke(roundPeak: true);
      expect(
        ShapeRecognizer.tryFitDelimiter(pts, shapesMode: true)?.kind,
        DelimiterKind.brace,
      );
    });

    test('llave flaquita ratio ~0.10 y ancha ratio ~0.48 son brace', () {
      for (final depth in [12.0, 58.0]) {
        final pts = braceStroke(depth: depth);
        expect(
          ShapeRecognizer.tryFitDelimiter(pts, shapesMode: true)?.kind,
          DelimiterKind.brace,
          reason: 'depth $depth ratio ${depth / 120}',
        );
      }
    });

    test('montaña de 3 a mano ahora es llave }', () {
      // Dos panzas hacia la derecha con hendidura central: ahora
      // la «montaña de 3» se acepta como llave que abre a
      // la derecha (depth negativo = pico a la derecha).
      final three = [
        for (int i = 0; i <= 120; i++)
          () {
            final tt = i / 120;
            final frac = tt < 0.5 ? tt * 2 : (tt - 0.5) * 2;
            final x = 72 + 30 * math.pow(math.sin(math.pi * frac), 0.8);
            return Offset(x.toDouble(), 20 + 120 * tt);
          }(),
      ];
      final detected =
          ShapeRecognizer.tryFitDelimiter(three, shapesMode: true);
      expect(detected?.kind, DelimiterKind.brace);
      expect(detected!.depth, lessThan(0));
    });

    test('negativos: <, (, C, L, sin(x) y parábolas no son brace', () {
      final chevron = _handStroke(const [
        Offset(100, 20),
        Offset(64, 80),
        Offset(100, 140),
      ]);
      final paren = [
        for (int i = 0; i <= 60; i++)
          Offset(
            100 - 30 * math.pow(math.sin(math.pi * i / 60), 0.6).toDouble(),
            20.0 + i * 2,
          ),
      ];
      final cShape = [
        for (int i = 0; i <= 60; i++)
          Offset(
              100 - 34 * math.sin(math.pi * (0.08 + 0.84 * i / 60)),
              20.0 + i * 2),
      ];
      final ell = _handStroke(const [
        Offset(70, 20),
        Offset(70, 140),
        Offset(112, 140),
      ]);
      final sine = [
        for (int i = 0; i <= 60; i++)
          Offset(20.0 + i * 2, 80 + 30 * math.sin(i / 60 * 2 * math.pi)),
      ];
      final parabola = [
        for (int i = 0; i <= 60; i++)
          Offset(20.0 + i * 2,
              20 + 36 * (1 - math.pow(i / 30 - 1, 2).toDouble())),
      ];
      for (final (name, pts) in [
        ('<', chevron),
        ('(', paren),
        ('C', cShape),
        ('L', ell),
        ('sin(x)', sine),
        ('parábola', parabola),
      ]) {
        expect(
          ShapeRecognizer.tryFitDelimiter(pts, shapesMode: true)?.kind,
          isNot(DelimiterKind.brace),
          reason: name,
        );
      }
      // Y el '(' sigue siendo paréntesis, no se lo roba la llave
      // aflojada (guarda de caída del pico).
      expect(
        ShapeRecognizer.tryFitDelimiter(paren, shapesMode: true)?.kind,
        DelimiterKind.paren,
      );
    });
  });
}
