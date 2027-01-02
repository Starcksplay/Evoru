import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:saber/data/evoru_build_config.dart';
import 'package:saber/data/version.dart' as app_version;

class EvoruUpdaterException implements Exception {
  const new(this.message);
  final String message;

  @override
  String toString() => message;
}

class EvoruDownloadCancelledException implements Exception {
  const new();
}

class EvoruDownloadCancelToken {
  var _cancelled = false;
  VoidCallback? _onCancel;

  bool get isCancelled => _cancelled;

  void _attachOnCancel(VoidCallback? callback) {
    _onCancel = callback;
    if (_cancelled) {
      callback?.call();
    }
  }

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    final cb = _onCancel;
    _onCancel = null;
    cb?.call();
  }
}

class EvoruSemVer implements Comparable<EvoruSemVer> {
  const new({
    required this.major,
    required this.minor,
    required this.patch,
    this.preRelease = const [],
    required this.raw,
  });

  final int major;
  final int minor;
  final int patch;
  final List<String> preRelease;
  final String raw;

  bool get isPreRelease => preRelease.isNotEmpty;

  static final _coreRegex = RegExp(
    r'^[vV]?(\d+)\.(\d+)(?:\.(\d+))?(?:-([0-9A-Za-z.-]+))?(?:\+[0-9A-Za-z.-]+)?$',
  );

  static EvoruSemVer? tryParse(String input) {
    final trimmed = input.trim();
    final match = _coreRegex.firstMatch(trimmed);
    if (match == null) return null;

    final major = int.tryParse(match.group(1)!);
    final minor = int.tryParse(match.group(2)!);
    final patch = match.group(3) != null ? int.tryParse(match.group(3)!) : 0;
    if (major == null || minor == null || patch == null) return null;

    final preRaw = match.group(4);
    final preParts = (preRaw != null && preRaw.isNotEmpty)
        ? preRaw.split('.').where((s) => s.isNotEmpty).toList(growable: false)
        : const <String>[];

    return EvoruSemVer(
      major: major,
      minor: minor,
      patch: patch,
      preRelease: preParts,
      raw: trimmed,
    );
  }

  @override
  int compareTo(EvoruSemVer other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);

    if (preRelease.isEmpty && other.preRelease.isEmpty) return 0;
    // Stable release always ranks higher than pre-release of the same version
    if (preRelease.isEmpty) return 1;
    if (other.preRelease.isEmpty) return -1;

    final len = preRelease.length < other.preRelease.length
        ? preRelease.length
        : other.preRelease.length;
    for (int i = 0; i < len; i++) {
      final a = preRelease[i];
      final b = other.preRelease[i];
      if (a == b) continue;

      final aNum = int.tryParse(a);
      final bNum = int.tryParse(b);
      if (aNum != null && bNum != null) {
        return aNum.compareTo(bNum);
      }
      // SemVer 2.0.0: numeric identifiers have lower precedence than non-numeric
      if (aNum != null && bNum == null) return -1;
      if (aNum == null && bNum != null) return 1;
      return a.compareTo(b);
    }
    return preRelease.length.compareTo(other.preRelease.length);
  }

  bool operator >(EvoruSemVer other) => compareTo(other) > 0;
  bool operator <(EvoruSemVer other) => compareTo(other) < 0;
  bool operator >=(EvoruSemVer other) => compareTo(other) >= 0;
  bool operator <=(EvoruSemVer other) => compareTo(other) <= 0;

  @override
  bool operator ==(Object other) =>
      other is EvoruSemVer && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(
    major,
    minor,
    patch,
    Object.hashAll(preRelease.map((id) => int.tryParse(id) ?? id)),
  );

  String get normalized =>
      '$major.$minor.$patch${preRelease.isEmpty ? '' : '-${preRelease.join('.')}'}';

  @override
  String toString() => normalized;
}

class EvoruReleaseAsset {
  const new({
    required this.name,
    required this.downloadUrl,
    required this.size,
  });

  final String name;
  final String downloadUrl;
  final int size;

  bool get isBetaApk => name.toLowerCase().contains('beta');
}

class EvoruReleaseInfo {
  const new({
    required this.tagName,
    required this.version,
    required this.name,
    required this.body,
    required this.htmlUrl,
    required this.prerelease,
    required this.draft,
    required this.apkAsset,
  });

  final String tagName;
  final EvoruSemVer version;
  final String name;
  final String body;
  final String htmlUrl;
  final bool prerelease;
  final bool draft;
  final EvoruReleaseAsset apkAsset;

