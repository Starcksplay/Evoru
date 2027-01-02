import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:saber/components/theming/saber_theme.dart';
import 'package:saber/components/whiteboard/infinite_whiteboard.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/file_manager/trash_service.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/i18n/evoru_extra_strings.dart';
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

  group('QA beta.33 Commit A: AMOLED app bar, Trash folder icon & retention', () {
    testWidgets(
      'AMOLED theme transition keeps SliverAppBar strictly opaque at every frame while scrolled',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final prevPureDark = stows.pureDarkMode.value;
        stows.pureDarkMode.value = false;
        addTearDown(() => stows.pureDarkMode.value = prevPureDark);

        Widget buildThemedApp() => TranslationProvider(
          child: ValueListenableBuilder<bool>(
            valueListenable: stows.pureDarkMode,
            builder: (context, _, _) {
              final darkTheme = SaberTheme.createThemeFromSeed(
                Colors.blue,
                Brightness.dark,
                TargetPlatform.android,
              );
              return MaterialApp(
                themeMode: ThemeMode.dark,
                darkTheme: darkTheme,
                localizationsDelegates:
                    FlutterQuillLocalizations.localizationsDelegates,
                supportedLocales: const [Locale('en'), Locale('es')],
                home: const SettingsPage(),
              );
            },
          ),
        );

        await tester.pumpWidget(buildThemedApp());
        await tester.pumpAndSettle();

        // Scroll SettingsPage down so SliverAppBar is pinned & scrolled under
        await tester.drag(
          find.byType(CustomScrollView),
          const Offset(0, -400),
        );
        await tester.pumpAndSettle();

        // Toggle AMOLED ON and inspect mid-transition frames
        stows.pureDarkMode.value = true;
        for (final stepMs in [1, 30, 80, 150, 250]) {
          await tester.pump(Duration(milliseconds: stepMs));
          final appBar = tester.widget<SliverAppBar>(find.byType(SliverAppBar));
          expect(appBar.backgroundColor, isNotNull);
          expect(appBar.backgroundColor!.a, equals(1.0));
          expect(appBar.surfaceTintColor, equals(Colors.transparent));
          final theme = Theme.of(
            tester.element(find.byType(SliverAppBar)),
          );
          expect(theme.appBarTheme.backgroundColor, isNotNull);
          expect(theme.appBarTheme.backgroundColor!.a, equals(1.0));
        }

        final finalAppBar = tester.widget<SliverAppBar>(
          find.byType(SliverAppBar),
        );
        expect(finalAppBar.backgroundColor, equals(Colors.black));
      },
    );

    testWidgets(
      'TrashPage renders folder icon for trashed folders, file icon for notes, and honors retention banner',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final prevRetention = stows.trashRetentionDays.value;
        stows.trashRetentionDays.value = 14;
        try {
          await tester.runAsync(() async {
            await TrashService.instance.emptyTrash();

            // Create a folder with a note and a standalone note, then trash both
            final folderDir = Directory(
              p.join(FileManager.documentsDirectory, 'QAFolder'),
            );
            await folderDir.create(recursive: true);
            final noteInFolder = File(p.join(folderDir.path, 'Inside.sbn2'));
            await noteInFolder.writeAsBytes(const [1, 2, 3, 4]);
            final standalone = File(
              p.join(FileManager.documentsDirectory, 'Standalone.sbn2'),
            );
            await standalone.writeAsBytes(const [5, 6, 7, 8]);

            final trashedFolder = await TrashService.instance
                .moveFolderNotesToTrash('/QAFolder');
            expect(trashedFolder.length, 1);
            expect(trashedFolder.first.isFolderEntry, isTrue);
            expect(trashedFolder.first.folderNotes.length, 1);

            final trashedNote = await TrashService.instance.moveToTrash(
              '/Standalone.sbn2',
            );
            expect(trashedNote, isNotNull);
            expect(trashedNote!.isFolderEntry, isFalse);
          });

          await tester.pumpWidget(_wrapScreen(const TrashPage()));
          await tester.pump(const Duration(milliseconds: 200));

          expect(find.byIcon(Icons.folder_outlined), findsOneWidget);
          expect(find.byIcon(Icons.description_outlined), findsOneWidget);
          expect(find.text(EvoruExtraStrings.trashBanner(14)), findsOneWidget);

          // Switch retention to Never (0) and verify banner updates dynamically
          stows.trashRetentionDays.value = 0;
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text(EvoruExtraStrings.trashBanner(0)), findsOneWidget);
          expect(
            find.textContaining(EvoruExtraStrings.trashNeverExpires),
            findsNWidgets(2),
          );
        } finally {
          stows.trashRetentionDays.value = prevRetention;
          await tester.runAsync(() => TrashService.instance.emptyTrash());
        }
      },
    );

    test('TrashService auto-purge strictly honors retention days and Never (0)', () async {
      final prevRetention = stows.trashRetentionDays.value;
      addTearDown(() async {
        stows.trashRetentionDays.value = prevRetention;
        await TrashService.instance.emptyTrash();
      });

      final now = DateTime.utc(2026, 5, 1);
      final oldItem = TrashedNote(
        id: 'old_1',
        originalPath: '/Old.sbn2',
        name: 'Old',
        originalFolder: '/',
        deletedAt: now.subtract(const Duration(days: 20)),
      );
      expect(oldItem.isExpiredFor(7, now: now), isTrue);
      expect(oldItem.isExpiredFor(14, now: now), isTrue);
      expect(oldItem.isExpiredFor(30, now: now), isFalse);
      expect(oldItem.isExpiredFor(60, now: now), isFalse);
      expect(oldItem.isExpiredFor(0, now: now), isFalse);
      expect(oldItem.daysRemainingFor(0, now: now), equals(-1));
      expect(oldItem.daysRemainingFor(30, now: now), equals(10));

      // Verify cleanupExpired does not delete when retention is 0 (Never)
      await TrashService.instance.emptyTrash();
      final f = File(p.join(FileManager.documentsDirectory, 'RetainMe.sbn2'));
      await f.writeAsBytes(const [9, 8, 7]);
      await TrashService.instance.moveToTrash('/RetainMe.sbn2');
      stows.trashRetentionDays.value = 0;
      final purgedWhenNever = await TrashService.instance.cleanupExpired(
        now: DateTime.now().toUtc().add(const Duration(days: 365)),
      );
      expect(purgedWhenNever, 0);
      expect(TrashService.instance.count, 1);

      // Verify cleanupExpired purges when retention is 7 days and 10 days passed
      stows.trashRetentionDays.value = 7;
      final purgedWhen7d = await TrashService.instance.cleanupExpired(
        now: DateTime.now().toUtc().add(const Duration(days: 10)),
      );
      expect(purgedWhen7d, 1);
      expect(TrashService.instance.count, 0);
    });
  });
}
