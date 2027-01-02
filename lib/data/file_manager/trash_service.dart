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
  final String originalPath; // '/folder/Note.sbn2' or '/folder' for folders
  final String name; // 'Note' or 'folder'
  final String originalFolder; // '/folder' or '/'
  final DateTime deletedAt;
  final String? driveFileId;
  final List<String> assetSuffixes; // e.g. ['.p', '.0', '.1']
  final bool isFolder;
  final List<TrashedNote> folderNotes;

  const new({
    required this.id,
    required this.originalPath,
    required this.name,
    required this.originalFolder,
    required this.deletedAt,
    this.driveFileId,
    this.assetSuffixes = const [],
    this.isFolder = false,
    this.folderNotes = const [],
  });

  static bool _looksLikeFolderPath(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.endsWith('/')) return true;
    if (trimmed.endsWith(Editor.extension) ||
        trimmed.endsWith(Editor.extensionOldJson)) {
      return false;
    }
    return p.posix.extension(trimmed).isEmpty;
  }

  /// True if this trash entry represents a folder (explicitly flagged or
  /// stored with a directory path lacking a note file extension).
  bool get isFolderEntry => isFolder || _looksLikeFolderPath(originalPath);

  /// Returns remaining days for [retentionDays], or `-1` when auto-delete is
  /// disabled (`retentionDays <= 0`).
  int daysRemainingFor(int retentionDays, {DateTime? now}) {
    if (retentionDays <= 0) return -1;
    final elapsed = (now ?? DateTime.now())
        .toUtc()
        .difference(deletedAt.toUtc())
        .inDays;
    return (retentionDays - elapsed).clamp(0, retentionDays);
  }

  /// Returns whether this entry has expired under [retentionDays].
  /// Always `false` when auto-delete is disabled (`retentionDays <= 0`).
  bool isExpiredFor(int retentionDays, {DateTime? now}) {
    if (retentionDays <= 0) return false;
    final elapsed = (now ?? DateTime.now())
        .toUtc()
        .difference(deletedAt.toUtc())
        .inDays;
    return elapsed >= retentionDays;
  }

  int get daysRemaining => daysRemainingFor(TrashService.activeRetentionDays);

  bool get isExpired => isExpiredFor(TrashService.activeRetentionDays);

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
    if (isFolder) 'isFolder': true,
    if (folderNotes.isNotEmpty)
      'folderNotes': folderNotes.map((e) => e.toJson()).toList(),
  };

  factory fromJson(Map<String, dynamic> json) {
    final rawSuffixes = json['assetSuffixes'];
    final suffixes = rawSuffixes is List
        ? rawSuffixes.map((e) => '$e').toList()
        : <String>[];
    final rawFolderNotes = json['folderNotes'];
    final nestedNotes = rawFolderNotes is List
        ? [
            for (final entry in rawFolderNotes)
              if (entry is Map)
                TrashedNote.fromJson(Map<String, dynamic>.from(entry)),
          ]
        : const <TrashedNote>[];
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
      isFolder: json['isFolder'] == true,
      folderNotes: nestedNotes,
    );
  }
}

/// Manages Evoru's configurable local trash folder (`.evoru_trash/`) and
/// coordinates safe trash/untrash operations with Google Drive.
class TrashService extends ChangeNotifier {
  new _();
  static final instance = TrashService._();

  static final _log = Logger('TrashService');

  static const trashFolderName = '.evoru_trash';
  static const _indexFileName = 'trash_index.json';
  static const defaultRetentionDays = 30;
  static const retentionOptions = <int>[7, 14, 30, 60, 0];

  /// Active retention period in days from user settings (`0` = never auto-delete).
  static int get activeRetentionDays => stows.trashRetentionDays.value;
  static int get retentionDays => activeRetentionDays;
  static bool get isAutoDeleteDisabled => activeRetentionDays <= 0;

  final List<TrashedNote> _items = [];
  var _loaded = false;
  var _idCounter = 0;

  List<TrashedNote> get items => List.unmodifiable(_items);
  int get count => _items.length;

  /// All trashed note paths, including notes inside trashed folders.
  Set<String> get allTrashedOriginalPaths {
    final result = <String>{};
    for (final item in _items) {
      if (!item.isFolderEntry) {
        result.add(item.originalPath);
      }
      for (final child in item.folderNotes) {
        result.add(child.originalPath);
      }
    }
    return result;
  }

  /// All Drive file IDs currently in local trash (notes + trashed folder notes).
  Set<String> get allTrashedDriveFileIds {
    final result = <String>{};
    for (final item in _items) {
      if (item.driveFileId != null && item.driveFileId!.isNotEmpty) {
        result.add(item.driveFileId!);
      }
      for (final child in item.folderNotes) {
        if (child.driveFileId != null && child.driveFileId!.isNotEmpty) {
          result.add(child.driveFileId!);
        }
      }
    }
    return result;
  }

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
  Future<void>? _saveChain;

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

