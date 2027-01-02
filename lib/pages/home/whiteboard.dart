import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/save_indicator.dart';
import 'package:saber/components/theming/adaptive_icon.dart';
import 'package:saber/components/theming/dynamic_material_app.dart';
import 'package:saber/components/whiteboard/infinite_whiteboard.dart';
import 'package:saber/components/whiteboard/infinite_whiteboard_model.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:saber/pages/editor/editor.dart';

class Whiteboard extends StatefulWidget {
  const new({super.key});

  static const filePath = '/_whiteboard';

  static bool needsToAutoClearWhiteboard =
      stows.autoClearWhiteboardOnExit.value;

  static final _whiteboardKey = GlobalKey<EditorState>(
    debugLabel: 'whiteboard',
  );

  static SavingState? get savingState =>
      _whiteboardKey.currentState?.savingState.value;

  static void triggerSave() {
    final editorState = _whiteboardKey.currentState;
    if (editorState == null) return;
    assert(editorState.savingState.value == .waitingToSave);
    editorState.saveToFile();
    editorState.snackBarNeedsToSaveBeforeExiting();
  }

  @override
  State<Whiteboard> createState() => _WhiteboardState();
}

class _WhiteboardState extends State<Whiteboard> {
  final _infiniteKey = GlobalKey<InfiniteWhiteboardState>(
    debugLabel: 'infinite_whiteboard',
  );
  final _zoomNotifier = ValueNotifier<double>(1.0);

  @override
  void initState() {
    super.initState();
    stows.evoruWhiteboardMode.addListener(_onModeChanged);
    DynamicMaterialApp.addFullscreenListener(_onFullscreenChanged);
  }

  void _onModeChanged() {
    if (mounted) setState(() {});
  }

