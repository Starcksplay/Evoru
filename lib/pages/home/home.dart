import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/navbar/responsive_navbar.dart';
import 'package:saber/components/settings/evoru_update_tile.dart';
import 'package:saber/components/theming/dynamic_material_app.dart';
import 'package:saber/data/evoru_build_config.dart';
import 'package:saber/data/evoru_tutorial_logic.dart';
import 'package:saber/data/evoru_updater.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/file_manager/trash_service.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/routes.dart';
import 'package:saber/main.dart';
import 'package:saber/pages/editor/editor.dart';
import 'package:saber/pages/home/browse.dart';
import 'package:saber/pages/home/evoru_tutorial.dart';
import 'package:saber/pages/home/recent_notes.dart';
import 'package:saber/pages/home/settings.dart';
import 'package:saber/pages/home/trash.dart';
import 'package:saber/pages/home/whiteboard.dart';

class HomePage extends StatefulWidget {
  const new({super.key, required this.subpage, required this.path});

  final String subpage;
  final String? path;

  @override
  State<HomePage> createState() => _HomePageState();

  static const recentSubpage = 'recent';
  static const browseSubpage = 'browse';
  static const whiteboardSubpage = 'whiteboard';
  static const trashSubpage = 'trash';
  static const settingsSubpage = 'settings';
  static const List<String> subpages = [
    recentSubpage,
    browseSubpage,
    whiteboardSubpage,
    trashSubpage,
    settingsSubpage,
  ];
}

class _HomePageState extends State<HomePage> {
  static var _hasCheckedAutoOpen = false;
  static var _hasCheckedAutoUpdate = false;
  static var _updateDialogOpen = false;
  Timer? _autoOpenTimer;

