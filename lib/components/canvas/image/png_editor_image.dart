part of 'editor_image.dart';

class PngEditorImage extends EditorImage {
  ImageProvider imageProvider;

  new({
    required super.id,
    required super.assetCache,
    required super.extension,
    required this.imageProvider,
    required super.pageIndex,
    required super.pageSize,
    super.invertible,
    super.locked,
    super.backgroundFit,
    required super.onMoveImage,
    required super.onDeleteImage,
    required super.onMiscChange,
    super.onLoad,
    super.newImage,
    super.dstRect,
    super.srcRect,
    super.naturalSize,
    super.isThumbnail,
  });

  factory fromJson(
    Map<String, dynamic> json, {
    required List<Uint8List>? inlineAssets,
    bool isThumbnail = false,
    required String sbnPath,
    required AssetCache assetCache,
  }) {
    final assetIndex = json['a'] as int?;
    final Uint8List? bytes;
    File? imageFile;
    if (assetIndex != null) {
      if (inlineAssets == null) {
        imageFile = FileManager.getFile(
          '$sbnPath${Editor.extension}.$assetIndex',
        );
        bytes = assetCache.get(imageFile);
      } else if (assetIndex >= 0 && assetIndex < inlineAssets.length) {
        bytes = inlineAssets[assetIndex];
      } else {
        bytes = Uint8List(0);
      }
    } else if (json['b'] != null) {
      bytes = Uint8List.fromList((json['b'] as List<dynamic>).cast<int>());
    } else {
      if (kDebugMode) {
        throw Exception('EditorImage.fromJson: image bytes not found');
      }
      bytes = Uint8List(0);
    }
    assert(
      bytes != null || imageFile != null,
      'Either bytes or imageFile must be non-null',
    );

    return PngEditorImage(
      // -1 will be replaced by [EditorCoreInfo._handleEmptyImageIds()]
      id: json['id'] ?? -1,
      assetCache: assetCache,
      extension: json['e'] ?? '.jpg',
      imageProvider: bytes != null
          ? MemoryImage(bytes) as ImageProvider
          : FileImage(imageFile!),
      pageIndex: json['i'] ?? 0,
      pageSize: .infinite,
      invertible: json['v'] ?? true,
      backgroundFit: (json['f'] is int &&
              (json['f'] as int) >= 0 &&
              (json['f'] as int) < BoxFit.values.length)
          ? BoxFit.values[json['f'] as int]
          : .contain,
      onMoveImage: null,
      onDeleteImage: null,
      onMiscChange: null,
      onLoad: null,
      newImage: false,
      dstRect: .fromLTWH(
        (json['x'] as num?)?.toDouble() ?? 0.0,
        (json['y'] as num?)?.toDouble() ?? 0.0,
        (json['w'] as num?)?.toDouble() ?? 0.0,
        (json['h'] as num?)?.toDouble() ?? 0.0,
      ),
      srcRect: .fromLTWH(
        (json['sx'] as num?)?.toDouble() ?? 0.0,
        (json['sy'] as num?)?.toDouble() ?? 0.0,
        (json['sw'] as num?)?.toDouble() ?? 0.0,
        (json['sh'] as num?)?.toDouble() ?? 0.0,
      ),
      naturalSize: Size(
        (json['nw'] as num?)?.toDouble() ?? 0.0,
        (json['nh'] as num?)?.toDouble() ?? 0.0,
      ),
      isThumbnail: isThumbnail,
    );
  }

  @override
  Map<String, dynamic> toJson(OrderedAssetCache assets) {
    final json = super.toJson(assets);
    assert(!json.containsKey('a'));

    json['a'] = assets.addImage(imageProvider);

    return json;
  }

