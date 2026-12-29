import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/pages/editor/editor.dart';

class DriveBackupSummary {
  final int uploaded;
  final int skipped;
  final int downloaded;
  final int failed;
  final String message;

  const DriveBackupSummary({
    this.uploaded = 0,
    this.skipped = 0,
    this.downloaded = 0,
    this.failed = 0,
    required this.message,
  });
}

class _DriveRemoteItem {
  final String id;
  final String name;
  final String mimeType;
  final String? md5Checksum;

  const _DriveRemoteItem({
    required this.id,
    required this.name,
    required this.mimeType,
    this.md5Checksum,
  });

  bool get isFolder => mimeType == 'application/vnd.google-apps.folder';
}

class _UnauthorizedDriveException implements Exception {
  const _UnauthorizedDriveException();
}

/// Lightweight incremental Google Drive backup service (REST v3 + MD5).
/// - Zero duplicates: tracks fileId + md5 in drive_sync_index.json and checks
///   Drive's md5Checksum before uploading; updates existing files via PATCH.
/// - Preserves subfolder hierarchy inside Evoru_Backup.
/// - Uses FileManager.writeFile (atomic .tmp + .bak) when restoring.
class DriveBackupService extends ChangeNotifier {
  DriveBackupService._();
  static final DriveBackupService instance = DriveBackupService._();

  static final _log = Logger('DriveBackupService');

  static const driveScope = 'https://www.googleapis.com/auth/drive.file';
  static const rootFolderName = 'Evoru_Backup';
  static const legacyRootFolderName = 'SaberM11_Backup';
  static const _indexFileName = 'drive_sync_index.json';
  static const _pendingTrashFileName = 'pending_drive_trash.json';
  static const _driveFilesUrl = 'https://www.googleapis.com/drive/v3/files';
  static const _driveUploadUrl =
      'https://www.googleapis.com/upload/drive/v3/files';
  static const _driveAboutUrl = 'https://www.googleapis.com/drive/v3/about';

  bool _initialized = false;
  bool _isBusy = false;
  bool _sessionExpired = false;
  String? _statusMessage;
  double? _progress;
  Map<String, Map<String, String>>? _syncIndexCache;

  bool get isBusy => _isBusy;
  bool get sessionExpired => _sessionExpired;
  String? get statusMessage => _statusMessage;
  double? get progress => _progress;

  String? get signedInEmail {
    final saved = stows.driveBackupUserEmail.value;
    return saved.isNotEmpty ? saved : null;
  }

  String? get signedInName {
    final saved = stows.driveBackupUserName.value;
    return saved.isNotEmpty ? saved : null;
  }

  String? get signedInPhotoUrl {
    final saved = stows.driveBackupUserPhotoUrl.value;
    return saved.isNotEmpty ? saved : null;
  }

  bool get isSignedIn => signedInEmail != null;

  bool get isSupportedPlatform => Platform.isAndroid || Platform.isIOS;

  Future<void> ensureInitialized() async {
    if (_initialized || !isSupportedPlatform) return;
    _initialized = true;
    try {
      await GoogleSignIn.instance.initialize();
    } catch (e) {
      _log.warning('GoogleSignIn init failed: $e');
    }
  }

