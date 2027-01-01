import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Color;
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/data/tools/select.dart';
import 'package:sbn/has_size.dart';
import 'package:sbn/tool_id.dart';

// Lazo sobre texto adentro de una celda: selecciona solo el texto,
// nunca la tabla, aunque el lazo roce una línea divisoria. La
// tabla solo entra si el lazo la encierra entera por afuera
// (4 esquinas del rect / ambos extremos de cada línea).

const _black = Color(0xFF000000);

Stroke _texto(List<Offset> pts) => Stroke(
      color: _black,
      pressureEnabled: false,
      options: StrokeOptions(size: 4),
      pageIndex: 0,
      page: const HasSize(Size(1000, 1000)),
      toolId: ToolId.fountainPen,
    )..addPoints(pts);

EditableLine _linea(String id, Offset a, Offset b, String link) =>
    EditableLine(
      id: id,
      start: a,
      end: b,
      color: _black,
      strokeWidth: 3,
    )..linkId = link;

/// Tabla con rectángulo 100,100..400,300 y divisores en cruz.
EditableShapesController _tablaRect() {
  final ctrl = EditableShapesController();
  ctrl.addShape(EditableRect(
    id: 'r',
    rect: const Rect.fromLTRB(100, 100, 400, 300),
    color: _black,
    strokeWidth: 3,
  )..linkId = 'table_r');
  ctrl.addShape(_linea(
      'h', const Offset(100, 200), const Offset(400, 200), 'table_r'));
  ctrl.addShape(_linea(
      'v', const Offset(250, 100), const Offset(250, 300), 'table_r'));
  return ctrl;
}

/// Tabla solo líneas #: verticales x=150/350, horizontales y=150/250.
EditableShapesController _tablaLineas() {
  final ctrl = EditableShapesController();
  ctrl.addShape(
      _linea('v1', const Offset(150, 100), const Offset(150, 300), 'table_g'));
  ctrl.addShape(
      _linea('v2', const Offset(350, 100), const Offset(350, 300), 'table_g'));
  ctrl.addShape(
      _linea('h1', const Offset(150, 150), const Offset(350, 150), 'table_g'));
  ctrl.addShape(
      _linea('h2', const Offset(150, 250), const Offset(350, 250), 'table_g'));
  return ctrl;
}

SelectResult _lazo(
  List<Offset> polygon,
  List<Stroke> strokes,
  EditableShapesController ctrl,
) {
  final select = Select.currentSelect;
  select.rectangleMode = false;
  select.unselect();
  select.onDragStart(polygon.first, 0);
  for (final p in polygon.skip(1)) {
    select.onDragUpdate(p);
  }
  select.onDragEnd(strokes, const [], ctrl);
  return select.selectResult;
}

void main() {
  test('celda de tabla con rect, rozando divisoria: solo texto', () {
    final texto = _texto(const [Offset(140, 140), Offset(200, 160)]);
    // El lazo cruza el divisor horizontal y=200 y queda adentro
    // del rectángulo: antes seleccionaba la tabla entera.
    final result = _lazo(
      const [
        Offset(130, 130),
        Offset(230, 130),
        Offset(230, 205),
        Offset(130, 205),
        Offset(130, 130),
      ],
      [texto],
      _tablaRect(),
    );
    expect(result.strokes, [texto]);
    expect(result.shapes, isEmpty);
  });

  test('celda de tabla solo líneas #, rozando línea: solo texto', () {
    final texto = _texto(const [Offset(180, 180), Offset(220, 195)]);
    // El lazo cruza la horizontal y=150 de la grilla.
    final result = _lazo(
      const [
        Offset(170, 140),
        Offset(240, 140),
        Offset(240, 210),
        Offset(170, 210),
        Offset(170, 140),
      ],
      [texto],
      _tablaLineas(),
    );
    expect(result.strokes, [texto]);
    expect(result.shapes, isEmpty);
  });

  test('rodeando toda la tabla por afuera: tabla + texto', () {
    final texto = _texto(const [Offset(140, 140), Offset(200, 160)]);
    final ctrl = _tablaRect();
    final result = _lazo(
      const [
        Offset(80, 80),
        Offset(420, 80),
        Offset(420, 320),
        Offset(80, 320),
        Offset(80, 80),
      ],
      [texto],
      ctrl,
    );
    expect(result.strokes, [texto]);
    expect(result.shapes.length, ctrl.shapes.length);
  });

  test('rodeando grilla solo líneas por afuera: todas las líneas', () {
    final texto = _texto(const [Offset(180, 180), Offset(220, 195)]);
    final ctrl = _tablaLineas();
    final result = _lazo(
      const [
        Offset(130, 80),
        Offset(370, 80),
        Offset(370, 320),
        Offset(130, 320),
        Offset(130, 80),
      ],
      [texto],
      ctrl,
    );
    expect(result.strokes, [texto]);
    expect(result.shapes.length, ctrl.shapes.length);
  });
}