  @override
  void initState() {
    DynamicMaterialApp.addFullscreenListener(_setState);
    super.initState();
    _showDialogs();
    _maybeOpenLastNoteOnStartup();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initAutoUpdateCheck();
    });
  }

  Future<void> _initAutoUpdateCheck() async {
    EvoruUpdater.setNotificationTapHandler(_handleOpenFromUpdateNotification);

    if (_hasCheckedAutoUpdate) return;
    _hasCheckedAutoUpdate = true;

    await Future.wait([
      stows.evoruReceiveBetaUpdates.waitUntilRead(),
      stows.evoruAutoUpdateNotifications.waitUntilRead(),
      stows.evoruLastUpdateCheckMs.waitUntilRead(),
      stows.evoruLastDismissedUpdateTag.waitUntilRead(),
    ]);

    final includeBeta = stows.evoruReceiveBetaUpdates.value;
    final notificationsEnabled = stows.evoruAutoUpdateNotifications.value;

    // Configure native Android WorkManager background notifier (non-blocking)
    await EvoruUpdater.configureUpdateNotifier(
      isBetaBuild: kEvoruBetaBuild,
      receiveBetaUpdates: includeBeta,
      enabled: notificationsEnabled,
    );

    final openedFromNotification = await EvoruUpdater.getPendingUpdateAction();
    if (openedFromNotification) {
      await _openUpdateFromNotification(includeBeta: includeBeta);
      return;
    }

    if (!notificationsEnabled) return;

    final result = await EvoruUpdater.checkForUpdateSilently(
      includeBeta: includeBeta,
      lastCheckMs: stows.evoruLastUpdateCheckMs.value,
    );
    if (result == null) return;

    stows.evoruLastUpdateCheckMs.value = DateTime.now().millisecondsSinceEpoch;
    if (!mounted || _updateDialogOpen) return;

    if (EvoruUpdater.shouldShowAutoPopup(
      result: result,
      dismissedTag: stows.evoruLastDismissedUpdateTag.value,
    )) {
      _updateDialogOpen = true;
      try {
        await showEvoruUpdateDialog(
          context,
          release: result.latestRelease!,
          expectedBetaApk: result.includeBeta,
          allowLaterDismiss: true,
        );
      } finally {
        _updateDialogOpen = false;
      }
    }
  }

  void _handleOpenFromUpdateNotification() {
    final includeBeta = stows.evoruReceiveBetaUpdates.value;
    _openUpdateFromNotification(includeBeta: includeBeta);
  }

  Future<void> _openUpdateFromNotification({required bool includeBeta}) async {
    if (_updateDialogOpen || !mounted) return;
    final result = await EvoruUpdater.checkForUpdateSilently(
      includeBeta: includeBeta,
      lastCheckMs: 0,
      force: true,
    );
    if (result == null ||
        !result.updateAvailable ||
        result.latestRelease == null ||
        !mounted ||
        _updateDialogOpen) {
      return;
    }
    stows.evoruLastUpdateCheckMs.value = DateTime.now().millisecondsSinceEpoch;
    _updateDialogOpen = true;
    try {
      await showEvoruUpdateDialog(
        context,
        release: result.latestRelease!,
        expectedBetaApk: result.includeBeta,
        allowLaterDismiss: true,
      );
    } finally {
      _updateDialogOpen = false;
    }
  }

  void _showDialogs() async {
    await null; // initState must be completed before using context
    if (!mounted) return;
    // Evoru v1.1.0 welcome tutorial: once, for new and upgrading users.
    await stows.evoruOnboardingVersionSeen.waitUntilRead();
    if (!mounted || App.openedFromExternalIntent) return;
    if (!evoruShouldShowTutorial(stows.evoruOnboardingVersionSeen.value)) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => const EvoruTutorialPage(),
        fullscreenDialog: true,
      ),
    );
  }

  Future<void> _maybeOpenLastNoteOnStartup() async {
    if (_hasCheckedAutoOpen) return;
    _hasCheckedAutoOpen = true;

    await Future.wait([
      stows.openLastNoteOnStartup.waitUntilRead(),
      stows.lastOpenedNotePath.waitUntilRead(),
      stows.autoOpenInProgress.waitUntilRead(),
    ]);

    // Give external sharing intents a moment to claim startup navigation
    final delayCompleter = Completer<void>();
    _autoOpenTimer?.cancel();
    _autoOpenTimer = Timer(const Duration(milliseconds: 150), () {
      if (!delayCompleter.isCompleted) delayCompleter.complete();
    });
    await delayCompleter.future;
    if (!mounted || App.openedFromExternalIntent) return;
    if (!stows.openLastNoteOnStartup.value) return;

    // Anti-crash-loop protection: if previous auto-open crashed before finishing,
    // clear the flag and stay safely on Home.
    if (stows.autoOpenInProgress.value) {
      stows.autoOpenInProgress.value = false;
      return;
    }

    final lastPath = stows.lastOpenedNotePath.value;
    if (lastPath.isEmpty ||
        lastPath == Whiteboard.filePath ||
        TrashService.isTrashPath(lastPath)) {
      return;
    }

    final exists =
        FileManager.doesFileExist('$lastPath${Editor.extension}') ||
        FileManager.doesFileExist('$lastPath${Editor.extensionOldJson}');
    if (!exists) return;

    stows.autoOpenInProgress.value = true;
    // Push Editor on top of Home so Back always returns cleanly to Home
    if (mounted) {
      context.push(RoutePaths.editFilePath(lastPath));
    }
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.subpage == HomePage.whiteboardSubpage &&
        widget.subpage != HomePage.whiteboardSubpage &&
        DynamicMaterialApp.isFullscreen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            widget.subpage != HomePage.whiteboardSubpage &&
            DynamicMaterialApp.isFullscreen) {
          DynamicMaterialApp.setFullscreen(false, updateSystem: true);
        }
      });
    }
  }

  void _setState() {
    if (mounted) setState(() {});
  }

  Widget get body {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: KeyedSubtree(
        key: ValueKey(widget.subpage),
        child: switch (widget.subpage) {
          HomePage.browseSubpage => BrowsePage(path: widget.path),
          HomePage.whiteboardSubpage => const Whiteboard(),
          HomePage.trashSubpage => const TrashPage(),
          HomePage.settingsSubpage => const SettingsPage(),
          _ => const RecentPage(),
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hideNavbar =
        widget.subpage == HomePage.whiteboardSubpage &&
        DynamicMaterialApp.isFullscreen;

    final selectedIdx = HomePage.subpages.indexOf(widget.subpage);
    return ResponsiveNavbar(
      selectedIndex: selectedIdx < 0 ? 0 : selectedIdx,
      hideNavbar: hideNavbar,
      body: body,
    );
  }

  @override
  void dispose() {
    _autoOpenTimer?.cancel();
    _autoOpenTimer = null;
    EvoruUpdater.setNotificationTapHandler(null);
    DynamicMaterialApp.removeFullscreenListener(_setState);

    super.dispose();
  }
}
