import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/data/editor/editor_core_info.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/editor/sdocx_reader.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/tools/highlighter.dart';
import 'package:saber/i18n/evoru_extra_strings.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:saber/pages/editor/editor.dart';
import 'package:sbn/has_size.dart';
import 'package:sbn/tool_id.dart';

/// Converts parsed Samsung Notes [SdocxDocument] instances into native Evoru
/// [EditorCoreInfo] notebooks (`.sbn2`, `sbnVersion == 19`).
abstract final class SdocxImporter {
  /// Maps a Samsung Notes pen class name (from `note.note` string table) to the
  /// closest native Evoru [ToolId].
  static ToolId mapPenType(String penName, {int legacyPenType = 0}) {
    final lower = penName.toLowerCase();
    if (lower.contains('marker') || lower.contains('highlighter')) {
      return .highlighter;
    }
    if (lower.contains('pencil')) {
      return .pencil;
    }
    if (lower.contains('ballpoint') ||
        lower.contains('inkpen') ||
        lower.contains('roller')) {
      return .ballpointPen;
    }
    if (lower.contains('fountain') ||
        lower.contains('calligraphy') ||
        lower.contains('brush')) {
      return .fountainPen;
    }
    // Fallback heuristic if string table was omitted and only legacyPenType exists.
    if (lower.isEmpty && legacyPenType == 2) {
      return .highlighter;
    }
    return .fountainPen;
  }

  /// Resolves the Evoru [Color] for an imported Samsung stroke, ensuring
  /// highlighters keep proper translucency so ink beneath stays readable.
  static Color resolveStrokeColor(int argb, ToolId toolId) {
    final alpha = (argb >> 24) & 0xFF;
    final rgb = argb & 0x00FFFFFF;
    if (toolId == .highlighter) {
      final effectiveAlpha = alpha >= 0xE0 || alpha == 0
          ? Highlighter.alpha
          : alpha.clamp(40, 160);
      return Color((effectiveAlpha << 24) | rgb);
    }
    final effectiveAlpha = alpha == 0 ? 0xFF : alpha;
    return Color((effectiveAlpha << 24) | rgb);
  }

  /// Builds a native editable [EditorCoreInfo] (`.sbn2` v19) from [doc].
  static EditorCoreInfo toEditorCoreInfo(
    SdocxDocument doc, {
    required String filePath,
  }) {
    final coreInfo = EditorCoreInfo.fromJson(
      const {'v': EditorCoreInfo.sbnVersion, 'p': 'none'},
      filePath: filePath,
      onlyFirstPage: false,
    )..backgroundColor = null;
    // EditorCoreInfo.fromJson initializes one blank page when `z` is omitted;
    // replace it cleanly with the imported Samsung Notes pages.
    for (final existing in coreInfo.pages) {
      existing.dispose();
    }
    coreInfo.pages.clear();

    final sourcePages = doc.pages.isNotEmpty
        ? doc.pages
        : [
            const SdocxPage(
              pageId: 'page_0',
              width: SdocxReader.defaultPageWidth,
              height: SdocxReader.defaultPageHeight,
              strokes: [],
              textBlocks: [],
            ),
          ];

    final mediaByPage = <int, List<SdocxMediaAsset>>{};
    for (final asset in doc.mediaAssets) {
      final targetPage = asset.pageIndex.clamp(0, sourcePages.length - 1);
      mediaByPage.putIfAbsent(targetPage, () => []).add(asset);
    }

    for (var pageIndex = 0; pageIndex < sourcePages.length; pageIndex++) {
      final srcPage = sourcePages[pageIndex];
      final srcWidth = srcPage.width > 0
          ? srcPage.width.toDouble()
          : SdocxReader.defaultPageWidth.toDouble();
      final srcHeight = srcPage.height > 0
          ? srcPage.height.toDouble()
          : srcWidth * 1.4;

      final scale = EditorPage.defaultWidth / srcWidth;
      var targetHeight = (srcHeight * scale).clamp(400.0, 4000.0);

      // Expand page height slightly if Samsung infinite/long-page ink overflows
      // below the header height, capped cleanly to avoid huge canvases.
      var maxStrokeY = 0.0;
      for (final s in srcPage.strokes) {
        for (final pt in s.points) {
          final scaledY = pt.y * scale;
          if (scaledY > maxStrokeY) maxStrokeY = scaledY;
        }
      }
      if (maxStrokeY + 40.0 > targetHeight) {
        targetHeight = (maxStrokeY + 40.0).clamp(targetHeight, 4000.0);
      }

      final pageSize = Size(EditorPage.defaultWidth, targetHeight);
      final quill = _buildQuillForPage(srcPage.textBlocks);
      final editorPage = EditorPage(size: pageSize, quill: quill);
      final hasSize = HasSize(pageSize);

      for (final srcStroke in srcPage.strokes) {
        final stroke = _convertStroke(
          srcStroke,
          scale: scale,
          pageIndex: pageIndex,
          page: hasSize,
        );
        if (stroke != null) {
          editorPage.insertStroke(stroke);
        }
      }

      final pageMedia = mediaByPage[pageIndex] ?? const <SdocxMediaAsset>[];
      _attachMediaAssets(
        coreInfo: coreInfo,
        editorPage: editorPage,
        pageIndex: pageIndex,
        pageSize: pageSize,
        assets: pageMedia,
      );

      coreInfo.pages.add(editorPage);
    }

    return coreInfo;
  }