  static EvoruReleaseAsset? selectApkAsset(
    List<dynamic> rawAssets, {
    bool preferBetaApk = false,
  }) {
    final apkAssets = <EvoruReleaseAsset>[];
    for (final item in rawAssets) {
      if (item is! Map) continue;
      final name = (item['name'] as String?)?.trim() ?? '';
      final url = (item['browser_download_url'] as String?)?.trim() ?? '';
      final size = (item['size'] as num?)?.toInt() ?? 0;
      if (name.toLowerCase().endsWith('.apk') && url.isNotEmpty) {
        apkAssets.add(
          EvoruReleaseAsset(name: name, downloadUrl: url, size: size),
        );
      }
    }
    if (apkAssets.isEmpty) return null;

    if (preferBetaApk) {
      for (final asset in apkAssets) {
        final lower = asset.name.toLowerCase();
        if (lower.contains('beta') && lower.contains('arm64')) {
          return asset;
        }
      }
      for (final asset in apkAssets) {
        if (asset.isBetaApk) return asset;
      }
      for (final asset in apkAssets) {
        if (asset.name.toLowerCase().contains('arm64')) return asset;
      }
      return apkAssets.first;
    }

    // Stable channel: pick arm64 APK without 'beta' in its filename.
    for (final asset in apkAssets) {
      final lower = asset.name.toLowerCase();
      if (!lower.contains('beta') && lower.contains('arm64')) {
        return asset;
      }
    }
    for (final asset in apkAssets) {
      if (!asset.isBetaApk) return asset;
    }
    return null;
  }

  static EvoruReleaseInfo? fromGitHubJson(
    Map<String, dynamic> json, {
    bool preferBetaApk = false,
  }) {
    final draft = json['draft'] == true;
    if (draft) return null;

    final tagName = (json['tag_name'] as String?)?.trim() ?? '';
    final version = EvoruSemVer.tryParse(tagName);
    if (version == null) return null;

    final assets = json['assets'];
    if (assets is! List) return null;
    final apkAsset = selectApkAsset(assets, preferBetaApk: preferBetaApk);
    if (apkAsset == null) return null;

    final prerelease = json['prerelease'] == true || version.isPreRelease;
    return EvoruReleaseInfo(
      tagName: tagName,
      version: version,
      name: ((json['name'] as String?)?.trim().isNotEmpty == true)
          ? (json['name'] as String).trim()
          : tagName,
      body: (json['body'] as String?)?.trim() ?? '',
      htmlUrl: (json['html_url'] as String?)?.trim() ?? '',
      prerelease: prerelease,
      draft: draft,
      apkAsset: apkAsset,
    );
  }

  /// Selects the highest eligible release from a GitHub API JSON payload
  /// (either a single release object from `/releases/latest` or a list from `/releases`).
  static EvoruReleaseInfo? selectBestFromPayload(
    dynamic payload, {
    required bool includeBeta,
    bool? preferBetaApk,
  }) {
    final wantBetaApk = preferBetaApk ?? includeBeta;
    final candidates = <EvoruReleaseInfo>[];
    if (payload is Map<String, dynamic>) {
      final parsed = fromGitHubJson(payload, preferBetaApk: wantBetaApk);
      if (parsed != null && (includeBeta || !parsed.prerelease)) {
        candidates.add(parsed);
      }
    } else if (payload is List) {
      for (final item in payload) {
        if (item is! Map<String, dynamic>) continue;
        final parsed = fromGitHubJson(item, preferBetaApk: wantBetaApk);
        if (parsed == null) continue;
        if (!includeBeta && parsed.prerelease) continue;
        candidates.add(parsed);
      }
    }
    if (candidates.isEmpty) return null;
    candidates.sort((a, b) => b.version.compareTo(a.version));
    return candidates.first;
  }
}

class EvoruUpdateCheckResult {
  const new({
    required this.installedVersion,
    required this.latestRelease,
    required this.updateAvailable,
    required this.includeBeta,
  });

  final String installedVersion;
  final EvoruReleaseInfo? latestRelease;
  final bool updateAvailable;
  final bool includeBeta;
}

class EvoruUpdater {
  static final log = Logger('EvoruUpdater');

  static const repoOwner = 'Starcksplay';
  static const repoName = 'Evoru';

  static final Uri stableReleaseUri = Uri.parse(
    'https://api.github.com/repos/$repoOwner/$repoName/releases/latest',
  );
  static final Uri allReleasesUri = Uri.parse(
    'https://api.github.com/repos/$repoOwner/$repoName/releases?per_page=30',
  );

  static const _channel = MethodChannel('com.starcksplay.evoru/updater');

  static const silentCheckInterval = Duration(hours: 6);

  /// Holds the latest available update detected silently or manually so the
  /// Settings tab can display a subtle badge without blocking startup.
  static final pendingUpdate =
      ValueNotifier<EvoruReleaseInfo?>(null);

