import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/editable_shapes.dart';

void main() {
  group('EditableArrow', () {
    test('stretching tip regenerates symmetric ±32° wings', () {
      final arrow = EditableArrow(
        id: 'a1',
        tail: const Offset(300, 100),
        tip: const Offset(100, 100),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      arrow.moveHandle(1, const Offset(40, 180));
      final (w1, w2) = arrow.wings;
      expect((w1 - arrow.tip).distance, closeTo((w2 - arrow.tip).distance, 1e-9));
      final back = (arrow.tail - arrow.tip) / (arrow.tail - arrow.tip).distance;
      for (final w in [w1, w2]) {
        final v = (w - arrow.tip) / (w - arrow.tip).distance;
        final ang = math.acos((v.dx * back.dx + v.dy * back.dy).clamp(-1, 1));
        expect(ang * 180 / math.pi, closeTo(32, 1e-6));
      }
      final restored = EditableShape.fromJson(arrow.toJson());
      expect(restored, isA<EditableArrow>());
      expect((restored! as EditableArrow).tip, arrow.tip);
    });
  });

  group('EditableParabola (3 handles)', () {
    test('moving vertex leaves endpoints put, and vice versa', () {
      final pts = [
        for (int i = 0; i <= 40; i++)
          Offset(i * 5.0, math.pow((i - 20) / 4, 2).toDouble()),
      ];
      final shape = EditableParabola.fromPoints(
        id: 'p1', points: pts,
        color: const Color(0xFF000000), strokeWidth: 3,
      );
      expect(shape.handles.length, 3);
      final left0 = shape.left, right0 = shape.right, apex0 = shape.apex;
      shape.moveHandle(1, apex0 + const Offset(0, -60)); // deepen vertex
      expect(shape.left, left0);
      expect(shape.right, right0);
      expect(shape.samplePoints().any((q) => (q - shape.apex).distance < 1e-6), isTrue);
      shape.moveHandle(0, left0 + const Offset(-50, 20)); // stretch left
      expect(shape.apex, apex0 + const Offset(0, -60));
      expect(shape.right, right0);
      final restored = EditableShape.fromJson(shape.toJson());
      expect(restored, isA<EditableParabola>());
      expect((restored! as EditableParabola).apex, shape.apex);
      expect(restored.handles.length, 3);
    });
  });

  group('EditableSine (3 handles)', () {
    test('apex = amplitude, endpoint = wavelength, periods preserved', () {
      final pts = [
        for (int i = 0; i <= 80; i++)
          Offset(i * 4.0, 50 + 30 * math.sin(i / 80 * 4 * math.pi)),
      ];
      final shape = EditableSine.fromPoints(
        id: 's1', points: pts,
        color: const Color(0xFF000000), strokeWidth: 3,
      );
      expect(shape.handles.length, 3);
      expect(shape.periods, closeTo(2, 0.51));
      final left0 = shape.left, right0 = shape.right;
      shape.moveHandle(1, shape.apex + const Offset(0, -40));
      expect(shape.left, left0);
      expect(shape.right, right0);
      expect(shape.samplePoints().any((q) => (q - shape.apex).distance < 1e-6), isTrue);
      final apex0 = shape.apex;
      shape.moveHandle(2, right0 + const Offset(160, 0));
      expect(shape.left, left0);
      expect(shape.apex, apex0);
      var crossings = 0, lastSign = 0;
      for (final q in shape.samplePoints()) {
        final d = q.dy - shape.left.dy;
        if (d.abs() < 3) continue;
        final sign = d > 0 ? 1 : -1;
        if (lastSign != 0 && sign != lastSign) crossings++;
        lastSign = sign;
      }
      expect(crossings, 3); // 2 periods
      final restored = EditableShape.fromJson(shape.toJson());
      expect(restored, isA<EditableSine>());
      final restoredSine = restored! as EditableSine;
      expect(restoredSine.periods, shape.periods);
      expect(restoredSine.apex, shape.apex);
    });
  });
}
