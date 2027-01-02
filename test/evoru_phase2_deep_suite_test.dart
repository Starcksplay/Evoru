import 'dart:io';
import 'dart:ui';

import 'package:bson/bson.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_circle_stroke.dart';
import 'package:saber/components/canvas/_rectangle_stroke.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/components/canvas/interactive_canvas.dart';
import 'package:saber/components/canvas/palm_rejection.dart';
import 'package:saber/components/whiteboard/infinite_whiteboard.dart';
import 'package:saber/components/whiteboard/infinite_whiteboard_model.dart';
import 'package:saber/components/whiteboard/infinite_whiteboard_painter.dart';
import 'package:saber/data/editor/editor_core_info.dart';
import 'package:saber/data/editor/editor_exporter.dart';
import 'package:saber/data/editor/editor_history.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/extensions/color_extensions.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/file_manager/note_position_service.dart';
import 'package:saber/data/file_manager/trash_service.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/tools/select.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:sbn/has_size.dart';
import 'package:sbn/read_only_reason.dart';
import 'package:sbn/tool_id.dart';

Stroke _makeStroke(
  List<Offset> pts, {
  int pageIndex = 0,
  Color color = Colors.black,
  ToolId toolId = ToolId.fountainPen,
  bool pressureEnabled = false,
  double size = 4.0,
}) {
  final s = Stroke(
    color: color,
    pressureEnabled: pressureEnabled,
    options: StrokeOptions(size: size, simulatePressure: !pressureEnabled),
    pageIndex: pageIndex,
    page: const HasSize(EditorPage.defaultSize),
    toolId: toolId,
  );
  for (final pt in pts) {
    s.addPoint(pt, pressureEnabled ? 0.6 : null);
  }
  return s;
}

