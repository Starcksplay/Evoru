import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/_asset_cache.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/data/editor/editor_core_info.dart';
import 'package:saber/data/tools/select.dart';
import 'package:sbn/has_size.dart';

enum ClipboardCopyStatus { ok, empty, tooLarge }

class EvoruClipboardPasteResult {
  const new({
    required this.strokes,
    required this.shapes,
    required this.images,
    required this.skippedImageCount,
  });

  final List<Stroke> strokes;
  final List<EditableShape> shapes;
  final List<EditorImage> images;
  final int skippedImageCount;

  bool get isEmpty => strokes.isEmpty && shapes.isEmpty && images.isEmpty;
}

class _CopiedImageEntry {
  const new({
    required this.kind,
    required this.extension,
    this.bytes,
    this.svgString,
    this.pdfPage = 0,
    required this.dstRect,
    required this.srcRect,
    required this.naturalSize,
    required this.rotation,
    required this.invertible,
    required this.backgroundFit,
  });

  final _CopiedImageKind kind;
  final String extension;
  final Uint8List? bytes;
  final String? svgString;
  final int pdfPage;
  final Rect dstRect;
  final Rect srcRect;
  final Size naturalSize;
  final double rotation;
  final bool invertible;
  final BoxFit backgroundFit;
}

enum _CopiedImageKind { raster, pdf, svg }

class _CopiedPayload {
  const new({
    required this.strokesJson,
    required this.shapesJson,
    required this.images,
  });

  final List<Map<String, dynamic>> strokesJson;
  final List<Map<String, dynamic>> shapesJson;
  final List<_CopiedImageEntry> images;
}

/// Lightweight in-memory cross-notebook clipboard for Evoru.
///
/// Serializes selected [Stroke]s, [EditableShape]s, and [EditorImage]s (with
/// deep-copied raw image bytes so deleting or modifying the source notebook
/// never affects pasted copies). On paste, every shape gets a brand-new unique
/// ID and every table/arrow `linkId` is remapped to a fresh unique `linkId`.
class EvoruClipboard {
  new _();

  static final instance = EvoruClipboard._();

  /// Maximum total raw image bytes stored in the in-memory clipboard (32 MB).
  static const maxTotalImageBytes = 32 * 1024 * 1024;

  /// Reactive flag indicating whether the clipboard currently holds items.
  final hasContent = ValueNotifier<bool>(false);

  _CopiedPayload? _payload;

  bool get isEmpty => _payload == null;

  void clear() {
    _payload = null;
    if (hasContent.value) {
      hasContent.value = false;
    }
  }

