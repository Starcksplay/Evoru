import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:defer_pointer/defer_pointer.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/_asset_cache.dart';
import 'package:saber/components/canvas/_canvas_painter.dart';
import 'package:saber/components/canvas/canvas_image.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/components/canvas/inner_canvas.dart';
import 'package:saber/data/editor/editor_core_info.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/i18n/strings.g.dart';

/// 1x1 solid red PNG bytes for lightweight image widget tests.
final _k1x1Png = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x02, 0x00, 0x00, 0x00, 0x90, 0x77, 0x53,
  0xDE, 0x00, 0x00, 0x00, 0x0C, 0x49, 0x44, 0x41,
  0x54, 0x08, 0xD7, 0x63, 0xF8, 0xCF, 0xC0, 0x00,
  0x00, 0x03, 0x01, 0x01, 0x00, 0x18, 0xDD, 0x8D,
  0xB0, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E,
  0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    EditorImage.shouldLoadOutImmediately = true;
  });

  tearDownAll(() {
    EditorImage.shouldLoadOutImmediately = false;
  });

  group('QA beta.33 Commit B (#4, #5, #10, #12, #13)', () {
    test(
      '#4 EditableShapesPainter inverts dark-mode shapes on canvas while keeping non-inverted export & model color',
      () async {
        final ctrl = EditableShapesController();
        final line = EditableLine(
          id: 'dark_line_1',
          start: const Offset(10, 50),
          end: const Offset(90, 50),
          color: Colors.black,
          strokeWidth: 6.0,
        );
        ctrl.addShape(line);

        Future<int> sampleCenterLuminance({required bool invert}) async {
          final recorder = ui.PictureRecorder();
          final canvas = ui.Canvas(recorder);
          // Fill neutral gray background so white vs black strokes stand out.
          canvas.drawRect(
            const Rect.fromLTWH(0, 0, 100, 100),
            Paint()..color = const Color(0xFF808080),
          );
          final painter = EditableShapesPainter(
            controller: ctrl,
            currentScale: 1.0,
            invert: invert,
          );
          painter.paint(canvas, const Size(100, 100));
          final picture = recorder.endRecording();
          final img = await picture.toImage(100, 100);
          final bytes = (await img.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          img.dispose();
          picture.dispose();
          const idx = (50 * 100 + 50) * 4;
          return bytes.getUint8(idx); // R channel
        }

        final darkModeR = await sampleCenterLuminance(invert: true);
        final exportR = await sampleCenterLuminance(invert: false);

        // Dark mode canvas renders black stroke inverted to white (~255).
        expect(darkModeR, greaterThan(220));
        // Non-inverted export renders black stroke as black (~0).
        expect(exportR, lessThan(35));
        // Underlying model color must remain untouched (black).
        expect(line.color, equals(Colors.black));
      },
    );

    testWidgets(
      '#5 JPG canvas decode resolution is not clamped to 512px preview thumbnail and uses FilterQuality.high',
      (tester) async {
        // Default maxImageSize is raised above 512/800 so A4 JPGs stay sharp.
        expect(stows.maxImageSize.defaultValue, greaterThanOrEqualTo(2000));
        expect(
          PngEditorImage.resolveMaxImageDimension(
            configuredMaxSize: stows.maxImageSize.defaultValue,
          ),
          greaterThanOrEqualTo(2000),
        );
        expect(
          PngEditorImage.resolveMaxImageDimension(
            configuredMaxSize: 500,
            isBackground: true,
          ),
          greaterThanOrEqualTo(1600),
        );

        final img = PngEditorImage(
          id: 1,
          assetCache: AssetCache(),
          extension: '.jpg',
          imageProvider: MemoryImage(_k1x1Png),
          pageIndex: 0,
          pageSize: const Size(1000, 1400),
          onMoveImage: null,
          onDeleteImage: null,
          onMiscChange: null,
          dstRect: const Rect.fromLTWH(0, 0, 500, 500),
          srcRect: const Rect.fromLTWH(0, 0, 1, 1),
          naturalSize: const Size(1, 1),
          isThumbnail: false,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => img.buildImageWidget(
                context: context,
                overrideBoxFit: null,
                isBackground: false,
                invert: false,
              ),
            ),
          ),
        );

        final imageWidget = tester.widget<Image>(find.byType(Image));
        expect(imageWidget.image, isNot(isA<ResizeImage>()));
        expect(imageWidget.filterQuality, equals(FilterQuality.high));
      },
    );

    testWidgets(
      '#10 InnerCanvas stacks QuillEditor text layer above placed CanvasImage photos',
      (tester) async {
        final page = EditorPage(size: const Size(400, 600));
        page.images.add(
          PngEditorImage(
            id: 7,
            assetCache: AssetCache(),
            extension: '.jpg',
            imageProvider: MemoryImage(_k1x1Png),
            pageIndex: 0,
            pageSize: page.size,
            onMoveImage: null,
            onDeleteImage: null,
            onMiscChange: null,
            dstRect: const Rect.fromLTWH(20, 20, 200, 200),
            srcRect: const Rect.fromLTWH(0, 0, 1, 1),
            naturalSize: const Size(1, 1),
            newImage: false,
          ),
        );
        final coreInfo = EditorCoreInfo(filePath: '/test_layer')..pages = [page];

        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              localizationsDelegates:
                  FlutterQuillLocalizations.localizationsDelegates,
              supportedLocales: const [Locale('en')],
              home: Scaffold(
                body: InnerCanvas(
                  pageIndex: 0,
                  width: 400,
                  height: 600,
                  textEditing: true,
                  coreInfo: coreInfo,
                  currentStroke: null,
                  currentStrokeDetectedShape: null,
                  currentSelection: null,
                  currentToolIsSelect: false,
                  currentScale: 1.0,
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        // Find the Stack containing both CanvasImage and the Positioned QuillEditor
        final stacks = tester.widgetList<Stack>(find.byType(Stack));
        Stack? contentStack;
        for (final s in stacks) {
          final hasImage = s.children.any((w) => w is CanvasImage);
          final hasPositioned = s.children.any((w) => w is Positioned);
          if (hasImage && hasPositioned) {
            contentStack = s;
            break;
          }
        }
        expect(contentStack, isNotNull);
        final imageIdx = contentStack!.children.indexWhere(
          (w) => w is CanvasImage,
        );
        final textIdx = contentStack.children.indexWhere(
          (w) => w is Positioned,
        );
        expect(textIdx, greaterThan(imageIdx));
      },
    );

    testWidgets(
      '#12 & #13 Oversized CanvasImage handle outside page rect is hittable and draggable via outer DeferredPointerHandler',
      (tester) async {
        tester.view.physicalSize = const Size(900, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final page = EditorPage(size: const Size(300, 300));
        // Oversized image protruding 100px past the right & bottom of the 300x300 page
        final img = PngEditorImage(
          id: 99,
          assetCache: AssetCache(),
          extension: '.jpg',
          imageProvider: MemoryImage(_k1x1Png),
          pageIndex: 0,
          pageSize: page.size,
          onMoveImage: null,
          onDeleteImage: null,
          onMiscChange: null,
          dstRect: const Rect.fromLTWH(50, 50, 350, 350),
          srcRect: const Rect.fromLTWH(0, 0, 1, 1),
          naturalSize: const Size(1, 1),
          newImage: true,
        );
        page.images.add(img);
        final coreInfo = EditorCoreInfo(filePath: '/test_oversized')
          ..pages = [page];

        // Mount InnerCanvas inside a larger viewport with CanvasDeferredPointerScope
        // + DeferredPointerHandler (mirroring CanvasGestureDetector).
        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              localizationsDelegates:
                  FlutterQuillLocalizations.localizationsDelegates,
              supportedLocales: const [Locale('en')],
              home: Scaffold(
                body: CanvasDeferredPointerScope(
                  child: DeferredPointerHandler(
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Padding(
                        padding: const EdgeInsets.all(100),
                        child: InnerCanvas(
                          pageIndex: 0,
                          width: 300,
                          height: 300,
                          textEditing: false,
                          coreInfo: coreInfo,
                          currentStroke: null,
                          currentStrokeDetectedShape: null,
                          currentSelection: null,
                          currentToolIsSelect: true,
                          currentScale: 1.0,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        // Hit-test helper works for image body & handles
        expect(CanvasImage.hitTestImage(img, const Offset(150, 150)), isTrue);
        expect(CanvasImage.hitTestImage(img, const Offset(10, 10)), isFalse);

        // Bottom-right handle is at page-local (50+350, 50+350) = (400, 400),
        // which is 100px OUTSIDE the 300x300 page rect!
        // In screen coords (with 100px padding), that is (500, 500).
        // Drag inward to shrink the oversized image back down via its out-of-page handle.
        final initialWidth = img.dstRect.width;
        final gesture = await tester.startGesture(const Offset(500, 500));
        await gesture.moveBy(const Offset(-60, -60));
        await gesture.up();
        await tester.pump();

        expect(img.dstRect.width, lessThan(initialWidth - 10));
      },
    );
  });
}
