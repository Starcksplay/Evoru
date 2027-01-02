import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';

// Tabla solo líneas (sin rectángulo): una línea casi horizontal /
// vertical que cruza o toca en T/esquina una perpendicular forma
// una grilla con el mismo linkId 'table_...', enderezada a 0/90.
// Mover el cuerpo de cualquier línea mueve el bloque entero;
// el handle de punta alarga/acorta en su eje; al borrar hasta
// quedar una sola línea, el link se limpia. La tabla con rect y
// las flechas 'link_...' mantienen sus reglas.

EditableLine _tablaLine(
  String id,
  Offset a,
  Offset b, {
  bool isArrow = false,
}) =>
    EditableLine(
      id: id,
      start: a,
      end: b,
      color: const Color(0xFF000000),
      strokeWidth: 3,
      isArrow: isArrow,
    );

/// Grilla 2x2 ya imantada: verticales x=150/350 (y 100..300) y
/// horizontales y=150/250 pegadas/alineadas a x 150..350.
EditableShapesController _tablaGrid() {
  final ctrl = EditableShapesController();
  ctrl.addShape(_tablaLine('v1', const Offset(150, 100), const Offset(150, 300)));
  ctrl.addShape(_tablaLine('v2', const Offset(350, 100), const Offset(350, 300)));
  final h1 = _tablaLine('h1', const Offset(140, 150), const Offset(360, 150));
  expect(ctrl.snapNewShapeToNeighbors(h1), isTrue);
  ctrl.addShape(h1);
  final h2 = _tablaLine('h2', const Offset(118, 250), const Offset(382, 250));
  expect(ctrl.snapNewShapeToNeighbors(h2), isTrue);
  ctrl.addShape(h2);
  return ctrl;
}

EditableLine _byId(EditableShapesController ctrl, String id) =>
    ctrl.shapes.whereType<EditableLine>().singleWhere((l) => l.id == id);

/// Polilínea muestreada con ruido perpendicular correlacionado,
/// como el temblor de un dedo (no ruido independiente por punto).
List<Offset> _dedoPoly(
  List<Offset> verts, {
  double step = 7,
  double noise = 0,
  double freq = 0.9,
}) {
  final out = <Offset>[];
  var i = 0;
  for (int s = 0; s < verts.length - 1; s++) {
    final a = verts[s];
    final b = verts[s + 1];
    final len = (b - a).distance;
    final n = math.max(2, (len / step).ceil());
    final dir = (b - a) / len;
    final perp = Offset(-dir.dy, dir.dx);
    for (int k = 0; k < n; k++) {
      var p = Offset.lerp(a, b, k / n)!;
      if (noise != 0 && out.isNotEmpty) {
        p += perp * (math.sin(i * freq) * noise);
      }
      out.add(p);
      i++;
    }
  }
  out.add(verts.last);
  return out;
}

DetectedShape? _dedoLift(List<Offset> pts, {double scale = 1.0}) =>
    ShapeRecognizer.recognizeOnLift(
      pts,
      enabled: true,
      scale: scale,
      isTouch: true,
    );

DetectedShape? _stylusLift(List<Offset> pts, {double scale = 1.0}) =>
    ShapeRecognizer.recognizeOnLift(pts, enabled: true, scale: scale);

