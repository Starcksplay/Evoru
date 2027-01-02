import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/data/drive/drive_backup_service.dart';
import 'package:saber/data/editor/editor_core_info.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/prefs.dart';
import 'package:sbn/has_size.dart';
import 'package:sbn/read_only_reason.dart';
import 'package:sbn/tool_id.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempRoot;

  setUpAll(FlavorConfig.setup);

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('evoru_phase7_');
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
  });

  tearDown(() async {
    if (tempRoot.existsSync()) {
      await tempRoot.delete(recursive: true);
    }
  });

  group('DriveBackupService transient retry & non-retry policy', () {
    test(
      'retries transient 429 and 503 responses with exponential backoff and succeeds',
      () async {
        var uploadAttempts = 0;
        final recordedDelays = <Duration>[];

        final client = MockClient((http.Request req) async {
          final path = req.url.path;
          // Folder lookup returns existing Evoru_Backup
          if (req.method == 'GET' && path.endsWith('/drive/v3/files')) {
            final q = req.url.queryParameters['q'] ?? '';
            if (q.contains("name='Evoru_Backup'")) {
              return http.Response(
                jsonEncode({
                  'files': [
                    {'id': 'root_1', 'name': 'Evoru_Backup'},
                  ],
                }),
                200,
              );
            }
            return http.Response(jsonEncode({'files': const []}), 200);
          }

          // Multipart upload fails with 429, then 503, then succeeds with 200
          if (req.method == 'POST' && path.endsWith('/upload/drive/v3/files')) {
            uploadAttempts++;
            if (uploadAttempts == 1) {
              return http.Response('rate limited', 429);
            }
            if (uploadAttempts == 2) {
              return http.Response('service unavailable', 503);
            }
            return http.Response(
              jsonEncode({'id': 'file_1', 'md5Checksum': 'abc'}),
              200,
            );
          }

          return http.Response('ok', 200);
        });

        final service = DriveBackupService.forTesting(
          httpClient: client,
          authHeadersProvider: ({required bool interactive}) async => const {
            'Authorization': 'Bearer fake',
          },
          networkCheck: ({required bool checkWifiSetting}) async => true,
          retryDelayOverride: (d) async => recordedDelays.add(d),
        );

        await FileManager.writeFile(
          '/RetryNote.sbn2',
          utf8.encode('retry-payload'),
          awaitWrite: true,
          alsoUpload: false,
        );

        final res = await service.backupAll(interactive: true);
        expect(res.uploaded, 1);
        expect(res.failed, 0);
        expect(uploadAttempts, 3);
        expect(recordedDelays, hasLength(2));
        expect(
          recordedDelays[1].inMilliseconds,
          greaterThan(recordedDelays[0].inMilliseconds ~/ 2),
        );
      },
    );

    test(
      'retries transient TimeoutException / ClientException and recovers',
      () async {
        var listAttempts = 0;
        final client = MockClient((http.Request req) async {
          if (req.method == 'GET' && req.url.path.endsWith('/drive/v3/files')) {
            listAttempts++;
            if (listAttempts == 1) {
              throw TimeoutException('simulated timeout');
            }
            if (listAttempts == 2) {
              throw http.ClientException('simulated socket reset');
            }
            final q = req.url.queryParameters['q'] ?? '';
            if (q.contains("name='Evoru_Backup'")) {
              return http.Response(
                jsonEncode({
                  'files': [
                    {'id': 'root_1', 'name': 'Evoru_Backup'},
                  ],
                }),
                200,
              );
            }
            return http.Response(jsonEncode({'files': const []}), 200);
          }
          return http.Response(jsonEncode({'files': const []}), 200);
        });

        final service = DriveBackupService.forTesting(
          httpClient: client,
          authHeadersProvider: ({required bool interactive}) async => const {
            'Authorization': 'Bearer fake',
          },
          networkCheck: ({required bool checkWifiSetting}) async => true,
          retryDelayOverride: (_) async {},
        );

        final res = await service.backupAll(interactive: true);
        expect(res.failed, 0);
        expect(listAttempts, greaterThanOrEqualTo(3));
      },
    );

    test(
      'NEVER retries 401 Unauthorized or 404 Not Found',
      () async {
        var auth401Calls = 0;
        final client401 = MockClient((http.Request req) async {
          auth401Calls++;
          return http.Response('unauthorized', 401);
        });

        final service401 = DriveBackupService.forTesting(
          httpClient: client401,
          authHeadersProvider: ({required bool interactive}) async => const {
            'Authorization': 'Bearer expired',
          },
          networkCheck: ({required bool checkWifiSetting}) async => true,
          retryDelayOverride: (_) async {},
        );

        await service401.backupAll(interactive: true);
        expect(service401.sessionExpired, isTrue);
        expect(auth401Calls, 1, reason: '401 must never be retried');

        // 404 on trashRemoteFile must return immediately on 1st attempt
        var trash404Calls = 0;
        final client404 = MockClient((http.Request req) async {
          trash404Calls++;
          return http.Response('not found', 404);
        });
        stows.driveTrashOnLocalDelete.value = true;
        final service404 = DriveBackupService.forTesting(
          httpClient: client404,
          authHeadersProvider: ({required bool interactive}) async => const {
            'Authorization': 'Bearer ok',
          },
          networkCheck: ({required bool checkWifiSetting}) async => true,
          retryDelayOverride: (_) async {},
        );
        await service404.trashRemoteFile('missing_id');
        expect(trash404Calls, 1, reason: '404 must never be retried');
      },
    );
  });

  group('Corrupt / truncated .sbn2 & missing sidecar protection', () {
    test(
      'automatically recovers from .bak when primary .sbn2 is truncated and quarantines corrupt file',
      () async {
        // Create a valid note and write it twice so .sbn2.bak holds valid bytes
        final core = EditorCoreInfo(filePath: '/recover_me');
        final page = EditorPage();
        final stroke = Stroke(
          color: const Color(0xFF000000),
          pressureEnabled: false,
          options: StrokeOptions(size: 4),
          pageIndex: 0,
          page: const HasSize(EditorPage.defaultSize),
          toolId: ToolId.fountainPen,
        )..addPoint(const Offset(10, 10), null)
          ..addPoint(const Offset(80, 80), null);
        page.insertStroke(stroke);
        core.pages.add(page);
        final (validBson, _) = core.saveToBinary(currentPageIndex: 0);
        core.dispose();

        // Write valid note twice -> .sbn2.bak is created with validBson
        await FileManager.writeFile(
          '/recover_me.sbn2',
          validBson,
          awaitWrite: true,
          alsoUpload: false,
        );
        await FileManager.writeFile(
          '/recover_me.sbn2',
          validBson,
          awaitWrite: true,
          alsoUpload: false,
        );

        // Now corrupt/truncate primary .sbn2 directly on disk
        final mainFile = FileManager.getFile('/recover_me.sbn2');
        await mainFile.writeAsBytes(validBson.sublist(0, 12), flush: true);

        final loaded = await EditorCoreInfo.loadFromFilePath('/recover_me');
        addTearDown(loaded.dispose);
        expect(loaded.readOnlyReason, isNull);
        expect(loaded.pages.first.strokes, hasLength(1));
        expect(File('${mainFile.path}.corrupt').existsSync(), isTrue);
      },
    );

    test(
      'returns ReadOnlyReason.corrupted for truncated .sbn2 with no .bak and malformed JSON',
      () async {
        // Truncated BSON with no .bak
        final badFile = FileManager.getFile('/broken_no_bak.sbn2');
        await badFile.parent.create(recursive: true);
        await badFile.writeAsBytes(const [0xFF, 0x00, 0x01, 0x02], flush: true);

        final loadedBad = await EditorCoreInfo.loadFromFilePath(
          '/broken_no_bak',
        );
        addTearDown(loadedBad.dispose);
        expect(loadedBad.readOnlyReason, ReadOnlyReason.corrupted);

        // Malformed JSON string
        final malformed = await EditorCoreInfo.loadFromFileContents(
          jsonString: '{not valid json',
          path: '/malformed',
          onlyFirstPage: false,
        );
        addTearDown(malformed.dispose);
        expect(malformed.readOnlyReason, ReadOnlyReason.corrupted);

        // Unexpected root JSON type (string instead of Map/List)
        final wrongRoot = await EditorCoreInfo.loadFromFileContents(
          jsonString: '"just a string"',
          path: '/wrong_root',
          onlyFirstPage: false,
        );
        addTearDown(wrongRoot.dispose);
        expect(wrongRoot.readOnlyReason, ReadOnlyReason.corrupted);

        // Unexpected field types inside a JSON Map -> degrades gracefully without crashing
        final weirdFields = EditorCoreInfo.fromJson(
          {
            'v': '19',
            'ni': 'bad',
            'b': 'not-a-color',
            'l': 'not-int',
            'z': ['not-a-page-map', 123],
          },
          filePath: '/weird_fields',
          onlyFirstPage: false,
        );
        addTearDown(weirdFields.dispose);
        expect(weirdFields.backgroundColor, isNull);
        expect(weirdFields.pages, isNotEmpty);
      },
    );

    test(
      'tolerates missing sidecar (.sbn2.0) without throwing during note load or PngEditorImage.firstLoad',
      () async {
        final core = EditorCoreInfo.fromJson(
          {
            'v': EditorCoreInfo.sbnVersion,
            'ni': 1,
            'z': [
              {
                'w': 1000.0,
                'h': 1400.0,
                's': const <dynamic>[],
                'i': [
                  {
                    'id': 0,
                    'e': '.png',
                    'a': 0, // points to missing /missing_sidecar.sbn2.0
                    'i': 0,
                    'x': 20.0,
                    'y': 20.0,
                    'w': 100.0,
                    'h': 80.0,
                  },
                ],
              },
            ],
          },
          filePath: '/missing_sidecar',
          onlyFirstPage: false,
        );
        addTearDown(core.dispose);

        expect(core.pages.first.images, hasLength(1));
        final img = core.pages.first.images.first as PngEditorImage;
        // Must NOT throw PathNotFoundException!
        await img.firstLoad();
        expect(img.naturalSize.width, greaterThan(0));
        expect(img.naturalSize.height, greaterThan(0));
      },
    );
  });
}