  /// Copies the given selection into memory.
  ///
  /// Returns [ClipboardCopyStatus.tooLarge] (without overwriting any existing
  /// clipboard entry) if copied image assets exceed [maxTotalImageBytes].
  Future<ClipboardCopyStatus> copy({
    required List<Stroke> strokes,
    required List<EditableShape> shapes,
    List<EditorImage> images = const [],
    @visibleForTesting int? maxBytesOverride,
  }) async {
    if (strokes.isEmpty && shapes.isEmpty && images.isEmpty) {
      return ClipboardCopyStatus.empty;
    }

    final maxBytes = maxBytesOverride ?? maxTotalImageBytes;
    var totalImageBytes = 0;
    final copiedImages = <_CopiedImageEntry>[];

    for (final img in images) {
      if (img is PngEditorImage) {
        final provider = img.imageProvider;
        Uint8List? rawBytes;
        if (provider is MemoryImage) {
          if (totalImageBytes + provider.bytes.length > maxBytes) {
            return ClipboardCopyStatus.tooLarge;
          }
          rawBytes = Uint8List.fromList(provider.bytes);
        } else if (provider is FileImage) {
          final file = provider.file;
          if (!file.existsSync()) continue;
          final fileLen = file.lengthSync();
          if (totalImageBytes + fileLen > maxBytes) {
            return ClipboardCopyStatus.tooLarge;
          }
          rawBytes = Uint8List.fromList(await file.readAsBytes());
        }
        if (rawBytes == null || rawBytes.isEmpty) continue;
        totalImageBytes += rawBytes.length;
        copiedImages.add(
          _CopiedImageEntry(
            kind: _CopiedImageKind.raster,
            extension: img.extension,
            bytes: rawBytes,
            dstRect: img.dstRect,
            srcRect: img.srcRect,
            naturalSize: img.naturalSize,
            rotation: img.rotation,
            invertible: img.invertible,
            backgroundFit: img.backgroundFit,
          ),
        );
      } else if (img is PdfEditorImage) {
        Uint8List? rawBytes;
        if (img.pdfBytes != null && img.pdfBytes!.isNotEmpty) {
          if (totalImageBytes + img.pdfBytes!.length > maxBytes) {
            return ClipboardCopyStatus.tooLarge;
          }
          rawBytes = Uint8List.fromList(img.pdfBytes!);
        } else if (img.pdfFile != null && img.pdfFile!.existsSync()) {
          final fileLen = img.pdfFile!.lengthSync();
          if (totalImageBytes + fileLen > maxBytes) {
            return ClipboardCopyStatus.tooLarge;
          }
          rawBytes = Uint8List.fromList(await img.pdfFile!.readAsBytes());
        }
        if (rawBytes == null || rawBytes.isEmpty) continue;
        totalImageBytes += rawBytes.length;
        copiedImages.add(
          _CopiedImageEntry(
            kind: _CopiedImageKind.pdf,
            extension: img.extension,
            bytes: rawBytes,
            pdfPage: img.pdfPage,
            dstRect: img.dstRect,
            srcRect: img.srcRect,
            naturalSize: img.naturalSize,
            rotation: img.rotation,
            invertible: img.invertible,
            backgroundFit: img.backgroundFit,
          ),
        );
      } else if (img is SvgEditorImage) {
        String? svgText;
        final loader = img.svgLoader;
        if (loader is SvgStringLoader) {
          svgText = loader.provideSvg(null);
        } else if (loader is SvgFileLoader && loader.file.existsSync()) {
          final fileLen = loader.file.lengthSync();
          if (totalImageBytes + fileLen > maxBytes) {
            return ClipboardCopyStatus.tooLarge;
          }
          svgText = await loader.file.readAsString();
        }
        if (svgText == null || svgText.isEmpty) continue;
        final encodedLen = utf8.encode(svgText).length;
        if (totalImageBytes + encodedLen > maxBytes) {
          return ClipboardCopyStatus.tooLarge;
        }
        totalImageBytes += encodedLen;
        copiedImages.add(
          _CopiedImageEntry(
            kind: _CopiedImageKind.svg,
            extension: img.extension,
            svgString: svgText,
            dstRect: img.dstRect,
            srcRect: img.srcRect,
            naturalSize: img.naturalSize,
            rotation: img.rotation,
            invertible: img.invertible,
            backgroundFit: img.backgroundFit,
          ),
        );
      }
    }

    // Stroke.toJson() already builds a fresh snapshot map containing immutable
    // BsonBinary point records (so it must not be passed through dart:convert jsonEncode).
    final strokesJson = <Map<String, dynamic>>[
      for (final s in strokes) s.toJson(),
    ];
    final shapesJson = <Map<String, dynamic>>[
      for (final sh in shapes)
        Map<String, dynamic>.from(jsonDecode(jsonEncode(sh.toJson())) as Map),
    ];

    if (strokesJson.isEmpty && shapesJson.isEmpty && copiedImages.isEmpty) {
      return ClipboardCopyStatus.empty;
    }

    _payload = _CopiedPayload(
      strokesJson: strokesJson,
      shapesJson: shapesJson,
      images: copiedImages,
    );
    hasContent.value = true;
    return ClipboardCopyStatus.ok;
  }

