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
          touch(center, radiusMajor: 60),
          viewportSize: viewport,
        ),
        isTrue,
      );
      expect(
        PalmRejection.isLikelyPalm(
          touch(center, size: 0.55),
          viewportSize: viewport,
        ),
        isTrue,
      );
    });

    test('medium edge contact is NOT blocked on geometry alone', () {
      // Regression: classifying this as palm forever trapped the hand.
      final palm = touch(
        const Offset(760, 560),
        radiusMajor: 30,
        radiusMinor: 12,
        size: 0.18,
      );
      expect(PalmRejection.isLikelyPalm(palm, viewportSize: viewport), isFalse);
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

    test('finger works immediately after stylus up (no cooldown)', () {
      final palm = PalmRejection()
        ..stylusDownAt(1000)
        ..stylusUpAt(2000);
      expect(
        palm.shouldIgnoreTouch(
          touch(center),
          nowMs: 2001,
          acceptedTouches: const [],
          viewportSize: viewport,
        ),
        isFalse,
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

    test('edge contact works after stylus up (no soft cooldown)', () {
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
        isFalse,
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

    test('hovering stylus does NOT block touches (regression: minutes-long trap)', () {
      final palm = PalmRejection()..stylusHoverAt(true, 1000);
      expect(
        palm.shouldIgnoreTouch(
          touch(center),
          nowMs: 1500,
          acceptedTouches: const [],
          viewportSize: viewport,
        ),
        isFalse,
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
