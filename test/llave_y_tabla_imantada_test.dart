import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';

// Llave «montaña de 3» (ε -> {, 3 -> }) a cualquier tamaño, en
// Auto-formas y Hold-to-Snap, y tabla rápida: rectángulo + líneas
// internas imantadas de pared a pared con el mismo linkId
// 'table_...', sin tipo nuevo ni cambio de formato .sbn2.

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

/// Montaña de 3: dos panzas hacia [side] (+1 derecha = 3,
/// -1 izquierda = ε) con hendidura central, puntas en el eje.
List<Offset> _threeMountain({
  required double height,
  required double belly,
  required int side,
}) {
  return [
    for (int i = 0; i <= 80; i++)
      () {
        final t = i / 80;
        final frac = t < 0.5 ? t * 2 : (t - 0.5) * 2;
        final prof = math.pow(math.sin(math.pi * frac), 0.8).toDouble();
        return Offset(100 + side * belly * prof, 20 + height * t);
      }(),
  ];
}

EditableShapesController _tableController() {
  final ctrl = EditableShapesController();
  ctrl.addShape(EditableRect(
    id: 'rect1',
    rect: const Rect.fromLTRB(100, 100, 300, 260),
    color: const Color(0xFF000000),
    strokeWidth: 3,
  ));
  return ctrl;
}

EditableLine _line(String id, Offset a, Offset b) => EditableLine(
      id: id,
      start: a,
      end: b,
      color: const Color(0xFF000000),
      strokeWidth: 3,
    );

