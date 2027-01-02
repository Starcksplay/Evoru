import 'dart:convert';
import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:logging/logging.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/components/canvas/image/pdf_document_cache.dart';
import 'package:saber/data/list_eq.dart';

/// A cache for assets that are loaded from disk.
///
/// This is the analogue to Flutter's image cache,
/// but for non-image assets.
///
/// There should be one instance of this class per
/// [EditorCoreInfo] instance.
class AssetCache {
  new({
    this.maxEntries = defaultMaxEntries,
    PdfDocumentCache? pdfDocumentCache,
  }) : assert(maxEntries >= 1),
       pdfDocumentCache = pdfDocumentCache ?? PdfDocumentCache();

  static const defaultMaxEntries = 32;

  final int maxEntries;
  final log = Logger('AssetCache');

  final PdfDocumentCache pdfDocumentCache;

  /// Maps a file path to its value (LinkedHashMap preserves LRU insertion order).
  final Map<String, Object> _cache = {};

  /// Maps a file path to the visible images that use it.
  final Map<String, Set<EditorImage>> _images = {};

  /// Whether items from the cache can be removed:
  /// set to false during file save.
  var allowRemovingAssets = true;

  int get cachedCount => _cache.length;

  /// Marks [image] as currently visible.
  ///
  /// It's safe to call this method multiple times.
  ///
  /// [file] is allowed to be null for convenience,
  /// in which case this function does nothing.
  void addImage<T extends Object>(EditorImage image, File? file, T value) {
    if (file == null) return;
    _images.putIfAbsent(file.path, () => {}).add(image);
    // Refresh LRU order on update
    _cache.remove(file.path);
    _cache[file.path] = value;
    _evictOverflow(protectedKey: file.path);
  }

  /// Returns null if [file] is not found.
  T? get<T extends Object>(File file) {
    final value = _cache.remove(file.path);
    if (value == null) return null;
    // Refresh LRU position on hit
    _cache[file.path] = value;
    return value is T ? value : null;
  }

  void _evictOverflow({String? protectedKey}) {
    if (!allowRemovingAssets) return;
    while (_cache.length > maxEntries) {
      String? victim;
      // Prefer evicting unreferenced entries first, then oldest overall
      for (final key in _cache.keys) {
        if (key == protectedKey) continue;
        final refs = _images[key];
        if (refs == null || refs.isEmpty) {
          victim = key;
          break;
        }
      }
      victim ??= _cache.keys.firstWhere(
        (k) => k != protectedKey,
        orElse: () => '',
      );
      if (victim.isEmpty) break;
      _cache.remove(victim);
      _images.remove(victim);
    }
  }

  /// Marks [image] as no longer visible.
  ///
  /// It's safe to call this method multiple times.
  ///
  /// If [image] is the last image using its file,
  /// the file is also removed from the cache.
  ///
  /// Returns whether the image was present in the cache.
  bool removeImage(EditorImage image) {
    if (!allowRemovingAssets) return false;

    var removed = false;
    for (final filePath in _images.keys.toList()) {
      final imagesUsingFile = _images[filePath]!;
      if (imagesUsingFile.remove(image)) {
        removed = true;
        if (imagesUsingFile.isEmpty) {
          _images.remove(filePath);
          _cache.remove(filePath);
        }
      }
    }

    return removed;
  }

  void dispose() {
    _images.clear();
    _cache.clear();
    pdfDocumentCache.dispose();
  }
}

class OrderedAssetCache {
  final log = Logger('OrderedAssetCache');

  final List<Object> _cache = [];

  /// Adds [file] to the cache if not already present
  /// and returns the index of the added item.
  int addFile(File file) {
    final index = _cache.indexWhere(
      (other) => other is File && other.path == file.path,
    );
    log.fine('OrderedAssetCache.addFile($file): index = $index');

    if (index == -1) {
      _cache.add(file);
      return _cache.length - 1;
    } else {
      return index;
    }
  }

  /// Adds [bytes] to the cache if not already present
  /// and returns the index of the added item.
  int addBytes(List<int> bytes) {
    var index = _cache.indexOf(bytes);
    if (index == -1) {
      index = _cache.indexWhere(
        (other) => other is List<int> && listEq(bytes, other),
      );
    }
    log.fine('OrderedAssetCache.addBytes(...): index = $index');

    if (index == -1) {
      _cache.add(bytes);
      return _cache.length - 1;
    } else {
      return index;
    }
  }

  /// Adds [string] to the cache if not already present
  /// and returns the index of the added item.
  int addString(String string) {
    final index = _cache.indexOf(string);
    log.fine('OrderedAssetCache.addString(...): index = $index');

    if (index == -1) {
      _cache.add(string);
      return _cache.length - 1;
    } else {
      return index;
    }
  }

  /// Adds [image] to the cache if not already present
  /// and returns the index of the added item.
  int addImage(ImageProvider image) {
    if (image is MemoryImage) {
      return addBytes(image.bytes);
    } else if (image is FileImage) {
      return addFile(image.file);
    } else {
      throw ArgumentError.value(
        image,
        'image',
        'Unsupported ImageProvider type',
      );
    }
  }

  /// The number of (distinct) items in the cache.
  int get length => _cache.length;
  bool get isEmpty => _cache.isEmpty;
  bool get isNotEmpty => _cache.isNotEmpty;

  /// Converts the item at position [index]
  /// to bytes and returns them.
  Future<List<int>> getBytes(int index) async {
    final item = _cache[index];
    if (item is List<int>) {
      return item;
    } else if (item is File) {
      return item.readAsBytes();
    } else if (item is String) {
      return utf8.encode(item);
    } else {
      throw Exception(
        'OrderedAssetCache.getBytes: unknown type ${item.runtimeType}',
      );
    }
  }
}