  /// Parses raw `.sdocx` [bytes], converts to native `.sbn2` v19, writes the
  /// note plus any sidecar media assets to [FileManager], and returns the
  /// imported file path (without `.sbn2` extension).
  static Future<String> importBytesToFile(
    Uint8List bytes, {
    required String suggestedName,
    String? parentDir,
    bool awaitWrite = true,
  }) async {
    final doc = SdocxReader.parse(bytes);
    final rawName = doc.title.trim().isNotEmpty ? doc.title.trim() : suggestedName;
    final sanitizedName = sanitizeNoteName(rawName);
    final importedPath = await FileManager.suffixFilePathToMakeItUnique(
      '${parentDir ?? '/'}$sanitizedName',
      intendedExtension: Editor.extension,
    );

    final coreInfo = toEditorCoreInfo(doc, filePath: importedPath);
    try {
      final (bsonBytes, assets) = coreInfo.saveToBinary(currentPageIndex: 0);
      final writeFutures = <Future>[
        FileManager.writeFile(
          importedPath + Editor.extension,
          bsonBytes,
          awaitWrite: awaitWrite,
        ),
      ];

      for (var i = 0; i < assets.length; i++) {
        final assetBytes = await assets.getBytes(i);
        writeFutures.add(
          FileManager.writeFile(
            '$importedPath${Editor.extension}.$i',
            assetBytes,
            awaitWrite: awaitWrite,
          ),
        );
      }

      await Future.wait(writeFutures);
    } finally {
      coreInfo.dispose();
    }

    return importedPath;
  }

  /// Returns a localized user-facing error message for [error].
  static String localizedErrorMessage(SdocxImportError error) => switch (error) {
    SdocxImportError.encryptedOrLocked => EvoruExtraStrings.sdocxEncryptedError,
    SdocxImportError.notSdocx => EvoruExtraStrings.sdocxNotValidError,
    SdocxImportError.corrupted => EvoruExtraStrings.sdocxCorruptedError,
    SdocxImportError.empty => EvoruExtraStrings.sdocxEmptyError,
  };

  /// Sanitizes a note title/filename for Evoru's local storage.
  static String sanitizeNoteName(String name) {
    var clean = name.replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_').trim();
    if (clean.length > 80) {
      clean = clean.substring(0, 80).trim();
    }
    if (clean.isEmpty || clean == '.' || clean == '..') {
      return t.editor.untitled;
    }
    return clean;
  }

