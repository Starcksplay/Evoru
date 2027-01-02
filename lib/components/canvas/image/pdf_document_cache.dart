import 'dart:async';
import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

class PdfDocumentCache {
  final Map<String, FutureOr<PdfDocument>> _cache = {};
  var _disposed = false;

  /// Loads a PDF document from [filePath].
  /// If the bytes are provided, they are used instead of reading from disk.
  FutureOr<PdfDocument> load(String filePath, {Uint8List? pdfBytes}) {
    if (_disposed) {
      throw StateError('PdfDocumentCache has been disposed');
    }
    return _cache[filePath] ??= _loadCacheMiss(filePath, pdfBytes: pdfBytes);
  }

  Future<PdfDocument> _loadCacheMiss(
    String filePath, {
    Uint8List? pdfBytes,
  }) async {
    try {
      final document = await (pdfBytes == null
          ? PdfDocument.openFile(filePath, useProgressiveLoading: true)
          : PdfDocument.openData(
              pdfBytes,
              useProgressiveLoading: true,
              sourceName: filePath,
            ));
      if (_disposed) {
        document.dispose();
        throw StateError('PdfDocumentCache disposed while loading $filePath');
      }
      _cache[filePath] = document;
      return document;
    } catch (_) {
      _cache.remove(filePath);
      rethrow;
    }
  }

  void dispose() {
    _disposed = true;
    final entries = _cache.values.toList();
    _cache.clear();
    for (final documentFuture in entries) {
      Future.value(documentFuture).then(
        (document) => document.dispose(),
        onError: (_) {},
      );
    }
  }
}
