import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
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
import 'package:saber/data/file_manager/trash_service.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:saber/pages/editor/editor.dart';

class DriveBackupSummary {
  final int uploaded;
  final int skipped;
  final int downloaded;
  final int failed;
  final String message;

  const new({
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
  final DateTime? modifiedTime;

  const new({
    required this.id,
    required this.name,
    required this.mimeType,
    this.md5Checksum,
    this.modifiedTime,
  });

  bool get isFolder => mimeType == 'application/vnd.google-apps.folder';
}

class _UnauthorizedDriveException implements Exception {
  const new();
}

class _NotFoundDriveException implements Exception {
  const new();
}

/// Lightweight incremental Google Drive backup service (REST v3 + MD5).
/// - Zero duplicates: tracks fileId + md5 in drive_sync_index.json and checks
///   Drive's md5Checksum before uploading; updates existing files via PATCH.
/// - Preserves subfolder hierarchy inside Evoru_Backup.
/// - Uses FileManager.writeFile (atomic .tmp + .bak) when restoring.
class DriveBackupService extends ChangeNotifier {
  new _([
    http.Client? httpClient,
    this._authHeadersOverride,
    this._networkCheckOverride,
    this._supportedPlatformOverride,
    this._retryDelayOverride,
  ]) : _httpClient = httpClient ?? http.Client();

  static final instance = DriveBackupService._();

  @visibleForTesting
  factory forTesting({
    required http.Client httpClient,
    Future<Map<String, String>?> Function({required bool interactive})?
    authHeadersProvider,
    Future<bool> Function({required bool checkWifiSetting})? networkCheck,
    bool supportedPlatformOverride = true,
    Future<void> Function(Duration)? retryDelayOverride,
  }) => DriveBackupService._(
    httpClient,
    authHeadersProvider,
    networkCheck,
    supportedPlatformOverride,
    retryDelayOverride,
  );

  static final _log = Logger('DriveBackupService');
  static final _jitterRng = math.Random();
  static const _maxHttpAttempts = 3;
  static const _retryBaseDelayMs = 250;

  static const driveScope = 'https://www.googleapis.com/auth/drive.file';
  static const rootFolderName = 'Evoru_Backup';
  static const legacyRootFolderName = 'SaberM11_Backup';
  static const _indexFileName = 'drive_sync_index.json';
  static const _pendingTrashFileName = 'pending_drive_trash.json';
  static const _pendingMovesFileName = 'pending_drive_moves.json';
  static const _driveFilesUrl = 'https://www.googleapis.com/drive/v3/files';
  static const _driveUploadUrl =
      'https://www.googleapis.com/upload/drive/v3/files';
  static const _driveAboutUrl = 'https://www.googleapis.com/drive/v3/about';
  static const _metaTimeout = Duration(seconds: 30);
  static const _transferTimeout = Duration(seconds: 60);
  static final _sidecarRegex = RegExp(r'\.sbn2\.\d+$');

  final http.Client _httpClient;
  final Future<Map<String, String>?> Function({required bool interactive})?
  _authHeadersOverride;
  final Future<bool> Function({required bool checkWifiSetting})?
  _networkCheckOverride;
  final bool? _supportedPlatformOverride;
  final Future<void> Function(Duration)? _retryDelayOverride;

  static bool _isRetryableStatus(int statusCode) =>
      statusCode == 429 || (statusCode >= 500 && statusCode <= 599);

  /// Executes [request] with bounded exponential backoff (up to 3 attempts)
  /// for transient network errors, timeouts, 429, and 5xx responses.
  /// Never retries 400, 401, 403, or 404.
  Future<http.Response> _sendWithRetry(
    Future<http.Response> Function() request, {
    required Duration timeout,
  }) async {
    for (int attempt = 1; attempt <= _maxHttpAttempts; attempt++) {
      try {
        final resp = await request().timeout(timeout);
        if (!_isRetryableStatus(resp.statusCode) ||
            attempt == _maxHttpAttempts) {
          return resp;
        }
        _log.fine(
          'Drive transient HTTP ${resp.statusCode} (attempt $attempt/$_maxHttpAttempts), retrying...',
        );
      } on TimeoutException {
        if (attempt == _maxHttpAttempts) rethrow;
      } on SocketException {
        if (attempt == _maxHttpAttempts) rethrow;
      } on http.ClientException {
        if (attempt == _maxHttpAttempts) rethrow;
      }

      final expMs = _retryBaseDelayMs * (1 << (attempt - 1));
      final jitterMs = _jitterRng.nextInt(120);
      final delay = Duration(milliseconds: expMs + jitterMs);
      if (_retryDelayOverride != null) {
        await _retryDelayOverride(delay);
      } else {
        await Future<void>.delayed(delay);
      }
    }
    throw StateError('Unreachable retry loop exit');
  }
  Future<void>? _initFuture;
  var _initialized = false;
  var _isBusy = false;
  var _singleNoteBackupInFlight = false;
  var _sessionExpired = false;
  var _lastSyncFailed = false;
  String? _statusMessage;
  double? _progress;
  Map<String, Map<String, String>>? _syncIndexCache;

  bool get isBusy => _isBusy;
  bool get sessionExpired => _sessionExpired;
  bool get hasError => _sessionExpired || _lastSyncFailed;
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

  bool get isSupportedPlatform =>
      _supportedPlatformOverride ?? (Platform.isAndroid || Platform.isIOS);

  /// True for the ephemeral A4 whiteboard (`_whiteboard.sbn2`) and any of its
  /// sidecars (`_whiteboard.sbn2.0`, `_whiteboard.sbn2.p`, etc.).
  static bool isExcludedWhiteboardRelPath(String relPath) {
    final norm = _normalizeRelPath(relPath);
    if (norm.isEmpty) return false;
    final base = p.posix.basename(norm);
    return base == '_whiteboard' ||
        base == '_whiteboard${Editor.extension}' ||
        base.startsWith('_whiteboard${Editor.extension}.') ||
        base == '_whiteboard${Editor.extensionOldJson}' ||
        base.startsWith('_whiteboard${Editor.extensionOldJson}.');
  }

  /// True for external `.sbn2` v19 sidecar assets (`.sbn2.0`, `.sbn2.1`, ...).
  /// Excludes preview thumbnails (`.sbn2.p`), `.tmp`, `.bak`, and `_whiteboard`.
  static bool isSidecarAssetRelPath(String relPath) =>
      !isExcludedWhiteboardRelPath(relPath) && _sidecarRegex.hasMatch(relPath);

  /// True for `.sbn2` notes and their external `.sbn2.<N>` sidecar assets,
  /// excluding the ephemeral `_whiteboard` note and its sidecars.
  static bool isBackupableRelPath(String relPath) {
    if (isExcludedWhiteboardRelPath(relPath)) return false;
    return relPath.endsWith(Editor.extension) || isSidecarAssetRelPath(relPath);
  }

  /// Strictly validates a relative path before writing to local storage so
  /// malicious remote Drive names can never traverse outside documentsDirectory.
  static bool isSafeRemoteRelPath(String relPath) {
    if (relPath.isEmpty ||
        relPath.startsWith('/') ||
        relPath.endsWith('/') ||
        relPath.contains('\\') ||
        relPath.contains('\x00')) {
      return false;
    }
    final segments = relPath.split('/');
    for (final seg in segments) {
      if (!_isSafeRemoteSegment(seg)) return false;
    }
    final rootNorm = p.normalize(FileManager.documentsDirectory);
    final resolved = p.normalize(p.joinAll([rootNorm, ...segments]));
    return p.isWithin(rootNorm, resolved);
  }

  Future<void> ensureInitialized() async {
    if (_initialized || !isSupportedPlatform) return;
    _initFuture ??= () async {
      try {
        await GoogleSignIn.instance.initialize();
        _initialized = true;
      } catch (e) {
        _log.warning('GoogleSignIn init failed: $e');
      } finally {
        _initFuture = null;
      }
    }();
    await _initFuture;
  }

  Future<({String? email, String? name, String? photoUrl})>
  _fetchConnectedProfile(Map<String, String> headers) async {
    try {
      final resp = await _httpClient
          .get(
            Uri.parse(
              '$_driveAboutUrl?fields=user(emailAddress,displayName,photoLink)',
            ),
            headers: headers,
          )
          .timeout(_metaTimeout);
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
      _setStatus(t.evoru.drive.msgMobileOnly);
      return false;
    }
    if (_isBusy) return false;
    _setBusy(true, message: t.evoru.drive.msgSigningIn);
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
          : t.evoru.drive.msgConnectedFallback;
      stows.driveBackupUserEmail.value = email;
      stows.driveBackupUserName.value = profile.name ?? '';
      stows.driveBackupUserPhotoUrl.value = profile.photoUrl ?? '';
      _sessionExpired = false;
      _lastSyncFailed = false;
      _setStatus(t.evoru.drive.msgConnectedAs(email: email));
      return true;
    } catch (e) {
      _log.warning('Google sign-in error: $e');
      _setStatus(t.evoru.drive.msgSignInError(error: '$e'));
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> signOut() async {
    if (!isSupportedPlatform || _isBusy) return;
    _setBusy(true, message: t.evoru.drive.msgSigningOut);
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
      _lastSyncFailed = false;
      _syncIndexCache = null;
      stows.driveBackupUserEmail.value = '';
      stows.driveBackupUserName.value = '';
      stows.driveBackupUserPhotoUrl.value = '';
      // Clear local sync index & pending queues so signing into another
      // Google account never skips uploads or replays the old account's IDs.
      try {
        final supportDir = await getApplicationSupportDirectory();
        for (final name in const [
          _indexFileName,
          _pendingTrashFileName,
          _pendingMovesFileName,
        ]) {
          final f = File(p.join(supportDir.path, name));
          if (f.existsSync()) await f.delete();
        }
      } catch (e) {
        _log.warning('Failed to clear Drive sync state on sign-out: $e');
      }
      _setStatus(t.evoru.drive.msgSignedOut);
      _setBusy(false);
    }
  }

  Future<Map<String, String>?> _getAuthHeaders({
    required bool interactive,
  }) async {
    if (!isSupportedPlatform) return null;
    if (_authHeadersOverride != null) {
      return _authHeadersOverride(interactive: interactive);
    }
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
    if (_networkCheckOverride != null) {
      return _networkCheckOverride(checkWifiSetting: checkWifiSetting);
    }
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

  /// Pops all tracked sidecar asset Drive fileIds (`$relPath.0`, `$relPath.1`, ...)
  /// for [filePathWithExt] from `drive_sync_index.json`.
  Future<List<String>> popDriveSidecarFileIdsForPath(
    String filePathWithExt,
  ) async {
    final relPath = _normalizeRelPath(filePathWithExt);
    if (relPath.isEmpty) return const [];
    final prefix = '$relPath.';
    final index = await _loadSyncIndex();
    final sidecarKeys = index.keys
        .where((k) => k.startsWith(prefix) && isSidecarAssetRelPath(k))
        .toList();
    if (sidecarKeys.isEmpty) return const [];
    final ids = <String>[];
    for (final k in sidecarKeys) {
      final entry = index.remove(k);
      final id = entry?['fileId'];
      if (id != null && id.isNotEmpty) ids.add(id);
    }
    await _saveSyncIndex(index);
    return ids;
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
      final resp = await _sendWithRetry(
        () => _httpClient.patch(
          Uri.parse('$_driveFilesUrl/$fileId?fields=id,trashed'),
          headers: {
            ...headers,
            'Content-Type': 'application/json; charset=UTF-8',
          },
          body: jsonEncode({'trashed': true}),
        ),
        timeout: _metaTimeout,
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
      final relPath = _normalizeRelPath(restoredPathWithExt);
      final restoredFileName = p.posix.basename(relPath);
      final resp = await _sendWithRetry(
        () => _httpClient.patch(
          Uri.parse('$_driveFilesUrl/$fileId?fields=id,trashed,md5Checksum'),
          headers: {
            ...headers,
            'Content-Type': 'application/json; charset=UTF-8',
          },
          body: jsonEncode({
            'trashed': false,
            if (restoredFileName.isNotEmpty) 'name': restoredFileName,
          }),
        ),
        timeout: _metaTimeout,
      );
      _checkAuthStatus(resp);
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final md5Checksum = data['md5Checksum'] as String? ?? '';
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
        final resp = await _httpClient
            .patch(
              Uri.parse('$_driveFilesUrl/$fileId?fields=id,trashed'),
              headers: {
                ...headers,
                'Content-Type': 'application/json; charset=UTF-8',
              },
              body: jsonEncode({'trashed': true}),
            )
            .timeout(_metaTimeout);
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

  Future<File> _getPendingMovesFile() async {
    final supportDir = await getApplicationSupportDirectory();
    return File(p.join(supportDir.path, _pendingMovesFileName));
  }

  /// Maps `fileId -> newRelPath` (e.g. `Fisica/Nota.sbn2`).
  /// Overwriting by `fileId` ensures multiple offline moves keep only the final destination.
  Future<Map<String, String>> _loadPendingDriveMoves() async {
    try {
      final file = await _getPendingMovesFile();
      if (file.existsSync()) {
        final raw = jsonDecode(await file.readAsString());
        if (raw is Map) {
          final parsed = <String, String>{};
          raw.forEach((key, value) {
            if (key is String && key.isNotEmpty && value is String && value.isNotEmpty) {
              parsed[key] = _normalizeRelPath(value);
            }
          });
          return parsed;
        }
      }
    } catch (e) {
      _log.warning('Failed to read $_pendingMovesFileName: $e');
    }
    return <String, String>{};
  }

  Future<void> _savePendingDriveMoves(Map<String, String> moves) async {
    try {
      final file = await _getPendingMovesFile();
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(jsonEncode(moves), flush: true);
      await tmp.rename(file.path);
    } catch (e) {
      _log.warning('Failed to save $_pendingMovesFileName: $e');
    }
  }

  Future<void> _queuePendingDriveMove(String fileId, String newRelPath) async {
    if (fileId.isEmpty || newRelPath.isEmpty) return;
    final moves = await _loadPendingDriveMoves();
    moves[fileId] = _normalizeRelPath(newRelPath);
    await _savePendingDriveMoves(moves);
  }

  Future<void> _removePendingDriveMove(String fileId) async {
    if (fileId.isEmpty) return;
    final moves = await _loadPendingDriveMoves();
    if (moves.remove(fileId) != null) {
      await _savePendingDriveMoves(moves);
    }
  }

  Future<String?> _findFolderByRelativePath(
    String rootFolderId,
    String relativeDir,
    Map<String, String> headers,
  ) async {
    final norm = _normalizeRelPath(relativeDir);
    if (norm.isEmpty || norm == '.') return rootFolderId;
    final segments = norm.split('/').where((s) => s.isNotEmpty && s != '.');
    var currentId = rootFolderId;
    for (final seg in segments) {
      final nextId = await _findDriveFolder(seg, currentId, headers);
      if (nextId == null) return null;
      currentId = nextId;
    }
    return currentId;
  }

  /// Executes Drive v3 move/rename on an existing [fileId] without creating duplicates.
  /// `addParents` and `removeParents` are passed as query parameters, `name` in JSON body.
  /// Returns `true` if updated or if the remote file no longer exists (404).
  Future<bool> _executeRemoteMoveOrRename({
    required String fileId,
    required String newRelPath,
    required String rootId,
    required Map<String, String> headers,
    required Map<String, String> folderCache,
  }) async {
    final normNew = _normalizeRelPath(newRelPath);
    final newDirPath = p.posix.dirname(normNew);
    final newFileName = p.posix.basename(normNew);

    final newParentId = await _ensureSubfolderPath(
      rootId,
      newDirPath,
      headers,
      folderCache,
    );

    final metaResp = await _httpClient
        .get(
          Uri.parse('$_driveFilesUrl/$fileId?fields=parents,name'),
          headers: headers,
        )
        .timeout(_metaTimeout);
    _checkAuthStatus(metaResp);
    if (metaResp.statusCode == 404) {
      return false;
    }
    if (metaResp.statusCode != 200) {
      throw Exception('Drive GET parents failed ($fileId): ${metaResp.statusCode}');
    }

    final meta = jsonDecode(metaResp.body) as Map<String, dynamic>;
    final currentParents = ((meta['parents'] as List?) ?? const [])
        .map((e) => '$e')
        .where((e) => e.isNotEmpty)
        .toList();

    final needsParentMove =
        currentParents.length != 1 || currentParents.first != newParentId;
    final queryParams = <String, String>{'fields': 'id,name,parents'};
    if (needsParentMove) {
      queryParams['addParents'] = newParentId;
      if (currentParents.isNotEmpty) {
        queryParams['removeParents'] = currentParents.join(',');
      }
    }

    final patchUri = Uri.parse(
      '$_driveFilesUrl/$fileId',
    ).replace(queryParameters: queryParams);
    final patchResp = await _httpClient
        .patch(
          patchUri,
          headers: {
            ...headers,
            'Content-Type': 'application/json; charset=UTF-8',
          },
          body: jsonEncode({'name': newFileName}),
        )
        .timeout(_metaTimeout);
    _checkAuthStatus(patchResp);
    if (patchResp.statusCode == 200) {
      return true;
    }
    if (patchResp.statusCode == 404) {
      return false;
    }
    throw Exception('Drive move/rename PATCH failed ($fileId): ${patchResp.statusCode}');
  }

  /// Updates `drive_sync_index.json` and moves/renames the existing Drive fileId
  /// (plus any tracked `.sbn2.<N>` sidecars) without creating duplicates.
  /// Queues in `pending_drive_moves.json` if offline/no Wi-Fi.
  Future<void> moveOrRenameNote(
    String oldRelativePath,
    String newRelativePath,
  ) async {
    if (isExcludedWhiteboardRelPath(oldRelativePath) &&
        isExcludedWhiteboardRelPath(newRelativePath)) {
      return;
    }
    if (!oldRelativePath.endsWith(Editor.extension) ||
        !newRelativePath.endsWith(Editor.extension)) {
      return;
    }
    final oldRel = _normalizeRelPath(oldRelativePath);
    final newRel = _normalizeRelPath(newRelativePath);
    if (oldRel.isEmpty || newRel.isEmpty || oldRel == newRel) return;

    final index = await _loadSyncIndex();
    final movesToApply = <(String fileId, String newPath)>[];

    final mainEntry = index.remove(oldRel);
    if (mainEntry != null) {
      final fid = mainEntry['fileId'] ?? '';
      if (fid.isNotEmpty) {
        index[newRel] = mainEntry;
        movesToApply.add((fid, newRel));
      }
    }

    // Also migrate all tracked sidecar assets ($oldRel.0 -> $newRel.0, etc.)
    final sidecarPrefix = '$oldRel.';
    final sidecarKeys = index.keys
        .where((k) => k.startsWith(sidecarPrefix) && isSidecarAssetRelPath(k))
        .toList();
    for (final oldSidecarKey in sidecarKeys) {
      final sidecarEntry = index.remove(oldSidecarKey);
      if (sidecarEntry == null) continue;
      final suffix = oldSidecarKey.substring(oldRel.length); // e.g. ".0"
      final newSidecarKey = '$newRel$suffix';
      final fid = sidecarEntry['fileId'] ?? '';
      if (fid.isNotEmpty) {
        index[newSidecarKey] = sidecarEntry;
        movesToApply.add((fid, newSidecarKey));
      }
    }

    if (movesToApply.isEmpty) return;
    await _saveSyncIndex(index);

    Future<void> queueAll() async {
      final pending = await _loadPendingDriveMoves();
      for (final (fid, targetPath) in movesToApply) {
        pending[fid] = targetPath;
      }
      await _savePendingDriveMoves(pending);
    }

    if (!isSupportedPlatform || !isSignedIn) {
      await queueAll();
      return;
    }
    if (!await _canUseNetwork(checkWifiSetting: true)) {
      await queueAll();
      return;
    }
    final headers = await _getAuthHeaders(interactive: false);
    if (headers == null) {
      await queueAll();
      return;
    }

    try {
      final folderCache = <String, String>{};
      final rootId = await _ensureRootBackupFolder(headers, folderCache);
      for (final (fileId, targetPath) in movesToApply) {
        try {
          final moved = await _executeRemoteMoveOrRename(
            fileId: fileId,
            newRelPath: targetPath,
            rootId: rootId,
            headers: headers,
            folderCache: folderCache,
          );
          if (moved) {
            await _removePendingDriveMove(fileId);
          } else {
            // Remote file missing (404): clear stale fileId so next backup uploads once
            final freshIndex = await _loadSyncIndex();
            freshIndex.remove(targetPath);
            await _saveSyncIndex(freshIndex);
            await _removePendingDriveMove(fileId);
          }
        } on _UnauthorizedDriveException {
          rethrow;
        } catch (e) {
          _log.warning('Drive moveOrRenameNote queued ($fileId -> $targetPath): $e');
          await _queuePendingDriveMove(fileId, targetPath);
        }
      }
    } on _UnauthorizedDriveException {
      _sessionExpired = true;
      await queueAll();
      notifyListeners();
    } catch (e) {
      _log.warning('Drive moveOrRenameNote queued: $e');
      await queueAll();
    }
  }

  /// Updates all descendant paths in `drive_sync_index.json` when a folder is
  /// renamed/moved, and renames/moves the Drive folder (or its files) without duplicates.
  Future<void> moveOrRenameFolder(
    String oldFolderPath,
    String newFolderPath,
  ) async {
    var oldPrefix = _normalizeRelPath(oldFolderPath);
    var newPrefix = _normalizeRelPath(newFolderPath);
    while (oldPrefix.endsWith('/')) {
      oldPrefix = oldPrefix.substring(0, oldPrefix.length - 1);
    }
    while (newPrefix.endsWith('/')) {
      newPrefix = newPrefix.substring(0, newPrefix.length - 1);
    }
    if (oldPrefix.isEmpty || newPrefix.isEmpty || oldPrefix == newPrefix) {
      return;
    }

    final index = await _loadSyncIndex();
    final affected = <(String fileId, String newRel)>[];
    final updates = <String, Map<String, String>>{};
    final keysToRemove = <String>[];

    index.forEach((key, value) {
      if (key.startsWith('$oldPrefix/')) {
        final suffix = key.substring(oldPrefix.length);
        final updatedRel = '$newPrefix$suffix';
        keysToRemove.add(key);
        updates[updatedRel] = value;
        final fid = value['fileId'] ?? '';
        if (fid.isNotEmpty) {
          affected.add((fid, updatedRel));
        }
      }
    });

    if (keysToRemove.isEmpty) return;
    for (final k in keysToRemove) {
      index.remove(k);
    }
    index.addAll(updates);
    await _saveSyncIndex(index);

    if (affected.isEmpty) return;

    Future<void> queueAll() async {
      final pending = await _loadPendingDriveMoves();
      for (final (fid, newRel) in affected) {
        pending[fid] = newRel;
      }
      await _savePendingDriveMoves(pending);
    }

    if (!isSupportedPlatform || !isSignedIn) {
      await queueAll();
      return;
    }
    if (!await _canUseNetwork(checkWifiSetting: true)) {
      await queueAll();
      return;
    }
    final headers = await _getAuthHeaders(interactive: false);
    if (headers == null) {
      await queueAll();
      return;
    }

    try {
      final folderCache = <String, String>{};
      final rootId = await _ensureRootBackupFolder(headers, folderCache);

      // Fast path: rename/move the Drive folder directly if it exists and destination doesn't
      final oldDirId = await _findFolderByRelativePath(
        rootId,
        oldPrefix,
        headers,
      );
      final existingNewDirId = await _findFolderByRelativePath(
        rootId,
        newPrefix,
        headers,
      );
      if (oldDirId != null && existingNewDirId == null) {
        final newParentDir = p.posix.dirname(newPrefix);
        final newFolderName = p.posix.basename(newPrefix);
        final targetParentId = await _ensureSubfolderPath(
          rootId,
          newParentDir,
          headers,
          folderCache,
        );
        final metaResp = await _httpClient
            .get(
              Uri.parse('$_driveFilesUrl/$oldDirId?fields=parents'),
              headers: headers,
            )
            .timeout(_metaTimeout);
        _checkAuthStatus(metaResp);
        final currentParents = metaResp.statusCode == 200
            ? (((jsonDecode(metaResp.body) as Map<String, dynamic>)['parents']
                          as List?) ??
                      const [])
                  .map((e) => '$e')
                  .where((e) => e.isNotEmpty)
                  .toList()
            : <String>[];
        final needsParentMove =
            currentParents.length != 1 || currentParents.first != targetParentId;
        final queryParams = <String, String>{'fields': 'id,name,parents'};
        if (needsParentMove) {
          queryParams['addParents'] = targetParentId;
          if (currentParents.isNotEmpty) {
            queryParams['removeParents'] = currentParents.join(',');
          }
        }
        final patchResp = await _httpClient
            .patch(
              Uri.parse('$_driveFilesUrl/$oldDirId').replace(
                queryParameters: queryParams,
              ),
              headers: {
                ...headers,
                'Content-Type': 'application/json; charset=UTF-8',
              },
              body: jsonEncode({'name': newFolderName}),
            )
            .timeout(_metaTimeout);
        _checkAuthStatus(patchResp);
        if (patchResp.statusCode == 200) {
          final pending = await _loadPendingDriveMoves();
          bool changed = false;
          for (final (fid, _) in affected) {
            if (pending.remove(fid) != null) changed = true;
          }
          if (changed) await _savePendingDriveMoves(pending);
          return;
        }
      }

      // Fallback: move each affected fileId individually
      for (final (fid, newRel) in affected) {
        try {
          await _executeRemoteMoveOrRename(
            fileId: fid,
            newRelPath: newRel,
            rootId: rootId,
            headers: headers,
            folderCache: folderCache,
          );
          await _removePendingDriveMove(fid);
        } catch (e) {
          _log.warning('Drive folder child move queued ($fid -> $newRel): $e');
          await _queuePendingDriveMove(fid, newRel);
        }
      }
    } on _UnauthorizedDriveException {
      _sessionExpired = true;
      await queueAll();
      notifyListeners();
    } catch (e) {
      _log.warning('Drive moveOrRenameFolder queued: $e');
      await queueAll();
    }
  }

  Future<void> _processPendingDriveMoves(
    String rootId,
    Map<String, String> headers,
    Map<String, String> folderCache,
  ) async {
    final pending = await _loadPendingDriveMoves();
    if (pending.isEmpty) return;
    final remaining = Map<String, String>.from(pending);
    for (final entry in pending.entries) {
      final fileId = entry.key;
      final newRelPath = entry.value;
      try {
        await _executeRemoteMoveOrRename(
          fileId: fileId,
          newRelPath: newRelPath,
          rootId: rootId,
          headers: headers,
          folderCache: folderCache,
        );
        remaining.remove(fileId);
      } on _UnauthorizedDriveException {
        rethrow;
      } catch (e) {
        _log.warning('Pending Drive move failed ($fileId -> $newRelPath): $e');
      }
    }
    if (remaining.length != pending.length) {
      await _savePendingDriveMoves(remaining);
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
    final listResp = await _sendWithRetry(
      () => _httpClient.get(listUri, headers: headers),
      timeout: _metaTimeout,
    );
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
    const cacheKey = 'root/$rootFolderName';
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
      final patchResp = await _httpClient
          .patch(
            Uri.parse('$_driveFilesUrl/$legacyId?fields=id,name'),
            headers: {
              ...headers,
              'Content-Type': 'application/json; charset=UTF-8',
            },
            body: jsonEncode({'name': rootFolderName}),
          )
          .timeout(_metaTimeout);
      _checkAuthStatus(patchResp);
      if (patchResp.statusCode == 200) {
        _log.info('Renamed legacy Drive folder $legacyRootFolderName -> $rootFolderName ($legacyId)');
      } else {
        _log.warning(
          'Failed to rename legacy Drive folder $legacyRootFolderName: ${patchResp.statusCode}',
        );
      }
      folderCache[cacheKey] = legacyId;
      return legacyId;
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
    final createResp = await _httpClient
        .post(
          Uri.parse('$_driveFilesUrl?fields=id'),
          headers: {
            ...headers,
            'Content-Type': 'application/json; charset=UTF-8',
          },
          body: jsonEncode(createBody),
        )
        .timeout(_metaTimeout);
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
          'pageToken': ?pageToken,
        },
      );
      final resp = await _sendWithRetry(
        () => _httpClient.get(uri, headers: headers),
        timeout: _metaTimeout,
      );
      _checkAuthStatus(resp);
      if (resp.statusCode != 200) {
        throw Exception('Drive list failed: ${resp.statusCode}');
      }
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final rawFiles = (data['files'] as List?) ?? const [];
      for (final item in rawFiles) {
        if (item is Map) {
          final modStr = item['modifiedTime'] as String?;
          items.add(
            _DriveRemoteItem(
              id: '${item['id']}',
              name: '${item['name']}',
              mimeType: '${item['mimeType'] ?? ''}',
              md5Checksum: item['md5Checksum'] as String?,
              modifiedTime: modStr != null ? DateTime.tryParse(modStr) : null,
            ),
          );
        }
      }
      pageToken = data['nextPageToken'] as String?;
    } while (pageToken != null && pageToken.isNotEmpty);
    return items;
  }

  static bool _isSafeRemoteSegment(String name) {
    if (name.isEmpty || name == '.' || name == '..') return false;
    if (name.contains('/') || name.contains('\\') || name.contains('\x00')) {
      return false;
    }
    if (name == FileManager.trashFolderName) return false;
    return true;
  }

  Future<bool> _patchTrashFolder(
    String folderId,
    Map<String, String> headers,
  ) async {
    try {
      final resp = await _sendWithRetry(
        () => _httpClient.patch(
          Uri.parse('$_driveFilesUrl/$folderId?fields=id,trashed'),
          headers: {
            ...headers,
            'Content-Type': 'application/json; charset=UTF-8',
          },
          body: jsonEncode({'trashed': true}),
        ),
        timeout: _metaTimeout,
      );
      _checkAuthStatus(resp);
      return resp.statusCode == 200 || resp.statusCode == 404;
    } on _UnauthorizedDriveException {
      rethrow;
    } catch (e) {
      _log.warning('Failed to prune empty Drive folder $folderId: $e');
      return false;
    }
  }

  Future<bool> _pruneSubtreeIfEmpty(
    String folderId,
    Map<String, String> headers,
    List<String> prunedIds, {
    required bool isRoot,
  }) async {
    final children = await _listFolderChildren(folderId, headers);
    var hasRemainingEntry = false;
    for (final child in children) {
      if (child.isFolder) {
        final childPruned = await _pruneSubtreeIfEmpty(
          child.id,
          headers,
          prunedIds,
          isRoot: false,
        );
        if (!childPruned) {
          hasRemainingEntry = true;
        }
      } else {
        hasRemainingEntry = true;
      }
    }
    if (!isRoot && !hasRemainingEntry) {
      final trashed = await _patchTrashFolder(folderId, headers);
      if (trashed) {
        prunedIds.add(folderId);
        return true;
      }
    }
    return false;
  }

  /// Bottom-up cleanup of empty remote subfolders under [rootFolderId].
  /// Moves empty subfolders to Drive Trash (`trashed: true`) and NEVER touches
  /// [rootFolderId] itself. Returns the count of pruned subfolders.
  Future<int> pruneEmptyRemoteFolders(
    String rootFolderId,
    Map<String, String> headers, {
    Map<String, String>? folderCache,
  }) async {
    final prunedIds = <String>[];
    await _pruneSubtreeIfEmpty(
      rootFolderId,
      headers,
      prunedIds,
      isRoot: true,
    );
    if (folderCache != null && prunedIds.isNotEmpty) {
      final prunedSet = prunedIds.toSet();
      folderCache.removeWhere((_, id) => prunedSet.contains(id));
    }
    if (prunedIds.isNotEmpty) {
      _log.info('Pruned ${prunedIds.length} empty remote Drive folder(s).');
    }
    return prunedIds.length;
  }

  /// Opportunistically prunes empty remote backup subfolders when signed in
  /// and online (e.g. right after trashing a local folder).
  Future<int> pruneEmptyBackupFoldersIfSignedIn() async {
    if (!isSupportedPlatform || !isSignedIn) return 0;
    if (!stows.driveTrashOnLocalDelete.value) return 0;
    if (!await _canUseNetwork(checkWifiSetting: true)) return 0;
    final headers = await _getAuthHeaders(interactive: false);
    if (headers == null) return 0;
    try {
      final folderCache = <String, String>{};
      final rootId = await _ensureRootBackupFolder(headers, folderCache);
      return await pruneEmptyRemoteFolders(
        rootId,
        headers,
        folderCache: folderCache,
      );
    } on _UnauthorizedDriveException {
      _sessionExpired = true;
      notifyListeners();
      return 0;
    } catch (e) {
      _log.fine('Background empty Drive folder prune skipped: $e');
      return 0;
    }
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
      if (!_isSafeRemoteSegment(item.name)) {
        _log.warning('Skipping unsafe remote Drive entry name: ${item.name}');
        continue;
      }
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
    final resp = await _sendWithRetry(
      () => _httpClient.patch(
        uri,
        headers: {...headers, 'Content-Type': 'application/octet-stream'},
        body: bytes,
      ),
      timeout: _transferTimeout,
    );
    _checkAuthStatus(resp);
    if (resp.statusCode == 404) {
      throw const _NotFoundDriveException();
    }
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

    final payloadBytes = bodyBuilder.takeBytes();
    final uri = Uri.parse(
      '$_driveUploadUrl?uploadType=multipart&fields=id,md5Checksum',
    );
    final resp = await _sendWithRetry(
      () => _httpClient.post(
        uri,
        headers: {
          ...headers,
          'Content-Type': 'multipart/related; boundary=$boundary',
        },
        body: payloadBytes,
      ),
      timeout: _transferTimeout,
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
    final resp = await _sendWithRetry(
      () => _httpClient.get(uri, headers: headers),
      timeout: _transferTimeout,
    );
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

  Future<List<(String relPath, File file)>> _collectLocalBackupFiles() async {
    final rootDir = FileManager.getRootDirectory();
    if (!rootDir.existsSync()) return const [];
    final rootNormalized = rootDir.path.replaceAll('\\', '/');
    final out = <(String, File)>[];
    await for (final entity in rootDir.list(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      final fullNorm = entity.path.replaceAll('\\', '/');
      if (fullNorm.endsWith('.tmp') || fullNorm.endsWith('.bak')) continue;
      final rel = _normalizeRelPath(fullNorm.replaceFirst(rootNormalized, ''));
      if (rel.isEmpty || !isBackupableRelPath(rel)) continue;
      if (rel == FileManager.trashFolderName ||
          rel.startsWith('${FileManager.trashFolderName}/') ||
          rel.contains('/${FileManager.trashFolderName}/')) {
        continue;
      }
      out.add((rel, entity));
    }
    out.sort((a, b) => a.$1.compareTo(b.$1));
    return out;
  }

  /// Discovers all existing local sidecar files (`$sbn2RelWithSlash.0`, `.1`, ...)
  /// in the same directory as [sbn2RelWithSlash].
  List<(String relPath, File file)> _collectLocalSidecarsForNote(
    String sbn2RelWithSlash,
  ) {
    final mainFile = FileManager.getFile(sbn2RelWithSlash);
    final parentDir = mainFile.parent;
    if (!parentDir.existsSync()) return const [];
    final baseName = p.basename(mainFile.path);
    final relPrefix = _normalizeRelPath(sbn2RelWithSlash);
    final out = <(String, File)>[];
    for (final entity in parentDir.listSync(followLinks: false)) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      if (!name.startsWith('$baseName.')) continue;
      final suffix = name.substring(baseName.length); // e.g. ".0"
      final candidateRel = '$relPrefix$suffix';
      if (isSidecarAssetRelPath(candidateRel)) {
        out.add((candidateRel, entity));
      }
    }
    out.sort((a, b) => a.$1.compareTo(b.$1));
    return out;
  }

  /// Incremental backup of all local .sbn2 files to Drive/SaberM11_Backup.
  Future<DriveBackupSummary> backupAll({bool interactive = true}) async {
    if (!isSupportedPlatform) {
      return DriveBackupSummary(message: t.evoru.drive.msgMobileOnly);
    }
    if (_isBusy) {
      return DriveBackupSummary(message: t.evoru.drive.msgBackupInProgress);
    }

    if (!await _canUseNetwork(checkWifiSetting: !interactive)) {
      final msg = stows.driveBackupWifiOnly.value
          ? t.evoru.drive.msgWaitingWifi
          : t.evoru.drive.msgNoInternet;
      if (interactive) _setStatus(msg);
      return DriveBackupSummary(message: msg);
    }
    if (interactive && !await _canUseNetwork(checkWifiSetting: true)) {
      final msg = t.evoru.drive.msgWifiOnlyEnabled;
      _setStatus(msg);
      return DriveBackupSummary(message: msg);
    }

    _setBusy(true, message: t.evoru.drive.msgPreparingBackup, progress: 0.0);
    int uploaded = 0;
    int skipped = 0;
    int failed = 0;

    try {
      final headers = await _getAuthHeaders(interactive: interactive);
      if (headers == null) {
        final msg = _sessionExpired
            ? t.evoru.drive.msgSessionExpiredRetry
            : t.evoru.drive.msgSignInFirst;
        _setStatus(msg);
        return DriveBackupSummary(message: msg);
      }

      // Process any pending safe Drive trash requests and moves before listing/uploading
      await _processPendingDriveTrash(headers);

      final folderCache = <String, String>{};
      final rootId = await _ensureRootBackupFolder(headers, folderCache);
      await _processPendingDriveMoves(rootId, headers, folderCache);

      final remoteFiles = await _listRemoteTree(rootId, '', headers);
      final localFiles = await _collectLocalBackupFiles();
      final index = await _loadSyncIndex();
      await TrashService.instance.ensureLoaded();
      final trashedPaths = TrashService.instance.allTrashedOriginalPaths
          .map(_normalizeRelPath)
          .toSet();
      final trashedDriveIds = TrashService.instance.allTrashedDriveFileIds;

      final total = localFiles.length;
      for (int i = 0; i < total; i++) {
        final (relPath, file) = localFiles[i];
        _setProgress(
          total > 0 ? (i / total) : 1.0,
          message: t.evoru.drive.msgCheckingProgress(
            current: i + 1,
            total: total,
          ),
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
            // Try PATCH on indexed fileId; ONLY fall back to POST if deleted remotely (404).
            try {
              final (id, serverMd5) = await _patchFileMedia(
                indexed['fileId']!,
                bytes,
                headers,
              );
              index[relPath] = {'fileId': id, 'md5': serverMd5 ?? localMd5};
              uploaded++;
            } on _NotFoundDriveException {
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
            // MD5 safety net: check if exactly one orphan index entry has the same MD5
            // and its old path no longer exists locally or in .evoru_trash/
            final orphanMatches = <MapEntry<String, Map<String, String>>>[];
            for (final entry in index.entries) {
              if (entry.key == relPath) continue;
              final fid = entry.value['fileId'] ?? '';
              if (fid.isEmpty || entry.value['md5'] != localMd5) continue;
              if (trashedPaths.contains(entry.key) ||
                  trashedDriveIds.contains(fid)) {
                continue;
              }
              if (!FileManager.getFile('/${entry.key}').existsSync()) {
                orphanMatches.add(entry);
              }
            }

            bool adoptedByMove = false;
            if (orphanMatches.length == 1) {
              final orphan = orphanMatches.first;
              final orphanFileId = orphan.value['fileId']!;
              try {
                final moved = await _executeRemoteMoveOrRename(
                  fileId: orphanFileId,
                  newRelPath: relPath,
                  rootId: rootId,
                  headers: headers,
                  folderCache: folderCache,
                );
                if (moved) {
                  index.remove(orphan.key);
                  index[relPath] = {'fileId': orphanFileId, 'md5': localMd5};
                  await _removePendingDriveMove(orphanFileId);
                  skipped++;
                  adoptedByMove = true;
                }
              } on _UnauthorizedDriveException {
                rethrow;
              } catch (e) {
                _log.warning('MD5 orphan move failed ($orphanFileId -> $relPath): $e');
              }
            }

            if (!adoptedByMove) {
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
          }
        } on _UnauthorizedDriveException {
          rethrow;
        } catch (e) {
          _log.warning('Failed to backup $relPath: $e');
          failed++;
        }
      }

      await _saveSyncIndex(index);
      // Clean up any empty phantom remote subfolders left after trashing/moving
      // notes (bottom-up; never touches the root backup folder itself).
      if (stows.driveTrashOnLocalDelete.value) {
        await pruneEmptyRemoteFolders(rootId, headers, folderCache: folderCache);
      }
      if (failed == 0 || uploaded > 0) {
        stows.driveBackupLastSuccessIso.value = DateTime.now().toIso8601String();
        stows.driveBackupLastStartupCheckMs.value =
            DateTime.now().millisecondsSinceEpoch;
      }

      final msg = failed > 0
          ? t.evoru.drive.msgBackupSummaryErrors(
              uploaded: uploaded,
              skipped: skipped,
              failed: failed,
            )
          : t.evoru.drive.msgBackupSummary(
              uploaded: uploaded,
              skipped: skipped,
            );
      _lastSyncFailed = failed > 0;
      _setStatus(msg);
      return DriveBackupSummary(
        uploaded: uploaded,
        skipped: skipped,
        failed: failed,
        message: msg,
      );
    } on _UnauthorizedDriveException {
      _sessionExpired = true;
      _lastSyncFailed = true;
      final msg = t.evoru.drive.msgSessionExpiredRetry;
      _setStatus(msg);
      return DriveBackupSummary(message: msg);
    } catch (e) {
      _log.warning('Drive backup failed: $e');
      _lastSyncFailed = true;
      final msg = t.evoru.drive.msgBackupConnectionError;
      _setStatus(msg);
      return DriveBackupSummary(message: msg);
    } finally {
      _setBusy(false);
    }
  }

  /// Lightweight incremental backup of a single .sbn2 note (used on note exit,
  /// AppLifecycleState.paused, or 15-minute long-session timer).
  Future<void> backupSingleNote(String notePathWithoutExt) async {
    if (!isSupportedPlatform || !isSignedIn || _isBusy || _singleNoteBackupInFlight) {
      return;
    }
    if (notePathWithoutExt.isEmpty ||
        isExcludedWhiteboardRelPath(notePathWithoutExt)) {
      return;
    }

    _singleNoteBackupInFlight = true;
    try {
      if (!await _canUseNetwork(checkWifiSetting: true)) return;

      final sbn2RelWithSlash = notePathWithoutExt.endsWith(Editor.extension)
          ? notePathWithoutExt
          : '$notePathWithoutExt${Editor.extension}';
      final mainFile = FileManager.getFile(sbn2RelWithSlash);
      if (!mainFile.existsSync()) return;

      final mainRelPath = _normalizeRelPath(sbn2RelWithSlash);
      final candidates = <(String relPath, File file)>[
        (mainRelPath, mainFile),
        ..._collectLocalSidecarsForNote(sbn2RelWithSlash),
      ];

      final index = await _loadSyncIndex();
      final pendingUploads =
          <(String relPath, Uint8List bytes, String localMd5, Map<String, String>? indexed)>[];

      for (final (relPath, file) in candidates) {
        final bytes = await file.readAsBytes();
        if (bytes.isEmpty) continue;
        final localMd5 = md5.convert(bytes).toString();
        final indexed = index[relPath];
        if (indexed != null &&
            indexed['md5'] == localMd5 &&
            (indexed['fileId']?.isNotEmpty ?? false)) {
          continue;
        }
        pendingUploads.add((relPath, bytes, localMd5, indexed));
      }

      // Zero network traffic if note and all sidecars already match local sync index
      if (pendingUploads.isEmpty) return;

      final headers = await _getAuthHeaders(interactive: false);
      if (headers == null) return;

      final folderCache = <String, String>{};
      final rootId = await _ensureRootBackupFolder(headers, folderCache);
      final dirPath = p.posix.dirname(mainRelPath);
      final parentId = await _ensureSubfolderPath(
        rootId,
        dirPath,
        headers,
        folderCache,
      );
      List<_DriveRemoteItem>? folderItemsCache;
      var indexChanged = false;
      var anyUploaded = false;

      for (final (relPath, bytes, localMd5, indexed) in pendingUploads) {
        final fileName = p.posix.basename(relPath);
        String? targetFileId = indexed?['fileId'];
        if (targetFileId == null || targetFileId.isEmpty) {
          folderItemsCache ??= await _listFolderChildren(parentId, headers);
          var matchedUnchanged = false;
          for (final item in folderItemsCache) {
            if (!item.isFolder && item.name == fileName) {
              if (item.md5Checksum == localMd5) {
                index[relPath] = {'fileId': item.id, 'md5': localMd5};
                indexChanged = true;
                matchedUnchanged = true;
                break;
              }
              targetFileId = item.id;
              break;
            }
          }
          if (matchedUnchanged) continue;
        }

        if (targetFileId != null && targetFileId.isNotEmpty) {
          try {
            final (id, serverMd5) = await _patchFileMedia(
              targetFileId,
              bytes,
              headers,
            );
            index[relPath] = {'fileId': id, 'md5': serverMd5 ?? localMd5};
          } on _NotFoundDriveException {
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
        indexChanged = true;
        anyUploaded = true;
      }

      if (indexChanged) {
        await _saveSyncIndex(index);
      }
      if (anyUploaded) {
        stows.driveBackupLastSuccessIso.value = DateTime.now().toIso8601String();
        notifyListeners();
      }
    } on _UnauthorizedDriveException {
      _sessionExpired = true;
      notifyListeners();
    } catch (e) {
      _log.fine('Background single-note backup skipped/failed: $e');
    } finally {
      _singleNoteBackupInFlight = false;
    }
  }

  /// Restores .sbn2 files from Drive/Evoru_Backup using atomic .tmp + .bak writes.
  Future<DriveBackupSummary> restoreAll() async {
    if (!isSupportedPlatform) {
      return DriveBackupSummary(message: t.evoru.drive.msgMobileOnly);
    }
    if (_isBusy) {
      return DriveBackupSummary(message: t.evoru.drive.msgOperationInProgress);
    }
    if (!await _canUseNetwork(checkWifiSetting: true)) {
      final msg = stows.driveBackupWifiOnly.value
          ? t.evoru.drive.msgWifiOnlyEnabled
          : t.evoru.drive.msgNoInternet;
      _setStatus(msg);
      return DriveBackupSummary(message: msg);
    }

    _setBusy(true, message: t.evoru.drive.msgSearchingBackup, progress: 0.0);
    int downloaded = 0;
    int skipped = 0;
    int failed = 0;

    try {
      final headers = await _getAuthHeaders(interactive: true);
      if (headers == null) {
        final msg = _sessionExpired
            ? t.evoru.drive.msgSessionExpiredRetry
            : t.evoru.drive.msgSignInFirst;
        _setStatus(msg);
        return DriveBackupSummary(message: msg);
      }

      final folderCache = <String, String>{};
      final rootId = await _ensureRootBackupFolder(headers, folderCache);
      final remoteFiles = await _listRemoteTree(rootId, '', headers);
      final backupEntries = remoteFiles.entries
          .where((e) => isBackupableRelPath(e.key))
          .toList()
        ..sort((a, b) => a.key.compareTo(b.key));
      final index = await _loadSyncIndex();

      final total = backupEntries.length;
      for (int i = 0; i < total; i++) {
        final relPath = backupEntries[i].key;
        final remote = backupEntries[i].value;
        _setProgress(
          total > 0 ? (i / total) : 1.0,
          message: t.evoru.drive.msgRestoringProgress(
            current: i + 1,
            total: total,
          ),
        );
        if (!isSafeRemoteRelPath(relPath)) {
          _log.warning('Rejected unsafe remote Drive restore path: $relPath');
          skipped++;
          continue;
        }
        try {
          final targetPath = '/$relPath';
          final localFile = FileManager.getFile(targetPath);
          if (localFile.existsSync()) {
            final localBytes = await localFile.readAsBytes();
            final localMd5 = md5.convert(localBytes).toString();
            if (remote.md5Checksum != null && localMd5 == remote.md5Checksum) {
              index[relPath] = {'fileId': remote.id, 'md5': localMd5};
              skipped++;
              continue;
            }
            // Do not silently overwrite a strictly newer local note.
            if (remote.modifiedTime != null) {
              final localModified = localFile.lastModifiedSync().toUtc();
              if (localModified.isAfter(
                remote.modifiedTime!.toUtc().add(const Duration(seconds: 5)),
              )) {
                skipped++;
                continue;
              }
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
          ? t.evoru.drive.msgRestoreSummaryErrors(
              downloaded: downloaded,
              skipped: skipped,
              failed: failed,
            )
          : t.evoru.drive.msgRestoreSummary(
              downloaded: downloaded,
              skipped: skipped,
            );
      _setStatus(msg);
      return DriveBackupSummary(
        downloaded: downloaded,
        skipped: skipped,
        failed: failed,
        message: msg,
      );
    } on _UnauthorizedDriveException {
      _sessionExpired = true;
      final msg = t.evoru.drive.msgSessionExpiredRetry;
      _setStatus(msg);
      return DriveBackupSummary(message: msg);
    } catch (e) {
      _log.warning('Drive restore failed: $e');
      final msg = t.evoru.drive.msgRestoreConnectionError;
      _setStatus(msg);
      return DriveBackupSummary(message: msg);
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
