import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:defer_pointer/defer_pointer.dart';
import 'package:flutter_quill/flutter_quill.dart' show FlutterQuillLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/_asset_cache.dart';
import 'package:saber/components/canvas/canvas_gesture_detector.dart';
import 'package:saber/components/canvas/canvas_image.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/components/canvas/interactive_canvas.dart';
import 'package:saber/components/canvas/save_indicator.dart';
import 'package:saber/data/editor/editor_core_info.dart';
import 'package:saber/data/editor/editor_history.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/select.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:saber/pages/editor/editor.dart';

final _k1x1Png = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

Future<Uint8List> _createSolidPngBytes(int width, int height) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    ui.Paint()..color = const Color(0xFF3366CC),
  );
  final picture = recorder.endRecording();
  final img = await picture.toImage(width, height);
  try {
    final bd = await img.toByteData(format: ui.ImageByteFormat.png);
    return bd!.buffer.asUint8List();
  } finally {
    img.dispose();
    picture.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory suiteTempDir;

  setUpAll(() async {
    EditorImage.shouldLoadOutImmediately = true;
    suiteTempDir = await Directory.systemTemp.createTemp('evoru_commit_a_');
    FileManager.documentsDirectory = suiteTempDir.path;
  });

  tearDownAll(() async {
    if (suiteTempDir.existsSync()) {
      suiteTempDir.deleteSync(recursive: true);
    }
  });

  group('Beta.34 Commit A QA fixes (#1, #4, #7, #10, #11)', () {
    test('#1 Interactive image growth is clamped to page bounds while oversized shrink is allowed', () {
      const pageSize = Size(1000, 1400);

      // Growing a normal image far past the page right/bottom clamps cleanly.
      final grown = CanvasImage.computeResizedRect(
        startRect: const Rect.fromLTWH(100, 100, 300, 200),
        cumulativeDelta: const Offset(5000, 5000),
        handlePosition: const Offset(20, 20),
        pageSize: pageSize,
      );
      expect(grown.width, lessThanOrEqualTo(pageSize.width));
      expect(grown.height, lessThanOrEqualTo(pageSize.height));
      expect(grown.right, lessThanOrEqualTo(pageSize.width + 0.01));
      expect(grown.bottom, lessThanOrEqualTo(pageSize.height + 0.01));
      // Diagonal handle preserves aspect ratio (300/200 = 1.5).
      expect(grown.width / grown.height, closeTo(1.5, 0.02));

      // Dragging the left/top handle outward clamps to left >= 0, top >= 0.
      final grownLeft = CanvasImage.computeResizedRect(
        startRect: const Rect.fromLTWH(200, 200, 300, 300),
        cumulativeDelta: const Offset(-2000, -2000),
        handlePosition: const Offset(-20, -20),
        pageSize: pageSize,
      );
      expect(grownLeft.left, greaterThanOrEqualTo(-0.01));
      expect(grownLeft.top, greaterThanOrEqualTo(-0.01));
      expect(grownLeft.right, closeTo(500, 0.01));
      expect(grownLeft.bottom, closeTo(500, 0.01));

      // Already-oversized image: cannot grow further, CAN shrink back down.
      const oversized = Rect.fromLTWH(-100, -50, 1300, 1500);
      final tryGrowBigger = CanvasImage.computeResizedRect(
        startRect: oversized,
        cumulativeDelta: const Offset(400, 400),
        handlePosition: const Offset(20, 20),
        pageSize: pageSize,
      );
      expect(tryGrowBigger.width, lessThanOrEqualTo(oversized.width + 0.01));
      expect(tryGrowBigger.height, lessThanOrEqualTo(oversized.height + 0.01));

      final shrunk = CanvasImage.computeResizedRect(
        startRect: oversized,
        cumulativeDelta: const Offset(-500, -500),
        handlePosition: const Offset(20, 20),
        pageSize: pageSize,
      );
      expect(shrunk.width, lessThan(oversized.width - 200));
      expect(shrunk.height, lessThan(oversized.height - 200));
    });

    test('#4 Locked EditorImage JSON roundtrip preserves sbnVersion 19 and ignores hit-test & lasso', () {
      expect(EditorCoreInfo.sbnVersion, 19);
      final assetCache = AssetCache();

      final unlocked = PngEditorImage(
        id: 1,
        assetCache: assetCache,
        extension: '.jpg',
        imageProvider: MemoryImage(_k1x1Png),
        pageIndex: 0,
        pageSize: const Size(1000, 1400),
        onMoveImage: null,
        onDeleteImage: null,
        onMiscChange: null,
        dstRect: const Rect.fromLTWH(50, 50, 200, 200),
        srcRect: const Rect.fromLTWH(0, 0, 1, 1),
        naturalSize: const Size(1, 1),
      );
      final ordered = OrderedAssetCache();
      final unlockedJson = unlocked.toJson(ordered);
      expect(unlockedJson.containsKey('l'), isFalse);

      unlocked.locked = true;
      final lockedJson = unlocked.toJson(OrderedAssetCache());
      expect(lockedJson['l'], isTrue);

      final reloaded = EditorImage.fromJson(
        lockedJson,
        inlineAssets: [_k1x1Png],
        sbnPath: '/test',
        assetCache: assetCache,
      );
      expect(reloaded.locked, isTrue);

      // Locked image ignores normal hitTestImage, while lock badge is hittable.
      expect(CanvasImage.hitTestImage(reloaded, const Offset(150, 150)), isFalse);
      final badgeCenter =
          CanvasImage.lockBadgeRect(reloaded, const Size(1000, 1400)).center;
      expect(
        CanvasImage.hitTestLockBadge(
          reloaded,
          badgeCenter,
          const Size(1000, 1400),
        ),
        isTrue,
      );

      // Lasso and rectangle selection skip locked images.
      final select = Select.currentSelect;
      select.rectangleMode = true;
      select.onDragStart(Offset.zero, 0);
      select.onDragUpdate(const Offset(400, 400));
      select.onDragEnd(const [], [reloaded]);
      expect(select.selectResult.images, isEmpty);

      select.rectangleMode = false;
      select.onDragStart(Offset.zero, 0);
      select.onDragUpdate(const Offset(400, 0));
      select.onDragUpdate(const Offset(400, 400));
      select.onDragUpdate(const Offset(0, 400));
      select.onDragEnd(const [], [reloaded]);
      expect(select.selectResult.images, isEmpty);
      select.unselect();
    });

    testWidgets('#4 & #10 Locked image resists drag, unlock chip unlocks it, and active drag locks canvas pan', (tester) async {
      final img = PngEditorImage(
        id: 7,
        assetCache: AssetCache(),
        extension: '.jpg',
        imageProvider: MemoryImage(_k1x1Png),
        pageIndex: 0,
        pageSize: const Size(400, 400),
        onMoveImage: null,
        onDeleteImage: null,
        onMiscChange: null,
        dstRect: const Rect.fromLTWH(50, 50, 200, 200),
        srcRect: const Rect.fromLTWH(0, 0, 1, 1),
        naturalSize: const Size(1, 1),
        newImage: false,
        locked: true,
      );

      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            home: Scaffold(
              body: DeferredPointerHandler(
                child: SizedBox(
                  width: 400,
                  height: 400,
                  child: Stack(
                    children: [
                      CanvasImage(
                        filePath: '/test_lock',
                        image: img,
                        pageSize: const Size(400, 400),
                        setAsBackground: null,
                        readOnly: false,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Dragging the locked photo body does not move it.
      final beforeDrag = img.dstRect;
      await tester.dragFrom(const Offset(120, 120), const Offset(60, 60));
      await tester.pump();
      expect(img.dstRect, beforeDrag);

      // Tapping the unlock chip unlocks the image.
      final lockIcon = find.byIcon(Icons.lock_rounded);
      expect(lockIcon, findsOneWidget);
      await tester.tap(lockIcon);
      await tester.pump();
      expect(img.locked, isFalse);

      // While dragging the now-active unlocked image, isInteractingNotifier is true.
      final gesture = await tester.startGesture(const Offset(120, 120));
      // First move crosses kTouchSlop and triggers onPanStart; second translates.
      await gesture.moveBy(const Offset(25, 25));
      await tester.pump();
      expect(CanvasImage.isInteractingNotifier.value, isTrue);
      await gesture.moveBy(const Offset(30, 30));
      await tester.pump();
      await gesture.up();
      await tester.pump();
      expect(CanvasImage.isInteractingNotifier.value, isFalse);
      expect(img.dstRect.left, greaterThan(beforeDrag.left + 5));
    });

    testWidgets('#10 CanvasGestureDetector disables panEnabled while CanvasImage is interacting', (tester) async {
      final page = EditorPage(size: const Size(400, 500));
      CanvasImage.setInteracting(false);

      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            home: Scaffold(
              body: CanvasGestureDetector(
                filePath: '/pan_lock_test',
                isDrawGesture: (_) => false,
                onDrawStart: (_) {},
                onDrawUpdate: (_) {},
                onDrawEnd: (_) {},
                updatePointerData: (_, _) {},
                onHovering: () {},
                onHoveringEnd: () {},
                onStylusButtonChanged: (_) {},
                undo: () {},
                redo: () {},
                pages: [page],
                initialPageIndex: 0,
                pageBuilder: (_, _) => const SizedBox(width: 400, height: 500),
                placeholderPageBuilder: (_, _) =>
                    const SizedBox(width: 400, height: 500),
                isTextEditing: () => false,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      InteractiveCanvasViewer viewer() => tester.widget<InteractiveCanvasViewer>(
        find.byType(InteractiveCanvasViewer),
      );
      expect(viewer().panEnabled, isTrue);

      CanvasImage.setInteracting(true);
      await tester.pump();
      expect(viewer().panEnabled, isFalse);

      CanvasImage.setInteracting(false);
      await tester.pump();
      expect(viewer().panEnabled, isTrue);
    });

    test('#11 Freshly imported 1600x1200 image stays sharp through import -> save -> reload -> render even from legacy 1000px pref', () async {
      final tempDir = await Directory.systemTemp.createTemp('evoru_jpg_sharp_');
      final prevDocsDir = FileManager.documentsDirectory;
      final prevMaxSize = stows.maxImageSize.value;
      final prevMigrated = stows.maxImageSizeMigratedV2.value;
      try {
        FileManager.documentsDirectory = tempDir.path;
        // Simulate a tablet upgrading from beta.33 where Settings persisted 1000.
        stows.maxImageSize.value = 1000;
        stows.maxImageSizeMigratedV2.value = false;

        expect(
          PngEditorImage.resolveMaxImageDimension(configuredMaxSize: 800),
          greaterThanOrEqualTo(2000),
        );
        expect(
          PngEditorImage.resolveMaxImageDimension(
            configuredMaxSize: 1000,
            isBackground: true,
          ),
          greaterThanOrEqualTo(2000),
        );

        final rawBytes = await _createSolidPngBytes(1600, 1200);
        final assetCache = AssetCache();
        final imported = PngEditorImage(
          id: 1,
          assetCache: assetCache,
          extension: '.jpg',
          imageProvider: MemoryImage(rawBytes),
          pageIndex: 0,
          pageSize: const Size(1000, 1400),
          onMoveImage: null,
          onDeleteImage: null,
          onMiscChange: null,
        );

        await imported.firstLoad();
        expect(stows.maxImageSizeMigratedV2.value, isTrue);
        expect(stows.maxImageSize.value, greaterThanOrEqualTo(2000));
        expect(imported.naturalSize, const Size(1600, 1200));
        expect((imported.imageProvider as MemoryImage).bytes, rawBytes);

        // Save note + sidecar asset to disk, then reload from disk.
        final coreInfo = EditorCoreInfo(filePath: '/sharp_note')
          ..pages = [
            EditorPage(size: const Size(1000, 1400), images: [imported]),
          ];
        final (bson, assets) = coreInfo.saveToBinary(currentPageIndex: 0);
        await FileManager.writeFile(
          '/sharp_note${Editor.extension}',
          bson,
          awaitWrite: true,
        );
        for (int i = 0; i < assets.length; i++) {
          final assetBytes = await assets.getBytes(i);
          await FileManager.writeFile(
            '/sharp_note${Editor.extension}.$i',
            assetBytes,
            awaitWrite: true,
          );
        }

        final reloadedInfo = await EditorCoreInfo.loadFromFilePath('/sharp_note');
        expect(reloadedInfo.pages.first.images, hasLength(1));
        final reloadedImg = reloadedInfo.pages.first.images.first as PngEditorImage;
        await reloadedImg.firstLoad();
        expect(reloadedImg.naturalSize, const Size(1600, 1200));

        // Verify disk sidecar bytes still decode to full 1600x1200.
        final sidecarFile = FileManager.getFile('/sharp_note${Editor.extension}.0');
        final diskBytes = await sidecarFile.readAsBytes();
        final buf = await ui.ImmutableBuffer.fromUint8List(diskBytes);
        final desc = await ui.ImageDescriptor.encoded(buf);
        try {
          expect(desc.width, 1600);
          expect(desc.height, 1200);
        } finally {
          desc.dispose();
          buf.dispose();
        }
      } finally {
        stows.maxImageSize.value = prevMaxSize;
        stows.maxImageSizeMigratedV2.value = prevMigrated;
        FileManager.documentsDirectory = prevDocsDir;
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      }
    });

    testWidgets('#7 Failed or hung save never leaves savingState stuck or traps exit', (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final navKey = GlobalKey<NavigatorState>();
      final editorKey = GlobalKey<EditorState>();

      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            navigatorKey: navKey,
            localizationsDelegates:
                FlutterQuillLocalizations.localizationsDelegates,
            supportedLocales: const [Locale('en'), Locale('es')],
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => Editor(
                          key: editorKey,
                          path: '/test_exit_guard',
                        ),
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final state = editorKey.currentState!;
      state.exitSaveTimeout = const Duration(milliseconds: 60);

      // 1. Failing save must reset savingState out of SavingState.saving.
      state.debugSaveOverride = () async => throw Exception('disk full');
      state.history.recordChange(
        const HistoricAdd(strokes: [], images: []),
      );
      state.savingState.value = SavingState.waitingToSave;
      await state.saveToFile();
      expect(state.savingState.value, SavingState.waitingToSave);

      // 2. Hung save on back navigation must time out and pop cleanly instead of trapping.
      final neverCompletes = Completer<void>();
      state.debugSaveOverride = () => neverCompletes.future;
      unawaited(navKey.currentState!.maybePop());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Open'), findsOneWidget);
      expect(find.byType(Editor), findsNothing);

      // Resolve hung completer and flush Editor.dispose cleanup timers cleanly.
      neverCompletes.complete();
      await tester.pump(const Duration(seconds: 16));
    });
  });
}
