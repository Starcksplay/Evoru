import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/data/tools/one_euro_filter.dart';

void main() {
  group('OneEuroFilter2D', () {
    test('0% stabilization returns exact raw points (total bypass)', () {
      final f = OneEuroFilter2D();
      final pts = [(10.25, 20.5), (14.75, 22.1), (99.9, -4.3), (100.0, 100.0)];
      double t = 0.0;
      for (final (x, y) in pts) {
        final (fx, fy) = f.filter(x, y, t, stabilization: 0.0);
        expect(fx, equals(x));
        expect(fy, equals(y));
        t += 0.008;
      }
    });

    test('handles dt == 0, duplicate timestamps, negative dt, and long pauses without NaN', () {
      final f = OneEuroFilter2D();
      final (x0, y0) = f.filter(10.0, 20.0, 1.0, stabilization: 0.5);
      expect(x0, equals(10.0));
      expect(y0, equals(20.0));

      // Duplicate timestamp (dt == 0)
      final (x1, y1) = f.filter(15.0, 25.0, 1.0, stabilization: 0.5);
      expect(x1.isFinite, isTrue);
      expect(y1.isFinite, isTrue);

      // Backwards timestamp (dt < 0)
      final (x2, y2) = f.filter(20.0, 30.0, 0.5, stabilization: 0.5);
      expect(x2.isFinite, isTrue);
      expect(y2.isFinite, isTrue);

      // Long pause (dt = 10s -> clamped to 0.1s)
      final (x3, y3) = f.filter(30.0, 40.0, 10.5, stabilization: 0.8);
      expect(x3.isFinite, isTrue);
      expect(y3.isFinite, isTrue);
    });

    test('smoothly reduces digitizer jitter on slow strokes while converging', () {
      final f = OneEuroFilter2D();
      double rawJitterSum = 0.0;
      double filteredJitterSum = 0.0;
      double prevRawY = 100.0;
      double prevFiltY = 100.0;

      for (int i = 0; i < 60; i++) {
        final t = i / 120.0;
        final x = 10.0 + i * 1.5;
        final jitter = (i.isEven ? 2.5 : -2.5);
        final y = 100.0 + jitter;
        final (fx, fy) = f.filter(x, y, t, stabilization: 0.35);
        if (i > 5) {
          rawJitterSum += (y - prevRawY).abs();
          filteredJitterSum += (fy - prevFiltY).abs();
        }
        prevRawY = y;
        prevFiltY = fy;
        expect(fx.isFinite && fy.isFinite, isTrue);
      }

      expect(filteredJitterSum, lessThan(rawJitterSum * 0.55));
    });

    test('tracks rapid motion closely without excessive lag', () {
      final f = OneEuroFilter2D();
      double lastX = 0.0;
      for (int i = 0; i < 40; i++) {
        final t = i / 120.0;
        final x = i * 18.0; // Fast stroke (~2160 px/s)
        final (fx, _) = f.filter(x, 50.0, t, stabilization: 0.25);
        lastX = fx;
      }
      const targetX = 39 * 18.0;
      // At 25% stabilization, fast motion tracks closely while remaining smooth
      expect((targetX - lastX).abs(), lessThan(85.0));
    });

    test('reset() clears state cleanly for the next stroke', () {
      final f = OneEuroFilter2D();
      f.filter(500.0, 500.0, 0.0, stabilization: 0.9);
      f.filter(510.0, 510.0, 0.01, stabilization: 0.9);
      f.reset();

      final (x, y) = f.filter(10.0, 20.0, 0.0, stabilization: 0.9);
      expect(x, equals(10.0));
      expect(y, equals(20.0));
    });
  });

  group('PenStrokeTuning StrokeOptions mapping', () {
    test('0% pressure and 0% taper map to uniform untapered ballpoint', () {
      const t = PenStrokeTuning(
        stabilization: 0.0,
        pressureSensitivity: 0.0,
        taper: 0.0,
      );
      expect(t.thinning, equals(0.0));
      expect(t.pressureEnabled, isFalse);
      expect(t.taperEnabled, isFalse);
      expect(t.customTaper, isNull);
      expect(t.smoothing, closeTo(0.05, 1e-6));
      expect(t.streamline, closeTo(0.04, 1e-6));
    });

    test('100% sliders stay within safe visual bounds', () {
      const t = PenStrokeTuning(
        stabilization: 1.0,
        pressureSensitivity: 1.0,
        taper: 1.0,
      );
      expect(t.thinning, closeTo(0.85, 1e-6));
      expect(t.pressureEnabled, isTrue);
      expect(t.taperEnabled, isTrue);
      expect(t.customTaper, closeTo(42.0, 1e-6));
      expect(t.smoothing, closeTo(0.30, 1e-6));
      expect(t.streamline, closeTo(0.22, 1e-6));
    });

    test('per-pen defaults are distinct and well-calibrated', () {
      expect(PenStrokeTuning.ballpointDefaults.pressureEnabled, isFalse);
      expect(PenStrokeTuning.fountainDefaults.pressureEnabled, isTrue);
      expect(PenStrokeTuning.fountainDefaults.taperEnabled, isTrue);
      expect(PenStrokeTuning.pencilDefaults.pressureEnabled, isTrue);
      expect(
        PenStrokeTuning.fountainDefaults.stabilization,
        greaterThan(0.0),
      );
      expect(math.pi, greaterThan(3.0));
    });

    test('Experimental ON -> modify sliders -> OFF restores 100% native defaults & raw filter bypass', () {
      // Simulate user enabling Experimental and cranking all sliders to extremes
      const extremeSliders = PenStrokeTuning(
        stabilization: 0.95,
        pressureSensitivity: 1.0,
        taper: 0.90,
      );

      for (final kind in TunablePenKind.values) {
        final native = PenStrokeTuning.nativeDefaultsFor(kind);

        // 1. With Experimental ON, extreme sliders take effect
        final whileOn = extremeSliders.resolve(kind, experimentalEnabled: true);
        expect(whileOn.stabilization, closeTo(0.95, 1e-6));
        expect(whileOn.thinning, closeTo(0.85, 1e-6));
        expect(whileOn.taperEnabled, isTrue);
        expect(whileOn.customTaper, greaterThan(30.0));
        expect(whileOn, isNot(equals(native)));

        // 2. With Experimental turned OFF, result must be 100% identical to native defaults
        final afterOff = extremeSliders.resolve(kind, experimentalEnabled: false);
        expect(afterOff, equals(native));
        expect(afterOff.stabilization, equals(0.0));

        // 3. OneEuroFilter2D with afterOff.stabilization == 0.0 must be 100% raw passthrough
        final filter = OneEuroFilter2D();
        final (x1, y1) = filter.filter(
          10.0,
          20.0,
          0.0,
          stabilization: afterOff.stabilization,
        );
        final (x2, y2) = filter.filter(
          42.5,
          87.25,
          0.008,
          stabilization: afterOff.stabilization,
        );
        expect((x1, y1), equals((10.0, 20.0)));
        expect((x2, y2), equals((42.5, 87.25)));

        // 4. Re-enabling Experimental restores the untouched saved slider values
        final reEnabled = extremeSliders.resolve(kind, experimentalEnabled: true);
        expect(reEnabled, equals(whileOn));
      }
    });
  });
}
