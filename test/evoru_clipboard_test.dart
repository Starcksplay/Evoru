import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_asset_cache.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/components/whiteboard/infinite_whiteboard_model.dart';
import 'package:saber/data/editor/evoru_clipboard.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/tools/select.dart';
import 'package:saber/i18n/evoru_extra_strings.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:sbn/tool_id.dart';

final _kSamplePng = Uint8List.fromList(const [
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

Stroke _makeStroke(EditorPage page, int pageIndex) {
  final s = Stroke(
    color: Colors.blue,
    pressureEnabled: false,
    options: StrokeOptions(size: 5, isComplete: true),
    pageIndex: pageIndex,
    page: page,
    toolId: ToolId.fountainPen,
  )
    ..addPoint(const Offset(100, 100))
    ..addPoint(const Offset(180, 140))
    ..addPoint(const Offset(220, 180));
  return s;
}

List<EditableLine> _makeTable(String linkId, {Offset origin = Offset.zero}) {
  return [
    EditableLine(
      id: '${linkId}_v1',
      start: origin + const Offset(100, 100),
      end: origin + const Offset(100, 260),
      color: Colors.black,
      strokeWidth: 3,
    )..linkId = linkId,
    EditableLine(
      id: '${linkId}_v2',
      start: origin + const Offset(260, 100),
      end: origin + const Offset(260, 260),
      color: Colors.black,
      strokeWidth: 3,
    )..linkId = linkId,
    EditableLine(
      id: '${linkId}_h1',
      start: origin + const Offset(100, 140),
      end: origin + const Offset(260, 140),
      color: Colors.black,
      strokeWidth: 3,
    )..linkId = linkId,
    EditableLine(
      id: '${linkId}_h2',
      start: origin + const Offset(100, 220),
      end: origin + const Offset(260, 220),
      color: Colors.black,
      strokeWidth: 3,
    )..linkId = linkId,
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    EvoruClipboard.instance.clear();
  });

  tearDown(() {
    EvoruClipboard.instance.clear();
  });

  group('EvoruClipboard cross-notebook Copy/Paste (#6)', () {
    test('cross-note stroke + shape + table roundtrip centers on target and remaps linkIds', () async {
      final srcPage = EditorPage(size: const Size(1000, 1400));
      final dstPage = EditorPage(size: const Size(1000, 1400));
      final stroke = _makeStroke(srcPage, 2);
      final srcTable = _makeTable('table_src');

      expect(EvoruClipboard.instance.hasContent.value, isFalse);
      final status = await EvoruClipboard.instance.copy(
        strokes: [stroke],
        shapes: srcTable,
      );
      expect(status, ClipboardCopyStatus.ok);
      expect(EvoruClipboard.instance.hasContent.value, isTrue);

      // Destination already has a table at the exact target center with the same linkId name.
      final dstCtrl = EditableShapesController();
      final existingDstTable = _makeTable(
        'table_src',
        origin: const Offset(320, 420),
      );
      for (final s in existingDstTable) {
        dstCtrl.addShape(s);
      }

      // Paste #1 centered on (500, 600) in destination notebook page 0.
      final pasted1 = EvoruClipboard.instance.materialize(
        targetCenter: const Offset(500, 600),
        pageIndex: 0,
        page: dstPage,
        includeImages: true,
        clampToPageBounds: const Rect.fromLTWH(0, 0, 1000, 1400),
      );
      expect(pasted1, isNotNull);
      expect(pasted1!.strokes, hasLength(1));
      expect(pasted1.strokes.first.pageIndex, 0);
      expect(pasted1.shapes, hasLength(4));

      // Every pasted shape has a fresh ID and a brand-new unique table linkId.
      final pastedLink1 = pasted1.shapes.first.linkId!;
      expect(pastedLink1.startsWith('table_'), isTrue);
      expect(pastedLink1, isNot('table_src'));
      expect(pasted1.shapes.every((s) => s.linkId == pastedLink1), isTrue);
      for (final sh in pasted1.shapes) {
        expect(srcTable.any((o) => o.id == sh.id), isFalse);
        dstCtrl.addShape(sh);
      }

      // Destination table & pasted table stay strictly separate.
      expect(dstCtrl.dragGroupOf(existingDstTable.first), hasLength(4));
      expect(dstCtrl.dragGroupOf(pasted1.shapes.first), hasLength(4));

      // Centered around targetCenter (500, 600).
      final pastedBounds = Select.computeSelectionBounds(
        SelectResult(
          pageIndex: 0,
          strokes: pasted1.strokes,
          images: const [],
          shapes: pasted1.shapes,
          path: Path(),
          pageIndexStart: 0,
        ),
      );
      expect(pastedBounds.center.dx, closeTo(500, 1.0));
      expect(pastedBounds.center.dy, closeTo(600, 1.0));

      // Paste #2 from same clipboard produces yet another distinct linkId.
      final pasted2 = EvoruClipboard.instance.materialize(
        targetCenter: const Offset(700, 900),
        pageIndex: 0,
        page: dstPage,
      );
      expect(pasted2, isNotNull);
      final pastedLink2 = pasted2!.shapes.first.linkId!;
      expect(pastedLink2, isNot(pastedLink1));
      expect(pastedLink2, isNot('table_src'));

      dstCtrl.dispose();
    });

    test('image bytes are deep-copied so deleting source file or mutating buffer never breaks pasted copies', () async {
      final tempDir = await Directory.systemTemp.createTemp('evoru_clip_img_');
      try {
        final srcFile = File('${tempDir.path}/source_photo.png');
        await srcFile.writeAsBytes(_kSamplePng);
        final mutableMemBytes = Uint8List.fromList(_kSamplePng);

        final fileBackedImg = PngEditorImage(
          id: 1,
          assetCache: AssetCache(),
          extension: '.png',
          imageProvider: FileImage(srcFile),
          pageIndex: 0,
          pageSize: const Size(1000, 1400),
          onMoveImage: null,
          onDeleteImage: null,
          onMiscChange: null,
          dstRect: const Rect.fromLTWH(50, 50, 200, 150),
          srcRect: const Rect.fromLTWH(0, 0, 1, 1),
          naturalSize: const Size(1, 1),
          newImage: false,
        );
        final memBackedImg = PngEditorImage(
          id: 2,
          assetCache: AssetCache(),
          extension: '.png',
          imageProvider: MemoryImage(mutableMemBytes),
          pageIndex: 0,
          pageSize: const Size(1000, 1400),
          onMoveImage: null,
          onDeleteImage: null,
          onMiscChange: null,
          dstRect: const Rect.fromLTWH(300, 50, 200, 150),
          srcRect: const Rect.fromLTWH(0, 0, 1, 1),
          naturalSize: const Size(1, 1),
          newImage: false,
        );

        final status = await EvoruClipboard.instance.copy(
          strokes: const [],
          shapes: const [],
          images: [fileBackedImg, memBackedImg],
        );
        expect(status, ClipboardCopyStatus.ok);

        // Delete source notebook's file on disk and corrupt the original memory buffer!
        await srcFile.delete();
        expect(srcFile.existsSync(), isFalse);
        mutableMemBytes.fillRange(0, mutableMemBytes.length, 0);

        final dstPage = EditorPage(size: const Size(1000, 1400));
        var nextId = 100;
        final pasted = EvoruClipboard.instance.materialize(
          targetCenter: const Offset(500, 700),
          pageIndex: 0,
          page: dstPage,
          includeImages: true,
          allocateImageId: () => nextId++,
        );
        expect(pasted, isNotNull);
        expect(pasted!.images, hasLength(2));
        expect(pasted.images[0].id, 100);
        expect(pasted.images[1].id, 101);
        for (final img in pasted.images.cast<PngEditorImage>()) {
          expect(img.imageProvider, isA<MemoryImage>());
          expect((img.imageProvider as MemoryImage).bytes, equals(_kSamplePng));
        }

        // Infinite Whiteboard skips incompatible images gracefully.
        final wbPaste = EvoruClipboard.instance.materialize(
          targetCenter: const Offset(-200, 350),
          pageIndex: 0,
          page: InfiniteWhiteboardDocument.virtualPage,
          includeImages: false,
        );
        expect(wbPaste, isNotNull);
        expect(wbPaste!.images, isEmpty);
        expect(wbPaste.skippedImageCount, 2);
      } finally {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      }
    });

    test('size guard rejects oversized image selection without clobbering existing clipboard', () async {
      final srcPage = EditorPage(size: const Size(1000, 1400));
      final existingStroke = _makeStroke(srcPage, 0);
      expect(
        await EvoruClipboard.instance.copy(
          strokes: [existingStroke],
          shapes: const [],
        ),
        ClipboardCopyStatus.ok,
      );

      final img = PngEditorImage(
        id: 5,
        assetCache: AssetCache(),
        extension: '.png',
        imageProvider: MemoryImage(_kSamplePng),
        pageIndex: 0,
        pageSize: const Size(1000, 1400),
        onMoveImage: null,
        onDeleteImage: null,
        onMiscChange: null,
        dstRect: const Rect.fromLTWH(0, 0, 100, 100),
        srcRect: const Rect.fromLTWH(0, 0, 1, 1),
        naturalSize: const Size(1, 1),
        newImage: false,
      );

      final status = await EvoruClipboard.instance.copy(
        strokes: const [],
        shapes: const [],
        images: [img],
        maxBytesOverride: 10,
      );
      expect(status, ClipboardCopyStatus.tooLarge);
      // Previous clipboard entry stays intact.
      expect(EvoruClipboard.instance.hasContent.value, isTrue);
      final pasted = EvoruClipboard.instance.materialize(
        targetCenter: const Offset(200, 200),
        pageIndex: 0,
        page: srcPage,
      );
      expect(pasted!.strokes, hasLength(1));
    });

    test('A4 <-> Infinite Whiteboard roundtrip works cleanly across coordinate spaces', () async {
      final srcPage = EditorPage(size: const Size(1000, 1400));
      final stroke = _makeStroke(srcPage, 0);
      final table = _makeTable('table_a4');
      final img = PngEditorImage(
        id: 9,
        assetCache: AssetCache(),
        extension: '.png',
        imageProvider: MemoryImage(_kSamplePng),
        pageIndex: 0,
        pageSize: const Size(1000, 1400),
        onMoveImage: null,
        onDeleteImage: null,
        onMiscChange: null,
        dstRect: const Rect.fromLTWH(50, 50, 120, 120),
        srcRect: const Rect.fromLTWH(0, 0, 1, 1),
        naturalSize: const Size(1, 1),
        newImage: false,
      );

      expect(
        await EvoruClipboard.instance.copy(
          strokes: [stroke],
          shapes: table,
          images: [img],
        ),
        ClipboardCopyStatus.ok,
      );

      // Paste A4 -> Infinite Whiteboard at negative world coords (-500, -300).
      final wbResult = EvoruClipboard.instance.materialize(
        targetCenter: const Offset(-500, -300),
        pageIndex: 0,
        page: InfiniteWhiteboardDocument.virtualPage,
        includeImages: false,
      );
      expect(wbResult, isNotNull);
      expect(wbResult!.strokes, hasLength(1));
      expect(wbResult.shapes, hasLength(4));
      expect(wbResult.images, isEmpty);
      expect(wbResult.skippedImageCount, 1);

      // Copy from Infinite Whiteboard -> Paste into A4 page centered at (500, 700).
      expect(
        await EvoruClipboard.instance.copy(
          strokes: wbResult.strokes,
          shapes: wbResult.shapes,
        ),
        ClipboardCopyStatus.ok,
      );
      final a4Result = EvoruClipboard.instance.materialize(
        targetCenter: const Offset(500, 700),
        pageIndex: 0,
        page: srcPage,
        includeImages: true,
        clampToPageBounds: const Rect.fromLTWH(0, 0, 1000, 1400),
      );
      expect(a4Result, isNotNull);
      expect(a4Result!.strokes, hasLength(1));
      expect(a4Result.shapes, hasLength(4));
      expect(a4Result.shapes.first.linkId, isNot(wbResult.shapes.first.linkId));
    });

    test('all AppLocale.values have non-empty EvoruExtraStrings translations', () async {
      final prev = LocaleSettings.currentLocale;
      try {
        expect(AppLocale.values.length, greaterThanOrEqualTo(28));
        for (final locale in AppLocale.values) {
          await LocaleSettings.setLocale(locale);
          expect(EvoruExtraStrings.copy.trim(), isNotEmpty, reason: 'copy $locale');
          expect(EvoruExtraStrings.paste.trim(), isNotEmpty, reason: 'paste $locale');
          expect(EvoruExtraStrings.copiedToClipboard.trim(), isNotEmpty, reason: 'copied $locale');
          expect(EvoruExtraStrings.clipboardTooLarge.trim(), isNotEmpty, reason: 'tooLarge $locale');
          expect(EvoruExtraStrings.clipboardSkippedImagesWhiteboard.trim(), isNotEmpty, reason: 'skipImg $locale');
          expect(EvoruExtraStrings.alwaysShowImageLockTitle.trim(), isNotEmpty, reason: 'lockTitle $locale');
          expect(EvoruExtraStrings.alwaysShowImageLockSubtitle.trim(), isNotEmpty, reason: 'lockSub $locale');
          expect(EvoruExtraStrings.exportMenuTitle.trim(), isNotEmpty, reason: 'export $locale');
          expect(EvoruExtraStrings.mergeSelectedInOneImage.trim(), isNotEmpty, reason: 'mergePng $locale');
          expect(EvoruExtraStrings.trashRetentionTitle.trim(), isNotEmpty, reason: 'trashTitle $locale');
        }
      } finally {
        await LocaleSettings.setLocale(prev);
      }
    });
  });
}