  static String get installedVersionName => app_version.buildName;

  static String get installedVersionDisplay =>
      kEvoruBetaBuild ? '$installedVersionName BETA' : installedVersionName;

  /// A build counts as beta if it was compiled with the EVORU_BETA flag
  /// OR its version name says so (e.g. 1.1.0-beta.21), so beta APKs
  /// built without the CI flag still follow the beta channel.
  static bool isBetaBuildEffective({
    bool isBetaBuild = kEvoruBetaBuild,
    String? versionName,
  }) =>
      isBetaBuild ||
      (versionName ?? installedVersionName).toLowerCase().contains('-beta');

  /// The beta channel is used when this is a beta build OR the user
  /// opted in via "Recibir actualizaciones beta". Stable builds with
  /// the setting off only see stable releases. Beta builds also see a
  /// newer stable (e.g. 1.1.0-beta.21 -> 1.1.0) because the list
  /// endpoint includes it and SemVer ranks stable above prereleases.
  static bool shouldUseBetaChannel({
    required bool includeBeta,
    bool isBetaBuild = kEvoruBetaBuild,
    String? versionName,
  }) =>
      includeBeta ||
      isBetaBuildEffective(
        isBetaBuild: isBetaBuild,
        versionName: versionName,
      );

  static bool shouldRunSilentCheck({
    required int lastCheckMs,
    DateTime? now,
    Duration interval = silentCheckInterval,
  }) {
    if (lastCheckMs <= 0) return true;
    final currentMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    return (currentMs - lastCheckMs) >= interval.inMilliseconds;
  }

  static bool shouldShowAutoPopup({
    required EvoruUpdateCheckResult result,
    required String dismissedTag,
  }) {
    final release = result.latestRelease;
    if (!result.updateAvailable || release == null) return false;
    if (dismissedTag.trim().isNotEmpty &&
        release.tagName.trim() == dismissedTag.trim()) {
      return false;
    }
    return true;
  }

  /// Runs a non-throwing update check throttled to [silentCheckInterval]
  /// unless [force] is true. Updates [pendingUpdate] on success.
  static Future<EvoruUpdateCheckResult?> checkForUpdateSilently({
    required bool includeBeta,
    required int lastCheckMs,
    DateTime? now,
    bool force = false,
    bool isBetaBuild = kEvoruBetaBuild,
    String? currentVersion,
    http.Client? client,
  }) async {
    if (!force && !shouldRunSilentCheck(lastCheckMs: lastCheckMs, now: now)) {
      return null;
    }
    try {
      final result = await checkForUpdate(
        includeBeta: includeBeta,
        isBetaBuild: isBetaBuild,
        currentVersion: currentVersion,
        client: client,
      );
      pendingUpdate.value = result.updateAvailable ? result.latestRelease : null;
      return result;
    } catch (e) {
      log.fine('Silent update check failed (ignored): $e');
      return null;
    }
  }

  static Future<EvoruUpdateCheckResult> checkForUpdate({
    required bool includeBeta,
    bool isBetaBuild = kEvoruBetaBuild,
    String? currentVersion,
    http.Client? client,
  }) async {
    final installed = currentVersion ?? installedVersionName;
    final installedSemVer = EvoruSemVer.tryParse(installed);
    if (installedSemVer == null) {
      throw EvoruUpdaterException('Invalid installed version: $installed');
    }
    final useBetaChannel = shouldUseBetaChannel(
      includeBeta: includeBeta,
      isBetaBuild: isBetaBuild,
      versionName: installed,
    );

    final httpClient = client ?? http.Client();
    final ownsClient = client == null;
    try {
      final uri = useBetaChannel ? allReleasesUri : stableReleaseUri;
      final response = await httpClient
          .get(
            uri,
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'Evoru-Updater',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 404) {
        return EvoruUpdateCheckResult(
          installedVersion: installed,
          latestRelease: null,
          updateAvailable: false,
          includeBeta: useBetaChannel,
        );
      }

      if (response.statusCode != 200) {
        throw EvoruUpdaterException(
          'GitHub API returned HTTP ${response.statusCode}',
        );
      }

      final decoded = jsonDecode(response.body);
      final best = EvoruReleaseInfo.selectBestFromPayload(
        decoded,
        includeBeta: useBetaChannel,
        preferBetaApk: useBetaChannel,
      );
      if (best == null) {
        return EvoruUpdateCheckResult(
          installedVersion: installed,
          latestRelease: null,
          updateAvailable: false,
          includeBeta: useBetaChannel,
        );
      }

      return EvoruUpdateCheckResult(
        installedVersion: installed,
        latestRelease: best,
        updateAvailable: best.version > installedSemVer,
        includeBeta: useBetaChannel,
      );
    } on EvoruUpdaterException {
      rethrow;
    } catch (e, st) {
      log.warning('Failed to check for updates: $e', e, st);
      throw EvoruUpdaterException(e.toString());
    } finally {
      if (ownsClient) {
        httpClient.close();
      }
    }
  }

