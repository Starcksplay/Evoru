import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:saber/data/drive/drive_backup_service.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/prefs.dart';

class _FakeDriveNode {
  new({
    required this.id,
    required this.name,
    required this.parentId,
    required this.mimeType,
    Uint8List? content,
    DateTime? modifiedTime,
  }) : content = content ?? Uint8List(0),
       modifiedTime = modifiedTime ?? DateTime.now().toUtc();

  final String id;
  String name;
  String parentId;
  final String mimeType;
  Uint8List content;
  DateTime modifiedTime;
  var trashed = false;

  bool get isFolder => mimeType == 'application/vnd.google-apps.folder';
  String get md5Hex => md5.convert(content).toString();
}

/// Minimal in-memory Google Drive v3 API server for testing [DriveBackupService].
class _FakeDriveServer {
  final Map<String, _FakeDriveNode> nodes = {};
  var _nextId = 1;
  var uploadPostCount = 0;
  var uploadPatchCount = 0;
  var metaPatchCount = 0;
  final List<String> trashedIds = [];

  String addFolder(String name, {String parentId = 'root'}) {
    final id = 'fld_${_nextId++}';
    nodes[id] = _FakeDriveNode(
      id: id,
      name: name,
      parentId: parentId,
      mimeType: 'application/vnd.google-apps.folder',
    );
    return id;
  }

  String addFile(
    String name,
    List<int> bytes, {
    required String parentId,
    DateTime? modifiedTime,
  }) {
    final id = 'file_${_nextId++}';
    nodes[id] = _FakeDriveNode(
      id: id,
      name: name,
      parentId: parentId,
      mimeType: 'application/octet-stream',
      content: Uint8List.fromList(bytes),
      modifiedTime: modifiedTime,
    );
    return id;
  }

