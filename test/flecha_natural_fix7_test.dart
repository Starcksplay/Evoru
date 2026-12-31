import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';
import 'package:saber/data/prefs.dart';

List<Offset> seg(Offset a, Offset b) => [
      for (int i = 0; i <= 24; i++) Offset.lerp(a, b, i / 24)!,
    ];

List<Offset> chevronPts(Offset arm1, Offset tip, Offset arm2) =>
    [...seg(arm1, tip), ...seg(tip, arm2).skip(1)];

double angleBetween(Offset a, Offset b) {
  final dot = (a.dx * b.dx + a.dy * b.dy) / (a.distance * b.distance);
  return math.acos(dot.clamp(-1.0, 1.0));
}

void main() {
  // Big, asymmetric '<': arm1 ~106 long, arm2 ~60 long, vertex off-axis.
  const arm1 = Offset(150, -70);
  const headTip = Offset(225, 5);
  const arm2 = Offset(180, 45);
  final shaftPts = seg(const Offset(0, 0), const Offset(220, 0));
  final headPts = chevronPts(arm1, headTip, arm2);

  group('flecha natural (molde apagado, default)', () {
    test('el ajuste evoruCanonicalArrowMold viene apagado', () {
      expect(stows.evoruCanonicalArrowMold.value, isFalse);
      expect(EditableShapesController().canonicalArrowMold, isFalse);
    });

    test('palo + < grande conserva largo y ángulo reales del <', () {
      final match =
          ShapeRecognizer.tryRecognizeMultiStrokeArrow([shaftPts, headPts]);
      expect(match, isNotNull);
      final ctrl = EditableShapesController();
      final (shaft, head) = ctrl.addMultiStrokeArrow(
        match!,
        id: 'nat1',
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      // Head exactly as drawn, not the 22% / ±32° mold.
      expect(head.arm1, arm1);
      expect(head.tip, headTip);
      expect(head.arm2, arm2);
      expect((head.arm1 - head.tip).distance,
          closeTo((arm1 - headTip).distance, 0.001));
      expect((head.arm2 - head.tip).distance,
          closeTo((arm2 - headTip).distance, 0.001));
      expect(
        angleBetween(head.arm1 - head.tip, head.arm2 - head.tip),
        closeTo(angleBetween(arm1 - headTip, arm2 - headTip), 0.001),
      );
      expect((head.arm1 - head.tip).distance,
          isNot(closeTo(220 * 0.22, 1.0)));
      // Shaft end aligned exactly to the head tip, pieces linked.
      expect(shaft.start, const Offset(0, 0));
      expect(shaft.end, head.tip);
      expect(shaft.linkId, isNotNull);
      expect(shaft.linkId, head.linkId);
      expect(ctrl.shapes.length, 2);
      expect(ctrl.selectedShape, head);
    });

    test('< primero y palo dibujado desde la punta: se da vuelta', () {
      final shaftFromTip = seg(const Offset(222, 2), const Offset(0, 0));
      final match = ShapeRecognizer.tryRecognizeMultiStrokeArrow(
          [headPts, shaftFromTip]);
      expect(match, isNotNull);
      final ctrl = EditableShapesController();
      final (shaft, head) = ctrl.addMultiStrokeArrow(
        match!,
        id: 'nat2',
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      expect(head.arm1, arm1);
      expect(head.tip, headTip);
      expect(head.arm2, arm2);
      expect(shaft.start, const Offset(0, 0)); // tail, flipped
      expect(shaft.end, head.tip);
      expect(shaft.linkId, head.linkId);
    });

    test('3 trazos palo + 2 alas conserva las alas reales', () {
      const far1 = Offset(150, -70);
      const near1 = Offset(222, -2);
      const near2 = Offset(218, 3);
      const far2 = Offset(185, 50);
      final match = ShapeRecognizer.tryRecognizeMultiStrokeArrow([
        shaftPts,
        seg(far1, near1),
        seg(near2, far2),
      ]);
      expect(match, isNotNull);
      expect(match!.consumedStrokeCount, 3);
      final ctrl = EditableShapesController();
      final (shaft, head) = ctrl.addMultiStrokeArrow(
        match,
        id: 'nat3',
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      expect(head.arm1, far1);
      expect(head.arm2, far2);
      expect(head.tip, (near1 + near2) / 2);
      expect(shaft.end, head.tip);
      expect(shaft.linkId, head.linkId);
    });

    test('snap: línea cerca de la punta conecta sin mover el <', () {
      final ctrl = EditableShapesController();
      final head = EditableChevron(
        id: 'chev',
        arm1: arm1,
        tip: headTip,
        arm2: arm2,
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      ctrl.addShape(head);
      // Shaft drawn tip-first, starting near (not on) the tip.
      final shaft = EditableLine(
        id: 'shaft',
        start: const Offset(214, 8),
        end: const Offset(0, 0),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      expect(ctrl.snapNewShapeToNeighbors(shaft), isTrue);
      expect(head.arm1, arm1);
      expect(head.tip, headTip);
      expect(head.arm2, arm2);
      expect(shaft.start, const Offset(0, 0)); // flipped
      expect(shaft.end, head.tip);
      expect(shaft.linkId, head.linkId);
    });

    test('snap: < nuevo cerca de una línea no salta, el palo se alinea',
        () {
      final ctrl = EditableShapesController();
      final shaft = EditableLine(
        id: 'shaft',
        start: const Offset(0, 0),
        end: const Offset(214, 8),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      ctrl.addShape(shaft);
      final head = EditableChevron(
        id: 'chev',
        arm1: arm1,
        tip: headTip,
        arm2: arm2,
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      expect(ctrl.snapNewShapeToNeighbors(head), isTrue);
      expect(head.tip, headTip); // '<' stays where it was drawn
      expect(head.arm1, arm1);
      expect(head.arm2, arm2);
      expect(shaft.end, head.tip);
      expect(shaft.linkId, head.linkId);
    });
  });

  group('molde automático prendido', () {
    test('reemplaza la cabeza por el molde 22% / ±32°, dos piezas', () {
      final match =
          ShapeRecognizer.tryRecognizeMultiStrokeArrow([shaftPts, headPts]);
      expect(match, isNotNull);
      final ctrl = EditableShapesController()..canonicalArrowMold = true;
      final (shaft, head) = ctrl.addMultiStrokeArrow(
        match!,
        id: 'mold1',
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      final (w1, w2) = EditableShape.computeSymmetricArrowWings(
        match.tail,
        match.tip,
        strokeWidth: 3,
      );
      expect(head.tip, match.tip);
      expect(head.arm1, w1);
      expect(head.arm2, w2);
      expect((head.arm1 - head.tip).distance,
          closeTo((head.arm2 - head.tip).distance, 0.001));
      expect((head.arm1 - head.tip).distance, closeTo(220 * 0.22, 0.001));
      expect(shaft.end, head.tip);
      expect(shaft.linkId, head.linkId);
    });

    test('snap con molde prendido también moldea la cabeza', () {
      final ctrl = EditableShapesController()..canonicalArrowMold = true;
      final head = EditableChevron(
        id: 'chev',
        arm1: arm1,
        tip: headTip,
        arm2: arm2,
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      ctrl.addShape(head);
      final shaft = EditableLine(
        id: 'shaft',
        start: const Offset(0, 0),
        end: const Offset(214, 8),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      expect(ctrl.snapNewShapeToNeighbors(shaft), isTrue);
      expect(shaft.end, head.tip);
      expect((head.arm1 - head.tip).distance,
          closeTo((head.arm2 - head.tip).distance, 0.001));
      expect((head.arm1 - head.tip).distance,
          closeTo(shaft.start.distanceTo(shaft.end) * 0.22, 0.001));
    });
  });

  group('Hold-to-Snap sin colapsar (bug 7 / barra)', () {
    EditableChevron loneChevron() => EditableChevron(
          id: 'chev',
          arm1: arm1,
          tip: headTip,
          arm2: arm2,
          color: const Color(0xFF000000),
          strokeWidth: 3,
        );

    test('< suelto: sin live-adjust, la punta no salta sobre arm2', () {
      final ctrl = EditableShapesController();
      final head = loneChevron();
      ctrl.addShape(head);
      // Pen ends on arm2, where the '<' stroke finished.
      final handle =
          EditableShapesController.liveAdjustHandleIndex(head, arm2, 1.0);
      expect(handle, isNull);
      ctrl.beginLiveAdjustAfterSnap(head, handleIndex: handle);
      // Pen keeps moving with the stylus still down: nothing collapses.
      ctrl.onPointerMove(arm2 + const Offset(40, 30), 1.0);
      expect(head.tip, headTip);
      expect(head.arm1, arm1);
      expect(head.arm2, arm2);
    });

    test('línea dada vuelta por el snap ajusta la cola, no la unión', () {
      final ctrl = EditableShapesController();
      final head = loneChevron();
      ctrl.addShape(head);
      final shaft = EditableLine(
        id: 'shaft',
        start: const Offset(214, 8), // drawn tip-first
        end: const Offset(0, 0), // pen ends here
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      expect(ctrl.snapNewShapeToNeighbors(shaft), isTrue);
      ctrl.addShape(shaft);
      expect(shaft.end, head.tip);
      final handle = EditableShapesController.liveAdjustHandleIndex(
          shaft, const Offset(0, 0), 1.0);
      expect(handle, 0); // tail under the pen, not the joint (handle 1)
      ctrl.beginLiveAdjustAfterSnap(shaft, handleIndex: handle);
      ctrl.onPointerMove(const Offset(-30, 60), 1.0);
      expect(shaft.start, const Offset(-30, 60));
      expect(shaft.end, head.tip); // joint untouched
      expect(head.tip, headTip);
    });

    test('solo el handle bajo el lápiz; si ninguno, null', () {
      final line = EditableLine(
        id: 'line',
        start: const Offset(0, 0),
        end: const Offset(200, 0),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      expect(
        EditableShapesController.liveAdjustHandleIndex(
            line, const Offset(205, 3), 1.0),
        1,
      );
      expect(
        EditableShapesController.liveAdjustHandleIndex(
            line, const Offset(100, 80), 1.0),
        isNull,
      );
      // Tolerance is in screen px: at 2x zoom, 20 world units is too far.
      expect(
        EditableShapesController.liveAdjustHandleIndex(
            line, const Offset(220, 0), 2.0),
        isNull,
      );
    });

    test('< + línea manteniendo cerca de la punta: conecta sin colapsar',
        () {
      final ctrl = EditableShapesController();
      final head = loneChevron();
      ctrl.addShape(head);
      // Hold-to-Snap line ending near the tip, pen still down there.
      final shaft = EditableLine(
        id: 'shaft',
        start: const Offset(0, 0),
        end: const Offset(218, 6),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      expect(ctrl.snapNewShapeToNeighbors(shaft), isTrue);
      ctrl.addShape(shaft);
      expect(shaft.linkId, head.linkId);
      expect(head.arm1, arm1);
      expect(head.arm2, arm2);
      final handle = EditableShapesController.liveAdjustHandleIndex(
          shaft, const Offset(218, 6), 1.0);
      expect(handle, 1); // joint is under the pen: compass, no collapse
      ctrl.beginLiveAdjustAfterSnap(shaft, handleIndex: handle);
      ctrl.onPointerMove(headTip + const Offset(30, 20), 1.0);
      expect(shaft.end, head.tip);
      expect((head.arm1 - head.tip).distance,
          closeTo((arm1 - headTip).distance, 0.001));
      expect((head.arm2 - head.tip).distance,
          closeTo((arm2 - headTip).distance, 0.001));
    });
  });
}

extension on Offset {
  double distanceTo(Offset other) => (this - other).distance;
}
