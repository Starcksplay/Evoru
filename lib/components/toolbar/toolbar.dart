import 'dart:io';

import 'package:collapsible/collapsible.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:keybinder/keybinder.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/theming/adaptive_icon.dart';
import 'package:saber/components/theming/dynamic_material_app.dart';
import 'package:saber/components/theming/uni_icon.dart';
import 'package:saber/components/toolbar/color_bar.dart';
import 'package:saber/components/toolbar/export_bar.dart';
import 'package:saber/components/toolbar/pen_modal.dart';
import 'package:saber/components/toolbar/selection_bar.dart';
import 'package:saber/components/toolbar/size_picker.dart';
import 'package:saber/components/toolbar/toolbar_button.dart';
import 'package:saber/data/editor/evoru_clipboard.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/extensions/color_extensions.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/_tool.dart';
import 'package:saber/data/tools/eraser.dart';
import 'package:saber/data/tools/highlighter.dart';
import 'package:saber/data/tools/laser_pointer.dart';
import 'package:saber/data/tools/pen.dart';
import 'package:saber/data/tools/pencil.dart';
import 'package:saber/data/tools/recolor_pen.dart';
import 'package:saber/data/tools/select.dart';
import 'package:saber/data/tools/shape_pen.dart';
import 'package:saber/i18n/evoru_extra_strings.dart';
import 'package:saber/i18n/strings.g.dart';

class Toolbar extends StatefulWidget {
  const new({
    super.key,
    required this.readOnly,
    required this.setTool,
    required this.currentTool,
    required this.setColor,
    required this.quillFocus,
    required this.textEditing,
    required this.toggleTextEditing,
    required this.undo,
    required this.isUndoPossible,
    required this.redo,
    required this.isRedoPossible,
    required this.toggleFingerDrawing,
    required this.pickPhoto,
    required this.paste,
    this.copySelection,
    required this.duplicateSelection,
    required this.deleteSelection,
    this.isResizeMode = false,
    this.toggleResizeMode,
    required this.exportAsSba,
    required this.exportAsPdf,
    required this.exportAsPng,
    this.showExport = true,
    this.showPhoto = true,
    this.showText = true,
    this.showPaste = true,
    this.enableSelectModeMenu = false,
    this.onToggleCollapse,
    this.onInsertTable,
  });

  final bool readOnly;

  final ValueChanged<Tool> setTool;
  final Tool currentTool;
  final ValueChanged<Color> setColor;

  final ValueNotifier<QuillStruct?> quillFocus;
  final bool textEditing;
  final VoidCallback toggleTextEditing;

  final VoidCallback undo;
  final bool isUndoPossible;
  final VoidCallback redo;
  final bool isRedoPossible;

  final VoidCallback toggleFingerDrawing;

  final VoidCallback pickPhoto;

  final VoidCallback paste;

  final VoidCallback? copySelection;
  final VoidCallback duplicateSelection;
  final VoidCallback deleteSelection;
  final bool isResizeMode;
  final VoidCallback? toggleResizeMode;

  final Future Function(BuildContext)? exportAsSba;
  final Future Function(BuildContext)? exportAsPdf;
  final Future Function(BuildContext)? exportAsPng;
  final bool showExport;
  final bool showPhoto;
  final bool showText;
  final bool showPaste;

  /// Long-pressing the Select button opens a floating menu to choose
  /// free-lasso vs rectangular selection (stored in
  /// `stows.evoruSelectRectangleMode`). Only enabled on the A4 and
  /// infinite whiteboards; notebooks keep the plain Select button
  /// with its tooltip.
  final bool enableSelectModeMenu;
  final VoidCallback? onToggleCollapse;
  final VoidCallback? onInsertTable;

  @override
  State<Toolbar> createState() => _ToolbarState();

  static const _buttonPaddingHorizontal = EdgeInsets.symmetric(horizontal: 6);
  static const _buttonPaddingVertical = EdgeInsets.symmetric(vertical: 6);
}

class _ToolbarState extends State<Toolbar> {
  ValueNotifier<bool> showExportOptions = ValueNotifier(false);
  ValueNotifier<bool> showColorOptions = ValueNotifier(false);
  ValueNotifier<ToolOptions> toolOptionsType = ValueNotifier(ToolOptions.hide);

  @override
  void initState() {
    _assignKeybindings();

    DynamicMaterialApp.addFullscreenListener(_setState);
    stows.toolbarShowPencil.addListener(_setState);
    stows.toolbarShowLaser.addListener(_setState);
    stows.toolbarShowPhoto.addListener(_setState);
    stows.toolbarShowText.addListener(_setState);
    stows.toolbarShowFullscreen.addListener(_setState);

    super.initState();
  }

  void _setState() {
    if (mounted) setState(() {});
  }