  MockClient createClient() {
    return MockClient((http.Request req) async {
      final uri = req.url;
      final path = uri.path;

      // 1) Multipart upload: POST /upload/drive/v3/files?uploadType=multipart
      if (req.method == 'POST' && path.endsWith('/upload/drive/v3/files')) {
        uploadPostCount++;
        final contentType = req.headers['content-type'] ?? '';
        final boundaryMatch = RegExp(r'boundary=([^;\s]+)').firstMatch(
          contentType,
        );
        final boundary = boundaryMatch!.group(1)!;
        final raw = req.bodyBytes;
        final sep = utf8.encode('--$boundary');
        final parts = _splitBytes(raw, sep);
        // parts[1] = JSON metadata, parts[2] = binary payload
        final metaStr = utf8.decode(_stripPartHeaders(parts[1])).trim();
        final meta = jsonDecode(metaStr) as Map<String, dynamic>;
        final fileBytes = _trimTrailingCrlf(_stripPartHeaders(parts[2]));
        final name = meta['name'] as String;
        final parents = (meta['parents'] as List?)?.cast<String>() ?? ['root'];
        final id = addFile(name, fileBytes, parentId: parents.first);
        return http.Response(
          jsonEncode({'id': id, 'md5Checksum': nodes[id]!.md5Hex}),
          200,
        );
      }

      // 2) Media PATCH: PATCH /upload/drive/v3/files/{id}?uploadType=media
      if (req.method == 'PATCH' && path.contains('/upload/drive/v3/files/')) {
        uploadPatchCount++;
        final id = path.split('/').last;
        final node = nodes[id];
        if (node == null || node.trashed) {
          return http.Response('{"error":"not found"}', 404);
        }
        node.content = Uint8List.fromList(req.bodyBytes);
        node.modifiedTime = DateTime.now().toUtc();
        return http.Response(
          jsonEncode({'id': id, 'md5Checksum': node.md5Hex}),
          200,
        );
      }

      // 3) Create folder: POST /drive/v3/files
      if (req.method == 'POST' && path.endsWith('/drive/v3/files')) {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        final name = body['name'] as String;
        final parents = (body['parents'] as List?)?.cast<String>() ?? ['root'];
        final id = addFolder(name, parentId: parents.first);
        return http.Response(jsonEncode({'id': id}), 200);
      }

      // 4) List files/folders: GET /drive/v3/files?q=...
      if (req.method == 'GET' && path.endsWith('/drive/v3/files')) {
        final q = uri.queryParameters['q'] ?? '';
        final parentMatch = RegExp(r"'([^']+)' in parents").firstMatch(q);
        final parentId = parentMatch?.group(1) ?? 'root';
        final wantsFolder = q.contains("mimeType='application/vnd.google-apps.folder'");
        final nameMatch = RegExp(r"name='([^']+)'").firstMatch(q);
        final targetName = nameMatch?.group(1);

        final matched = nodes.values.where((n) {
          if (n.trashed) return false;
          if (n.parentId != parentId) return false;
          if (wantsFolder && !n.isFolder) return false;
          if (targetName != null && n.name != targetName) return false;
          return true;
        }).map((n) {
          return {
            'id': n.id,
            'name': n.name,
            'mimeType': n.mimeType,
            if (!n.isFolder) 'md5Checksum': n.md5Hex,
            'modifiedTime': n.modifiedTime.toUtc().toIso8601String(),
            if (!n.isFolder) 'size': '${n.content.length}',
          };
        }).toList();

        return http.Response(jsonEncode({'files': matched}), 200);
      }

      // 5) Download or GET metadata: GET /drive/v3/files/{id}
      if (req.method == 'GET' && path.contains('/drive/v3/files/')) {
        final id = path.split('/').last;
        final node = nodes[id];
        if (node == null || node.trashed) {
          return http.Response('{"error":"not found"}', 404);
        }
        if (uri.queryParameters['alt'] == 'media') {
          return http.Response.bytes(node.content, 200);
        }
        return http.Response(
          jsonEncode({
            'id': node.id,
            'name': node.name,
            'parents': [node.parentId],
          }),
          200,
        );
      }

      // 6) Metadata PATCH (trash / untrash / move / rename): PATCH /drive/v3/files/{id}
      if (req.method == 'PATCH' && path.contains('/drive/v3/files/')) {
        metaPatchCount++;
        final id = path.split('/').last;
        final node = nodes[id];
        if (node == null) {
          return http.Response('{"error":"not found"}', 404);
        }
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        if (body.containsKey('trashed')) {
          node.trashed = body['trashed'] == true;
          if (node.trashed) trashedIds.add(id);
        }
        if (body['name'] is String && (body['name'] as String).isNotEmpty) {
          node.name = body['name'] as String;
        }
        final addParents = uri.queryParameters['addParents'];
        if (addParents != null && addParents.isNotEmpty) {
          node.parentId = addParents;
        }
        return http.Response(
          jsonEncode({
            'id': node.id,
            'name': node.name,
            'trashed': node.trashed,
            'parents': [node.parentId],
            if (!node.isFolder) 'md5Checksum': node.md5Hex,
          }),
          200,
        );
      }

      return http.Response('Unhandled ${req.method} $uri', 400);
    });
  }

  static List<Uint8List> _splitBytes(Uint8List data, List<int> sep) {
    final parts = <Uint8List>[];
    int start = 0;
    for (int i = 0; i <= data.length - sep.length; i++) {
      var match = true;
      for (int j = 0; j < sep.length; j++) {
        if (data[i + j] != sep[j]) {
          match = false;
          break;
        }
      }
      if (match) {
        parts.add(Uint8List.sublistView(data, start, i));
        i += sep.length - 1;
        start = i + 1;
      }
    }
    if (start < data.length) {
      parts.add(Uint8List.sublistView(data, start));
    }
    return parts;
  }

  static Uint8List _stripPartHeaders(Uint8List part) {
    for (int i = 0; i <= part.length - 4; i++) {
      if (part[i] == 13 &&
          part[i + 1] == 10 &&
          part[i + 2] == 13 &&
          part[i + 3] == 10) {
        return Uint8List.sublistView(part, i + 4);
      }
    }
    return part;
  }