  @override
  Future<void> firstLoad() async {
    assert(Isolate.current.debugName == 'main');

    if (srcRect.shortestSide == 0 || dstRect.shortestSide == 0) {
      final Uint8List bytes;
      if (imageProvider is MemoryImage) {
        bytes = (imageProvider as MemoryImage).bytes;
      } else if (imageProvider is FileImage) {
        final file = (imageProvider as FileImage).file;
        if (!file.existsSync()) {
          // Missing sidecar asset on disk: keep note openable without crashing.
          if (naturalSize.shortestSide == 0) {
            naturalSize = dstRect.shortestSide > 0
                ? dstRect.size
                : const Size(100, 100);
          }
          if (srcRect.shortestSide == 0) {
            srcRect = srcRect.topLeft & naturalSize;
          }
          if (dstRect.shortestSide == 0) {
            dstRect = dstRect.topLeft & naturalSize;
          }
          return;
        }
        bytes = await file.readAsBytes();
      } else {
        throw Exception(
          'EditorImage.getImage: imageProvider is ${imageProvider.runtimeType}',
        );
      }
      if (bytes.isEmpty) {
        if (naturalSize.shortestSide == 0) {
          naturalSize = dstRect.shortestSide > 0
              ? dstRect.size
              : const Size(100, 100);
        }
        return;
      }

      ui.ImmutableBuffer? buffer;
      ui.ImageDescriptor? descriptor;
      try {
        buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
        descriptor = await ui.ImageDescriptor.encoded(buffer);
        naturalSize = Size(
          descriptor.width.toDouble(),
          descriptor.height.toDouble(),
        );
      } finally {
        descriptor?.dispose();
        buffer?.dispose();
      }

      if (!stows.maxImageSize.loaded) await stows.maxImageSize.waitUntilRead();
      if (!stows.maxImageSizeMigratedV2.loaded) {
        await stows.maxImageSizeMigratedV2.waitUntilRead();
      }
      if (!stows.maxImageSizeMigratedV2.value) {
        if (stows.maxImageSize.value <= 1000) {
          stows.maxImageSize.value = 2000;
        }
        stows.maxImageSizeMigratedV2.value = true;
      }
      final maxDim = resolveMaxImageDimension(
        configuredMaxSize: stows.maxImageSize.value,
      );
      final reducedSize = EditorImage.resize(naturalSize, .square(maxDim));
      final needsResize =
          (naturalSize.width > maxDim + 1 || naturalSize.height > maxDim + 1) &&
          (naturalSize.width != reducedSize.width ||
              naturalSize.height != reducedSize.height);
      if (needsResize && !isThumbnail) {
        await null; // wait for next event-loop iteration

        final resizedImage = await _resizeImage(
          bytes,
          width: reducedSize.width.round(),
          height: reducedSize.height.round(),
        );
        if (resizedImage != null) {
          imageProvider = MemoryImage(resizedImage);
          naturalSize = reducedSize;
        }
      }

      if (srcRect.shortestSide == 0) {
        srcRect = srcRect.topLeft & naturalSize;
      }
      if (dstRect.shortestSide == 0) {
        final Size dstSize = pageSize != null
            ? EditorImage.resize(naturalSize, pageSize!)
            : naturalSize;
        dstRect = dstRect.topLeft & dstSize;
      }
    }

    if (naturalSize.shortestSide == 0) {
      naturalSize = Size(srcRect.width, srcRect.height);
    }
  }

  @override
  Future<void> loadIn() async => await super.loadIn();

  @override
  Future<bool> loadOut() async {
    final shouldLoadOut = await super.loadOut();
    if (shouldLoadOut) {
      // Release decoded GPU bitmap from Flutter's ImageCache when off-screen.
      unawaited(imageProvider.evict());
    }
    return shouldLoadOut;
  }

  @override
  Future<void> precache(BuildContext context) async {
    return await precacheImage(imageProvider, context);
  }