void main() {
  group('llave montaña de 3', () {
    test('ε -> { y 3 -> } en tamaño chico y grande, ambos modos', () {
      for (final (height, belly) in [(36.0, 11.0), (220.0, 60.0)]) {
        for (final side in [1, -1]) {
          final pts =
              _threeMountain(height: height, belly: belly, side: side);
          // Auto-formas (shapesMode) y Hold-to-Snap (recognize).
          final auto =
              ShapeRecognizer.tryFitDelimiter(pts, shapesMode: true);
          expect(auto?.kind, DelimiterKind.brace,
              reason: 'h=$height side=$side auto');
          final hold = ShapeRecognizer.recognize(pts);
          expect(hold, isA<DetectedDelimiter>(),
              reason: 'h=$height side=$side hold');
          final detected = hold! as DetectedDelimiter;
          expect(detected.kind, DelimiterKind.brace);
          // Panzas a la derecha (3): pico a la derecha, depth < 0
          // con eje vertical hacia abajo. ε: depth > 0.
          if (side > 0) {
            expect(detected.depth, lessThan(0), reason: '3 abre a la derecha');
          } else {
            expect(detected.depth, greaterThan(0),
                reason: 'ε abre a la izquierda');
          }
          final lifted = ShapeRecognizer.recognizeOnLift(pts, enabled: true);
          expect(lifted, isA<DetectedDelimiter>(),
              reason: 'h=$height side=$side lift');
        }
      }
    });

    test('montaña a mano con temblor y llave clásica asimétrica', () {
      final threeHand = _handStroke(const [
        Offset(70, 20),
        Offset(105, 28),
        Offset(112, 55),
        Offset(88, 80),
        Offset(112, 105),
        Offset(105, 132),
        Offset(70, 140),
      ]);
      expect(
        ShapeRecognizer.tryFitDelimiter(threeHand, shapesMode: true)?.kind,
        DelimiterKind.brace,
      );
      final epsilonHand = _handStroke(const [
        Offset(130, 20),
        Offset(95, 28),
        Offset(88, 55),
        Offset(112, 80),
        Offset(88, 105),
        Offset(95, 132),
        Offset(130, 140),
      ]);
      final eps =
          ShapeRecognizer.tryFitDelimiter(epsilonHand, shapesMode: true);
      expect(eps?.kind, DelimiterKind.brace);
      expect(eps!.depth, greaterThan(0));
    });

    test('negativos intactos: <, (, [, C, L, sin(x), parábolas', () {
      final negatives = <String, List<Offset>>{
        '<': _handStroke(const [Offset(130, 20), Offset(75, 80), Offset(130, 140)]),
        '(': [
          for (int i = 0; i <= 60; i++)
            Offset(100 - 30 * math.sin(math.pi * i / 60), 20.0 + i * 2),
        ],
        '[': _handStroke(const [
          Offset(100, 20),
          Offset(70, 20),
          Offset(70, 140),
          Offset(100, 140),
        ]),
        'C': [
          for (int i = 0; i <= 60; i++)
            Offset(100 - 34 * math.sin(math.pi * (0.08 + 0.84 * i / 60)),
                20.0 + i * 2),
        ],
        'L': _handStroke(const [Offset(70, 20), Offset(70, 140), Offset(125, 140)]),
        'sin(x)': [
          for (int i = 0; i <= 80; i++)
            Offset(20.0 + i * 2, 100 + 35 * math.sin(i / 80 * 4 * math.pi)),
        ],
        'parábola ∪': [
          for (int i = 0; i <= 60; i++)
            Offset(20.0 + i * 2,
                20 + 60 * (1 - math.pow(i / 30 - 1, 2).toDouble())),
        ],
        'parábola ∩': [
          for (int i = 0; i <= 60; i++)
            Offset(20.0 + i * 2,
                140 - 60 * (1 - math.pow(i / 30 - 1, 2).toDouble())),
        ],
      };
      for (final entry in negatives.entries) {
        final detected =
            ShapeRecognizer.tryFitDelimiter(entry.value, shapesMode: true);
        expect(detected?.kind, isNot(DelimiterKind.brace),
            reason: '${entry.key} no es llave');
      }
      // Tachado: nunca delimitador.
      final scratch = [
        for (int i = 0; i <= 60; i++)
          Offset(40.0 + (i.isEven ? 0 : 90), 60.0 + i * 0.7),
      ];
      expect(ShapeRecognizer.tryFitDelimiter(scratch, shapesMode: true),
          isNull);
    });
  });

  group('tabla imantada', () {
    test('línea horizontal y vertical se imantan pared a pared', () {
      final ctrl = _tableController();
      final rect = ctrl.shapes.single as EditableRect;

      final row = _line('row1', const Offset(120, 178), const Offset(285, 182));
      expect(ctrl.snapNewShapeToNeighbors(row), isTrue);
      ctrl.addShape(row);
      expect(row.start, const Offset(100, 180));
      expect(row.end, const Offset(300, 180));
      expect(rect.linkId, 'table_rect1');
      expect(row.linkId, rect.linkId);

      final col = _line('col1', const Offset(198, 115), const Offset(202, 245));
      expect(ctrl.snapNewShapeToNeighbors(col), isTrue);
      ctrl.addShape(col);
      expect(col.start, const Offset(200, 100));
      expect(col.end, const Offset(200, 260));
      expect(col.linkId, rect.linkId);

      // Línea corta adentro (no cruza el 65%): no se imanta.
      final short = _line('short', const Offset(150, 220), const Offset(210, 220));
      expect(ctrl.snapNewShapeToNeighbors(short), isFalse);
      expect(short.linkId, isNull);

      // El link sobrevive guardar/cargar (rect incluido).
      final restored = EditableShapesController()
        ..loadFromJson(ctrl.toJson());
      final rRect = restored.shapes.whereType<EditableRect>().single;
      expect(rRect.linkId, 'table_rect1');
      expect(
        restored.shapes.whereType<EditableLine>().every(
            (l) => l.linkId == 'table_rect1'),
        isTrue,
      );
    });

    test('mover el rectángulo mueve las líneas, paredes A4 incluidas', () {
      final ctrl = _tableController();
      final row = _line('row1', const Offset(110, 180), const Offset(290, 180));
      ctrl.snapNewShapeToNeighbors(row);
      ctrl.addShape(row);
      ctrl.pageBounds = const Rect.fromLTRB(0, 0, 340, 400);

      // Agarrar el cuerpo del rect por su borde izquierdo.
      expect(
        ctrl.onPointerDown(
            const Offset(100, 130), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      // Empujar 200 a la derecha: choca contra la pared (340).
      ctrl.onPointerMove(const Offset(300, 160), 1.0);
      final delta = ctrl.onPointerUp();
      final rect = ctrl.shapes.whereType<EditableRect>().single;
      expect(rect.rect.right, 340);
      expect(rect.rect.top, 130);
      expect(row.start, Offset(rect.rect.left, 210));
      expect(row.end, Offset(rect.rect.right, 210));
      // Undo de grupo: el delta trae la línea como extra.
      expect(delta, isNotNull);
      expect(delta!.extraEdits.map((e) => e.id), contains('row1'));
    });

    test('redimensionar reescala líneas pegadas a las paredes', () {
      final ctrl = _tableController();
      final row = _line('row1', const Offset(110, 180), const Offset(290, 180));
      final col = _line('col1', const Offset(200, 110), const Offset(200, 250));
      ctrl.snapNewShapeToNeighbors(row);
      ctrl.addShape(row);
      ctrl.snapNewShapeToNeighbors(col);
      ctrl.addShape(col);

      // Handle lateral derecho (300,180) -> (400,180) e inferior (250,260) -> (250,340).
      expect(
        ctrl.onPointerDown(
            const Offset(300, 180), 1.0, PointerDeviceKind.stylus),
        isTrue,
      );
      ctrl.onPointerMove(const Offset(400, 180), 1.0);
      ctrl.onPointerUp();
      expect(
        ctrl.onPointerDown(
            const Offset(250, 260), 1.0, PointerDeviceKind.stylus),
        isTrue,
      );
      ctrl.onPointerMove(const Offset(250, 340), 1.0);
      ctrl.onPointerUp();
      final rect = ctrl.shapes.whereType<EditableRect>().single;
      expect(rect.rect, const Rect.fromLTRB(100, 100, 400, 340));
      // Fila a mitad de altura (frac 0.5) y columna a mitad de ancho.
      expect(row.start, const Offset(100, 220));
      expect(row.end, const Offset(400, 220));
      expect(col.start, const Offset(250, 100));
      expect(col.end, const Offset(250, 340));
    });

    test('deslizar una fila solo en su eje, sin despegarse', () {
      final ctrl = _tableController();
      final row = _line('row1', const Offset(110, 180), const Offset(290, 180));
      ctrl.snapNewShapeToNeighbors(row);
      ctrl.addShape(row);

      expect(
        ctrl.onPointerDown(
            const Offset(150, 180), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      ctrl.onPointerUp();
      final btn = ctrl.tableLineButtonCenter(row);
      expect(ctrl.onPointerDown(btn, 1.0, PointerDeviceKind.touch), isTrue);
      // Arrastre diagonal del botón relleno: solo baja, x queda pared a pared.
      ctrl.onPointerMove(btn + const Offset(60, 50), 1.0);
      ctrl.onPointerUp();
      expect(row.start, const Offset(100, 230));
      expect(row.end, const Offset(300, 230));

      // Borrar una fila no borra la tabla; borrar el rect sí.
      expect(ctrl.removeById('row1'), isTrue);
      expect(ctrl.shapes.whereType<EditableRect>(), hasLength(1));
      final row2 = _line('row2', const Offset(110, 180), const Offset(290, 180));
      ctrl.snapNewShapeToNeighbors(row2);
      ctrl.addShape(row2);
      expect(ctrl.removeById('rect1'), isTrue);
      expect(ctrl.shapes, isEmpty);
    });

    test('flecha enlazada intacta junto a una tabla', () {
      final ctrl = _tableController();
      final row = _line('row1', const Offset(110, 180), const Offset(290, 180));
      ctrl.snapNewShapeToNeighbors(row);
      ctrl.addShape(row);

      final shaft = _line('shaft', const Offset(400, 400), const Offset(500, 400));
      final head = EditableChevron(
        id: 'head',
        arm1: const Offset(480, 380),
        tip: const Offset(500, 400),
        arm2: const Offset(480, 420),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      ctrl.addShape(shaft);
      ctrl.addShape(head);
      ctrl.linkArrowPieces(shaft, head);
      expect(ctrl.partnerOf(head), same(shaft));
      expect(ctrl.partnerOf(row), isNull);
      // Borrar la flecha borra sus dos piezas, no la tabla.
      expect(ctrl.removeById('head'), isTrue);
      expect(ctrl.shapes.whereType<EditableChevron>(), isEmpty);
      expect(ctrl.shapes.whereType<EditableRect>(), hasLength(1));
      expect(ctrl.shapes.whereType<EditableLine>(), hasLength(1));
    });
  });

  // Pared A4 sin margen interno: el editor pasa el rect completo de
  // la página como pageBounds (_pageWallRect, privado), así que el
  // contrato que se prueba acá es con ese rect exacto: llegar al
  // borde de la hoja, sin quedarse 6px corto ni pasarse.
  group('pared de página sin margen interno', () {
    const page = Rect.fromLTRB(0, 0, 340, 400);

    test('handle arrastrado más allá llega a la esquina exacta y se '
        'vuelve a agarrar desde adentro', () {
      final ctrl = EditableShapesController()..pageBounds = page;
      final line = _line('l1', const Offset(100, 200), const Offset(200, 200));
      ctrl.addShape(line);

      expect(
        ctrl.onPointerDown(
            const Offset(200, 200), 1.0, PointerDeviceKind.stylus),
        isTrue,
      );
      ctrl.onPointerMove(const Offset(500, 500), 1.0);
      ctrl.onPointerUp();
      // Borde exacto (340, 400), no 6px adentro ni fuera de la hoja.
      expect(line.end, const Offset(340, 400));

      // Handle en la esquina: agarrable tocando adentro de la página,
      // dentro del radio de agarre (34/zoom), y no queda pegado.
      expect(
        ctrl.onPointerDown(
            const Offset(322, 382), 1.0, PointerDeviceKind.stylus),
        isTrue,
      );
      expect(ctrl.activeHandleIndex, 1);
      ctrl.onPointerMove(const Offset(280, 340), 1.0);
      ctrl.onPointerUp();
      expect(line.end, const Offset(280, 340));
    });

    test('cuerpo arrastrado llega a los bordes derecho e inferior', () {
      final ctrl = EditableShapesController()..pageBounds = page;
      final rect = EditableRect(
        id: 'r1',
        rect: const Rect.fromLTRB(100, 100, 300, 260),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      ctrl.addShape(rect);

      expect(
        ctrl.onPointerDown(
            const Offset(100, 130), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      ctrl.onPointerMove(const Offset(500, 600), 1.0);
      ctrl.onPointerUp();
      expect(rect.rect, const Rect.fromLTRB(140, 240, 340, 400));
    });

    test('helpers de selección: borde exacto permitido, fuera no', () {
      // Stretch/resize de selección (clampPointToPage) y move
      // (clampDeltaToPage) usan la misma pared que las formas.
      expect(clampPointToPage(const Offset(999, -5), page),
          const Offset(340, 0));
      expect(clampPointToPage(const Offset(340, 400), page),
          const Offset(340, 400));
      const bounds = Rect.fromLTRB(300, 360, 340, 400);
      expect(clampDeltaToPage(bounds, const Offset(50, 50), page),
          Offset.zero);
      expect(clampDeltaToPage(bounds, const Offset(-50, -50), page),
          const Offset(-50, -50));
      // Rotación: contenido tocando el borde no es overflow.
      expect(pageOverflowAmount(bounds, page), 0);
      expect(
          pageOverflowAmount(bounds.shift(const Offset(1, 0)), page), 1);
    });
  });
}