  /// Loads trash index and permanently removes expired items according to
  /// `stows.trashRetentionDays` (`0` disables auto-purge).
  Future<void> initAndCleanup() async {
    try {
      await stows.trashRetentionDays.waitUntilRead();
      await cleanupExpired();
    } catch (e) {
      _log.warning('Trash initAndCleanup failed: $e');
    }
  }

  /// Purges items older than [retentionDays] (defaults to [activeRetentionDays]).
  /// When retention is `<= 0` ("Never"), auto-purge is strictly disabled.
  Future<int> cleanupExpired({int? retentionDays, DateTime? now}) async {
    await ensureLoaded();
    final effectiveDays = retentionDays ?? activeRetentionDays;
    if (effectiveDays <= 0) {
      notifyListeners();
      return 0;
    }
    final expired = _items
        .where((item) => item.isExpiredFor(effectiveDays, now: now))
        .toList();
    if (expired.isNotEmpty) {
      for (final item in expired) {
        await _deleteItemDir(item.id);
        _items.removeWhere((e) => e.id == item.id);
      }
      await _saveIndex();
      _log.info('Cleaned up ${expired.length} expired item(s) from trash.');
    }
    notifyListeners();
    return expired.length;
  }

  Future<void> _loadIndex() async {
    final loaded = <TrashedNote>[];
    try {
      final file = _indexFile;
      if (file.existsSync()) {
        final raw = jsonDecode(file.readAsStringSync());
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
    final prev = _saveChain;
    Future<void> writeSnapshot() async {
      try {
        await _trashRootDir.create(recursive: true);
        final tmp = File('${_indexFile.path}.tmp');
        await tmp.writeAsString(snapshot, flush: true);
        await tmp.rename(_indexFile.path);
      } catch (e) {
        _log.warning('Failed to save trash_index.json: $e');
      }
    }

    final next = prev == null
        ? writeSnapshot()
        : prev.catchError((_) {}).then((_) => writeSnapshot());
    _saveChain = next;
    return next.whenComplete(() {
      if (identical(_saveChain, next)) {
        _saveChain = null;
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

  Future<TrashedNote?> _moveSingleNoteToDir(
    String filePathWithExt,
    Directory targetItemDir, {
    required String itemId,
  }) async {
    var normalized = filePathWithExt.replaceAll('\\', '/');
    if (!normalized.startsWith('/')) normalized = '/$normalized';

    final mainFile = FileManager.getFile(normalized);
    if (!mainFile.existsSync()) return null;

    await targetItemDir.create(recursive: true);

    // Move main file first; only pop Drive sync index after local move succeeds.
    final ext = normalized.endsWith(Editor.extension)
        ? Editor.extension
        : (normalized.endsWith(Editor.extensionOldJson)
              ? Editor.extensionOldJson
              : p.extension(normalized));
    final mainStoredFile = File(p.join(targetItemDir.path, 'note$ext'));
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
        File(p.join(targetItemDir.path, 'note$ext.p')),
      );
      assetSuffixes.add('.p');
    }

    for (int assetNumber = 0; true; assetNumber++) {
      final suffix = '.$assetNumber';
      final assetFile = FileManager.getFile('$normalized$suffix');
      if (assetFile.existsSync()) {
        await _moveFileSafe(
          assetFile,
          File(p.join(targetItemDir.path, 'note$ext$suffix')),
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
        ? p.posix.basename(
            normalized.substring(0, normalized.length - ext.length),
          )
        : p.posix.basenameWithoutExtension(normalized);
    final parentFolder = p.posix.dirname(normalized);

    // Optionally move to Google Drive trash (PATCH trashed=true, NEVER permanent DELETE)
    if (stows.driveTrashOnLocalDelete.value) {
      if (driveFileId != null && driveFileId.isNotEmpty) {
        unawaited(DriveBackupService.instance.trashRemoteFile(driveFileId));
      }
      for (final sidecarId in driveSidecarIds) {
        unawaited(DriveBackupService.instance.trashRemoteFile(sidecarId));
      }
    }

    return TrashedNote(
      id: itemId,
      originalPath: normalized,
      name: baseWithoutExt,
      originalFolder: parentFolder == '.' ? '/' : parentFolder,
      deletedAt: DateTime.now().toUtc(),
      driveFileId: driveFileId,
      assetSuffixes: assetSuffixes,
    );
  }

  /// Moves a folder and all `.sbn2` / `.sbn` notes recursively inside
  /// [folderPath] to trash as a single folder entry.
  Future<List<TrashedNote>> moveFolderNotesToTrash(String folderPath) async {
    await ensureLoaded();
    var normFolder = folderPath.replaceAll('\\', '/');
    if (!normFolder.startsWith('/')) normFolder = '/$normFolder';
    while (normFolder.length > 1 && normFolder.endsWith('/')) {
      normFolder = normFolder.substring(0, normFolder.length - 1);
    }

    final dir = Directory(FileManager.documentsDirectory + normFolder);
    if (!dir.existsSync()) return const [];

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

    final folderId =
        '${DateTime.now().millisecondsSinceEpoch}_${++_idCounter}';
    final folderTrashDir = Directory(p.join(_trashRootDir.path, folderId));
    await folderTrashDir.create(recursive: true);

    final childNotes = <TrashedNote>[];
    for (final rel in files) {
      final childId =
          '${DateTime.now().millisecondsSinceEpoch}_${++_idCounter}';
      final childDir = Directory(p.join(folderTrashDir.path, childId));
      final moved = await _moveSingleNoteToDir(rel, childDir, itemId: childId);
      if (moved != null) childNotes.add(moved);
    }

    final folderName = p.posix.basename(normFolder);
    final parentFolder = p.posix.dirname(normFolder);
    final folderEntry = TrashedNote(
      id: folderId,
      originalPath: normFolder,
      name: folderName,
      originalFolder: parentFolder == '.' ? '/' : parentFolder,
      deletedAt: DateTime.now().toUtc(),
      isFolder: true,
      folderNotes: childNotes,
    );

    _items.insert(0, folderEntry);
    await _saveIndex();
    notifyListeners();
    if (stows.driveTrashOnLocalDelete.value) {
      unawaited(DriveBackupService.instance.pruneEmptyBackupFoldersIfSignedIn());
    }
    return [folderEntry];
  }

  /// Moves a note (with its extension, e.g. `/folder/Note.sbn2`) and all
  /// associated assets (`.p`, `.0`, `.1`, ..., `.bak`) into `.evoru_trash/<id>/`.
  Future<TrashedNote?> moveToTrash(String filePathWithExt) async {
    await ensureLoaded();
    final id = '${DateTime.now().millisecondsSinceEpoch}_${++_idCounter}';
    final itemDir = Directory(p.join(_trashRootDir.path, id));
    final trashed = await _moveSingleNoteToDir(
      filePathWithExt,
      itemDir,
      itemId: id,
    );
    if (trashed == null) return null;

    _items.insert(0, trashed);
    await _saveIndex();
    notifyListeners();
    return trashed;
  }

  Future<String?> _restoreSingleNoteFromDir(
    TrashedNote note,
    Directory itemDir,
  ) async {
    final ext = note.originalPath.endsWith(Editor.extension)
        ? Editor.extension
        : (note.originalPath.endsWith(Editor.extensionOldJson)
              ? Editor.extensionOldJson
              : p.extension(note.originalPath));

    final storedMain = File(p.join(itemDir.path, 'note$ext'));
    if (!storedMain.existsSync()) return null;

    final targetPath = await FileManager.suffixFilePathToMakeItUnique(
      note.originalPath,
    );
    final targetFile = FileManager.getFile(targetPath);
    await targetFile.parent.create(recursive: true);

    await _moveFileSafe(storedMain, targetFile);

    for (final suffix in note.assetSuffixes) {
      final storedAsset = File(p.join(itemDir.path, 'note$ext$suffix'));
      if (storedAsset.existsSync()) {
        final targetAsset = FileManager.getFile('$targetPath$suffix');
        await _moveFileSafe(storedAsset, targetAsset);
      }
    }

    FileManager.onNoteRestoredFromTrash(targetPath);

    if (note.driveFileId != null && note.driveFileId!.isNotEmpty) {
      unawaited(
        DriveBackupService.instance.untrashRemoteFile(
          note.driveFileId!,
          targetPath,
        ),
      );
    }

    return targetPath;
  }

  /// Restores a trashed note or folder back to its original path (recreating
  /// directories as needed, and suffixing filenames if conflicts exist).
  Future<String?> restoreNote(String id) async {
    await ensureLoaded();
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx == -1) return null;
    final item = _items[idx];
    final itemDir = Directory(p.join(_trashRootDir.path, item.id));

    if (item.isFolderEntry) {
      final restoredFolder = Directory(
        FileManager.documentsDirectory + item.originalPath,
      );
      await restoredFolder.create(recursive: true);
      for (final child in item.folderNotes) {
        final childDir = Directory(p.join(itemDir.path, child.id));
        await _restoreSingleNoteFromDir(child, childDir);
      }
      await _deleteItemDir(item.id);
      _items.removeAt(idx);
      await _saveIndex();
      notifyListeners();
      FileManager.onFolderRestoredFromTrash(item.originalPath);
      return item.originalPath;
    }

    final targetPath = await _restoreSingleNoteFromDir(item, itemDir);
    await _deleteItemDir(item.id);
    _items.removeAt(idx);
    await _saveIndex();
    notifyListeners();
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