  void _onFullscreenChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    stows.evoruWhiteboardMode.removeListener(_onModeChanged);
    DynamicMaterialApp.removeFullscreenListener(_onFullscreenChanged);
    if (DynamicMaterialApp.isFullscreen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (DynamicMaterialApp.isFullscreen) {
          DynamicMaterialApp.setFullscreen(false, updateSystem: true);
        }
      });
    }
    _zoomNotifier.dispose();
    super.dispose();
  }

  var _switchingMode = false;

  Future<void> _switchMode(String nextMode) async {
    if (_switchingMode) return;
    final currentIsInfinite = stows.evoruWhiteboardMode.value != 'a4';
    final nextIsInfinite = nextMode != 'a4';
    if (currentIsInfinite == nextIsInfinite) return;
    _switchingMode = true;
    try {
      // Flush current mode's state before switching so neither mode loses content
      if (currentIsInfinite) {
        await _infiniteKey.currentState?.flushSave();
      } else {
        final editorState = Whiteboard._whiteboardKey.currentState;
        if (editorState != null &&
            editorState.savingState.value == .waitingToSave) {
          await editorState.saveToFile();
        }
      }
      if (!mounted) return;
      stows.evoruWhiteboardMode.value = nextMode;
    } finally {
      _switchingMode = false;
    }
  }

  /// Shared clear-board confirmation dialog. [confirmText] differs per
  /// mode because the infinite text names the infinite whiteboard.
  Future<bool> _showClearBoardDialog(String confirmText) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.evoru.whiteboard.clearBoardTitle),
        content: Text(confirmText),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(t.common.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(t.evoru.whiteboard.clearBoardAction),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _confirmClearInfinite() async {
    if (await _showClearBoardDialog(t.evoru.whiteboard.clearBoardConfirm)) {
      await _infiniteKey.currentState?.clearBoard();
    }
  }

  Future<void> _confirmClearA4() async {
    if (await _showClearBoardDialog(
      t.evoru.whiteboard.clearBoardConfirmA4,
    )) {
      // EditorState.clearWhiteboardA4 is itself whiteboard-only
      // (embedded flag + reserved path), so notebooks can't be cleared.
      Whiteboard._whiteboardKey.currentState?.clearWhiteboardA4();
    }
  }

  Future<void> _showSaveA4AsNoteDialog() async {
    final editorState = Whiteboard._whiteboardKey.currentState;
    if (editorState == null || !editorState.hasWhiteboardContent) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.evoru.whiteboard.nothingToSave),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    final prefix = t.evoru.whiteboard.defaultNotePrefix;
    final controller = TextEditingController(
      text: WhiteboardNoteNaming.defaultNoteName(prefix: prefix),
    );
    bool clearAfterSave = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(t.evoru.whiteboard.saveAsNoteTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: t.evoru.whiteboard.noteNameLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: clearAfterSave,
                onChanged: (v) =>
                    setDialogState(() => clearAfterSave = v ?? false),
                title: Text(t.evoru.whiteboard.clearAfterSave),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(t.common.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(t.evoru.whiteboard.saveAction),
            ),
          ],
        ),
      ),
    );

    final rawName = controller.text;
    // Defer disposal until after the dialog's exit animation finishes.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(
        const Duration(milliseconds: 300),
        controller.dispose,
      );
    });

    if (confirmed != true || !mounted) return;
    final liveEditorState = Whiteboard._whiteboardKey.currentState;
    if (liveEditorState == null || !liveEditorState.mounted) return;

    final sanitized = WhiteboardNoteNaming.sanitizeNoteName(
      rawName,
      prefix: prefix,
    );
    String? savedPath;
    try {
      savedPath = await liveEditorState.saveCopyAsNote(
        sanitized,
        clearAfterSave: clearAfterSave,
      );
    } catch (_) {
      return;
    }
    if (!mounted) return;

    if (savedPath != null) {
      final displayName = savedPath.startsWith('/')
          ? savedPath.substring(1)
          : savedPath;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.evoru.whiteboard.savedAsSnack(name: displayName)),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Widget _buildTopModeBar(BuildContext context, bool isInfinite) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    const compactDensity = VisualDensity(horizontal: -3, vertical: -3);
    const compactConstraints = BoxConstraints(minWidth: 34, minHeight: 34);

    return Material(
      color: colorScheme.surfaceContainerLow,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                width: 0.75,
              ),
            ),
          ),
          child: Row(
            children: [
              // Compact 1-tap mode selector: Infinite | A4 Sheet
              SegmentedButton<String>(
                segments: [
                  ButtonSegment<String>(
                    value: 'infinite',
                    label: Text(t.evoru.whiteboard.modeInfinite),
                  ),
                  ButtonSegment<String>(
                    value: 'a4',
                    label: Text(t.evoru.whiteboard.modeA4),
                  ),
                ],
                selected: {if (isInfinite) 'infinite' else 'a4'},
                showSelectedIcon: false,
                style: ButtonStyle(
                  visualDensity: const VisualDensity(
                    horizontal: -2,
                    vertical: -3,
                  ),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: WidgetStatePropertyAll(
                    theme.textTheme.labelMedium,
                  ),
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 10),
                  ),
                ),
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    _switchMode(selection.first);
                  }
                },
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Align(
                  // End edge: right in LTR, left in RTL, so the actions
                  // stay opposite the mode selector (start) instead of
                  // clustering against it in RTL.
                  alignment: AlignmentDirectional.centerEnd,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isInfinite) ...[
                          ValueListenableBuilder<double>(
                            valueListenable: _zoomNotifier,
                            builder: (_, scale, _) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${(scale * 100).round()}%',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          ValueListenableBuilder<bool>(
                            valueListenable: stows.lastZoomLock,
                            builder: (_, locked, _) => IconButton(
                              tooltip: locked
                                  ? t.editor.hud.unlockZoom
                                  : t.editor.hud.lockZoom,
                              visualDensity: compactDensity,
                              constraints: compactConstraints,
                              padding: EdgeInsets.zero,
                              iconSize: 20,
                              color: locked ? colorScheme.primary : null,
                              icon: Icon(
                                locked ? Icons.lock : Icons.lock_open,
                              ),
                              onPressed: () {
                                stows.lastZoomLock.value = !locked;
                              },
                            ),
                          ),
                          IconButton(
                            tooltip: t.evoru.whiteboard.resetCenterTooltip,
                            visualDensity: compactDensity,
                            constraints: compactConstraints,
                            padding: EdgeInsets.zero,
                            iconSize: 20,
                            icon: const Icon(Icons.center_focus_strong_outlined),
                            onPressed: () =>
                                _infiniteKey.currentState?.resetView(),
                          ),
                          IconButton(
                            tooltip: t.evoru.whiteboard.clearBoardTitle,
                            visualDensity: compactDensity,
                            constraints: compactConstraints,
                            padding: EdgeInsets.zero,
                            iconSize: 20,
                            icon: const Icon(Icons.delete_sweep_outlined),
                            onPressed: _confirmClearInfinite,
                          ),
                        ] else ...[
                          IconButton(
                            tooltip: t.evoru.whiteboard.saveAsNoteTitle,
                            visualDensity: compactDensity,
                            constraints: compactConstraints,
                            padding: EdgeInsets.zero,
                            iconSize: 20,
                            icon: const Icon(Icons.save_as_outlined),
                            onPressed: _showSaveA4AsNoteDialog,
                          ),
                          IconButton(
                            tooltip: t.editor.menu.insertPage,
                            visualDensity: compactDensity,
                            constraints: compactConstraints,
                            padding: EdgeInsets.zero,
                            iconSize: 20,
                            icon: const AdaptiveIcon(
                              icon: Icons.insert_page_break,
                              cupertinoIcon: CupertinoIcons.add,
                            ),
                            onPressed: () => Whiteboard
                                ._whiteboardKey
                                .currentState
                                ?.insertPageAfterCurrent(),
                          ),
                          IconButton(
                            tooltip: t.editor.pages,
                            visualDensity: compactDensity,
                            constraints: compactConstraints,
                            padding: EdgeInsets.zero,
                            iconSize: 20,
                            icon: const AdaptiveIcon(
                              icon: Icons.grid_view,
                              cupertinoIcon: CupertinoIcons.rectangle_grid_2x2,
                            ),
                            onPressed: () => Whiteboard
                                ._whiteboardKey
                                .currentState
                                ?.showPageManagerDialog(),
                          ),
                          IconButton(
                            tooltip: t.evoru.whiteboard.clearBoardTitle,
                            visualDensity: compactDensity,
                            constraints: compactConstraints,
                            padding: EdgeInsets.zero,
                            iconSize: 20,
                            icon: const Icon(Icons.delete_sweep_outlined),
                            onPressed: _confirmClearA4,
                          ),
                          IconButton(
                            tooltip: MaterialLocalizations.of(context)
                                .showMenuTooltip,
                            visualDensity: compactDensity,
                            constraints: compactConstraints,
                            padding: EdgeInsets.zero,
                            iconSize: 20,
                            icon: const AdaptiveIcon(
                              icon: Icons.more_vert,
                              cupertinoIcon: CupertinoIcons.ellipsis_vertical,
                            ),
                            onPressed: () => Whiteboard
                                ._whiteboardKey
                                .currentState
                                ?.showOptionsBottomSheet(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isInfinite = stows.evoruWhiteboardMode.value != 'a4';
    final isFullscreen = DynamicMaterialApp.isFullscreen;

    return Column(
      children: [
        if (!isFullscreen) _buildTopModeBar(context, isInfinite),
        Expanded(
          child: isInfinite
              ? InfiniteWhiteboard(
                  key: _infiniteKey,
                  zoomNotifier: _zoomNotifier,
                )
              : Editor(
                  key: Whiteboard._whiteboardKey,
                  path: Whiteboard.filePath,
                  customTitle: t.home.titles.whiteboard,
                  embeddedInWhiteboard: true,
                ),
        ),
      ],
    );
  }
}