  Keybinding? _ctrlF;
  Keybinding? _ctrlE;
  Keybinding? _ctrlC;
  Keybinding? _ctrlShiftS;
  Keybinding? _f11;
  Keybinding? _ctrlV;
  void _assignKeybindings() {
    _ctrlF = Keybinding([
      KeyCode.ctrl,
      KeyCode.from(LogicalKeyboardKey.keyF),
    ], inclusive: true);
    _ctrlE = Keybinding([
      KeyCode.ctrl,
      KeyCode.from(LogicalKeyboardKey.keyE),
    ], inclusive: true);
    _ctrlC = Keybinding([
      KeyCode.ctrl,
      KeyCode.from(LogicalKeyboardKey.keyC),
    ], inclusive: true);
    _ctrlShiftS = Keybinding([
      KeyCode.ctrl,
      KeyCode.shift,
      KeyCode.from(LogicalKeyboardKey.keyS),
    ], inclusive: true);
    _f11 = Keybinding([KeyCode.from(LogicalKeyboardKey.f11)], inclusive: true);
    _ctrlV = Keybinding([
      KeyCode.ctrl,
      KeyCode.from(LogicalKeyboardKey.keyV),
    ], inclusive: true);

    Keybinder.bind(_ctrlF!, () {
      if (!widget.readOnly) widget.toggleFingerDrawing();
    });
    Keybinder.bind(_ctrlE!, () {
      if (!widget.readOnly) toggleEraser();
    });
    Keybinder.bind(_ctrlC!, () {
      if (!widget.readOnly) toggleColorOptions();
    });
    Keybinder.bind(_ctrlShiftS!, toggleExportBar);
    Keybinder.bind(_f11!, toggleFullscreen);
    if (widget.showPaste) {
      Keybinder.bind(_ctrlV!, () {
        if (!widget.readOnly) widget.paste();
      });
    }
  }

  void _removeKeybindings() {
    if (_ctrlF != null) Keybinder.remove(_ctrlF!);
    if (_ctrlE != null) Keybinder.remove(_ctrlE!);
    if (_ctrlC != null) Keybinder.remove(_ctrlC!);
    if (_ctrlShiftS != null) Keybinder.remove(_ctrlShiftS!);
    if (_f11 != null) Keybinder.remove(_f11!);
    if (_ctrlV != null && widget.showPaste) Keybinder.remove(_ctrlV!);
  }

  void toggleEraser() {
    toolOptionsType.value = .hide;
    widget.setTool(Eraser()); // this toggles eraser
  }

  void toggleColorOptions() {
    showColorOptions.value = !showColorOptions.value;
  }

