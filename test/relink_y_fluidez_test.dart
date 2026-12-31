import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/editable_shapes.dart';

// Relink + fluidez:
// double-tap on the joint toggles a two-piece arrow — linked pieces
// disconnect, disconnected pieces reconnect keeping the natural '<'.

const _black = Color(0xFF000000);

/// A natural, asymmetric '<': unequal arms, tip at (100, 100).
EditableChevron naturalHead({String id = 'head'}) => EditableChevron(
      id: id,
      arm1: const Offset(58, 68),
      tip: const Offset(100, 100),
      arm2: const Offset(76, 146),
      color: _black,
      strokeWidth: 3,
    );

EditableLine shaft({
  String id = 'shaft',
  Offset start = const Offset(220, 104),
  Offset end = const Offset(103, 98),
  bool isArrow = false,
}) =>
    EditableLine(
      id: id,
      start: start,
      end: end,
      color: _black,
      strokeWidth: 3,
      isArrow: isArrow,
    );

void doubleTap(
  EditableShapesController ctrl,
  Offset at, {
  PointerDeviceKind kind = PointerDeviceKind.touch,
  bool drawingTool = false,
}) {
  ctrl.onPointerDown(at, 1.0, kind, drawingTool: drawingTool);
  ctrl.onPointerDown(at, 1.0, kind, drawingTool: drawingTool);
}

