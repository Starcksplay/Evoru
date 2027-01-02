import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:saber/data/drive/drive_backup_service.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/pages/editor/editor.dart';

class TrashedNote {
  final String id;
  final String originalPath; // '/folder/Note.sbn2'
  final String name; // 'Note'
  final String originalFolder; // '/folder' or '/'
  final DateTime deletedAt;
  final String? driveFileId;
  final List<String> assetSuffixes; // e.g. ['.p', '.0', '.1']

  const new({
    required this.id,
    required this.originalPath,
    required this.name,
    required this.originalFolder,
    required this.deletedAt,
    this.driveFileId,
    this.assetSuffixes = const [],
  });

  int get daysRemaining {
    final elapsed = DateTime.now().toUtc().difference(deletedAt.toUtc()).inDays;
    return (TrashService.retentionDays - elapsed).clamp(
      0,
      TrashService.retentionDays,
    );
  }

  bool get isExpired {
    final elapsed = DateTime.now().toUtc().difference(deletedAt.toUtc()).inDays;
    return elapsed >= TrashService.retentionDays;
  }

  String get displayFolder {
    if (originalFolder.isEmpty || originalFolder == '/') return 'Inicio';
    return originalFolder.startsWith('/')
        ? originalFolder.substring(1)
        : originalFolder;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'originalPath': originalPath,
    'name': name,
    'originalFolder': originalFolder,
    'deletedAt': deletedAt.toUtc().toIso8601String(),
    if (driveFileId != null && driveFileId!.isNotEmpty)
      'driveFileId': driveFileId,
    'assetSuffixes': assetSuffixes,
  };

  factory fromJson(Map<String, dynamic> json) {
    final rawSuffixes = json['assetSuffixes'];
    final suffixes = rawSuffixes is List
        ? rawSuffixes.map((e) => '$e').toList()
        : <String>[];
    return TrashedNote(
      id: '${json['id'] ?? ''}',
      originalPath: '${json['originalPath'] ?? ''}',
      name: '${json['name'] ?? ''}',
      originalFolder: '${json['originalFolder'] ?? '/'}',
      deletedAt:
          DateTime.tryParse('${json['deletedAt'] ?? ''}')?.toUtc() ??
          DateTime.now().toUtc(),
      driveFileId: json['driveFileId'] as String?,
      assetSuffixes: suffixes,
    );
  }
}

/// Manages Evoru's 30-day local trash folder (`.evoru_trash/`) and coordinates
/// safe trash/untrash operations with Google Drive.
class TrashService extends ChangeNotifier {
  new _();
  static final instance = TrashService._();

  static final _log = Logger('TrashService');

  static const trashFolderName = '.evoru_trash';
  static const _indexFileName = 'trash_index.json';
  static const retentionDays = 30;

  final List<TrashedNote> _items = [];
  var _loaded = false;
  var _idCounter = 0;

  List<TrashedNote> get items => List.unmodifiable(_items);
  int get count => _items.length;

  Directory get _trashRootDir =>
      Directory(p.join(FileManager.documentsDirectory, trashFolderName));

  File get _indexFile => File(p.join(_trashRootDir.path, _indexFileName));

  static bool isTrashPath(String path) {
    final norm = path.replaceAll('\\', '/');
    return norm == trashFolderName ||
        norm == '/$trashFolderName' ||
        norm.startsWith('$trashFolderName/') ||
        norm.startsWith('/$trashFolderName/') ||
        norm.contains('/$trashFolderName/');
  }

