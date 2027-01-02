part of 'editor_image.dart';

class PdfEditorImage extends EditorImage {
  Uint8List? pdfBytes;

  /// The index of the relevant page in the [_pdfDocument].
  /// The first page is 0.
  final int pdfPage;

  /// If the pdf needs to be loaded from disk, this is the File
  /// that the pdf will be loaded from.
  final File? pdfFile;

  final _pdfDocument = ValueNotifier<PdfDocument?>(null);

  static final log = Logger('PdfEditorImage');

  new({
    required super.id,
    required super.assetCache,
    required this.pdfBytes,
    required this.pdfFile,
    required this.pdfPage,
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
    required super.naturalSize,
    super.isThumbnail,
  }) : assert(
         !naturalSize.isEmpty,
         'naturalSize must be set for PdfEditorImage',
       ),
       assert(
         pdfBytes != null || pdfFile != null,
         'pdfFile must be set if pdfBytes is null',
       ),
       super(extension: '.pdf', srcRect: .zero);

  factory fromJson(
    Map<String, dynamic> json, {
    required List<Uint8List>? inlineAssets,
    bool isThumbnail = false,
    required String sbnPath,
    required AssetCache assetCache,
  }) {
    final extension = json['e'] as String?;
    assert(extension == null || extension == '.pdf');

    final assetIndex = json['a'] as int?;
    final Uint8List? pdfBytes;
    File? pdfFile;
    if (assetIndex != null) {
      if (inlineAssets == null) {
        pdfFile = FileManager.getFile(
          '$sbnPath${Editor.extension}.$assetIndex',
        );
        pdfBytes = assetCache.get(pdfFile);
      } else if (assetIndex >= 0 && assetIndex < inlineAssets.length) {
        pdfBytes = inlineAssets[assetIndex];
      } else {
        pdfBytes = Uint8List(0);
      }
    } else {
      if (kDebugMode) {
        throw Exception('PdfEditorImage.fromJson: pdf bytes not found');
      }
      pdfBytes = Uint8List(0);
    }

    int? pdfPage = json['pdfi'];
    if (pdfPage == null) {
      log.warning(
        'fromJson: missing pdfPage. '
        'This may have been caused by https://github.com/saber-notes/saber/issues/1689.',
      );
      pdfPage = 0;
    }

    return PdfEditorImage(
      id:
          json['id'] ??
          -1, // -1 will be replaced by EditorCoreInfo._handleEmptyImageIds()
      assetCache: assetCache,
      pdfBytes: pdfBytes,
      pdfFile: pdfFile,
      pdfPage: pdfPage,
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
      naturalSize: Size(
        (json['nw'] as num?)?.toDouble() ?? 1000.0,
        (json['nh'] as num?)?.toDouble() ?? 1400.0,
      ),
      isThumbnail: isThumbnail,
    );
  }

  @override
  Map<String, dynamic> toJson(OrderedAssetCache assets) {
    final json = super.toJson(assets);
    assert(!json.containsKey('a'));

    json['a'] = pdfFile != null
        ? assets.addFile(pdfFile!)
        : assets.addBytes(pdfBytes ?? Uint8List(0));
    json['pdfi'] = pdfPage;

    return json;
  }

  var _disposed = false;

  @override
  Future<void> firstLoad() async {
    assert(srcRect.isEmpty);
    assert(!naturalSize.isEmpty);

    if (dstRect.isEmpty) {
      final dstSize = pageSize != null
          ? EditorImage.resize(naturalSize, pageSize!)
          : naturalSize;
      dstRect = dstRect.topLeft & dstSize;
    }

    assert(id != -1, 'id must be set before firstLoad is called');
    final doc = _pdfDocument.value ??
        await assetCache.pdfDocumentCache.load(
          pdfFile?.path ?? 'inline_pdf_${pdfBytes?.hashCode ?? id}.pdf',
          pdfBytes: pdfBytes,
        );
    if (_disposed) return;
    _pdfDocument.value ??= doc;
    if (pdfPage >= 0 && pdfPage < doc.pages.length) {
      await doc.pages[pdfPage].ensureLoaded();
    }
  }

  @override
  Future<void> loadIn() async {
    await super.loadIn();
    if (_disposed || _pdfDocument.value != null) return;
    if (assetCache.pdfDocumentCache.isDisposed) return;
    final doc = await assetCache.pdfDocumentCache.load(
      pdfFile?.path ?? 'inline_pdf_${pdfBytes?.hashCode ?? id}.pdf',
      pdfBytes: pdfBytes,
    );
    if (_disposed || !loadedIn) return;
    _pdfDocument.value = doc;
    if (pdfPage >= 0 && pdfPage < doc.pages.length) {
      await doc.pages[pdfPage].ensureLoaded();
    }
  }

  @override
  Future<bool> loadOut() async {
    final shouldLoadOut = await super.loadOut();
    if (shouldLoadOut && !_disposed) {
      // Detach rendered PdfPageView from document so its page bitmap can be freed.
      _pdfDocument.value = null;
    }
    return shouldLoadOut;
  }

  @override
  Future<void> precache(BuildContext context) async {
    if (_disposed || _pdfDocument.value != null) return;
    await loadIn();
  }

  @override
  Widget buildImageWidget({
    required BuildContext context,
    required BoxFit? overrideBoxFit,
    required bool isBackground,
    required bool invert,
  }) {
    return ValueListenableBuilder(
      valueListenable: _pdfDocument,
      builder: (context, pdfDocument, child) {
        if (pdfDocument == null) {
          return SizedBox.fromSize(size: srcRect.size);
        }
        return InvertWidget(
          invert: invert,
          child: PdfPageView(
            document: pdfDocument,
            // [PdfPageView.pageNumber] starts at 1 not 0
            pageNumber: pdfPage + 1,
            decoration: const BoxDecoration(),
          ),
        );
      },
    );
  }

  @override
  PdfEditorImage copy() => PdfEditorImage(
    id: id,
    assetCache: assetCache,
    pdfBytes: pdfBytes,
    pdfPage: pdfPage,
    pdfFile: pdfFile,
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
    naturalSize: naturalSize,
    isThumbnail: isThumbnail,
  );

  @override
  void dispose() {
    _disposed = true;
    pdfBytes = null;
    _pdfDocument.dispose();
    super.dispose();
  }
}
