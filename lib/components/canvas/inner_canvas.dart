import 'package:defer_pointer/defer_pointer.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_dollar_unistroke_recognizer/one_dollar_unistroke_recognizer.dart';
import 'package:saber/components/canvas/_canvas_background_painter.dart';
import 'package:saber/components/canvas/_canvas_painter.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/canvas_image.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/data/editor/editor_core_info.dart';
import 'package:saber/data/extensions/color_extensions.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/select.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:sbn/canvas_background_pattern.dart';
import 'package:sbn/quill_styles.dart';

/// Marker indicating an ancestor [DeferredPointerHandler] already wraps the
/// viewport (e.g. in [CanvasGestureDetector]), so [InnerCanvas] does not shadow
/// it with a page-sized handler that would clip out-of-page image handle hits.
class CanvasDeferredPointerScope extends InheritedWidget {
  const new({super.key, required super.child});

  static bool exists(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<CanvasDeferredPointerScope>() !=
        null;
  }

  @override
  bool updateShouldNotify(CanvasDeferredPointerScope oldWidget) => false;
}

class InnerCanvas extends StatefulWidget {
  const new({
    super.key,
    required this.pageIndex,
    this.redrawPageListenable,
    required this.width,
    required this.height,
    this.showPageIndicator = true,
    this.textEditing = false,
    required this.coreInfo,
    required this.currentStroke,
    required this.currentStrokeDetectedShape,
    required this.currentSelection,
    this.setAsBackground,
    this.onRenderObjectChange,
    required this.currentToolIsSelect,
    required this.currentScale,
  });

  final int pageIndex;
  final Listenable? redrawPageListenable;
  final double width;
  final double height;
  final bool showPageIndicator;
  final bool textEditing;
  final EditorCoreInfo coreInfo;
  final Stroke? currentStroke;
  final RecognizedUnistroke? currentStrokeDetectedShape;
  final SelectResult? currentSelection;
  final void Function(EditorImage image)? setAsBackground;
  final ValueChanged<RenderObject>? onRenderObjectChange;

  final bool currentToolIsSelect;

  final double currentScale;

  static const defaultBackgroundColor = Color(0xFFFCFCFC);

  @override
  State<InnerCanvas> createState() => _InnerCanvasState();
}

class _InnerCanvasState extends State<InnerCanvas> {
  final _quillScrollController = ScrollController();

  Listenable? _cachedPageListenable;
  Object? _cachedPageIdentity;
  Listenable? _dryRepaint;
  Listenable? _liveRepaint;
  Listenable? _shapesRepaint;

  void _syncMergedListenables(Object page, Listenable eraserCursorPos,
      Listenable liveStrokeRepaint, Listenable shapesRepaint) {
    if (identical(_cachedPageIdentity, page) &&
        identical(_cachedPageListenable, widget.redrawPageListenable)) {
      return;
    }
    _cachedPageIdentity = page;
    _cachedPageListenable = widget.redrawPageListenable;
    final pageListenable = widget.redrawPageListenable;
    _dryRepaint = Listenable.merge([
      ?pageListenable,
      eraserCursorPos,
    ]);
    _liveRepaint = Listenable.merge([
      liveStrokeRepaint,
      ?pageListenable,
    ]);
    _shapesRepaint = Listenable.merge([
      shapesRepaint,
      ?pageListenable,
    ]);
  }