  @override
  void didUpdateWidget(covariant Toolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.readOnly != widget.readOnly && widget.readOnly) {
      _closeSelectModeMenu();
    }
    if (oldWidget.showPaste != widget.showPaste && _ctrlV != null) {
      if (widget.showPaste) {
        Keybinder.bind(_ctrlV!, () {
          if (!widget.readOnly) widget.paste();
        });
      } else {
        Keybinder.remove(_ctrlV!);
      }
    }
    if (oldWidget.currentTool is RecolorPen &&
        widget.currentTool is! RecolorPen) {
      showColorOptions.value = false;
    }
    if (widget.currentTool == Select.currentSelect) {
      final target = Select.currentSelect.doneSelecting
          ? ToolOptions.select
          : ToolOptions.hide;
      if (toolOptionsType.value != target) {
        toolOptionsType.value = target;
      }
    } else if (toolOptionsType.value != .hide) {
      final keepOpen = switch (toolOptionsType.value) {
        .pen => widget.currentTool == Pen.currentPen,
        .highlighter => widget.currentTool == Highlighter.currentHighlighter,
        .pencil => widget.currentTool == Pencil.currentPencil,
        .shape => widget.currentTool is ShapePen,
        .eraser => widget.currentTool is Eraser,
        .select => widget.currentTool is Select,
        .hide => false,
      };
      if (!keepOpen) {
        toolOptionsType.value = .hide;
      }
    }
  }

  void toggleExportBar() {
    if (!widget.showExport) return;
    showExportOptions.value = !showExportOptions.value;
  }

  void toggleFullscreen() async {
    DynamicMaterialApp.setFullscreen(
      !DynamicMaterialApp.isFullscreen,
      updateSystem: true,
    );
  }

  final GlobalKey _selectButtonKey = GlobalKey(
    debugLabel: 'toolbar_select_button',
  );
  OverlayEntry? _selectModeMenuEntry;

  void _closeSelectModeMenu() {
    _selectModeMenuEntry?.remove();
    _selectModeMenuEntry?.dispose();
    _selectModeMenuEntry = null;
  }

  void _chooseSelectMode(bool rectangle) {
    if (stows.evoruSelectRectangleMode.value != rectangle) {
      stows.evoruSelectRectangleMode.value = rectangle;
      // A selection made with the other mode shouldn't linger.
      Select.currentSelect.unselect();
    }
    _closeSelectModeMenu();
    toolOptionsType.value = .hide;
    widget.setTool(Select.currentSelect);
  }

  /// Compact floating popover next to the Select button with the two
  /// selection modes; the active one is highlighted. Tapping outside
  /// (the transparent barrier) or choosing a mode closes it.
  void _showSelectModeMenu(bool isToolbarVertical) {
    if (_selectModeMenuEntry != null) {
      _closeSelectModeMenu();
      return;
    }
    final buttonContext = _selectButtonKey.currentContext;
    final renderBox = buttonContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;
    HapticFeedback.selectionClick();

    final overlay = Overlay.of(context);
    final screenSize = MediaQuery.sizeOf(context);
    final buttonTopLeft = renderBox.localToGlobal(Offset.zero);
    final buttonSize = renderBox.size;
    const menuWidth = 232.0;
    const menuHeight = 104.0; // two 44px rows + padding
    const gap = 6.0;

    double left;
    double top;
    if (isToolbarVertical) {
      // Beside the button: right of a left toolbar, left of a right one.
      left = buttonTopLeft.dx + buttonSize.width / 2 < screenSize.width / 2
          ? buttonTopLeft.dx + buttonSize.width + gap
          : buttonTopLeft.dx - menuWidth - gap;
      top = buttonTopLeft.dy + buttonSize.height / 2 - menuHeight / 2;
    } else {
      // Above a bottom toolbar, below a top one.
      left = buttonTopLeft.dx + buttonSize.width / 2 - menuWidth / 2;
      top = buttonTopLeft.dy + buttonSize.height / 2 > screenSize.height / 2
          ? buttonTopLeft.dy - menuHeight - gap
          : buttonTopLeft.dy + buttonSize.height + gap;
    }
    // Clamp inside the screen; guard the upper bound so a screen
    // narrower than the menu cannot invert the clamp range.
    final maxLeft = screenSize.width - menuWidth - 8.0;
    left = left.clamp(8.0, maxLeft < 8.0 ? 8.0 : maxLeft);
    final maxTop = screenSize.height - menuHeight - 8.0;
    top = top.clamp(8.0, maxTop < 8.0 ? 8.0 : maxTop);
    // The anchor math above is physical (button global position), so
    // convert to a start offset instead of mirroring the position:
    // the popover stays glued to its button in RTL and LTR alike.
    final textDirection = Directionality.of(context);
    final start = textDirection == TextDirection.rtl
        ? screenSize.width - left - menuWidth
        : left;

    _selectModeMenuEntry = OverlayEntry(
      builder: (overlayContext) {
        final colorScheme = ColorScheme.of(overlayContext);
        final rectangle = stows.evoruSelectRectangleMode.value;
        Widget modeRow({
          required bool isRectangle,
          required String label,
          required Widget icon,
        }) {
          final active = rectangle == isRectangle;
          return InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => _chooseSelectMode(isRectangle),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: active
                    ? colorScheme.primaryContainer
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  IconTheme(
                    data: IconThemeData(
                      color: active
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurface,
                      size: 20,
                    ),
                    child: icon,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: active
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurface,
                        fontWeight: active
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                  if (active)
                    Icon(
                      Icons.check,
                      size: 18,
                      color: colorScheme.onPrimaryContainer,
                    ),
                ],
              ),
            ),
          );
        }

        // The overlay lives above the page, so carry the button's
        // direction explicitly: PositionedDirectional and the menu
        // rows must resolve start/end the same way as the toolbar.
        return Directionality(
          textDirection: textDirection,
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _closeSelectModeMenu,
                  child: const ColoredBox(color: Colors.transparent),
                ),
              ),
              PositionedDirectional(
                start: start,
                top: top,
                width: menuWidth,
                child: Material(
                  elevation: 6,
                  color: colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(14),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        modeRow(
                          isRectangle: false,
                          label: t.evoru.editor.selectModeLasso,
                          icon: const Icon(CupertinoIcons.lasso),
                        ),
                        const SizedBox(height: 4),
                        modeRow(
                          isRectangle: true,
                          label: t.evoru.editor.selectModeRectangle,
                          icon: const _DashedRectangleIcon(size: 20),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
    overlay.insert(_selectModeMenuEntry!);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);

    final brightness = Theme.brightnessOf(context);
    final invert = stows.editorAutoInvert.value && brightness == .dark;

    final isToolbarVertical =
        stows.editorToolbarAlignment.value == .left ||
        stows.editorToolbarAlignment.value == .right;

    final buttonPadding = isToolbarVertical
        ? Toolbar._buttonPaddingVertical
        : Toolbar._buttonPaddingHorizontal;

    final currentColor = switch (widget.currentTool) {
      final Pen pen => pen.color,
      final RecolorPen recolor => recolor.color,
      final Select select => select.getDominantStrokeColor(),
      _ => null,
    };

    if (widget.currentTool == Select.currentSelect) {
      final target = Select.currentSelect.doneSelecting
          ? ToolOptions.select
          : ToolOptions.hide;
      if (toolOptionsType.value != target) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && widget.currentTool == Select.currentSelect) {
            toolOptionsType.value = Select.currentSelect.doneSelecting
                ? ToolOptions.select
                : ToolOptions.hide;
          }
        });
      }
    }

    final bars = <Widget>[
      if (widget.showExport)
        ValueListenableBuilder(
          valueListenable: showExportOptions,
          builder: (context, showExportOptions, child) {
            return Collapsible(
              axis: isToolbarVertical ? .horizontal : .vertical,
              maintainState: true,
              collapsed: !showExportOptions,
              child: child!,
            );
          },
          child: ExportBar(
            axis: isToolbarVertical ? .vertical : .horizontal,
            toggleExportBar: toggleExportBar,
            exportAsSba: widget.exportAsSba,
            exportAsPdf: widget.exportAsPdf,
            exportAsPng: widget.exportAsPng,
          ),
        ),
      ValueListenableBuilder(
        valueListenable: toolOptionsType,
        builder: (context, toolOptionsType, _) {
          return Collapsible(
            axis: isToolbarVertical ? .horizontal : .vertical,
            maintainState: true,
            collapsed: toolOptionsType == .hide,
            child: switch (toolOptionsType) {
              .hide => const SizedBox.square(dimension: SizePicker.smallLength),
              .pen => PenModal(
                getTool: () => Pen.currentPen,
                setTool: widget.setTool,
              ),
              .highlighter => PenModal(
                getTool: () => Highlighter.currentHighlighter,
                setTool: widget.setTool,
              ),
              .pencil => PenModal(
                getTool: () => Pencil.currentPencil,
                setTool: widget.setTool,
              ),
              .shape => SingleChildScrollView(
                scrollDirection: isToolbarVertical ? Axis.vertical : Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Flex(
                  direction: isToolbarVertical ? Axis.vertical : Axis.horizontal,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final kind in ShapeKind.values)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: ChoiceChip(
                          label: Text(kind.label),
                          selected: ShapePen.currentShapePen.selectedShape == kind,
                          onSelected: (_) {
                            ShapePen.currentShapePen.selectedShape = kind;
                            ShapePen.currentShapePen.color = Pen.currentPen.color;
                            if (ShapePen.currentShapePen.options.size < 1.5) {
                              ShapePen.currentShapePen.options.size =
                                  Pen.currentPen.options.size.clamp(2.0, 25.0);
                            }
                            widget.setTool(ShapePen.currentShapePen);
                            setState(() {});
                          },
                        ),
                      ),
                    if (widget.onInsertTable != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: ActionChip(
                          avatar: const Icon(Icons.table_chart, size: 16),
                          label: Text(t.evoru.editor.tableChip),
                          onPressed: widget.onInsertTable,
                        ),
                      ),
                  ],
                ),
              ),
              .select => SelectionBar(
                copySelection: widget.copySelection,
                duplicateSelection: widget.duplicateSelection,
                deleteSelection: widget.deleteSelection,
                isResizeMode: widget.isResizeMode,
                toggleResizeMode: widget.toggleResizeMode,
              ),
              .eraser => ValueListenableBuilder<EraserMode>(
                valueListenable: stows.eraserMode,
                builder: (context, mode, _) {
                  return ValueListenableBuilder<double>(
                    valueListenable: stows.lastEraserSize,
                    builder: (context, size, _) {
                      return SingleChildScrollView(
                        scrollDirection: isToolbarVertical
                            ? Axis.vertical
                            : Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        child: Flex(
                          direction: isToolbarVertical
                              ? Axis.vertical
                              : Axis.horizontal,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SegmentedButton<EraserMode>(
                              showSelectedIcon: false,
                              style: ButtonStyle(
                                visualDensity: VisualDensity.compact,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                padding: WidgetStateProperty.all(
                                  const EdgeInsets.symmetric(horizontal: 10),
                                ),
                              ),
                              segments: [
                                ButtonSegment(
                                  value: EraserMode.stroke,
                                  label: Text(t.evoru.editor.eraserStroke),
                                ),
                                ButtonSegment(
                                  value: EraserMode.precise,
                                  label: Text(t.evoru.editor.eraserPrecise),
                                ),
                              ],
                              selected: {mode},
                              onSelectionChanged: (selection) {
                                final next = selection.first;
                                stows.eraserMode.value = next;
                                if (widget.currentTool is Eraser) {
                                  (widget.currentTool as Eraser).mode = next;
                                }
                              },
                            ),
                            const SizedBox(width: 8, height: 8),
                            SizedBox(
                              width: 140,
                              child: Slider(
                                min: 6,
                                max: 45,
                                value: size.clamp(6.0, 45.0),
                                onChanged: (v) {
                                  stows.lastEraserSize.value = v;
                                  if (widget.currentTool is Eraser) {
                                    (widget.currentTool as Eraser).size = v;
                                  }
                                },
                              ),
                            ),
                            Text(
                              '${size.round()}',
                              style: Theme.of(context).textTheme.labelMedium,
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            },
          );
        },
      ),
      ValueListenableBuilder(
        valueListenable: showColorOptions,
        builder: (context, showColorOptions, child) {
          return Collapsible(
            axis: isToolbarVertical ? .horizontal : .vertical,
            maintainState: true,
            collapsed: !showColorOptions,
            child: child!,
          );
        },
        child: ColorBar(
          axis: isToolbarVertical ? .vertical : .horizontal,
          setColor: widget.setColor,
          currentColor: currentColor,
          invert: invert,
        ),
      ),
      ValueListenableBuilder(
        valueListenable: widget.quillFocus,
        builder: (context, quill, _) {
          final baseButtonStyle =
              IconButtonTheme.of(context).style ?? const ButtonStyle();

          final iconTheme = QuillIconTheme(
            iconButtonUnselectedData: IconButtonData(
              style: baseButtonStyle.copyWith(
                backgroundColor: WidgetStateProperty.all(Colors.transparent),
                foregroundColor: WidgetStateProperty.all(colorScheme.primary),
              ),
            ),
            iconButtonSelectedData: IconButtonData(
              style: baseButtonStyle.copyWith(
                backgroundColor: WidgetStateProperty.all(colorScheme.primary),
                foregroundColor: WidgetStateProperty.all(colorScheme.onPrimary),
              ),
            ),
          );
          return Collapsible(
            axis: isToolbarVertical ? .horizontal : .vertical,
            maintainState: false,
            collapsed: !widget.textEditing || quill == null,
            child: quill != null
                ? QuillSimpleToolbar(
                    controller: quill.controller,
                    config: QuillSimpleToolbarConfig(
                      axis: isToolbarVertical ? .vertical : .horizontal,
                      buttonOptions: QuillSimpleToolbarButtonOptions(
                        base: QuillToolbarBaseButtonOptions(
                          iconTheme: iconTheme,
                        ),
                      ),
                      // scrollable on Android and iOS
                      multiRowsDisplay: !Platform.isAndroid && !Platform.isIOS,
                      showUndo: false,
                      showRedo: false,
                      showFontSize: false,
                      showFontFamily: false,
                      showClearFormat: false,
                    ),
                  )
                : const SizedBox.shrink(),
          );
        },
      ),
      Center(
        child: Padding(
          padding: const .all(8),
          child: Wrap(
            direction: isToolbarVertical ? .vertical : .horizontal,
            alignment: WrapAlignment.center,
            runSpacing: 8,
            children: [
              ToolbarIconButton(
                tooltip: Pen.currentPen.name,
                selected: widget.currentTool == Pen.currentPen,
                enabled: !widget.readOnly,
                onPressed: () {
                  if (widget.currentTool == Pen.currentPen) {
                    if (toolOptionsType.value == .pen) {
                      toolOptionsType.value = .hide;
                    } else {
                      toolOptionsType.value = .pen;
                    }
                  } else {
                    toolOptionsType.value = .hide;
                    widget.setTool(Pen.currentPen);
                  }
                },
                padding: buttonPadding,
                child: UniIcon(Pen.currentPen.icon, size: 16),
              ),
              if (stows.toolbarShowPencil.value)
                ToolbarIconButton(
                  tooltip: t.editor.pens.pencil,
                  selected: widget.currentTool == Pencil.currentPencil,
                  enabled: !widget.readOnly,
                  onPressed: () {
                    if (widget.currentTool == Pencil.currentPencil) {
                      if (toolOptionsType.value == .pencil) {
                        toolOptionsType.value = .hide;
                      } else {
                        toolOptionsType.value = .pencil;
                      }
                    } else {
                      toolOptionsType.value = .hide;
                      widget.setTool(Pencil.currentPencil);
                    }
                  },
                  padding: buttonPadding,
                  child: const FaIcon(Pencil.pencilIcon, size: 16),
                ),
              ToolbarIconButton(
                tooltip: t.editor.pens.highlighter,
                selected: widget.currentTool == Highlighter.currentHighlighter,
                enabled: !widget.readOnly,
                onPressed: () {
                  if (widget.currentTool == Highlighter.currentHighlighter) {
                    if (toolOptionsType.value == .highlighter) {
                      toolOptionsType.value = .hide;
                    } else {
                      toolOptionsType.value = .highlighter;
                    }
                  } else {
                    toolOptionsType.value = .hide;
                    widget.setTool(Highlighter.currentHighlighter);
                  }
                },
                padding: buttonPadding,
                child: const FaIcon(Highlighter.highlighterIcon, size: 16),
              ),
              ToolbarIconButton(
                tooltip: t.editor.toolbar.toggleEraser,
                selected: widget.currentTool is Eraser,
                enabled: !widget.readOnly,
                onPressed: () {
                  if (widget.currentTool is Eraser) {
                    toolOptionsType.value = toolOptionsType.value == .eraser
                        ? .hide
                        : .eraser;
                  } else {
                    toolOptionsType.value = .eraser;
                    widget.setTool(Eraser());
                  }
                },
                padding: buttonPadding,
                child: const FaIcon(FontAwesomeIcons.eraser, size: 16),
              ),
              ValueListenableBuilder(
                valueListenable: showColorOptions,
                builder: (context, showColorOptions, child) {
                  return ToolbarIconButton(
                    tooltip: t.editor.toolbar.toggleColors,
                    selected: showColorOptions,
                    enabled: !widget.readOnly,
                    onPressed: toggleColorOptions,
                    padding: buttonPadding,
                    child: child!,
                  );
                },
                child: currentColor == null
                    ? const Icon(Icons.palette)
                    : Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: currentColor
                              .withInversion(invert)
                              .withValues(alpha: 1),
                          shape: .circle,
                          border: Border.all(
                            color: colorScheme.primary,
                            width: 2,
                          ),
                        ),
                      ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: stows.evoruSelectRectangleMode,
                builder: (context, rectangleMode, _) {
                  return ToolbarIconButton(
                    key: _selectButtonKey,
                    // No grey "Select" tooltip where long-press opens
                    // the mode menu; notebooks keep the tooltip.
                    tooltip: widget.enableSelectModeMenu
                        ? null
                        : t.editor.toolbar.select,
                    selected: widget.currentTool is Select,
                    enabled: !widget.readOnly,
                    onPressed: () {
                      toolOptionsType.value = .hide;
                      widget.setTool(Select.currentSelect);
                    },
                    onLongPress: widget.enableSelectModeMenu
                        ? () => _showSelectModeMenu(isToolbarVertical)
                        : null,
                    padding: buttonPadding,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        if (rectangleMode)
                          _DashedRectangleIcon(
                            size: 20,
                            // Explicit, matching ToolbarIconButton's
                            // foreground for each state.
                            color: widget.readOnly
                                ? colorScheme.onSurface.withValues(alpha: 0.4)
                                : widget.currentTool is Select
                                ? colorScheme.onPrimary
                                : colorScheme.primary,
                          )
                        else
                          Icon(
                            CupertinoIcons.lasso,
                            shadows: !widget.readOnly
                                ? [
                                    BoxShadow(
                                      color: colorScheme.primary,
                                      blurRadius: 0.1,
                                      spreadRadius: 10,
                                      blurStyle: BlurStyle.solid,
                                    ),
                                  ]
                                : null,
                          ),
                        if (widget.enableSelectModeMenu)
                          const PositionedDirectional(
                            end: -5,
                            bottom: -5,
                            child: Icon(Icons.arrow_drop_down, size: 12),
                          ),
                      ],
                    ),
                  );
                },
              ),
              ToolbarIconButton(
                tooltip: t.evoru.editor.recolorPenTooltip,
                selected: widget.currentTool is RecolorPen,
                enabled: !widget.readOnly,
                onPressed: () {
                  toolOptionsType.value = .hide;
                  if (widget.currentTool is RecolorPen) {
                    toggleColorOptions();
                  } else {
                    widget.setTool(RecolorPen.currentRecolorPen);
                    if (stows.evoruRecolorPenAutoOpenColorBar.value) {
                      showColorOptions.value = true;
                      showExportOptions.value = false;
                    }
                  }
                },
                padding: buttonPadding,
                child: RecolorPenToolbarIcon(
                  color: RecolorPen.currentRecolorPen.color
                      .withInversion(invert)
                      .withValues(alpha: 1),
                ),
              ),
              if (stows.toolbarShowLaser.value)
                ToolbarIconButton(
                  tooltip: t.editor.pens.laserPointer,
                  selected:
                      widget.currentTool == LaserPointer.currentLaserPointer,
                  enabled: true, // even in read-only mode
                  onPressed: () {
                    toolOptionsType.value = .hide;
                    widget.setTool(LaserPointer.currentLaserPointer);
                  },
                  padding: buttonPadding,
                  child: const Icon(Symbols.stylus_laser_pointer),
                ),
              ValueListenableBuilder<bool>(
                valueListenable: stows.evoruAutoShapeOnLift,
                builder: (context, enabled, _) {
                  return ToolbarIconButton(
                    tooltip: t.evoru.editor.autoShapeOnLiftTooltip,
                    selected: enabled,
                    enabled: !widget.readOnly,
                    onPressed: () {
                      stows.evoruAutoShapeOnLift.value = !enabled;
                    },
                    padding: buttonPadding,
                    child: _AutoShapeToolbarIcon(selected: enabled),
                  );
                },
              ),
              if (widget.showPhoto && stows.toolbarShowPhoto.value)
                ToolbarIconButton(
                  tooltip: t.editor.toolbar.photo,
                  enabled: !widget.readOnly,
                  onPressed: widget.pickPhoto,
                  padding: buttonPadding,
                  child: const AdaptiveIcon(
                    icon: Icons.photo,
                    cupertinoIcon: CupertinoIcons.photo,
                  ),
                ),
              if (widget.showText && stows.toolbarShowText.value)
                ToolbarIconButton(
                  tooltip: t.editor.toolbar.text,
                  selected: widget.textEditing,
                  enabled: !widget.readOnly,
                  onPressed: widget.toggleTextEditing,
                  padding: buttonPadding,
                  child: const AdaptiveIcon(
                    icon: Icons.text_fields,
                    cupertinoIcon: CupertinoIcons.text_cursor,
                  ),
                ),
              if (!stows.hideFingerDrawingToggle.value)
                ValueListenableBuilder(
                  valueListenable: stows.editorFingerDrawing,
                  builder: (context, value, child) {
                    return ToolbarIconButton(
                      tooltip: t.editor.toolbar.toggleFingerDrawing,
                      selected: value,
                      enabled: !widget.readOnly,
                      onPressed: widget.toggleFingerDrawing,
                      padding: buttonPadding,
                      child: const Icon(CupertinoIcons.hand_draw),
                    );
                  },
                ),
              if (stows.toolbarShowFullscreen.value)
                ToolbarIconButton(
                  tooltip: t.editor.toolbar.fullscreen,
                  selected: DynamicMaterialApp.isFullscreen,
                  enabled: !widget.readOnly,
                  onPressed: toggleFullscreen,
                  padding: buttonPadding,
                  child: AdaptiveIcon(
                    icon: DynamicMaterialApp.isFullscreen
                        ? Icons.fullscreen_exit
                        : Icons.fullscreen,
                    cupertinoIcon: DynamicMaterialApp.isFullscreen
                        ? CupertinoIcons.fullscreen_exit
                        : CupertinoIcons.fullscreen,
                  ),
                ),
              if (widget.onToggleCollapse != null)
                ToolbarIconButton(
                  tooltip: t.evoru.editor.hideToolbarTooltip,
                  enabled: true,
                  onPressed: widget.onToggleCollapse!,
                  padding: buttonPadding,
                  child: const Icon(Icons.keyboard_arrow_up),
                ),
              if (widget.showPaste)
                ValueListenableBuilder<bool>(
                  valueListenable: EvoruClipboard.instance.hasContent,
                  builder: (context, hasClipboard, _) {
                    if (!hasClipboard) return const SizedBox.shrink();
                    return ToolbarIconButton(
                      tooltip: EvoruExtraStrings.paste,
                      enabled: !widget.readOnly,
                      onPressed: widget.paste,
                      padding: buttonPadding,
                      child: const AdaptiveIcon(
                        icon: Icons.content_paste_rounded,
                        cupertinoIcon: CupertinoIcons.doc_on_clipboard_fill,
                      ),
                    );
                  },
                ),
              Wrap(
                direction: isToolbarVertical ? .vertical : .horizontal,
                children: [
                  ToolbarIconButton(
                    tooltip: t.editor.toolbar.undo,
                    enabled: !widget.readOnly && widget.isUndoPossible,
                    onPressed: widget.undo,
                    padding: buttonPadding,
                    child: const AdaptiveIcon(
                      icon: Icons.undo,
                      cupertinoIcon: CupertinoIcons.arrow_uturn_left,
                    ),
                  ),
                  ToolbarIconButton(
                    tooltip: t.editor.toolbar.redo,
                    enabled: !widget.readOnly && widget.isRedoPossible,
                    onPressed: widget.redo,
                    padding: buttonPadding,
                    child: const AdaptiveIcon(
                      icon: Icons.redo,
                      cupertinoIcon: CupertinoIcons.arrow_uturn_right,
                    ),
                  ),
                ],
              ),
              if (widget.showExport)
                ValueListenableBuilder(
                  valueListenable: showExportOptions,
                  builder: (context, showExportOptions, child) {
                    return ToolbarIconButton(
                      tooltip: t.editor.toolbar.export,
                      selected: showExportOptions,
                      enabled: !widget.readOnly,
                      onPressed: toggleExportBar,
                      padding: buttonPadding,
                      child: child!,
                    );
                  },
                  child: const AdaptiveIcon(
                    icon: Icons.share,
                    cupertinoIcon: CupertinoIcons.share,
                  ),
                ),
            ],
          ),
        ),
      ),
    ];

    return Flex(
      direction: isToolbarVertical ? .horizontal : .vertical,
      textDirection: switch (stows.editorToolbarAlignment.value) {
        .left => .rtl,
        .right => .ltr,
        _ => null,
      },
      verticalDirection: switch (stows.editorToolbarAlignment.value) {
        .down => .down,
        .up => .up,
        _ => .down,
      },
      children: bars,
    );
  }

  @override
  void dispose() {
    _closeSelectModeMenu();
    DynamicMaterialApp.removeFullscreenListener(_setState);
    stows.toolbarShowPencil.removeListener(_setState);
    stows.toolbarShowLaser.removeListener(_setState);
    stows.toolbarShowPhoto.removeListener(_setState);
    stows.toolbarShowText.removeListener(_setState);
    stows.toolbarShowFullscreen.removeListener(_setState);
    if (DynamicMaterialApp.isFullscreen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (DynamicMaterialApp.isFullscreen) {
          DynamicMaterialApp.setFullscreen(false, updateSystem: true);
        }
      });
    }

    _removeKeybindings();
    showExportOptions.dispose();
    showColorOptions.dispose();
    toolOptionsType.dispose();
    super.dispose();
  }
}

