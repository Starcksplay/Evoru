import 'dart:typed_data';

import 'package:defer_pointer/defer_pointer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/_asset_cache.dart';
import 'package:saber/components/canvas/canvas_gesture_detector.dart';
import 'package:saber/components/canvas/canvas_image.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/components/canvas/interactive_canvas.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/i18n/evoru_extra_strings.dart';
import 'package:saber/i18n/strings.g.dart';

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

PngEditorImage _makeImage({
  int id = 1,
  Rect dstRect = const Rect.fromLTWH(50, 50, 200, 200),
  Size pageSize = const Size(400, 600),
  bool locked = false,
}) {
  return PngEditorImage(
    id: id,
    assetCache: AssetCache(),
    extension: '.png',
    imageProvider: MemoryImage(_k1x1Png),
    pageIndex: 0,
    pageSize: pageSize,
    onMoveImage: null,
    onDeleteImage: null,
    onMiscChange: null,
    dstRect: dstRect,
    srcRect: const Rect.fromLTWH(0, 0, 1, 1),
    naturalSize: const Size(1, 1),
    newImage: false,
    locked: locked,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    EditorImage.shouldLoadOutImmediately = true;
  });

  group('Beta.36 Commit 1 (#2 drag clamp, #3 alwaysShowImageLock, #7 locked-image scroll)', () {
    test('#2 computeDraggedRect keeps normal images inside page bounds and nudges oversized cleanly', () {
      const pageSize = Size(1000, 1400);

      // Normal image dragged far past right/bottom clamps to exact page edges.
      final clampedBR = CanvasImage.computeDraggedRect(
        currentRect: const Rect.fromLTWH(200, 300, 300, 200),
        delta: const Offset(5000, 5000),
        pageSize: pageSize,
      );
      expect(clampedBR, const Rect.fromLTWH(700, 1200, 300, 200));

      // Dragged far past left/top clamps to (0, 0).
      final clampedTL = CanvasImage.computeDraggedRect(
        currentRect: const Rect.fromLTWH(200, 300, 300, 200),
        delta: const Offset(-5000, -5000),
        pageSize: pageSize,
      );
      expect(clampedTL, const Rect.fromLTWH(0, 0, 300, 200));

      // Legacy oversized width (1300 > 1000) with fitting height (400 <= 1400):
      // height clamps strictly within [0, 1000], width nudges within [-300, 0].
      final oversizedRight = CanvasImage.computeDraggedRect(
        currentRect: const Rect.fromLTWH(-150, 200, 1300, 400),
        delta: const Offset(800, 5000),
        pageSize: pageSize,
      );
      expect(oversizedRight.left, 0.0);
      expect(oversizedRight.top, 1000.0);

      final oversizedLeft = CanvasImage.computeDraggedRect(
        currentRect: const Rect.fromLTWH(-150, 200, 1300, 400),
        delta: const Offset(-800, -5000),
        pageSize: pageSize,
      );
      expect(oversizedLeft.left, -300.0);
      expect(oversizedLeft.top, 0.0);
    });

    testWidgets('#3 alwaysShowImageLock shows unlock badge outside Select mode and unlocks in 1 tap', (tester) async {
      final prevPref = stows.alwaysShowImageLock.value;
      addTearDown(() => stows.alwaysShowImageLock.value = prevPref);

      final img = _makeImage(locked: true);
      stows.alwaysShowImageLock.value = false;

      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            home: Scaffold(
              body: DeferredPointerHandler(
                child: SizedBox(
                  width: 400,
                  height: 600,
                  child: Stack(
                    children: [
                      CanvasImage(
                        filePath: '/always_lock_test',
                        image: img,
                        pageSize: const Size(400, 600),
                        setAsBackground: null,
                        // Simulates non-Select tool (e.g. Pen) on a writable note.
                        readOnly: true,
                        allowAlwaysShowLockBadge: true,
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

      // Default false: badge hidden outside Select tool.
      expect(find.byIcon(Icons.lock_rounded), findsNothing);

      // Enable alwaysShowImageLock: badge appears immediately.
      stows.alwaysShowImageLock.value = true;
      await tester.pump();
      expect(find.byIcon(Icons.lock_rounded), findsOneWidget);

      // Tapping badge unlocks with 1 tap without switching to Select.
      await tester.tap(find.byIcon(Icons.lock_rounded));
      await tester.pump();
      expect(img.locked, isFalse);
      expect(find.byIcon(Icons.lock_rounded), findsNothing);
    });

    testWidgets('#7 Swiping over a locked image keeps panEnabled true, scrolls pages, and badge remains tappable', (tester) async {
      final prevPref = stows.alwaysShowImageLock.value;
      addTearDown(() {
        stows.alwaysShowImageLock.value = prevPref;
        CanvasImage.setInteracting(false);
        CanvasImage.activeImage = null;
      });

      stows.alwaysShowImageLock.value = true;
      CanvasImage.setInteracting(false);
      CanvasImage.activeImage = null;

      final lockedImg = _makeImage(
        id: 42,
        dstRect: const Rect.fromLTWH(40, 40, 320, 420),
        pageSize: const Size(400, 600),
        locked: true,
      );
      final page0 = EditorPage(size: const Size(400, 600), images: [lockedImg]);
      final page1 = EditorPage(size: const Size(400, 600));
      final controller = TransformationController();
      addTearDown(controller.dispose);

      var imageInteractionAtCalled = false;
      var imageInteractionResult = false;

      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 400,
                height: 600,
                child: CanvasGestureDetector(
                  filePath: '/locked_scroll_test',
                  transformationController: controller,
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
                  pages: [page0, page1],
                  initialPageIndex: 0,
                  imageInteractionAt: (globalPos) {
                    imageInteractionAtCalled = true;
                    // Mirrors Editor._isImageInteractionAt: skip locked images.
                    return imageInteractionResult =
                        !lockedImg.locked &&
                        identical(lockedImg, CanvasImage.activeImage);
                  },
                  pageBuilder: (_, index) => SizedBox(
                    width: 400,
                    height: 600,
                    child: Stack(
                      children: [
                        for (final img in [page0, page1][index].images)
                          CanvasImage(
                            filePath: '/locked_scroll_test',
                            image: img,
                            pageSize: const Size(400, 600),
                            setAsBackground: null,
                            readOnly: false,
                            allowAlwaysShowLockBadge: true,
                          ),
                      ],
                    ),
                  ),
                  placeholderPageBuilder: (_, _) =>
                      const SizedBox(width: 400, height: 600),
                  isTextEditing: () => false,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      InteractiveCanvasViewer viewer() => tester.widget<InteractiveCanvasViewer>(
        find.byType(InteractiveCanvasViewer),
      );

      final initialY = controller.value.getTranslation().y;
      expect(viewer().panEnabled, isTrue);
      expect(CanvasImage.isInteractingNotifier.value, isFalse);

      // Start a vertical swipe directly over the locked image body.
      final gesture = await tester.startGesture(const Offset(180, 350));
      await tester.pump();
      expect(imageInteractionAtCalled, isTrue);
      expect(imageInteractionResult, isFalse);
      expect(viewer().panEnabled, isTrue);
      expect(CanvasImage.isInteractingNotifier.value, isFalse);

      await gesture.moveBy(const Offset(0, -180));
      await tester.pump();
      expect(viewer().panEnabled, isTrue);
      expect(CanvasImage.isInteractingNotifier.value, isFalse);
      await gesture.up();
      await tester.pump();

      // Canvas scrolled upward (translation Y became more negative) while image stayed fixed.
      expect(controller.value.getTranslation().y, lessThan(initialY - 80));
      expect(lockedImg.dstRect, const Rect.fromLTWH(40, 40, 320, 420));

      // Scroll back to top so the lock badge is on screen, then tap it to unlock.
      controller.value = Matrix4.identity();
      await tester.pump();
      final lockIcon = find.byIcon(Icons.lock_rounded);
      expect(lockIcon, findsOneWidget);
      await tester.tap(lockIcon);
      await tester.pump();
      expect(lockedImg.locked, isFalse);
    });

    test('#3 EvoruExtraStrings has non-empty translations for every AppLocale', () async {
      final prev = LocaleSettings.currentLocale;
      try {
        for (final locale in AppLocale.values) {
          await LocaleSettings.setLocale(locale);
          expect(EvoruExtraStrings.alwaysShowImageLockTitle.trim(), isNotEmpty,
              reason: 'alwaysShowImageLockTitle empty for $locale');
          expect(EvoruExtraStrings.alwaysShowImageLockSubtitle.trim(), isNotEmpty,
              reason: 'alwaysShowImageLockSubtitle empty for $locale');
          expect(EvoruExtraStrings.trashRetentionTitle.trim(), isNotEmpty,
              reason: 'trashRetentionTitle empty for $locale');
          expect(EvoruExtraStrings.trashRetentionSubtitle(0).trim(), isNotEmpty);
          expect(EvoruExtraStrings.trashRetentionSubtitle(14).trim(), isNotEmpty);
          expect(EvoruExtraStrings.trashRetentionOption(0).trim(), isNotEmpty);
          expect(EvoruExtraStrings.trashRetentionOption(14).trim(), isNotEmpty);
          expect(EvoruExtraStrings.trashBanner(0).trim(), isNotEmpty);
          expect(EvoruExtraStrings.trashBanner(30).trim(), isNotEmpty);
          expect(EvoruExtraStrings.trashNeverExpires.trim(), isNotEmpty);
          expect(EvoruExtraStrings.trashFolderNotesCount(0).trim(), isNotEmpty);
          expect(EvoruExtraStrings.trashFolderNotesCount(1).trim(), isNotEmpty);
          expect(EvoruExtraStrings.trashFolderNotesCount(5).trim(), isNotEmpty);
          expect(EvoruExtraStrings.exportMenuTitle.trim(), isNotEmpty);
          expect(EvoruExtraStrings.mergeSelectedInOneImage.trim(), isNotEmpty);
          expect(EvoruExtraStrings.pngExportSaved(1).trim(), isNotEmpty);
          expect(EvoruExtraStrings.pngExportSaved(3).trim(), isNotEmpty);
          expect(EvoruExtraStrings.pngExportPartial(2, 1).trim(), isNotEmpty);
          expect(EvoruExtraStrings.pngExportFailed.trim(), isNotEmpty);
          expect(EvoruExtraStrings.imageLock.trim(), isNotEmpty);
          expect(EvoruExtraStrings.imageUnlock.trim(), isNotEmpty);
          expect(EvoruExtraStrings.saveFailedExiting.trim(), isNotEmpty);
          expect(EvoruExtraStrings.copy.trim(), isNotEmpty);
          expect(EvoruExtraStrings.paste.trim(), isNotEmpty);
          expect(EvoruExtraStrings.copiedToClipboard.trim(), isNotEmpty);
          expect(EvoruExtraStrings.clipboardTooLarge.trim(), isNotEmpty);
          expect(EvoruExtraStrings.clipboardSkippedImagesWhiteboard.trim(), isNotEmpty);
        }
      } finally {
        await LocaleSettings.setLocale(prev);
      }
    });
  });
}