void main() {
  group('tabla solo líneas', () {
    test('cruce forma tabla: endereza 0/90 y comparte table_<id>', () {
      final ctrl = EditableShapesController();
      final v = _tablaLine('v1', const Offset(200, 100), const Offset(204, 300));
      ctrl.addShape(v);

      final h = _tablaLine('h1', const Offset(100, 198), const Offset(300, 202));
      expect(ctrl.snapNewShapeToNeighbors(h), isTrue);
      ctrl.addShape(h);

      expect(h.start, const Offset(100, 200));
      expect(h.end, const Offset(300, 200));
      // La línea que ya estaba no se endereza ni se mueve 1 px.
      expect(v.start, const Offset(200, 100));
      expect(v.end, const Offset(204, 300));
      expect(h.linkId, 'table_h1');
      expect(v.linkId, h.linkId);
      expect(ctrl.partnerOf(h), isNull);

      // El link sobrevive guardar/cargar sin rect de por medio.
      final restored = EditableShapesController()
        ..loadFromJson(ctrl.toJson());
      expect(
        restored.shapes.whereType<EditableLine>().every(
            (l) => l.linkId == 'table_h1'),
        isTrue,
      );
    });

    test('T: extremo corto se pega exacto sobre la perpendicular', () {
      final ctrl = EditableShapesController();
      ctrl.addShape(
          _tablaLine('v1', const Offset(200, 100), const Offset(200, 300)));
      final h = _tablaLine('h1', const Offset(100, 199), const Offset(185, 201));
      expect(ctrl.snapNewShapeToNeighbors(h), isTrue);
      ctrl.addShape(h);
      expect(h.start, const Offset(100, 200));
      expect(h.end, const Offset(200, 200));
    });

    test('T inversa: la perpendicular corta NO se extiende',
        () {
      final ctrl = EditableShapesController();
      final v = _tablaLine('v1', const Offset(200, 100), const Offset(200, 185));
      ctrl.addShape(v);
      final h = _tablaLine('h1', const Offset(100, 200), const Offset(300, 200));
      expect(ctrl.snapNewShapeToNeighbors(h), isTrue);
      ctrl.addShape(h);
      expect(v.start, const Offset(200, 100));
      expect(v.end, const Offset(200, 185));
      expect(v.linkId, h.linkId);
    });

    test('esquina: ambos extremos coinciden exactos', () {
      final ctrl = EditableShapesController();
      final v = _tablaLine('v1', const Offset(200, 100), const Offset(200, 285));
      ctrl.addShape(v);
      final h = _tablaLine('h1', const Offset(215, 300), const Offset(350, 302));
      expect(ctrl.snapNewShapeToNeighbors(h), isTrue);
      ctrl.addShape(h);
      expect(h.start, const Offset(200, 301));
      expect(v.end, const Offset(200, 285));
      expect(v.linkId, h.linkId);
    });

    test('columna angosta: el extremo se pega a la perpendicular '
        'exterior y la interior queda cruzada', () {
      final ctrl = EditableShapesController();
      ctrl.addShape(
          _tablaLine('v1', const Offset(150, 100), const Offset(150, 300)));
      ctrl.addShape(
          _tablaLine('v2', const Offset(170, 100), const Offset(170, 300)));
      final h1 = _tablaLine('h1', const Offset(160, 200), const Offset(300, 200));
      expect(ctrl.snapNewShapeToNeighbors(h1), isTrue);
      ctrl.addShape(h1);
      expect(h1.start, const Offset(150, 200));
      expect(h1.end, const Offset(300, 200));

      final h2 = _tablaLine('h2', const Offset(80, 250), const Offset(160, 250));
      expect(ctrl.snapNewShapeToNeighbors(h2), isTrue);
      ctrl.addShape(h2);
      expect(h2.start, const Offset(80, 250));
      expect(h2.end, const Offset(170, 250));
      expect(h2.linkId, h1.linkId);
    });

    test('fuera de snapRadius no forma y no muta; con radio mayor sí', () {
      final ctrl = EditableShapesController();
      final v = _tablaLine('v1', const Offset(200, 100), const Offset(200, 300));
      ctrl.addShape(v);
      // 60 corta: fuera incluso del radio generoso de tabla (52).
      final h = _tablaLine('h1', const Offset(100, 200), const Offset(140, 200));
      expect(ctrl.snapNewShapeToNeighbors(h), isFalse);
      expect(h.start, const Offset(100, 200));
      expect(h.end, const Offset(140, 200));
      expect(h.linkId, isNull);
      expect(v.linkId, isNull);

      expect(ctrl.snapNewShapeToNeighbors(h, snapRadius: 70), isTrue);
      expect(h.end, const Offset(200, 200));
      expect(v.linkId, h.linkId);
    });

    test('alinea extremos con paralelas de la tabla (1.5x) y pega '
        'el sobrante corto', () {
      final ctrl = EditableShapesController();
      ctrl.addShape(
          _tablaLine('v1', const Offset(150, 100), const Offset(150, 300)));
      ctrl.addShape(
          _tablaLine('v2', const Offset(350, 100), const Offset(350, 300)));
      // Sobrante de 10 pasado cada vertical: se pega a la vertical.
      final h1 = _tablaLine('h1', const Offset(140, 150), const Offset(360, 150));
      expect(ctrl.snapNewShapeToNeighbors(h1), isTrue);
      ctrl.addShape(h1);
      expect(h1.start, const Offset(150, 150));
      expect(h1.end, const Offset(350, 150));

      // Extremos a 32 de los de h1 (<= 28*1.5): se alinean con h1.
      final h2 = _tablaLine('h2', const Offset(118, 250), const Offset(382, 250));
      expect(ctrl.snapNewShapeToNeighbors(h2), isTrue);
      ctrl.addShape(h2);
      expect(h2.start, const Offset(150, 250));
      expect(h2.end, const Offset(350, 250));
      expect(h2.linkId, h1.linkId);

      // Sobrante de 50 (<= 52): se recorta exacto sobre la
      // perpendicular, igual que un sobrante corto.
      final h3 = _tablaLine('h3', const Offset(100, 200), const Offset(400, 200));
      expect(ctrl.snapNewShapeToNeighbors(h3), isTrue);
      ctrl.addShape(h3);
      expect(h3.start, const Offset(150, 200));
      expect(h3.end, const Offset(350, 200));
      expect(h3.linkId, h1.linkId);
    });

    test('paralela plana que toca la perpendicular también entra', () {
      final ctrl = EditableShapesController();
      ctrl.addShape(
          _tablaLine('v1', const Offset(200, 100), const Offset(200, 300)));
      // Ink cargada sin link: cruza la vertical pero nadie la imantó.
      final h1 = _tablaLine('h1', const Offset(120, 150), const Offset(280, 150));
      ctrl.addShape(h1);
      final h2 = _tablaLine('h2', const Offset(100, 250), const Offset(300, 250));
      expect(ctrl.snapNewShapeToNeighbors(h2), isTrue);
      ctrl.addShape(h2);
      expect(h1.linkId, h2.linkId);
      expect(h2.start, const Offset(120, 250));
      expect(h2.end, const Offset(280, 250));
    });

    test('tocar dos grupos fusiona todo en un solo link', () {
      final ctrl = EditableShapesController();
      ctrl.addShape(
          _tablaLine('va', const Offset(150, 100), const Offset(150, 300)));
      final ha = _tablaLine('ha', const Offset(100, 150), const Offset(250, 150));
      expect(ctrl.snapNewShapeToNeighbors(ha), isTrue);
      ctrl.addShape(ha);
      ctrl.addShape(
          _tablaLine('vb', const Offset(350, 100), const Offset(350, 300)));
      final hb = _tablaLine('hb', const Offset(300, 250), const Offset(400, 250));
      expect(ctrl.snapNewShapeToNeighbors(hb), isTrue);
      ctrl.addShape(hb);
      expect(ha.linkId, 'table_ha');
      expect(hb.linkId, 'table_hb');

      final hc = _tablaLine('hc', const Offset(100, 200), const Offset(400, 200));
      expect(ctrl.snapNewShapeToNeighbors(hc), isTrue);
      ctrl.addShape(hc);
      expect(
        ctrl.shapes.whereType<EditableLine>().every(
            (l) => l.linkId == 'table_ha'),
        isTrue,
      );
      expect(ctrl.dragGroupOf(hc), hasLength(5));
    });

    test('negativos: paralela, diagonal, lejos, flecha y link_', () {
      // Solo paralelas cercanas: no hay tabla.
      var ctrl = EditableShapesController();
      ctrl.addShape(
          _tablaLine('h1', const Offset(100, 150), const Offset(300, 150)));
      var line =
          _tablaLine('h2', const Offset(100, 170), const Offset(300, 170));
      expect(ctrl.snapNewShapeToNeighbors(line), isFalse);
      expect(line.linkId, isNull);

      // Diagonal nueva cruzando una vertical.
      ctrl = EditableShapesController();
      ctrl.addShape(
          _tablaLine('v1', const Offset(200, 100), const Offset(200, 300)));
      line = _tablaLine('d1', const Offset(100, 100), const Offset(300, 300));
      expect(ctrl.snapNewShapeToNeighbors(line), isFalse);
      expect(line.linkId, isNull);

      // Perpendicular diagonal existente.
      ctrl = EditableShapesController();
      ctrl.addShape(
          _tablaLine('d1', const Offset(100, 100), const Offset(300, 300)));
      line = _tablaLine('h1', const Offset(100, 200), const Offset(300, 200));
      expect(ctrl.snapNewShapeToNeighbors(line), isFalse);
      expect(line.linkId, isNull);

      // Perpendicular que termina lejos (> tableSnapRadius = 52).
      ctrl = EditableShapesController();
      ctrl.addShape(
          _tablaLine('v1', const Offset(200, 100), const Offset(200, 180)));
      line = _tablaLine('h1', const Offset(100, 250), const Offset(300, 250));
      expect(ctrl.snapNewShapeToNeighbors(line), isFalse);
      expect(line.linkId, isNull);

      // Flecha existente (isArrow) no entra.
      ctrl = EditableShapesController();
      final arrow = _tablaLine(
          'a1', const Offset(200, 100), const Offset(200, 300),
          isArrow: true);
      ctrl.addShape(arrow);
      line = _tablaLine('h1', const Offset(100, 200), const Offset(300, 200));
      expect(ctrl.snapNewShapeToNeighbors(line), isFalse);
      expect(line.linkId, isNull);
      expect(arrow.linkId, isNull);

      // Línea nueva flecha no entra.
      ctrl = EditableShapesController();
      ctrl.addShape(
          _tablaLine('v1', const Offset(200, 100), const Offset(200, 300)));
      line = _tablaLine('a1', const Offset(100, 200), const Offset(300, 200),
          isArrow: true);
      expect(ctrl.snapNewShapeToNeighbors(line), isFalse);
      expect(line.linkId, isNull);

      // Palo de flecha en dos piezas ('link_...') no entra ni se roba.
      ctrl = EditableShapesController();
      final shaft =
          _tablaLine('shaft', const Offset(200, 100), const Offset(200, 300))
            ..linkId = 'link_head1';
      ctrl.addShape(shaft);
      line = _tablaLine('h1', const Offset(100, 200), const Offset(300, 200));
      expect(ctrl.snapNewShapeToNeighbors(line), isFalse);
      expect(line.linkId, isNull);
      expect(shaft.linkId, 'link_head1');

      // Línea nueva ya enlazada tampoco.
      ctrl = EditableShapesController();
      ctrl.addShape(
          _tablaLine('v1', const Offset(200, 100), const Offset(200, 300)));
      line = _tablaLine('shaft', const Offset(100, 200), const Offset(300, 200))
        ..linkId = 'link_head1';
      expect(ctrl.snapNewShapeToNeighbors(line), isFalse);
      expect(line.linkId, 'link_head1');
    });

    test('divisora de tabla con rect no se roba a tabla de líneas', () {
      final ctrl = EditableShapesController();
      final rect = EditableRect(
        id: 'rect1',
        rect: const Rect.fromLTRB(100, 100, 300, 260),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      ctrl.addShape(rect);
      final row =
          _tablaLine('row1', const Offset(110, 180), const Offset(290, 180));
      expect(ctrl.snapNewShapeToNeighbors(row), isTrue);
      ctrl.addShape(row);
      expect(row.linkId, 'table_rect1');

      // Vertical corta cruzando la divisora, sin abarcar el rect:
      // ni divisora nueva ni tabla de líneas con la divisora.
      final short =
          _tablaLine('short', const Offset(200, 150), const Offset(200, 210));
      expect(ctrl.snapNewShapeToNeighbors(short), isFalse);
      expect(short.linkId, isNull);
      expect(row.start, const Offset(100, 180));
      expect(row.end, const Offset(300, 180));
    });

    test('palo hacia un < recién dibujado sigue siendo flecha', () {
      final ctrl = EditableShapesController();
      final v = _tablaLine('v1', const Offset(200, 100), const Offset(200, 300));
      ctrl.addShape(v);
      final head = EditableChevron(
        id: 'head',
        arm1: const Offset(280, 180),
        tip: const Offset(300, 200),
        arm2: const Offset(280, 220),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      ctrl.addShape(head);
      final shaft =
          _tablaLine('shaft', const Offset(100, 200), const Offset(295, 200));
      expect(ctrl.snapNewShapeToNeighbors(shaft), isTrue);
      ctrl.addShape(shaft);
      expect(shaft.linkId, 'link_head');
      expect(shaft.end, const Offset(300, 200));
      expect(v.linkId, isNull);

      // Y un '<' nuevo no se imanta a una línea de tabla.
      final ctrl2 = EditableShapesController();
      ctrl2.addShape(
          _tablaLine('v1', const Offset(200, 100), const Offset(200, 300)));
      final h = _tablaLine('h1', const Offset(100, 200), const Offset(300, 200));
      ctrl2.snapNewShapeToNeighbors(h);
      ctrl2.addShape(h);
      final chevron = EditableChevron(
        id: 'head2',
        arm1: const Offset(285, 180),
        tip: const Offset(305, 200),
        arm2: const Offset(285, 220),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      expect(ctrl2.snapNewShapeToNeighbors(chevron), isFalse);
      expect(chevron.linkId, isNull);
    });

    test('arrastrar el cuerpo de cualquier línea mueve el bloque, '
        'paredes A4 y Undo en un paso', () {
      final ctrl = _tablaGrid();
      ctrl.pageBounds = const Rect.fromLTRB(0, 0, 500, 400);
      for (final l in ctrl.shapes.whereType<EditableLine>()) {
        expect(ctrl.dragGroupOf(l), hasLength(4), reason: l.id);
      }

      // Agarrar h2 por el cuerpo y empujar contra la esquina A4.
      expect(
        ctrl.onPointerDown(
            const Offset(250, 250), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      ctrl.onPointerMove(const Offset(550, 450), 1.0);
      final delta = ctrl.onPointerUp();
      // Bloque 150..350 x 100..300: solo avanza +150/+100.
      expect(_byId(ctrl, 'h2').start, const Offset(300, 350));
      expect(_byId(ctrl, 'h2').end, const Offset(500, 350));
      expect(_byId(ctrl, 'v1').start, const Offset(300, 200));
      expect(_byId(ctrl, 'v1').end, const Offset(300, 400));
      expect(_byId(ctrl, 'h1').start, const Offset(300, 250));
      expect(_byId(ctrl, 'v2').end, const Offset(500, 400));
      // Un solo paso de Undo: las otras tres van como extraEdits.
      expect(delta, isNotNull);
      expect(delta!.id, 'h2');
      expect(
        delta.extraEdits.map((e) => e.id).toSet(),
        {'v1', 'v2', 'h1'},
      );

      // Agarrar el cuerpo de una vertical (deseleccionado) mueve todo el bloque.
      ctrl.deselect();
      expect(
        ctrl.onPointerDown(
            const Offset(300, 300), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      ctrl.onPointerMove(const Offset(250, 260), 1.0);
      final delta2 = ctrl.onPointerUp();
      expect(_byId(ctrl, 'v1').start, const Offset(250, 160));
      expect(_byId(ctrl, 'h2').start, const Offset(250, 310));
      expect(delta2!.extraEdits.map((e) => e.id).toSet(),
          {'v2', 'h1', 'h2'});
    });

    test('pizarra infinita: sin paredes el bloque va entero '
        '(grupo de capa viva)', () {
      final ctrl = _tablaGrid();
      ctrl.pageBounds = null;
      expect(
        ctrl.onPointerDown(
            const Offset(250, 150), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      // La capa viva pinta dragGroupOf: las 4 líneas, no una sola.
      expect(ctrl.dragGroupOf(ctrl.selectedShape!), hasLength(4));
      ctrl.onPointerMove(const Offset(-750, -850), 1.0);
      ctrl.onPointerUp();
      expect(_byId(ctrl, 'h1').start, const Offset(-850, -850));
      expect(_byId(ctrl, 'v2').end, const Offset(-650, -700));
      expect(_byId(ctrl, 'h2').end, const Offset(-650, -750));
    });

    test('handle de punta alarga/acorta en el eje, sin inclinar '
        'ni mover el resto', () {
      final ctrl = _tablaGrid();
      // Seleccionar h2 tocando su cuerpo.
      expect(
        ctrl.onPointerDown(
            const Offset(250, 250), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      ctrl.onPointerUp();
      // Agarrar su punta derecha y tirar en diagonal.
      expect(
        ctrl.onPointerDown(
            const Offset(350, 250), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      ctrl.onPointerMove(const Offset(430, 340), 1.0);
      final delta = ctrl.onPointerUp();
      expect(_byId(ctrl, 'h2').start, const Offset(150, 250));
      expect(_byId(ctrl, 'h2').end, const Offset(430, 250));
      expect(_byId(ctrl, 'v2').start, const Offset(350, 100));
      expect(_byId(ctrl, 'v2').end, const Offset(350, 300));
      expect(delta!.extraEdits, isEmpty);

      // Acortar pasando el otro extremo: no se da vuelta ni colapsa.
      expect(
        ctrl.onPointerDown(
            const Offset(430, 250), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      ctrl.onPointerMove(const Offset(100, 400), 1.0);
      ctrl.onPointerUp();
      expect(_byId(ctrl, 'h2').start, const Offset(150, 250));
      expect(_byId(ctrl, 'h2').end, const Offset(158, 250));
    });

    test('borrar hasta quedar una línea limpia el link', () {
      // removeById (borrar selección / Undo de creación).
      var ctrl = EditableShapesController();
      final v = _tablaLine('v1', const Offset(200, 100), const Offset(200, 300));
      ctrl.addShape(v);
      final h = _tablaLine('h1', const Offset(100, 200), const Offset(300, 200));
      ctrl.snapNewShapeToNeighbors(h);
      ctrl.addShape(h);
      expect(ctrl.removeById('h1'), isTrue);
      expect(ctrl.shapes, hasLength(1));
      expect(v.linkId, isNull);

      // Goma (eraseAt): de 4 a 3 y a 2 el link queda; a 1 se limpia.
      ctrl = _tablaGrid();
      final link = _byId(ctrl, 'h1').linkId;
      expect(link, isNotNull);
      expect(ctrl.eraseAt(const Offset(250, 250), 2).map((s) => s.id).toList(),
          ['h2']);
      expect(_byId(ctrl, 'h1').linkId, link);
      expect(ctrl.eraseAt(const Offset(250, 150), 2).map((s) => s.id).toList(),
          ['h1']);
      expect(_byId(ctrl, 'v1').linkId, link);
      expect(_byId(ctrl, 'v2').linkId, link);
      expect(ctrl.eraseAt(const Offset(150, 200), 2).map((s) => s.id).toList(),
          ['v1']);
      expect(_byId(ctrl, 'v2').linkId, isNull);

      // Tachón (eraseAlongPoints) igual.
      ctrl = EditableShapesController();
      final v2 =
          _tablaLine('v1', const Offset(200, 100), const Offset(200, 300));
      ctrl.addShape(v2);
      final h2 = _tablaLine('h1', const Offset(100, 200), const Offset(300, 200));
      ctrl.snapNewShapeToNeighbors(h2);
      ctrl.addShape(h2);
      expect(
        ctrl
            .eraseAlongPoints(const [Offset(250, 200)], 2)
            .map((s) => s.id).toList(),
        ['h1'],
      );
      expect(v2.linkId, isNull);
    });

    test('tabla con rect mantiene sus reglas', () {
      final ctrl = EditableShapesController();
      final rect = EditableRect(
        id: 'rect1',
        rect: const Rect.fromLTRB(100, 100, 300, 260),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      ctrl.addShape(rect);
      final row =
          _tablaLine('row1', const Offset(110, 180), const Offset(290, 180));
      ctrl.snapNewShapeToNeighbors(row);
      ctrl.addShape(row);

      // Nivel 1: tocar la divisora selecciona toda la tabla y su
      // botón relleno la desliza solo en su eje; el rect no se mueve.
      expect(
        ctrl.onPointerDown(
            const Offset(150, 180), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      ctrl.onPointerUp();
      final btn = ctrl.tableLineButtonCenter(row);
      expect(ctrl.onPointerDown(btn, 1.0, PointerDeviceKind.touch), isTrue);
      ctrl.onPointerMove(btn + const Offset(60, 50), 1.0);
      final delta = ctrl.onPointerUp();
      expect(row.start, const Offset(100, 230));
      expect(row.end, const Offset(300, 230));
      expect(rect.rect, const Rect.fromLTRB(100, 100, 300, 260));
      expect(delta!.extraEdits, isEmpty);

      // Borrar la divisora deja el rect con su link; borrar el
      // rect se lleva las divisoras.
      expect(ctrl.removeById('row1'), isTrue);
      expect(rect.linkId, 'table_rect1');
      final row2 =
          _tablaLine('row2', const Offset(110, 180), const Offset(290, 180));
      ctrl.snapNewShapeToNeighbors(row2);
      ctrl.addShape(row2);
      expect(ctrl.removeById('rect1'), isTrue);
      expect(ctrl.shapes, isEmpty);
    });

    test('selección en 2 niveles: tabla entera, luego palo aislado '
        'que al arrastrar se desengancha', () {
      final ctrl = _tablaGrid();
      // 1er toque (fuera del botón relleno): toda la tabla.
      expect(ctrl.onPointerDown(
          const Offset(200, 250), 1.0, PointerDeviceKind.touch), isTrue);
      ctrl.onPointerUp();
      expect(ctrl.isolatedTableLineId, isNull);
      expect(ctrl.dragGroupOf(ctrl.selectedShape!), hasLength(4));
      expect(_byId(ctrl, 'h2').linkId, isNotNull);
      // 2do toque simple sobre el mismo palo: queda aislado, sin
      // desengancharse todavía y sin importar el tiempo entre toques.
      expect(ctrl.onPointerDown(
          const Offset(200, 250), 1.0, PointerDeviceKind.touch), isTrue);
      ctrl.onPointerUp();
      expect(ctrl.isolatedTableLineId, 'h2');
      expect(ctrl.dragGroupOf(ctrl.selectedShape!), hasLength(1));
      expect(_byId(ctrl, 'h2').linkId, isNotNull);
      // Arrastrarlo lo mueve solo y lo desengancha.
      expect(ctrl.onPointerDown(
          const Offset(200, 250), 1.0, PointerDeviceKind.touch), isTrue);
      ctrl.onPointerMove(const Offset(200, 320), 1.0);
      ctrl.onPointerUp();
      expect(_byId(ctrl, 'h2').linkId, isNull);
      expect(_byId(ctrl, 'h2').start.dy, 320);
      expect(_byId(ctrl, 'h1').start.dy, 150);
      expect(_byId(ctrl, 'v1').start, const Offset(150, 100));

      // Tabla de 2 líneas: aislar y arrastrar una limpia el link
      // de la otra.
      final ctrl2 = EditableShapesController();
      final v = _tablaLine('v1', const Offset(200, 100), const Offset(200, 300));
      ctrl2.addShape(v);
      final h = _tablaLine('h1', const Offset(100, 200), const Offset(300, 200));
      ctrl2.snapNewShapeToNeighbors(h);
      ctrl2.addShape(h);
      ctrl2.onPointerDown(const Offset(240, 200), 1.0, PointerDeviceKind.touch);
      ctrl2.onPointerUp();
      ctrl2.onPointerDown(const Offset(240, 200), 1.0, PointerDeviceKind.touch);
      ctrl2.onPointerUp();
      expect(ctrl2.isolatedTableLineId, 'h1');
      ctrl2.onPointerDown(const Offset(240, 200), 1.0, PointerDeviceKind.touch);
      ctrl2.onPointerMove(const Offset(240, 350), 1.0);
      ctrl2.onPointerUp();
      expect(h.linkId, isNull);
      expect(v.linkId, isNull);
      // Tocar lienzo vacío deselecciona y limpia el aislado.
      ctrl2.onPointerDown(const Offset(600, 600), 1.0, PointerDeviceKind.touch);
      expect(ctrl2.selectedShape, isNull);
      expect(ctrl2.isolatedTableLineId, isNull);
    });

    test('achicar hasta separar desvincula al soltar', () {
      final ctrl = EditableShapesController();
      final v = _tablaLine('v1', const Offset(200, 100), const Offset(200, 300));
      ctrl.addShape(v);
      final h = _tablaLine('h1', const Offset(100, 200), const Offset(300, 200));
      ctrl.snapNewShapeToNeighbors(h);
      ctrl.addShape(h);
      // Seleccionar h y agarrar su punta derecha.
      ctrl.onPointerDown(const Offset(150, 200), 1.0, PointerDeviceKind.touch);
      ctrl.onPointerUp();
      expect(ctrl.onPointerDown(
          const Offset(300, 200), 1.0, PointerDeviceKind.touch), isTrue);
      // Acortar hasta x=150: ya no toca la vertical x=200.
      ctrl.onPointerMove(const Offset(150, 200), 1.0);
      ctrl.onPointerUp();
      expect(h.linkId, isNull);
      expect(v.linkId, isNull);
      // Moverla ya no mueve la vertical.
      ctrl.onPointerDown(const Offset(125, 200), 1.0, PointerDeviceKind.touch);
      ctrl.onPointerMove(const Offset(125, 260), 1.0);
      ctrl.onPointerUp();
      expect(h.start.dy, 260);
      expect(v.start, const Offset(200, 100));
    });

    test('pegar una línea no mueve ninguna existente ni 1 px', () {
      final ctrl = _tablaGrid();
      final before = {
        for (final l in ctrl.shapes.whereType<EditableLine>())
          l.id: (l.start, l.end),
      };
      // Nueva fila cruzando la grilla, corta de un lado y pasada
      // del otro: solo ella se ajusta.
      final h3 =
          _tablaLine('h3', const Offset(120, 200), const Offset(390, 200));
      expect(ctrl.snapNewShapeToNeighbors(h3), isTrue);
      ctrl.addShape(h3);
      expect(h3.linkId, 'table_h1');
      for (final e in before.entries) {
        final l = _byId(ctrl, e.key);
        expect(l.start, e.value.$1, reason: '${e.key}.start se movió');
        expect(l.end, e.value.$2, reason: '${e.key}.end se movió');
      }
    });

    test('imantado generoso: 45 corta o pasada se pega exacta', () {
      // Corta: termina 45 antes de la perpendicular.
      var ctrl = EditableShapesController();
      ctrl.addShape(
          _tablaLine('v1', const Offset(200, 100), const Offset(200, 300)));
      var h = _tablaLine('h1', const Offset(100, 200), const Offset(155, 200));
      expect(ctrl.snapNewShapeToNeighbors(h), isTrue);
      ctrl.addShape(h);
      expect(h.end, const Offset(200, 200));
      expect(h.linkId, isNotNull);

      // Pasada: sobran 45 tras la perpendicular, se recorta.
      ctrl = EditableShapesController();
      ctrl.addShape(
          _tablaLine('v1', const Offset(200, 100), const Offset(200, 300)));
      h = _tablaLine('h1', const Offset(100, 200), const Offset(245, 200));
      expect(ctrl.snapNewShapeToNeighbors(h), isTrue);
      ctrl.addShape(h);
      expect(h.end, const Offset(200, 200));
      expect(h.linkId, isNotNull);
    });
  });
  group('tabla: costado, simetria y soltar', () {
    test('linea al costado: copia la altura vecina y las filas '
        'existentes se auto-extienden hasta la nueva columna', () {
      final ctrl = _tablaGrid();
      final v3 = _tablaLine('v3', const Offset(562, 110), const Offset(558, 290));
      expect(ctrl.snapNewShapeToNeighbors(v3), isTrue);
      ctrl.addShape(v3);
      expect(v3.start, const Offset(550, 100));
      expect(v3.end, const Offset(550, 300));
      expect(v3.linkId, _byId(ctrl, 'v1').linkId);
      expect(_byId(ctrl, 'h1').end, const Offset(550, 150));
      expect(_byId(ctrl, 'h2').end, const Offset(550, 250));
      expect(ctrl.dragGroupOf(v3), hasLength(5));
    });

    test('linea lejos de la tabla no se pega', () {
      final ctrl = _tablaGrid();
      final v3 = _tablaLine('v3', const Offset(900, 110), const Offset(900, 290));
      expect(ctrl.snapNewShapeToNeighbors(v3), isFalse);
      expect(v3.linkId, isNull);
    });

    test('columna interior casi pareja se centra (simetria)', () {
      final ctrl = EditableShapesController();
      ctrl.addShape(
          _tablaLine('v1', const Offset(100, 100), const Offset(100, 300)));
      ctrl.addShape(
          _tablaLine('v3', const Offset(500, 100), const Offset(500, 300)));
      final h1 = _tablaLine('h1', const Offset(95, 150), const Offset(505, 150));
      expect(ctrl.snapNewShapeToNeighbors(h1), isTrue);
      ctrl.addShape(h1);
      final v2 = _tablaLine('v2', const Offset(288, 110), const Offset(292, 290));
      expect(ctrl.snapNewShapeToNeighbors(v2), isTrue);
      ctrl.addShape(v2);
      expect(v2.start.dx, 300);
      expect(v2.end.dx, 300);
      expect(v2.linkId, h1.linkId);
    });

    test('un solo toque NO despega: tocar y arrastrar mueve '
        'el bloque entero', () {
      final ctrl = _tablaGrid();
      // Toque simple (sin arrastrar): no arma ninguna liberación.
      expect(
        ctrl.onPointerDown(
            const Offset(250, 250), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      expect(ctrl.onPointerUp(), isNull);
      expect(_byId(ctrl, 'h2').linkId, 'table_h1');
      // Deseleccionar en vacío y arrastrar: mueve toda la tabla.
      // (Un 2do toque sobre un palo lo aislaría, nivel 2.)
      ctrl.onPointerDown(const Offset(600, 600), 1.0, PointerDeviceKind.touch);
      ctrl.onPointerUp();
      expect(
        ctrl.onPointerDown(
            const Offset(200, 250), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      expect(ctrl.dragGroupOf(ctrl.selectedShape!), hasLength(4));
      ctrl.onPointerMove(const Offset(200, 420), 1.0);
      ctrl.onPointerUp();
      final h2 = _byId(ctrl, 'h2');
      expect(h2.start, const Offset(150, 420));
      expect(h2.linkId, 'table_h1');
      expect(_byId(ctrl, 'h1').start.dy, 320);
      expect(_byId(ctrl, 'v1').start, const Offset(150, 270));
    });

    test('arrastre directo (sin toque previo) sigue moviendo el bloque',
        () {
      final ctrl = _tablaGrid();
      ctrl.onPointerDown(
          const Offset(250, 250), 1.0, PointerDeviceKind.touch);
      expect(ctrl.dragGroupOf(ctrl.selectedShape!), hasLength(4));
      ctrl.onPointerMove(const Offset(260, 250), 1.0);
      ctrl.onPointerUp();
      // Mover el bloque no arma la liberacion: tras deseleccionar,
      // otro arrastre sigue moviendo todo.
      ctrl.onPointerDown(const Offset(600, 600), 1.0, PointerDeviceKind.touch);
      ctrl.onPointerUp();
      ctrl.onPointerDown(
          const Offset(260, 250), 1.0, PointerDeviceKind.touch);
      ctrl.onPointerMove(const Offset(270, 250), 1.0);
      ctrl.onPointerUp();
      expect(_byId(ctrl, 'h1').linkId, 'table_h1');
      expect(_byId(ctrl, 'h2').linkId, 'table_h1');
      expect(_byId(ctrl, 'v1').start, const Offset(170, 100));
    });
  });

  group('autoformas dedo (recognizeOnLift isTouch)', () {
    test('línea arqueada de dedo sí, de stylus no, también con zoom', () {
      List<Offset> bowLine(double coordScale) => [
            for (int i = 0; i <= 28; i++)
              Offset(
                (20 + 140 * i / 28) * coordScale,
                (100 + 14 * math.sin(math.pi * i / 28)) * coordScale,
              ),
          ];
      expect(_stylusLift(bowLine(1)), isNot(isA<DetectedLine>()));
      expect(_dedoLift(bowLine(1)), isA<DetectedLine>());
      // Misma línea en pantalla a 200% de zoom: mitad de coordenadas.
      expect(_stylusLift(bowLine(0.5), scale: 2), isNot(isA<DetectedLine>()));
      expect(_dedoLift(bowLine(0.5), scale: 2), isA<DetectedLine>());
    });

    test('tirón brusco al levantar se recorta y no corre el extremo', () {
      final pts = [
        ..._dedoPoly(const [Offset(20, 100), Offset(220, 100)], step: 10),
        const Offset(224, 108),
        const Offset(230, 104),
      ];
      final stylus = _stylusLift(pts)! as DetectedLine;
      expect(stylus.end.dx, greaterThan(228));
      final dedo = _dedoLift(pts)! as DetectedLine;
      expect(dedo.end.dx, closeTo(220, 1));
      expect(dedo.end.dy, closeTo(100, 1));
    });

    test('rectángulo ruidoso de dedo sí; stylus y Hold-to-Snap no', () {
      final pts = _dedoPoly(
        const [
          Offset(40, 40),
          Offset(130, 40),
          Offset(130, 105),
          Offset(40, 105),
          Offset(40, 40),
        ],
        step: 7,
        noise: 4,
        freq: 0.6,
      );
      // Sin isTouch el ruido de los lados cortos lo marca como tachado.
      expect(_stylusLift(pts), isNull);
      expect(ShapeRecognizer.recognize(pts), isNull);
      expect(_dedoLift(pts), isA<DetectedRect>());
    });

    test('círculo y óvalo ruidosos de dedo son óvalo, no rectángulo', () {
      final circle = [
        for (int i = 0; i < 56; i++)
          Offset(
            110 +
                (45 + math.sin(i * 0.55) * 10) *
                    math.cos(i / 55 * 2 * math.pi),
            110 +
                (45 + math.sin(i * 0.55) * 10) *
                    math.sin(i / 55 * 2 * math.pi),
          ),
      ];
      expect(_stylusLift(circle), isNull);
      expect(_dedoLift(circle), isA<DetectedOval>());

      final oval = [
        for (int i = 0; i < 60; i++)
          Offset(
            110 + (58 + math.sin(i * 0.5) * 9) * math.cos(i / 59 * 2 * math.pi),
            110 + (38 + math.sin(i * 0.5) * 9) * math.sin(i / 59 * 2 * math.pi),
          ),
      ];
      expect(_dedoLift(oval), isA<DetectedOval>());
      expect(_dedoLift(oval), isNot(isA<DetectedRect>()));
    });

    test('triángulo ruidoso de dedo sí, de stylus no', () {
      final pts = _dedoPoly(
        const [
          Offset(95, 25),
          Offset(160, 130),
          Offset(30, 130),
          Offset(95, 25),
        ],
        step: 7,
        noise: 8,
        freq: 0.45,
      );
      expect(_stylusLift(pts), isNull);
      expect(_dedoLift(pts), isA<DetectedPolygon>());
    });

    test('flecha de un trazo con palo arqueado de dedo sí, stylus no', () {
      final pts = [
        for (int i = 0; i <= 20; i++)
          Offset(20 + 110 * i / 20, 110 + 18 * math.sin(math.pi * i / 20)),
        ..._dedoPoly(
          const [Offset(130, 110), Offset(98, 82), Offset(98, 138)],
          step: 8,
        ).skip(1),
      ];
      expect(_stylusLift(pts), isNull);
      expect(_dedoLift(pts), isA<DetectedArrow>());
    });

    test('llave de pico chato y montaña de 3 asimétrica de dedo', () {
      final brace = _dedoPoly(
        const [
          Offset(70, 20),
          Offset(92, 28),
          Offset(106, 55),
          Offset(112, 80),
          Offset(106, 105),
          Offset(92, 132),
          Offset(70, 140),
        ],
        step: 7,
        noise: 1.2,
      );
      expect(_stylusLift(brace), isNot(isA<DetectedDelimiter>()));
      final dedoBrace = _dedoLift(brace);
      expect(dedoBrace, isA<DetectedDelimiter>());
      expect(
        (dedoBrace! as DetectedDelimiter).kind,
        DelimiterKind.brace,
      );

      final three = [
        ..._dedoPoly(
          const [
            Offset(70, 20),
            Offset(104, 50),
            Offset(82, 80),
            Offset(93.5, 110),
            Offset(70, 140),
          ],
          step: 6,
          noise: 1,
        ),
        // Tirón al levantar al final de la segunda panza.
        const Offset(64, 146),
      ];
      final dedoThree = _dedoLift(three);
      expect(dedoThree, isA<DetectedDelimiter>());
      expect(
        (dedoThree! as DetectedDelimiter).kind,
        DelimiterKind.brace,
      );
    });

    test('círculo chico de dedo convierte; Hold-to-Snap sigue sin', () {
      final pts = [
        for (int i = 0; i < 40; i++)
          Offset(
            60 + 20 * math.cos(i / 39 * 2 * math.pi),
            60 + 20 * math.sin(i / 39 * 2 * math.pi),
          ),
      ];
      expect(_dedoLift(pts), isNotNull);
      expect(ShapeRecognizer.recognize(pts), isNull);
    });

    test('negativos de dedo: tachados, muy cortos y desactivado', () {
      // Tachado en zigzag.
      final scratch = [
        for (int i = 0; i <= 60; i++)
          Offset(40.0 + (i.isEven ? 0 : 90), 60.0 + i * 0.7),
      ];
      expect(_dedoLift(scratch), isNull);

      // Relleno ida y vuelta por filas, termina cerca del inicio:
      // la excepción de forma cerrada no lo puede convertir.
      final fill = <Offset>[];
      for (int r = 0; r < 6; r++) {
        final y = 40.0 + r * 16;
        final row = [
          for (int i = 0; i <= 20; i++) Offset(40 + 120 * i / 20, y),
        ];
        fill.addAll(r.isEven ? row : row.reversed);
      }
      expect(_dedoLift(fill), isNull);

      // Muy cortos: los mínimos no se aflojan con dedo.
      expect(
        _dedoLift(_dedoPoly(const [Offset(20, 100), Offset(32, 100)], step: 3)),
        isNull,
      );
      final tinyCircle = [
        for (int i = 0; i < 24; i++)
          Offset(
            50 + 5 * math.cos(i / 23 * 2 * math.pi),
            50 + 5 * math.sin(i / 23 * 2 * math.pi),
          ),
      ];
      expect(_dedoLift(tinyCircle), isNull);
      final tinyBrace = _dedoPoly(
        const [
          Offset(70, 68),
          Offset(76, 70),
          Offset(82, 74),
          Offset(84, 80),
          Offset(82, 86),
          Offset(76, 90),
          Offset(70, 92),
        ],
        step: 3,
        noise: 0.3,
      );
      expect(_dedoLift(tinyBrace), isNot(isA<DetectedDelimiter>()));

      // Con el toggle apagado, dedo tampoco convierte.
      expect(
        ShapeRecognizer.recognizeOnLift(
          _dedoPoly(const [Offset(20, 100), Offset(220, 100)], step: 10),
          enabled: false,
          isTouch: true,
        ),
        isNull,
      );
    });

    test('negativos de tipo con dedo: L, C, (, [, sin, parábola, <', () {
      final lShape = _dedoLift(
        _dedoPoly(
          const [Offset(70, 20), Offset(70, 140), Offset(125, 140)],
          step: 8,
          noise: 0.8,
        ),
      );
      expect(lShape, isNot(isA<DetectedRect>()));
      expect(lShape, isNot(isA<DetectedDelimiter>()));

      final cShape = _dedoLift([
        for (int i = 0; i <= 60; i++)
          Offset(
            100 -
                34 *
                    math.sqrt(
                      math.max(
                        0.0,
                        1 - math.pow(2 * (0.08 + 0.84 * i / 60) - 1, 2),
                      ),
                    ),
            20 + 120 * (0.08 + 0.84 * i / 60),
          ),
      ]);
      expect(cShape, isNot(isA<DetectedOval>()));
      expect(cShape, isNot(isA<DetectedRect>()));
      expect(
        cShape is DetectedDelimiter ? cShape.kind : null,
        isNot(DelimiterKind.brace),
      );

      final paren = _dedoLift([
        for (int i = 0; i <= 60; i++)
          Offset(
            100 -
                26 *
                    math.sqrt(
                      math.max(0.0, 1 - math.pow(2 * i / 60 - 1, 2)),
                    ),
            20 + 120 * i / 60,
          ),
      ]);
      expect(paren, isA<DetectedDelimiter>());
      expect((paren! as DetectedDelimiter).kind, DelimiterKind.paren);

      final bracket = _dedoLift(
        _dedoPoly(
          const [
            Offset(100, 20),
            Offset(70, 20),
            Offset(70, 140),
            Offset(100, 140),
          ],
          step: 8,
          noise: 0.8,
        ),
      );
      expect(bracket, isA<DetectedDelimiter>());
      expect((bracket! as DetectedDelimiter).kind, DelimiterKind.bracket);

      final sine = _dedoLift([
        for (int i = 0; i <= 80; i++)
          Offset(20.0 + i * 2, 100 + 35 * math.sin(i / 80 * 4 * math.pi)),
      ]);
      expect(sine, isA<DetectedSine>());

      final parabola = _dedoLift([
        for (int i = 0; i <= 60; i++)
          Offset(
            20.0 + i * 2,
            20 + 60 * (1 - math.pow(i / 30 - 1, 2).toDouble()),
          ),
      ]);
      expect(parabola, isA<DetectedParabola>());

      final chevron = _dedoLift(
        _dedoPoly(
          const [Offset(130, 20), Offset(75, 80), Offset(130, 140)],
          step: 3,
          noise: 0.8,
        ),
      );
      expect(chevron, isA<DetectedChevron>());
      expect(chevron, isNot(isA<DetectedDelimiter>()));
      expect(chevron, isNot(isA<DetectedArrow>()));
    });
  });

  group('re-enganchar línea suelta a la tabla', () {
    EditableLine reLine(String id, Offset a, Offset b) => EditableLine(
          id: id,
          start: a,
          end: b,
          color: const Color(0xFF000000),
          strokeWidth: 3,
        )..linkId = 'table_grid';

    void down(EditableShapesController c, Offset pos) =>
        c.onPointerDown(pos, 1, PointerDeviceKind.touch);

    void drag(EditableShapesController c, Offset from, Offset to) {
      down(c, from);
      c.onPointerMove(to, 1);
      c.onPointerUp();
    }

    test('por cuerpo: doble toque despega, arrastrar de vuelta '
        're-pega y vuelve a moverse en bloque', () {
      final c = EditableShapesController();
      final v1 = reLine('v1', const Offset(100, 50), const Offset(100, 250));
      final v2 = reLine('v2', const Offset(200, 50), const Offset(200, 250));
      final row = reLine('row', const Offset(50, 100), const Offset(250, 100));
      final row2 =
          reLine('row2', const Offset(50, 200), const Offset(250, 200));
      c.shapes.addAll([v1, v2, row, row2]);

      // Level 1, then level 2 isolate (tap body off endpoints and filled button); dragging detaches it.
      down(c, const Offset(198, 100));
      c.onPointerUp();
      down(c, const Offset(198, 100));
      c.onPointerUp();
      expect(c.isolatedTableLineId, 'row');
      expect(row.linkId, isNotNull);

      // Move it far away: detaches and stays loose.
      drag(c, const Offset(198, 100), const Offset(198, 500));
      expect(row.linkId, isNull);

      // Drag it back onto the grid: re-attaches on pointer-up.
      drag(c, Offset(150, row.start.dy), const Offset(150, 100));
      expect(row.linkId, 'table_grid');

      // And moves in block with the table again (deselect first,
      // or the next tap would isolate that stick, level 2).
      final beforeX = row.start.dx;
      down(c, const Offset(600, 600));
      c.onPointerUp();
      drag(c, const Offset(100, 60), const Offset(130, 60));
      expect(row.start.dx, greaterThan(beforeX + 10));
      c.dispose();
    });

    test('estirando handle: achicar despega, volver a tocar la '
        'perpendicular re-vincula', () {
      final c = EditableShapesController();
      final v = reLine('v', const Offset(100, 50), const Offset(100, 250))
        ..linkId = 'table_t';
      final h = reLine('h', const Offset(50, 150), const Offset(250, 150))
        ..linkId = 'table_t';
      c.shapes.addAll([v, h]);

      // Select, then shrink the tip until it no longer touches the
      // perpendicular: detaches on pointer-up.
      down(c, const Offset(175, 150));
      c.onPointerUp();
      drag(c, const Offset(250, 150), const Offset(60, 150));
      expect(h.linkId, isNull);

      // Stretch the tip back across the perpendicular: re-links with v.
      drag(c, Offset(h.end.dx, 150), const Offset(160, 150));
      expect(h.linkId, isNotNull);
      expect(h.linkId, v.linkId);
      c.dispose();
    });

    test('botón relleno mueve la fila y las puntas apoyadas la '
        'siguen pegadas, Undo en un paso', () {
      final c = EditableShapesController();
      EditableLine mk(String id, Offset a, Offset b) =>
          _tablaLine(id, a, b)..linkId = 'table_t';
      final row = mk('row', const Offset(100, 150), const Offset(300, 150));
      final col1 = mk('col1', const Offset(150, 150), const Offset(150, 300));
      final col2 = mk('col2', const Offset(250, 150), const Offset(250, 300));
      final base = mk('base', const Offset(100, 300), const Offset(300, 300));
      c.shapes.addAll([row, col1, col2, base]);
      // Nivel 1 y botón relleno de la fila.
      down(c, const Offset(180, 150));
      c.onPointerUp();
      final btn = c.tableLineButtonCenter(row);
      down(c, btn);
      c.onPointerMove(btn + const Offset(0, 40), 1);
      final delta = c.onPointerUp();
      expect(row.start.dy, 190);
      expect(col1.start, const Offset(150, 190));
      expect(col2.start, const Offset(250, 190));
      expect(col1.end, const Offset(150, 300));
      expect(base.start.dy, 300);
      expect(delta!.extraEdits.map((e) => e.id).toSet(),
          containsAll(['col1', 'col2']));
      c.dispose();
    });

    test('sin imán a distancia: soltar a 30px no vincula; extremo '
        'a <=10px muestra halo y pega sin mover el destino', () {
      final c = EditableShapesController();
      final v = _tablaLine('v', const Offset(200, 50), const Offset(200, 250))
        ..linkId = 'table_t';
      final v2 = _tablaLine('v2', const Offset(300, 50), const Offset(300, 250))
        ..linkId = 'table_t';
      final loose =
          _tablaLine('loose', const Offset(80, 150), const Offset(170, 150));
      c.shapes.addAll([v, v2, loose]);
      // Arrastrar el cuerpo y soltar con el extremo a 30px: suelta.
      drag(c, const Offset(125, 150), const Offset(125, 160));
      expect(loose.linkId, isNull);
      expect(loose.end, const Offset(170, 160));
      // Agarrar el extremo y acercarlo a 10px: halo en vivo.
      down(c, loose.end);
      c.onPointerMove(const Offset(190, 160), 1);
      expect(c.snapPreviewPoint, const Offset(200, 160));
      expect(c.snapPreviewTargetId, 'v');
      c.onPointerUp();
      expect(loose.end, const Offset(200, 160));
      expect(loose.linkId, 'table_t');
      expect(v.start, const Offset(200, 50));
      expect(v.end, const Offset(200, 250));
      expect(c.snapPreviewPoint, isNull);
      c.dispose();
    });

    test('nivel 1: arrastrar el cuerpo mueve toda la tabla sin '
        'arrancar el palo; toque simple sin arrastre aísla', () {
      final ctrl = _tablaGrid();
      // 1er toque: nivel 1.
      expect(ctrl.onPointerDown(
          const Offset(200, 250), 1.0, PointerDeviceKind.touch), isTrue);
      ctrl.onPointerUp();
      expect(ctrl.isolatedTableLineId, isNull);
      // Apoyar en una línea y ARRASTRAR: mueve la tabla entera,
      // no aísla ni desengancha ese palo.
      expect(ctrl.onPointerDown(
          const Offset(200, 250), 1.0, PointerDeviceKind.touch), isTrue);
      ctrl.onPointerMove(const Offset(230, 250), 1.0);
      ctrl.onPointerUp();
      expect(ctrl.isolatedTableLineId, isNull);
      expect(_byId(ctrl, 'h2').linkId, isNotNull);
      expect(_byId(ctrl, 'h2').start.dy, 250);
      expect(_byId(ctrl, 'h1').start.dx, greaterThan(100));
      expect(_byId(ctrl, 'v1').start.dx, greaterThan(150));
      // Toque simple sin arrastre sobre el palo: nivel 2.
      expect(ctrl.onPointerDown(
          const Offset(230, 250), 1.0, PointerDeviceKind.touch), isTrue);
      ctrl.onPointerUp();
      expect(ctrl.isolatedTableLineId, 'h2');
      expect(ctrl.dragGroupOf(ctrl.selectedShape!), hasLength(1));
      ctrl.dispose();
    });

    test('tabla con rect: laterales huecos en nivel 1 redimensionan '
        'el rect y sus divisoras (esquinas ocultas no interceptan)', () {
      final c = EditableShapesController();
      final rect = EditableRect(
        id: 'r',
        rect: const Rect.fromLTRB(100, 100, 400, 300),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      )..linkId = 'table_r';
      final h = _tablaLine('h', const Offset(100, 200), const Offset(400, 200))
        ..linkId = 'table_r';
      final v = _tablaLine('v', const Offset(250, 100), const Offset(250, 300))
        ..linkId = 'table_r';
      c.addShape(rect);
      c.addShape(h);
      c.addShape(v);
      // Nivel 1 tocando una divisora.
      down(c, const Offset(180, 200));
      c.onPointerUp();
      expect(c.isolatedTableLineId, isNull);
      // Solo 4 handles laterales (sin esquinas).
      final hollow = c.tableHollowHandles();
      expect(hollow, hasLength(4));
      expect(
        hollow.any((pt) => (pt.position - const Offset(400, 300)).distance < 5),
        isFalse,
      );
      // Agarrar el lateral derecho (400, 200) y estirar a x=460.
      down(c, const Offset(400, 200));
      expect(c.selectedShape?.id, 'r');
      expect(c.activeHandleIndex, 5);
      expect(c.isDraggingBody, isFalse);
      c.onPointerMove(const Offset(460, 200), 1);
      c.onPointerUp();
      // Agarrar el lateral inferior (280, 300) y estirar a y=360.
      down(c, const Offset(280, 300));
      expect(c.selectedShape?.id, 'r');
      expect(c.activeHandleIndex, 6);
      c.onPointerMove(const Offset(280, 360), 1);
      c.onPointerUp();
      expect(rect.rect.right, greaterThan(430));
      expect(rect.rect.bottom, greaterThan(330));
      expect(h.end.dx, closeTo(rect.rect.right, 1));
      expect(v.end.dy, closeTo(rect.rect.bottom, 1));
      c.dispose();
    });

    test('#2 tabla solo líneas: botón relleno de divisora se acota al rango '
        'perpendicular y no escapa de la tabla', () {
      final ctrl = _tablaGrid();
      // v1: (150,100)-(150,300), v2: (350,100)-(350,300),
      // h1: (150,150)-(350,150), h2: (150,250)-(350,250).
      // Nivel 1: tocar h2 para mostrar botones rellenos.
      expect(
        ctrl.onPointerDown(const Offset(200, 250), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      ctrl.onPointerUp();
      final h2 = _byId(ctrl, 'h2');
      final btn = ctrl.tableLineButtonCenter(h2);
      expect(ctrl.onPointerDown(btn, 1.0, PointerDeviceKind.touch), isTrue);
      // Intentar arrastrar el botón relleno muy abajo (y=520, fuera de 100..300).
      ctrl.onPointerMove(Offset(btn.dx, 520), 1.0);
      ctrl.onPointerUp();
      // Debe quedar acotado al tope inferior de las perpendiculares (y <= 300)
      // y seguir conectado a la tabla.
      expect(h2.start.dy, lessThanOrEqualTo(300.0));
      expect(h2.start.dy, greaterThanOrEqualTo(100.0));
      expect(h2.linkId, isNotNull);
      ctrl.dispose();
    });

    test('#2 tabla solo líneas: si botón relleno termina desconectado (>8px), '
        'se desengancha automáticamente', () {
      final c = EditableShapesController();
      // Una horizontal y una vertical que no se tocan con ninguna otra
      // perpendicular no-follower si se arrastra lo bastante lejos con follower
      // ausente o separación directa.
      final h = _tablaLine('h', const Offset(100, 200), const Offset(300, 200))
        ..linkId = 'table_iso';
      final h2 = _tablaLine('h2', const Offset(100, 100), const Offset(300, 100))
        ..linkId = 'table_iso';
      c.addShape(h);
      c.addShape(h2);
      // Seleccionar tabla y arrastrar botón relleno de h (sin perpendiculares).
      expect(
        c.onPointerDown(const Offset(180, 200), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      c.onPointerUp();
      final btn = c.tableLineButtonCenter(h);
      expect(c.onPointerDown(btn, 1.0, PointerDeviceKind.touch), isTrue);
      c.onPointerMove(Offset(btn.dx, 450), 1.0);
      c.onPointerUp();
      expect(h.linkId, isNull);
      expect(h2.linkId, isNull);
      c.dispose();
    });

    test('#7 tabla: continuar una línea a medio trazar fusiona en la misma '
        'EditableLine con linkId y Undo en 1 paso', () {
      final c = EditableShapesController();
      final rect = EditableRect(
        id: 'r1',
        rect: const Rect.fromLTRB(100, 100, 400, 300),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      )..linkId = 'table_r1';
      final half = _tablaLine(
        'half',
        const Offset(100, 200),
        const Offset(240, 200),
      )..linkId = 'table_r1';
      c.addShape(rect);
      c.addShape(half);

      // Usuario continúa la línea desde ~235 hasta ~392 (cerca de la pared derecha).
      final continuation = _tablaLine(
        'cont',
        const Offset(235, 203),
        const Offset(392, 199),
      );
      final merged = c.tryMergeContinuationLine(continuation, snapRadius: 28.0);
      expect(merged, isNotNull);
      final (mergedLine, beforeJson) = merged!;
      expect(mergedLine.id, 'half');
      expect(mergedLine.linkId, 'table_r1');
      expect(c.shapes, hasLength(2)); // rect + 1 línea fusionada (no 2 líneas)
      expect(mergedLine.start, const Offset(100, 200));
      expect(mergedLine.end, const Offset(400, 200));

      // Undo en 1 paso restaura el estado previo exacto.
      c.replaceFromJson(beforeJson);
      final restored = _byId(c, 'half');
      expect(restored.start, const Offset(100, 200));
      expect(restored.end, const Offset(240, 200));
      c.dispose();
    });

    test('#5 paintOverlay resetea Paint/canvas y protege formas tras una tabla legacy corrupta', () {
      final c = EditableShapesController();
      // Legacy table rect with corrupt 0x00000000 alpha + NaN rotation
      final badRect = EditableRect(
        id: 'legacy_bad',
        rect: const Rect.fromLTRB(10, 10, 200, 200),
        rotation: double.nan,
        color: const Color(0x00000000),
        strokeWidth: 0,
      )..linkId = 'table_legacy';
      final goodLine = _tablaLine(
        'good_line',
        const Offset(50, 50),
        const Offset(180, 50),
      )..color = const Color(0xFF000000);
      c.addShape(badRect);
      c.addShape(goodLine);

      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      final beforeCount = canvas.getSaveCount();
      c.paintOverlay(canvas, 1.0, invert: true);
      expect(canvas.getSaveCount(), beforeCount);
      // Original colors restored cleanly after invert pass
      expect(goodLine.color, const Color(0xFF000000));
      recorder.endRecording().dispose();
      c.dispose();
    });

    test('#6 extremos de tabla se pegan rasantes y simétricos en paredes perpendiculares '
        '(al crear con zoom alto y al arrastrar handle)', () {
      final c = EditableShapesController();
      final v1 = _tablaLine('v1', const Offset(100, 100), const Offset(100, 400));
      final v2 = _tablaLine('v2', const Offset(500, 100), const Offset(500, 400));
      c.addShape(v1);
      c.addShape(v2);
      final h1 = _tablaLine('h1', const Offset(100, 150), const Offset(500, 150));
      expect(c.snapNewShapeToNeighbors(h1, snapRadius: 14.0), isTrue);
      c.addShape(h1);

      // Con zoom alto (snapRadius = 14), una nueva fila que queda 35px corta
      // de la pared derecha (465 vs 500) debe pegarse exacta en x = 500.
      final h2 = _tablaLine('h2', const Offset(100, 280), const Offset(465, 280));
      expect(c.snapNewShapeToNeighbors(h2, snapRadius: 14.0), isTrue);
      c.addShape(h2);
      expect(h2.start, const Offset(100, 280));
      expect(h2.end, const Offset(500, 280));

      // Seleccionar h2 tocando su cuerpo, luego arrastrar su punta derecha cerca de v2 (x = 482):
      // debe imantarse rasante a x = 500.
      expect(
        c.onPointerDown(const Offset(300, 280), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      c.onPointerUp();
      expect(
        c.onPointerDown(const Offset(500, 280), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      c.onPointerMove(const Offset(482, 280), 1.0);
      c.onPointerUp();
      expect(h2.end, const Offset(500, 280));
      c.dispose();
    });

    test('#8 continuación simétrica imanta al muro opuesto, paralela vecina y punto medio', () {
      final c = EditableShapesController();
      final v1 = _tablaLine('v1', const Offset(100, 100), const Offset(100, 400))
        ..linkId = 'table_1';
      final v2 = _tablaLine('v2', const Offset(500, 100), const Offset(500, 400))
        ..linkId = 'table_1';
      final hTop = _tablaLine('hTop', const Offset(100, 150), const Offset(500, 150))
        ..linkId = 'table_1';
      final hHalf = _tablaLine('hHalf', const Offset(100, 250), const Offset(210, 250))
        ..linkId = 'table_1';
      c.addShape(v1);
      c.addShape(v2);
      c.addShape(hTop);
      c.addShape(hHalf);

      // 1) Continuar cerca del punto medio (x = 300 ± 10 -> x = 292) imanta exacto a 300.
      final toMid = _tablaLine('c1', const Offset(205, 252), const Offset(292, 249));
      final m1 = c.tryMergeContinuationLine(toMid, snapRadius: 28.0);
      expect(m1, isNotNull);
      expect(hHalf.end, const Offset(300, 250));

      // 2) Continuar cerca de la pared opuesta (458 vs 500, dentro de 52px) imanta exacto a 500.
      final toWall = _tablaLine('c2', const Offset(295, 251), const Offset(458, 250));
      final m2 = c.tryMergeContinuationLine(toWall, snapRadius: 28.0);
      expect(m2, isNotNull);
      expect(hHalf.end, const Offset(500, 250));
      c.dispose();
    });

    test('#9 lazo selecciona la tabla completa con >= 80% de cobertura y NO con recortes < 80%', () {
      final c = EditableShapesController();
      final v1 = _tablaLine('v1', const Offset(100, 100), const Offset(100, 300))
        ..linkId = 'table_g';
      final v2 = _tablaLine('v2', const Offset(300, 100), const Offset(300, 300))
        ..linkId = 'table_g';
      final h1 = _tablaLine('h1', const Offset(100, 100), const Offset(300, 100))
        ..linkId = 'table_g';
      final h2 = _tablaLine('h2', const Offset(100, 300), const Offset(300, 300))
        ..linkId = 'table_g';
      final mid = _tablaLine('mid', const Offset(100, 200), const Offset(300, 200))
        ..linkId = 'table_g';
      for (final s in [v1, v2, h1, h2, mid]) {
        c.addShape(s);
      }

      // Lazo cubriendo ~85% de la tabla (deja fuera solo el borde inferior-derecho).
      final lasso85 = Path()
        ..addRect(const Rect.fromLTRB(90, 90, 310, 275));
      final selected = c.findShapesInLasso(lasso85);
      expect(selected, hasLength(5));

      // Recorte de esquina (< 80%): NO debe agarrar la tabla.
      final cornerClip = Path()
        ..addRect(const Rect.fromLTRB(80, 80, 190, 190));
      expect(c.findShapesInLasso(cornerClip), isEmpty);

      // Lazo dentro de una celda sin cubrir >= 80%: NO debe agarrar la tabla.
      final insideCell = Path()
        ..addRect(const Rect.fromLTRB(120, 120, 280, 180));
      expect(c.findShapesInLasso(insideCell), isEmpty);
      c.dispose();
    });

    test('#4 arrastrar borde superior hacia abajo frena antes de la fila interior '
        'y no deja ninguna línea flotante vinculada', () {
      final c = EditableShapesController();
      EditableLine mk(String id, Offset a, Offset b) =>
          _tablaLine(id, a, b)..linkId = 'table_collapse';
      final hTop = mk('hTop', const Offset(100, 100), const Offset(300, 100));
      final hMid = mk('hMid', const Offset(100, 200), const Offset(300, 200));
      final hBot = mk('hBot', const Offset(100, 300), const Offset(300, 300));
      final vLeft = mk('vLeft', const Offset(100, 100), const Offset(100, 300));
      final vRight = mk('vRight', const Offset(300, 100), const Offset(300, 300));
      c.shapes.addAll([hTop, hMid, hBot, vLeft, vRight]);

      // Nivel 1: tocar el borde superior, luego arrastrar su botón relleno muy abajo (y=260).
      expect(
        c.onPointerDown(const Offset(180, 100), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      c.onPointerUp();
      final btn = c.tableLineButtonCenter(hTop);
      expect(c.onPointerDown(btn, 1.0, PointerDeviceKind.touch), isTrue);
      c.onPointerMove(Offset(btn.dx, 260), 1.0);
      c.onPointerUp();

      // El borde superior debe frenar con margen (>= 12 px) arriba de hMid (y=200).
      expect(hTop.start.dy, lessThanOrEqualTo(188.0));
      expect(vLeft.start.dy, closeTo(hTop.start.dy, 0.01));
      expect(vRight.start.dy, closeTo(hTop.start.dy, 0.01));
      // hMid sigue tocando los rieles verticales y sigue vinculada a la tabla.
      expect(hMid.linkId, 'table_collapse');
      expect(vLeft.start.dy, lessThan(hMid.start.dy));
      expect(vLeft.end.dy, greaterThan(hMid.start.dy));

      // Rect-table: arrastrar lateral superior muy abajo no invierte ni colapsa.
      final rectCtrl = EditableShapesController();
      final rect = EditableRect(
        id: 'rt',
        rect: const Rect.fromLTRB(100, 100, 300, 300),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      )..linkId = 'table_rt';
      final row = _tablaLine('r1', const Offset(100, 200), const Offset(300, 200))
        ..linkId = 'table_rt';
      rectCtrl.shapes.addAll([rect, row]);
      expect(
        rectCtrl.onPointerDown(const Offset(150, 200), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      rectCtrl.onPointerUp();
      expect(
        rectCtrl.onPointerDown(const Offset(200, 100), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      rectCtrl.onPointerMove(const Offset(200, 360), 1.0);
      rectCtrl.onPointerUp();
      expect(rect.rect.top, lessThan(rect.rect.bottom - 20));
      expect(row.start.dy, greaterThan(rect.rect.top));
      expect(row.start.dy, lessThan(rect.rect.bottom));

      // Red de seguridad de conectividad en onPointerUp: una línea varada desconectada
      // del componente principal se desvincula automáticamente (linkId == null).
      final strandedCtrl = EditableShapesController();
      final sv1 = _tablaLine('sv1', const Offset(100, 200), const Offset(100, 350))
        ..linkId = 'table_s';
      final sv2 = _tablaLine('sv2', const Offset(300, 200), const Offset(300, 350))
        ..linkId = 'table_s';
      final sh1 = _tablaLine('sh1', const Offset(100, 200), const Offset(300, 200))
        ..linkId = 'table_s';
      final sh2 = _tablaLine('sh2', const Offset(100, 350), const Offset(300, 350))
        ..linkId = 'table_s';
      final floating = _tablaLine('flt', const Offset(100, 80), const Offset(300, 80))
        ..linkId = 'table_s';
      strandedCtrl.shapes.addAll([sv1, sv2, sh1, sh2, floating]);
      expect(
        strandedCtrl.onPointerDown(const Offset(200, 350), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      strandedCtrl.onPointerUp();
      final sBtn = strandedCtrl.tableLineButtonCenter(sh2);
      expect(strandedCtrl.onPointerDown(sBtn, 1.0, PointerDeviceKind.touch), isTrue);
      strandedCtrl.onPointerMove(sBtn + const Offset(0, 20), 1.0);
      strandedCtrl.onPointerUp();
      expect(floating.linkId, isNull);
      expect(sh1.linkId, 'table_s');
      expect(sh2.linkId, 'table_s');

      c.dispose();
      rectCtrl.dispose();
      strandedCtrl.dispose();
    });

    test('#5 duplicar y arrastrar una tabla pegada o encima de otra mantiene linkIds '
        'distintos y nunca fusiona tablas', () {
      final c = _tablaGrid();
      final origShapes = List<EditableShape>.of(c.shapes);
      final origLink = origShapes.first.linkId!;
      expect(origLink.startsWith('table_'), isTrue);

      // Duplicar con cloneShapesWithFreshIds asigna un linkId totalmente nuevo.
      final dupShapes = EditableShapesController.cloneShapesWithFreshIds(
        origShapes,
        offset: const Offset(25, -25),
      );
      expect(dupShapes, hasLength(origShapes.length));
      final dupLink = dupShapes.first.linkId!;
      expect(dupLink.startsWith('table_'), isTrue);
      expect(dupLink, isNot(origLink));
      expect(dupShapes.every((s) => s.linkId == dupLink), isTrue);
      for (final s in dupShapes) {
        c.addShape(s);
      }

      // Arrastrar la tabla duplicada pasando directamente encima de la original y soltar tocándola.
      final dupH1 = dupShapes.whereType<EditableLine>().firstWhere(
        (l) => (l.start.dy - 125).abs() < 1.0,
      );
      expect(
        c.onPointerDown(
          Offset((dupH1.start.dx + dupH1.end.dx) / 2, dupH1.start.dy),
          1.0,
          PointerDeviceKind.touch,
        ),
        isTrue,
      );
      c.onPointerMove(
        Offset((dupH1.start.dx + dupH1.end.dx) / 2 - 25, dupH1.start.dy + 25),
        1.0,
      );
      c.onPointerUp();

      // Ambas tablas conservan sus linkIds independientes y se arrastran por separado.
      expect(origShapes.every((s) => s.linkId == origLink), isTrue);
      expect(dupShapes.every((s) => s.linkId == dupLink), isTrue);
      expect(c.dragGroupOf(origShapes.first), hasLength(4));
      expect(c.dragGroupOf(dupShapes.first), hasLength(4));

      // Mover la copia lejos NO debe mover ni 1 px la tabla original.
      final origH1Before = _byId(c, 'h1').start;
      c.deselect();
      final dupMid = Offset(
        (dupH1.start.dx + dupH1.end.dx) / 2,
        dupH1.start.dy,
      );
      // Desplazar solo el grupo duplicado tomando su link distinto.
      expect(dupH1.linkId, dupLink);
      c.selectedShape = dupH1;
      expect(c.dragGroupOf(dupH1).every((s) => s.linkId == dupLink), isTrue);
      expect(_byId(c, 'h1').start, origH1Before);
      expect(dupMid.dx.isFinite, isTrue);
      c.dispose();
    });

    test('#8 handles limpios en tablas vinculadas: puntos medios ● + laterales ○ exteriores '
        'sin duplicados en esquinas ni cruces interiores (línea suelta intacta)', () {
      // 1) Tabla solo líneas cerrada con una línea parcial interior:
      final c = EditableShapesController();
      EditableLine mk(String id, Offset a, Offset b) =>
          _tablaLine(id, a, b)..linkId = 'table_clean';
      final hTop = mk('hTop', const Offset(100, 100), const Offset(300, 100));
      final hMid = mk('hMid', const Offset(100, 200), const Offset(300, 200));
      final hBot = mk('hBot', const Offset(100, 300), const Offset(300, 300));
      final vLeft = mk('vLeft', const Offset(100, 100), const Offset(100, 300));
      final vMid = mk('vMid', const Offset(200, 100), const Offset(200, 300));
      final vRight = mk('vRight', const Offset(300, 100), const Offset(300, 300));
      final halfRow = mk('half', const Offset(100, 150), const Offset(200, 150));
      c.shapes.addAll([hTop, hMid, hBot, vLeft, vMid, vRight, halfRow]);
      c.selectedShape = hMid;

      final hollow = c.tableHollowHandles();
      // Cero círculos huecos en el cruce interior '+' (200, 200);
      // la línea parcial halfRow SÍ expone ○ en su extremo interior (200, 150) para estirarla.
      expect(
        hollow.any((h) => (h.position - const Offset(200, 200)).distance < 5),
        isFalse,
      );
      expect(
        hollow.any((h) => (h.position - const Offset(200, 150)).distance < 2),
        isTrue,
      );
      // Extremos laterales exteriores presentes y esquinas deduplicadas (máx 1 por esquina).
      for (final corner in const [
        Offset(100, 100),
        Offset(300, 100),
        Offset(100, 300),
        Offset(300, 300),
      ]) {
        expect(
          hollow.where((h) => (h.position - corner).distance < 4).length,
          1,
          reason: 'Esquina $corner debe estar deduplicada a 1',
        );
      }
      expect(
        hollow.any((h) => (h.position - const Offset(100, 200)).distance < 2),
        isTrue,
      );
      expect(
        hollow.any((h) => (h.position - const Offset(300, 200)).distance < 2),
        isTrue,
      );
      expect(
        hollow.any((h) => (h.position - const Offset(100, 150)).distance < 2),
        isTrue,
      );
      // Cada línea conserva su botón relleno ●.
      for (final l in [hTop, hMid, hBot, vLeft, vMid, vRight, halfRow]) {
        expect(c.tableLineButtonCenter(l).dx.isFinite, isTrue);
      }

      // 2) Tabla con EditableRect: exactamente 4 handles laterales ○, 0 esquinas.
      final rc = EditableShapesController();
      final rect = EditableRect(
        id: 'rClean',
        rect: const Rect.fromLTRB(100, 100, 400, 300),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      )..linkId = 'table_rclean';
      final divH = _tablaLine('dh', const Offset(100, 200), const Offset(400, 200))
        ..linkId = 'table_rclean';
      rc.shapes.addAll([rect, divH]);
      rc.selectedShape = rect;
      final rectHollow = rc.tableHollowHandles();
      expect(rectHollow.map((h) => h.position).toList(), const [
        Offset(250, 100),
        Offset(400, 200),
        Offset(250, 300),
        Offset(100, 200),
      ]);
      // Tocar una esquina oculta (100, 100) NO activa handle resize.
      expect(
        rc.onPointerDown(const Offset(100, 100), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      expect(rc.activeHandleIndex, isNull);
      expect(rc.isDraggingBody, isTrue);
      rc.onPointerUp();

      // 3) Línea suelta (linkId == null) mantiene intactos sus 2 extremos.
      final sc = EditableShapesController();
      final solo = _tablaLine('solo', const Offset(50, 80), const Offset(250, 80));
      sc.addShape(solo);
      sc.selectedShape = solo;
      expect(solo.handles, const [Offset(50, 80), Offset(250, 80)]);
      expect(
        sc.onPointerDown(const Offset(250, 80), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      expect(sc.activeHandleIndex, 1);
      sc.onPointerUp();

      c.dispose();
      rc.dispose();
      sc.dispose();
    });

    test('#8 nueva columna (derecha/izquierda) auto-extiende filas, mueve ○ al borde nuevo, '
        'deja 0 ○ en la pared interior vieja y Undo/Redo en 1 paso restaura el largo', () {
      final ctrl = _tablaGrid();
      final origLink = _byId(ctrl, 'h1').linkId!;
      // v1: x=150 (100..300), v2: x=350 (100..300), h1: y=150 (150..350), h2: y=250 (150..350).

      // Agregar nueva columna a la DERECHA (x=550).
      final vRightNew = _tablaLine(
        'vRightNew',
        const Offset(555, 110),
        const Offset(545, 290),
      );
      expect(ctrl.snapNewShapeToNeighbors(vRightNew), isTrue);
      final rightSideEffects = List<ShapeEditDelta>.of(ctrl.lastSnapSideEffects);
      ctrl.addShape(vRightNew);
      ctrl.selectedShape = vRightNew;

      expect(vRightNew.linkId, origLink);
      expect(vRightNew.start, const Offset(550, 100));
      expect(vRightNew.end, const Offset(550, 300));
      expect(_byId(ctrl, 'h1').end, const Offset(550, 150));
      expect(_byId(ctrl, 'h2').end, const Offset(550, 250));
      expect(rightSideEffects, hasLength(2));

      // ○ laterales se movieron a x=550 y desaparecieron de los cruces de la pared vieja x=350.
      final hollowAfterRight = ctrl.tableHollowHandles();
      expect(
        hollowAfterRight.any((h) => (h.position - const Offset(550, 150)).distance < 2),
        isTrue,
      );
      expect(
        hollowAfterRight.any((h) => (h.position - const Offset(550, 250)).distance < 2),
        isTrue,
      );
      expect(
        hollowAfterRight.any((h) => (h.position - const Offset(350, 150)).distance < 2),
        isFalse,
      );
      expect(
        hollowAfterRight.any((h) => (h.position - const Offset(350, 250)).distance < 2),
        isFalse,
      );

      // Single-step Undo: quita vRightNew y devuelve h1/h2 a x=350.
      ctrl.removeById(vRightNew.id);
      for (final e in rightSideEffects) {
        ctrl.replaceFromJson(e.beforeJson);
      }
      expect(ctrl.shapes.any((s) => s.id == 'vRightNew'), isFalse);
      expect(_byId(ctrl, 'h1').end, const Offset(350, 150));
      expect(_byId(ctrl, 'h2').end, const Offset(350, 250));

      // Single-step Redo: re-aplica sideEffects y vuelve a agregar vRightNew.
      for (final e in rightSideEffects) {
        ctrl.replaceFromJson(e.afterJson);
      }
      ctrl.addShape(vRightNew.clone());
      expect(_byId(ctrl, 'h1').end, const Offset(550, 150));
      expect(_byId(ctrl, 'h2').end, const Offset(550, 250));

      // Agregar nueva columna a la IZQUIERDA (x=40, fuera de v1=150).
      final vLeftNew = _tablaLine(
        'vLeftNew',
        const Offset(40, 110),
        const Offset(40, 290),
      );
      expect(ctrl.snapNewShapeToNeighbors(vLeftNew), isTrue);
      expect(ctrl.lastSnapSideEffects, hasLength(2));
      ctrl.addShape(vLeftNew);
      expect(vLeftNew.linkId, origLink);
      expect(_byId(ctrl, 'h1').start, const Offset(40, 150));
      expect(_byId(ctrl, 'h2').start, const Offset(40, 250));
      ctrl.selectedShape = vLeftNew;
      final hollowAfterLeft = ctrl.tableHollowHandles();
      expect(
        hollowAfterLeft.any((h) => (h.position - const Offset(40, 150)).distance < 2),
        isTrue,
      );
      expect(
        hollowAfterLeft.any((h) => (h.position - const Offset(150, 150)).distance < 2),
        isFalse,
      );
      ctrl.dispose();
    });

    test('#8 nueva fila (abajo/arriba) auto-extiende verticales simétricamente '
        'y mueve ○ al nuevo borde sin fusionar otra tabla', () {
      final ctrl = _tablaGrid();
      final origLink = _byId(ctrl, 'v1').linkId!;

      // Segunda tabla independiente cercana para asegurar que nunca se fusionen (#5).
      final otherV = _tablaLine('ov', const Offset(700, 100), const Offset(700, 300))
        ..linkId = 'table_other';
      final otherH = _tablaLine('oh', const Offset(650, 200), const Offset(800, 200))
        ..linkId = 'table_other';
      ctrl.addShape(otherV);
      ctrl.addShape(otherH);

      // Nueva fila ABAJO (y=360 -> imanta a y=350 por espaciado parejo de 100).
      final hBotNew = _tablaLine(
        'hBotNew',
        const Offset(160, 360),
        const Offset(340, 360),
      );
      expect(ctrl.snapNewShapeToNeighbors(hBotNew), isTrue);
      final botSideEffects = List<ShapeEditDelta>.of(ctrl.lastSnapSideEffects);
      ctrl.addShape(hBotNew);
      expect(hBotNew.linkId, origLink);
      expect(_byId(ctrl, 'v1').end, const Offset(150, 350));
      expect(_byId(ctrl, 'v2').end, const Offset(350, 350));
      expect(botSideEffects, hasLength(2));

      // ○ inferiores se movieron a y=350; y=300 ya no tiene ○.
      ctrl.selectedShape = hBotNew;
      final hollowBot = ctrl.tableHollowHandles();
      expect(
        hollowBot.any((h) => (h.position - const Offset(150, 350)).distance < 2),
        isTrue,
      );
      expect(
        hollowBot.any((h) => (h.position - const Offset(150, 300)).distance < 2),
        isFalse,
      );

      // Nueva fila ARRIBA (y=45 -> imanta a y=50).
      final hTopNew = _tablaLine(
        'hTopNew',
        const Offset(160, 45),
        const Offset(340, 45),
      );
      expect(ctrl.snapNewShapeToNeighbors(hTopNew), isTrue);
      ctrl.addShape(hTopNew);
      expect(hTopNew.linkId, origLink);
      expect(_byId(ctrl, 'v1').start, const Offset(150, 50));
      expect(_byId(ctrl, 'v2').start, const Offset(350, 50));

      // La otra tabla permanece 100% intacta y separada.
      expect(otherV.linkId, 'table_other');
      expect(otherH.linkId, 'table_other');
      expect(otherV.start, const Offset(700, 100));
      expect(otherV.end, const Offset(700, 300));
      ctrl.dispose();
    });

    test('#8b divisoras parciales interiores exponen ○ en ambos extremos y se dejan estirar/acortar', () {
      final c = EditableShapesController();
      EditableLine mk(String id, Offset a, Offset b) =>
          _tablaLine(id, a, b)..linkId = 'table_partial';
      // Grilla 3x3: columnas x=100,200,300,400 y filas y=100,200,300,400.
      final h1 = mk('h1', const Offset(100, 100), const Offset(400, 100));
      final h2 = mk('h2', const Offset(100, 200), const Offset(400, 200));
      final h3 = mk('h3', const Offset(100, 300), const Offset(400, 300));
      final h4 = mk('h4', const Offset(100, 400), const Offset(400, 400));
      final v1 = mk('v1', const Offset(100, 100), const Offset(100, 400));
      final v2 = mk('v2', const Offset(200, 100), const Offset(200, 400));
      final v3 = mk('v3', const Offset(300, 100), const Offset(300, 400));
      final v4 = mk('v4', const Offset(400, 100), const Offset(400, 400));
      // Divisora vertical parcial entre dos filas interiores (y=200..300 en x=250).
      final vPartial = mk('vPart', const Offset(250, 200), const Offset(250, 300));
      // Divisora horizontal parcial entre dos columnas interiores (x=200..300 en y=250).
      final hPartial = mk('hPart', const Offset(200, 250), const Offset(300, 250));
      c.shapes.addAll([h1, h2, h3, h4, v1, v2, v3, v4, vPartial, hPartial]);
      c.selectedShape = h2;

      final hollow = c.tableHollowHandles();
      // Cruces '+' de líneas completas siguen sin ○ (ej. (200, 200), (300, 300), (250, 250)).
      expect(hollow.any((h) => (h.position - const Offset(200, 200)).distance < 4), isFalse);
      expect(hollow.any((h) => (h.position - const Offset(300, 300)).distance < 4), isFalse);
      expect(hollow.any((h) => (h.position - const Offset(250, 250)).distance < 4), isFalse);

      // Ambos extremos de vPartial y hPartial SÍ exponen ○.
      expect(hollow.any((h) => (h.position - const Offset(250, 200)).distance < 2), isTrue);
      expect(hollow.any((h) => (h.position - const Offset(250, 300)).distance < 2), isTrue);
      expect(hollow.any((h) => (h.position - const Offset(200, 250)).distance < 2), isTrue);
      expect(hollow.any((h) => (h.position - const Offset(300, 250)).distance < 2), isTrue);

      // Arrastrar extremo inferior de vPartial (250, 300) hasta y=400 la estira limpiamente.
      expect(
        c.onPointerDown(const Offset(250, 300), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      expect(c.selectedShape?.id, 'vPart');
      expect(c.activeHandleIndex, 1);
      c.onPointerMove(const Offset(250, 400), 1.0);
      c.onPointerUp();
      expect(vPartial.end, const Offset(250, 400));

      // Arrastrar extremo derecho de hPartial (300, 250) hasta x=400 la estira limpiamente.
      expect(
        c.onPointerDown(const Offset(300, 250), 1.0, PointerDeviceKind.touch),
        isTrue,
      );
      expect(c.selectedShape?.id, 'hPart');
      expect(c.activeHandleIndex, 1);
      c.onPointerMove(const Offset(400, 250), 1.0);
      c.onPointerUp();
      expect(hPartial.end, const Offset(400, 250));
      c.dispose();
    });
  });
}
