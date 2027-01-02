import 'dart:async';
import 'dart:io';

import 'package:args/args.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_sharing_intent/flutter_sharing_intent.dart';
import 'package:flutter_sharing_intent/model/sharing_file.dart';
import 'package:go_router/go_router.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:onyxsdk_pen/onyxsdk_pen.dart';
import 'package:path/path.dart' as p;
import 'package:path_to_regexp/path_to_regexp.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:printing/printing.dart';
import 'package:saber/components/canvas/pencil_shader.dart';
import 'package:saber/components/theming/dynamic_material_app.dart';
import 'package:saber/data/drive/drive_backup_service.dart';
import 'package:saber/data/editor/sdocx_importer.dart';
import 'package:saber/data/editor/sdocx_reader.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/file_manager/note_position_service.dart';
import 'package:saber/data/file_manager/trash_service.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/routes.dart';
import 'package:saber/data/sentry/sentry_init.dart';
import 'package:saber/data/tools/stroke_properties.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:saber/pages/editor/editor.dart';
import 'package:saber/pages/home/home.dart';
import 'package:saber/pages/logs.dart';
import 'package:window_manager/window_manager.dart';
import 'package:worker_manager/worker_manager.dart';
import 'package:yaru/yaru.dart';

Future<void> main(List<String> args) async {
  /// To set the flavor config e.g. for the Play Store, use:
  /// flutter build \
  ///   --dart-define=FLAVOR="Google Play" \
  ///   --dart-define=APP_STORE="Google Play" \
  ///   --dart-define=UPDATE_CHECK="false"
  FlavorConfig.setupFromEnvironment();

  await initSentry(() => appRunner(args));
}

Future<void> appRunner(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  final parser = ArgParser()..addFlag('verbose', abbr: 'v', negatable: false);
  bool verbose = false;
  try {
    verbose = parser.parse(args).flag('verbose');
  } on ArgParserException {
    verbose = false;
  }

  Logger.root.level = (kDebugMode || verbose)
      ? Level.INFO
      : Level.WARNING;
  Logger.root.onRecord.listen((record) {
    logsHistory.add(record);

    if (!isSentryEnabled) {
      // ignore: avoid_print
      print('${record.level.name}: ${record.loggerName}: ${record.message}');
    }
  });

  // For some reason, logging errors breaks hot reload while debugging.
  if (!kDebugMode && !isSentryEnabled) {
    final errorLogger = Logger('ErrorLogger');
    FlutterError.onError = (details) {
      errorLogger.severe(
        details.exceptionAsString(),
        details.exception,
        details.stack,
      );
      FlutterError.presentError(details);
    };
    PlatformDispatcher.instance.onError = (error, stackTrace) {
      errorLogger.severe(error.toString(), error, stackTrace);
      // Returns false in debug mode so the error is printed to stderr
      return !kDebugMode;
    };
  }

  StrokeOptionsExtension.setDefaults();
  Stows.markAsOnMainIsolate();

  await Future.wait([
    stows.customDataDir.waitUntilRead().then((_) => FileManager.init()),
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS)
      windowManager.ensureInitialized(),
    workerManager.init(
      // Keep 1 isolate to minimize RAM footprint on 4 GB tablets
      isolatesCount: 1,
    ),
    if (DynamicMaterialApp.useYaruTitlebar)
      YaruWindowTitleBar.ensureInitialized(),
    stows.locale.waitUntilRead(),
    PencilShader.init().catchError((Object e) {
      Logger('main').warning('PencilShader.init failed: $e');
    }),
    Printing.info().then((info) {
      Editor.canRasterPdf = info.canRaster;
    }).catchError((Object e) {
      Logger('main').warning('Printing.info failed: $e');
    }),
    OnyxSdkPenArea.init().catchError((Object e) {
      Logger('main').warning('OnyxSdkPenArea.init failed: $e');
      return false;
    }),
  ]);

  setLocale();
  stows.locale.addListener(setLocale);
  stows.customDataDir.addListener(FileManager.migrateDataDir);
  pdfrxFlutterInitialize();

  LicenseRegistry.addLicense(() async* {
    for (final licenseFile in const [
      'assets/google_fonts/Atkinson_Hyperlegible_Next/OFL.txt',
      'assets/google_fonts/Dekko/OFL.txt',
      'assets/google_fonts/Fira_Mono/OFL.txt',
      'assets/google_fonts/Neucha/OFL.txt',
    ]) {
      final license = await rootBundle.loadString(licenseFile);
      yield LicenseEntryWithLineBreaks(const ['google_fonts'], license);
    }
  });

  runApp(SentryWidget(child: TranslationProvider(child: const App())));
  unawaited(NotePositionService.instance.ensureLoaded());
  unawaited(TrashService.instance.initAndCleanup());
  unawaited(DriveBackupService.instance.runStartupCheckIfDue());
}

