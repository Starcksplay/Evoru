import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:saber/pages/editor/editor.dart';

class NotePosition {
  final int pageIndex;
  final double scrollY;
  final int updatedAtMs;

  const new({
    required this.pageIndex,
    required this.scrollY,
    required this.updatedAtMs,
  });

  Map<String, dynamic> toJson() => {
    'pageIndex': pageIndex,
    'scrollY': scrollY,
    'updatedAtMs': updatedAtMs,
  };

  factory fromJson(Map<String, dynamic> json) {
    return NotePosition(
      pageIndex: (json['pageIndex'] as num?)?.toInt() ?? 0,
      scrollY: (json['scrollY'] as num?)?.toDouble() ?? 0.0,
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Lightweight per-notebook scroll & page position memory (`last_positions.json`).
/// Capped at 100 most recently used notebooks and debounced to avoid disk churn.
class NotePositionService {
  new _();
  static final instance = NotePositionService._();

  static final _log = Logger('NotePositionService');
  static const _fileName = 'last_positions.json';
  static const _maxEntries = 100;

  final Map<String, NotePosition> _positions = {};
  var _loaded = false;
  Timer? _saveDebounce;

  static String normalizeNotePath(String rawPath) {
    var norm = rawPath.replaceAll('\\', '/');
    if (!norm.startsWith('/')) norm = '/$norm';
    if (norm.endsWith(Editor.extension)) {
      norm = norm.substring(0, norm.length - Editor.extension.length);
    } else if (norm.endsWith(Editor.extensionOldJson)) {
      norm = norm.substring(0, norm.length - Editor.extensionOldJson.length);
    }
    return norm;
  }

  Future<File> _getFile() async {
    final supportDir = await getApplicationSupportDirectory();
    return File(p.join(supportDir.path, _fileName));
  }

  Future<void>? _loadFuture;
  var _persistChain = Future<void>.value();

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loadFuture ??= _loadFromDisk().whenComplete(() {
      _loaded = true;
      _loadFuture = null;
    });
    await _loadFuture;
  }

  Future<void> _loadFromDisk() async {
    try {
      final file = await _getFile();
      if (!file.existsSync()) return;
      final raw = jsonDecode(await file.readAsString());
      if (raw is Map) {
        raw.forEach((key, value) {
          if (key is String && value is Map) {
            final normKey = normalizeNotePath(key);
            // Keep any fresher in-memory entry recorded before load finished.
            _positions.putIfAbsent(
              normKey,
              () => NotePosition.fromJson(Map<String, dynamic>.from(value)),
            );
          }
        });
      }
    } catch (e) {
      _log.warning('Failed to load $_fileName: $e');
    }
  }

  NotePosition? getPosition(String notePath) {
    if (notePath.isEmpty) return null;
    return _positions[normalizeNotePath(notePath)];
  }

  void savePosition(
    String notePath, {
    required int pageIndex,
    required double scrollY,
    bool immediate = false,
  }) {
    if (notePath.isEmpty) return;
    final key = normalizeNotePath(notePath);
    _positions[key] = NotePosition(
      pageIndex: pageIndex < 0 ? 0 : pageIndex,
      scrollY: scrollY.isFinite ? scrollY : 0.0,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    _trimToLimit();

    if (immediate) {
      _saveDebounce?.cancel();
      _saveDebounce = null;
      unawaited(_persistToDisk());
    } else {
      _saveDebounce?.cancel();
      _saveDebounce = Timer(const Duration(milliseconds: 800), () {
        unawaited(_persistToDisk());
      });
    }
  }

  Future<void> renameOrMove(String oldPath, String newPath) async {
    await ensureLoaded();
    final oldKey = normalizeNotePath(oldPath);
    final newKey = normalizeNotePath(newPath);
    if (oldKey == newKey) return;
    final existing = _positions.remove(oldKey);
    if (existing != null) {
      _positions[newKey] = existing;
      await _persistToDisk();
    }
  }

  Future<void> renameOrMoveFolder(String oldFolder, String newFolder) async {
    await ensureLoaded();
    var oldPrefix = oldFolder.replaceAll('\\', '/');
    var newPrefix = newFolder.replaceAll('\\', '/');
    if (!oldPrefix.startsWith('/')) oldPrefix = '/$oldPrefix';
    if (!newPrefix.startsWith('/')) newPrefix = '/$newPrefix';
    while (oldPrefix.endsWith('/')) {
      oldPrefix = oldPrefix.substring(0, oldPrefix.length - 1);
    }
    while (newPrefix.endsWith('/')) {
      newPrefix = newPrefix.substring(0, newPrefix.length - 1);
    }
    if (oldPrefix.isEmpty || newPrefix.isEmpty || oldPrefix == newPrefix) {
      return;
    }

    final keysToMove = _positions.keys
        .where((k) => k.startsWith('$oldPrefix/'))
        .toList();
    if (keysToMove.isEmpty) return;

    for (final key in keysToMove) {
      final pos = _positions.remove(key)!;
      final suffix = key.substring(oldPrefix.length);
      _positions['$newPrefix$suffix'] = pos;
    }
    await _persistToDisk();
  }

  Future<void> remove(String path) async {
    await ensureLoaded();
    final key = normalizeNotePath(path);
    if (_positions.remove(key) != null) {
      await _persistToDisk();
    }
  }

  void _trimToLimit() {
    if (_positions.length <= _maxEntries) return;
    final sorted = _positions.entries.toList()
      ..sort((a, b) => b.value.updatedAtMs.compareTo(a.value.updatedAtMs));
    _positions
      ..clear()
      ..addEntries(sorted.take(_maxEntries));
  }

  Future<void> _persistToDisk() {
    return _persistChain = _persistChain.catchError((_) {}).then((_) async {
      try {
        await ensureLoaded();
        _trimToLimit();
        final file = await _getFile();
        final tmp = File('${file.path}.tmp');
        final encoded = jsonEncode({
          for (final entry in _positions.entries) entry.key: entry.value.toJson(),
        });
        await tmp.writeAsString(encoded, flush: true);
        await tmp.rename(file.path);
      } catch (e) {
        _log.warning('Failed to persist $_fileName: $e');
      }
    });
  }
}
