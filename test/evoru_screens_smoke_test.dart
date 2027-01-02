import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:saber/components/whiteboard/infinite_whiteboard.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:saber/pages/editor/editor.dart';
import 'package:saber/pages/home/browse.dart';
import 'package:saber/pages/home/settings.dart';
import 'package:saber/pages/home/trash.dart';

Widget _wrapScreen(Widget child) {
  return TranslationProvider(
    child: MaterialApp(
      localizationsDelegates: FlutterQuillLocalizations.localizationsDelegates,
      supportedLocales: const [Locale('en'), Locale('es')],
      home: MediaQuery(
        data: const MediaQueryData(size: Size(1024, 768)),
        child: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempRoot;

  setUpAll(() async {
    FlavorConfig.setup();
    tempRoot = await Directory.systemTemp.createTemp('evoru_smoke_');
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
  });

  tearDownAll(() async {
    BrowsePage.overrideChildren = null;
    if (tempRoot.existsSync()) {
      await tempRoot.delete(recursive: true);
    }
  });

  group('Evoru core screens mount & clean dispose smoke tests', () {
    testWidgets('BrowsePage mounts and disposes without overflow or error', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      BrowsePage.overrideChildren = DirectoryChildren(
        const ['Math', 'Physics'],
        const ['/Welcome'],
      );
      addTearDown(() => BrowsePage.overrideChildren = null);

      await tester.pumpWidget(_wrapScreen(const BrowsePage()));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(BrowsePage), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Clean unmount
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    });

    testWidgets('SettingsPage mounts and disposes without overflow or error', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_wrapScreen(const SettingsPage()));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    });

    testWidgets('TrashPage mounts and disposes without overflow or error', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_wrapScreen(const TrashPage()));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(TrashPage), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'InfiniteWhiteboard mounts and disposes without overflow or dangling timers',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final zoomNotifier = ValueNotifier<double>(1.0);
        addTearDown(zoomNotifier.dispose);

        await tester.pumpWidget(
          _wrapScreen(InfiniteWhiteboard(zoomNotifier: zoomNotifier)),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byType(InfiniteWhiteboard), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 3));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Editor with a blank note mounts and disposes cleanly without dangling timers',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              localizationsDelegates:
                  FlutterQuillLocalizations.localizationsDelegates,
              supportedLocales: const [Locale('en'), Locale('es')],
              home: Editor(path: '/smoke_blank_note'),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(Editor), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Clean unmount must cancel 15-min timer & never touch MediaQuery in dispose()
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 2));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
