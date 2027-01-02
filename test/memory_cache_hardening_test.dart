import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:saber/components/canvas/_asset_cache.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/components/canvas/image/pdf_document_cache.dart';
import 'package:saber/data/flavor_config.dart';

class _FakePdfDocument implements PdfDocument {
  new(this.sourceName);

  @override
  final String sourceName;

  var disposed = false;

  @override
  List<PdfPage> get pages => const [];

  @override
  Future<void> dispose() async {
    disposed = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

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

  setUpAll(FlavorConfig.setup);

  group('PdfDocumentCache bounded LRU & safe disposal', () {
    test(
      'evicts oldest PDF documents beyond maxCachedDocuments and disposes native handles',
      () async {
        final opened = <String, _FakePdfDocument>{};
        final disposedNames = <String>[];

        final cache = PdfDocumentCache(
          maxCachedDocuments: 3,
          opener: (path, {pdfBytes}) async {
            final doc = _FakePdfDocument(path);
            opened[path] = doc;
            return doc;
          },
          disposer: (doc) {
            final fake = doc as _FakePdfDocument;
            fake.disposed = true;
            disposedNames.add(fake.sourceName);
          },
        );

        // Load 3 documents -> all 3 cached
        await cache.load('/doc1.pdf');
        await cache.load('/doc2.pdf');
        await cache.load('/doc3.pdf');
        expect(cache.cachedCount, 3);
        expect(disposedNames, isEmpty);

        // Touch doc1 so it becomes MRU; doc2 is now LRU
        final hit = await cache.load('/doc1.pdf');
        expect(identical(hit, opened['/doc1.pdf']), isTrue);

        // Loading doc4 evicts doc2 (LRU), keeping doc1, doc3, doc4
        await cache.load('/doc4.pdf');
        await Future<void>.delayed(Duration.zero);
        expect(cache.cachedCount, 3);
        expect(cache.contains('/doc1.pdf'), isTrue);
        expect(cache.contains('/doc2.pdf'), isFalse);
        expect(cache.contains('/doc3.pdf'), isTrue);
        expect(cache.contains('/doc4.pdf'), isTrue);
        expect(disposedNames, ['/doc2.pdf']);
        expect(opened['/doc2.pdf']!.disposed, isTrue);

        // Explicit evict disposes doc3
        expect(cache.evict('/doc3.pdf'), isTrue);
        await Future<void>.delayed(Duration.zero);
        expect(cache.cachedCount, 2);
        expect(opened['/doc3.pdf']!.disposed, isTrue);

        // Dispose disposes all remaining handles & is idempotent
        cache.dispose();
        cache.dispose();
        await Future<void>.delayed(Duration.zero);
        expect(cache.cachedCount, 0);
        expect(cache.isDisposed, isTrue);
        expect(opened['/doc1.pdf']!.disposed, isTrue);
        expect(opened['/doc4.pdf']!.disposed, isTrue);

        // Subsequent load throws StateError instead of leaking
        expect(() => cache.load('/doc5.pdf'), throwsStateError);
      },
    );
  });

  group('AssetCache bounded LRU & repeated load/unload cycles', () {
    test(
      'enforces maxEntries LRU cap while respecting allowRemovingAssets=false during save',
      () {
        final cache = AssetCache(maxEntries: 4);
        addTearDown(cache.dispose);

        PngEditorImage makeImg(int id) => PngEditorImage(
          id: id,
          assetCache: cache,
          extension: '.png',
          imageProvider: MemoryImage(_tinyPng),
          pageIndex: 0,
          pageSize: const Size(1000, 1400),
          onMoveImage: null,
          onDeleteImage: null,
          onMiscChange: null,
        );

        final imgs = [for (int i = 0; i < 6; i++) makeImg(i)];
        for (int i = 0; i < 4; i++) {
          cache.addImage(imgs[i], File('/asset_$i.png'), Uint8List.fromList([i]));
        }
        expect(cache.cachedCount, 4);

        // Touch asset_0 so asset_1 becomes oldest
        expect(cache.get<Uint8List>(File('/asset_0.png')), isNotNull);

        // Adding asset_4 evicts asset_1 (LRU)
        cache.addImage(imgs[4], File('/asset_4.png'), Uint8List.fromList([4]));
        expect(cache.cachedCount, 4);
        expect(cache.get<Uint8List>(File('/asset_0.png')), isNotNull);
        expect(cache.get<Uint8List>(File('/asset_1.png')), isNull);

        // While allowRemovingAssets is false (during save), no eviction occurs
        cache.allowRemovingAssets = false;
        cache.addImage(imgs[5], File('/asset_5.png'), Uint8List.fromList([5]));
        expect(cache.cachedCount, 5);

        // Re-enabling removal + removing image cleans up cleanly
        cache.allowRemovingAssets = true;
        expect(cache.removeImage(imgs[5]), isTrue);
        expect(cache.cachedCount, 4);
      },
    );

    test(
      'PngEditorImage & PdfEditorImage survive repeated loadIn/loadOut cycles cleanly',
      () async {
        final prevImmediate = EditorImage.shouldLoadOutImmediately;
        EditorImage.shouldLoadOutImmediately = true;
        addTearDown(() => EditorImage.shouldLoadOutImmediately = prevImmediate);

        final pdfCache = PdfDocumentCache(
          maxCachedDocuments: 2,
          opener: (path, {pdfBytes}) async => _FakePdfDocument(path),
          disposer: (doc) => (doc as _FakePdfDocument).disposed = true,
        );
        final assetCache = AssetCache(pdfDocumentCache: pdfCache);
        addTearDown(assetCache.dispose);

        final png = PngEditorImage(
          id: 1,
          assetCache: assetCache,
          extension: '.png',
          imageProvider: MemoryImage(_tinyPng),
          pageIndex: 0,
          pageSize: const Size(1000, 1400),
          dstRect: const Rect.fromLTWH(0, 0, 100, 100),
          srcRect: const Rect.fromLTWH(0, 0, 1, 1),
          naturalSize: const Size(1, 1),
          onMoveImage: null,
          onDeleteImage: null,
          onMiscChange: null,
        );

        final pdf = PdfEditorImage(
          id: 2,
          assetCache: assetCache,
          pdfBytes: Uint8List.fromList([1, 2, 3]),
          pdfFile: File('/sample.pdf'),
          pdfPage: 0,
          pageIndex: 0,
          pageSize: const Size(1000, 1400),
          dstRect: const Rect.fromLTWH(0, 0, 500, 700),
          naturalSize: const Size(500, 700),
          onMoveImage: null,
          onDeleteImage: null,
          onMiscChange: null,
        );

        for (int cycle = 0; cycle < 3; cycle++) {
          await png.loadIn();
          expect(png.loadedIn, isTrue);
          expect(await png.loadOut(), isTrue);
          expect(png.loadedIn, isFalse);

          await pdf.loadIn();
          expect(pdf.loadedIn, isTrue);
          expect(await pdf.loadOut(), isTrue);
          expect(pdf.loadedIn, isFalse);
        }

        pdf.dispose();
        png.dispose();
      },
    );
  });
}