  /// Materializes a brand-new independent copy of the clipboard contents
  /// centered on [targetCenter].
  ///
  /// - Every pasted shape receives a fresh unique ID and every copied table or
  ///   arrow `linkId` is remapped to a fresh unique `linkId`.
  /// - Every pasted image receives a freshly cloned byte buffer.
  /// - When [includeImages] is false (e.g. Infinite Whiteboard), incompatible
  ///   image items are skipped gracefully and counted in
  ///   [EvoruClipboardPasteResult.skippedImageCount].
  EvoruClipboardPasteResult? materialize({
    required Offset targetCenter,
    required int pageIndex,
    required HasSize page,
    bool includeImages = true,
    Rect? clampToPageBounds,
    int Function()? allocateImageId,
    AssetCache? assetCache,
    Size? pageSize,
    void Function(EditorImage, Rect)? onMoveImage,
    void Function(EditorImage)? onDeleteImage,
    void Function()? onMiscChange,
    VoidCallback? onImageLoad,
  }) {
    final payload = _payload;
    if (payload == null) return null;

    final strokes = <Stroke>[];
    for (final raw in payload.strokesJson) {
      final copyJson = Map<String, dynamic>.of(raw);
      copyJson['i'] = pageIndex;
      final stroke = Stroke.fromJson(
        copyJson,
        fileVersion: EditorCoreInfo.sbnVersion,
        pageIndex: pageIndex,
        page: page,
      );
      strokes.add(stroke);
    }

    final parsedShapes = <EditableShape>[];
    for (final raw in payload.shapesJson) {
      final copyJson = Map<String, dynamic>.from(
        jsonDecode(jsonEncode(raw)) as Map,
      );
      final parsed = EditableShape.fromJson(copyJson);
      if (parsed != null) parsedShapes.add(parsed);
    }
    final shapes = EditableShapesController.cloneShapesWithFreshIds(
      parsedShapes,
      prefix: 'paste',
    );

    final images = <EditorImage>[];
    var skippedImageCount = 0;
    if (!includeImages) {
      skippedImageCount = payload.images.length;
    } else if (payload.images.isNotEmpty) {
      final cache = assetCache ?? AssetCache();
      final effectivePageSize = pageSize ?? page.size;
      var fallbackId = 1;
      int nextId() => allocateImageId?.call() ?? fallbackId++;

      for (final entry in payload.images) {
        switch (entry.kind) {
          case _CopiedImageKind.raster:
            final bytesCopy = Uint8List.fromList(entry.bytes!);
            final img = PngEditorImage(
              id: nextId(),
              assetCache: cache,
              extension: entry.extension,
              imageProvider: MemoryImage(bytesCopy),
              pageIndex: pageIndex,
              pageSize: effectivePageSize,
              invertible: entry.invertible,
              locked: false,
              backgroundFit: entry.backgroundFit,
              onMoveImage: onMoveImage,
              onDeleteImage: onDeleteImage,
              onMiscChange: onMiscChange,
              onLoad: onImageLoad,
              newImage: false,
              dstRect: entry.dstRect,
              srcRect: entry.srcRect,
              naturalSize: entry.naturalSize,
            )..rotation = entry.rotation;
            images.add(img);
          case _CopiedImageKind.pdf:
            final bytesCopy = Uint8List.fromList(entry.bytes!);
            final img = PdfEditorImage(
              id: nextId(),
              assetCache: cache,
              pdfBytes: bytesCopy,
              pdfFile: null,
              pdfPage: entry.pdfPage,
              pageIndex: pageIndex,
              pageSize: effectivePageSize,
              invertible: entry.invertible,
              locked: false,
              backgroundFit: entry.backgroundFit,
              onMoveImage: onMoveImage,
              onDeleteImage: onDeleteImage,
              onMiscChange: onMiscChange,
              onLoad: onImageLoad,
              newImage: false,
              dstRect: entry.dstRect,
              naturalSize: entry.naturalSize.isEmpty
                  ? const Size(1000, 1400)
                  : entry.naturalSize,
            )..rotation = entry.rotation;
            images.add(img);
          case _CopiedImageKind.svg:
            final img = SvgEditorImage(
              id: nextId(),
              assetCache: cache,
              svgString: entry.svgString!,
              svgFile: null,
              pageIndex: pageIndex,
              pageSize: effectivePageSize,
              invertible: entry.invertible,
              locked: false,
              backgroundFit: entry.backgroundFit,
              onMoveImage: onMoveImage,
              onDeleteImage: onDeleteImage,
              onMiscChange: onMiscChange,
              onLoad: onImageLoad,
              newImage: false,
              dstRect: entry.dstRect,
              srcRect: entry.srcRect,
              naturalSize: entry.naturalSize,
            )..rotation = entry.rotation;
            images.add(img);
        }
      }
    }

    if (strokes.isEmpty && shapes.isEmpty && images.isEmpty) {
      return EvoruClipboardPasteResult(
        strokes: const [],
        shapes: const [],
        images: const [],
        skippedImageCount: skippedImageCount,
      );
    }

    final bounds = Select.computeSelectionBounds(
      SelectResult(
        pageIndex: pageIndex,
        strokes: strokes,
        images: images,
        shapes: shapes,
        path: Path(),
        pageIndexStart: pageIndex,
      ),
    );
    var delta = bounds == Rect.zero ? Offset.zero : targetCenter - bounds.center;
    if (clampToPageBounds != null && bounds != Rect.zero) {
      var dx = delta.dx;
      var dy = delta.dy;
      final shiftedLeft = bounds.left + dx;
      final shiftedRight = bounds.right + dx;
      if (bounds.width <= clampToPageBounds.width) {
        if (shiftedLeft < clampToPageBounds.left) {
          dx += clampToPageBounds.left - shiftedLeft;
        } else if (shiftedRight > clampToPageBounds.right) {
          dx += clampToPageBounds.right - shiftedRight;
        }
      }
      final shiftedTop = bounds.top + dy;
      final shiftedBottom = bounds.bottom + dy;
      if (bounds.height <= clampToPageBounds.height) {
        if (shiftedTop < clampToPageBounds.top) {
          dy += clampToPageBounds.top - shiftedTop;
        } else if (shiftedBottom > clampToPageBounds.bottom) {
          dy += clampToPageBounds.bottom - shiftedBottom;
        }
      }
      delta = Offset(dx, dy);
    }

    if (delta != Offset.zero) {
      for (final s in strokes) {
        s.shift(delta);
      }
      for (final sh in shapes) {
        sh.translate(delta);
      }
      for (final img in images) {
        img.dstRect = img.dstRect.shift(delta);
      }
    }

    return EvoruClipboardPasteResult(
      strokes: strokes,
      shapes: shapes,
      images: images,
      skippedImageCount: skippedImageCount,
    );
  }
}