  static Stroke? _convertStroke(
    SdocxStroke src, {
    required double scale,
    required int pageIndex,
    required HasSize page,
  }) {
    if (src.points.isEmpty) return null;

    final toolId = mapPenType(
      src.penName,
      legacyPenType: src.legacyPenType,
    );
    final pressureEnabled = toolId != .highlighter;
    final color = resolveStrokeColor(src.argb, toolId);
    final scaledSize = (src.width * scale).clamp(1.0, 120.0);

    var minP = 1.0;
    var maxP = 0.0;
    for (final pt in src.points) {
      if (pt.pressure < minP) minP = pt.pressure;
      if (pt.pressure > maxP) maxP = pt.pressure;
    }
    final hasRealPressure = pressureEnabled && (maxP - minP) > 0.02;

    final options = StrokeOptions(
      size: scaledSize,
      thinning: toolId == .highlighter
          ? 0.0
          : toolId == .ballpointPen
          ? 0.25
          : 0.45,
      smoothing: 0.15,
      streamline: 0.18,
      isComplete: true,
      simulatePressure: pressureEnabled && !hasRealPressure,
      start: StrokeEndOptions.start(taperEnabled: false, cap: true),
      end: StrokeEndOptions.end(taperEnabled: false, cap: true),
    );

    final stroke = Stroke(
      color: color,
      pressureEnabled: pressureEnabled,
      options: options,
      pageIndex: pageIndex,
      page: page,
      toolId: toolId,
    );

    for (final pt in src.points) {
      stroke.points.add(
        PointVector(
          pt.x * scale,
          pt.y * scale,
          pressureEnabled ? pt.pressure.clamp(0.0, 1.0) : 0.5,
        ),
      );
    }

    // Ensure single-point taps render cleanly as a dot instead of being dropped.
    if (stroke.points.length == 1) {
      final only = stroke.points.first;
      stroke.points.add(
        PointVector(only.x + 0.1, only.y + 0.1, only.pressure ?? 0.5),
      );
    }

    return stroke;
  }

  static QuillStruct _buildQuillForPage(List<SdocxTextBlock> blocks) {
    final texts = blocks
        .map((b) => b.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();
    if (texts.isEmpty) {
      return QuillStruct(
        controller: QuillController.basic(),
        focusNode: FocusNode(debugLabel: 'Quill Focus Node'),
      );
    }
    final doc = Document()..insert(0, texts.join('\n\n'));
    return QuillStruct(
      controller: QuillController(
        document: doc,
        selection: const TextSelection.collapsed(offset: 0),
      ),
      focusNode: FocusNode(debugLabel: 'Quill Focus Node'),
    );
  }

  static void _attachMediaAssets({
    required EditorCoreInfo coreInfo,
    required EditorPage editorPage,
    required int pageIndex,
    required Size pageSize,
    required List<SdocxMediaAsset> assets,
  }) {
    var stackY = 48.0;
    for (final asset in assets) {
      if (asset.isPdf) {
        final pdfImg = PdfEditorImage(
          id: coreInfo.nextImageId++,
          assetCache: coreInfo.assetCache,
          pdfBytes: asset.bytes,
          pdfFile: null,
          pdfPage: 0,
          pageIndex: pageIndex,
          pageSize: pageSize,
          invertible: false,
          onMoveImage: null,
          onDeleteImage: null,
          onMiscChange: null,
          newImage: false,
          dstRect: Rect.fromLTWH(0, 0, pageSize.width, pageSize.height),
          naturalSize: pageSize,
        );
        editorPage.images.add(pdfImg);
      } else {
        final imgW = min(640.0, pageSize.width * 0.64);
        final imgH = min(440.0, pageSize.height * 0.35);
        final left = (pageSize.width - imgW) / 2;
        final top = stackY
            .clamp(24.0, max(24.0, pageSize.height - imgH - 24.0))
            .toDouble();
        stackY += imgH + 24.0;

        final pngImg = PngEditorImage(
          id: coreInfo.nextImageId++,
          assetCache: coreInfo.assetCache,
          extension: asset.extension,
          imageProvider: MemoryImage(asset.bytes),
          pageIndex: pageIndex,
          pageSize: pageSize,
          invertible: false,
          onMoveImage: null,
          onDeleteImage: null,
          onMiscChange: null,
          newImage: false,
          dstRect: Rect.fromLTWH(left, top, imgW, imgH),
          srcRect: .zero,
          naturalSize: .zero,
        );
        editorPage.images.add(pngImg);
      }
    }
  }
}
