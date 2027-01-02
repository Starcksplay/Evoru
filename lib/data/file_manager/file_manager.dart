import 'dart:async';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:saber/components/home/sort_button.dart';
import 'package:saber/data/drive/drive_backup_service.dart';
import 'package:saber/data/editor/sdocx_importer.dart';
import 'package:saber/data/file_manager/note_position_service.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:saber/pages/editor/editor.dart';
import 'package:saver_gallery/saver_gallery.dart';
import 'package:share_plus/share_plus.dart';

/// A collection of cross-platform utility functions for working with a virtual file system.
class FileManager {
  // disable constructor
  new _();

  static final log = Logger('FileManager');

  static const appRootDirectoryPrefix = 'Saber';
  static const trashFolderName = '.evoru_trash';

  static bool _isInsideTrash(String path) {
    final norm = path.replaceAll('\\', '/');
    return norm == trashFolderName ||
        norm == '/$trashFolderName' ||
        norm.startsWith('$trashFolderName/') ||
        norm.startsWith('/$trashFolderName/') ||
        norm.contains('/$trashFolderName/');
  }

  /// This isn't final because isolates sometimes init multiple times.
  /// Realistically, this value never changes.
  static late String documentsDirectory;

  static final fileWriteStream = StreamController<FileOperation>.broadcast();
  static StreamSubscription<FileSystemEvent>? _rootWatchSub;
  static final Map<String, Future<void>> _writeQueues = {};

  static String _sanitisePath(String path) {
    final normalized = path.replaceAll('\\', '/');
    if (shouldUseRawFilePath) return File(path).path;
    final clean = p.posix.normalize(normalized);
    if (clean == '..' || clean.startsWith('../')) {
      throw ArgumentError.value(path, 'path', 'Path escapes documents root');
    }
    return clean;
  }

  /// A regex that matches the file names/paths of asset files,
  /// including previews, e.g. `mynote.sbn2.1`.
  static final assetFileRegex = RegExp(r'\.sbn2?\.[\dp]+$');

  /// Forbidden names for files and directories (on any/all platforms).
  /// These patterns match the base name only (not the full path).
  /// Source: https://stackoverflow.com/a/31976060/
  static List<(String, RegExp)> _getForbiddenFilenamePatterns() => [
    (
      t.home.renameNote.noteNameForbiddenCharacters,
      RegExp(r'[<>:"/\\|?*\x00-\x1F]'),
    ),
    (
      t.home.renameNote.noteNameReserved,
      RegExp(
        r'^((con|prn|aux|nul|com[1-9]|lpt[1-9])(\..*)?)|\.+$',
        caseSensitive: false,
      ),
    ),
  ];
  static String? validateFilename(String filename) {
    if (filename.isEmpty) return t.home.renameNote.noteNameEmpty;
    for (final (error, regexp) in _getForbiddenFilenamePatterns()) {
      if (regexp.hasMatch(filename)) return error;
    }
    return null;
  }

  static Future<void> init({
    String? documentsDirectory,
    bool shouldWatchRootDirectory = true,
  }) async {
    FileManager.documentsDirectory =
        documentsDirectory ?? await getDocumentsDirectory();

    if (shouldWatchRootDirectory) unawaited(watchRootDirectory());
  }

  static Future<String> getDocumentsDirectory() async =>
      stows.customDataDir.value ?? await getDefaultDocumentsDirectory();

  static Future<String> getDefaultDocumentsDirectory() async =>
      '${(await getApplicationDocumentsDirectory()).path}/$appRootDirectoryPrefix';

  static Future<void> migrateDataDir() async {
    final oldDir = Directory(documentsDirectory);
    final newDir = Directory(await getDocumentsDirectory());
    if (oldDir.path == newDir.path) return;
    log.info('Migrating data directory from $oldDir to $newDir');

    late final oldDirEmpty = oldDir.existsSync()
        ? oldDir.listSync().isEmpty
        : true;
    late final newDirEmpty = newDir.existsSync()
        ? newDir.listSync().isEmpty
        : true;

    if (!oldDirEmpty && !newDirEmpty) {
      log.severe('New and old data directory aren\'t empty, can\'t migrate');
      return;
    }

    if (oldDirEmpty) {
      log.fine('Old data directory is empty or missing, nothing to migrate');
    } else {
      await moveDirContents(oldDir: oldDir, newDir: newDir);
      await oldDir.delete(recursive: true);
    }
    documentsDirectory = newDir.path;
    await watchRootDirectory();
  }

  static Future<void> moveDirContents({
    required Directory oldDir,
    required Directory newDir,
  }) async {
    await newDir.create(recursive: true);

    await for (final entity in oldDir.list(recursive: true)) {
      // Get the path under oldDir and map it into newDir.
      final relative = p.relative(entity.path, from: oldDir.path);
      final targetPath = p.join(newDir.path, relative);

      if (entity is Directory) {
        await Directory(targetPath).create(recursive: true);
        continue;
      }

      if (entity is File) {
        // Ensure TARGET parent exists before rename/copy
        await File(targetPath).parent.create(recursive: true);

        try {
          await entity.rename(targetPath);
        } on FileSystemException catch (e) {
          // Cross device move, eg. private to public on android
          const exdev = 18;
          if (e.osError?.errorCode == exdev) {
            await entity.copy(targetPath);
            await entity.delete();
          } else {
            rethrow;
          }
        }
      }
    }
  }

