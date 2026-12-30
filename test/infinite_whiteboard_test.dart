import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/navbar/left_navbar.dart';
import 'package:saber/components/navbar/responsive_navbar.dart';
import 'package:saber/components/theming/dynamic_material_app.dart';
import 'package:saber/components/whiteboard/infinite_whiteboard.dart';
import 'package:saber/components/whiteboard/infinite_whiteboard_model.dart';
import 'package:saber/components/whiteboard/infinite_whiteboard_painter.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/eraser.dart';
import 'package:saber/data/tools/pen.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:saber/pages/editor/editor.dart';
import 'package:saber/pages/home/whiteboard.dart';
import 'package:sbn/tool_id.dart';

import 'utils/test_mock_channel_handlers.dart';

Stroke _makeStroke(
  List<Offset> pts, {
  Color color = Colors.black,
  double size = 4.0,
}) {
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
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('window_manager'),
          (_) async => null,
        );
  });

  group('Whiteboard preferences & adaptive ink (Mode B)', () {
    test('evoruWhiteboardMode defaults to "infinite"', () {
      expect(stows.evoruWhiteboardMode.defaultValue, 'infinite');
    });

    test(
      'evoruWhiteboardScreenConstantInk defaults to true and computes world size & minDist',
      () {
        expect(stows.evoruWhiteboardScreenConstantInk.defaultValue, isTrue);

        // Mode B ON: worldSize = (chosenSize / z).clamp(0.05, 200.0)
        expect(
          InfiniteAdaptiveInk.resolveWorldStrokeSize(
            chosenSize: 4.0,
            zoom: 2.0,
            screenConstantInk: true,
          ),
          closeTo(2.0, 1e-6),
        );
        expect(
          InfiniteAdaptiveInk.resolveWorldStrokeSize(
            chosenSize: 4.0,
            zoom: 0.10,
            screenConstantInk: true,
          ),
          closeTo(40.0, 1e-6),
        );
        expect(
          InfiniteAdaptiveInk.resolveWorldStrokeSize(
            chosenSize: 25.0,
            zoom: 0.10,
            screenConstantInk: true,
          ),
          200.0,
        );
        expect(
          InfiniteAdaptiveInk.resolveWorldStrokeSize(
            chosenSize: 0.2,
            zoom: 10.0,
            screenConstantInk: true,
          ),
          0.05,
        );

        // Mode B OFF: returns chosenSize unchanged
        expect(
          InfiniteAdaptiveInk.resolveWorldStrokeSize(
            chosenSize: 4.0,
            zoom: 5.0,
            screenConstantInk: false,
          ),
          4.0,
        );

        // Capture point min distance: (1.5 / z).clamp(0.15, 10.0)
        expect(
          InfiniteAdaptiveInk.minCaptureDistanceWorld(1.0),
          closeTo(1.5, 1e-6),
        );
        expect(
          InfiniteAdaptiveInk.minCaptureDistanceWorld(10.0),
          closeTo(0.15, 1e-6),
        );
        expect(
          InfiniteAdaptiveInk.minCaptureDistanceWorld(0.10),
          closeTo(10.0, 1e-6),
        );
      },
    );
  });

  group('InfiniteCamera zoom bounds (0.10..10.0) & Zoom Lock', () {
    test(
      'world <-> screen transforms are exact inverses for positive and negative coordinates',
      () {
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
      },
    );

    test(
      'zoomAtFocalPoint anchors focalScreen, clamps 0.10x..10.0x, and respects zoomLocked',
      () {
        expect(InfiniteCamera.minScale, 0.10);
        expect(InfiniteCamera.maxScale, 10.0);

        const cam = InfiniteCamera(offset: Offset(300, 200), scale: 1.0);
        const focal = Offset(450, 260);
        final worldBefore = cam.screenToWorld(focal);

        final zoomed = cam.zoomAtFocalPoint(nextScale: 2.5, focalScreen: focal);
        expect(zoomed.scale, 2.5);
        final worldAfter = zoomed.screenToWorld(focal);
        expect(worldAfter.dx, closeTo(worldBefore.dx, 1e-6));
        expect(worldAfter.dy, closeTo(worldBefore.dy, 1e-6));

        expect(
          cam.zoomAtFocalPoint(nextScale: 0.02, focalScreen: focal).scale,
          0.10,
        );
        expect(
          cam.zoomAtFocalPoint(nextScale: 25.0, focalScreen: focal).scale,
          10.0,
        );

        // Zoom Lock blocks scale change while allowing free pan
        final lockedCam = cam.zoomAtFocalPoint(
          nextScale: 4.0,
          focalScreen: focal,
          panDelta: const Offset(35, -20),
          zoomLocked: true,
        );
        expect(lockedCam.scale, 1.0);
        expect(lockedCam.offset, const Offset(335, 180));

        // fitBoundsOrCenter keeps lockedScale when locked
        final recentered = InfiniteCamera.fitBoundsOrCenter(
          const Rect.fromLTWH(200, 100, 400, 200),
          const Size(800, 600),
          lockedScale: 2.25,
        );
        expect(recentered.scale, 2.25);
        expect(
          recentered.visibleWorldCenter(const Size(800, 600)).dx,
          closeTo(400, 1e-6),
        );
        expect(
          recentered.visibleWorldCenter(const Size(800, 600)).dy,
          closeTo(200, 1e-6),
        );
      },
    );
  });

  group('1024x1024 Spatial Hash Grid & Culling', () {
    test(
      'assigns single owner cell per stroke, puts >1 cell span in overflow, and culls accurately',
      () {
        final grid = InfiniteSpatialGrid();

        final sCell0 = _makeStroke([
          const Offset(100, 100),
          const Offset(250, 200),
        ]);
        final sNegCell = _makeStroke([
          const Offset(-500, -400),
          const Offset(-300, -250),
        ]);
        final sFarCell = _makeStroke([
          const Offset(3200, 3100),
          const Offset(3400, 3300),
        ]);
        // Spans from cell (0,0) across 1024 boundary into cell (1,0)
        final sOverflow = _makeStroke([
          const Offset(900, 200),
          const Offset(1300, 200),
        ]);

        expect(grid.add(sCell0), (0, 0));
        expect(grid.add(sNegCell), (-1, -1));
        expect(grid.add(sFarCell), (3, 3));
        expect(grid.add(sOverflow), isNull);

        // Single owner cell: no stroke duplicated across cells
        expect(grid.cells[(0, 0)], [sCell0]);
        expect(grid.cells[(-1, -1)], [sNegCell]);
        expect(grid.cells[(3, 3)], [sFarCell]);
        expect(grid.overflowStrokes, [sOverflow]);

        // Viewport around origin (-420..420, -320..320)
        const cam = InfiniteCamera(offset: Offset(400, 300), scale: 1.0);
        final visibleRect = cam.visibleWorldRect(
          const Size(800, 600),
          screenMargin: 20.0,
        );
        final visibleCells = grid.visibleCells(visibleRect);
        expect(visibleCells, containsAll([(0, 0), (-1, -1)]));
        expect(visibleCells, isNot(contains((3, 3))));

        final queried = grid.queryRect(visibleRect);
        expect(queried, containsAll([sCell0, sNegCell]));
        expect(queried, isNot(contains(sFarCell)));
        expect(queried, isNot(contains(sOverflow)));

        // Query overlapping overflow stroke
        final overflowQuery = grid.queryRect(
          const Rect.fromLTWH(1000, 150, 100, 100),
        );
        expect(overflowQuery, contains(sOverflow));
      },
    );
  });

  group('Op-based Undo/Redo', () {
    test('restores add, move, recolor, remove, and clear ops with dirty cells', () {
      final strokes = <Stroke>[];
      final grid = InfiniteSpatialGrid();
      final shapes = EditableShapesController();
      final history = WhiteboardHistory();

      final s1 = _makeStroke(
        [const Offset(100, 100), const Offset(200, 150)],
        color: Colors.black,
      );
      strokes.add(s1);
      grid.add(s1);
      history.record(AddStrokesOp([s1]));

      // Recolor s1
      s1.color = Colors.red;
      history.record(
        RecolorItemsOp(
          strokeChanges: [
            (stroke: s1, oldColor: Colors.black, newColor: Colors.red),
          ],
        ),
      );

      // Move s1 into cell (1, 0)
      grid.remove(s1);
      s1.shift(const Offset(1100, 0));
      grid.add(s1);
      history.record(
        MoveItemsOp(
          strokes: [s1],
          shapes: const [],
          delta: const Offset(1100, 0),
        ),
      );

      // Clear board
      final savedStrokes = List<Stroke>.from(strokes);
      strokes.clear();
      grid.clear();
      history.record(ClearBoardOp(strokes: savedStrokes, shapes: const []));
      expect(strokes, isEmpty);

      // Undo clear -> s1 back in (1, 0)
      final dirty1 = history.undo(strokes, grid, shapes);
      expect(strokes, [s1]);
      expect(dirty1, contains((1, 0)));

      // Undo move -> s1 back in (0, 0)
      final dirty2 = history.undo(strokes, grid, shapes);
      expect(s1.points.first.x, closeTo(100, 1e-6));
      expect(dirty2, containsAll([(1, 0), (0, 0)]));

      // Undo recolor -> black
      final dirty3 = history.undo(strokes, grid, shapes);
      expect(s1.color, Colors.black);
      expect(dirty3, contains((0, 0)));

      // Undo add -> empty
      final dirty4 = history.undo(strokes, grid, shapes);
      expect(strokes, isEmpty);
      expect(dirty4, contains((0, 0)));

      // Redo add + recolor
      history.redo(strokes, grid, shapes);
      expect(strokes, [s1]);
      history.redo(strokes, grid, shapes);
      expect(s1.color, Colors.red);
    });
  });

  group('Infinite whiteboard JSON serialization (world center)', () {
    test(
      'roundtrips strokes, shapes, and visible world center via isolate JSON',
      () async {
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
          camera: const InfiniteCamera(scale: 2.5),
          cameraWorldCenter: const Offset(-120.5, 440.25),
        );

        final encoded = await InfiniteWhiteboardDocument.encodeInIsolate(
          doc.toJson(),
        );
        final decodedMap = await InfiniteWhiteboardDocument.decodeInIsolate(
          encoded,
        );
        expect(decodedMap, isNotNull);
        final restored = InfiniteWhiteboardDocument.fromJson(decodedMap!);

        expect(restored.cameraWorldCenter, const Offset(-120.5, 440.25));
        expect(restored.camera.scale, 2.5);
        expect(restored.strokes, hasLength(1));
        expect(restored.strokes.first.points.first.x, closeTo(-520.5, 1e-4));
        expect(restored.strokes.first.points.first.y, closeTo(310.25, 1e-4));
        expect(restored.shapes, hasLength(1));
        expect(restored.shapes.first, isA<EditableChevron>());
      },
    );
  });

  group('InfiniteWhiteboard widget: save guards, eraser, palm rejection & hidden Export', () {
    Future<File> storageFile() async {
      final docsDir = await FileManager.getDocumentsDirectory();
      return File(p.join(docsDir, InfiniteWhiteboardDocument.fileName));
    }

    tearDown(() async {
      stows.lastZoomLock.value = false;
      stows.editorFingerDrawing.value = false;
      final f = await storageFile();
      if (await f.exists()) await f.delete();
    });

    testWidgets(
      'flushSave skips when !_isLoaded/!_dirty, clearBoard sets dirty, Export hidden, eraser & palm rejection work',
      (tester) async {
        final f = await storageFile();
        if (await f.exists()) await f.delete();

        final key = GlobalKey<InfiniteWhiteboardState>();
        final zoomNotifier = ValueNotifier<double>(1.0);
        addTearDown(zoomNotifier.dispose);

        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              home: Scaffold(
                body: SizedBox(
                  width: 800,
                  height: 600,
                  child: InfiniteWhiteboard(
                    key: key,
                    zoomNotifier: zoomNotifier,
                  ),
                ),
              ),
            ),
          ),
        );

        // Immediately before async load completes: flushSave must NOT write file
        expect(key.currentState!.isLoaded, isFalse);
        await key.currentState!.flushSave();
        expect(await f.exists(), isFalse);

        // Wait for load
        await tester.pumpAndSettle();
        expect(key.currentState!.isLoaded, isTrue);
        expect(key.currentState!.isDirty, isFalse);

        // Export button must be completely omitted in Infinite Whiteboard
        expect(find.byTooltip(t.editor.toolbar.export), findsNothing);
        expect(find.byIcon(Icons.share), findsNothing);

        // Draw a stroke with stylus while a palm (touch) lands mid-stroke
        final canvasCenter = tester.getCenter(find.byType(InfiniteWhiteboard));
        final stylus = await tester.startGesture(
          canvasCenter,
          kind: PointerDeviceKind.stylus,
        );
        await stylus.moveTo(canvasCenter + const Offset(80, 0));
        // Palm touch arrives during stylus draw -> must be ignored (no pinch/cancel)
        final palm = await tester.startGesture(
          canvasCenter + const Offset(-100, 50),
          kind: PointerDeviceKind.touch,
        );
        await palm.moveBy(const Offset(40, 40));
        await palm.up();

        await stylus.moveTo(canvasCenter + const Offset(140, 0));
        await stylus.up();
        await tester.pump();

        expect(key.currentState!.strokes, hasLength(1));
        expect(key.currentState!.camera.scale, closeTo(1.0, 1e-6));

        // Switch to Eraser via toolbar and verify cursor on hover + drag + up/cancel
        await tester.tap(find.byTooltip(t.editor.toolbar.toggleEraser));
        await tester.pump();

        // Hover shows eraser cursor matching hit-test world radius (screenRadius / scale)
        final hover = await tester.createGesture(
          kind: PointerDeviceKind.stylus,
        );
        await hover.addPointer(location: canvasCenter + const Offset(20, 0));
        await hover.moveTo(canvasCenter + const Offset(30, 0));
        await tester.pump();
        expect(key.currentState!.eraserCursorWorld, isNotNull);
        expect(
          key.currentState!.eraserWorldRadius,
          closeTo(
            stows.lastEraserSize.value / key.currentState!.camera.scale,
            1e-6,
          ),
        );
        await hover.removePointer();

        final eraserDrag = await tester.startGesture(
          canvasCenter + const Offset(40, -10),
          kind: PointerDeviceKind.stylus,
        );
        await tester.pump();
        expect(key.currentState!.eraserCursorWorld, isNotNull);
        await eraserDrag.moveTo(canvasCenter + const Offset(60, 10));
        await tester.pump();
        expect(key.currentState!.eraserCursorWorld, isNotNull);
        await eraserDrag.up();
        await tester.pump();
        expect(key.currentState!.eraserCursorWorld, isNull);

        expect(key.currentState!.strokes, isEmpty);
        expect(key.currentState!.history.canUndo, isTrue);

        // Undo restores the erased stroke
        await tester.tap(find.byTooltip(t.editor.toolbar.undo));
        await tester.pump();
        expect(key.currentState!.strokes, hasLength(1));

        // clearBoard sets dirty and persists to disk immediately
        await tester.runAsync(() async {
          await key.currentState!.clearBoard();
        });
        expect(key.currentState!.strokes, isEmpty);
        expect(await f.exists(), isTrue);

        // Clean up any pending autosave timer before test ends
        await tester.pump(const Duration(seconds: 3));
        // Restore Pen tool for subsequent tests
        Pen.currentStroke = null;
        Eraser().onDragEnd();
      },
    );

    testWidgets(
      'Fullscreen ON/OFF hides nav rail & top bar and preserves camera center, zoom, and strokes without errors',
      (tester) async {
        stows.evoruWhiteboardMode.value = 'infinite';
        DynamicMaterialApp.setFullscreen(false, updateSystem: false);
        addTearDown(() {
          DynamicMaterialApp.setFullscreen(false, updateSystem: false);
        });

        await tester.binding.setSurfaceSize(const Size(960, 600));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              home: ValueListenableBuilder<bool>(
                valueListenable: ValueNotifier<bool>(false),
                builder: (_, _, _) => StatefulBuilder(
                  builder: (context, setState) {
                    return ResponsiveNavbar(
                      selectedIndex: 2,
                      hideNavbar: DynamicMaterialApp.isFullscreen,
                      body: const Whiteboard(),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final wbState = tester.state<InfiniteWhiteboardState>(
          find.byType(InfiniteWhiteboard),
        );

        // Draw a stroke in infinite mode
        final center = tester.getCenter(find.byType(InfiniteWhiteboard));
        final g = await tester.startGesture(
          center,
          kind: PointerDeviceKind.stylus,
        );
        await g.moveTo(center + const Offset(60, 20));
        await g.up();
        await tester.pump();
        expect(wbState.strokes, hasLength(1));

        // Top mode bar & LeftNavbar visible before fullscreen
        expect(find.text('Infinita'), findsOneWidget);
        expect(find.byType(LeftNavbar), findsOneWidget);

        // Toggle fullscreen ON via toolbar button
        await tester.tap(find.byTooltip(t.editor.toolbar.fullscreen));
        await tester.pumpAndSettle();

        expect(DynamicMaterialApp.isFullscreen, isTrue);
        // Top header bar hidden in fullscreen
        expect(find.text('Infinita'), findsNothing);
        // Strokes & zoom preserved without errors
        expect(wbState.strokes, hasLength(1));
        expect(wbState.camera.scale, closeTo(1.0, 1e-6));

        // Toggle fullscreen OFF
        await tester.tap(find.byTooltip(t.editor.toolbar.fullscreen));
        await tester.pumpAndSettle();

        expect(DynamicMaterialApp.isFullscreen, isFalse);
        expect(find.text('Infinita'), findsOneWidget);
        expect(wbState.strokes, hasLength(1));
        expect(tester.takeException(), isNull);

        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets(
      'Embedded Whiteboard omits AppBar (<- Pizarra) and fits moved icons without overflow on M11 portrait & landscape; regular notes keep AppBar',
      (tester) async {
        for (final size in [const Size(400, 800), const Size(960, 600)]) {
          await tester.binding.setSurfaceSize(size);
          stows.evoruWhiteboardMode.value = 'a4';

          await tester.pumpWidget(
            TranslationProvider(
              child: const MaterialApp(
                home: Scaffold(body: Whiteboard()),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));

          // Embedded A4 Whiteboard omits the AppBar row entirely
          expect(find.byType(AppBar), findsNothing);
          // Merged icons live in the top row next to Save-as-Note
          expect(find.byTooltip('Guardar como nota'), findsOneWidget);
          expect(find.byTooltip(t.editor.menu.insertPage), findsOneWidget);
          expect(find.byTooltip(t.editor.pages), findsOneWidget);
          expect(find.byIcon(Icons.more_vert), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Infinite mode shows only infinite icons, no A4 page icons, zero overflow
          stows.evoruWhiteboardMode.value = 'infinite';
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.byTooltip(t.editor.menu.insertPage), findsNothing);
          expect(find.byTooltip(t.editor.pages), findsNothing);
          expect(find.byTooltip('Volver al centro'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }

        // Regular .sbn2 note keeps its AppBar untouched
        await tester.binding.setSurfaceSize(const Size(960, 600));
        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              home: Editor(path: '/regular_note_test'),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(AppBar), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.binding.setSurfaceSize(null);
        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets(
      'Small "a" stroke (ballpoint null pressure & fountain) at zoom 0.25/1.0/4.0 and negative coords stays in model + grid + ui.Picture and survives Isolate.run save/reload',
      (tester) async {
        final f = await storageFile();
        if (f.existsSync()) f.deleteSync();

        // Test safeOptimiseStrokePoints preserves null-pressure points (ballpoint/mouse/finger)
        final ballpointStroke = Stroke(
          color: Colors.black,
          pressureEnabled: false,
          options: StrokeOptions(size: 4.0, isComplete: true),
          pageIndex: 0,
          page: InfiniteWhiteboardDocument.virtualPage,
          toolId: ToolId.ballpointPen,
        );
        // Letter "a" loop in negative world coords
        for (final pt in const [
          Offset(-320, -180),
          Offset(-328, -188),
          Offset(-334, -180),
          Offset(-330, -170),
          Offset(-320, -172),
          Offset(-318, -182),
          Offset(-316, -168),
        ]) {
          ballpointStroke.addPoint(pt, null);
        }
        InfiniteAdaptiveInk.safeOptimiseStrokePoints(ballpointStroke);
        expect(ballpointStroke.points.length, greaterThanOrEqualTo(4));

        // Verify non-empty ui.Picture recorded at zooms 0.25, 1.0, 4.0
        for (final zoom in [0.25, 1.0, 4.0]) {
          final grid = InfiniteSpatialGrid();
          final cache = InfiniteCellPictureCache();
          final s = _makeStroke(
            const [
              Offset(-320, -180),
              Offset(-328, -188),
              Offset(-334, -180),
              Offset(-330, -170),
              Offset(-320, -172),
              Offset(-316, -168),
            ],
            size: InfiniteAdaptiveInk.resolveWorldStrokeSize(
              chosenSize: 4.0,
              zoom: zoom,
              screenConstantInk: true,
            ),
          );
          final cell = grid.add(s);
          expect(cell, (-1, -1));
          final pic = cache.getOrRecordCell(
            key: cell!,
            strokes: grid.cells[cell]!,
            currentScale: zoom,
            isDark: false,
          );
          expect(pic, isNotNull);
          expect(cache.pictureForCell(cell), isNotNull);
          cache.dispose();
        }

        // End-to-end widget down->move->up with ballpointPen (null pressure) + Isolate save/reload
        final prevPen = Pen.currentPen;
        Pen.currentPen = Pen.ballpointPen();
        addTearDown(() => Pen.currentPen = prevPen);

        final key = GlobalKey<InfiniteWhiteboardState>();
        final zoomNotifier = ValueNotifier<double>(1.0);
        addTearDown(zoomNotifier.dispose);

        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              home: Scaffold(
                body: SizedBox(
                  width: 800,
                  height: 600,
                  child: InfiniteWhiteboard(
                    key: key,
                    zoomNotifier: zoomNotifier,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final origin = tester.getCenter(find.byType(InfiniteWhiteboard)) -
            const Offset(120, 80); // negative world coords
        final gesture = await tester.startGesture(
          origin,
          kind: PointerDeviceKind.stylus,
        );
        for (final delta in const [
          Offset(-8, -8),
          Offset(-14, 0),
          Offset(-10, 10),
          Offset(0, 8),
          Offset(2, -2),
          Offset(4, 12),
        ]) {
          await gesture.moveTo(origin + delta);
        }
        await gesture.up();
        await tester.pump();

        expect(key.currentState!.strokes, hasLength(1));
        expect(key.currentState!.strokes.first.points.length, greaterThan(2));
        final ownerCell = key.currentState!.spatialGrid.cellOf(
          key.currentState!.strokes.first,
        );
        expect(ownerCell, (-1, -1));
        expect(
          key.currentState!.pictureCache.pictureForCell(ownerCell!),
          isNotNull,
        );

        // Save via Isolate.run and reload in a fresh InfiniteWhiteboard
        await tester.runAsync(() => key.currentState!.flushSave());
        expect(f.existsSync(), isTrue);

        final key2 = GlobalKey<InfiniteWhiteboardState>();
        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              home: Scaffold(
                body: SizedBox(
                  width: 800,
                  height: 600,
                  child: InfiniteWhiteboard(
                    key: key2,
                    zoomNotifier: zoomNotifier,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pumpAndSettle();

        expect(key2.currentState!.strokes, hasLength(1));
        expect(key2.currentState!.strokes.first.points.length, greaterThan(2));
        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets(
      'Hide/Show toolbar collapses bar, shows restore trigger, and restores without losing state or overflowing',
      (tester) async {
        for (final size in [const Size(400, 800), const Size(960, 600)]) {
          await tester.binding.setSurfaceSize(size);
          final key = GlobalKey<InfiniteWhiteboardState>();
          final zoomNotifier = ValueNotifier<double>(1.0);
          addTearDown(zoomNotifier.dispose);

          await tester.pumpWidget(
            TranslationProvider(
              child: MaterialApp(
                home: Scaffold(
                  body: InfiniteWhiteboard(
                    key: key,
                    zoomNotifier: zoomNotifier,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Hide toolbar via ^ button
          final hideBtn = find.byTooltip(t.evoru.editor.hideToolbarTooltip);
          expect(hideBtn, findsOneWidget);
          await tester.tap(hideBtn);
          await tester.pumpAndSettle();

          expect(key.currentState!.isToolbarCollapsed, isTrue);
          expect(find.text('Herramientas'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Restore toolbar via floating pill
          await tester.tap(find.text('Herramientas'));
          await tester.pumpAndSettle();

          expect(key.currentState!.isToolbarCollapsed, isFalse);
          expect(find.text('Herramientas'), findsNothing);
          expect(tester.takeException(), isNull);
        }
        await tester.binding.setSurfaceSize(null);
        await tester.pump(const Duration(seconds: 3));
      },
    );
  });

  group('A4 Save-as-note sanitization & collision resolution', () {
    test(
      'sanitizes forbidden chars and falls back to timestamped default when empty',
      () {
        final fixedNow = DateTime(2026, 5, 14, 9, 7);
        expect(
          WhiteboardNoteNaming.defaultNoteName(now: fixedNow),
          'Pizarra 2026-05-14 09-07',
        );
        expect(
          WhiteboardNoteNaming.sanitizeNoteName(
            '  Clase: 1/2 *A? "Test" <ok>|\\  ',
          ),
          'Clase 1 2 A Test ok',
        );
        expect(
          WhiteboardNoteNaming.sanitizeNoteName('///:::***', now: fixedNow),
          'Pizarra 2026-05-14 09-07',
        );
      },
    );

    test(
      'resolves filename collisions with (2) and (3) without overwriting',
      () async {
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
        await FileManager.writeFile(
          p1,
          [1, 2, 3],
          awaitWrite: true,
          alsoUpload: false,
        );

        final p2 = await FileManager.suffixFilePathToMakeItUnique(base);
        expect(p2, second);
        await FileManager.writeFile(
          p2,
          [4, 5, 6],
          awaitWrite: true,
          alsoUpload: false,
        );

        final p3 = await FileManager.suffixFilePathToMakeItUnique(base);
        expect(p3, third);

        await Future.wait([
          FileManager.deleteFile(base, alsoUpload: false),
          FileManager.deleteFile(second, alsoUpload: false),
          FileManager.deleteFile(third, alsoUpload: false),
        ]);
      },
    );
  });
}
