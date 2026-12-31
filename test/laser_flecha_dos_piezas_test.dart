import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/tools/laser_pointer.dart';

List<Offset> seg(Offset a, Offset b, {double wobble = 1.2}) => [
      for (int i = 0; i <= 24; i++)
        Offset.lerp(a, b, i / 24)! +
            Offset(math.sin(i * 2.1) * wobble, math.cos(i * 1.3) * wobble),
    ];

List<Offset> chevronPts(Offset arm1, Offset tip, Offset arm2,
        {double wobble = 1.2}) =>
    [...seg(arm1, tip, wobble: wobble), ...seg(tip, arm2, wobble: wobble).skip(1)];

List<Offset> parabolaPts({double tilt = 0.06, double noise = 1.5}) => [
      for (int i = 0; i <= 40; i++)
        () {
          final x = -100.0 + 200.0 * i / 40;
          final y = 100 - 0.008 * x * x; // apex (0,100), ends y=20
          return Offset(x + math.sin(i * 1.7) * noise,
              y + tilt * x + math.cos(i * 2.3) * noise);
        }(),
    ];

void main() {
  group('laser', () {
    test('laser stroke is ephemeral: not in page strokes, fades out',
        () async {
      final page = EditorPage(size: const Size(1000, 1000));
      final laser = LaserPointer.currentLaserPointer;
      laser.onDragStart(const Offset(10, 10), page, 0);
      laser.onDragUpdate(const Offset(50, 50));
      final ephemeral = <LaserStroke>[];
      final finished = laser.onDragEnd(() {}, ephemeral.remove);
      expect(finished, isNotNull);
      ephemeral.add(finished!);
      // Never committed to the document.
      expect(page.strokes, isEmpty);
      expect(page.laserStrokes, isEmpty);
      // Fade-out deletes it from the ephemeral overlay list.
      await LaserPointer.fadeOutStroke(
        stroke: finished,
        strokePointDelays: const [Duration.zero, Duration.zero],
        redrawPage: () {},
        deleteStroke: ephemeral.remove,
        wait: (_) async {},
      );
      expect(ephemeral, isEmpty);
    });
  });

  group('two-piece arrow', () {
    test('lone < is a chevron, never an arrow (auto and hold)', () {
      final pts = chevronPts(const Offset(80, 20), const Offset(20, 80),
          const Offset(80, 140));
      final auto = ShapeRecognizer.recognizeOnLift(pts, enabled: true);
      expect(auto, isA<DetectedChevron>());
      final hold = ShapeRecognizer.recognize(pts);
      expect(hold, isA<DetectedChevron>());
    });

    test('noisy crooked < never becomes a parabola', () {
      for (final wobble in [0.0, 1.5, 3.0]) {
        final pts = chevronPts(const Offset(90, 10), const Offset(25, 75),
            const Offset(85, 145),
            wobble: wobble);
        expect(ShapeRecognizer.tryFitParabola(pts), isNull,
            reason: 'wobble $wobble');
        expect(
            ShapeRecognizer.tryFitParabola(pts, strictAuto: true), isNull);
        expect(ShapeRecognizer.recognizeOnLift(pts, enabled: true),
            isNot(isA<DetectedParabola>()));
      }
    });

    test('parabola never becomes a chevron', () {
      final pts = parabolaPts();
      expect(ShapeRecognizer.recognizeOnLift(pts, enabled: true),
          isA<DetectedParabola>());
      expect(ShapeRecognizer.recognize(pts), isA<DetectedParabola>());
    });

    test('<- near and fast connects two separate pieces', () {
      final ctrl = EditableShapesController();
      final arrow = EditableArrow(
        id: 'a1',
        tail: const Offset(200, 100),
        tip: const Offset(60, 100),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      final head = ctrl.addShape(arrow);
      expect(ctrl.shapes.length, 2);
      expect(head, isA<EditableChevron>());
      final shaft = ctrl.shapes.whereType<EditableLine>().single;
      expect(shaft.linkId, isNotNull);
      expect(shaft.linkId, head.linkId);
      expect(shaft.end, (head as EditableChevron).tip);
      // Round-trip keeps the link.
      final json = ctrl.toJson();
      final ctrl2 = EditableShapesController()..loadFromJson(json);
      expect(ctrl2.shapes.length, 2);
      expect(ctrl2.partnerOf(ctrl2.shapes.first), isNotNull);
    });

    test('dragging one piece keeps the connection; double-tap disconnects',
        () {
      final ctrl = EditableShapesController();
      final head = ctrl.addShape(EditableArrow(
        id: 'a2',
        tail: const Offset(200, 100),
        tip: const Offset(60, 100),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      )) as EditableChevron;
      final shaft = ctrl.shapes.whereType<EditableLine>().single;

      // Drag head body: shaft follows.
      ctrl.selectedShape = head;
      ctrl.isDraggingBody = true;
      ctrl.lastDragPos = head.tip;
      ctrl.onPointerMove(head.tip + const Offset(30, 10), 1.0);
      expect(shaft.end, head.tip);

      // Double-tap on the joint disconnects.
      final joint = head.tip;
      ctrl.onPointerDown(joint, 1.0, PointerDeviceKind.touch);
      ctrl.onPointerDown(joint, 1.0, PointerDeviceKind.touch);
      expect(head.linkId, isNull);
      expect(shaft.linkId, isNull);
    });

    test('drawing near an existing head does not grab it', () {
      final ctrl = EditableShapesController();
      final head = ctrl.addShape(EditableArrow(
        id: 'a3',
        tail: const Offset(200, 100),
        tip: const Offset(60, 100),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      )) as EditableChevron;
      ctrl.selectedShape = null;
      // Pen down right on the head tip, intending to draw the shaft:
      final grabbed = ctrl.onPointerDown(
        head.tip + const Offset(6, 0),
        1.0,
        PointerDeviceKind.stylus,
        drawingTool: true,
      );
      expect(grabbed, isFalse);
      expect(ctrl.selectedShape, isNull);
      // Explicit precise touch on a selected handle still grabs.
      ctrl.selectedShape = head;
      final grabbedHandle = ctrl.onPointerDown(
        head.handles[1],
        1.0,
        PointerDeviceKind.stylus,
        drawingTool: true,
      );
      expect(grabbedHandle, isTrue);
    });
  });

  group('parabola straightening', () {
    test('noisy tilted parabola comes out straight and symmetric', () {
      final detected =
          ShapeRecognizer.tryFitParabola(parabolaPts(tilt: 0.10),
              strictAuto: true);
      expect(detected, isNotNull);
      final shape = EditableParabola.fromPoints(
        id: 'p1',
        points: detected!.points,
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      // Endpoints at exactly the same height, apex centered.
      expect(shape.left.dy, closeTo(shape.right.dy, 0.01));
      expect((shape.left.dx + shape.right.dx) / 2,
          closeTo(shape.apex.dx, 0.01));
    });
  });
}
