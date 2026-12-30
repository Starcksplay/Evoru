import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/whiteboard/infinite_whiteboard_model.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/prefs.dart';
import 'package:sbn/tool_id.dart';

import 'utils/test_mock_channel_handlers.dart';

Stroke _makeStroke(List<Offset> pts, {Color color = Colors.black, double size = 4.0}) {
  final s = Stroke(
    color: color,
    pressureEnabled: true,
    options: StrokeOptions(size: size, isComplete: true),
    pageIndex: 0,
    page: InfiniteWhiteboardDocument.virtualPage,
    toolId: ToolId.fountainPen,
  );
  for (final p in pts) {
    s.points.add(PointVector(p.dx, p.dy, 0.6));
  }
  return s;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    setupMockPathProvider();
    FlavorConfig.setup();
    await FileManager.init();
  });

  group('Part B: Whiteboard mode preference', () {
    test('evoruWhiteboardMode defaults to "infinite"', () {
      expect(stows.evoruWhiteboardMode.defaultValue, 'infinite');
    });
  });

  group('Part B: InfiniteCamera transforms & strict viewport culling', () {
    test('world <-> screen transforms are exact inverses for positive and negative coordinates', () {
      const camera = InfiniteCamera(offset: Offset(420, 310), scale: 1.75);
      final samples = [
        Offset.zero,
        const Offset(250, 180),
        const Offset(-640, -920),
        const Offset(-120, 880),
        const Offset(1450, -330),
      ];
      for (final world in samples) {
        final screen = camera.worldToScreen(world);
        final back = camera.screenToWorld(screen);
        expect(back.dx, closeTo(world.dx, 1e-6));
        expect(back.dy, closeTo(world.dy, 1e-6));
      }
    });

    test('zoomAtFocalPoint keeps world point under focalScreen anchored and clamps 0.2x..4.0x', () {
      const cam = InfiniteCamera(offset: Offset(300, 200), scale: 1.0);
      const focal = Offset(450, 260);
      final worldBefore = cam.screenToWorld(focal);

      final zoomed = cam.zoomAtFocalPoint(nextScale: 2.5, focalScreen: focal);
      expect(zoomed.scale, 2.5);
      final worldAfter = zoomed.screenToWorld(focal);
      expect(worldAfter.dx, closeTo(worldBefore.dx, 1e-6));
      expect(worldAfter.dy, closeTo(worldBefore.dy, 1e-6));

      expect(
        cam.zoomAtFocalPoint(nextScale: 0.05, focalScreen: focal).scale,
        InfiniteCamera.minScale,
      );
      expect(
        cam.zoomAtFocalPoint(nextScale: 12.0, focalScreen: focal).scale,
        InfiniteCamera.maxScale,
      );
    });

    test('viewport culling keeps only strokes inside visibleWorldRect (both + and - coords)', () {
      const cam = InfiniteCamera(offset: Offset(400, 300), scale: 1.0);
      final visibleRect = cam.visibleWorldRect(
        const Size(800, 600),
        screenMargin: 20.0,
      );
      // visibleRect spans roughly X: [-420, 420], Y: [-320, 320]

      final sNegVisible = _makeStroke([const Offset(-300, -200), const Offset(-150, -100)]);
      final sPosVisible = _makeStroke([const Offset(100, 50), const Offset(250, 180)]);
      final sFarNeg = _makeStroke([const Offset(-2000, -1500), const Offset(-1800, -1400)]);
      final sFarPos = _makeStroke([const Offset(2500, 1900), const Offset(2700, 2100)]);

      final culled = InfiniteWhiteboardCulling.cullStrokes(
        [sNegVisible, sPosVisible, sFarNeg, sFarPos],
        visibleRect,
      );
      expect(culled, containsAll([sNegVisible, sPosVisible]));
      expect(culled, isNot(contains(sFarNeg)));
      expect(culled, isNot(contains(sFarPos)));
    });
  });

  group('Part B: Infinite whiteboard JSON serialization', () {
    test('roundtrips strokes (with negative coords), shapes, and camera cleanly', () {
      final stroke = _makeStroke(
        [const Offset(-520.5, 310.25), const Offset(-410.0, 290.0)],
        color: Colors.blue,
        size: 6.5,
      );
      final chevron = EditableChevron(
        id: 'c1',
        arm1: const Offset(-50, -30),
        tip: const Offset(-80, 0),
        arm2: const Offset(-50, 30),
        color: Colors.red,
        strokeWidth: 4.0,
        squareCaps: true,
      );
      final doc = InfiniteWhiteboardDocument(
        strokes: [stroke],
        shapes: [chevron],
        camera: const InfiniteCamera(offset: Offset(123, -45), scale: 1.5),
      );

      final encoded = doc.toJsonString();
      final restored = InfiniteWhiteboardDocument.fromJsonString(encoded);

      expect(restored.camera.offset, const Offset(123, -45));
      expect(restored.camera.scale, 1.5);
      expect(restored.strokes, hasLength(1));
      expect(restored.strokes.first.points, hasLength(2));
      expect(restored.strokes.first.points.first.x, closeTo(-520.5, 1e-4));
      expect(restored.strokes.first.points.first.y, closeTo(310.25, 1e-4));
      expect(restored.strokes.first.color.toARGB32(), Colors.blue.toARGB32());
      expect(restored.strokes.first.options.size, 6.5);
      expect(restored.strokes.first.toolId, ToolId.fountainPen);

      expect(restored.shapes, hasLength(1));
      expect(restored.shapes.first, isA<EditableChevron>());
      expect((restored.shapes.first as EditableChevron).squareCaps, isTrue);
    });
  });

  group('Part B: A4 Save-as-note sanitization & collision resolution', () {
    test('sanitizes forbidden chars and falls back to timestamped default when empty', () {
      final fixedNow = DateTime(2026, 5, 14, 9, 7);
      expect(
        WhiteboardNoteNaming.defaultNoteName(now: fixedNow),
        'Pizarra 2026-05-14 09-07',
      );
      expect(
        WhiteboardNoteNaming.sanitizeNoteName('  Clase: 1/2 *A? "Test" <ok>|\\  '),
        'Clase 1 2 A Test ok',
      );
      expect(
        WhiteboardNoteNaming.sanitizeNoteName('///:::***', now: fixedNow),
        'Pizarra 2026-05-14 09-07',
      );
    });

    test('resolves filename collisions with (2) and (3) without overwriting', () async {
      const base = '/pizarra_save_test.sbn2';
      const second = '/pizarra_save_test (2).sbn2';
      const third = '/pizarra_save_test (3).sbn2';

      await Future.wait([
        FileManager.deleteFile(base, alsoUpload: false),
        FileManager.deleteFile(second, alsoUpload: false),
        FileManager.deleteFile(third, alsoUpload: false),
      ]);

      final p1 = await FileManager.suffixFilePathToMakeItUnique(base);
      expect(p1, base);
      await FileManager.writeFile(p1, [1, 2, 3], awaitWrite: true, alsoUpload: false);

      final p2 = await FileManager.suffixFilePathToMakeItUnique(base);
      expect(p2, second);
      await FileManager.writeFile(p2, [4, 5, 6], awaitWrite: true, alsoUpload: false);

      final p3 = await FileManager.suffixFilePathToMakeItUnique(base);
      expect(p3, third);

      await Future.wait([
        FileManager.deleteFile(base, alsoUpload: false),
        FileManager.deleteFile(second, alsoUpload: false),
        FileManager.deleteFile(third, alsoUpload: false),
      ]);
    });
  });
}
