import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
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
import 'package:saber/data/tools/select.dart';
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

        // Capture point min distance: (0.75 / z).clamp(0.05, 7.5)
        expect(
          InfiniteAdaptiveInk.minCaptureDistanceWorld(1.0),
          closeTo(0.75, 1e-6),
        );
        expect(
          InfiniteAdaptiveInk.minCaptureDistanceWorld(10.0),
          closeTo(0.075, 1e-6),
        );
        expect(
          InfiniteAdaptiveInk.minCaptureDistanceWorld(0.10),
          closeTo(7.5, 1e-6),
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
      if (f.existsSync()) f.deleteSync();
    });

    testWidgets(
      'flushSave skips when !_isLoaded/!_dirty, clearBoard sets dirty, Export hidden, eraser & palm rejection work',
      (tester) async {
        final f = await storageFile();
        if (f.existsSync()) f.deleteSync();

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

        // Before any user edit: flushSave must NOT write file
        expect(key.currentState!.isDirty, isFalse);
        await key.currentState!.flushSave();
        expect(f.existsSync(), isFalse);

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
        final hoverPtr = TestPointer(777, PointerDeviceKind.stylus);
        await tester.sendEventToBinding(
          hoverPtr.hover(canvasCenter + const Offset(20, 0)),
        );
        await tester.sendEventToBinding(
          hoverPtr.hover(canvasCenter + const Offset(30, 0)),
        );
        await tester.pump();
        expect(key.currentState!.eraserCursorWorld, isNotNull);
        expect(
          key.currentState!.eraserWorldRadius,
          closeTo(
            stows.lastEraserSize.value / key.currentState!.camera.scale,
            1e-6,
          ),
        );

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
        expect(f.existsSync(), isTrue);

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
        expect(find.text(t.evoru.whiteboard.modeInfinite), findsOneWidget);
        expect(find.byType(LeftNavbar), findsOneWidget);

        // Toggle fullscreen ON via toolbar button
        await tester.tap(find.byTooltip(t.editor.toolbar.fullscreen));
        await tester.pumpAndSettle();

        expect(DynamicMaterialApp.isFullscreen, isTrue);
        // Top header bar hidden in fullscreen
        expect(find.text(t.evoru.whiteboard.modeInfinite), findsNothing);
        // Strokes & zoom preserved without errors
        expect(wbState.strokes, hasLength(1));
        expect(wbState.camera.scale, closeTo(1.0, 1e-6));

        // Toggle fullscreen OFF
        await tester.tap(find.byTooltip(t.editor.toolbar.fullscreen));
        await tester.pumpAndSettle();

        expect(DynamicMaterialApp.isFullscreen, isFalse);
        expect(find.text(t.evoru.whiteboard.modeInfinite), findsOneWidget);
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
          expect(
            find.byTooltip(t.evoru.whiteboard.saveAsNoteTitle),
            findsOneWidget,
          );
          expect(find.byTooltip(t.editor.menu.insertPage), findsOneWidget);
          expect(find.byTooltip(t.editor.pages), findsOneWidget);
          expect(find.byIcon(Icons.more_vert), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Infinite mode shows only infinite icons, no A4 page icons, zero overflow
          stows.evoruWhiteboardMode.value = 'infinite';
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.byTooltip(t.editor.menu.insertPage), findsNothing);
          expect(find.byTooltip(t.editor.pages), findsNothing);
          expect(
            find.byTooltip(t.evoru.whiteboard.resetCenterTooltip),
            findsOneWidget,
          );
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
        await tester.runAsync(() async {
          for (int i = 0; i < 40 && !(key2.currentState?.isLoaded ?? false); i++) {
            await Future<void>.delayed(const Duration(milliseconds: 50));
          }
        });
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
          expect(find.text(t.evoru.editor.showToolbarLabel), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Restore toolbar via floating pill
          await tester.tap(find.text(t.evoru.editor.showToolbarLabel));
          await tester.pumpAndSettle();

          expect(key.currentState!.isToolbarCollapsed, isFalse);
          expect(find.text(t.evoru.editor.showToolbarLabel), findsNothing);
          expect(tester.takeException(), isNull);
        }
        await tester.binding.setSurfaceSize(null);
        await tester.pump(const Duration(seconds: 3));
      },
    );

    test(
      'Curved/zig-zag stroke smoothness after safeOptimiseStrokePoints & highQualityPath LOD pick across 0.10, 1.0, 4.0 zoom (adaptive ink ON and OFF)',
      () {
        for (final adaptiveInk in [true, false]) {
          for (final zoom in [0.10, 1.0, 4.0]) {
            final worldSize = InfiniteAdaptiveInk.resolveWorldStrokeSize(
              chosenSize: 4.5,
              zoom: zoom,
              screenConstantInk: adaptiveInk,
            );
            // Build a sine-wave curved / zig-zag stroke whose screen span is ~120px
            const screenSpan = 120.0;
            const screenAmp = 24.0;
            final worldSpan = screenSpan / zoom;
            final worldAmp = screenAmp / zoom;
            final rawPts = <Offset>[
              for (int i = 0; i <= 32; i++)
                Offset(
                  (i / 32.0) * worldSpan,
                  math.sin((i / 32.0) * math.pi * 3.0) * worldAmp,
                ),
            ];
            final stroke = _makeStroke(rawPts, size: worldSize);

            InfiniteAdaptiveInk.safeOptimiseStrokePoints(stroke, zoom: zoom);

            // Curve peaks at t = 1/6, 1/2, 5/6 must be preserved (never collapsed to straight line)
            double maxPosY = 0.0;
            double minNegY = 0.0;
            for (final p in stroke.points) {
              if (p.y > maxPosY) maxPosY = p.y;
              if (p.y < minNegY) minNegY = p.y;
            }
            expect(
              maxPosY,
              greaterThan(worldAmp * 0.90),
              reason: 'Peak lost at zoom=$zoom adaptive=$adaptiveInk',
            );
            expect(
              minNegY,
              lessThan(-worldAmp * 0.90),
              reason: 'Trough lost at zoom=$zoom adaptive=$adaptiveInk',
            );
            expect(
              stroke.points.length,
              greaterThanOrEqualTo(18),
              reason: 'Too many curve samples stripped at zoom=$zoom adaptive=$adaptiveInk',
            );

            // Because screen bbox max side is 120px (>= 40px), LOD must pick highQualityPath even at 0.10x zoom!
            expect(
              InfiniteAdaptiveInk.shouldUseHighQualityPath(stroke, zoom),
              isTrue,
              reason: 'highQualityPath not picked at zoom=$zoom adaptive=$adaptiveInk',
            );
            expect(stroke.highQualityPolygon.length, greaterThanOrEqualTo(20));

            // Tiny screen stroke (< 1.5px thick AND < 40px bbox on screen) falls back to low-quality/centerline
            if (!adaptiveInk && zoom == 0.10) {
              final tinyWorldStroke = _makeStroke(
                const [Offset.zero, Offset(40, 10), Offset(80, 0)],
                size: 4.0, // 4.0 * 0.10 = 0.4px thick, 80 * 0.10 = 8px bbox
              );
              expect(
                InfiniteAdaptiveInk.shouldUseHighQualityPath(
                  tinyWorldStroke,
                  0.10,
                ),
                isFalse,
              );
            }
          }
        }
      },
    );

    testWidgets(
      'Scribble-to-erase deletes crossed strokes (incl. across 1024 cell border) at 0.10, 1.0, 4.0 zoom without adding scribble, invalidates caches, sets dirty, and Undo restores',
      (tester) async {
        final f = await storageFile();
        if (f.existsSync()) f.deleteSync();
        stows.evoruMicroGesturesEnabled.value = true;
        stows.evoruAutoShapeOnLift.value = false;
        addTearDown(() {
          stows.evoruMicroGesturesEnabled.value = true;
          stows.evoruWhiteboardScreenConstantInk.value = true;
        });

        for (final zoom in [0.10, 1.0, 4.0]) {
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
          final state = key.currentState!;

          // Zoom camera centered around x=1024 (cell border between (0,0) and (1,0)), y=200
          if (zoom != 1.0) {
            state.setCameraForTest(
              InfiniteCamera.fromWorldCenter(
                worldCenter: const Offset(1024, 400),
                scale: zoom,
                viewportSize: const Size(800, 600),
              ),
            );
            await tester.pump();
          } else {
            state.setCameraForTest(
              InfiniteCamera.fromWorldCenter(
                worldCenter: const Offset(1024, 400),
                scale: 1.0,
                viewportSize: const Size(800, 600),
              ),
            );
            await tester.pump();
          }
          expect(state.camera.scale, closeTo(zoom, 1e-3));

          // 1) Draw a target horizontal stroke crossing the x=1024 cell border (+ a second short stroke inside cell (0,0))
          final canvasListener = find.descendant(
            of: find.byType(InfiniteWhiteboard),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Listener &&
                  w.behavior == HitTestBehavior.opaque &&
                  w.onPointerMove != null,
            ),
          );
          final canvasTopLeft = tester.getTopLeft(canvasListener);
          final screenCenter =
              canvasTopLeft +
              state.camera.worldToScreen(const Offset(1024.0, 400.0));
          final s1 = await tester.startGesture(
            screenCenter - const Offset(50, 0),
            kind: PointerDeviceKind.stylus,
          );
          for (int i = 1; i <= 10; i++) {
            await s1.moveTo(
              Offset.lerp(
                screenCenter - const Offset(50, 0),
                screenCenter + const Offset(50, 0),
                i / 10.0,
              )!,
            );
          }
          await s1.up();
          await tester.pump();

          // Second stroke completely inside cell (0,0) just left of x=1024
          final leftCenter = canvasTopLeft +
              state.camera.worldToScreen(
                Offset(1024.0 - 22.0 / zoom, 400.0),
              );
          final s2 = await tester.startGesture(
            leftCenter - const Offset(0, 18),
            kind: PointerDeviceKind.stylus,
          );
          for (int i = 1; i <= 6; i++) {
            await s2.moveTo(
              Offset.lerp(
                leftCenter - const Offset(0, 18),
                leftCenter + const Offset(0, 18),
                i / 6.0,
              )!,
            );
          }
          await s2.up();
          await tester.pump();

          expect(state.strokes, hasLength(2), reason: 'Setup strokes at zoom=$zoom');
          final cellStroke = state.strokes.last;
          final cellKey = state.spatialGrid.cellOf(cellStroke);
          expect(cellKey, (0, 0));
          // Ensure cell picture is recorded before scribble
          expect(state.pictureCache.pictureForCell((0, 0)), isNotNull);

          // 2) Draw a dense back-and-forth zig-zag scribble across both strokes
          final scribble = await tester.startGesture(
            screenCenter + const Offset(-60, -14),
            kind: PointerDeviceKind.stylus,
          );
          final zigWaypoints = <Offset>[
            screenCenter + const Offset(60, 12),
            screenCenter + const Offset(-58, -12),
            screenCenter + const Offset(58, 12),
            screenCenter + const Offset(-58, -10),
            screenCenter + const Offset(60, 14),
            screenCenter + const Offset(-55, -8),
          ];
          Offset prevPt = screenCenter + const Offset(-60, -14);
          for (final wp in zigWaypoints) {
            for (int step = 1; step <= 6; step++) {
              await scribble.moveTo(Offset.lerp(prevPt, wp, step / 6.0)!);
            }
            prevPt = wp;
          }
          await scribble.up();
          await tester.pump();

          // Both strokes erased, scribble NOT added, dirty = true
          expect(
            state.strokes,
            isEmpty,
            reason: 'Scribble failed to erase crossed strokes at zoom=$zoom',
          );
          expect(state.isDirty, isTrue);

          // Single Undo restores both erased strokes at once!
          await tester.tap(find.byTooltip(t.editor.toolbar.undo));
          await tester.pump();
          expect(state.strokes, hasLength(2), reason: 'Undo failed at zoom=$zoom');

          await tester.runAsync(() => state.clearBoard());
          await tester.pump(const Duration(seconds: 3));
        }

        // Verify respecting evoruMicroGesturesEnabled = false (scribble kept as normal stroke)
        stows.evoruMicroGesturesEnabled.value = false;
        final keyOff = GlobalKey<InfiniteWhiteboardState>();
        final znOff = ValueNotifier<double>(1.0);
        addTearDown(znOff.dispose);
        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              home: Scaffold(
                body: SizedBox(
                  width: 800,
                  height: 600,
                  child: InfiniteWhiteboard(key: keyOff, zoomNotifier: znOff),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        const c = Offset(400, 300);
        final baseG = await tester.startGesture(
          c - const Offset(40, 0),
          kind: PointerDeviceKind.stylus,
        );
        await baseG.moveTo(c + const Offset(40, 0));
        await baseG.up();
        await tester.pump();

        final zigOff = await tester.startGesture(
          c + const Offset(-50, -18),
          kind: PointerDeviceKind.stylus,
        );
        for (final wp in [
          c + const Offset(50, -10),
          c + const Offset(-50, 0),
          c + const Offset(50, 10),
          c + const Offset(-50, 18),
        ]) {
          await zigOff.moveTo(wp);
        }
        await zigOff.up();
        await tester.pump();
        expect(keyOff.currentState!.strokes, hasLength(2));
        stows.evoruMicroGesturesEnabled.value = true;
        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets(
      'Finger PointerDeviceKind.touch activates tap+drag lasso and drags active selection when no stylus is down, while touch stays ignored during active stylus drawing',
      (tester) async {
        final f = await storageFile();
        if (f.existsSync()) f.deleteSync();
        stows.editorFingerDrawing.value = false;
        stows.evoruFingerTapDragLassoEnabled.value = true;
        Select.currentSelect.unselect();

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
        final state = key.currentState!;
        const center = Offset(400, 300);

        // 1) Draw a stroke with stylus while touch palm lands mid-stroke (palm ignored)
        final stylus = await tester.startGesture(
          center - const Offset(30, 0),
          kind: PointerDeviceKind.stylus,
        );
        await stylus.moveTo(center);
        final palm = await tester.startGesture(
          center + const Offset(120, 80),
          kind: PointerDeviceKind.touch,
        );
        await palm.moveBy(const Offset(-50, -30));
        await palm.up();
        await stylus.moveTo(center + const Offset(30, 0));
        await stylus.up();
        await tester.pump();

        expect(state.strokes, hasLength(1));
        final origFirstX = state.strokes.first.points.first.x;
        final origFirstY = state.strokes.first.points.first.y;

        // Wait past 400ms stylus cooldown (wall-clock used by detector)
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 450)),
        );

        // 2) 1-finger Tap + Drag temporary lasso around the stroke!
        final lassoStart = center + const Offset(-60, -45);
        final tap1 = await tester.startGesture(
          lassoStart,
          kind: PointerDeviceKind.touch,
        );
        await tap1.up();
        await tester.pump();

        final tap2Drag = await tester.startGesture(
          lassoStart + const Offset(4, 4),
          kind: PointerDeviceKind.touch,
        );
        for (final pt in [
          center + const Offset(65, -45),
          center + const Offset(65, 45),
          center + const Offset(-60, 45),
          lassoStart,
        ]) {
          await tap2Drag.moveTo(pt);
        }
        await tap2Drag.up();
        await tester.pump();

        expect(Select.currentSelect.doneSelecting, isTrue);
        expect(Select.currentSelect.selectResult.strokes, hasLength(1));

        // 3) Drag the active selection with 1 finger (PointerDeviceKind.touch) — moves stroke instead of panning camera!
        final camOffsetBeforeDrag = state.camera.offset;
        final moveFinger = await tester.startGesture(
          center,
          kind: PointerDeviceKind.touch,
        );
        await moveFinger.moveBy(const Offset(50, 35));
        await moveFinger.moveBy(const Offset(50, 25)); // total +100, +60 screen == world at 1.0x
        await moveFinger.up();
        await tester.pump();

        expect(state.camera.offset, camOffsetBeforeDrag);
        expect(
          state.strokes.first.points.first.x,
          closeTo(origFirstX + 100.0, 1e-3),
        );
        expect(
          state.strokes.first.points.first.y,
          closeTo(origFirstY + 60.0, 1e-3),
        );

        // 4) Also verify selecting Lasso tool in toolbar and dragging selection with finger works directly
        await tester.tap(find.byIcon(CupertinoIcons.lasso));
        await tester.pump();
        final newCenter = center + const Offset(100, 60);
        final fingerDragInSelectTool = await tester.startGesture(
          newCenter,
          kind: PointerDeviceKind.touch,
        );
        await fingerDragInSelectTool.moveBy(const Offset(-40, -20));
        await fingerDragInSelectTool.up();
        await tester.pump();

        expect(
          state.strokes.first.points.first.x,
          closeTo(origFirstX + 60.0, 1e-3),
        );
        expect(
          state.strokes.first.points.first.y,
          closeTo(origFirstY + 40.0, 1e-3),
        );

        // 5) Touching outside active selection pans normally when back on Pen tool
        await tester.tap(find.byTooltip(Pen.currentPen.name));
        await tester.pump();
        final panFinger = await tester.startGesture(
          const Offset(100, 100),
          kind: PointerDeviceKind.touch,
        );
        await panFinger.moveBy(const Offset(30, 20));
        await panFinger.up();
        await tester.pump();
        expect(
          state.camera.offset,
          camOffsetBeforeDrag + const Offset(30, 20),
        );

        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets(
      'Auto-disable eraser after use collapses the eraser options bar automatically',
      (tester) async {
        final f = await storageFile();
        if (f.existsSync()) f.deleteSync();
        final prevDisable = stows.disableEraserAfterUse.value;
        stows.disableEraserAfterUse.value = true;
        addTearDown(() => stows.disableEraserAfterUse.value = prevDisable);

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

        // Tap eraser -> tool becomes Eraser and eraser options bar (Stroke/Precise) opens
        await tester.tap(find.byTooltip(t.editor.toolbar.toggleEraser));
        await tester.pumpAndSettle();
        expect(key.currentState!.currentTool, isA<Eraser>());
        expect(find.text(t.evoru.editor.eraserPrecise), findsOneWidget);

        // Perform an eraser stroke and lift -> tool reverts to Pen and eraser options bar collapses
        final center = tester.getCenter(find.byType(InfiniteWhiteboard));
        final g = await tester.startGesture(
          center,
          kind: PointerDeviceKind.stylus,
        );
        await g.moveBy(const Offset(40, 0));
        await g.up();
        await tester.pumpAndSettle();

        expect(key.currentState!.currentTool, isNot(isA<Eraser>()));
        expect(find.text(t.evoru.editor.eraserPrecise), findsNothing);

        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets(
      'Repeated pinch/scribble/finger gestures and canceled pointers never lock gesture state without tool switching',
      (tester) async {
        final f = await storageFile();
        if (f.existsSync()) f.deleteSync();
        stows.editorFingerDrawing.value = false;
        stows.evoruFingerTapDragLassoEnabled.value = true;
        stows.evoruMicroGesturesEnabled.value = true;
        stows.evoruAutoShapeOnLift.value = false;
        Select.currentSelect.unselect();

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
        final state = key.currentState!;
        const center = Offset(400, 300);

        // 1) Repeated 2-finger pinch gestures + canceled pointer mid-pinch
        for (int round = 0; round < 3; round++) {
          final p1 = await tester.startGesture(
            center - const Offset(60, 0),
            kind: PointerDeviceKind.touch,
          );
          final p2 = await tester.startGesture(
            center + const Offset(60, 0),
            kind: PointerDeviceKind.touch,
          );
          await p1.moveBy(const Offset(-20, 0));
          await p2.moveBy(const Offset(20, 0));
          if (round == 1) {
            await p1.cancel();
            await p2.cancel();
          } else {
            await p1.up();
            await p2.up();
          }
          await tester.pump();
        }

        // 2) Canceled stylus stroke mid-draw must NOT leave stylus lock or stroke stuck
        final canceledStylus = await tester.startGesture(
          center,
          kind: PointerDeviceKind.stylus,
        );
        await canceledStylus.moveBy(const Offset(50, 0));
        await canceledStylus.cancel();
        await tester.pump();
        expect(state.strokes, isEmpty);

        // 3) Draw a stroke and scribble-erase it (no tool switch!)
        final s1 = await tester.startGesture(
          center - const Offset(40, 0),
          kind: PointerDeviceKind.stylus,
        );
        for (int i = 1; i <= 8; i++) {
          await s1.moveTo(
            Offset.lerp(
              center - const Offset(40, 0),
              center + const Offset(40, 0),
              i / 8.0,
            )!,
          );
        }
        await s1.up();
        await tester.pump();
        expect(state.strokes, hasLength(1));

        final zig = await tester.startGesture(
          center + const Offset(-55, -14),
          kind: PointerDeviceKind.stylus,
        );
        Offset prev = center + const Offset(-55, -14);
        for (final wp in [
          center + const Offset(55, 10),
          center + const Offset(-55, -10),
          center + const Offset(55, 12),
          center + const Offset(-55, -8),
          center + const Offset(55, 14),
        ]) {
          for (int step = 1; step <= 5; step++) {
            await zig.moveTo(Offset.lerp(prev, wp, step / 5.0)!);
          }
          prev = wp;
        }
        await zig.up();
        await tester.pump();
        expect(state.strokes, isEmpty);

        // 4) Draw another stroke, wait past stylus cooldown, then 1-finger tap+drag lasso MUST STILL WORK without ever switching to Lasso tool!
        final s2 = await tester.startGesture(
          center - const Offset(30, 0),
          kind: PointerDeviceKind.stylus,
        );
        await s2.moveTo(center + const Offset(30, 0));
        await s2.up();
        await tester.pump();
        expect(state.strokes, hasLength(1));

        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 450)),
        );

        final lassoOrigin = center + const Offset(-55, -40);
        final tap1 = await tester.startGesture(
          lassoOrigin,
          kind: PointerDeviceKind.touch,
        );
        await tap1.up();
        await tester.pump();

        final tap2 = await tester.startGesture(
          lassoOrigin + const Offset(3, 3),
          kind: PointerDeviceKind.touch,
        );
        for (final pt in [
          center + const Offset(55, -40),
          center + const Offset(55, 40),
          center + const Offset(-55, 40),
          lassoOrigin,
        ]) {
          await tap2.moveTo(pt);
        }
        await tap2.up();
        await tester.pump();

        expect(
          Select.currentSelect.doneSelecting,
          isTrue,
          reason: 'Finger tap+drag lasso must still work after pinches, cancels, and scribble-erase without tool switching',
        );
        expect(Select.currentSelect.selectResult.strokes, hasLength(1));

        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets(
      'Lasso at 0.10, 1.0, 2.59, and 10.0 zoom selects strokes inside loop in world space and clears cleanly when empty',
      (tester) async {
        final f = await storageFile();
        if (f.existsSync()) f.deleteSync();
        stows.editorFingerDrawing.value = false;
        stows.evoruMicroGesturesEnabled.value = false;
        stows.evoruAutoShapeOnLift.value = false;
        addTearDown(() {
          stows.evoruMicroGesturesEnabled.value = true;
          Select.currentSelect.unselect();
        });

        for (final zoom in [0.10, 1.0, 2.59, 10.0]) {
          Select.currentSelect.unselect();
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
          final state = key.currentState!;
          const center = Offset(400, 300);

          // Set exact zoom via camera helper
          if (zoom != 1.0) {
            state.setCameraForTest(
              state.camera.zoomAtFocalPoint(
                nextScale: zoom,
                focalScreen: center,
              ),
            );
            await tester.pump();
          }
          expect(state.camera.scale, closeTo(zoom, 1e-2));

          // Draw one stroke centered on screen
          final draw = await tester.startGesture(
            center - const Offset(30, 0),
            kind: PointerDeviceKind.stylus,
          );
          await draw.moveTo(center + const Offset(30, 0));
          await draw.up();
          await tester.pump();
          expect(state.strokes, hasLength(1));

          // Switch to Lasso tool
          await tester.tap(find.byIcon(CupertinoIcons.lasso));
          await tester.pump();
          expect(state.currentTool, isA<Select>());
          final select = state.currentTool as Select;

          // 1) Draw lasso around the stroke -> MUST select it in world space
          final lasso = await tester.startGesture(
            center + const Offset(-55, -40),
            kind: PointerDeviceKind.touch,
          );
          for (final pt in [
            center + const Offset(55, -40),
            center + const Offset(55, 40),
            center + const Offset(-55, 40),
            center + const Offset(-55, -40),
          ]) {
            await lasso.moveTo(pt);
          }
          await lasso.up();
          await tester.pump();

          expect(
            select.doneSelecting,
            isTrue,
            reason: 'Lasso failed to select at zoom=$zoom',
          );
          expect(
            select.selectResult.strokes,
            hasLength(1),
            reason: 'Expected 1 stroke selected at zoom=$zoom',
          );

          // 2) Draw lasso over empty space (far from stroke) -> MUST clear completely (never stuck holding nothing)
          const emptyCenter = Offset(160, 140);
          final emptyLasso = await tester.startGesture(
            emptyCenter + const Offset(-30, -25),
            kind: PointerDeviceKind.touch,
          );
          for (final pt in [
            emptyCenter + const Offset(30, -25),
            emptyCenter + const Offset(30, 25),
            emptyCenter + const Offset(-30, 25),
            emptyCenter + const Offset(-30, -25),
          ]) {
            await emptyLasso.moveTo(pt);
          }
          await emptyLasso.up();
          await tester.pump();

          expect(
            select.doneSelecting,
            isFalse,
            reason: 'Empty lasso stayed stuck at zoom=$zoom',
          );
          expect(
            select.selectResult.strokes,
            isEmpty,
            reason: 'Empty lasso falsely grabbed stroke at zoom=$zoom',
          );
          expect(
            select.selectResult.pageIndex,
            -1,
            reason: 'Empty lasso pageIndex not reset at zoom=$zoom',
          );
          expect(
            select.selectResult.path.getBounds(),
            Rect.zero,
            reason: 'Empty lasso path not cleared at zoom=$zoom',
          );

          await tester.runAsync(() => state.clearBoard());
          await tester.pump(const Duration(seconds: 3));
        }
      },
    );

    testWidgets(
      'Palm rejection: touch during stylus down/hover/cooldown stays ignored after stylus lifts, large palm contact & pointer-count switches never jump camera, post-cooldown touch pans',
      (tester) async {
        final f = await storageFile();
        if (f.existsSync()) f.deleteSync();
        stows.editorFingerDrawing.value = false;
        stows.evoruMicroGesturesEnabled.value = false;
        stows.evoruAutoShapeOnLift.value = false;
        addTearDown(() {
          stows.evoruMicroGesturesEnabled.value = true;
        });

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
        final state = key.currentState!;
        final camStart = state.camera;
        const center = Offset(400, 300);

        // 1) Palm lands WHILE stylus is down, stays down AFTER stylus lifts -> 0 camera displacement
        final stylus = await tester.startGesture(
          center,
          kind: PointerDeviceKind.stylus,
        );
        await stylus.moveBy(const Offset(40, 0));
        final restingPalm = await tester.startGesture(
          const Offset(200, 400),
          kind: PointerDeviceKind.touch,
        );
        expect(state.ignoredTouchCount, 1);
        await stylus.up();
        await tester.pump();
        // Resting palm drags after stylus lifts -> MUST remain ignored!
        await restingPalm.moveBy(const Offset(120, -90));
        await restingPalm.moveBy(const Offset(80, -40));
        await restingPalm.up();
        await tester.pump();
        expect(state.camera.offset, camStart.offset);
        expect(state.camera.scale, camStart.scale);
        expect(state.ignoredTouchCount, 0);

        // 2) Post-stylus-up touch respects PalmRejection.hardCooldownMs (0ms = instant pan)
        final cooldownPalm = await tester.startGesture(
          const Offset(250, 350),
          kind: PointerDeviceKind.touch,
        );
        await cooldownPalm.moveBy(const Offset(90, 60));
        await cooldownPalm.up();
        await tester.pump();
        if (InfiniteWhiteboardState.palmRejectionCooldownMs > 0) {
          expect(state.camera.offset, camStart.offset);
        } else {
          expect(state.camera.offset, camStart.offset + const Offset(90, 60));
        }
        final camAfterCooldown = state.camera;

        // 3) Wait past 450ms cooldown, then stylus hover -> touch during hover must be ignored
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)),
        );
        final hoverPtr = TestPointer(778, PointerDeviceKind.stylus);
        await tester.sendEventToBinding(hoverPtr.hover(center));
        await tester.sendEventToBinding(
          hoverPtr.hover(center + const Offset(15, 0)),
        );
        await tester.pump();

        final hoverPalm = await tester.startGesture(
          const Offset(180, 420),
          kind: PointerDeviceKind.touch,
        );
        await hoverPalm.moveBy(const Offset(100, -50));
        await hoverPalm.up();
        await tester.pump();
        if (InfiniteWhiteboardState.palmRejectionCooldownMs > 0) {
          expect(state.camera.offset, camAfterCooldown.offset);
        } else {
          expect(
            state.camera.offset,
            camAfterCooldown.offset + const Offset(100, -50),
          );
        }

        // 4) Wait past cooldown -> large palm contact (radiusMajor >= 55 / size >= 0.5) rejected
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)),
        );
        expect(
          InfiniteWhiteboardState.isLikelyPalmContact(
            const PointerDownEvent(
              pointer: 901,
              kind: PointerDeviceKind.touch,
              position: Offset(300, 300),
              radiusMajor: 58.0,
            ),
          ),
          isTrue,
        );
        expect(
          InfiniteWhiteboardState.isLikelyPalmContact(
            const PointerDownEvent(
              pointer: 902,
              kind: PointerDeviceKind.touch,
              position: Offset(300, 300),
              size: 0.52,
            ),
          ),
          isTrue,
        );
        // Normal fingertip is NOT blocked
        expect(
          InfiniteWhiteboardState.isLikelyPalmContact(
            const PointerDownEvent(
              pointer: 903,
              kind: PointerDeviceKind.touch,
              position: Offset(300, 300),
              size: 0.08,
              radiusMajor: 10.0,
            ),
          ),
          isFalse,
        );

        // 5) Pointer-count transitions (1 -> 2 -> 3rd palm -> 2 -> 1 -> 0) never jump camera
        final f1 = await tester.startGesture(
          const Offset(300, 300),
          kind: PointerDeviceKind.touch,
        );
        final f2 = await tester.startGesture(
          const Offset(500, 300),
          kind: PointerDeviceKind.touch,
        );
        final f3Palm = await tester.startGesture(
          const Offset(100, 500),
          kind: PointerDeviceKind.touch,
        );
        expect(state.ignoredTouchCount, 1);
        await f3Palm.moveBy(const Offset(150, -150));
        await f3Palm.up();
        await f2.up();
        // Remaining f1 moving after 2->1 transition must not jump camera
        final camAfter2to1 = state.camera;
        await f1.moveBy(const Offset(80, 60));
        await f1.up();
        await tester.pump();
        expect(state.camera.offset, camAfter2to1.offset);

        // 6) Normal 1-finger touch after cooldown still pans cleanly, while absurd >220px single-frame jump is ignored
        final camBeforePan = state.camera;
        final pan = await tester.startGesture(
          const Offset(300, 300),
          kind: PointerDeviceKind.touch,
        );
        await pan.moveBy(const Offset(45, -30));
        await pan.moveBy(const Offset(350, 0)); // absurd single-frame jump -> ignored
        await pan.up();
        await tester.pump();
        expect(state.camera.offset, camBeforePan.offset + const Offset(45, -30));

        await tester.pump(const Duration(seconds: 3));
      },
    );

    test(
      'Stroke feel parity: pressure normalization, adaptive customTaper, screen-space minDist, and live->dry path parity at 0.10, 1.0, 2.59, 4.0 zoom',
      () {
        // 1) Pressure normalization matches A4 CanvasGestureDetector._inverseLerp
        expect(
          InfiniteAdaptiveInk.normalizeStylusPressure(
            const PointerMoveEvent(
              kind: PointerDeviceKind.stylus,
              pressure: 0.75,
              pressureMin: 0.25,
              pressureMax: 1.25,
            ),
          ),
          closeTo(0.5, 1e-6),
        );
        expect(
          InfiniteAdaptiveInk.normalizeStylusPressure(
            const PointerMoveEvent(
              kind: PointerDeviceKind.stylus,
              pressure: 1.0,
              pressureMin: 1.0,
              pressureMax: 1.0,
            ),
          ),
          isNull,
        );
        expect(
          InfiniteAdaptiveInk.normalizeStylusPressure(
            const PointerMoveEvent(
              kind: PointerDeviceKind.touch,
              pressure: 0.8,
              pressureMin: 0.0,
              pressureMax: 1.0,
            ),
          ),
          isNull,
        );

        // 2) Adaptive stroke options (size + customTaper) & screen-space minDist & live->dry parity across zooms
        for (final zoom in [0.10, 1.0, 2.59, 4.0]) {
          expect(
            InfiniteAdaptiveInk.minCaptureDistanceWorld(zoom),
            closeTo((0.75 / zoom).clamp(0.05, 7.5), 1e-6),
          );

          final stroke = Stroke(
            color: Colors.black,
            pressureEnabled: true,
            options: StrokeOptions(
              size: 5.0,
              thinning: 0.45,
              smoothing: 0.10,
              streamline: 0.05,
              isComplete: true,
              start: StrokeEndOptions.start(taperEnabled: true, customTaper: 10.0),
              end: StrokeEndOptions.end(taperEnabled: true, customTaper: 10.0),
            ),
            pageIndex: 0,
            page: InfiniteWhiteboardDocument.virtualPage,
            toolId: ToolId.fountainPen,
          )..isActivelyDrawing = true;

          InfiniteAdaptiveInk.applyAdaptiveStrokeOptions(
            stroke,
            chosenSize: 5.0,
            zoom: zoom,
            screenConstantInk: true,
          );
          expect(stroke.options.size, closeTo(5.0 / zoom, 1e-5));
          expect(stroke.options.start.customTaper, closeTo(10.0 / zoom, 1e-5));
          expect(stroke.options.end.customTaper, closeTo(10.0 / zoom, 1e-5));

          // Add 20 points spanning 100 screen px with varying stylus pressure
          for (int i = 0; i < 20; i++) {
            final t = i / 19.0;
            stroke.addPoint(
              Offset((t * 100.0) / zoom, (math.sin(t * math.pi) * 20.0) / zoom),
              0.25 + 0.55 * t,
            );
          }

          // Live polygon vs dry polygon must have zero jump/snap on lift
          final liveBounds = stroke.highQualityPath.getBounds();
          stroke.isActivelyDrawing = false;
          stroke.markPolygonNeedsUpdating();
          final dryBounds = stroke.highQualityPath.getBounds();
          expect(dryBounds.left, closeTo(liveBounds.left, 1e-4));
          expect(dryBounds.top, closeTo(liveBounds.top, 1e-4));
          expect(dryBounds.right, closeTo(liveBounds.right, 1e-4));
          expect(dryBounds.bottom, closeTo(liveBounds.bottom, 1e-4));
        }
      },
    );

    testWidgets(
      'Lasso with non-zero camera offset (-420, 180), non-zero widget origin, and zoom 0.10/1.0/2.59/10.0 selects across cell borders, drags by exact world delta, and clears on empty & cancel',
      (tester) async {
        final f = await storageFile();
        if (f.existsSync()) f.deleteSync();
        stows.editorFingerDrawing.value = false;
        stows.evoruMicroGesturesEnabled.value = false;
        stows.evoruAutoShapeOnLift.value = false;
        addTearDown(() {
          stows.evoruMicroGesturesEnabled.value = true;
          Select.currentSelect.unselect();
        });

        for (final zoom in [0.10, 1.0, 2.59, 10.0]) {
          Select.currentSelect.unselect();
          final key = GlobalKey<InfiniteWhiteboardState>();
          final zoomNotifier = ValueNotifier<double>(1.0);
          addTearDown(zoomNotifier.dispose);

          // Non-zero widget origin (simulating LeftNavbar 72px + TopBar 48px)
          await tester.pumpWidget(
            TranslationProvider(
              child: MaterialApp(
                home: Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.only(left: 72, top: 48),
                    child: SizedBox(
                      width: 728,
                      height: 552,
                      child: InfiniteWhiteboard(
                        key: key,
                        zoomNotifier: zoomNotifier,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final state = key.currentState!;

          // Position camera with non-trivial offset & scale so cell border x=1024 is visible
          final cam = zoom == 2.59
              ? const InfiniteCamera(offset: Offset(-420, 180), scale: 2.59)
              : InfiniteCamera.fromWorldCenter(
                  worldCenter: const Offset(1024, 150),
                  scale: zoom,
                  viewportSize: const Size(728, 500),
                );
          state.setCameraForTest(cam);
          await tester.pump();

          final listenerFinder = find.descendant(
            of: find.byType(InfiniteWhiteboard),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Listener &&
                  w.behavior == HitTestBehavior.opaque &&
                  w.onPointerMove != null,
            ),
          );
          final canvasTopLeft = tester.getTopLeft(listenerFinder);
          // Choose a target world point visible inside the canvas
          final targetWorld = zoom == 2.59
              ? state.camera.screenToWorld(const Offset(360, 240))
              : const Offset(1024, 150); // right on 1024 cell border!
          final targetLocal = state.camera.worldToScreen(targetWorld);
          final targetGlobal = canvasTopLeft + targetLocal;

          // Draw a stroke crossing targetWorld (at non-2.59 zooms this spans cell (0,0)->(1,0) overflow!)
          final draw = await tester.startGesture(
            targetGlobal - const Offset(35, 0),
            kind: PointerDeviceKind.stylus,
          );
          await draw.moveTo(targetGlobal + const Offset(35, 0));
          await draw.up();
          await tester.pump();
          expect(state.strokes, hasLength(1));
          final origStartWorld = Offset(
            state.strokes.first.points.first.x,
            state.strokes.first.points.first.y,
          );

          // Switch to Lasso tool
          await tester.tap(find.byIcon(CupertinoIcons.lasso));
          await tester.pump();
          final select = state.currentTool as Select;

          // 1) Lasso around stroke in screen coords -> must select it accurately
          final lasso = await tester.startGesture(
            targetGlobal + const Offset(-55, -40),
            kind: PointerDeviceKind.touch,
          );
          for (final pt in [
            targetGlobal + const Offset(55, -40),
            targetGlobal + const Offset(55, 40),
            targetGlobal + const Offset(-55, 40),
            targetGlobal + const Offset(-55, -40),
          ]) {
            await lasso.moveTo(pt);
          }
          await lasso.up();
          await tester.pump();

          expect(select.doneSelecting, isTrue, reason: 'zoom=$zoom');
          expect(select.selectResult.strokes, hasLength(1), reason: 'zoom=$zoom');

          // 2) Drag selection with 1 finger by (60, -40) screen px -> exact world delta (60/zoom, -40/zoom)
          const screenDrag = Offset(60, -40);
          final drag = await tester.startGesture(
            targetGlobal,
            kind: PointerDeviceKind.touch,
          );
          await drag.moveBy(screenDrag);
          await drag.up();
          await tester.pump();

          expect(
            state.strokes.first.points.first.x,
            closeTo(origStartWorld.dx + screenDrag.dx / zoom, 1e-2),
            reason: 'World drag X mismatch at zoom=$zoom',
          );
          expect(
            state.strokes.first.points.first.y,
            closeTo(origStartWorld.dy + screenDrag.dy / zoom, 1e-2),
            reason: 'World drag Y mismatch at zoom=$zoom',
          );

          // 3) Lasso canceled mid-drag (onPointerCancel) -> clears cleanly
          final emptyBase = canvasTopLeft + const Offset(110, 110);
          final canceledLasso = await tester.startGesture(
            emptyBase,
            kind: PointerDeviceKind.touch,
          );
          await canceledLasso.moveBy(const Offset(40, 0));
          await canceledLasso.cancel();
          await tester.pump();
          expect(select.doneSelecting, isFalse, reason: 'Cancel stuck at zoom=$zoom');
          expect(select.selectResult.pageIndex, -1, reason: 'Cancel pageIndex at zoom=$zoom');

          // 4) Closed lasso around empty space -> clears immediately
          final emptyLasso = await tester.startGesture(
            emptyBase,
            kind: PointerDeviceKind.touch,
          );
          for (final pt in [
            emptyBase + const Offset(45, 0),
            emptyBase + const Offset(45, 40),
            emptyBase + const Offset(0, 40),
            emptyBase,
          ]) {
            await emptyLasso.moveTo(pt);
          }
          await emptyLasso.up();
          await tester.pump();
          expect(select.doneSelecting, isFalse, reason: 'Empty stuck at zoom=$zoom');
          expect(select.selectResult.strokes, isEmpty);
          expect(select.selectResult.pageIndex, -1);

          await tester.runAsync(() => state.clearBoard());
          await tester.pump(const Duration(seconds: 3));
        }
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

  group('#3 InfiniteWhiteboard selected table stays visible when starting next stroke', () {
    testWidgets(
      'clearing selected table on pointer down repaints dry layer so table never vanishes mid-stroke',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final ctrl = EditableShapesController();
        final v = EditableLine(
          id: 'wb_v',
          start: const Offset(200, 100),
          end: const Offset(200, 300),
          color: Colors.black,
          strokeWidth: 4,
        )..linkId = 'table_wb';
        final h = EditableLine(
          id: 'wb_h',
          start: const Offset(100, 200),
          end: const Offset(300, 200),
          color: Colors.black,
          strokeWidth: 4,
        )..linkId = 'table_wb';
        ctrl.addShape(v);
        ctrl.addShape(h);
        // Select the table (as if user tapped it).
        expect(
          ctrl.onPointerDown(
            const Offset(200, 200),
            1.0,
            PointerDeviceKind.touch,
          ),
          isTrue,
        );
        ctrl.onPointerUp();
        expect(ctrl.selectedShape, isNotNull);

        // Starting a new stroke elsewhere clears selection inside onPointerDown.
        final hadSelected = ctrl.selectedShape != null;
        final hit = ctrl.onPointerDown(
          const Offset(500, 500),
          1.0,
          PointerDeviceKind.stylus,
          drawingTool: true,
        );
        expect(hit, isFalse);
        expect(hadSelected, isTrue);
        expect(ctrl.selectedShape, isNull);

        // Verify dry painter now includes both table lines (does not skip them).
        final grid = InfiniteSpatialGrid();
        final cache = InfiniteCellPictureCache();
        final dryPainter = InfiniteWhiteboardDryPainter(
          getCamera: () => const InfiniteCamera(),
          grid: grid,
          pictureCache: cache,
          editableShapesController: ctrl,
          isDark: false,
          primaryColor: Colors.blue,
        );
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        canvas.drawRect(
          const Rect.fromLTWH(0, 0, 400, 400),
          Paint()..color = Colors.white,
        );
        dryPainter.paint(canvas, const Size(400, 400));
        final pic = recorder.endRecording();
        final img = await pic.toImage(400, 400);
        final bytes = (await img.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        img.dispose();
        pic.dispose();
        cache.dispose();

        // Pixel at table intersection (200, 200) must be black (drawn by dry layer).
        const idx = (200 * 400 + 200) * 4;
        expect(bytes.getUint8(idx), lessThan(40));
        ctrl.dispose();
      },
    );
  });
}