  static Uint8List _trimTrailingCrlf(Uint8List data) {
    if (data.length >= 2 &&
        data[data.length - 2] == 13 &&
        data[data.length - 1] == 10) {
      return Uint8List.sublistView(data, 0, data.length - 2);
    }
    return data;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempRoot;

  setUpAll(() async {
    FlavorConfig.setup();
  });

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('evoru_drive_sidecar_');
    FileManager.documentsDirectory = p.join(tempRoot.path, 'docs');
    await Directory(FileManager.documentsDirectory).create(recursive: true);

    const pathProviderChannel = MethodChannel(
      'plugins.flutter.io/path_provider',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (call) async {
          switch (call.method) {
            case 'getApplicationSupportDirectory':
              final d = Directory(p.join(tempRoot.path, 'support'));
              if (!d.existsSync()) d.createSync(recursive: true);
              return d.path;
            case 'getApplicationDocumentsDirectory':
              return FileManager.documentsDirectory;
            case 'getTemporaryDirectory':
              final d = Directory(p.join(tempRoot.path, 'tmp'));
              if (!d.existsSync()) d.createSync(recursive: true);
              return d.path;
            default:
              return tempRoot.path;
          }
        });

    stows.driveBackupUserEmail.value = 'test@evoru.app';
    stows.driveBackupWifiOnly.value = false;
    stows.driveTrashOnLocalDelete.value = true;
  });

  tearDown(() async {
    if (tempRoot.existsSync()) {
      await tempRoot.delete(recursive: true);
    }
  });

  DriveBackupService createService(_FakeDriveServer server) {
    return DriveBackupService.forTesting(
      httpClient: server.createClient(),
      authHeadersProvider: ({required bool interactive}) async => const {
        'Authorization': 'Bearer fake-token',
      },
      networkCheck: ({required bool checkWifiSetting}) async => true,
      supportedPlatformOverride: true,
    );
  }

  group('DriveBackupService sidecar assets (.sbn2.0, .sbn2.1, ...)', () {
    test(
      'upload discovers .sbn2 + sidecars, skips .p/.tmp/.bak, and skips unchanged on second run',
      () async {
        final server = _FakeDriveServer();
        final service = createService(server);

        await FileManager.writeFile(
          '/Math/Notes.sbn2',
          utf8.encode('main-sbn2-bytes'),
          awaitWrite: true,
          alsoUpload: false,
        );
        await FileManager.writeFile(
          '/Math/Notes.sbn2.0',
          utf8.encode('sidecar-image-0'),
          awaitWrite: true,
          alsoUpload: false,
        );
        await FileManager.writeFile(
          '/Math/Notes.sbn2.1',
          utf8.encode('sidecar-pdf-1'),
          awaitWrite: true,
          alsoUpload: false,
        );
        // Must NOT be uploaded: preview thumbnail .p, .tmp, .bak
        await FileManager.writeFile(
          '/Math/Notes.sbn2.p',
          utf8.encode('preview-thumb'),
          awaitWrite: true,
          alsoUpload: false,
        );
        File(
          p.join(FileManager.documentsDirectory, 'Math', 'Notes.sbn2.tmp'),
        ).writeAsBytesSync([1, 2, 3]);
        File(
          p.join(FileManager.documentsDirectory, 'Math', 'Notes.sbn2.bak'),
        ).writeAsBytesSync([4, 5, 6]);

        final res1 = await service.backupAll(interactive: true);
        expect(res1.uploaded, 3);
        expect(res1.skipped, 0);
        expect(res1.failed, 0);
        expect(server.uploadPostCount, 3);

        final remoteNames = server.nodes.values
            .where((n) => !n.isFolder)
            .map((n) => n.name)
            .toSet();
        expect(remoteNames, {'Notes.sbn2', 'Notes.sbn2.0', 'Notes.sbn2.1'});

        // Second backupAll with no local changes -> 0 uploads, 3 skipped
        final res2 = await service.backupAll(interactive: true);
        expect(res2.uploaded, 0);
        expect(res2.skipped, 3);
        expect(res2.failed, 0);
        expect(server.uploadPostCount, 3);
        expect(server.uploadPatchCount, 0);

        // Single-note backup uploads ONLY newly added sidecar .sbn2.2
        await FileManager.writeFile(
          '/Math/Notes.sbn2.2',
          utf8.encode('new-sidecar-2'),
          awaitWrite: true,
          alsoUpload: false,
        );
        await service.backupSingleNote('/Math/Notes');
        expect(server.uploadPostCount, 4);
        expect(server.uploadPatchCount, 0);
        expect(
          server.nodes.values.any((n) => n.name == 'Notes.sbn2.2'),
          isTrue,
        );
      },
    );

    test(
      'restoreAll restores .sbn2 + sidecars atomically and protects strictly newer local files',
      () async {
        final server = _FakeDriveServer();
        final service = createService(server);

        final rootId = server.addFolder(DriveBackupService.rootFolderName);
        final subId = server.addFolder('Physics', parentId: rootId);
        final oldTime = DateTime.now().toUtc().subtract(
          const Duration(hours: 2),
        );

        server.addFile(
          'Lab.sbn2',
          utf8.encode('remote-old-main'),
          parentId: subId,
          modifiedTime: oldTime,
        );
        server.addFile(
          'Lab.sbn2.0',
          utf8.encode('remote-old-img0'),
          parentId: subId,
          modifiedTime: oldTime,
        );
        server.addFile(
          'Lab.sbn2.1',
          utf8.encode('remote-pdf1'),
          parentId: subId,
          modifiedTime: oldTime,
        );

        // Local Lab.sbn2.0 already exists and is strictly NEWER than remote -> must NOT be overwritten
        await FileManager.writeFile(
          '/Physics/Lab.sbn2.0',
          utf8.encode('local-newer-img0'),
          awaitWrite: true,
          alsoUpload: false,
        );

        final res = await service.restoreAll();
        expect(res.downloaded, 2); // Lab.sbn2 + Lab.sbn2.1
        expect(res.skipped, 1); // Lab.sbn2.0 protected (newer local)
        expect(res.failed, 0);

        final mainLocal = FileManager.getFile('/Physics/Lab.sbn2');
        final img0Local = FileManager.getFile('/Physics/Lab.sbn2.0');
        final pdf1Local = FileManager.getFile('/Physics/Lab.sbn2.1');
        expect(await mainLocal.readAsString(), 'remote-old-main');
        expect(await img0Local.readAsString(), 'local-newer-img0');
        expect(await pdf1Local.readAsString(), 'remote-pdf1');

        // Atomic write check: zero leftover .tmp files
        expect(File('${mainLocal.path}.tmp').existsSync(), isFalse);
        expect(File('${pdf1Local.path}.tmp').existsSync(), isFalse);
      },
    );

    test(
      'rejects path traversal and unsafe remote names during restore',
      () async {
        expect(DriveBackupService.isSafeRemoteRelPath('ok/Note.sbn2'), isTrue);
        expect(
          DriveBackupService.isSafeRemoteRelPath('ok/Note.sbn2.0'),
          isTrue,
        );
        expect(DriveBackupService.isSafeRemoteRelPath('../evil.sbn2'), isFalse);
        expect(
          DriveBackupService.isSafeRemoteRelPath('a/../../escape.sbn2.0'),
          isFalse,
        );
        expect(
          DriveBackupService.isSafeRemoteRelPath('.evoru_trash/x.sbn2'),
          isFalse,
        );
        expect(
          DriveBackupService.isSafeRemoteRelPath('bad\\path.sbn2'),
          isFalse,
        );
        expect(
          DriveBackupService.isSafeRemoteRelPath('null\x00byte.sbn2'),
          isFalse,
        );

        final server = _FakeDriveServer();
        final service = createService(server);
        final rootId = server.addFolder(DriveBackupService.rootFolderName);
        server.addFile('../escape.sbn2', utf8.encode('pwn'), parentId: rootId);
        server.addFile(
          '..',
          utf8.encode('pwn2'),
          parentId: rootId,
        );
        server.addFile(
          'Safe.sbn2',
          utf8.encode('safe-note'),
          parentId: rootId,
        );

        final res = await service.restoreAll();
        expect(res.downloaded, 1);
        expect(res.failed, 0);
        expect(
          File(p.join(tempRoot.path, 'escape.sbn2')).existsSync(),
          isFalse,
        );
        expect(
          await FileManager.getFile('/Safe.sbn2').readAsString(),
          'safe-note',
        );
      },
    );

    test(
      'moveOrRenameNote renames both .sbn2 and sidecars; delete pops & trashes all remote IDs',
      () async {
        final server = _FakeDriveServer();
        final service = createService(server);

        await FileManager.writeFile(
          '/Old.sbn2',
          utf8.encode('note-body'),
          awaitWrite: true,
          alsoUpload: false,
        );
        await FileManager.writeFile(
          '/Old.sbn2.0',
          utf8.encode('img-0'),
          awaitWrite: true,
          alsoUpload: false,
        );
        await FileManager.writeFile(
          '/Old.sbn2.1',
          utf8.encode('img-1'),
          awaitWrite: true,
          alsoUpload: false,
        );

        final up = await service.backupAll(interactive: true);
        expect(up.uploaded, 3);

        // Rename /Old.sbn2 -> /Renamed/New.sbn2
        await service.moveOrRenameNote('/Old.sbn2', '/Renamed/New.sbn2');
        final remoteNamesAfterMove = server.nodes.values
            .where((n) => !n.isFolder && !n.trashed)
            .map((n) => n.name)
            .toSet();
        expect(remoteNamesAfterMove, {'New.sbn2', 'New.sbn2.0', 'New.sbn2.1'});

        // Pop main + sidecar IDs on delete and trash remotely
        final mainId = await service.popDriveFileIdForPath('/Renamed/New.sbn2');
        final sidecarIds = await service.popDriveSidecarFileIdsForPath(
          '/Renamed/New.sbn2',
        );
        expect(mainId, isNotNull);
        expect(sidecarIds, hasLength(2));

        await service.trashRemoteFile(mainId!);
        for (final sid in sidecarIds) {
          await service.trashRemoteFile(sid);
        }

        expect(server.trashedIds.toSet(), {mainId, ...sidecarIds});
        expect(
          server.nodes.values.where((n) => !n.isFolder && !n.trashed),
          isEmpty,
        );
      },
    );

    test(
      'legacy sidecar-less backups remain 100% compatible on restore',
      () async {
        final server = _FakeDriveServer();
        final service = createService(server);

        final rootId = server.addFolder(DriveBackupService.rootFolderName);
        server.addFile(
          'LegacyOnly.sbn2',
          utf8.encode('legacy-note-v18-or-v19-no-sidecars'),
          parentId: rootId,
        );

        final res = await service.restoreAll();
        expect(res.downloaded, 1);
        expect(res.skipped, 0);
        expect(res.failed, 0);
        expect(
          await FileManager.getFile('/LegacyOnly.sbn2').readAsString(),
          'legacy-note-v18-or-v19-no-sidecars',
        );
      },
    );

    test(
      '#14 prunes empty remote nested subfolders bottom-up after trashing notes without touching root backup folder',
      () async {
        final server = _FakeDriveServer();
        final service = createService(server);

        await FileManager.writeFile(
          '/EmptyParent/EmptyChild/Gone.sbn2',
          utf8.encode('gone-note'),
          awaitWrite: true,
          alsoUpload: false,
        );
        await FileManager.writeFile(
          '/KeepMe/Stay.sbn2',
          utf8.encode('stay-note'),
          awaitWrite: true,
          alsoUpload: false,
        );
        await FileManager.writeFile(
          '/KeepMe/Stay.sbn2.0',
          utf8.encode('stay-sidecar'),
          awaitWrite: true,
          alsoUpload: false,
        );

        final up = await service.backupAll(interactive: true);
        expect(up.uploaded, 3);

        // Confirm sidecar is placed inside the same subfolder as its parent .sbn2 (not root)
        final stayMain = server.nodes.values.firstWhere(
          (n) => n.name == 'Stay.sbn2' && !n.trashed,
        );
        final staySidecar = server.nodes.values.firstWhere(
          (n) => n.name == 'Stay.sbn2.0' && !n.trashed,
        );
        expect(staySidecar.parentId, equals(stayMain.parentId));

        // Trash the only note in /EmptyParent/EmptyChild locally & remotely
        final goneId = await service.popDriveFileIdForPath(
          '/EmptyParent/EmptyChild/Gone.sbn2',
        );
        expect(goneId, isNotNull);
        await service.trashRemoteFile(goneId!);
        await FileManager.deleteFile(
          '/EmptyParent/EmptyChild/Gone.sbn2',
          alsoUpload: false,
        );

        // Running backupAll prunes EmptyChild and EmptyParent bottom-up,
        // while keeping KeepMe and the root backup folder untouched.
        await service.backupAll(interactive: true);

        final rootFolder = server.nodes.values.firstWhere(
          (n) => n.isFolder && n.name == DriveBackupService.rootFolderName,
        );
        final emptyParent = server.nodes.values.firstWhere(
          (n) => n.isFolder && n.name == 'EmptyParent',
        );
        final emptyChild = server.nodes.values.firstWhere(
          (n) => n.isFolder && n.name == 'EmptyChild',
        );
        final keepMe = server.nodes.values.firstWhere(
          (n) => n.isFolder && n.name == 'KeepMe',
        );

        expect(emptyChild.trashed, isTrue);
        expect(emptyParent.trashed, isTrue);
        expect(keepMe.trashed, isFalse);
        expect(rootFolder.trashed, isFalse);

        // Even when ALL notes are gone, root backup folder itself is NEVER trashed.
        final stayId = await service.popDriveFileIdForPath('/KeepMe/Stay.sbn2');
        final stayScIds = await service.popDriveSidecarFileIdsForPath(
          '/KeepMe/Stay.sbn2',
        );
        await service.trashRemoteFile(stayId!);
        for (final id in stayScIds) {
          await service.trashRemoteFile(id);
        }
        await FileManager.deleteFile('/KeepMe/Stay.sbn2', alsoUpload: false);
        await FileManager.deleteFile('/KeepMe/Stay.sbn2.0', alsoUpload: false);

        await service.backupAll(interactive: true);
        expect(keepMe.trashed, isTrue);
        expect(rootFolder.trashed, isFalse);
      },
    );

    test(
      '#15 excludes _whiteboard and all its sidecars from upload, single-note backup, and restore (and Infinite Whiteboard .json remains excluded)',
      () async {
        expect(
          DriveBackupService.isExcludedWhiteboardRelPath('_whiteboard.sbn2'),
          isTrue,
        );
        expect(
          DriveBackupService.isExcludedWhiteboardRelPath('/_whiteboard.sbn2.0'),
          isTrue,
        );
        expect(
          DriveBackupService.isBackupableRelPath('_whiteboard.sbn2'),
          isFalse,
        );
        expect(
          DriveBackupService.isBackupableRelPath('_whiteboard.sbn2.0'),
          isFalse,
        );
        expect(
          DriveBackupService.isBackupableRelPath(
            '_evoru_infinite_whiteboard.json',
          ),
          isFalse,
        );
        expect(
          DriveBackupService.isBackupableRelPath('Normal.sbn2'),
          isTrue,
        );

        final server = _FakeDriveServer();
        final service = createService(server);

        await FileManager.writeFile(
          '/_whiteboard.sbn2',
          utf8.encode('wb-main'),
          awaitWrite: true,
          alsoUpload: false,
        );
        await FileManager.writeFile(
          '/_whiteboard.sbn2.0',
          utf8.encode('wb-img'),
          awaitWrite: true,
          alsoUpload: false,
        );
        await FileManager.writeFile(
          '/RealNote.sbn2',
          utf8.encode('real-note'),
          awaitWrite: true,
          alsoUpload: false,
        );

        // Single-note backup must skip _whiteboard completely
        await service.backupSingleNote('/_whiteboard');
        expect(server.uploadPostCount, 0);

        // Full backup uploads only RealNote.sbn2
        final up = await service.backupAll(interactive: true);
        expect(up.uploaded, 1);
        final uploadedNames = server.nodes.values
            .where((n) => !n.isFolder && !n.trashed)
            .map((n) => n.name)
            .toSet();
        expect(uploadedNames, {'RealNote.sbn2'});

        // Even if _whiteboard exists remotely on Drive, restoreAll skips it
        final rootId = server.nodes.values
            .firstWhere(
              (n) => n.isFolder && n.name == DriveBackupService.rootFolderName,
            )
            .id;
        server.addFile(
          '_whiteboard.sbn2',
          utf8.encode('remote-wb'),
          parentId: rootId,
        );
        server.addFile(
          '_whiteboard.sbn2.0',
          utf8.encode('remote-wb-sidecar'),
          parentId: rootId,
        );
        await FileManager.deleteFile('/_whiteboard.sbn2', alsoUpload: false);
        await FileManager.deleteFile('/_whiteboard.sbn2.0', alsoUpload: false);

        final down = await service.restoreAll();
        expect(down.downloaded, 0);
        expect(FileManager.getFile('/_whiteboard.sbn2').existsSync(), isFalse);
        expect(
          FileManager.getFile('/_whiteboard.sbn2.0').existsSync(),
          isFalse,
        );
      },
    );
  });
}