  /// Resolves the maximum edge dimension used when resizing canvas images.
  /// Keeps in-note photos sharp (never clamping to home-card thumbnail width
  /// like 512px or the legacy pre-beta.34 800px default) while bounding RAM.
  static double resolveMaxImageDimension({
    required double configuredMaxSize,
    bool isBackground = false,
  }) {
    final safeConfigured =
        configuredMaxSize.isFinite && configuredMaxSize > 0
        ? (configuredMaxSize == 800.0 ? 2000.0 : configuredMaxSize)
        : 2000.0;
    if (isBackground) {
      return max(safeConfigured, 2000.0);
    }
    return safeConfigured;
  }

  @override
  Widget buildImageWidget({
    required BuildContext context,
    required BoxFit? overrideBoxFit,
    required bool isBackground,
    required bool invert,
  }) {
    final BoxFit boxFit;
    if (overrideBoxFit != null) {
      boxFit = overrideBoxFit;
    } else if (isBackground) {
      boxFit = backgroundFit;
    } else {
      boxFit = .fill;
    }

    return InvertWidget(
      invert: invert,
      child: Image(
        image: imageProvider,
        fit: boxFit,
        filterQuality: isThumbnail ? FilterQuality.low : FilterQuality.high,
        gaplessPlayback: true,
      ),
    );
  }

  @override
  PngEditorImage copy() => PngEditorImage(
    id: id,
    assetCache: assetCache,
    extension: extension,
    imageProvider: imageProvider,
    pageIndex: pageIndex,
    pageSize: .infinite,
    invertible: invertible,
    locked: locked,
    backgroundFit: backgroundFit,
    onMoveImage: onMoveImage,
    onDeleteImage: onDeleteImage,
    onMiscChange: onMiscChange,
    onLoad: onLoad,
    newImage: true,
    dstRect: dstRect,
    srcRect: srcRect,
    naturalSize: naturalSize,
    isThumbnail: isThumbnail,
  );
}

/// Resizes [rawImage] to [width] x [height] using filtered canvas downscaling
/// instead of raw JPEG DCT subsampling, while capping intermediate decode size
/// so 4 GB RAM devices stay safe on large camera photos.
Future<Uint8List?> _resizeImage(
  Uint8List rawImage, {
  required int width,
  required int height,
}) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(rawImage);
  try {
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    try {
      final srcW = descriptor.width;
      final srcH = descriptor.height;
      // Cap intermediate decode edge at 4096px (at least 2x target when source allows)
      // to avoid blurry DCT subsampling while keeping peak RAM bounded.
      const maxDecodeEdge = 4096;
      int? decodeW;
      int? decodeH;
      if (srcW > maxDecodeEdge || srcH > maxDecodeEdge) {
        final s = maxDecodeEdge / max(srcW, srcH);
        decodeW = max(width, (srcW * s).round());
        decodeH = max(height, (srcH * s).round());
      }
      final codec = await descriptor.instantiateCodec(
        targetWidth: decodeW,
        targetHeight: decodeH,
      );
      try {
        final decoded = (await codec.getNextFrame()).image;
        try {
          if (decoded.width == width && decoded.height == height) {
            final byteData = await decoded.toByteData(
              format: ui.ImageByteFormat.png,
            );
            return byteData?.buffer.asUint8List();
          }
          final recorder = ui.PictureRecorder();
          final canvas = ui.Canvas(recorder);
          canvas.drawImageRect(
            decoded,
            Rect.fromLTWH(
              0,
              0,
              decoded.width.toDouble(),
              decoded.height.toDouble(),
            ),
            Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
            ui.Paint()
              ..filterQuality = FilterQuality.medium
              ..isAntiAlias = true,
          );
          final picture = recorder.endRecording();
          ui.Image? scaled;
          try {
            scaled = await picture.toImage(width, height);
            final byteData = await scaled.toByteData(
              format: ui.ImageByteFormat.png,
            );
            return byteData?.buffer.asUint8List();
          } finally {
            scaled?.dispose();
            picture.dispose();
          }
        } finally {
          decoded.dispose();
        }
      } finally {
        codec.dispose();
      }
    } finally {
      descriptor.dispose();
    }
  } finally {
    buffer.dispose();
  }
}