  Future<({String? email, String? name, String? photoUrl})>
  _fetchConnectedProfile(Map<String, String> headers) async {
    try {
      final resp = await http.get(
        Uri.parse(
          '$_driveAboutUrl?fields=user(emailAddress,displayName,photoLink)',
        ),
        headers: headers,
      );
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final user = data['user'] as Map<String, dynamic>?;
        final email = user?['emailAddress'] as String?;
        final name = user?['displayName'] as String?;
        var photoUrl = user?['photoLink'] as String?;
        if (photoUrl != null && photoUrl.startsWith('//')) {
          photoUrl = 'https:$photoUrl';
        }
        return (email: email, name: name, photoUrl: photoUrl);
      }
    } catch (e) {
      _log.warning('Failed to fetch Drive user profile: $e');
    }
    return (email: null, name: null, photoUrl: null);
  }

  Future<bool> signIn() async {
    if (!isSupportedPlatform) {
      _setStatus('Google Drive solo está disponible en Android/iOS.');
      return false;
    }
    if (_isBusy) return false;
    _setBusy(true, message: 'Iniciando sesión con Google...');
    try {
      await ensureInitialized();
      // Use AuthorizationClient directly: works on Android with ONLY packageName + SHA-1
      // (no Web serverClientId / google-services.json required).
      final authz = await GoogleSignIn.instance.authorizationClient
          .authorizeScopes(const [driveScope]);
      final headers = <String, String>{
        'Authorization': 'Bearer ${authz.accessToken}',
        'X-Goog-AuthUser': '0',
      };
      final profile = await _fetchConnectedProfile(headers);
      final email = (profile.email != null && profile.email!.isNotEmpty)
          ? profile.email!
          : 'Google Drive conectado';
      stows.driveBackupUserEmail.value = email;
      stows.driveBackupUserName.value = profile.name ?? '';
      stows.driveBackupUserPhotoUrl.value = profile.photoUrl ?? '';
      _sessionExpired = false;
      _setStatus('Conectado como $email');
      return true;
    } catch (e) {
      _log.warning('Google sign-in error: $e');
      _setStatus('Error al iniciar sesión: $e');
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> signOut() async {
    if (!isSupportedPlatform || _isBusy) return;
    _setBusy(true, message: 'Cerrando sesión...');
    try {
      await ensureInitialized();
      final authz = await GoogleSignIn.instance.authorizationClient
          .authorizationForScopes(const [driveScope]);
      if (authz != null) {
        await GoogleSignIn.instance.authorizationClient.clearAuthorizationToken(
          accessToken: authz.accessToken,
        );
      }
      await GoogleSignIn.instance.signOut();
    } catch (e) {
      _log.warning('Google sign-out error: $e');
    } finally {
      _sessionExpired = false;
      stows.driveBackupUserEmail.value = '';
      stows.driveBackupUserName.value = '';
      stows.driveBackupUserPhotoUrl.value = '';
      _setStatus('Sesión cerrada');
      _setBusy(false);
    }
  }

  Future<Map<String, String>?> _getAuthHeaders({
    required bool interactive,
  }) async {
    if (!isSupportedPlatform) return null;
    await ensureInitialized();

    try {
      final authz =
          await GoogleSignIn.instance.authorizationClient
              .authorizationForScopes(const [driveScope]) ??
          (interactive
              ? await GoogleSignIn.instance.authorizationClient.authorizeScopes(
                  const [driveScope],
                )
              : null);
      if (authz == null) {
        if (stows.driveBackupUserEmail.value.isNotEmpty) {
          _sessionExpired = true;
          notifyListeners();
        }
        return null;
      }
      _sessionExpired = false;
      return <String, String>{
        'Authorization': 'Bearer ${authz.accessToken}',
        'X-Goog-AuthUser': '0',
      };
    } catch (e) {
      _log.warning('Auth headers failed: $e');
      _sessionExpired = true;
      notifyListeners();
      return null;
    }
  }

  Future<bool> _canUseNetwork({required bool checkWifiSetting}) async {
    try {
      final results = await Connectivity().checkConnectivity();
      if (results.isEmpty || results.every((r) => r == ConnectivityResult.none)) {
        return false;
      }
      if (checkWifiSetting && stows.driveBackupWifiOnly.value) {
        return results.contains(ConnectivityResult.wifi) ||
            results.contains(ConnectivityResult.ethernet);
      }
      return true;
    } catch (e) {
      _log.warning('Connectivity check failed: $e');
      return true;
    }
  }

  Future<File> _getIndexFile() async {
    final supportDir = await getApplicationSupportDirectory();
    return File(p.join(supportDir.path, _indexFileName));
  }

  Future<Map<String, Map<String, String>>> _loadSyncIndex() async {
    if (_syncIndexCache != null) return _syncIndexCache!;
    try {
      final file = await _getIndexFile();
      if (file.existsSync()) {
        final raw = jsonDecode(await file.readAsString());
        if (raw is Map) {
          final parsed = <String, Map<String, String>>{};
          raw.forEach((key, value) {
            if (key is String && value is Map) {
              parsed[key] = {
                'fileId': '${value['fileId'] ?? ''}',
                'md5': '${value['md5'] ?? ''}',
              };
            }
          });
          _syncIndexCache = parsed;
          return parsed;
        }
      }
    } catch (e) {
      _log.warning('Failed to read drive_sync_index.json: $e');
    }
    _syncIndexCache = {};
    return _syncIndexCache!;
  }

  Future<File> _getPendingTrashFile() async {
    final supportDir = await getApplicationSupportDirectory();
    return File(p.join(supportDir.path, _pendingTrashFileName));
  }

  Future<Set<String>> _loadPendingDriveTrash() async {
    try {
      final file = await _getPendingTrashFile();
      if (file.existsSync()) {
        final raw = jsonDecode(await file.readAsString());
        if (raw is List) {
          return raw
              .whereType<String>()
              .where((id) => id.isNotEmpty)
              .toSet();
        }
      }
    } catch (e) {
      _log.warning('Failed to read $_pendingTrashFileName: $e');
    }
    return <String>{};
  }

  Future<void> _savePendingDriveTrash(Set<String> ids) async {
    try {
      final file = await _getPendingTrashFile();
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(jsonEncode(ids.toList()), flush: true);
      await tmp.rename(file.path);
    } catch (e) {
      _log.warning('Failed to save $_pendingTrashFileName: $e');
    }
  }

  Future<void> _queuePendingDriveTrash(String fileId) async {
    if (fileId.isEmpty) return;
    final pending = await _loadPendingDriveTrash();
    if (pending.add(fileId)) {
      await _savePendingDriveTrash(pending);
    }
  }

  Future<void> _removePendingDriveTrash(String fileId) async {
    if (fileId.isEmpty) return;
    final pending = await _loadPendingDriveTrash();
    if (pending.remove(fileId)) {
      await _savePendingDriveTrash(pending);
    }
  }

  /// Reads the Drive fileId for [filePathWithExt] from `drive_sync_index.json`
  /// and removes it from the active sync index.
  Future<String?> popDriveFileIdForPath(String filePathWithExt) async {
    final relPath = _normalizeRelPath(filePathWithExt);
    final index = await _loadSyncIndex();
    final entry = index.remove(relPath);
    if (entry != null) {
      await _saveSyncIndex(index);
      final id = entry['fileId'];
      return (id != null && id.isNotEmpty) ? id : null;
    }
    return null;
  }

  /// Safely moves a remote Drive file to Google Drive Trash via PATCH `{"trashed": true}`.
  /// NEVER uses permanent DELETE. Queues in `pending_drive_trash.json` if offline or not on Wi-Fi.
  Future<void> trashRemoteFile(String fileId) async {
    if (!isSupportedPlatform || !isSignedIn || fileId.isEmpty) return;
    if (!stows.driveTrashOnLocalDelete.value) return;

    if (!await _canUseNetwork(checkWifiSetting: true)) {
      await _queuePendingDriveTrash(fileId);
      return;
    }

    final headers = await _getAuthHeaders(interactive: false);
    if (headers == null) {
      await _queuePendingDriveTrash(fileId);
      return;
    }

    try {
      final resp = await http.patch(
        Uri.parse('$_driveFilesUrl/$fileId?fields=id,trashed'),
        headers: {
          ...headers,
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({'trashed': true}),
      );
      _checkAuthStatus(resp);
      if (resp.statusCode == 200 || resp.statusCode == 404) {
        await _removePendingDriveTrash(fileId);
      } else {
        await _queuePendingDriveTrash(fileId);
      }
    } on _UnauthorizedDriveException {
      _sessionExpired = true;
      await _queuePendingDriveTrash(fileId);
      notifyListeners();
    } catch (e) {
      _log.warning('Failed to trash Drive file $fileId (queued): $e');
      await _queuePendingDriveTrash(fileId);
    }
  }

  /// Restores a remote Drive file from Google Drive Trash via PATCH `{"trashed": false}`.
  /// Removes it from `pending_drive_trash.json` if it was still queued.
  Future<void> untrashRemoteFile(
    String fileId,
    String restoredPathWithExt,
  ) async {
    if (fileId.isEmpty) return;
    await _removePendingDriveTrash(fileId);
    if (!isSupportedPlatform || !isSignedIn) return;
    if (!await _canUseNetwork(checkWifiSetting: true)) return;

    final headers = await _getAuthHeaders(interactive: false);
    if (headers == null) return;

    try {
      final resp = await http.patch(
        Uri.parse('$_driveFilesUrl/$fileId?fields=id,trashed,md5Checksum'),
        headers: {
          ...headers,
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({'trashed': false}),
      );
      _checkAuthStatus(resp);
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final md5Checksum = data['md5Checksum'] as String? ?? '';
        final relPath = _normalizeRelPath(restoredPathWithExt);
        final index = await _loadSyncIndex();
        index[relPath] = {'fileId': fileId, 'md5': md5Checksum};
        await _saveSyncIndex(index);
      }
    } on _UnauthorizedDriveException {
      _sessionExpired = true;
      notifyListeners();
    } catch (e) {
      _log.fine('Untrash Drive file $fileId skipped (will re-upload on backup): $e');
    }
  }

  Future<void> _processPendingDriveTrash(Map<String, String> headers) async {
    final pending = await _loadPendingDriveTrash();
    if (pending.isEmpty) return;
    final remaining = Set<String>.from(pending);
    for (final fileId in pending) {
      try {
        final resp = await http.patch(
          Uri.parse('$_driveFilesUrl/$fileId?fields=id,trashed'),
          headers: {
            ...headers,
            'Content-Type': 'application/json; charset=UTF-8',
          },
          body: jsonEncode({'trashed': true}),
        );
        _checkAuthStatus(resp);
        if (resp.statusCode == 200 || resp.statusCode == 404) {
          remaining.remove(fileId);
        }
      } on _UnauthorizedDriveException {
        rethrow;
      } catch (e) {
        _log.warning('Pending Drive trash failed for $fileId: $e');
      }
    }
    if (remaining.length != pending.length) {
      await _savePendingDriveTrash(remaining);
    }
  }

  Future<void> _saveSyncIndex(Map<String, Map<String, String>> index) async {
    _syncIndexCache = index;
    try {
      final file = await _getIndexFile();
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(jsonEncode(index), flush: true);
      await tmp.rename(file.path);
    } catch (e) {
      _log.warning('Failed to save drive_sync_index.json: $e');
    }
  }

  static String _normalizeRelPath(String rawPath) {
    var normalized = rawPath.replaceAll('\\', '/');
    while (normalized.startsWith('/')) {
      normalized = normalized.substring(1);
    }
    return normalized;
  }

  static String _escapeDriveQuery(String input) {
    return input.replaceAll('\\', '\\\\').replaceAll("'", "\\'");
  }

  Future<String?> _findDriveFolder(
    String name,
    String? parentId,
    Map<String, String> headers,
  ) async {
    final escapedName = _escapeDriveQuery(name);
    final parentClause = parentId != null
        ? "'$parentId' in parents and "
        : "'root' in parents and ";
    final query =
        "${parentClause}mimeType='application/vnd.google-apps.folder' and name='$escapedName' and trashed = false";

    final listUri = Uri.parse(_driveFilesUrl).replace(
      queryParameters: {
        'q': query,
        'fields': 'files(id,name)',
        'spaces': 'drive',
        'pageSize': '10',
      },
    );
    final listResp = await http.get(listUri, headers: headers);
    _checkAuthStatus(listResp);
    if (listResp.statusCode == 200) {
      final data = jsonDecode(listResp.body) as Map<String, dynamic>;
      final files = (data['files'] as List?) ?? const [];
      if (files.isNotEmpty) {
        return (files.first as Map)['id'] as String;
      }
    }
    return null;
  }

  Future<String> _ensureRootBackupFolder(
    Map<String, String> headers,
    Map<String, String> folderCache,
  ) async {
    final cacheKey = 'root/$rootFolderName';
    final cached = folderCache[cacheKey];
    if (cached != null) return cached;

    final existingId = await _findDriveFolder(rootFolderName, null, headers);
    if (existingId != null) {
      folderCache[cacheKey] = existingId;
      return existingId;
    }

    // Seamless migration: if SaberM11_Backup exists, rename it to Evoru_Backup via PATCH
    final legacyId = await _findDriveFolder(
      legacyRootFolderName,
      null,
      headers,
    );
    if (legacyId != null) {
      final patchResp = await http.patch(
        Uri.parse('$_driveFilesUrl/$legacyId?fields=id,name'),
        headers: {
          ...headers,
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({'name': rootFolderName}),
      );
      _checkAuthStatus(patchResp);
      if (patchResp.statusCode == 200) {
        _log.info('Renamed legacy Drive folder $legacyRootFolderName -> $rootFolderName ($legacyId)');
        folderCache[cacheKey] = legacyId;
        return legacyId;
      } else {
        _log.warning(
          'Failed to rename legacy Drive folder $legacyRootFolderName: ${patchResp.statusCode}',
        );
        folderCache[cacheKey] = legacyId;
        return legacyId;
      }
    }

    return _ensureDriveFolder(rootFolderName, null, headers, folderCache);
  }

  Future<String> _ensureDriveFolder(
    String name,
    String? parentId,
    Map<String, String> headers,
    Map<String, String> folderCache,
  ) async {
    final cacheKey = '${parentId ?? 'root'}/$name';
    final cached = folderCache[cacheKey];
    if (cached != null) return cached;

    final existingId = await _findDriveFolder(name, parentId, headers);
    if (existingId != null) {
      folderCache[cacheKey] = existingId;
      return existingId;
    }

    final createBody = <String, dynamic>{
      'name': name,
      'mimeType': 'application/vnd.google-apps.folder',
      if (parentId != null) 'parents': [parentId],
    };
    final createResp = await http.post(
      Uri.parse('$_driveFilesUrl?fields=id'),
      headers: {...headers, 'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode(createBody),
    );
    _checkAuthStatus(createResp);
    if (createResp.statusCode != 200 && createResp.statusCode != 201) {
      throw Exception(
        'Failed to create Drive folder "$name": ${createResp.statusCode}',
      );
    }
    final created = jsonDecode(createResp.body) as Map<String, dynamic>;
    final id = created['id'] as String;
    folderCache[cacheKey] = id;
    return id;
  }

  Future<String> _ensureSubfolderPath(
    String rootFolderId,
    String relativeDir,
    Map<String, String> headers,
    Map<String, String> folderCache,
  ) async {
    if (relativeDir.isEmpty || relativeDir == '.') return rootFolderId;
    final segments = relativeDir
        .split('/')
        .where((s) => s.isNotEmpty && s != '.')
        .toList();
    var currentId = rootFolderId;
    for (final seg in segments) {
      currentId = await _ensureDriveFolder(seg, currentId, headers, folderCache);
    }
    return currentId;
  }

  Future<List<_DriveRemoteItem>> _listFolderChildren(
    String folderId,
    Map<String, String> headers,
  ) async {
    final items = <_DriveRemoteItem>[];
    String? pageToken;
    do {
      final uri = Uri.parse(_driveFilesUrl).replace(
        queryParameters: {
          'q': "'$folderId' in parents and trashed = false",
          'fields':
              'nextPageToken,files(id,name,mimeType,md5Checksum,modifiedTime,size)',
          'spaces': 'drive',
          'pageSize': '1000',
          if (pageToken != null) 'pageToken': pageToken,
        },
      );
      final resp = await http.get(uri, headers: headers);
      _checkAuthStatus(resp);
      if (resp.statusCode != 200) {
        throw Exception('Drive list failed: ${resp.statusCode}');
      }
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final rawFiles = (data['files'] as List?) ?? const [];
      for (final item in rawFiles) {
        if (item is Map) {
          items.add(
            _DriveRemoteItem(
              id: '${item['id']}',
              name: '${item['name']}',
              mimeType: '${item['mimeType'] ?? ''}',
              md5Checksum: item['md5Checksum'] as String?,
            ),
          );
        }
      }
      pageToken = data['nextPageToken'] as String?;
    } while (pageToken != null && pageToken.isNotEmpty);
    return items;
  }

  /// Recursively builds a map of relativePath -> _DriveRemoteItem for all files under [folderId].
  Future<Map<String, _DriveRemoteItem>> _listRemoteTree(
    String folderId,
    String prefix,
    Map<String, String> headers,
  ) async {
    final result = <String, _DriveRemoteItem>{};
    final children = await _listFolderChildren(folderId, headers);
    for (final item in children) {
      final rel = prefix.isEmpty ? item.name : '$prefix/${item.name}';
      if (item.isFolder) {
        final sub = await _listRemoteTree(item.id, rel, headers);
        result.addAll(sub);
      } else {
        result[rel] = item;
      }
    }
    return result;
  }

  Future<(String fileId, String? md5)> _patchFileMedia(
    String fileId,
    Uint8List bytes,
    Map<String, String> headers,
  ) async {
    final uri = Uri.parse(
      '$_driveUploadUrl/$fileId?uploadType=media&fields=id,md5Checksum',
    );
    final resp = await http.patch(
      uri,
      headers: {...headers, 'Content-Type': 'application/octet-stream'},
      body: bytes,
    );
    _checkAuthStatus(resp);
    if (resp.statusCode != 200) {
      throw Exception('Drive PATCH failed ($fileId): ${resp.statusCode}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    return (data['id'] as String, data['md5Checksum'] as String?);
  }

  Future<(String fileId, String? md5)> _createFileMultipart(
    String fileName,
    String parentId,
    Uint8List bytes,
    Map<String, String> headers,
  ) async {
    final boundary = 'saber_m11_${DateTime.now().microsecondsSinceEpoch}';
    final metadataJson = jsonEncode({
      'name': fileName,
      'parents': [parentId],
    });

    final bodyBuilder = BytesBuilder(copy: false)
      ..add(utf8.encode('--$boundary\r\n'))
      ..add(utf8.encode('Content-Type: application/json; charset=UTF-8\r\n\r\n'))
      ..add(utf8.encode(metadataJson))
      ..add(utf8.encode('\r\n--$boundary\r\n'))
      ..add(utf8.encode('Content-Type: application/octet-stream\r\n\r\n'))
      ..add(bytes)
      ..add(utf8.encode('\r\n--$boundary--\r\n'));

    final uri = Uri.parse(
      '$_driveUploadUrl?uploadType=multipart&fields=id,md5Checksum',
    );
    final resp = await http.post(
      uri,
      headers: {
        ...headers,
        'Content-Type': 'multipart/related; boundary=$boundary',
      },
      body: bodyBuilder.takeBytes(),
    );
    _checkAuthStatus(resp);
    if (resp.statusCode != 200 && resp.statusCode != 201) {
      throw Exception('Drive POST multipart failed: ${resp.statusCode}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    return (data['id'] as String, data['md5Checksum'] as String?);
  }

  Future<Uint8List> _downloadFile(
    String fileId,
    Map<String, String> headers,
  ) async {
    final uri = Uri.parse('$_driveFilesUrl/$fileId?alt=media');
    final resp = await http.get(uri, headers: headers);
    _checkAuthStatus(resp);
    if (resp.statusCode != 200) {
      throw Exception('Drive download failed ($fileId): ${resp.statusCode}');
    }
    return resp.bodyBytes;
  }

  void _checkAuthStatus(http.Response resp) {
    if (resp.statusCode == 401) {
      throw const _UnauthorizedDriveException();
    }
  }

  Future<List<(String relPath, File file)>> _collectLocalSbn2Files() async {
    final rootDir = FileManager.getRootDirectory();
    if (!rootDir.existsSync()) return const [];
    final rootNormalized = rootDir.path.replaceAll('\\', '/');
    final out = <(String, File)>[];
    await for (final entity in rootDir.list(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      final fullNorm = entity.path.replaceAll('\\', '/');
      if (!fullNorm.endsWith(Editor.extension)) continue;
      if (fullNorm.endsWith('.tmp') || fullNorm.endsWith('.bak')) continue;
      final rel = _normalizeRelPath(fullNorm.replaceFirst(rootNormalized, ''));
      if (rel.isEmpty) continue;
      if (rel == FileManager.trashFolderName ||
          rel.startsWith('${FileManager.trashFolderName}/') ||
          rel.contains('/${FileManager.trashFolderName}/')) {
        continue;
      }
      out.add((rel, entity));
    }
    return out;
  }

  /// Incremental backup of all local .sbn2 files to Drive/SaberM11_Backup.
  Future<DriveBackupSummary> backupAll({bool interactive = true}) async {
    if (!isSupportedPlatform) {
      return const DriveBackupSummary(
        message: 'Solo disponible en Android/iOS.',
      );
    }
    if (_isBusy) {
      return const DriveBackupSummary(
        message: 'Ya hay un respaldo en progreso.',
      );
    }

    if (!await _canUseNetwork(checkWifiSetting: !interactive)) {
      final msg = stows.driveBackupWifiOnly.value
          ? 'Esperando conexión Wi-Fi.'
          : 'Sin conexión a internet.';
      if (interactive) _setStatus(msg);
      return DriveBackupSummary(message: msg);
    }
    if (interactive && !await _canUseNetwork(checkWifiSetting: true)) {
      const msg = 'Modo "Solo con Wi-Fi" activado. Conectate a Wi-Fi.';
      _setStatus(msg);
      return const DriveBackupSummary(message: msg);
    }

    _setBusy(true, message: 'Preparando respaldo...', progress: 0.0);
    int uploaded = 0;
    int skipped = 0;
    int failed = 0;

    try {
      final headers = await _getAuthHeaders(interactive: interactive);
      if (headers == null) {
        final msg = _sessionExpired
            ? 'Sesión de Google vencida. Volvé a iniciar sesión.'
            : 'Iniciá sesión con Google primero.';
        _setStatus(msg);
        return DriveBackupSummary(message: msg);
      }

      // Process any pending safe Drive trash requests before syncing
      await _processPendingDriveTrash(headers);

      final folderCache = <String, String>{};
      final rootId = await _ensureRootBackupFolder(headers, folderCache);
      final remoteFiles = await _listRemoteTree(rootId, '', headers);
      final localFiles = await _collectLocalSbn2Files();
      final index = await _loadSyncIndex();

      final total = localFiles.length;
      for (int i = 0; i < total; i++) {
        final (relPath, file) = localFiles[i];
        _setProgress(
          total > 0 ? (i / total) : 1.0,
          message: 'Revisando ${i + 1}/$total...',
        );
        try {
          final bytes = await file.readAsBytes();
          if (bytes.isEmpty) {
            skipped++;
            continue;
          }
          final localMd5 = md5.convert(bytes).toString();
          final remote = remoteFiles[relPath];
          final indexed = index[relPath];

          if (remote != null && remote.md5Checksum == localMd5) {
            index[relPath] = {'fileId': remote.id, 'md5': localMd5};
            skipped++;
            continue;
          }

          if (remote != null) {
            // Update existing Drive fileId via PATCH (zero duplicates)
            final (id, serverMd5) = await _patchFileMedia(
              remote.id,
              bytes,
              headers,
            );
            index[relPath] = {'fileId': id, 'md5': serverMd5 ?? localMd5};
            uploaded++;
          } else if (indexed != null &&
              (indexed['fileId']?.isNotEmpty ?? false)) {
            // Try PATCH on indexed fileId; if deleted remotely (404), create once
            try {
              final (id, serverMd5) = await _patchFileMedia(
                indexed['fileId']!,
                bytes,
                headers,
              );
              index[relPath] = {'fileId': id, 'md5': serverMd5 ?? localMd5};
              uploaded++;
            } catch (_) {
              final dirPath = p.posix.dirname(relPath);
              final fileName = p.posix.basename(relPath);
              final parentId = await _ensureSubfolderPath(
                rootId,
                dirPath,
                headers,
                folderCache,
              );
              final (id, serverMd5) = await _createFileMultipart(
                fileName,
                parentId,
                bytes,
                headers,
              );
              index[relPath] = {'fileId': id, 'md5': serverMd5 ?? localMd5};
              uploaded++;
            }
          } else {
            // Brand new file: create once with POST multipart
            final dirPath = p.posix.dirname(relPath);
            final fileName = p.posix.basename(relPath);
            final parentId = await _ensureSubfolderPath(
              rootId,
              dirPath,
              headers,
              folderCache,
            );
            final (id, serverMd5) = await _createFileMultipart(
              fileName,
              parentId,
              bytes,
              headers,
            );
            index[relPath] = {'fileId': id, 'md5': serverMd5 ?? localMd5};
            uploaded++;
          }
        } on _UnauthorizedDriveException {
          rethrow;
        } catch (e) {
          _log.warning('Failed to backup $relPath: $e');
          failed++;
        }
      }

      await _saveSyncIndex(index);
      stows.driveBackupLastSuccessIso.value = DateTime.now().toIso8601String();
      stows.driveBackupLastStartupCheckMs.value =
          DateTime.now().millisecondsSinceEpoch;

      final msg = failed > 0
          ? '$uploaded subidos, $skipped sin cambios ($failed con error)'
          : '$uploaded subidos, $skipped sin cambios';
      _setStatus(msg);
      return DriveBackupSummary(
        uploaded: uploaded,
        skipped: skipped,
        failed: failed,
        message: msg,
      );
    } on _UnauthorizedDriveException {
      _sessionExpired = true;
      const msg = 'Sesión de Google expirada. Tocá "Iniciar sesión" de nuevo.';
      _setStatus(msg);
      return const DriveBackupSummary(message: msg);
    } catch (e) {
      _log.warning('Drive backup failed: $e');
      const msg = 'Error de conexión al respaldar en Drive.';
      _setStatus(msg);
      return const DriveBackupSummary(message: msg);
    } finally {
      _setBusy(false);
    }
  }

  /// Lightweight incremental backup of a single .sbn2 note (used on note exit,
  /// AppLifecycleState.paused, or 15-minute long-session timer).
  Future<void> backupSingleNote(String notePathWithoutExt) async {
    if (!isSupportedPlatform || !isSignedIn || _isBusy) return;
    if (notePathWithoutExt.isEmpty) return;

    try {
      if (!await _canUseNetwork(checkWifiSetting: true)) return;

      final sbn2RelWithSlash = notePathWithoutExt.endsWith(Editor.extension)
          ? notePathWithoutExt
          : '$notePathWithoutExt${Editor.extension}';
      final file = FileManager.getFile(sbn2RelWithSlash);
      if (!file.existsSync()) return;

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return;

      final relPath = _normalizeRelPath(sbn2RelWithSlash);
      final localMd5 = md5.convert(bytes).toString();
      final index = await _loadSyncIndex();
      final indexed = index[relPath];

      // Zero network traffic if MD5 already matches local sync index
      if (indexed != null &&
          indexed['md5'] == localMd5 &&
          (indexed['fileId']?.isNotEmpty ?? false)) {
        return;
      }

      final headers = await _getAuthHeaders(interactive: false);
      if (headers == null) return;

      final folderCache = <String, String>{};
      final rootId = await _ensureRootBackupFolder(headers, folderCache);
      final dirPath = p.posix.dirname(relPath);
      final fileName = p.posix.basename(relPath);
      final parentId = await _ensureSubfolderPath(
        rootId,
        dirPath,
        headers,
        folderCache,
      );

      String? targetFileId = indexed?['fileId'];
      if (targetFileId == null || targetFileId.isEmpty) {
        // Check if file already exists in Drive folder to avoid duplicates
        final folderItems = await _listFolderChildren(parentId, headers);
        for (final item in folderItems) {
          if (!item.isFolder && item.name == fileName) {
            if (item.md5Checksum == localMd5) {
              index[relPath] = {'fileId': item.id, 'md5': localMd5};
              await _saveSyncIndex(index);
              return;
            }
            targetFileId = item.id;
            break;
          }
        }
      }

      if (targetFileId != null && targetFileId.isNotEmpty) {
        try {
          final (id, serverMd5) = await _patchFileMedia(
            targetFileId,
            bytes,
            headers,
          );
          index[relPath] = {'fileId': id, 'md5': serverMd5 ?? localMd5};
        } catch (_) {
          final (id, serverMd5) = await _createFileMultipart(
            fileName,
            parentId,
            bytes,
            headers,
          );
          index[relPath] = {'fileId': id, 'md5': serverMd5 ?? localMd5};
        }
      } else {
        final (id, serverMd5) = await _createFileMultipart(
          fileName,
          parentId,
          bytes,
          headers,
        );
        index[relPath] = {'fileId': id, 'md5': serverMd5 ?? localMd5};
      }

      await _saveSyncIndex(index);
      stows.driveBackupLastSuccessIso.value = DateTime.now().toIso8601String();
      notifyListeners();
    } on _UnauthorizedDriveException {
      _sessionExpired = true;
      notifyListeners();
    } catch (e) {
      _log.fine('Background single-note backup skipped/failed: $e');
    }
  }

  /// Restores .sbn2 files from Drive/SaberM11_Backup using atomic .tmp + .bak writes.
  Future<DriveBackupSummary> restoreAll() async {
    if (!isSupportedPlatform) {
      return const DriveBackupSummary(
        message: 'Solo disponible en Android/iOS.',
      );
    }
    if (_isBusy) {
      return const DriveBackupSummary(
        message: 'Ya hay una operación en progreso.',
      );
    }
    if (!await _canUseNetwork(checkWifiSetting: true)) {
      final msg = stows.driveBackupWifiOnly.value
          ? 'Modo "Solo con Wi-Fi" activado. Conectate a Wi-Fi.'
          : 'Sin conexión a internet.';
      _setStatus(msg);
      return DriveBackupSummary(message: msg);
    }

    _setBusy(true, message: 'Buscando respaldo en Drive...', progress: 0.0);
    int downloaded = 0;
    int skipped = 0;
    int failed = 0;

    try {
      final headers = await _getAuthHeaders(interactive: true);
      if (headers == null) {
        final msg = _sessionExpired
            ? 'Sesión de Google vencida. Volvé a iniciar sesión.'
            : 'Iniciá sesión con Google primero.';
        _setStatus(msg);
        return DriveBackupSummary(message: msg);
      }

      final folderCache = <String, String>{};
      final rootId = await _ensureRootBackupFolder(headers, folderCache);
      final remoteFiles = await _listRemoteTree(rootId, '', headers);
      final sbn2Entries = remoteFiles.entries
          .where((e) => e.key.endsWith(Editor.extension))
          .toList();
      final index = await _loadSyncIndex();

      final total = sbn2Entries.length;
      for (int i = 0; i < total; i++) {
        final relPath = sbn2Entries[i].key;
        final remote = sbn2Entries[i].value;
        _setProgress(
          total > 0 ? (i / total) : 1.0,
          message: 'Restaurando ${i + 1}/$total...',
        );
        try {
          final targetPath = '/$relPath';
          final localFile = FileManager.getFile(targetPath);
          if (localFile.existsSync() && remote.md5Checksum != null) {
            final localBytes = await localFile.readAsBytes();
            final localMd5 = md5.convert(localBytes).toString();
            if (localMd5 == remote.md5Checksum) {
              index[relPath] = {'fileId': remote.id, 'md5': localMd5};
              skipped++;
              continue;
            }
          }

          final bytes = await _downloadFile(remote.id, headers);
          if (bytes.isEmpty) {
            failed++;
            continue;
          }
          // Atomic write via FileManager (.tmp + flush + .bak + rename)
          await FileManager.writeFile(
            targetPath,
            bytes,
            awaitWrite: true,
            alsoUpload: false,
          );
          final actualMd5 = md5.convert(bytes).toString();
          index[relPath] = {'fileId': remote.id, 'md5': actualMd5};
          downloaded++;
        } on _UnauthorizedDriveException {
          rethrow;
        } catch (e) {
          _log.warning('Failed to restore $relPath: $e');
          failed++;
        }
      }

      await _saveSyncIndex(index);
      final msg = failed > 0
          ? '$downloaded restaurados, $skipped ya al día ($failed con error)'
          : '$downloaded restaurados, $skipped ya al día';
      _setStatus(msg);
      return DriveBackupSummary(
        downloaded: downloaded,
        skipped: skipped,
        failed: failed,
        message: msg,
      );
    } on _UnauthorizedDriveException {
      _sessionExpired = true;
      const msg = 'Sesión de Google expirada. Tocá "Iniciar sesión" de nuevo.';
      _setStatus(msg);
      return const DriveBackupSummary(message: msg);
    } catch (e) {
      _log.warning('Drive restore failed: $e');
      const msg = 'Error de conexión al restaurar desde Drive.';
      _setStatus(msg);
      return const DriveBackupSummary(message: msg);
    } finally {
      _setBusy(false);
    }
  }

  /// Runs at most once every 24 hours on app startup to upload any pending notes.
  Future<void> runStartupCheckIfDue() async {
    if (!isSupportedPlatform) return;
    await stows.driveBackupUserEmail.waitUntilRead();
    await stows.driveBackupWifiOnly.waitUntilRead();
    await stows.driveBackupLastStartupCheckMs.waitUntilRead();

    if (stows.driveBackupUserEmail.value.isEmpty) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    const oneDayMs = 24 * 60 * 60 * 1000;
    if (nowMs - stows.driveBackupLastStartupCheckMs.value < oneDayMs) return;

    if (!await _canUseNetwork(checkWifiSetting: true)) return;
    await backupAll(interactive: false);
  }

  void _setBusy(bool busy, {String? message, double? progress}) {
    _isBusy = busy;
    if (message != null) _statusMessage = message;
    _progress = busy ? progress : null;
    notifyListeners();
  }

  void _setProgress(double value, {String? message}) {
    _progress = value.clamp(0.0, 1.0);
    if (message != null) _statusMessage = message;
    notifyListeners();
  }

  void _setStatus(String message) {
    _statusMessage = message;
    notifyListeners();
  }
}