  @override
  void dispose() {
    _quillScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final brightness = theme.brightness;
    final invert = stows.editorAutoInvert.value && brightness == .dark;
    final invertColorScheme =
        !stows.editorAutoInvert.value && brightness == .dark;

    final Color backgroundColor =
        widget.coreInfo.backgroundColor ?? InnerCanvas.defaultBackgroundColor;

    final primaryColor = colorScheme.primary.withInversion(invertColorScheme);
    final secondaryColor = colorScheme.secondary.withInversion(
      invertColorScheme,
    );

    if (widget.coreInfo.pages.isEmpty ||
        widget.pageIndex < 0 ||
        widget.pageIndex >= widget.coreInfo.pages.length) {
      return SizedBox(width: widget.width, height: widget.height);
    }

    final page = widget.coreInfo.pages[widget.pageIndex];
    // Prevent dismissed/inactive Quill editors from stealing focus or
    // bouncing the soft keyboard back open when not in text-editing mode.
    page.quill.focusNode.canRequestFocus =
        widget.textEditing && !widget.coreInfo.readOnly;
    _syncMergedListenables(
      page,
      page.eraserCursorPos,
      page.liveStrokeRepaint,
      page.editableShapesController.repaint,
    );

    // Building a QuillEditor is comparatively expensive, and most pages
    // have no typed text: only build it when there is text to show or
    // the user is actually in text-editing mode. Switching to the text
    // tool rebuilds InnerCanvas with textEditing=true, so the editor
    // appears then.
    final showQuillEditor =
        widget.textEditing || !page.quill.controller.document.isEmpty();
    final quillEditor = showQuillEditor
        ? QuillEditor(
            controller:
                widget.coreInfo.pages[widget.pageIndex].quill.controller,
            config: QuillEditorConfig(
              customStyles: SaberQuillStyles.get(
                invert: invert,
                secondary: colorScheme.secondary,
                lineHeight: widget.coreInfo.lineHeight,
              ),
              scrollable: false,
              autoFocus: false,
              expands: true,
              placeholder: widget.textEditing
                  ? t.editor.quill.typeSomething
                  : null,
              showCursor: true,
              keyboardAppearance: invert ? .dark : .light,
              padding: .only(
                top: widget.coreInfo.lineHeight * 1.2,
                left: widget.coreInfo.lineHeight * 0.5,
                right: widget.coreInfo.lineHeight * 0.5,
                bottom: widget.coreInfo.lineHeight * 0.5,
              ),
              showCodeBlockLineNumbers: false,
            ),
            scrollController: _quillScrollController,
            focusNode: widget.coreInfo.pages[widget.pageIndex].quill.focusNode,
          )
        : null;

    final imageAndTextStack = Stack(
      clipBehavior: Clip.none,
      children: [
        if (page.backgroundImage != null)
          CanvasImage(
            filePath: widget.coreInfo.filePath,
            image: page.backgroundImage!,
            pageSize: Size(widget.width, widget.height),
            setAsBackground: null,
            isBackground: true,
            readOnly: true,
          ),
        for (int i = 0; i < page.images.length; i++)
          CanvasImage(
            filePath: widget.coreInfo.filePath,
            image: page.images[i],
            pageSize: Size(widget.width, widget.height),
            setAsBackground: widget.setAsBackground,
            readOnly: widget.coreInfo.readOnly || !widget.currentToolIsSelect,
            allowAlwaysShowLockBadge: !widget.coreInfo.readOnly,
            selected:
                widget.currentSelection?.images.contains(page.images[i]) ??
                false,
          ),
        // Text layer sits above placed and background images so typed text
        // never renders behind photos; IgnorePointer lets pointers pass through
        // to photos when not in text-editing mode.
        Positioned(
          top: 0,
          left: 0,
          width: widget.width,
          height: widget.height,
          child: IgnorePointer(
            ignoring: widget.coreInfo.readOnly || !widget.textEditing,
            child: quillEditor,
          ),
        ),
      ],
    );

    final hasOuterDeferredHandler = CanvasDeferredPointerScope.exists(context);

    // Two sibling RepaintBoundary layers: dry ink (background + strokes)
    // below, editable shapes above. Dragging a shape notifies only the
    // shapes controller's repaint listenable, so the dry layer is not
    // repainted per pointer-move. The shapes painter also listens to the
    // page listenable so non-drag mutations that already call
    // page.redrawStrokes() (undo, erase, add) still refresh the shapes.
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: CanvasBackgroundPainter(
                invert: invert,
                backgroundColor: () {
                  if (page.backgroundImage != null) {
                    return Colors.white;
                  } else {
                    return backgroundColor;
                  }
                }(),
                backgroundPattern: () {
                  if (page.backgroundImage != null) {
                    return CanvasBackgroundPattern.none;
                  } else {
                    return widget.coreInfo.backgroundPattern;
                  }
                }(),
                lineHeight: widget.coreInfo.lineHeight,
                lineThickness: widget.coreInfo.lineThickness,
                primaryColor: primaryColor,
                secondaryColor: secondaryColor,
              ),
              foregroundPainter: CanvasPainter(
                repaint: _dryRepaint,
                invert: invert,
                strokes: page.strokes,
                laserStrokes: page.laserStrokes,
                // Live stroke is painted by its own layer below, so
                // dry ink never repaints per stylus move.
                currentStroke: null,
                currentSelection: widget.currentSelection,
                primaryColor: primaryColor,
                page: page,
                showPageIndicator: widget.showPageIndicator,
                pageIndex: widget.pageIndex,
                totalPages: widget.coreInfo.pages.length,
                currentScale: widget.currentScale,
                defaultTextStyle: theme.textTheme.bodyMedium!,
              ),
              isComplex: true,
              willChange: true,
              child: SizedBox(
                width: widget.width,
                height: widget.height,
                child: hasOuterDeferredHandler
                    ? imageAndTextStack
                    : DeferredPointerHandler(child: imageAndTextStack),
              ),
            ),
          ),
          Positioned.fill(
            child: RepaintBoundary(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: CanvasPainter(
                    repaint: _liveRepaint,
                    invert: invert,
                    strokes: const [],
                    laserStrokes: const [],
                    currentStroke: widget.currentStroke,
                    currentSelection: null,
                    primaryColor: primaryColor,
                    page: page,
                    showPageIndicator: false,
                    pageIndex: widget.pageIndex,
                    totalPages: widget.coreInfo.pages.length,
                    currentScale: widget.currentScale,
                    defaultTextStyle: theme.textTheme.bodyMedium!,
                    liveStrokeOnly: true,
                  ),
                  isComplex: false,
                  willChange: true,
                ),
              ),
            ),
          ),
          Positioned.fill(
            // A4 only: shapes are clipped to the page so a huge or
            // off-page shape can never paint over neighbouring pages
            // or the toolbar. The infinite whiteboard has no page
            // rect and is not clipped this way.
            child: ClipRect(
              child: RepaintBoundary(
                child: IgnorePointer(
                  child: CustomPaint(
                      painter: EditableShapesPainter(
                        repaint: _shapesRepaint,
                        controller: page.editableShapesController,
                        currentScale: widget.currentScale,
                        invert: invert,
                      ),
                      isComplex: true,
                      willChange: true,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