void main() {
  group('relink two-piece arrow', () {
    test('double-tap disconnects and reconnects, natural < preserved', () {
      final ctrl = EditableShapesController();
      final head = naturalHead();
      final line = shaft(end: head.tip);
      // Added directly (not via addShape) so createdAt stays null,
      // like ink loaded from disk.
      ctrl.shapes.addAll([line, head]);
      EditableShapesController.applyRelinkArrowPieces(line, head);
      expect(line.linkId, isNotNull);
      expect(line.linkId, head.linkId);
      final arm1 = head.arm1;
      final arm2 = head.arm2;

      // Disconnect.
      doubleTap(ctrl, head.tip);
      expect(head.linkId, isNull);
      expect(line.linkId, isNull);
      expect(ctrl.didToggleArrowLinkOnLastPointerDown, isTrue);
      expect(head.arm1, arm1);
      expect(head.arm2, arm2);
      ctrl.onPointerUp();

      // Reconnect with another double-tap on the tip.
      doubleTap(ctrl, head.tip);
      expect(head.linkId, isNotNull);
      expect(line.linkId, head.linkId);
      expect(line.end, head.tip);
      // Natural '<' exactly as drawn: no canonical mold.
      expect(head.arm1, arm1);
      expect(head.arm2, arm2);
      expect(ctrl.selectedShape, same(head));
      expect(ctrl.didToggleArrowLinkOnLastPointerDown, isTrue);
      // _didModifyInDrag was set: pointer-up yields an edit delta
      // (what both hosts use for history + dirty/autosave).
      final delta = ctrl.onPointerUp();
      expect(delta, isNotNull);
      expect(delta!.id, head.id);
      expect(delta.beforeJson['link'], isNull);
      expect(delta.afterJson['link'], head.linkId);
    });

    test('reconnects old ink: createdAt null, no 5 s window (stylus)',
        () {
      final ctrl = EditableShapesController();
      final head = naturalHead();
      final line = shaft();
      ctrl.shapes.addAll([line, head]);
      expect(head.createdAt, isNull);
      expect(line.createdAt, isNull);

      // Stylus with a drawing tool active: the toggling (second) tap
      // is claimed, so no ink dot is started.
      ctrl.onPointerDown(head.tip, 1.0, PointerDeviceKind.stylus,
          drawingTool: true);
      final claimed = ctrl.onPointerDown(
          head.tip, 1.0, PointerDeviceKind.stylus,
          drawingTool: true);
      expect(claimed, isTrue);
      expect(line.linkId, isNotNull);
      expect(line.linkId, head.linkId);
      expect(line.end, head.tip);
      expect(ctrl.selectedShape, same(head));
    });

    test('stylus first tap in joint annulus is claimed, no ink dot', () {
      final ctrl = EditableShapesController();
      final head = naturalHead();
      final line = shaft();
      ctrl.shapes.addAll([line, head]);
      // As right after a disconnect: a piece is still selected.
      ctrl.selectedShape = line;
      // 24 from the tip: inside the 28 joint radius, outside the
      // 18 precise handle grab, and off the shaft body.
      final at = head.tip + const Offset(0, -24);
      final first = ctrl.onPointerDown(
          at, 1.0, PointerDeviceKind.stylus,
          drawingTool: true);
      expect(first, isTrue); // claimed: host starts no stroke
      expect(line.linkId, isNull); // not yet toggled
      expect(ctrl.onPointerUp(), isNull); // and nothing modified
      final second = ctrl.onPointerDown(
          at, 1.0, PointerDeviceKind.stylus,
          drawingTool: true);
      expect(second, isTrue);
      expect(line.linkId, head.linkId);
      expect(ctrl.selectedShape, same(head));
    });

    test('shaft near the tip by its start is flipped on reconnect', () {
      final ctrl = EditableShapesController();
      final head = naturalHead();
      // Drawn tip-first: start is the endpoint near the tip, the
      // far end is the tail.
      final line = shaft(
        start: const Offset(106, 103),
        end: const Offset(230, 120),
      );
      ctrl.shapes.addAll([line, head]);
      final arm1 = head.arm1;
      final arm2 = head.arm2;

      doubleTap(ctrl, head.tip);

      expect(line.linkId, head.linkId);
      expect(line.end, head.tip); // joint
      expect(line.start, const Offset(230, 120)); // old end = tail
      expect(head.arm1, arm1);
      expect(head.arm2, arm2);
    });

    test('lone < never links; neither does a far or arrow line', () {
      // '<' alone: double-tap does nothing.
      final ctrl = EditableShapesController();
      final head = naturalHead();
      ctrl.shapes.add(head);
      doubleTap(ctrl, head.tip);
      expect(head.linkId, isNull);
      expect(ctrl.didToggleArrowLinkOnLastPointerDown, isFalse);
      ctrl.onPointerUp();

      // '<' + plain line whose endpoints are > 32 from the tip.
      final far = shaft(
        start: const Offset(220, 104),
        end: const Offset(150, 100),
      );
      ctrl.shapes.add(far);
      doubleTap(ctrl, head.tip);
      expect(head.linkId, isNull);
      expect(far.linkId, isNull);
      ctrl.onPointerUp();

      // '<' + isArrow line right at the tip: not a plain shaft.
      final arrowLine = shaft(
        id: 'arrow-line',
        end: head.tip,
        isArrow: true,
      );
      ctrl.shapes
        ..remove(far)
        ..add(arrowLine);
      doubleTap(ctrl, head.tip);
      expect(head.linkId, isNull);
      expect(arrowLine.linkId, isNull);
      expect(ctrl.didToggleArrowLinkOnLastPointerDown, isFalse);
    });

    test('finder is pure; apply flips + links keeping the natural <', () {
      final head = naturalHead();
      final line = shaft(
        start: const Offset(104, 97),
        end: const Offset(215, 90),
      );
      final shapes = <EditableShape>[line, head];

      final pair = EditableShapesController.findRelinkableArrowPieces(
        shapes,
        head.tip,
        jointTol: 28.0,
        shaftTol: 32.0,
      );
      expect(pair, isNotNull);
      expect(pair!.$1, same(line));
      expect(pair.$2, same(head));
      // Pure: nothing mutated by the search.
      expect(line.linkId, isNull);
      expect(head.linkId, isNull);
      expect(line.start, const Offset(104, 97));

      // Tap too far from the tip finds nothing.
      expect(
        EditableShapesController.findRelinkableArrowPieces(
          shapes,
          head.tip + const Offset(40, 0),
          jointTol: 28.0,
          shaftTol: 32.0,
        ),
        isNull,
      );

      final arm1 = head.arm1;
      final arm2 = head.arm2;
      EditableShapesController.applyRelinkArrowPieces(pair.$1, pair.$2);
      expect(line.start, const Offset(215, 90));
      expect(line.end, head.tip);
      expect(line.linkId, head.linkId);
      expect(head.arm1, arm1);
      expect(head.arm2, arm2);
    });
  });
  group('fluidez', () {
  const black = Color(0xFF000000);

  (EditableShapesController, EditableLine, EditableChevron) makeArrow() {
    final ctrl = EditableShapesController();
    final head = ctrl.addShape(EditableArrow(
      id: 'fluidez-arrow',
      tail: const Offset(0, 0),
      tip: const Offset(200, 0),
      color: black,
      strokeWidth: 3,
    )) as EditableChevron;
    final shaft = ctrl.shapes.whereType<EditableLine>().single;
    expect(shaft.end, head.tip);
    return (ctrl, shaft, head);
  }

  group('flecha enlazada: shaft.end == head.tip antes de notificar', () {
    test('compás (joint, handle 1): invariante en cada notify', () {
      final (ctrl, shaft, head) = makeArrow();
      final wing1Len = (head.arm1 - head.tip).distance;
      final wing2Len = (head.arm2 - head.tip).distance;

      final seenAtNotify = <(Offset, Offset)>[];
      ctrl.repaint.addListener(() => seenAtNotify.add((shaft.end, head.tip)));

      ctrl.beginLiveAdjustAfterSnap(head, handleIndex: 1);
      final targets = [
        const Offset(210, 20),
        const Offset(190, 60),
        const Offset(150, 110),
        const Offset(120, 140),
      ];
      for (final target in targets) {
        expect(ctrl.onPointerMove(target, 1.0), isTrue);
        // Invariante inmediata, sin esperar a un rebuild externo.
        expect(shaft.end, head.tip);
        expect(head.tip, target);
      }

      // Un notify por move, y en cada uno el joint ya estaba cerrado.
      expect(seenAtNotify.length, targets.length);
      for (final (end, tip) in seenAtNotify) {
        expect(end, tip);
      }
      // El compás rota las alas sin deformarlas.
      expect((head.arm1 - head.tip).distance, closeTo(wing1Len, 1e-6));
      expect((head.arm2 - head.tip).distance, closeTo(wing2Len, 1e-6));
      // La cola no se mueve en el compás.
      expect(shaft.start, Offset.zero);
    });

    test('cuerpo: ambas piezas se trasladan juntas en cada notify', () {
      final (ctrl, shaft, head) = makeArrow();
      final startBefore = shaft.start;
      final tipBefore = head.tip;

      var notifies = 0;
      ctrl.repaint.addListener(() {
        notifies++;
        expect(shaft.end, head.tip);
      });

      ctrl.selectedShape = head;
      ctrl.isDraggingBody = true;
      ctrl.lastDragPos = head.tip;
      var pos = head.tip;
      for (final delta in [
        const Offset(15, 5),
        const Offset(-5, 25),
        const Offset(30, -10),
      ]) {
        pos += delta;
        expect(ctrl.onPointerMove(pos, 1.0), isTrue);
        expect(shaft.end, head.tip);
      }

      expect(notifies, 3);
      const total = Offset(40, 20);
      expect(head.tip, tipBefore + total);
      expect(shaft.start, startBefore + total);
      expect(shaft.end, head.tip);
    });

    test('cola (shaft handle 0): tip fijo, alas rotan, invariante ok', () {
      final (ctrl, shaft, head) = makeArrow();
      final tipBefore = head.tip;
      final arm1Before = head.arm1;

      var notifies = 0;
      ctrl.repaint.addListener(() {
        notifies++;
        expect(shaft.end, head.tip);
      });

      ctrl.beginLiveAdjustAfterSnap(shaft, handleIndex: 0);
      expect(ctrl.onPointerMove(const Offset(-40, 70), 1.0), isTrue);

      expect(notifies, 1);
      expect(shaft.start, const Offset(-40, 70));
      expect(head.tip, tipBefore);
      expect(shaft.end, head.tip);
      // Las alas rotaron siguiendo el nuevo ángulo del palo.
      expect(head.arm1, isNot(arm1Before));
      expect(
        (head.arm1 - head.tip).distance,
        closeTo((arm1Before - tipBefore).distance, 1e-6),
      );
    });

    test('onPointerUp notifica una vez y limpia el snap', () {
      final (ctrl, shaft, head) = makeArrow();
      var notifies = 0;
      ctrl.repaint.addListener(() => notifies++);

      ctrl.beginLiveAdjustAfterSnap(head, handleIndex: 1);
      ctrl.onPointerMove(const Offset(220, 30), 1.0);
      expect(notifies, 1);

      ctrl.onPointerUp();
      expect(notifies, 2);
      expect(ctrl.lastSnap, isNull);
      expect(ctrl.isInteracting, isFalse);
      expect(shaft.end, head.tip);
    });
  });

  group('snap sin saltos bruscos', () {
    test('el joint no se pega a su posición anterior (pareja excluida)',
        () {
      final (ctrl, shaft, head) = makeArrow();
      ctrl.beginLiveAdjustAfterSnap(head, handleIndex: 1);
      // 8px desde el joint: antes el snap encontraba el extremo del palo
      // (la pareja) a 8px y el joint quedaba clavado en su posición vieja.
      final target = head.tip + const Offset(8, 0);
      ctrl.onPointerMove(target, 1.0);
      expect(head.tip, target);
      expect(shaft.end, target);
    });

    test('cuerpo: el joint puede snapear a un vértice externo', () {
      final (ctrl, shaft, head) = makeArrow();
      // Vértice externo cerca de donde va a quedar el tip.
      ctrl.addShape(EditableLine(
        id: 'externa',
        start: const Offset(215, 12),
        end: const Offset(215, 90),
        color: black,
        strokeWidth: 3,
      ));
      ctrl.selectedShape = head;
      ctrl.isDraggingBody = true;
      ctrl.lastDragPos = head.tip;
      // Mover +10,+10 deja el tip en (210,10), a ~5.4 del vértice externo:
      // debe snapear ahí (antes snapeaba a sí mismo a distancia 0).
      ctrl.onPointerMove(head.tip + const Offset(10, 10), 1.0);
      expect(head.tip, const Offset(215, 12));
      expect(shaft.end, head.tip);
      expect(ctrl.lastSnap?.kind, SnapKind.vertex);
    });

    test('histéresis: no parpadea entre dos vértices cercanos', () {
      final ctrl = EditableShapesController();
      ctrl.addShape(EditableLine(
        id: 'a',
        start: const Offset(0, 0),
        end: const Offset(0, 60),
        color: black,
        strokeWidth: 3,
      ));
      ctrl.addShape(EditableLine(
        id: 'b',
        start: const Offset(30, 0),
        end: const Offset(30, 60),
        color: black,
        strokeWidth: 3,
      ));
      ctrl.addShape(EditableLine(
        id: 'dragged',
        start: const Offset(200, 200),
        end: const Offset(260, 200),
        color: black,
        strokeWidth: 3,
      ));

      SnapResult snapAt(double x, {Object? key}) => ctrl.findSnapPoint(
            rawPos: Offset(x, 0),
            excludeId: 'dragged',
            zoom: 1.0,
            snapKey: key,
          );

      // Adquiere el vértice (0,0).
      expect(snapAt(9, key: 'k').point, Offset.zero);
      // En x=16 el más cercano ya es (30,0) a 14, pero el retenido (0,0)
      // está a 16 (dentro de 1.4x el radio): se mantiene, sin salto.
      expect(snapAt(16, key: 'k').point, Offset.zero);
      // Sin clave (sin histéresis) ganaría el más cercano.
      expect(snapAt(16).point, const Offset(30, 0));
      // Al acercarse claramente al otro, cambia.
      expect(snapAt(27, key: 'k').point, const Offset(30, 0));
    });

    test('snap de ángulo acotado: línea larga no se teletransporta', () {
      final ctrl = EditableShapesController();
      // 0.09 rad sobre horizontal, largo 500: el snap de ángulo crudo
      // movería el extremo ~45 unidades de golpe.
      final rawLong = Offset(500 * math.cos(0.09), 500 * math.sin(0.09));
      final longSnap = ctrl.findSnapPoint(
        rawPos: rawLong,
        excludeId: 'nada',
        zoom: 1.0,
        angleAnchor: Offset.zero,
      );
      expect(longSnap.kind, SnapKind.none);
      expect(longSnap.point, rawLong);

      // Línea corta: el desplazamiento es chico y el snap sigue andando.
      final rawShort = Offset(100 * math.cos(0.09), 100 * math.sin(0.09));
      final shortSnap = ctrl.findSnapPoint(
        rawPos: rawShort,
        excludeId: 'nada',
        zoom: 1.0,
        angleAnchor: Offset.zero,
      );
      expect(shortSnap.kind, SnapKind.angle);
      expect(shortSnap.point.dy, closeTo(0, 1e-9));
      expect(shortSnap.point.dx, closeTo(100, 1e-6));
    });
  });
  });
}
