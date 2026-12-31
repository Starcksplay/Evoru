import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';

List<Offset> _sampleLine(Offset a, Offset b, {int steps = 12}) {
  return [
    for (int i = 0; i <= steps; i++) Offset.lerp(a, b, i / steps)!,
  ];
}

void main() {
  group('Auto-shapes on lift (evoruAutoShapeOnLift)', () {
    test('straight line (~100 px) is straightened when enabled, ignored when disabled', () {
      final linePts = _sampleLine(
        const Offset(50, 100),
        const Offset(150, 102),
      );

      expect(
        ShapeRecognizer.recognizeOnLift(linePts, enabled: false),
        isNull,
        reason: 'Must do nothing when evoruAutoShapeOnLift == false',
      );

      final detected = ShapeRecognizer.recognizeOnLift(linePts, enabled: true);
      expect(detected, isA<DetectedLine>());
      final line = detected as DetectedLine;
      expect(line.start, const Offset(50, 100));
      // Nearly horizontal -> snapped to exact horizontal
      expect(line.end.dy, closeTo(100.0, 0.5));
      expect((line.end - line.start).distance, closeTo(100.0, 2.0));
    });

    test('single-stroke arrow is recognized on lift when enabled', () {
      // Shaft (50, 100) -> (180, 100), then barb back to (158, 86), back to tip, then (158, 114)
      final arrowPts = <Offset>[
        ..._sampleLine(const Offset(50, 100), const Offset(180, 100), steps: 14),
        ..._sampleLine(const Offset(180, 100), const Offset(158, 86), steps: 5)
            .skip(1),
        ..._sampleLine(const Offset(158, 86), const Offset(180, 100), steps: 4)
            .skip(1),
        ..._sampleLine(const Offset(180, 100), const Offset(158, 114), steps: 5)
            .skip(1),
      ];

      expect(ShapeRecognizer.recognizeOnLift(arrowPts, enabled: false), isNull);

      final detected = ShapeRecognizer.recognizeOnLift(arrowPts, enabled: true);
      expect(detected, isA<DetectedArrow>());
      final arrow = detected as DetectedArrow;
      expect(arrow.start, const Offset(50, 100));
      expect(arrow.end.dx, closeTo(180.0, 1.0));
      expect(arrow.end.dy, closeTo(100.0, 1.0));
    });

    test('short 28 px straight stroke IS straightened on lift when enabled, tiny 10 px tap is NOT', () {
      final shortStroke = _sampleLine(
        const Offset(100, 100),
        const Offset(100, 128),
        steps: 8,
      );
      final detected = ShapeRecognizer.recognizeOnLift(
        shortStroke,
        enabled: true,
      );
      expect(detected, isA<DetectedLine>());

      final tinyTap = _sampleLine(
        const Offset(100, 100),
        const Offset(100, 110),
        steps: 4,
      );
      expect(
        ShapeRecognizer.recognizeOnLift(tinyTap, enabled: true),
        isNull,
        reason: 'Tiny 10 px tap must NOT be converted on pen-up',
      );
    });
  });

  group('Hold-to-Snap on short lines', () {
    test('short straight stroke (25-35 px) converts to editable line with 2 handles', () {
      final shortLinePts = _sampleLine(
        const Offset(100, 200),
        const Offset(130, 201),
        steps: 6,
      );

      final detected = ShapeRecognizer.recognize(shortLinePts);
      expect(detected, isA<DetectedLine>());
      final line = detected as DetectedLine;

      final editable = EditableLine(
        id: 'short_1',
        start: line.start,
        end: line.end,
        color: const Color(0xFF000000),
        strokeWidth: 3.0,
      );
      expect(editable.handles, hasLength(2));

      // Verify endpoints can be stretched interactively via handles
      final controller = EditableShapesController()..addShape(editable);
      controller.beginLiveAdjustAfterSnap(editable, handleIndex: 1);
      controller.onPointerMove(const Offset(240, 200), 1.0);
      expect(editable.end.dx, closeTo(240.0, 1.0));
    });

    test('tiny motionless tap (< 15 px) does NOT trigger Hold-to-Snap', () {
      final tapPts = _sampleLine(
        const Offset(100, 200),
        const Offset(110, 202),
        steps: 4,
      );
      expect(ShapeRecognizer.recognize(tapPts), isNull);
    });
  });

  group('Chevron (< / >) recognition & magnetic arrow snapping', () {
    test('recognizes ">" chevron on lift and Hold-to-Snap with 3 editable handles', () {
      final chevronPts = <Offset>[
        ..._sampleLine(const Offset(150, 80), const Offset(180, 100), steps: 6),
        ..._sampleLine(const Offset(180, 100), const Offset(150, 120), steps: 6)
            .skip(1),
      ];

      final onLift = ShapeRecognizer.recognizeOnLift(chevronPts, enabled: true);
      expect(onLift, isA<DetectedChevron>());
      final holdSnap = ShapeRecognizer.recognize(chevronPts);
      expect(holdSnap, isA<DetectedChevron>());

      final c = onLift as DetectedChevron;
      final editable = EditableChevron(
        id: 'chev_1',
        arm1: c.arm1,
        tip: c.tip,
        arm2: c.arm2,
        color: const Color(0xFF000000),
        strokeWidth: 3.0,
        squareCaps: true,
      );
      expect(editable.handles, hasLength(3));

      // JSON roundtrip preserves chevron and squareCaps
      final restored = EditableShape.fromJson(editable.toJson());
      expect(restored, isA<EditableChevron>());
      expect((restored as EditableChevron).tip, editable.tip);
      expect(restored.squareCaps, isTrue);
    });

    test('line drawn next to ">" chevron snaps to chevron tip to form an arrow (and vice versa)', () {
      final controller = EditableShapesController();
      final chevron = EditableChevron(
        id: 'chev_snap',
        arm1: const Offset(175, 85),
        tip: const Offset(200, 100),
        arm2: const Offset(175, 115),
        color: const Color(0xFF000000),
        strokeWidth: 3.0,
      );
      controller.addShape(chevron);

      // Line ending 12px away from chevron tip -> snaps right onto tip (200, 100)
      final line = EditableLine(
        id: 'line_snap',
        start: const Offset(80, 100),
        end: const Offset(188, 102),
        color: const Color(0xFF000000),
        strokeWidth: 3.0,
      );
      final snappedLine = controller.snapNewShapeToNeighbors(line);
      expect(snappedLine, isTrue);
      expect(line.end, const Offset(200, 100));

      // Reverse case: chevron drawn 10px from a line's endpoint connects
      // without jumping: the '<' stays put and the shaft end aligns to
      // its tip (natural arrow, mold off by default).
      final controller2 = EditableShapesController();
      final existingLine = EditableLine(
        id: 'line_base',
        start: const Offset(50, 200),
        end: const Offset(180, 200),
        color: const Color(0xFF000000),
        strokeWidth: 3.0,
      );
      controller2.addShape(existingLine);

      final nearChevron = EditableChevron(
        id: 'chev_near',
        arm1: const Offset(165, 185),
        tip: const Offset(190, 202), // 10.2px from (180, 200)
        arm2: const Offset(165, 215),
        color: const Color(0xFF000000),
        strokeWidth: 3.0,
      );
      final snappedChev = controller2.snapNewShapeToNeighbors(nearChevron);
      expect(snappedChev, isTrue);
      expect(nearChevron.tip, const Offset(190, 202));
      expect(existingLine.end, nearChevron.tip);
      expect(existingLine.linkId, nearChevron.linkId);
    });
  });
}
