import 'dart:math' as math;
import 'dart:ui';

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
}