void setLocale() {
  if (stows.locale.value.isNotEmpty &&
      AppLocaleUtils.supportedLocalesRaw.contains(stows.locale.value)) {
    LocaleSettings.setLocaleRaw(stows.locale.value);
  } else {
    LocaleSettings.useDeviceLocale();
  }
}

class const App({super.key}) extends StatefulWidget {
  static final log = Logger('App');
  static var openedFromExternalIntent = false;

  static String initialLocation = pathToFunction(RoutePaths.home)({
    'subpage': HomePage.recentSubpage,
  });
  static final _router = GoRouter(
    initialLocation: initialLocation,
    routes: <GoRoute>[
      GoRoute(path: '/', redirect: (context, state) => initialLocation),
      GoRoute(
        path: RoutePaths.home,
        builder: (context, state) => HomePage(
          subpage: state.pathParameters['subpage'] ?? HomePage.recentSubpage,
          path: state.uri.queryParameters['path'],
        ),
      ),
      GoRoute(
        path: RoutePaths.edit,
        builder: (context, state) => Editor(
          path: state.uri.queryParameters['path'],
          pdfPath: state.uri.queryParameters['pdfPath'],
        ),
      ),
      GoRoute(
        path: RoutePaths.logs,
        builder: (context, state) => const LogsPage(),
      ),
      GoRoute(
        path: RoutePaths.trash,
        redirect: (context, state) => pathToFunction(RoutePaths.home)({
          'subpage': HomePage.trashSubpage,
        }),
      ),
    ],
  );

  static void openFile(SharedFile file) async {
    final filePath = file.value;
    if (file.type != SharedMediaType.FILE || filePath == null) return;
    openedFromExternalIntent = true;
    log.info('Opening file: (${file.type}) $filePath');

    var extension = p.extension(filePath).toLowerCase();
    if (extension.isEmpty) {
      // Some Android share intents strip file extensions on cached URIs.
      // Sniff ZIP header + note.note marker before falling back to `.sbn2`.
      try {
        final headerBytes = await File(filePath).readAsBytes();
        if (SdocxReader.looksLikeZip(headerBytes)) {
          try {
            SdocxReader.parse(headerBytes);
            extension = '.sdocx';
          } on SdocxImportException catch (e) {
            if (e.error != SdocxImportError.notSdocx) {
              extension = '.sdocx';
            }
          }
        }
      } catch (_) {}
      if (extension.isEmpty) {
        extension = '.sbn2';
      }
    }

    if (extension == '.sdocx') {
      try {
        final path = await FileManager.importFile(
          filePath,
          null,
          extension: '.sdocx',
        );
        if (path == null) return;

        // allow file to finish writing
        await Future.delayed(const Duration(milliseconds: 100));

        _router.push(RoutePaths.editFilePath(path));
      } on SdocxImportException catch (e) {
        log.warning('openFile: failed to import .sdocx: $e');
        final ctx = _router.routerDelegate.navigatorKey.currentContext;
        if (ctx != null && ctx.mounted) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(content: Text(SdocxImporter.localizedErrorMessage(e.error))),
          );
        }
      } catch (e, st) {
        log.warning('openFile: unexpected error importing .sdocx: $e', e, st);
      }
    } else if (extension == '.sbn' || extension == '.sbn2' || extension == '.sba') {
      final path = await FileManager.importFile(
        filePath,
        null,
        extension: extension,
      );
      if (path == null) return;

      // allow file to finish writing
      await Future.delayed(const Duration(milliseconds: 100));

      _router.push(RoutePaths.editFilePath(path));
    } else if (extension == '.pdf' && Editor.canRasterPdf) {
      final fileNameWithoutExtension = p.basenameWithoutExtension(filePath);
      final sbnFilePath = await FileManager.suffixFilePathToMakeItUnique(
        '/$fileNameWithoutExtension',
      );
      _router.push(RoutePaths.editImportPdf(sbnFilePath, filePath));
    } else {
      log.warning('openFile: Unsupported file type: $extension');
    }
  }

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  StreamSubscription? _intentDataStreamSubscription;

  @override
  void initState() {
    setupSharingIntent();
    super.initState();
  }

  void setupSharingIntent() {
    if (Platform.isAndroid || Platform.isIOS) {
      // for files opened while the app is closed
      FlutterSharingIntent.instance.getInitialSharing().then((
        List<SharedFile> files,
      ) {
        if (files.isNotEmpty) {
          App.openedFromExternalIntent = true;
        }
        for (final file in files) {
          App.openFile(file);
        }
      });

      // for files opened while the app is open
      final stream = FlutterSharingIntent.instance.getMediaStream();
      _intentDataStreamSubscription = stream.listen((List<SharedFile> files) {
        for (final file in files) {
          App.openFile(file);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DynamicMaterialApp(title: 'Evoru', router: App._router);
  }

  @override
  void dispose() {
    _intentDataStreamSubscription?.cancel();
    super.dispose();
  }
}