enum ToolOptions { hide, pen, highlighter, pencil, shape, select, eraser }

class RecolorPenToolbarIcon extends StatelessWidget {
  const new({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final penColor =
        IconTheme.of(context).color ?? theme.colorScheme.onSurface;
    final bgColor = theme.colorScheme.surface;

    return SizedBox(
      width: 24,
      height: 24,
      child: CustomPaint(
        painter: _RecolorPenIconPainter(
          penColor: penColor,
          inkColor: color,
          toolbarBgColor: bgColor,
        ),
      ),
    );
  }
}

class _RecolorPenIconPainter extends CustomPainter {
  const new({
    required this.penColor,
    required this.inkColor,
    required this.toolbarBgColor,
  });

  final Color penColor;
  final Color inkColor;
  final Color toolbarBgColor;

  static double _contrastRatio(Color a, Color b) {
    final l1 = a.computeLuminance();
    final l2 = b.computeLuminance();
    final hi = l1 > l2 ? l1 : l2;
    final lo = l1 > l2 ? l2 : l1;
    return (hi + 0.05) / (lo + 0.05);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24.0;
    final sy = size.height / 24.0;
    canvas.save();
    canvas.scale(sx, sy);

    // 1. Short wavy ink line (~) beneath the nib tip in active target color
    final wavePath = Path()
      ..moveTo(3.0, 19.5)
      ..cubicTo(6.2, 16.2, 9.2, 22.3, 12.8, 19.2)
      ..cubicTo(15.5, 16.9, 18.2, 21.5, 21.0, 18.8);

    // Subtle 0.8px contrast outline only if inkColor blends into toolbar bg
    if (_contrastRatio(inkColor, toolbarBgColor) < 1.8) {
      final outlineColor = toolbarBgColor.computeLuminance() > 0.5
          ? Colors.black.withValues(alpha: 0.45)
          : Colors.white.withValues(alpha: 0.55);
      final outlinePaint = Paint()
        ..color = outlineColor
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 2.6 + 1.6; // 0.8px on each side
      canvas.drawPath(wavePath, outlinePaint);
    }

    final wavePaint = Paint()
      ..color = inkColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.6;
    canvas.drawPath(wavePath, wavePaint);

    // 2. Tilted pen / nib pointing down-left toward the wavy ink start
    final penBody = Path()
      ..moveTo(15.6, 3.4)
      ..lineTo(19.4, 7.2)
      ..lineTo(10.6, 16.0)
      ..lineTo(6.8, 12.2)
      ..close();

    final nibTip = Path()
      ..moveTo(6.8, 12.2)
      ..lineTo(10.6, 16.0)
      ..lineTo(5.6, 17.2)
      ..close();

    final bodyPaint = Paint()
      ..color = penColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final nibFillPaint = Paint()
      ..color = penColor
      ..style = PaintingStyle.fill;

    canvas.drawPath(penBody, bodyPaint);
    canvas.drawPath(nibTip, nibFillPaint);

    // Collar detail line near top of pen
    canvas.drawLine(
      const Offset(13.6, 5.4),
      const Offset(17.4, 9.2),
      bodyPaint..strokeWidth = 1.35,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RecolorPenIconPainter oldDelegate) =>
      oldDelegate.penColor != penColor ||
      oldDelegate.inkColor != inkColor ||
      oldDelegate.toolbarBgColor != toolbarBgColor;
}

class _AutoShapeToolbarIcon extends StatelessWidget {
  const new({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Align(
            alignment: AlignmentDirectional.bottomStart,
            child: Icon(
              selected ? Icons.category : Icons.category_outlined,
              size: 18,
            ),
          ),
          const PositionedDirectional(
            top: -2,
            end: -3,
            child: Icon(Icons.auto_awesome, size: 11),
          ),
        ],
      ),
    );
  }
}

