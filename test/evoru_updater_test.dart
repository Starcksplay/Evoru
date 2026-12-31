import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:saber/data/evoru_updater.dart';

void main() {
  group('EvoruSemVer', () {
    test('parses tags with or without leading v and pre-release labels', () {
      final v1 = EvoruSemVer.tryParse('v1.0.2');
      final v2 = EvoruSemVer.tryParse('1.1.0-beta.1');
      final v3 = EvoruSemVer.tryParse('v1.1.0-rc.1+100100');

      expect(v1, isNotNull);
      expect(v1!.normalized, '1.0.2');
      expect(v1.isPreRelease, isFalse);

      expect(v2, isNotNull);
      expect(v2!.normalized, '1.1.0-beta.1');
      expect(v2.isPreRelease, isTrue);

      expect(v3, isNotNull);
      expect(v3!.normalized, '1.1.0-rc.1');
      expect(v3.isPreRelease, isTrue);
    });

    test('compares stable and beta versions according to SemVer rules', () {
      final v102 = EvoruSemVer.tryParse('1.0.2')!;
      final v102WithV = EvoruSemVer.tryParse('v1.0.2')!;
      final v110Beta1 = EvoruSemVer.tryParse('v1.1.0-beta.1')!;
      final v110Beta2 = EvoruSemVer.tryParse('v1.1.0-beta.2')!;
      final v110Beta10 = EvoruSemVer.tryParse('v1.1.0-beta.10')!;
      final v110Rc1 = EvoruSemVer.tryParse('v1.1.0-rc.1')!;
      final v110 = EvoruSemVer.tryParse('v1.1.0')!;

      expect(v102 == v102WithV, isTrue);
      expect(v102.compareTo(v102WithV), 0);

      expect(v110Beta1 > v102, isTrue);
      expect(v110Beta2 > v110Beta1, isTrue);
      expect(v110Beta10 > v110Beta2, isTrue);
      expect(v110Rc1 > v110Beta10, isTrue);
      expect(v110 > v110Beta2, isTrue);
      expect(v110 > v110Rc1, isTrue);
      expect(v102 > v110Beta1, isFalse);
    });
  });

  group('EvoruReleaseInfo asset & channel selection', () {
    test('Stable build selects arm64 APK WITHOUT beta in name', () {
      final asset = EvoruReleaseInfo.selectApkAsset([
        {
          'name': 'checksums.txt',
          'browser_download_url': 'https://example.com/checksums.txt',
          'size': 256,
        },
        {
          'name': 'Evoru-1.0.2-beta-arm64-release.apk',
          'browser_download_url': 'https://example.com/beta-arm64.apk',
          'size': 62000000,
        },
        {
          'name': 'Evoru-1.0.2-arm64-release.apk',
          'browser_download_url': 'https://example.com/stable-arm64.apk',
          'size': 61000000,
        },
      ], preferBetaApk: false);

      expect(asset, isNotNull);
      expect(asset!.name, 'Evoru-1.0.2-arm64-release.apk');
      expect(asset.isBetaApk, isFalse);
      expect(asset.size, 61000000);
    });

    test('Beta build with beta channel prioritizes beta + arm64 APK', () {
      final asset = EvoruReleaseInfo.selectApkAsset([
        {
          'name': 'Evoru-1.0.2-arm64-release.apk',
          'browser_download_url': 'https://example.com/stable-arm64.apk',
          'size': 61000000,
        },
        {
          'name': 'Evoru-1.0.2-beta-arm64-release.apk',
          'browser_download_url': 'https://example.com/beta-arm64.apk',
          'size': 62000000,
        },
      ], preferBetaApk: true);

      expect(asset, isNotNull);
      expect(asset!.name, 'Evoru-1.0.2-beta-arm64-release.apk');
      expect(asset.isBetaApk, isTrue);
    });

    test('Beta channel falls back to non-beta arm64 APK and marks isBetaApk=false', () {
      final asset = EvoruReleaseInfo.selectApkAsset([
        {
          'name': 'Evoru-1.1.0-arm64-release.apk',
          'browser_download_url': 'https://example.com/stable-arm64.apk',
          'size': 61000000,
        },
      ], preferBetaApk: true);

      expect(asset, isNotNull);
      expect(asset!.name, 'Evoru-1.1.0-arm64-release.apk');
      expect(asset.isBetaApk, isFalse);
    });

    test('Stable channel ignores beta-only APK assets', () {
      final asset = EvoruReleaseInfo.selectApkAsset([
        {
          'name': 'Evoru-1.1.0-beta.1-arm64-release.apk',
          'browser_download_url': 'https://example.com/beta-arm64.apk',
          'size': 62000000,
        },
      ], preferBetaApk: false);

      expect(asset, isNull);
    });

    test('selects highest eligible release for Stable vs Beta and ignores drafts', () {
      final releasesPayload = [
        {
          'tag_name': 'v2.0.0-beta.1',
          'name': 'Draft Beta',
          'draft': true,
          'prerelease': true,
          'body': 'Draft release',
          'html_url': 'https://github.com/Starcksplay/Evoru/releases/tag/v2.0.0-beta.1',
          'assets': [
            {
              'name': 'Evoru-2.0.0-beta.1-arm64-release.apk',
              'browser_download_url': 'https://example.com/draft.apk',
              'size': 61000000,
            },
          ],
        },
        {
          'tag_name': 'v1.1.0-beta.1',
          'name': 'v1.1.0-beta.1',
          'draft': false,
          'prerelease': true,
          'body': 'Beta 1',
          'html_url': 'https://github.com/Starcksplay/Evoru/releases/tag/v1.1.0-beta.1',
          'assets': [
            {
              'name': 'Evoru-1.1.0-beta.1-arm64-release.apk',
              'browser_download_url': 'https://example.com/beta1.apk',
              'size': 61000000,
            },
          ],
        },
        {
          'tag_name': 'v1.1.0-beta.2',
          'name': 'v1.1.0-beta.2',
          'draft': false,
          'prerelease': true,
          'body': 'Beta 2',
          'html_url': 'https://github.com/Starcksplay/Evoru/releases/tag/v1.1.0-beta.2',
          'assets': [
            {
              'name': 'Evoru-1.1.0-beta.2-arm64-release.apk',
              'browser_download_url': 'https://example.com/beta2.apk',
              'size': 62000000,
            },
          ],
        },
        {
          'tag_name': 'v1.0.2',
          'name': 'Evoru v1.0.2',
          'draft': false,
          'prerelease': false,
          'body': 'Stable 1.0.2',
          'html_url': 'https://github.com/Starcksplay/Evoru/releases/tag/v1.0.2',
          'assets': [
            {
              'name': 'Evoru-1.0.2-arm64-release.apk',
              'browser_download_url': 'https://example.com/102.apk',
              'size': 60000000,
            },
          ],
        },
      ];

      final stable = EvoruReleaseInfo.selectBestFromPayload(
        releasesPayload,
        includeBeta: false,
      );
      expect(stable, isNotNull);
      expect(stable!.tagName, 'v1.0.2');
      expect(stable.prerelease, isFalse);

      final beta = EvoruReleaseInfo.selectBestFromPayload(
        releasesPayload,
        includeBeta: true,
      );
      expect(beta, isNotNull);
      expect(beta!.tagName, 'v1.1.0-beta.2');
      expect(beta.prerelease, isTrue);
    });
  });

  group('EvoruUpdater.checkForUpdate', () {
    test('uses /releases/latest on Stable channel and reports up-to-date when equal', () async {
      Uri? requestedUri;
      final client = MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode({
            'tag_name': 'v1.0.2',
            'name': 'Evoru v1.0.2',
            'draft': false,
            'prerelease': false,
            'body': 'Stable release',
            'html_url': 'https://github.com/Starcksplay/Evoru/releases/tag/v1.0.2',
            'assets': [
              {
                'name': 'Evoru-1.0.2-arm64-release.apk',
                'browser_download_url': 'https://example.com/102.apk',
                'size': 60000000,
              },
            ],
          }),
          200,
        );
      });

      final result = await EvoruUpdater.checkForUpdate(
        includeBeta: false,
        isBetaBuild: false,
        currentVersion: '1.0.2',
        client: client,
      );

      expect(requestedUri, EvoruUpdater.stableReleaseUri);
      expect(result.updateAvailable, isFalse);
      expect(result.latestRelease?.tagName, 'v1.0.2');
    });

    Map<String, dynamic> releaseJson(
      String tag, {
      required bool prerelease,
      required String apkName,
    }) {
      return {
        'tag_name': tag,
        'name': 'Evoru $tag',
        'draft': false,
        'prerelease': prerelease,
        'body': 'Notes',
        'html_url': 'https://github.com/Starcksplay/Evoru/releases/tag/$tag',
        'assets': [
          {
            'name': apkName,
            'browser_download_url': 'https://example.com/$apkName',
            'size': 61000000,
          },
        ],
      };
    }

    test('beta build without flag or setting sees newer beta', () async {
      Uri? requestedUri;
      final client = MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode([
            releaseJson(
              'v1.1.0-beta.22',
              prerelease: true,
              apkName: 'Evoru-1.1.0-beta.22-beta-arm64-release.apk',
            ),
            releaseJson(
              'v1.0.2',
              prerelease: false,
              apkName: 'Evoru-1.0.2-arm64-release.apk',
            ),
          ]),
          200,
        );
      });

      final result = await EvoruUpdater.checkForUpdate(
        includeBeta: false,
        isBetaBuild: false,
        currentVersion: '1.1.0-beta.21',
        client: client,
      );

      expect(requestedUri, EvoruUpdater.allReleasesUri);
      expect(result.includeBeta, isTrue);
      expect(result.updateAvailable, isTrue);
      expect(result.latestRelease?.tagName, 'v1.1.0-beta.22');
    });

    test('beta build sees newer stable 1.1.0', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode([
            releaseJson(
              'v1.1.0',
              prerelease: false,
              apkName: 'Evoru-1.1.0-arm64-release.apk',
            ),
            releaseJson(
              'v1.1.0-beta.21',
              prerelease: true,
              apkName: 'Evoru-1.1.0-beta.21-beta-arm64-release.apk',
            ),
          ]),
          200,
        );
      });

      final result = await EvoruUpdater.checkForUpdate(
        includeBeta: false,
        isBetaBuild: false,
        currentVersion: '1.1.0-beta.21',
        client: client,
      );

      expect(result.updateAvailable, isTrue);
      expect(result.latestRelease?.tagName, 'v1.1.0');
      expect(result.latestRelease?.prerelease, isFalse);
    });

    test('stable build with beta setting on sees newer beta', () async {
      Uri? requestedUri;
      final client = MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode([
            releaseJson(
              'v1.2.0-beta.1',
              prerelease: true,
              apkName: 'Evoru-1.2.0-beta.1-beta-arm64-release.apk',
            ),
            releaseJson(
              'v1.1.0',
              prerelease: false,
              apkName: 'Evoru-1.1.0-arm64-release.apk',
            ),
          ]),
          200,
        );
      });

      final result = await EvoruUpdater.checkForUpdate(
        includeBeta: true,
        isBetaBuild: false,
        currentVersion: '1.1.0',
        client: client,
      );

      expect(requestedUri, EvoruUpdater.allReleasesUri);
      expect(result.includeBeta, isTrue);
      expect(result.updateAvailable, isTrue);
      expect(result.latestRelease?.tagName, 'v1.2.0-beta.1');
    });

    test('stable build with beta setting off only sees stable', () async {
      Uri? requestedUri;
      final client = MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode(
            releaseJson(
              'v1.1.0',
              prerelease: false,
              apkName: 'Evoru-1.1.0-arm64-release.apk',
            ),
          ),
          200,
        );
      });

      final result = await EvoruUpdater.checkForUpdate(
        includeBeta: false,
        isBetaBuild: false,
        currentVersion: '1.1.0',
        client: client,
      );

      expect(requestedUri, EvoruUpdater.stableReleaseUri);
      expect(result.includeBeta, isFalse);
      expect(result.updateAvailable, isFalse);
    });

    test('Beta build with includeBeta=true uses /releases?per_page=30 and detects newer prerelease', () async {
      Uri? requestedUri;
      final client = MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode([
            {
              'tag_name': 'v1.1.0-beta.1',
              'name': 'Evoru v1.1.0 Beta 1',
              'draft': false,
              'prerelease': true,
              'body': 'Beta features',
              'html_url': 'https://github.com/Starcksplay/Evoru/releases/tag/v1.1.0-beta.1',
              'assets': [
                {
                  'name': 'Evoru-1.1.0-beta.1-arm64-release.apk',
                  'browser_download_url': 'https://example.com/beta1.apk',
                  'size': 61000000,
                },
              ],
            },
          ]),
          200,
        );
      });

      final result = await EvoruUpdater.checkForUpdate(
        includeBeta: true,
        isBetaBuild: true,
        currentVersion: '1.0.2',
        client: client,
      );

      expect(requestedUri, EvoruUpdater.allReleasesUri);
      expect(result.includeBeta, isTrue);
      expect(result.updateAvailable, isTrue);
      expect(result.latestRelease?.tagName, 'v1.1.0-beta.1');
      expect(result.latestRelease?.prerelease, isTrue);
      expect(result.latestRelease?.apkAsset.isBetaApk, isTrue);
    });
  });

  group('Silent startup check & dismissed tag', () {
    test('shouldRunSilentCheck enforces 6-hour interval', () {
      final now = DateTime.utc(2026, 12, 30, 12, 0);
      expect(EvoruUpdater.shouldRunSilentCheck(lastCheckMs: 0, now: now), isTrue);

      final fiveHoursAgo = now.subtract(const Duration(hours: 5)).millisecondsSinceEpoch;
      expect(
        EvoruUpdater.shouldRunSilentCheck(lastCheckMs: fiveHoursAgo, now: now),
        isFalse,
      );

      final sixHoursAgo = now.subtract(const Duration(hours: 6)).millisecondsSinceEpoch;
      expect(
        EvoruUpdater.shouldRunSilentCheck(lastCheckMs: sixHoursAgo, now: now),
        isTrue,
      );
    });

    test('shouldShowAutoPopup suppresses dismissed tag but shows newer tag', () {
      final release110 = EvoruReleaseInfo(
        tagName: 'v1.1.0',
        version: EvoruSemVer.tryParse('1.1.0')!,
        name: 'v1.1.0',
        body: 'Notes',
        htmlUrl: 'https://github.com/Starcksplay/Evoru/releases/tag/v1.1.0',
        prerelease: false,
        draft: false,
        apkAsset: const EvoruReleaseAsset(
          name: 'Evoru-1.1.0-arm64-release.apk',
          downloadUrl: 'https://example.com/110.apk',
          size: 61000000,
        ),
      );
      final result = EvoruUpdateCheckResult(
        installedVersion: '1.0.2',
        latestRelease: release110,
        updateAvailable: true,
        includeBeta: false,
      );

      expect(
        EvoruUpdater.shouldShowAutoPopup(result: result, dismissedTag: ''),
        isTrue,
      );
      expect(
        EvoruUpdater.shouldShowAutoPopup(result: result, dismissedTag: 'v1.1.0'),
        isFalse,
      );
      expect(
        EvoruUpdater.shouldShowAutoPopup(result: result, dismissedTag: 'v1.0.3'),
        isTrue,
      );
    });

    test('checkForUpdateSilently respects 6h throttle, swallows errors, and updates pendingUpdate', () async {
      EvoruUpdater.pendingUpdate.value = null;
      final now = DateTime.utc(2026, 12, 30, 12, 0);
      var networkCalls = 0;

      final client = MockClient((request) async {
        networkCalls++;
        return http.Response(
          jsonEncode({
            'tag_name': 'v1.1.0',
            'name': 'Evoru v1.1.0',
            'draft': false,
            'prerelease': false,
            'body': 'Update notes',
            'html_url': 'https://github.com/Starcksplay/Evoru/releases/tag/v1.1.0',
            'assets': [
              {
                'name': 'Evoru-1.1.0-arm64-release.apk',
                'browser_download_url': 'https://example.com/110.apk',
                'size': 61000000,
              },
            ],
          }),
          200,
        );
      });

      // Within 6 hours -> skipped without hitting network
      final skipped = await EvoruUpdater.checkForUpdateSilently(
        includeBeta: false,
        isBetaBuild: false,
        lastCheckMs: now.subtract(const Duration(hours: 2)).millisecondsSinceEpoch,
        now: now,
        currentVersion: '1.0.2',
        client: client,
      );
      expect(skipped, isNull);
      expect(networkCalls, 0);

      // After 6 hours -> runs and sets pendingUpdate
      final res = await EvoruUpdater.checkForUpdateSilently(
        includeBeta: false,
        isBetaBuild: false,
        lastCheckMs: now.subtract(const Duration(hours: 7)).millisecondsSinceEpoch,
        now: now,
        currentVersion: '1.0.2',
        client: client,
      );
      expect(res, isNotNull);
      expect(res!.updateAvailable, isTrue);
      expect(networkCalls, 1);
      expect(EvoruUpdater.pendingUpdate.value?.tagName, 'v1.1.0');

      // Network failure -> returns null without throwing
      final failingClient = MockClient((_) async => http.Response('error', 500));
      final failed = await EvoruUpdater.checkForUpdateSilently(
        includeBeta: false,
        isBetaBuild: false,
        lastCheckMs: 0,
        now: now,
        currentVersion: '1.0.2',
        client: failingClient,
      );
      expect(failed, isNull);
      EvoruUpdater.pendingUpdate.value = null;
    });
  });
}
