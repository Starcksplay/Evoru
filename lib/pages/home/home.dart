import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/navbar/responsive_navbar.dart';
import 'package:saber/components/theming/dynamic_material_app.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/file_manager/trash_service.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/routes.dart';
import 'package:saber/main.dart';
import 'package:saber/pages/editor/editor.dart';
import 'package:saber/pages/home/browse.dart';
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
  static bool _hasCheckedAutoOpen = false;

  @override
  void initState() {
    DynamicMaterialApp.addFullscreenListener(_setState);
    super.initState();
    _showDialogs();
    _maybeOpenLastNoteOnStartup();
  }

  void _showDialogs() async {
    await null; // initState must be completed before using context
    if (!mounted) return;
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
    await Future.delayed(const Duration(milliseconds: 150));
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
    // hide navbar in fullscreen whiteboard
    if (widget.subpage == HomePage.whiteboardSubpage &&
        DynamicMaterialApp.isFullscreen) {
      return body;
    }

    final selectedIdx = HomePage.subpages.indexOf(widget.subpage);
    return ResponsiveNavbar(
      selectedIndex: selectedIdx < 0 ? 0 : selectedIdx,
      body: body,
    );
  }

  @override
  void dispose() {
    DynamicMaterialApp.removeFullscreenListener(_setState);

    super.dispose();
  }
}
