import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:pdfrx/pdfrx.dart';

typedef PdfDocumentOpener = Future<PdfDocument> Function(
  String filePath, {
  Uint8List? pdfBytes,
});

/// Bounded LRU cache of open [PdfDocument] native handles.
///
/// Caps resident PDF documents to [maxCachedDocuments] (default 4) so
/// 4 GB RAM devices never accumulate unbounded native PDFium memory when
/// opening multiple PDFs in a notebook.
class PdfDocumentCache {
  new({
    this.maxCachedDocuments = defaultMaxCachedDocuments,
    @visibleForTesting this.opener,
    @visibleForTesting this.disposer,
  }) : assert(maxCachedDocuments >= 1);

  static const defaultMaxCachedDocuments = 4;

  final int maxCachedDocuments;
  @visibleForTesting
  final PdfDocumentOpener? opener;
  @visibleForTesting
  final void Function(PdfDocument doc)? disposer;

  final Map<String, FutureOr<PdfDocument>> _cache = {};
  var _disposed = false;

  int get cachedCount => _cache.length;
  bool get isDisposed => _disposed;
  bool contains(String filePath) => _cache.containsKey(filePath);

  void _disposeDoc(PdfDocument doc) {
    if (disposer != null) {
      disposer!(doc);
    } else {
      doc.dispose();
    }
  }

  /// Loads a PDF document from [filePath].
  /// If the bytes are provided, they are used instead of reading from disk.
  FutureOr<PdfDocument> load(String filePath, {Uint8List? pdfBytes}) {
    if (_disposed) {
      throw StateError('PdfDocumentCache has been disposed');
    }
    final existing = _cache.remove(filePath);
    if (existing != null) {
      // Refresh LRU position (most recently used at end)
      _cache[filePath] = existing;
      return existing;
    }
    final future = _loadCacheMiss(filePath, pdfBytes: pdfBytes);
    _cache[filePath] = future;
    _evictOverflow(protectedKey: filePath);
    return future;
  }

  /// Evicts [filePath] from the cache and disposes its native PDF handle.
  bool evict(String filePath) {
    final removed = _cache.remove(filePath);
    if (removed == null) return false;
    Future.value(removed).then(_disposeDoc, onError: (_) {});
    return true;
  }

  void _evictOverflow({String? protectedKey}) {
    while (_cache.length > maxCachedDocuments) {
      String? victimKey;
      for (final key in _cache.keys) {
        if (key != protectedKey) {
          victimKey = key;
          break;
        }
      }
      if (victimKey == null) break;
      final victim = _cache.remove(victimKey);
      if (victim != null) {
        Future.value(victim).then(_disposeDoc, onError: (_) {});
      }
    }
  }

  Future<PdfDocument> _loadCacheMiss(
    String filePath, {
    Uint8List? pdfBytes,
  }) async {
    try {
      final document = await (opener != null
          ? opener!(filePath, pdfBytes: pdfBytes)
          : (pdfBytes == null
                ? PdfDocument.openFile(filePath, useProgressiveLoading: true)
                : PdfDocument.openData(
                    pdfBytes,
                    useProgressiveLoading: true,
                    sourceName: filePath,
                  )));
      if (_disposed || !_cache.containsKey(filePath)) {
        _disposeDoc(document);
        if (_disposed) {
          throw StateError('PdfDocumentCache disposed while loading $filePath');
        }
        // Entry was evicted while loading; return handle only if still needed
        return document;
      }
      _cache[filePath] = document;
      _evictOverflow(protectedKey: filePath);
      return document;
    } catch (_) {
      _cache.remove(filePath);
      rethrow;
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    final entries = _cache.values.toList();
    _cache.clear();
    for (final documentFuture in entries) {
      Future.value(documentFuture).then(_disposeDoc, onError: (_) {});
    }
  }
}
