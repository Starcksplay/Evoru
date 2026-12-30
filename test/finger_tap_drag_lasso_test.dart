import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/finger_tap_drag_lasso.dart';

void main() {
  const screen = Size(1200, 800);

  group('FingerTapDragLassoDetector', () {
    test('simple 1-finger drag does NOT activate lasso', () {
      final det = FingerTapDragLassoDetector();
      final a1 = det.onPointerDown(
        pointerId: 1,
        kind: PointerDeviceKind.touch,
        position: const Offset(400, 400),
        timestampMs: 1000,
        screenSize: screen,
        enabled: true,
        isTextEditing: false,
      );
      final a2 = det.onPointerMove(
        pointerId: 1,
        kind: PointerDeviceKind.touch,
        position: const Offset(400, 460),
        timestampMs: 1050,
        enabled: true,
        isTextEditing: false,
      );
      final a3 = det.onPointerUp(
        pointerId: 1,
        kind: PointerDeviceKind.touch,
        position: const Offset(400, 500),
        timestampMs: 1120,
        enabled: true,
        isTextEditing: false,
      );

      expect(a1.type, FingerLassoActionType.none);
      expect(a2.type, FingerLassoActionType.none);
      expect(a3.type, FingerLassoActionType.none);
      expect(det.isLassoActive, isFalse);
    });

    test('double tap without dragging > 10px does NOT activate lasso', () {
      final det = FingerTapDragLassoDetector();
      // Tap 1
      det.onPointerDown(
        pointerId: 1,
        kind: PointerDeviceKind.touch,
        position: const Offset(400, 400),
        timestampMs: 1000,
        screenSize: screen,
        enabled: true,
        isTextEditing: false,
      );
      det.onPointerUp(
        pointerId: 1,
        kind: PointerDeviceKind.touch,
        position: const Offset(402, 401),
        timestampMs: 1080,
        enabled: true,
        isTextEditing: false,
      );

      // Tap 2 without drag
      det.onPointerDown(
        pointerId: 2,
        kind: PointerDeviceKind.touch,
        position: const Offset(405, 403),
        timestampMs: 1200,
        screenSize: screen,
        enabled: true,
        isTextEditing: false,
      );
      final moveAction = det.onPointerMove(
        pointerId: 2,
        kind: PointerDeviceKind.touch,
        position: const Offset(409, 406), // < 10px
        timestampMs: 1240,
        enabled: true,
        isTextEditing: false,
      );
      final upAction = det.onPointerUp(
        pointerId: 2,
        kind: PointerDeviceKind.touch,
        position: const Offset(409, 406),
        timestampMs: 1270,
        enabled: true,
        isTextEditing: false,
      );

      expect(moveAction.type, FingerLassoActionType.none);
      expect(upAction.type, FingerLassoActionType.none);
      expect(det.isLassoActive, isFalse);
    });

    test('tap + drag (>10px) DOES activate lasso and emits start/update/end', () {
      final det = FingerTapDragLassoDetector();
      // Tap 1 (duration 90ms <= 250ms, move 3px <= 14px)
      det.onPointerDown(
        pointerId: 1,
        kind: PointerDeviceKind.touch,
        position: const Offset(400, 400),
        timestampMs: 1000,
        screenSize: screen,
        enabled: true,
        isTextEditing: false,
      );
      det.onPointerUp(
        pointerId: 1,
        kind: PointerDeviceKind.touch,
        position: const Offset(403, 400),
        timestampMs: 1090,
        enabled: true,
        isTextEditing: false,
      );

      // Tap 2 (150ms later <= 320ms, distance 8px <= 36px)
      det.onPointerDown(
        pointerId: 2,
        kind: PointerDeviceKind.touch,
        position: const Offset(410, 402),
        timestampMs: 1240,
        screenSize: screen,
        enabled: true,
        isTextEditing: false,
      );
      final startAction = det.onPointerMove(
        pointerId: 2,
        kind: PointerDeviceKind.touch,
        position: const Offset(430, 402), // 20px > 10px
        timestampMs: 1270,
        enabled: true,
        isTextEditing: false,
      );
      expect(startAction.type, FingerLassoActionType.start);
      expect(startAction.startPosition, const Offset(410, 402));
      expect(startAction.currentPosition, const Offset(430, 402));
      expect(det.isLassoActive, isTrue);

      final updateAction = det.onPointerMove(
        pointerId: 2,
        kind: PointerDeviceKind.touch,
        position: const Offset(450, 440),
        timestampMs: 1300,
        enabled: true,
        isTextEditing: false,
      );
      expect(updateAction.type, FingerLassoActionType.update);

      final endAction = det.onPointerUp(
        pointerId: 2,
        kind: PointerDeviceKind.touch,
        position: const Offset(450, 440),
        timestampMs: 1340,
        enabled: true,
        isTextEditing: false,
      );
      expect(endAction.type, FingerLassoActionType.end);
      expect(det.isLassoActive, isFalse);
    });

    test('second finger immediately cancels gesture for pinch-zoom', () {
      final det = FingerTapDragLassoDetector();
      // Tap 1
      det.onPointerDown(
        pointerId: 1,
        kind: PointerDeviceKind.touch,
        position: const Offset(400, 400),
        timestampMs: 1000,
        screenSize: screen,
        enabled: true,
        isTextEditing: false,
      );
      det.onPointerUp(
        pointerId: 1,
        kind: PointerDeviceKind.touch,
        position: const Offset(400, 400),
        timestampMs: 1070,
        enabled: true,
        isTextEditing: false,
      );

      // Tap 2 starts lasso
      det.onPointerDown(
        pointerId: 2,
        kind: PointerDeviceKind.touch,
        position: const Offset(405, 400),
        timestampMs: 1180,
        screenSize: screen,
        enabled: true,
        isTextEditing: false,
      );
      final startAction = det.onPointerMove(
        pointerId: 2,
        kind: PointerDeviceKind.touch,
        position: const Offset(425, 400),
        timestampMs: 1210,
        enabled: true,
        isTextEditing: false,
      );
      expect(startAction.type, FingerLassoActionType.start);

      // Second finger touches down -> cancels lasso immediately
      final cancelAction = det.onPointerDown(
        pointerId: 3,
        kind: PointerDeviceKind.touch,
        position: const Offset(600, 400),
        timestampMs: 1230,
        screenSize: screen,
        enabled: true,
        isTextEditing: false,
      );
      expect(cancelAction.type, FingerLassoActionType.cancel);
      expect(det.isLassoActive, isFalse);
    });

    test('touch within <400ms of stylus activity is ignored', () {
      final det = FingerTapDragLassoDetector();
      det.recordStylusActivity(1000);

      // 200ms after stylus (< 400ms cooldown)
      det.onPointerDown(
        pointerId: 1,
        kind: PointerDeviceKind.touch,
        position: const Offset(400, 400),
        timestampMs: 1200,
        screenSize: screen,
        enabled: true,
        isTextEditing: false,
      );
      det.onPointerUp(
        pointerId: 1,
        kind: PointerDeviceKind.touch,
        position: const Offset(400, 400),
        timestampMs: 1260,
        enabled: true,
        isTextEditing: false,
      );
      det.onPointerDown(
        pointerId: 2,
        kind: PointerDeviceKind.touch,
        position: const Offset(402, 400),
        timestampMs: 1350,
        screenSize: screen,
        enabled: true,
        isTextEditing: false,
      );
      final moveAction = det.onPointerMove(
        pointerId: 2,
        kind: PointerDeviceKind.touch,
        position: const Offset(440, 400),
        timestampMs: 1380,
        enabled: true,
        isTextEditing: false,
      );

      expect(moveAction.type, FingerLassoActionType.none);
      expect(det.isLassoActive, isFalse);
    });

    test('after stylus hovers and moves away (no exit event), tap + drag after >=400ms DOES activate lasso', () {
      final det = FingerTapDragLassoDetector();
      // Stylus hovered at t=1000, then moved away without sending a synthesized hover event
      det.setStylusHovering(true, 1000);

      // At t=1500 (>= 400ms later), user performs tap + drag with 1 finger
      det.onPointerDown(
        pointerId: 10,
        kind: PointerDeviceKind.touch,
        position: const Offset(400, 400),
        timestampMs: 1500,
        screenSize: screen,
        enabled: true,
        isTextEditing: false,
      );
      det.onPointerUp(
        pointerId: 10,
        kind: PointerDeviceKind.touch,
        position: const Offset(401, 401),
        timestampMs: 1580,
        enabled: true,
        isTextEditing: false,
      );
      det.onPointerDown(
        pointerId: 11,
        kind: PointerDeviceKind.touch,
        position: const Offset(404, 402),
        timestampMs: 1700,
        screenSize: screen,
        enabled: true,
        isTextEditing: false,
      );
      final startAction = det.onPointerMove(
        pointerId: 11,
        kind: PointerDeviceKind.touch,
        position: const Offset(430, 402),
        timestampMs: 1730,
        enabled: true,
        isTextEditing: false,
      );

      expect(startAction.type, FingerLassoActionType.start);
      expect(det.isLassoActive, isTrue);
    });
  });
}