  @visibleForTesting
  static Future<void> watchRootDirectory() async {
    await _rootWatchSub?.cancel();
    _rootWatchSub = null;
    final rootDir = Directory(documentsDirectory);
    await rootDir.create(recursive: true);
    if (Platform.isIOS) return;
    final normalizedRoot = documentsDirectory.replaceAll('\\', '/');
    _rootWatchSub = rootDir.watch(recursive: true).listen(
      (event) {
        final FileOperationType type = switch (event.type) {
          FileSystemEvent.delete => .delete,
          FileSystemEvent.create => .write,
          FileSystemEvent.modify => .write,
          FileSystemEvent.move => .write,
          _ =>
            kDebugMode
                ? throw UnimplementedError(
                    'Unhandled FileSystemEvent type: ${event.type}',
                  )
                : .write,
        };
        final String path = event.path
            .replaceAll('\\', '/')
            // The path may or may not be relative,
            // so remove the root directory path to make sure it's relative.
            .replaceFirst(normalizedRoot, '');
        broadcastFileWrite(type, path);
      },
      onError: (Object error) {
        log.warning('watchRootDirectory error: $error');
      },
    );
  }

  @visibleForTesting
  static void broadcastFileWrite(FileOperationType type, String path) {
    if (!fileWriteStream.hasListener) return;
    if (path.endsWith('.tmp') ||
        path.endsWith('.bak') ||
        path.endsWith('.corrupt')) {
      return;
    }
    if (_isInsideTrash(path)) return;

    // remove extension
    if (path.endsWith(Editor.extension)) {
      path = path.substring(0, path.length - Editor.extension.length);
    } else if (path.endsWith(Editor.extensionOldJson)) {
      path = path.substring(0, path.length - Editor.extensionOldJson.length);
    }

    fileWriteStream.add(FileOperation(type, path));
  }

  /// Returns the contents of the file at [filePath].
  static Future<Uint8List?> readFile(String filePath, {int retries = 3}) async {
    filePath = _sanitisePath(filePath);

    Uint8List? result;
    final file = getFile(filePath);
    if (file.existsSync()) {
      try {
        result = await file.readAsBytes();
        if (result.isEmpty) result = null;
      } on PathNotFoundException {
        return null;
      }
    } else {
      retries = 0; // don't retry if the file doesn't exist
    }

    // If result is null, try again in case the file was locked.
    if (result == null && retries > 0) {
      await Future.delayed(const Duration(milliseconds: 100));
      return readFile(filePath, retries: retries - 1);
    }
    return result;
  }

  /// Whether getFile should just return File(filePath)
  /// instead of prefixing with the documents directory.
  /// This is useful for testing when test files
  /// aren't in the documents directory.
  @visibleForTesting
  static var shouldUseRawFilePath = false;

  static File getFile(String filePath) {
    if (shouldUseRawFilePath) {
      return File(filePath);
    } else {
      assert(
        filePath.startsWith('/'),
        'Expected filePath to start with a slash, got $filePath',
      );
      return File(documentsDirectory + filePath);
    }
  }

  static Directory getRootDirectory() => Directory(documentsDirectory);

  /// Writes [toWrite] to [filePath].
  ///
  /// The file at [toPath] will have its last modified timestamp set to
  /// [lastModified], if specified.
  /// This is useful when downloading remote files, to make sure that the
  /// timestamp is the same locally and remotely.
  static Future<void> writeFile(
    String filePath,
    List<int> toWrite, {
    bool awaitWrite = false,
    bool alsoUpload = true,
    DateTime? lastModified,
  }) async {
    filePath = _sanitisePath(filePath);
    log.fine('Writing to $filePath');

    await _saveFileAsRecentlyAccessed(filePath);

    final file = getFile(filePath);
    await _createFileDirectory(filePath);

    // Serialize concurrent writes to the same filePath so overlapping saves
    // never collide on `${file.path}.tmp` or `${file.path}.bak`.
    final prevWrite = _writeQueues[filePath] ?? Future<void>.value();
    Future<void> runWrite() async {
      await prevWrite.catchError((_) {});
      if (filePath.endsWith(Editor.extension)) {
        // Atomic write for .sbn2: write .tmp with flush -> backup valid existing file to .bak -> rename .tmp to final
        final tmpFile = File('${file.path}.tmp');
        final bakFile = File('${file.path}.bak');
        await tmpFile.writeAsBytes(toWrite, flush: true);
        if (lastModified != null) await tmpFile.setLastModified(lastModified);
        if (file.existsSync()) {
          final existingLen = file.lengthSync();
          if (existingLen > 0) {
            // Only overwrite .bak when the existing primary file looks valid
            // (non-empty and not flagged corrupted by a .corrupt quarantine).
            final corruptMarker = File('${file.path}.corrupt');
            if (!bakFile.existsSync() || !corruptMarker.existsSync()) {
              final bakTmp = File('${bakFile.path}.tmp');
              await file.copy(bakTmp.path);
              await bakTmp.rename(bakFile.path);
            }
          }
        }
        await tmpFile.rename(file.path);
        // Delete legacy .sbn if present
        final oldJsonFile = getFile(
          '${filePath.substring(0, filePath.length - Editor.extension.length)}'
          '${Editor.extensionOldJson}',
        );
        if (oldJsonFile.existsSync()) {
          try {
            await oldJsonFile.delete();
          } on PathNotFoundException {
            // already deleted
          }
        }
      } else {
        final tmpFile = File('${file.path}.tmp');
        await tmpFile.writeAsBytes(toWrite, flush: true);
        if (lastModified != null) await tmpFile.setLastModified(lastModified);
        await tmpFile.rename(file.path);
      }

      broadcastFileWrite(FileOperationType.write, filePath);
      if (filePath.endsWith(Editor.extension)) {
        _removeReferences(
          '${filePath.substring(0, filePath.length - Editor.extension.length)}'
          '${Editor.extensionOldJson}',
        );
      }
    }

    final writeFuture = runWrite();
    _writeQueues[filePath] = writeFuture;
    unawaited(
      writeFuture.whenComplete(() {
        if (identical(_writeQueues[filePath], writeFuture)) {
          _writeQueues.remove(filePath);
        }
      }).catchError((Object e, StackTrace st) {
        if (!awaitWrite) {
          log.warning('Async writeFile failed for $filePath: $e', e, st);
        }
      }),
    );
    if (awaitWrite) await writeFuture;
  }