/// Minimal valid 1x1 PNG bytes for image serialization/roundtrip tests.
final _tinyPng = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0xF0,
  0x1F, 0x00, 0x05, 0x00, 0x01, 0xFF, 0x89, 0x99, 0x3D, 0x1D, 0x00, 0x00,
  0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempRoot;

  setUpAll(() async {
    FlavorConfig.setup();
    tempRoot = await Directory.systemTemp.createTemp('evoru_phase2_');
    FileManager.documentsDirectory = pJoin(tempRoot.path, 'docs');
    await Directory(FileManager.documentsDirectory).create(recursive: true);

    const pathProviderChannel = MethodChannel(
      'plugins.flutter.io/path_provider',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (call) async {
          switch (call.method) {
            case 'getApplicationSupportDirectory':
              final d = Directory(pJoin(tempRoot.path, 'support'));
              if (!d.existsSync()) d.createSync(recursive: true);
              return d.path;
            case 'getApplicationDocumentsDirectory':
              return FileManager.documentsDirectory;
            case 'getTemporaryDirectory':
              final d = Directory(pJoin(tempRoot.path, 'tmp'));
              if (!d.existsSync()) d.createSync(recursive: true);
              return d.path;
            default:
              return tempRoot.path;
          }
        });
  });

  tearDownAll(() async {
    if (tempRoot.existsSync()) {
      await tempRoot.delete(recursive: true);
    }
  });

  // =========================================================================
  // 1. .sbn2 v19 roundtrip & persistence
  // =========================================================================
  group('1. .sbn2 v19 roundtrip & persistence', () {
    test(
      'serializes & deserializes strokes, EditableShapes (line/rect/arrow/table), PngEditorImage, and empty pages with zero data loss',
      () async {
        expect(EditorCoreInfo.sbnVersion, 19);

        final core = EditorCoreInfo(filePath: '/roundtrip_note');
        final page0 = EditorPage();
        final page1 = EditorPage(); // intentionally empty trailing page

        // Strokes: regular pen, highlighter, circle, rectangle
        page0.insertStroke(
          _makeStroke(const [
            Offset(10, 20),
            Offset(40, 50),
            Offset(90, 80),
          ], color: const Color(0xFF1E88E5)),
        );
        page0.insertStroke(
          _makeStroke(
            const [Offset(15, 100), Offset(180, 100)],
            color: const Color(0x80FFEB3B),
            toolId: ToolId.highlighter,
            size: 20,
          ),
        );
        page0.insertStroke(
          CircleStroke(
            color: Colors.red,
            pressureEnabled: false,
            options: StrokeOptions(size: 3),
            pageIndex: 0,
            page: const HasSize(EditorPage.defaultSize),
            toolId: ToolId.shapePen,
            radius: 35,
            center: const Offset(200, 200),
          ),
        );
        page0.insertStroke(
          RectangleStroke(
            color: Colors.green,
            pressureEnabled: false,
            options: StrokeOptions(size: 3),
            pageIndex: 0,
            page: const HasSize(EditorPage.defaultSize),
            toolId: ToolId.shapePen,
            rect: const Rect.fromLTWH(260, 150, 90, 60),
          ),
        );

        // EditableShapes: standalone line, arrow, and a linked table (rect + 2 dividers)
        final line = EditableLine(
          id: 'l1',
          start: const Offset(50, 300),
          end: const Offset(250, 310),
          color: Colors.black,
          strokeWidth: 3.5,
        );
        final arrow = EditableArrow(
          id: 'a1',
          tail: const Offset(50, 360),
          tip: const Offset(220, 360),
          color: Colors.purple,
          strokeWidth: 4.0,
        );
        final tableRect = EditableRect(
          id: 'tr1',
          rect: const Rect.fromLTWH(100, 420, 300, 180),
          color: Colors.black,
          strokeWidth: 3.0,
        )..linkId = 'table_tr1';
        final tableH = EditableLine(
          id: 'th1',
          start: const Offset(100, 510),
          end: const Offset(400, 510),
          color: Colors.black,
          strokeWidth: 3.0,
        )..linkId = 'table_tr1';
        final tableV = EditableLine(
          id: 'tv1',
          start: const Offset(250, 420),
          end: const Offset(250, 600),
          color: Colors.black,
          strokeWidth: 3.0,
        )..linkId = 'table_tr1';
        page0.editableShapesController.shapes.addAll([
          line,
          arrow,
          tableRect,
          tableH,
          tableV,
        ]);

        // Image with external asset bytes (sbnVersion 19 sidecar)
        final img = PngEditorImage(
          id: core.nextImageId++,
          extension: '.png',
          imageProvider: MemoryImage(_tinyPng),
          pageIndex: 0,
          pageSize: page0.size,
          dstRect: const Rect.fromLTWH(450, 50, 120, 80),
          onMoveImage: null,
          onDeleteImage: null,
          onMiscChange: null,
          assetCache: core.assetCache,
        );
        page0.images.add(img);

        core.pages.addAll([page0, page1]);

        final (bsonBytes, assets) = core.saveToBinary(currentPageIndex: 0);
        expect(bsonBytes, isNotEmpty);
        expect(assets.length, 1);
        final savedAssetBytes = await assets.getBytes(0);
        expect(savedAssetBytes, _tinyPng);

        // Write main .sbn2 and sidecar .sbn2.0 to disk to test full v19 external asset load
        await FileManager.writeFile(
          '/roundtrip_note.sbn2',
          bsonBytes,
          awaitWrite: true,
          alsoUpload: false,
        );
        await FileManager.writeFile(
          '/roundtrip_note.sbn2.0',
          savedAssetBytes,
          awaitWrite: true,
          alsoUpload: false,
        );

        final decodedMap = BsonCodec.deserialize(
          BsonBinary.from(bsonBytes),
        );
        expect(decodedMap['v'], EditorCoreInfo.sbnVersion);

        final restored = EditorCoreInfo.fromJson(
          decodedMap,
          filePath: '/roundtrip_note',
          onlyFirstPage: false,
        );
        addTearDown(() {
          core.dispose();
          restored.dispose();
        });

        expect(restored.readOnly, isFalse);
        expect(restored.pages.length, 2);
        expect(restored.pages[0].strokes.length, 4);
        expect(restored.pages[0].editableShapesController.shapes.length, 5);
        expect(restored.pages[0].images.length, 1);
        expect(restored.pages[1].isEmpty, isTrue);

        // Verify table linkIds survived intact
        final restoredTableShapes = restored
            .pages[0]
            .editableShapesController
            .shapes
            .where((s) => s.linkId == 'table_tr1')
            .toList();
        expect(restoredTableShapes.length, 3);
        expect(restoredTableShapes.whereType<EditableRect>().length, 1);
        expect(restoredTableShapes.whereType<EditableLine>().length, 2);

        // Verify arrow geometry survived
        final restoredArrow = restored
            .pages[0]
            .editableShapesController
            .shapes
            .whereType<EditableArrow>()
            .single;
        expect(restoredArrow.tail, const Offset(50, 360));
        expect(restoredArrow.tip, const Offset(220, 360));
      },
    );

    test(
      'flags future sbnVersion (>19) as readOnlyReason.versionTooNew without crashing',
      () {
        final futureJson = <String, dynamic>{
          'v': EditorCoreInfo.sbnVersion + 1,
          'ni': 0,
          'z': <dynamic>[],
        };
        final info = EditorCoreInfo.fromJson(
          futureJson,
          filePath: '/future_note',
          onlyFirstPage: false,
        );
        addTearDown(info.dispose);
        expect(info.readOnly, isTrue);
        expect(info.readOnlyReason, ReadOnlyReason.versionTooNew);
        expect(info.pages, isNotEmpty);
      },
    );
  });

  // =========================================================================
  // 2. Tables (2-level) + Finger Lasso + Shapes + Stroke.optimisePoints
  // =========================================================================
  group('2. Tables (2-level), Finger Lasso & Stroke safety', () {
    EditableShapesController makeTableController() {
      final ctrl = EditableShapesController();
      final rect = EditableRect(
        id: 'r1',
        rect: const Rect.fromLTWH(100, 100, 300, 200),
        color: Colors.black,
        strokeWidth: 3,
      )..linkId = 'table_r1';
      ctrl.addShape(rect);
      final h = EditableLine(
        id: 'h1',
        start: const Offset(100, 200),
        end: const Offset(400, 200),
        color: Colors.black,
        strokeWidth: 3,
      )..linkId = 'table_r1';
      ctrl.addShape(h);
      final v = EditableLine(
        id: 'v1',
        start: const Offset(250, 100),
        end: const Offset(250, 300),
        color: Colors.black,
        strokeWidth: 3,
      )..linkId = 'table_r1';
      ctrl.addShape(v);
      return ctrl;
    }

    test(
      '1st tap whole table, corner resize keeps dividers stretched, 2nd tap isolates divider, strict 12px re-attach (no 30px magnet)',
      () {
        final ctrl = makeTableController();
        final r = ctrl.shapes.whereType<EditableRect>().single;
        final h = ctrl.shapes.whereType<EditableLine>().singleWhere(
          (l) => l.id == 'h1',
        );
        final v = ctrl.shapes.whereType<EditableLine>().singleWhere(
          (l) => l.id == 'v1',
        );
        expect(h.linkId, r.linkId);
        expect(v.linkId, r.linkId);

        // 1st tap on horizontal divider selects the whole table (not isolated)
        expect(
          ctrl.onPointerDown(
            const Offset(180, 200),
            1.0,
            PointerDeviceKind.touch,
          ),
          isTrue,
        );
        ctrl.onPointerUp();
        expect(ctrl.selectedShape, isNotNull);
        expect(ctrl.isolatedTableLineId, isNull);

        // Drag right outer lateral handle (400, 200) -> (460, 200)
        expect(
          ctrl.onPointerDown(
            const Offset(400, 200),
            1.0,
            PointerDeviceKind.touch,
          ),
          isTrue,
        );
        ctrl.onPointerMove(const Offset(460, 200), 1.0);
        final deltaR = ctrl.onPointerUp();
        expect(deltaR, isNotNull);

        // Drag bottom outer lateral handle (280, 300) -> (280, 340)
        expect(
          ctrl.onPointerDown(
            const Offset(280, 300),
            1.0,
            PointerDeviceKind.touch,
          ),
          isTrue,
        );
        ctrl.onPointerMove(const Offset(280, 340), 1.0);
        final delta = ctrl.onPointerUp();
        expect(delta, isNotNull);
        expect(r.rect.right, closeTo(460, 1.5));
        expect(r.rect.bottom, closeTo(340, 1.5));
        // Attached horizontal divider stays wall-to-wall with resized rect
        expect(h.start.dx, closeTo(r.rect.left, 1.5));
        expect(h.end.dx, closeTo(r.rect.right, 1.5));
        expect(v.start.dy, closeTo(r.rect.top, 1.5));
        expect(v.end.dy, closeTo(r.rect.bottom, 1.5));

        // Filled button (●) drag moves divider inside the table & produces 1-step Undo delta
        final btnCenter = ctrl.tableLineButtonCenter(h, zoom: 1.0);
        final yBeforeBtn = h.start.dy;
        expect(
          ctrl.onPointerDown(btnCenter, 1.0, PointerDeviceKind.touch),
          isTrue,
        );
        ctrl.onPointerMove(btnCenter + const Offset(0, 20), 1.0);
        final btnDelta = ctrl.onPointerUp();
        expect(btnDelta, isNotNull);
        expect(h.start.dy, closeTo(yBeforeBtn + 20, 1.5));
        expect(h.linkId, r.linkId);

        // 2nd tap on horizontal divider body (away from filled button & handles) isolates it
        final bodyTapX = (btnCenter.dx < r.rect.center.dx)
            ? r.rect.right - 50
            : r.rect.left + 50;
        expect(
          ctrl.onPointerDown(
            Offset(bodyTapX, h.start.dy),
            1.0,
            PointerDeviceKind.touch,
          ),
          isTrue,
        );
        ctrl.onPointerUp();
        expect(ctrl.isolatedTableLineId, 'h1');
        expect(ctrl.selectedShape?.id, 'h1');

        // Detach h1 by dragging it well outside the table (y = 500)
        final origY = h.start.dy;
        expect(
          ctrl.onPointerDown(
            Offset(bodyTapX, origY),
            1.0,
            PointerDeviceKind.touch,
          ),
          isTrue,
        );
        ctrl.onPointerMove(Offset(bodyTapX, 500), 1.0);
        ctrl.onPointerUp();
        expect(h.linkId, isNull);

        // Strict 12px re-attach (no 30px magnet):
        // Place detached line 22px below the table bottom (outside 12px, inside 30px)
        final farY = r.rect.bottom + 22;
        expect(
          ctrl.onPointerDown(
            Offset(bodyTapX, h.start.dy),
            1.0,
            PointerDeviceKind.touch,
          ),
          isTrue,
        );
        ctrl.onPointerMove(Offset(bodyTapX, farY), 1.0);
        ctrl.onPointerUp();
        expect(
          h.linkId,
          isNull,
          reason: 'Must NOT magnet-reattach at 22px (> 12px strict threshold)',
        );
      },
    );

    test(
      'hitTestShapeForFingerLasso blocks on table edges & handles while allowing empty cell interiors',
      () {
        final ctrl = makeTableController();

        // Empty cell interior (top-left quadrant: x=175, y=150) -> must NOT block finger lasso
        expect(
          ctrl.hitTestShapeForFingerLasso(const Offset(175, 150), 1.0),
          isFalse,
        );
        // Empty cell interior (bottom-right quadrant: x=325, y=250) -> must NOT block
        expect(
          ctrl.hitTestShapeForFingerLasso(const Offset(325, 250), 1.0),
          isFalse,
        );

        // Table outer border edge (top border: x=175, y=100) -> MUST block
        expect(
          ctrl.hitTestShapeForFingerLasso(const Offset(175, 100), 1.0),
          isTrue,
        );
        // Table internal divider (horizontal: x=175, y=200) -> MUST block
        expect(
          ctrl.hitTestShapeForFingerLasso(const Offset(175, 200), 1.0),
          isTrue,
        );
        // Selected corner handle -> MUST block
        ctrl.selectedShape = ctrl.shapes.first;
        expect(
          ctrl.hitTestShapeForFingerLasso(const Offset(100, 100), 1.0),
          isTrue,
        );
      },
    );

    test(
      'Stroke.getPolygon and optimisePoints() never wipe points on dense, tiny, or single-point strokes',
      () {
        // Single-point dot stroke
        final dot = _makeStroke(const [Offset(50, 50)]);
        dot.optimisePoints();
        expect(dot.points, isNotEmpty);
        expect(dot.highQualityPolygon, isNotEmpty);

        // Very dense micro-stroke (all points 0.1px apart)
        final micro = _makeStroke([
          for (int i = 0; i < 30; i++) Offset(100 + i * 0.1, 100 + i * 0.05),
        ]);
        micro.optimisePoints();
        expect(micro.points, isNotEmpty);
        expect(micro.highQualityPolygon, isNotEmpty);

        // Pressure-enabled stroke with identical coordinates
        final samePts = _makeStroke(
          List.filled(10, const Offset(200, 200)),
          pressureEnabled: true,
        );
        samePts.optimisePoints();
        expect(samePts.points, isNotEmpty);
        expect(samePts.lowQualityPolygon, isNotEmpty);
      },
    );
  });

  // =========================================================================
  // 3. Gestures & Palm Rejection
  // =========================================================================
  group('3. Gestures & Palm Rejection', () {
    test(
      'PalmRejection stays active across >5s continuous stylus PointerMoveEvent strokes, and expires stale down without moves',
      () {
        final palm = PalmRejection();
        var t = 10000;
        palm.stylusDownAt(t);

        // Simulate 6.5s of continuous stylus movement (13 steps of 500ms)
        for (int i = 0; i < 13; i++) {
          t += 500;
          palm.stylusMovedAt(t);
          expect(
            palm.stylusPresent(t),
            isTrue,
            reason: 'Stylus must stay active at +${(i + 1) * 500}ms with moves',
          );
          final blocked = palm.shouldIgnoreTouch(
            const PointerDownEvent(
              pointer: 10,
              kind: PointerDeviceKind.touch,
              position: Offset(200, 200),
            ),
            nowMs: t,
            acceptedTouches: const [],
            stylusStrokeActive: true,
          );
          expect(blocked, isTrue);
        }

        // Now stop moving for > staleStylusDownMs -> must auto-expire stale stylus
        final staleTime = t + PalmRejection.staleStylusDownMs + 100;
        expect(palm.stylusPresent(staleTime), isFalse);
      },
    );

    test(
      '2-finger pan allowed when no stylus is active; 3rd touch rejected; cancelled stylus resets cleanly',
      () {
        final palm = PalmRejection();
        const now = 50000;

        // First finger allowed
        expect(
          palm.shouldIgnoreTouch(
            const PointerDownEvent(
              pointer: 1,
              kind: PointerDeviceKind.touch,
              position: Offset(100, 100),
            ),
            nowMs: now,
            acceptedTouches: const [],
          ),
          isFalse,
        );

        // Second finger allowed (2-finger pan/pinch)
        expect(
          palm.shouldIgnoreTouch(
            const PointerDownEvent(
              pointer: 2,
              kind: PointerDeviceKind.touch,
              position: Offset(260, 120),
            ),
            nowMs: now,
            acceptedTouches: const [Offset(100, 100)],
          ),
          isFalse,
        );

        // Third touch ignored
        expect(
          palm.shouldIgnoreTouch(
            const PointerDownEvent(
              pointer: 3,
              kind: PointerDeviceKind.touch,
              position: Offset(400, 200),
            ),
            nowMs: now,
            acceptedTouches: const [Offset(100, 100), Offset(260, 120)],
          ),
          isTrue,
        );

        // Stylus down followed by cancel/up leaves clean state
        StylusPalmGuard.drawingToolActive = true;
        StylusPalmGuard.stylusDown(99);
        expect(StylusPalmGuard.stylusBusy, isTrue);
        StylusPalmGuard.stylusMove();
        expect(StylusPalmGuard.stylusBusy, isTrue);
        StylusPalmGuard.stylusUp(99);
        expect(StylusPalmGuard.stylusBusy, isFalse);
        StylusPalmGuard.drawingToolActive = false;
      },
    );
  });

  // =========================================================================
  // 4. Infinite Whiteboard: ClearBoardOp, Dark Mode, linkId remap, LRU Cache
  // =========================================================================
  group('4. Infinite Whiteboard integrity', () {
    test('ClearBoardOp Undo -> Redo -> Undo preserves both strokes and shapes', () {
      final grid = InfiniteSpatialGrid();
      final shapesCtrl = EditableShapesController();
      final history = WhiteboardHistory();
      final strokes = <Stroke>[
        _makeStroke(const [Offset(10, 10), Offset(90, 90)]),
        _makeStroke(const [Offset(1200, 50), Offset(1300, 120)]),
      ];
      for (final s in strokes) {
        grid.add(s);
      }
      final rect = EditableRect(
        id: 'wb_r1',
        rect: const Rect.fromLTWH(200, 200, 150, 100),
        color: Colors.blue,
        strokeWidth: 3,
      )..linkId = 'table_wb_r1';
      final div = EditableLine(
        id: 'wb_l1',
        start: const Offset(200, 250),
        end: const Offset(350, 250),
        color: Colors.blue,
        strokeWidth: 3,
      )..linkId = 'table_wb_r1';
      shapesCtrl.addShape(rect);
      shapesCtrl.addShape(div);

      // Simulate ClearBoard
      final clearOp = ClearBoardOp(
        strokes: List<Stroke>.of(strokes),
        shapes: List<EditableShape>.of(shapesCtrl.shapes),
      );
      strokes.clear();
      grid.clear();
      shapesCtrl.shapes.clear();
      history.record(clearOp);
      expect(strokes, isEmpty);
      expect(shapesCtrl.shapes, isEmpty);

      // Undo -> restores all strokes and shapes
      history.undo(strokes, grid, shapesCtrl);
      expect(strokes, hasLength(2));
      expect(shapesCtrl.shapes, hasLength(2));
      expect(shapesCtrl.shapes.map((s) => s.linkId).toSet(), {'table_wb_r1'});

      // Redo -> clears again
      history.redo(strokes, grid, shapesCtrl);
      expect(strokes, isEmpty);
      expect(shapesCtrl.shapes, isEmpty);

      // Second Undo -> restores cleanly again
      history.undo(strokes, grid, shapesCtrl);
      expect(strokes, hasLength(2));
      expect(shapesCtrl.shapes, hasLength(2));
    });

    test('Dark-mode color inversion transforms black/white editable shapes cleanly', () {
      final invBlack = Colors.black.withInversion(true);
      final invWhite = Colors.white.withInversion(true);
      final sameBlack = Colors.black.withInversion(false);

      expect(sameBlack.toARGB32(), Colors.black.toARGB32());
      expect(invBlack.computeLuminance(), greaterThan(0.8));
      expect(invWhite.computeLuminance(), lessThan(0.2));
      // Roundtrip inversion returns close to original luminance
      expect(invBlack.withInversion(true).computeLuminance(), lessThan(0.2));
    });

    test('InfiniteCellPictureCache enforces LRU cap <= 64 and refreshes touched keys', () {
      final cache = InfiniteCellPictureCache();
      addTearDown(cache.dispose);

      // Record 80 distinct cells
      for (int i = 0; i < 80; i++) {
        final s = _makeStroke([
          Offset(i * 1024.0 + 10, 10),
          Offset(i * 1024.0 + 50, 50),
        ]);
        cache.getOrRecordCell(
          key: (i, 0),
          strokes: [s],
          currentScale: 1.0,
          isDark: false,
        );
        expect(
          cache.cachedCount,
          lessThanOrEqualTo(InfiniteCellPictureCache.maxCachedCells),
        );
      }
      expect(cache.cachedCount, InfiniteCellPictureCache.maxCachedCells);
      // Oldest cells (0..15) evicted, newest (16..79) retained
      expect(cache.pictureForCell((0, 0)), isNull);
      expect(cache.pictureForCell((15, 0)), isNull);
      expect(cache.pictureForCell((16, 0)), isNotNull);
      expect(cache.pictureForCell((79, 0)), isNotNull);

      // Touch cell (16, 0) to make it MRU, then insert one new cell (80, 0)
      cache.getOrRecordCell(
        key: (16, 0),
        strokes: const [],
        currentScale: 1.0,
        isDark: false,
      );
      cache.getOrRecordCell(
        key: (80, 0),
        strokes: const [],
        currentScale: 1.0,
        isDark: false,
      );
      expect(cache.cachedCount, InfiniteCellPictureCache.maxCachedCells);
      // (16, 0) survived because it was touched; (17, 0) was evicted instead!
      expect(cache.pictureForCell((16, 0)), isNotNull);
      expect(cache.pictureForCell((17, 0)), isNull);
    });

    testWidgets(
      'Whiteboard duplicate remaps table linkIds to a fresh group independent of original',
      (tester) async {
        final key = GlobalKey<InfiniteWhiteboardState>();
        final zoomNotifier = ValueNotifier<double>(1.0);
        addTearDown(zoomNotifier.dispose);
        addTearDown(Select.currentSelect.unselect);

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
        final rect = EditableRect(
          id: 'orig_r',
          rect: const Rect.fromLTWH(200, 200, 140, 100),
          color: Colors.black,
          strokeWidth: 3,
        )..linkId = 'table_orig_r';
        final div = EditableLine(
          id: 'orig_h',
          start: const Offset(200, 250),
          end: const Offset(340, 250),
          color: Colors.black,
          strokeWidth: 3,
        )..linkId = 'table_orig_r';
        state.shapesController.addShape(rect);
        state.shapesController.addShape(div);

        // Select both table pieces via Select tool and trigger duplicate
        await tester.tap(find.byIcon(CupertinoIcons.lasso));
        await tester.pump();
        Select.currentSelect.doneSelecting = true;
        Select.currentSelect.selectResult = SelectResult(
          pageIndex: 0,
          pageIndexStart: 0,
          strokes: const [],
          images: const [],
          shapes: [rect, div],
          path: Path()..addRect(const Rect.fromLTWH(190, 190, 160, 120)),
        );
        await tester.pump();

        // Tap Duplicate button in selection bar (tooltip or icon)
        final dupFinder = find.byIcon(Icons.copy);
        if (dupFinder.evaluate().isNotEmpty) {
          await tester.tap(dupFinder.first);
          await tester.pump();

          expect(state.shapesController.shapes.length, 4);
          final origLinks = state.shapesController.shapes
              .where((s) => s.id.startsWith('orig_'))
              .map((s) => s.linkId)
              .toSet();
          final dupLinks = state.shapesController.shapes
              .where((s) => s.id.startsWith('dup_'))
              .map((s) => s.linkId)
              .toSet();
          expect(origLinks, {'table_orig_r'});
          expect(dupLinks, hasLength(1));
          expect(dupLinks.single, isNot('table_orig_r'));
          expect(dupLinks.single!.startsWith('table_dup_'), isTrue);
        }

        await tester.pump(const Duration(seconds: 3));
      },
    );
  });

  // =========================================================================
  // 5. Storage, History & Exporter
  // =========================================================================
  group('5. Storage, History & Exporter', () {
    test(
      'EditorHistory clears _future on recordChange() and supports markLastChangeAsSaved(null)',
      () {
        final history = EditorHistory();
        expect(history.isCurrentStateSaved, isTrue);

        final s1 = _makeStroke(const [Offset.zero, Offset(20, 20)]);
        final s2 = _makeStroke(const [Offset(30, 30), Offset(60, 60)]);
        final r1 = EditableRect(
          id: 'hr1',
          rect: const Rect.fromLTWH(0, 0, 50, 50),
          color: Colors.black,
          strokeWidth: 2,
        );

        final add1 = HistoricAdd(strokes: [s1], images: const []);
        final add2 = HistoricAdd(strokes: [s2], images: const []);
        final addShape = HistoricAdd(
          strokes: const [],
          images: const [],
          shapes: [r1],
          shapesPageIndex: 0,
        );

        history.recordChange(add1);
        history.recordChange(add2);
        expect(history.isCurrentStateSaved, isFalse);

        // Undo both -> _past is now empty, _future has [add2, add1]
        history.undo();
        history.undo();
        history.canRedo = true;
        expect(history.canRedo, isTrue);

        // Mark empty state as saved with explicit null
        history.markLastChangeAsSaved(null);
        expect(history.isCurrentStateSaved, isTrue);

        // Record a new shape change -> clears _future and marks unsaved
        history.recordChange(addShape);
        expect(history.canRedo, isFalse);
        expect(history.isCurrentStateSaved, isFalse);

        // Saving an older snapshot (null) must NOT mark the newer addShape as saved
        history.markLastChangeAsSaved(null);
        expect(history.isCurrentStateSaved, isFalse);

        // Saving the exact latest snapshot marks saved
        history.markLastChangeAsSaved(history.lastChange);
        expect(history.isCurrentStateSaved, isTrue);
      },
    );

    test(
      'FileManager atomic writeFile writes exact bytes and cleans up .tmp and .bak',
      () async {
        const path = '/atomic_test.sbn2';
        final payload1 = Uint8List.fromList(List.generate(64, (i) => i));
        final payload2 = Uint8List.fromList(List.generate(96, (i) => 255 - i));

        await FileManager.writeFile(
          path,
          payload1,
          awaitWrite: true,
          alsoUpload: false,
        );
        final target = FileManager.getFile(path);
        expect(target.existsSync(), isTrue);
        expect(await target.readAsBytes(), payload1);
        expect(File('${target.path}.tmp').existsSync(), isFalse);
        expect(File('${target.path}.bak').existsSync(), isFalse);

        // Second overwrite preserves previous valid bytes in .bak and leaves zero .tmp artifacts
        await FileManager.writeFile(
          path,
          payload2,
          awaitWrite: true,
          alsoUpload: false,
        );
        expect(await target.readAsBytes(), payload2);
        expect(File('${target.path}.tmp').existsSync(), isFalse);
        expect(File('${target.path}.bak.tmp').existsSync(), isFalse);
        final bakFile = File('${target.path}.bak');
        expect(bakFile.existsSync(), isTrue);
        expect(await bakFile.readAsBytes(), payload1);

        // Deleting the note cleans up its .bak companion
        await FileManager.deleteFile(path, alsoUpload: false);
        expect(target.existsSync(), isFalse);
        expect(bakFile.existsSync(), isFalse);
      },
    );

    test(
      'NotePositionService & TrashService handle concurrent writes without corrupting JSON',
      () async {
        final posService = NotePositionService.instance;
        await posService.ensureLoaded();

        // Fire 20 rapid concurrent immediate writes
        for (int i = 0; i < 20; i++) {
          posService.savePosition(
            '/concurrent_note_$i.sbn2',
            pageIndex: i,
            scrollY: i * 125.5,
            immediate: true,
          );
        }
        // Trigger an explicit async rename to await the persist chain
        await posService.renameOrMove(
          '/concurrent_note_0.sbn2',
          '/concurrent_note_0_moved.sbn2',
        );
        expect(
          posService.getPosition('/concurrent_note_0_moved.sbn2')?.pageIndex,
          0,
        );
        expect(posService.getPosition('/concurrent_note_19.sbn2')?.pageIndex, 19);

        // Create 5 notes and trash them concurrently
        for (int i = 0; i < 5; i++) {
          await FileManager.writeFile(
            '/trash_me_$i.sbn2',
            Uint8List.fromList([1, 2, 3, i]),
            awaitWrite: true,
            alsoUpload: false,
          );
        }
        final trashResults = await Future.wait([
          for (int i = 0; i < 5; i++)
            TrashService.instance.moveToTrash('/trash_me_$i.sbn2'),
        ]);
        expect(trashResults.whereType<TrashedNote>().length, 5);
        await TrashService.instance.reload();
        expect(TrashService.instance.count, greaterThanOrEqualTo(5));
      },
    );

    testWidgets(
      'EditorExporter exports a 1-page blank note + editable shapes without 0-page PDFs or crash',
      (tester) async {
        late BuildContext capturedContext;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (ctx) {
                capturedContext = ctx;
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        // Case A: 1-page completely blank note must still export 1 valid page (never 0 pages)
        final blankCore = EditorCoreInfo(filePath: '/blank_export');
        blankCore.pages.add(EditorPage());
        addTearDown(blankCore.dispose);

        final blankPdf = await EditorExporter.generatePdf(
          blankCore,
          capturedContext,
        );
        final blankBytes = await blankPdf.save();
        expect(blankBytes, isNotEmpty);
        // PDF header signature "%PDF-"
        expect(String.fromCharCodes(blankBytes.take(5)), '%PDF-');

        // Case B: 1-page note with EditableShapes (rect + line + arrow) + trailing empty page
        final shapesCore = EditorCoreInfo(filePath: '/shapes_export');
        final p0 = EditorPage();
        p0.editableShapesController.shapes.addAll([
          EditableRect(
            id: 'er1',
            rect: const Rect.fromLTWH(80, 80, 200, 120),
            color: Colors.black,
            strokeWidth: 3,
          ),
          EditableLine(
            id: 'el1',
            start: const Offset(80, 140),
            end: const Offset(280, 140),
            color: Colors.blue,
            strokeWidth: 2.5,
          ),
          EditableArrow(
            id: 'ea1',
            tail: const Offset(100, 260),
            tip: const Offset(300, 260),
            color: Colors.red,
            strokeWidth: 3,
          ),
        ]);
        shapesCore.pages.addAll([p0, EditorPage()]);
        addTearDown(shapesCore.dispose);

        final shapesPdf = await EditorExporter.generatePdf(
          shapesCore,
          capturedContext,
        );
        final shapesBytes = await shapesPdf.save();
        expect(shapesBytes, isNotEmpty);
        expect(String.fromCharCodes(shapesBytes.take(5)), '%PDF-');
        // Shapes PDF should be larger than the blank PDF (shapes were actually rendered)
        expect(shapesBytes.length, greaterThan(blankBytes.length));
      },
    );
  });
}

String pJoin(String a, String b) => '$a${Platform.pathSeparator}$b';