  static Future<File> downloadApk(
    EvoruReleaseInfo release, {
    required void Function(int receivedBytes, int totalBytes) onProgress,
    EvoruDownloadCancelToken? cancelToken,
    http.Client? client,
  }) async {
    final asset = release.apkAsset;
    final tempDir = await getTemporaryDirectory();
    final updatesDir = Directory(p.join(tempDir.path, 'evoru_updates'));
    if (!updatesDir.existsSync()) {
      await updatesDir.create(recursive: true);
    }

    // Clean up older cached APKs to avoid wasting storage
    try {
      await for (final entity in updatesDir.list()) {
        if (entity is File && entity.path.toLowerCase().endsWith('.apk')) {
          await entity.delete();
        }
      }
    } catch (_) {}

    final safeName = p.basename(asset.name);
    final targetFile = File(p.join(updatesDir.path, safeName));

    final httpClient = client ?? http.Client();
    final ownsClient = client == null;
    if (ownsClient) {
      cancelToken?._attachOnCancel(httpClient.close);
    }
    IOSink? sink;
    try {
      if (cancelToken?.isCancelled == true) {
        throw const EvoruDownloadCancelledException();
      }
      final request = http.Request('GET', Uri.parse(asset.downloadUrl))
        ..headers['User-Agent'] = 'Evoru-Updater'
        ..headers['Accept'] = 'application/octet-stream';

      final response = await httpClient
          .send(request)
          .timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) {
        throw EvoruUpdaterException(
          'Download failed with HTTP ${response.statusCode}',
        );
      }

      final expectedTotal = asset.size > 0
          ? asset.size
          : (response.contentLength ?? 0);
      final activeSink = targetFile.openWrite();
      sink = activeSink;
      int received = 0;

      await for (final chunk in response.stream.timeout(
        const Duration(seconds: 30),
      )) {
        if (cancelToken?.isCancelled == true) {
          await activeSink.close();
          sink = null;
          if (targetFile.existsSync()) {
            await targetFile.delete();
          }
          throw const EvoruDownloadCancelledException();
        }
        activeSink.add(chunk);
        received += chunk.length;
        onProgress(received, expectedTotal);
      }

      await activeSink.flush();
      await activeSink.close();
      sink = null;

      final actualSize = await targetFile.length();
      if (expectedTotal > 0 && actualSize != expectedTotal) {
        await targetFile.delete();
        throw EvoruUpdaterException(
          'APK size mismatch: expected $expectedTotal bytes, got $actualSize bytes',
        );
      }

      return targetFile;
    } catch (e) {
      if (sink != null) {
        try {
          await sink.close();
        } catch (_) {}
      }
      if (targetFile.existsSync()) {
        try {
          await targetFile.delete();
        } catch (_) {}
      }
      if (cancelToken?.isCancelled == true) {
        throw const EvoruDownloadCancelledException();
      }
      rethrow;
    } finally {
      cancelToken?._attachOnCancel(null);
      if (ownsClient) {
        httpClient.close();
      }
    }
  }

  static Future<bool> canRequestPackageInstalls() async {
    if (!Platform.isAndroid) return false;
    final res = await _channel.invokeMethod<bool>('canRequestPackageInstalls');
    return res ?? false;
  }

  static Future<void> openInstallPermissionSettings() async {
    if (!Platform.isAndroid) return;
    await _channel.invokeMethod<void>('openInstallPermissionSettings');
  }

  static Future<void> installApk(String filePath) async {
    if (!Platform.isAndroid) return;
    await _channel.invokeMethod<void>('installApk', {'filePath': filePath});
  }

  static Future<void> configureUpdateNotifier({
    required bool isBetaBuild,
    required bool receiveBetaUpdates,
    required bool enabled,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('configureUpdateNotifier', {
        'isBetaBuild': isBetaBuildEffective(isBetaBuild: isBetaBuild),
        'receiveBetaUpdates': receiveBetaUpdates,
        'enabled': enabled,
      });
    } catch (e) {
      log.fine('configureUpdateNotifier failed: $e');
    }
  }

  static Future<bool> getPendingUpdateAction() async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('getPendingUpdateAction');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static void setNotificationTapHandler(VoidCallback? onTap) {
    if (!Platform.isAndroid) return;
    if (onTap == null) {
      _channel.setMethodCallHandler(null);
      return;
    }
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onOpenUpdateFromNotification') {
        onTap();
      }
    });
  }
}
