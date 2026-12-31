import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/editable_shapes.dart';

/// Adaptive handle size + A4 hard walls (infinite whiteboard free).
void main() {
  const black = Color(0xFF000000);
  // A4 page deflated by the editor's ~6px inner margin.
  const wall = Rect.fromLTWH(6, 6, 583, 830); // right 589, bottom 836

  EditableLine line(String id, Offset a, Offset b) => EditableLine(
        id: id,
        start: a,
        end: b,
        color: black,
        strokeWidth: 3,
      );

  group('adaptive handle radius (visual only)', () {
    test('small shape shrinks, floor 4.5 screen px', () {
      final r = adaptiveHandleRadiusScreen(
        handlePositions: const [Offset(0, 0), Offset(20, 0)],
        bounds: const Rect.fromLTWH(0, 0, 20, 10),
        zoom: 1,
      );
      expect(r, 4.5);
      expect(r, lessThan(11.0));
    });

    test('medium shape shrinks proportionally', () {
      final r = adaptiveHandleRadiusScreen(
        handlePositions: const [Offset(0, 0), Offset(40, 0)],
        bounds: const Rect.fromLTWH(0, 0, 40, 40),
        zoom: 1,
      );
      expect(r, closeTo(7.2, 0.001)); // 40 * 0.18
      expect(r, inInclusiveRange(4.5, 11.0));
    });

    test('close handles shrink even on a large-span shape', () {
      final r = adaptiveHandleRadiusScreen(
        handlePositions: const [
          Offset(0, 0),
          Offset(15, 0),
          Offset(400, 0),
        ],
        bounds: const Rect.fromLTWH(0, 0, 400, 100),
        zoom: 1,
      );
      expect(r, closeTo(4.5, 0.001)); // 15 * 0.28 = 4.2 -> floor
    });

    test('large shape / zoomed in keeps full 11 screen px', () {
      expect(
        adaptiveHandleRadiusScreen(
          handlePositions: const [Offset(0, 0), Offset(400, 0)],
          bounds: const Rect.fromLTWH(0, 0, 400, 200),
          zoom: 1,
        ),
        11.0,
      );
      // Same 40px shape zoomed 4x is big on screen: full size,
      // world radius = 11 / zoom.
      expect(
        adaptiveHandleRadius(
          handlePositions: const [Offset(0, 0), Offset(40, 0)],
          bounds: const Rect.fromLTWH(0, 0, 40, 40),
          zoom: 4,
        ),
        closeTo(11.0 / 4, 0.001),
      );
    });

    test('world radius respects floor/zoom when zoomed out', () {
      final r = adaptiveHandleRadius(
        handlePositions: const [Offset(0, 0), Offset(40, 0)],
        bounds: const Rect.fromLTWH(0, 0, 40, 40),
        zoom: 0.5,
      );
      expect(r, greaterThanOrEqualTo(4.5 / 0.5));
      expect(r, lessThan(11.0 / 0.5));
    });

    test('fewer than 2 handles uses span only', () {
      expect(
        adaptiveHandleRadiusScreen(
          handlePositions: const [Offset(0, 0)],
          bounds: const Rect.fromLTWH(0, 0, 40, 10),
          zoom: 1,
        ),
        closeTo(7.2, 0.001),
      );
    });
  });

  group('nearest handle hit-testing (grab radius unchanged)', () {
    test('nearestHandleIndex picks closest, not first in tolerance', () {
      const handles = [Offset(0, 0), Offset(30, 0), Offset(40, 0)];
      // Within 34 of handles 1 and 2, closer to 2.
      expect(nearestHandleIndex(handles, const Offset(38, 0), 34), 2);
      expect(nearestHandleIndex(handles, const Offset(100, 0), 34), isNull);
    });

    test('controller grabs nearest chevron handle', () {
      final head = EditableChevron(
        id: 'h1',
        arm1: const Offset(170, 75),
        tip: const Offset(200, 100),
        arm2: const Offset(170, 125),
        color: black,
        strokeWidth: 3,
      );
      final controller = EditableShapesController()
        ..shapes.add(head)
        ..selectedShape = head;
      // Near arm2, but also within 34 of tip (handle 1, earlier).
      final claimed = controller.onPointerDown(
        const Offset(175, 120),
        1,
        PointerDeviceKind.touch,
      );
      expect(claimed, isTrue);
      expect(controller.activeHandleIndex, 2);
    });
  });

  group('pure wall helpers', () {
    test('clampDeltaToPage stops one axis, slides on the other', () {
      final d = clampDeltaToPage(
        const Rect.fromLTWH(500, 100, 80, 20),
        const Offset(200, 50),
        wall,
      );
      expect(d.dx, closeTo(589 - 580, 0.001));
      expect(d.dy, 50);
    });

    test('clampDeltaToPage can leave Y free (cross-page drag)', () {
      final d = clampDeltaToPage(
        const Rect.fromLTWH(500, 800, 80, 20),
        const Offset(200, 200),
        wall,
        clampY: false,
      );
      expect(d.dx, closeTo(9, 0.001));
      expect(d.dy, 200);
    });

    test('already-outside content is not yanked in, only stopped', () {
      final d = clampDeltaToPage(
        const Rect.fromLTWH(-50, 100, 80, 20),
        const Offset(-10, 10),
        wall,
      );
      expect(d, const Offset(0, 10));
    });

    test('pushIn / overflow / point clamp', () {
      const bounds = Rect.fromLTWH(560, -20, 80, 40);
      expect(pageOverflowAmount(bounds, wall), greaterThan(0));
      final push = pushInDeltaToPage(bounds, wall);
      expect(pageOverflowAmount(bounds.shift(push), wall), 0);
      expect(
        clampPointToPage(const Offset(9999, -5), wall),
        const Offset(589, 6),
      );
    });
  });

  group('controller hard walls (pageBounds set)', () {
    test('handle drag stops at the corner', () {
      final shape = line('l1', const Offset(100, 100), const Offset(300, 100));
      final controller = EditableShapesController()
        ..pageBounds = wall
        ..shapes.add(shape)
        ..selectedShape = shape;
      expect(
        controller.onPointerDown(
            const Offset(300, 100), 1, PointerDeviceKind.touch),
        isTrue,
      );
      expect(controller.activeHandleIndex, 1);
      controller.onPointerMove(const Offset(2000, -500), 1);
      expect(shape.end.dx, lessThanOrEqualTo(wall.right));
      expect(shape.end.dy, greaterThanOrEqualTo(wall.top));
      controller.onPointerUp();
    });

    test('body drag hits wall and slides along it', () {
      final shape = line('l2', const Offset(100, 100), const Offset(500, 100));
      final controller = EditableShapesController()
        ..pageBounds = wall
        ..shapes.add(shape)
        ..selectedShape = shape;
      // Middle of the body, far from both handles.
      expect(
        controller.onPointerDown(
            const Offset(300, 100), 1, PointerDeviceKind.touch),
        isTrue,
      );
      expect(controller.isDraggingBody, isTrue);
      controller.onPointerMove(const Offset(1300, 150), 1);
      expect(shape.end.dx, closeTo(wall.right, 0.01)); // stopped
      expect(shape.start.dy, closeTo(150, 0.01)); // slid vertically
      controller.onPointerUp();
    });

    test('linked arrow: body drag stops by combined bounds', () {
      final shaft = line('a_shaft', const Offset(300, 100), const Offset(500, 100))
        ..linkId = 'link_a';
      final head = EditableChevron(
        id: 'a',
        arm1: const Offset(470, 75),
        tip: const Offset(500, 100),
        arm2: const Offset(470, 125),
        color: black,
        strokeWidth: 3,
      )..linkId = 'link_a';
      final controller = EditableShapesController()
        ..pageBounds = wall
        ..shapes.addAll([shaft, head])
        ..selectedShape = shaft;
      expect(
        controller.onPointerDown(
            const Offset(400, 100), 1, PointerDeviceKind.touch),
        isTrue,
      );
      controller.onPointerMove(const Offset(1400, 100), 1);
      expect(head.tip.dx, lessThanOrEqualTo(wall.right + 0.01));
      expect(shaft.end, head.tip); // joint intact
      expect(shaft.start.dx, greaterThan(300)); // it did move to the wall
      controller.onPointerUp();
    });

    test('linked arrow: tip drag keeps wings inside, joint intact', () {
      final shaft = line('b_shaft', const Offset(300, 100), const Offset(500, 100))
        ..linkId = 'link_b';
      final head = EditableChevron(
        id: 'b',
        arm1: const Offset(470, 75),
        tip: const Offset(500, 100),
        arm2: const Offset(470, 125),
        color: black,
        strokeWidth: 3,
      )..linkId = 'link_b';
      final controller = EditableShapesController()
        ..pageBounds = wall
        ..shapes.addAll([shaft, head])
        ..selectedShape = head;
      expect(
        controller.onPointerDown(
            const Offset(500, 100), 1, PointerDeviceKind.touch),
        isTrue,
      );
      // Drag the joint past the top-right corner: wings rotating
      // around the shaft would poke out without the push-in.
      controller.onPointerMove(const Offset(2000, -200), 1);
      final combined = shaft.bounds.expandToInclude(head.bounds);
      expect(combined.right, lessThanOrEqualTo(wall.right + 0.01));
      expect(combined.top, greaterThanOrEqualTo(wall.top - 0.01));
      expect(shaft.end, head.tip);
      controller.onPointerUp();
    });
  });

  group('infinite whiteboard (pageBounds null) stays free', () {
    test('body drag goes to negative coordinates', () {
      final shape = line('l3', const Offset(100, 100), const Offset(300, 100));
      final controller = EditableShapesController()
        ..shapes.add(shape)
        ..selectedShape = shape;
      expect(controller.pageBounds, isNull);
      expect(
        controller.onPointerDown(
            const Offset(200, 100), 1, PointerDeviceKind.touch),
        isTrue,
      );
      controller.onPointerMove(const Offset(-800, -600), 1);
      expect(shape.start.dx, lessThan(0));
      expect(shape.start.dy, lessThan(0));
      controller.onPointerUp();
    });

    test('handle drag goes past any page edge', () {
      final shape = line('l4', const Offset(100, 100), const Offset(300, 100));
      final controller = EditableShapesController()
        ..shapes.add(shape)
        ..selectedShape = shape;
      expect(
        controller.onPointerDown(
            const Offset(300, 100), 1, PointerDeviceKind.touch),
        isTrue,
      );
      controller.onPointerMove(const Offset(5000, -3000), 1);
      expect(shape.end.dx, greaterThan(1000));
      expect(shape.end.dy, lessThan(0));
      controller.onPointerUp();
    });
  });
}