/// Rectangular-selection icon: a dashed (not solid) square outline,
/// drawn with a [CustomPainter] in the ambient [IconTheme] color so it
/// matches the lasso icon in selected/unselected states.
class _DashedRectangleIcon extends StatelessWidget {
  const new({required this.size, this.color});

  final double size;

  /// Defaults to the ambient [IconTheme] color.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final color =
        this.color ??
        IconTheme.of(context).color ??
        ColorScheme.of(context).primary;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _DashedRectanglePainter(color: color)),
    );
  }
}

class _DashedRectanglePainter extends CustomPainter {
  const new({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromLTWH(
      2,
      3.5,
      size.width - 4,
      size.height - 7,
    );
    const dash = 3.2;
    const gap = 2.4;
    void dashedLine(Offset from, Offset to) {
      final total = (to - from).distance;
      if (total == 0) return;
      final direction = (to - from) / total;
      var drawn = 0.0;
      while (drawn < total) {
        final end = (drawn + dash).clamp(0.0, total);
        canvas.drawLine(from + direction * drawn, from + direction * end, paint);
        drawn += dash + gap;
      }
    }

    dashedLine(rect.topLeft, rect.topRight);
    dashedLine(rect.topRight, rect.bottomRight);
    dashedLine(rect.bottomRight, rect.bottomLeft);
    dashedLine(rect.bottomLeft, rect.topLeft);
  }

  @override
  bool shouldRepaint(covariant _DashedRectanglePainter oldDelegate) =>
      oldDelegate.color != color;
}