  Future<void>? _loadFuture;
  var _saveChain = Future<void>.value();

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loadFuture ??= _loadIndex().whenComplete(() {
      _loaded = true;
      _loadFuture = null;
    });
    await _loadFuture;
  }

  /// Reloads the trash index from disk and notifies listeners.
  Future<void> reload() async {
    final future = _loadIndex().whenComplete(() {
      _loaded = true;
      _loadFuture = null;
    });
    _loadFuture = future;
    await future;
    notifyListeners();
  }

  /// Loads trash index and permanently removes notes older than 30 days.
  Future<void> initAndCleanup() async {
    try {
      await ensureLoaded();
      final expired = _items.where((item) => item.isExpired).toList();
      if (expired.isNotEmpty) {
        for (final item in expired) {
          await _deleteItemDir(item.id);
          _items.removeWhere((e) => e.id == item.id);
        }
        await _saveIndex();
        _log.info('Cleaned up ${expired.length} expired item(s) from trash.');
      }
      notifyListeners();
    } catch (e) {
      _log.warning('Trash initAndCleanup failed: $e');
    }
  }

  Future<void> _loadIndex() async {
    final loaded = <TrashedNote>[];
    try {
      final file = _indexFile;
      if (file.existsSync()) {
        final raw = jsonDecode(await file.readAsString());
        if (raw is List) {
          for (final entry in raw) {
            if (entry is Map) {
              final note = TrashedNote.fromJson(
                Map<String, dynamic>.from(entry),
              );
              if (note.id.isNotEmpty && note.originalPath.isNotEmpty) {
                loaded.add(note);
              }
            }
          }
          loaded.sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
        }
      }
    } catch (e) {
      _log.warning('Failed to load trash_index.json: $e');
    }
    _items
      ..clear()
      ..addAll(loaded);
  }

  Future<void> _saveIndex() {
    final snapshot = jsonEncode(_items.map((e) => e.toJson()).toList());
    return _saveChain = _saveChain.catchError((_) {}).then((_) async {
      try {
        await _trashRootDir.create(recursive: true);
        final tmp = File('${_indexFile.path}.tmp');
        await tmp.writeAsString(snapshot, flush: true);
        await tmp.rename(_indexFile.path);
      } catch (e) {
        _log.warning('Failed to save trash_index.json: $e');
      }
    });
  }

  Future<void> _moveFileSafe(File src, File dst) async {
    await dst.parent.create(recursive: true);
    try {
      await src.rename(dst.path);
    } on FileSystemException catch (e) {
      const exdev = 18;
      if (e.osError?.errorCode == exdev) {
        await src.copy(dst.path);
        await src.delete();
      } else {
        rethrow;
      }
    }
  }

  Future<void> _deleteItemDir(String id) async {
    final dir = Directory(p.join(_trashRootDir.path, id));
    if (dir.existsSync()) {
      try {
        await dir.delete(recursive: true);
      } catch (e) {
        _log.warning('Failed to delete trash item dir $id: $e');
      }
    }
  }

  /// Moves all `.sbn2` / `.sbn` notes recursively inside [folderPath] to trash.
  Future<List<TrashedNote>> moveFolderNotesToTrash(String folderPath) async {
    final normFolder = folderPath.replaceAll('\\', '/');
    final dir = Directory(FileManager.documentsDirectory + normFolder);
    if (!dir.existsSync()) return const [];
    final trashed = <TrashedNote>[];
    final rootPath = FileManager.documentsDirectory.replaceAll('\\', '/');
    final files = <String>[];
    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      final fullNorm = entity.path.replaceAll('\\', '/');
      if (fullNorm.endsWith(Editor.extension) ||
          fullNorm.endsWith(Editor.extensionOldJson)) {
        final rel = fullNorm.replaceFirst(rootPath, '');
        if (!isTrashPath(rel)) files.add(rel);
      }
    }
    for (final rel in files) {
      final item = await moveToTrash(rel);
      if (item != null) trashed.add(item);
    }
    return trashed;
  }

  /// Moves a note (with its extension, e.g. `/folder/Note.sbn2`) and all
  /// associated assets (`.p`, `.0`, `.1`, ..., `.bak`) into `.evoru_trash/<id>/`.
  Future<TrashedNote?> moveToTrash(String filePathWithExt) async {
    await ensureLoaded();
    var normalized = filePathWithExt.replaceAll('\\', '/');
    if (!normalized.startsWith('/')) normalized = '/$normalized';

    final mainFile = FileManager.getFile(normalized);
    if (!mainFile.existsSync()) return null;

    final id =
        '${DateTime.now().millisecondsSinceEpoch}_${++_idCounter}';
    final itemDir = Directory(p.join(_trashRootDir.path, id));
    await itemDir.create(recursive: true);

    // Move main file first; only pop Drive sync index after local move succeeds.
    final ext = normalized.endsWith(Editor.extension)
        ? Editor.extension
        : (normalized.endsWith(Editor.extensionOldJson)
              ? Editor.extensionOldJson
              : p.extension(normalized));
    final mainStoredFile = File(p.join(itemDir.path, 'note$ext'));
    await _moveFileSafe(mainFile, mainStoredFile);

    final driveFileId = await DriveBackupService.instance
        .popDriveFileIdForPath(normalized);
    final driveSidecarIds = await DriveBackupService.instance
        .popDriveSidecarFileIdsForPath(normalized);

    // Move associated files: .p, .0, .1, ..., .bak
    final assetSuffixes = <String>[];
    final previewFile = FileManager.getFile('$normalized.p');
    if (previewFile.existsSync()) {
      await _moveFileSafe(
        previewFile,
        File(p.join(itemDir.path, 'note$ext.p')),
      );
      assetSuffixes.add('.p');
    }

    for (int assetNumber = 0; true; assetNumber++) {
      final suffix = '.$assetNumber';
      final assetFile = FileManager.getFile('$normalized$suffix');
      if (assetFile.existsSync()) {
        await _moveFileSafe(
          assetFile,
          File(p.join(itemDir.path, 'note$ext$suffix')),
        );
        assetSuffixes.add(suffix);
      } else {
        break;
      }
    }

    for (final sidecar in const ['.bak', '.corrupt']) {
      final sidecarFile = File('${mainFile.path}$sidecar');
      if (sidecarFile.existsSync()) {
        try {
          await sidecarFile.delete();
        } catch (_) {}
      }
    }

    // Update FileManager references and notify listeners
    FileManager.onNoteMovedToTrash(normalized);

    final baseWithoutExt = normalized.endsWith(ext) && ext.isNotEmpty
        ? p.posix.basename(normalized.substring(0, normalized.length - ext.length))
        : p.posix.basenameWithoutExtension(normalized);
    final parentFolder = p.posix.dirname(normalized);

    final trashed = TrashedNote(
      id: id,
      originalPath: normalized,
      name: baseWithoutExt,
      originalFolder: parentFolder == '.' ? '/' : parentFolder,
      deletedAt: DateTime.now().toUtc(),
      driveFileId: driveFileId,
      assetSuffixes: assetSuffixes,
    );

    _items.insert(0, trashed);
    await _saveIndex();
    notifyListeners();

    // Optionally move to Google Drive trash (PATCH trashed=true, NEVER permanent DELETE)
    if (stows.driveTrashOnLocalDelete.value) {
      if (driveFileId != null && driveFileId.isNotEmpty) {
        unawaited(DriveBackupService.instance.trashRemoteFile(driveFileId));
      }
      for (final sidecarId in driveSidecarIds) {
        unawaited(DriveBackupService.instance.trashRemoteFile(sidecarId));
      }
    }

    return trashed;
  }

  /// Restores a trashed note back to its original folder (recreating the folder
  /// if needed, and suffixing the filename if a note with the same name exists).
  Future<String?> restoreNote(String id) async {
    await ensureLoaded();
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx == -1) return null;
    final item = _items[idx];

    final ext = item.originalPath.endsWith(Editor.extension)
        ? Editor.extension
        : (item.originalPath.endsWith(Editor.extensionOldJson)
              ? Editor.extensionOldJson
              : p.extension(item.originalPath));

    final itemDir = Directory(p.join(_trashRootDir.path, item.id));
    final storedMain = File(p.join(itemDir.path, 'note$ext'));
    if (!storedMain.existsSync()) {
      _items.removeAt(idx);
      await _deleteItemDir(item.id);
      await _saveIndex();
      notifyListeners();
      return null;
    }

    // Avoid overwriting any existing note at originalPath
    final targetPath = await FileManager.suffixFilePathToMakeItUnique(
      item.originalPath,
    );
    final targetFile = FileManager.getFile(targetPath);
    await targetFile.parent.create(recursive: true);

    await _moveFileSafe(storedMain, targetFile);

    for (final suffix in item.assetSuffixes) {
      final storedAsset = File(p.join(itemDir.path, 'note$ext$suffix'));
      if (storedAsset.existsSync()) {
        final targetAsset = FileManager.getFile('$targetPath$suffix');
        await _moveFileSafe(storedAsset, targetAsset);
      }
    }

    await _deleteItemDir(item.id);
    _items.removeAt(idx);
    await _saveIndex();
    notifyListeners();

    FileManager.onNoteRestoredFromTrash(targetPath);

    if (item.driveFileId != null && item.driveFileId!.isNotEmpty) {
      unawaited(
        DriveBackupService.instance.untrashRemoteFile(
          item.driveFileId!,
          targetPath,
        ),
      );
    }

    return targetPath;
  }

  /// Permanently deletes a single note from local trash (never touches Drive).
  Future<void> permanentlyDelete(String id) async {
    await ensureLoaded();
    await _deleteItemDir(id);
    _items.removeWhere((e) => e.id == id);
    await _saveIndex();
    notifyListeners();
  }

  /// Permanently deletes all notes from local trash (never touches Drive).
  Future<void> emptyTrash() async {
    await ensureLoaded();
    for (final item in _items.toList()) {
      await _deleteItemDir(item.id);
    }
    _items.clear();
    await _saveIndex();
    notifyListeners();
  }
}
