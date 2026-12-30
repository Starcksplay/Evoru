import 'dart:ui' show Offset, Size;

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/palm_rejection.dart';

PointerDownEvent touch(
  Offset pos, {
  double radiusMajor = 10,
  double radiusMinor = 8,
  double size = 0.08,
}) => PointerDownEvent(
  pointer: 1,
  kind: PointerDeviceKind.touch,
  position: pos,
  radiusMajor: radiusMajor,
  radiusMinor: radiusMinor,
  size: size,
);

void main() {
  const viewport = Size(800, 600);
  const center = Offset(400, 300);

  group('PalmRejection geometry', () {
    test('normal fingertip scores 0, large palm scores >= 2', () {
      expect(PalmRejection.palmScore(touch(center), viewportSize: viewport), 0);
      expect(
        PalmRejection.isLikelyPalm(
          touch(center, radiusMajor: 48),
          viewportSize: viewport,
        ),
        isTrue,
      );
      expect(
        PalmRejection.isLikelyPalm(
          touch(center, size: 0.42),
          viewportSize: viewport,
        ),
        isTrue,
      );
    });

    test('medium elongated edge contact is palm-like (M11 resting hand)', () {
      // Below the old radiusMajor >= 40 / size >= 0.35 thresholds.
      final palm = touch(
        const Offset(760, 560),
        radiusMajor: 30,
        radiusMinor: 12,
        size: 0.18,
      );
      expect(PalmRejection.isLikelyPalm(palm, viewportSize: viewport), isTrue);
    });

    test('small edge fingertip is not palm-like by itself', () {
      expect(
        PalmRejection.isLikelyPalm(
          touch(const Offset(790, 300)),
          viewportSize: viewport,
        ),
        isFalse,
      );
    });
  });

  group('PalmRejection decisions', () {
    test('palm during stylus stroke is ignored, never joins', () {
      final palm = PalmRejection()..stylusDownAt(1000);
      expect(
        palm.shouldIgnoreTouch(
          touch(center),
          nowMs: 1100,
          acceptedTouches: const [],
          viewportSize: viewport,
          stylusStrokeActive: true,
        ),
        isTrue,
      );
    });

    test('touch in hard cooldown after stylus up is ignored', () {
      final palm = PalmRejection()
        ..stylusDownAt(1000)
        ..stylusUpAt(2000);
      expect(
        palm.shouldIgnoreTouch(
          touch(center),
          nowMs: 2300,
          acceptedTouches: const [],
          viewportSize: viewport,
        ),
        isTrue,
      );
    });

    test('small central finger pans again after hard cooldown', () {
      final palm = PalmRejection()
        ..stylusDownAt(1000)
        ..stylusUpAt(2000);
      expect(
        palm.shouldIgnoreTouch(
          touch(center),
          nowMs: 2000 + PalmRejection.hardCooldownMs + 50,
          acceptedTouches: const [],
          viewportSize: viewport,
        ),
        isFalse,
      );
    });

    test('palm-like contact still ignored in soft cooldown', () {
      final palm = PalmRejection()
        ..stylusDownAt(1000)
        ..stylusUpAt(2000);
      expect(
        palm.shouldIgnoreTouch(
          touch(const Offset(760, 560), radiusMajor: 24, size: 0.16),
          nowMs: 3000,
          acceptedTouches: const [],
          viewportSize: viewport,
        ),
        isTrue,
      );
    });

    test('two small separated fingers make a pinch', () {
      final palm = PalmRejection();
      expect(
        palm.shouldIgnoreTouch(
          touch(const Offset(500, 300)),
          nowMs: 100000,
          acceptedTouches: const [Offset(300, 300)],
          viewportSize: viewport,
        ),
        isFalse,
      );
    });

    test('close second contact is a palm cluster, not a pinch', () {
      final palm = PalmRejection();
      expect(
        palm.shouldIgnoreTouch(
          touch(const Offset(330, 310)),
          nowMs: 100000,
          acceptedTouches: const [Offset(300, 300)],
          viewportSize: viewport,
        ),
        isTrue,
      );
    });

    test('third touch is always ignored', () {
      final palm = PalmRejection();
      expect(
        palm.shouldIgnoreTouch(
          touch(center),
          nowMs: 100000,
          acceptedTouches: const [Offset(200, 300), Offset(600, 300)],
          viewportSize: viewport,
        ),
        isTrue,
      );
    });

    test('hovering stylus blocks touches', () {
      final palm = PalmRejection()..stylusHoverAt(true, 1000);
      expect(
        palm.shouldIgnoreTouch(
          touch(center),
          nowMs: 1500,
          acceptedTouches: const [],
          viewportSize: viewport,
        ),
        isTrue,
      );
    });
  });

  group('Palm-first demotion', () {
    test('recent touch demoted when stylus arrives, even if it moved', () {
      final palm = PalmRejection();
      expect(
        palm.shouldDemoteTouchOnStylusArrival(
          touchDownMs: 1000,
          nowMs: 1600,
          movedPx: 60,
          palmScoreOfTouch: 0,
          acceptedTouchCount: 1,
        ),
        isTrue,
      );
    });

    test('palm cluster demoted even after the window', () {
      final palm = PalmRejection();
      expect(
        palm.shouldDemoteTouchOnStylusArrival(
          touchDownMs: 1000,
          nowMs: 5000,
          movedPx: 10,
          palmScoreOfTouch: 0,
          acceptedTouchCount: 2,
        ),
        isTrue,
      );
    });

    test('long deliberate finger pan is not demoted', () {
      final palm = PalmRejection();
      expect(
        palm.shouldDemoteTouchOnStylusArrival(
          touchDownMs: 1000,
          nowMs: 5000,
          movedPx: 200,
          palmScoreOfTouch: 0,
          acceptedTouchCount: 1,
        ),
        isFalse,
      );
    });
  });
}