  static Future<void> createFolder(String folderPath) async {
    folderPath = _sanitisePath(folderPath);

    final dir = Directory(documentsDirectory + folderPath);
    await dir.create(recursive: true);
  }

  static const _nativeShareChannel = MethodChannel(
    'com.starcksplay.evoru/native_share',
  );

  static String _mimeTypeForFileName(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.sba')) return 'application/zip';
    if (lower.endsWith('.sbn2')) return 'application/octet-stream';
    return '*/*';
  }

  @visibleForTesting
  static Future<bool> Function(
    String fileName,
    Uint8List bytes, {
    required bool isImage,
    required bool shareImage,
  })?
  debugExportInterceptor;

  @visibleForTesting
  static Future<bool> Function(
    List<({String fileName, Uint8List bytes})> files,
  )?
  debugExportFilesInterceptor;

  static Future<bool> exportFile(
    String fileName,
    Uint8List bytes, {
    bool isImage = false,
    bool shareImage = false,
    required BuildContext context,
  }) async {
    if (debugExportInterceptor != null) {
      return await debugExportInterceptor!(
        fileName,
        bytes,
        isImage: isImage,
        shareImage: shareImage,
      );
    }
    File? tempFile;
    bool keepTempFileForNativeShare = false;
    bool exported = false;
    Future<File> getTempFile() async {
      final tempFolder = (await getTemporaryDirectory()).path;
      final file = File('$tempFolder/$fileName');
      await file.writeAsBytes(bytes, flush: true);
      return file;
    }

    Future<bool> shareTempFile() async {
      tempFile = await getTempFile();
      if (Platform.isAndroid) {
        bool sharedNatively = false;
        try {
          await _nativeShareChannel.invokeMethod<bool>('shareFile', {
            'filePath': tempFile!.path,
            'mimeType': _mimeTypeForFileName(fileName),
          });
          sharedNatively = true;
          keepTempFileForNativeShare = true;
        } catch (e) {
          log.warning('Native share failed, falling back to share_plus: $e');
        }
        if (!sharedNatively) {
          await SharePlus.instance.share(
            ShareParams(files: [XFile(tempFile!.path)]),
          );
        }
        return true;
      } else if (Platform.isIOS || Platform.isMacOS) {
        if (!context.mounted) return false;
        final box = context.findRenderObject() as RenderBox;
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(tempFile!.path)],
            // iOS requires a sharePositionOrigin for the share sheet to appear
            sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
          ),
        );
        return true;
      } else {
        await SharePlus.instance.share(
          ShareParams(files: [XFile(tempFile!.path)]),
        );
        return true;
      }
    }

    if (Platform.isAndroid || Platform.isIOS) {
      if (isImage && !shareImage) {
        bool savedToGallery = false;
        try {
          final permissionGranted = await _requestPhotosPermission();
          if (permissionGranted) {
            final result = await SaverGallery.saveImage(
              Uint8List.fromList(bytes),
              fileName: fileName,
              albumPath: 'Evoru',
              skipIfExists: false,
            );
            savedToGallery = result.isSuccess;
            if (!savedToGallery) {
              log.warning(
                'SaverGallery.saveImage failed for $fileName: ${result.errorMessage}',
              );
            }
          }
        } catch (e, st) {
          log.warning('SaverGallery.saveImage threw for $fileName', e, st);
        }
        if (savedToGallery) {
          exported = true;
        } else {
          // Fall back to the proven native share sheet if gallery save failed
          // or permission was denied, so image export never fails silently.
          exported = await shareTempFile();
        }
      } else {
        exported = await shareTempFile();
      }
    } else {
      // desktop, open save-as dialog
      final savedPath = await FilePicker.saveFile(
        fileName: fileName,
        initialDirectory: (await getDownloadsDirectory())?.path,
        bytes: bytes,
      );
      exported = savedPath != null;
    }

    // delete temp file if it isn't null and not needed by external Android share target
    if (!keepTempFileForNativeShare) {
      await tempFile?.delete();
    }
    return exported;
  }

  /// Shares multiple exported files (e.g., separate PNG pages) in a single
  /// share chooser on Android/iOS, or saves each on desktop.
  static Future<bool> exportFiles(
    List<({String fileName, Uint8List bytes})> files, {
    required BuildContext context,
  }) async {
    if (files.isEmpty) return false;
    if (debugExportFilesInterceptor != null) {
      return await debugExportFilesInterceptor!(files);
    }
    if (files.length == 1) {
      final single = files.first;
      return await exportFile(
        single.fileName,
        single.bytes,
        isImage: _mimeTypeForFileName(single.fileName).startsWith('image/'),
        shareImage: true,
        context: context,
      );
    }

    if (Platform.isAndroid || Platform.isIOS) {
      final tempFolder = (await getTemporaryDirectory()).path;
      final tempFiles = <File>[];
      var keepTempFilesForNativeShare = false;
      try {
        for (final entry in files) {
          final file = File('$tempFolder/${entry.fileName}');
          await file.writeAsBytes(entry.bytes, flush: true);
          tempFiles.add(file);
        }
        if (Platform.isAndroid) {
          var sharedNatively = false;
          try {
            await _nativeShareChannel.invokeMethod<bool>('shareFiles', {
              'filePaths': [for (final f in tempFiles) f.path],
              'mimeType': _mimeTypeForFileName(files.first.fileName),
            });
            sharedNatively = true;
            keepTempFilesForNativeShare = true;
          } catch (e) {
            log.warning(
              'Native shareFiles failed, falling back to share_plus: $e',
            );
          }
          if (!sharedNatively) {
            await SharePlus.instance.share(
              ShareParams(files: [for (final f in tempFiles) XFile(f.path)]),
            );
          }
          return true;
        } else {
          if (!context.mounted) return false;
          final box = context.findRenderObject() as RenderBox;
          await SharePlus.instance.share(
            ShareParams(
              files: [for (final f in tempFiles) XFile(f.path)],
              sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
            ),
          );
          return true;
        }
      } finally {
        if (!keepTempFilesForNativeShare) {
          for (final f in tempFiles) {
            if (f.existsSync()) await f.delete();
          }
        }
      }
    } else {
      var anySaved = false;
      final downloadsDir = (await getDownloadsDirectory())?.path;
      for (final entry in files) {
        final savedPath = await FilePicker.saveFile(
          fileName: entry.fileName,
          initialDirectory: downloadsDir,
          bytes: entry.bytes,
        );
        if (savedPath != null) anySaved = true;
      }
      return anySaved;
    }
  }

  static Future<bool> _requestPhotosPermission() async {
    if (Platform.isIOS) {
      return await Permission.photosAddOnly.request().isGranted;
    } else if (!Platform.isAndroid) {
      return true;
    }

    final sdkInt = await DeviceInfoPlugin().androidInfo.then(
      (info) => info.version.sdkInt,
    );
    // Android 10+ (API 29+) writes to MediaStore gallery without storage permissions
    if (sdkInt >= 29) {
      return true;
    }
    return await Permission.storage.request().isGranted;
  }

  /// Moves a file from [fromPath] to [toPath], returning its final path.
  ///
  /// If a file already exists at [toPath], [fromPath] will be suffixed with
  /// a number e.g. "file (1)". If [replaceExistingFile] is true, the existing
  /// file will be overwritten instead.
  ///
  /// If [replaceExistingFile] is true but the file is a reserved file name,
  /// the filename will be suffixed with a number instead
  /// (like if [replaceExistingFile] was false).
  static Future<String> moveFile(
    String fromPath,
    String toPath, {
    bool replaceExistingFile = false,
    bool alsoMoveAssets = true,
  }) async {
    fromPath = _sanitisePath(fromPath);
    toPath = _sanitisePath(toPath);

    if (!toPath.contains('/')) {
      // if toPath is a relative path
      toPath = fromPath.substring(0, fromPath.lastIndexOf('/') + 1) + toPath;
    }

    if (!replaceExistingFile || Editor.isReservedPath(toPath)) {
      toPath = await suffixFilePathToMakeItUnique(
        toPath,
        currentPath: fromPath,
      );
    }

    if (fromPath == toPath) return toPath;

    final fromFile = getFile(fromPath);
    final toFile = getFile(toPath);
    await _createFileDirectory(toPath);
    if (fromFile.existsSync()) {
      await fromFile.rename(toFile.path);
    } else {
      log.warning('Tried to move non-existent file from $fromPath to $toPath');
    }

    // Move or clean up sidecars (.bak, .corrupt, notebook covers) so old
    // backups never resurrect a moved/renamed note.
    for (final sidecar in const ['.bak', '.corrupt']) {
      final srcSidecar = File('${fromFile.path}$sidecar');
      if (srcSidecar.existsSync()) {
        try {
          await srcSidecar.rename('${toFile.path}$sidecar');
        } catch (_) {
          try {
            await srcSidecar.delete();
          } catch (_) {}
        }
      }
    }
    if (fromPath.endsWith(Editor.extension) ||
        fromPath.endsWith(Editor.extensionOldJson)) {
      final fromBase = fromPath.endsWith(Editor.extension)
          ? fromPath.substring(0, fromPath.length - Editor.extension.length)
          : fromPath.substring(
              0,
              fromPath.length - Editor.extensionOldJson.length,
            );
      final toBase = toPath.endsWith(Editor.extension)
          ? toPath.substring(0, toPath.length - Editor.extension.length)
          : toPath.substring(
              0,
              toPath.length - Editor.extensionOldJson.length,
            );
      for (final coverExt in const ['.cover.txt', '.cover.img']) {
        final srcCover = getFile('$fromBase$coverExt');
        if (srcCover.existsSync()) {
          try {
            await srcCover.rename(getFile('$toBase$coverExt').path);
          } catch (_) {}
        }
      }
    }

    _renameReferences(fromPath, toPath);
    broadcastFileWrite(FileOperationType.delete, fromPath);
    broadcastFileWrite(FileOperationType.write, toPath);

    if (fromPath.endsWith(Editor.extension) &&
        toPath.endsWith(Editor.extension) &&
        !_isInsideTrash(fromPath) &&
        !_isInsideTrash(toPath)) {
      unawaited(DriveBackupService.instance.moveOrRenameNote(fromPath, toPath));
      unawaited(NotePositionService.instance.renameOrMove(fromPath, toPath));
      final oldNoExt = NotePositionService.normalizeNotePath(fromPath);
      final newNoExt = NotePositionService.normalizeNotePath(toPath);
      if (stows.lastOpenedNotePath.value == oldNoExt) {
        stows.lastOpenedNotePath.value = newNoExt;
      }
    }

    if (alsoMoveAssets && !assetFileRegex.hasMatch(fromPath)) {
      final assets = <String>[];
      for (int assetNumber = 0; true; assetNumber++) {
        final assetFile = getFile('$fromPath.$assetNumber');
        if (assetFile.existsSync()) {
          assets.add('$assetNumber');
        } else {
          break;
        }
      }
      {
        const assetNumber = 'p';
        final assetFile = getFile('$fromPath.$assetNumber');
        if (assetFile.existsSync()) {
          assets.add(assetNumber);
        }
      }

      await Future.wait([
        for (final assetNumber in assets)
          moveFile(
            '$fromPath.$assetNumber',
            '$toPath.$assetNumber',
            replaceExistingFile: replaceExistingFile,
          ),
      ]);
    }

    return toPath;
  }

  static void onNoteMovedToTrash(String filePath) {
    filePath = _sanitisePath(filePath);
    _removeReferences(filePath);
    broadcastFileWrite(FileOperationType.delete, filePath);
    if (!assetFileRegex.hasMatch(filePath)) {
      unawaited(NotePositionService.instance.remove(filePath));
      if (stows.lastOpenedNotePath.value ==
          NotePositionService.normalizeNotePath(filePath)) {
        stows.lastOpenedNotePath.value = '';
      }
    }
  }

  static void onNoteRestoredFromTrash(String filePath) {
    filePath = _sanitisePath(filePath);
    unawaited(_saveFileAsRecentlyAccessed(filePath));
    broadcastFileWrite(FileOperationType.write, filePath);
  }

  static void onFolderRestoredFromTrash(String folderPath) {
    folderPath = _sanitisePath(folderPath);
    broadcastFileWrite(FileOperationType.write, folderPath);
  }

  static Future deleteFile(
    String filePath, {
    bool alsoUpload = true,
    bool alsoDeleteAssets = true,
  }) async {
    filePath = _sanitisePath(filePath);

    final file = getFile(filePath);
    if (!file.existsSync()) return;
    await file.delete();
    for (final sidecar in const ['.bak', '.corrupt']) {
      final sidecarFile = File('${file.path}$sidecar');
      if (sidecarFile.existsSync()) {
        try {
          await sidecarFile.delete();
        } catch (_) {}
      }
    }
    if (filePath.endsWith(Editor.extension) ||
        filePath.endsWith(Editor.extensionOldJson)) {
      final base = filePath.endsWith(Editor.extension)
          ? filePath.substring(0, filePath.length - Editor.extension.length)
          : filePath.substring(
              0,
              filePath.length - Editor.extensionOldJson.length,
            );
      for (final coverExt in const ['.cover.txt', '.cover.img']) {
        final coverFile = getFile('$base$coverExt');
        if (coverFile.existsSync()) {
          try {
            await coverFile.delete();
          } catch (_) {}
        }
      }
    }

    _removeReferences(filePath);
    broadcastFileWrite(FileOperationType.delete, filePath);
    if (!assetFileRegex.hasMatch(filePath)) {
      unawaited(NotePositionService.instance.remove(filePath));
      if (stows.lastOpenedNotePath.value ==
          NotePositionService.normalizeNotePath(filePath)) {
        stows.lastOpenedNotePath.value = '';
      }
    }

    if (alsoDeleteAssets && !assetFileRegex.hasMatch(filePath)) {
      final assets = <int>[];
      for (int assetNumber = 0; true; assetNumber++) {
        final assetFile = getFile('$filePath.$assetNumber');
        if (assetFile.existsSync()) {
          assets.add(assetNumber);
        } else {
          break;
        }
      }

      final previewFile = getFile('$filePath.p');
      await Future.wait([
        for (final assetNumber in assets)
          deleteFile('$filePath.$assetNumber', alsoDeleteAssets: false),
        if (previewFile.existsSync())
          deleteFile('$filePath.p', alsoDeleteAssets: false),
      ]);
    }
  }

  static Future removeUnusedAssets(
    String filePath, {
    required int numAssets,
  }) async {
    final futures = <Future>[];

    for (int assetNumber = numAssets; true; assetNumber++) {
      final assetPath = '$filePath.$assetNumber';
      if (getFile(assetPath).existsSync()) {
        futures.add(deleteFile(assetPath));
      } else {
        break;
      }
    }

    await Future.wait(futures);
  }

  static Future renameDirectory(String directoryPath, String newName) async {
    directoryPath = _sanitisePath(directoryPath);
    while (directoryPath.length > 1 && directoryPath.endsWith('/')) {
      directoryPath = directoryPath.substring(0, directoryPath.length - 1);
    }

    final directory = Directory(documentsDirectory + directoryPath);
    if (!directory.existsSync()) return;

    /// recursively find children of [directory] for [_renameReferences]
    final List<String> children = [];
    final dirNormLen = directory.path.length;
    await for (final entity in directory.list(recursive: true)) {
      if (entity is File) {
        children.add(entity.path.substring(dirNormLen).replaceAll('\\', '/'));
      }
    }

    final String newPath =
        directoryPath.substring(0, directoryPath.lastIndexOf('/') + 1) +
        newName;
    if (Directory(documentsDirectory + newPath).existsSync()) return;
    await directory.rename(documentsDirectory + newPath);

    if (!_isInsideTrash(directoryPath) && !_isInsideTrash(newPath)) {
      unawaited(
        DriveBackupService.instance.moveOrRenameFolder(directoryPath, newPath),
      );
      unawaited(
        NotePositionService.instance.renameOrMoveFolder(directoryPath, newPath),
      );
      final lastOpened = stows.lastOpenedNotePath.value;
      if (lastOpened.startsWith('$directoryPath/')) {
        stows.lastOpenedNotePath.value =
            '$newPath${lastOpened.substring(directoryPath.length)}';
      }
    }

    for (final child in children) {
      _renameReferences(directoryPath + child, newPath + child);
      broadcastFileWrite(FileOperationType.delete, directoryPath + child);
      broadcastFileWrite(FileOperationType.write, newPath + child);
    }
  }

  static Future deleteDirectory(
    String directoryPath, [
    bool recursive = true,
  ]) async {
    directoryPath = _sanitisePath(directoryPath);

    final directory = Directory(documentsDirectory + directoryPath);
    if (!directory.existsSync()) return;

    if (recursive) {
      // call [deleteFile] on all files that are descendants of the directory
      await for (final entity in directory.list(recursive: true)) {
        if (entity is File) {
          final rel = entity.path
              .substring(documentsDirectory.length)
              .replaceAll('\\', '/');
          await deleteFile(rel);
        }
      }
    }

    await directory.delete(recursive: recursive);
  }

  /// Gets the children of a directory, separated into
  /// [DirectoryChildren.directories] and [DirectoryChildren.files].
  ///
  /// If [includeExtensions] is false (default), the extension will be removed
  /// from the file names. We use this to get all notes in a directory.
  ///
  /// If [includeAssets] is true, assets and previews will be included.
  /// We use this for syncing.
  ///
  /// Note: [includeAssets] can't be true without [includeExtension],
  /// since otherwise we wouldn't be able to tell the difference between notes
  /// and assets.
  static Future<DirectoryChildren?> getChildrenOfDirectory(
    String directory, {
    bool includeExtensions = false,
    bool includeAssets = false,
    SortMetric sortMetric = .nameAToZ,
  }) async {
    assert(
      !includeAssets || includeExtensions,
      'includeAssets can\'t be true without includeExtensions',
    );

    directory = _sanitisePath(directory);
    if (!directory.endsWith('/')) directory += '/';

    final List<String> directories = [], files = [];

    final dir = Directory(documentsDirectory + directory);
    if (!dir.existsSync()) return null;

    final int directoryPrefixLength = directory.endsWith('/')
        ? directory.length
        : directory.length + 1; // +1 for the trailing slash
    final allChildren = await dir
        .list()
        .map((FileSystemEntity entity) {
          final filePath = entity.path.substring(documentsDirectory.length);
          if (_isInsideTrash(filePath)) return null;

          // directories don't need any further processing
          if (entity is Directory) return filePath;

          // filter out reserved files
          if (Editor.isReservedPath(filePath)) return null;

          late final isSbn2 = filePath.endsWith(Editor.extension);
          late final isSbn1 = filePath.endsWith(Editor.extensionOldJson);

          if (!includeExtensions) {
            if (isSbn2) {
              return filePath.substring(
                0,
                filePath.length - Editor.extension.length,
              );
            } else if (isSbn1) {
              return filePath.substring(
                0,
                filePath.length - Editor.extensionOldJson.length,
              );
            } else {
              return null; // filePath is name of some asset
            }
          } else if (!includeAssets) {
            final isAsset = !isSbn2 && !isSbn1;
            if (isAsset) return null;
          }

          return filePath;
        })
        .where((String? file) => file != null)
        // remove parent folder
        .map((file) => file!.substring(directoryPrefixLength))
        .toList();

    for (final child in allChildren) {
      if (FileManager.isDirectory(directory + child) &&
          !directories.contains(child)) {
        directories.add(child);
      } else if (!includeAssets && assetFileRegex.hasMatch(child)) {
        // if the file is an asset, don't add it to the list of files
      } else {
        files.add(child);
      }
    }

    DateTime resolveModified(String child) {
      final path = directory + child;
      if (includeExtensions) return lastModified(path);
      if (doesFileExist(path + Editor.extension)) {
        return lastModified(path + Editor.extension);
      }
      if (doesFileExist(path + Editor.extensionOldJson)) {
        return lastModified(path + Editor.extensionOldJson);
      }
      return lastModified(path + Editor.extension);
    }

    switch (sortMetric) {
      case .nameAToZ:
        directories.sort();
        files.sort();
      case .nameZToA:
        directories.sort((child, other) => -child.compareTo(other));
        files.sort((child, other) => -child.compareTo(other));
      case .lastModifiedNewToOld:
        directories.sort();
        final mtimes = {for (final f in files) f: resolveModified(f)};
        files.sort((a, b) => -mtimes[a]!.compareTo(mtimes[b]!));
      case .lastModifiedOldToNew:
        directories.sort();
        final mtimes = {for (final f in files) f: resolveModified(f)};
        files.sort((a, b) => mtimes[a]!.compareTo(mtimes[b]!));
    }

    return DirectoryChildren(directories, files);
  }

  /// Returns a list of all files recursively in the root directory.
  ///
  /// See [getChildrenOfDirectory] for more information on the parameters.
  static Future<List<String>> getAllFiles({
    bool includeExtensions = false,
    bool includeAssets = false,
  }) async {
    final allFiles = <String>[];
    final directories = <String>['/'];

    while (directories.isNotEmpty) {
      final directory = directories.removeLast();
      final children = await getChildrenOfDirectory(
        directory,
        includeExtensions: includeExtensions,
        includeAssets: includeAssets,
      );
      if (children == null) continue;

      for (final file in children.files) {
        allFiles.add('$directory$file');
      }
      for (final childDirectory in children.directories) {
        directories.add('$directory$childDirectory/');
      }
    }

    return allFiles;
  }

  static Future<List<String>> getRecentlyAccessed() async {
    if (!stows.recentFiles.loaded) await stows.recentFiles.waitUntilRead();
    // Delete entries for files that have been deleted outside of Saber
    for (final file in stows.recentFiles.value.toList()) {
      if (!doesFileExist(file)) _removeReferences(file);
    }
    return stows.recentFiles.value
        .map((String filePath) {
          if (filePath.endsWith(Editor.extension)) {
            return filePath.substring(
              0,
              filePath.length - Editor.extension.length,
            );
          } else if (filePath.endsWith(Editor.extensionOldJson)) {
            return filePath.substring(
              0,
              filePath.length - Editor.extensionOldJson.length,
            );
          } else {
            return filePath;
          }
        })
        .where(
          (String file) => !Editor.isReservedPath(file) && !_isInsideTrash(file),
        ) // filter out reserved file names and trash
        .toList();
  }

  /// Returns whether the [filePath] is a directory or file.
  /// Behaviour is undefined if [filePath] is not a valid path.
  static bool isDirectory(String filePath) {
    filePath = _sanitisePath(filePath);
    final directory = Directory(documentsDirectory + filePath);
    return directory.existsSync();
  }

  static bool doesFileExist(String filePath) {
    filePath = _sanitisePath(filePath);
    final file = getFile(filePath);
    return file.existsSync();
  }

  static DateTime lastModified(String filePath) {
    filePath = _sanitisePath(filePath);
    final file = getFile(filePath);
    if (!file.existsSync()) return DateTime(2023);
    return file.lastModifiedSync();
  }

  static Future<String> newFilePath([String parentPath = '/']) async {
    assert(parentPath.endsWith('/'));

    final DateTime now = DateTime.now();
    final String filePath =
        '$parentPath${DateFormat("yy-MM-dd").format(now)} '
        '${t.editor.untitled}';

    return await suffixFilePathToMakeItUnique(filePath);
  }

  /// Returns a unique file path by appending a number to the end of the [filePath].
  /// e.g. "/Untitled" -> "/Untitled (2)"
  ///
  /// Providing a [currentPath] means that e.g. "/Untitled (2)" being renamed
  /// to "/Untitled" will be returned as "/Untitled (2)" not "/Untitled (3)".
  ///
  /// If [currentPath] is provided, it must
  /// end with [Editor.extension] or [Editor.extensionOldJson].
  static Future<String> suffixFilePathToMakeItUnique(
    String filePath, {
    String? intendedExtension,
    String? currentPath,
  }) async {
    String newFilePath = filePath;
    bool hasExtension = false;

    if (filePath.endsWith(Editor.extension)) {
      filePath = filePath.substring(
        0,
        filePath.length - Editor.extension.length,
      );
      newFilePath = filePath;
      hasExtension = true;
      intendedExtension ??= Editor.extension;
    } else if (filePath.endsWith(Editor.extensionOldJson)) {
      filePath = filePath.substring(
        0,
        filePath.length - Editor.extensionOldJson.length,
      );
      newFilePath = filePath;
      hasExtension = true;
      intendedExtension ??= Editor.extensionOldJson;
    } else {
      intendedExtension ??= Editor.extension;
    }

    int i = 1;
    while (true) {
      if (!doesFileExist(newFilePath + Editor.extension) &&
          !doesFileExist(newFilePath + Editor.extensionOldJson))
        break;
      if (newFilePath + Editor.extension == currentPath) break;
      if (newFilePath + Editor.extensionOldJson == currentPath) break;
      i++;
      newFilePath = '$filePath ($i)';
    }

    return newFilePath + (hasExtension ? intendedExtension : '');
  }

  /// Imports a file from a sharing intent.
  ///
  /// [parentDir], if provided, must start and end with a slash.
  ///
  /// [extension], if provided, must start with a dot.
  /// If not provided, it will be inferred from the [path].
  ///
  /// Returns the file path of the imported file.
  static Future<String?> importFile(
    String path,
    String? parentDir, {
    String? extension,
    bool awaitWrite = true,
  }) async {
    assert(
      parentDir == null || parentDir.startsWith('/') && parentDir.endsWith('/'),
    );

    if (extension == null) {
      extension = '.${path.split('.').last}';
      assert(extension.length > 1);
    } else {
      assert(extension.startsWith('.')); // extension must start with a dot
    }

    /// The file name without its extension
    String fileName = path.split(RegExp(r'[\\/]')).last;
    final lastDot = fileName.lastIndexOf('.');
    if (lastDot > 0) {
      fileName = fileName.substring(0, lastDot);
    }
    fileName = fileName.replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_').trim();
    if (fileName.isEmpty || fileName == '.' || fileName == '..') {
      fileName = t.editor.untitled;
    }
    final String importedPath;

    final writeFutures = <Future>[];

    if (extension.toLowerCase() == '.sdocx') {
      final file = File(path);
      final fileContents = await file.readAsBytes();
      return await SdocxImporter.importBytesToFile(
        fileContents,
        suggestedName: fileName,
        parentDir: parentDir,
        awaitWrite: awaitWrite,
      );
    } else if (extension.toLowerCase() == '.sba') {
      final inputStream = InputFileStream(path);
      try {
        final archive = ZipDecoder().decodeStream(inputStream);

        final mainFile = archive.files.cast<ArchiveFile?>().firstWhere(
          (file) {
            final lower = file!.name.toLowerCase();
            return lower.endsWith('.sbn') || lower.endsWith('.sbn2');
          },
          orElse: () => null,
        );
        if (mainFile == null) {
          log.severe('Failed to find main note in sba: $path');
          return null;
        }
        final mainFileExtension = '.${mainFile.name.split('.').last}'
            .toLowerCase();
        importedPath = await suffixFilePathToMakeItUnique(
          '${parentDir ?? '/'}$fileName',
          intendedExtension: mainFileExtension,
        );
        final mainFileContents = () {
          final output = OutputMemoryStream();
          mainFile.writeContent(output);
          return output.getBytes();
        }();
        writeFutures.add(
          writeFile(
            importedPath + mainFileExtension,
            mainFileContents,
            awaitWrite: awaitWrite,
          ),
        );

        // now import assets
        for (final file in archive.files) {
          if (!file.isFile) continue;
          if (file == mainFile) continue;

          final extension = file.name.split('.').last;
          final assetNumber = int.tryParse(extension);
          if (assetNumber == null) continue;
          if (assetNumber < 0) continue;

          final assetBytes = () {
            final output = OutputMemoryStream();
            file.writeContent(output);
            return output.getBytes();
          }();
          writeFutures.add(
            writeFile(
              '$importedPath$mainFileExtension.$assetNumber',
              assetBytes,
              awaitWrite: awaitWrite,
            ),
          );
        }
      } finally {
        await inputStream.close();
      }
    } else {
      // import sbn or sbn2
      final file = File(path);
      final fileContents = await file.readAsBytes();
      importedPath = await suffixFilePathToMakeItUnique(
        '${parentDir ?? '/'}$fileName',
        intendedExtension: extension.toLowerCase(),
      );
      writeFutures.add(
        writeFile(
          importedPath + extension.toLowerCase(),
          fileContents,
          awaitWrite: awaitWrite,
        ),
      );
    }

    await Future.wait(writeFutures);

    return importedPath;
  }

  /// Creates the parent directories of filePath if they don't exist.
  static Future _createFileDirectory(String filePath) async {
    assert(filePath.contains('/'), 'filePath must be a path, not a file name');
    final parentDirectory = filePath.substring(0, filePath.lastIndexOf('/'));
    await Directory(documentsDirectory + parentDirectory)
        .create(recursive: true);
  }

  static Future _renameReferences(String fromPath, String toPath) async {
    // rename file in recently accessed (deduping any existing toPath)
    bool replaced = false;
    for (int i = stows.recentFiles.value.length - 1; i >= 0; i--) {
      final entry = stows.recentFiles.value[i];
      if (entry == toPath) {
        stows.recentFiles.value.removeAt(i);
      } else if (entry == fromPath) {
        if (!replaced) {
          stows.recentFiles.value[i] = toPath;
          replaced = true;
        } else {
          stows.recentFiles.value.removeAt(i);
        }
      }
    }
    stows.recentFiles.notifyListeners();
  }

  static Future _removeReferences(String filePath) async {
    // remove file from recently accessed
    stows.recentFiles.value.removeWhere((entry) => entry == filePath);
    stows.recentFiles.notifyListeners();
  }

  static Future _saveFileAsRecentlyAccessed(String filePath) async {
    // don't add assets to recently accessed
    if (assetFileRegex.hasMatch(filePath)) return;

    stows.recentFiles.value.remove(filePath);
    stows.recentFiles.value.insert(0, filePath);
    if (stows.recentFiles.value.length > maxRecentlyAccessedFiles)
      stows.recentFiles.value.removeLast();

    stows.recentFiles.notifyListeners();
  }

  static const maxRecentlyAccessedFiles = 30;
}

class DirectoryChildren {
  final List<String> directories;
  final List<String> files;

  new(this.directories, this.files);

  bool onlyOneChild() => directories.length + files.length <= 1;

  bool get isEmpty => directories.isEmpty && files.isEmpty;
  bool get isNotEmpty => !isEmpty;
}

enum FileOperationType { write, delete }

class FileOperation {
  final FileOperationType type;
  final String filePath;

  const new(this.type, this.filePath);
}
