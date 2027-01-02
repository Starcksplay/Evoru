import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:collapsible/collapsible.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart' as flutter_quill;
import 'package:keybinder/keybinder.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:pdfrx/pdfrx.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_asset_cache.dart';
import 'package:saber/components/canvas/_circle_stroke.dart';
import 'package:saber/components/canvas/_rectangle_stroke.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/canvas.dart';
import 'package:saber/components/canvas/canvas_gesture_detector.dart';
import 'package:saber/components/canvas/canvas_image.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/gesture_eraser.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/components/canvas/interactive_canvas.dart';
import 'package:saber/components/canvas/save_indicator.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';
import 'package:saber/components/editor/read_only_banner.dart';
import 'package:saber/components/theming/adaptive_alert_dialog.dart';
import 'package:saber/components/theming/adaptive_icon.dart';
import 'package:saber/components/theming/dynamic_material_app.dart';
import 'package:saber/components/theming/saber_theme.dart';
import 'package:saber/components/toolbar/color_bar.dart';
import 'package:saber/components/toolbar/editor_bottom_sheet.dart';
import 'package:saber/components/toolbar/editor_page_manager.dart';
import 'package:saber/components/toolbar/export_pages_dialog.dart';
import 'package:saber/components/toolbar/toolbar.dart';
import 'package:saber/data/drive/drive_backup_service.dart';
import 'package:saber/data/editor/editor_core_info.dart';
import 'package:saber/data/editor/editor_exporter.dart';
import 'package:saber/data/editor/editor_history.dart';
import 'package:saber/data/editor/evoru_clipboard.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/extensions/change_notifier_extensions.dart';
import 'package:saber/data/extensions/matrix4_extensions.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/file_manager/note_position_service.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/stylus_button_service.dart';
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
import 'package:saber/pages/home/whiteboard.dart';
import 'package:sbn/change.dart';

class const _PhotoInfo(final Uint8List bytes, final String extension);

class Editor extends StatefulWidget {
  new({
    super.key,
    String? path,
    this.customTitle,
    this.pdfPath,
    this.embeddedInWhiteboard = false,
  }) : initialPath = path != null
           ? Future.value(path)
           : FileManager.newFilePath('/'),
       needsNaming = path == null;

  final Future<String> initialPath;
  final bool needsNaming;

  final String? customTitle;
  final String? pdfPath;
  final bool embeddedInWhiteboard;

  /// The file extension used by the app.
  /// Files with this extension are
  /// encoded in BSON format.
  static const extension = '.sbn2';

  /// The old file extension used by the app.
  /// Files with this extension are
  /// encoded in JSON format.
  static const extensionOldJson = '.sbn';

  static const double gapBetweenPages = 16;

  /// Returns true if [path] belongs to a hidden file
  /// used by other functions of the app
  static bool isReservedPath(String path) {
    return _reservedFilePaths.any((regex) => regex.hasMatch(path));
  }

  static final _reservedFilePaths = <RegExp>[
    RegExp(RegExp.escape(Whiteboard.filePath)),
  ];

  /// Whether the platform can rasterize a pdf
  static var canRasterPdf = true;

  @override
  State<Editor> createState() => EditorState();
}

class EditorState extends State<Editor> with WidgetsBindingObserver {
  final log = Logger('EditorState');

  late var coreInfo = EditorCoreInfo.placeholder;

  final _canvasGestureDetectorKey = GlobalKey<CanvasGestureDetectorState>();
  final _transformationController = TransformationController();
  double get scrollY {
    final transformation = _transformationController.value;
    final scale = transformation.approxScale;
    final translation = transformation.getTranslation();
    if (!scale.isFinite || scale <= 0) return translation.y;
    return translation.y / scale;
  }

  var history = EditorHistory();

  /// While true, Quill change events are not recorded in [history].
  /// Set when clearing/restoring the A4 whiteboard's text wholesale,
  /// which is already a single [HistoricClearBoard] entry.
  var _suppressQuillHistory = false;

  late bool needsNaming = widget.needsNaming && stows.editorPromptRename.value;

  late Tool _currentTool = () {
    switch (stows.lastTool.value) {
      case .fountainPen:
        if (Pen.currentPen.toolId != stows.lastTool.value) {
          Pen.currentPen = Pen.fountainPen();
        }
        return Pen.currentPen;
      case .ballpointPen:
        if (Pen.currentPen.toolId != stows.lastTool.value) {
          Pen.currentPen = Pen.ballpointPen();
        }
        return Pen.currentPen;
      case .shapePen:
        return ShapePen.currentShapePen;
      case .highlighter:
        return Highlighter.currentHighlighter;
      case .pencil:
        return Pencil.currentPencil;
      case .eraser:
        return Eraser();
      case .select:
        return Select.currentSelect;
      case .textEditing:
        return Tool.textEditing;
      case .laserPointer:
        return LaserPointer.currentLaserPointer;
    }
  }();
  Tool get currentTool => _currentTool;
  set currentTool(Tool tool) {
    _currentTool = tool;
    if (tool is! Eraser) {
      _lastNonEraserTool = tool;
      _clearEraserCursor();
    }
    if (tool is! RecolorPen) {
      stows.lastTool.value = tool.toolId;
    }
  }

  void _clearEraserCursor() {
    for (final page in coreInfo.pages) {
      if (page.eraserCursorPos.value != null) {
        page.eraserCursorPos.value = null;
      }
    }
  }

  ValueNotifier<SavingState> savingState = ValueNotifier(SavingState.saved);
  Timer? _delayedSaveTimer;
  Timer? _drivePeriodicBackupTimer;
  var _lastStylusActivityTime = DateTime.fromMillisecondsSinceEpoch(0);
  var _hasUnsyncedDriveChanges = false;
  var _consecutiveSaveFailures = 0;
  var _exitPending = false;
  var _allowForcedPop = false;
  @visibleForTesting
  Future<void> Function()? debugSaveOverride;
  @visibleForTesting
  var exitSaveTimeout = const Duration(seconds: 4);

  // used to prevent accidentally drawing when pinch zooming
  var lastSeenPointerCount = 0;
  Timer? _lastSeenPointerCountTimer;

  ValueNotifier<QuillStruct?> quillFocus = ValueNotifier(null);

  /// The last non-Eraser [currentTool] value.
  late Tool _lastNonEraserTool = Pen.currentPen;

  /// If the stylus button is pressed, or was pressed, during the current draw gesture.
  ///
  /// For now, this also includes when an [PointerDeviceKind.inverseStylus] is
  /// used since the stylus rear-end and stylus button currently act the same.
  /// If we add customized button bindings, we may have to separate this again.
  var stylusButtonWasPressed = false;
  var _toolbarCollapsed = false;
  var _isLoadingNote = true;
  double _lastBottomViewInset = 0;

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    if (!mounted) return;
    final view = View.maybeOf(context);
    if (view == null) return;
    final bottomInset = view.viewInsets.bottom;
    final wasKeyboardOpen = _lastBottomViewInset > 0;
    _lastBottomViewInset = bottomInset;
    // When the user dismisses the Android soft keyboard, unfocus Quill cleanly
    // so flutter_quill's dirty-focus path cannot bounce the keyboard back open.
    if (wasKeyboardOpen && bottomInset == 0 && currentTool == Tool.textEditing) {
      final anyFocused = coreInfo.pages.any((p) => p.quill.focusNode.hasFocus);
      if (anyFocused) {
        _dismissTextEditing(keepTool: true);
      }
    }
  }

  void _dismissTextEditing({bool keepTool = false}) {
    for (final page in coreInfo.pages) {
      page.quill.controller.skipRequestKeyboard = true;
      page.quill.controller.ignoreFocusOnTextChange = true;
      page.quill.focusNode.canRequestFocus = keepTool && !coreInfo.readOnly;
      page.quill.focusNode.unfocus();
      if (!page.quill.controller.selection.isCollapsed) {
        page.quill.controller.updateSelection(
          TextSelection.collapsed(
            offset: page.quill.controller.selection.extentOffset,
          ),
          flutter_quill.ChangeSource.local,
        );
      }
    }
    if (!keepTool) {
      quillFocus.value = null;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.hide'));
  }

  EditorImage? _hitTestPageImage(
    EditorPage page,
    Offset localPos, {
    bool includeHandles = false,
  }) {
    for (int i = page.images.length - 1; i >= 0; i--) {
      final img = page.images[i];
      if (CanvasImage.hitTestImage(
        img,
        localPos,
        includeHandles: includeHandles,
      )) {
        return img;
      }
    }
    return null;
  }

  EditorImage? _hitTestPageImageLockBadge(EditorPage page, Offset localPos) {
    for (int i = page.images.length - 1; i >= 0; i--) {
      final img = page.images[i];
      if (CanvasImage.hitTestLockBadge(img, localPos, page.size)) {
        return img;
      }
    }
    return null;
  }

  bool get _isLockBadgeVisible =>
      !coreInfo.readOnly &&
      (currentTool is Select || stows.alwaysShowImageLock.value);

  /// Returns whether [localPos] (in page coordinates) falls inside the active
  /// `Select` tool selection on [pageIndex] (outline, strokes, shapes, or
  /// resize/rotate handles). Used so touching over an image that sits inside
  /// or underneath an active lasso selection drags the selection instead of
  /// being swallowed by `CanvasImage`.
  bool _isPointInsideActiveSelection(int pageIndex, Offset localPos) {
    final activeSelect = Select.currentSelect;
    if (!activeSelect.doneSelecting ||
        activeSelect.selectResult.pageIndex != pageIndex) {
      return false;
    }
    if (activeSelect.selectResult.path.contains(localPos)) return true;
    final scale = _transformationController.value.approxScale.clamp(0.4, 2.5);
    final hitTol = 32.0 / scale;
    for (final s in activeSelect.selectResult.strokes) {
      if (Select.distanceToStroke(localPos, s) <= hitTol) return true;
    }
    for (final s in activeSelect.selectResult.shapes) {
      if (s.hitTestBody(localPos, hitTol)) return true;
    }
    if (activeSelect.isResizeMode) {
      final handleHitRadius = (44.0 / scale).clamp(28.0, 85.0);
      final box = Select.selectionBox(activeSelect.selectResult, scale);
      if (!box.isEmpty) {
        final rotPos = Select.rotationHandlePosition(
          box,
          scale,
          aboveWouldClip: Select.rotationHandleAboveWouldClip(box, scale),
        );
        if ((localPos - rotPos).distance <= handleHitRadius) return true;
        for (final corner in [
          box.topLeft,
          box.topRight,
          box.bottomRight,
          box.bottomLeft,
        ]) {
          if ((localPos - corner).distance <= handleHitRadius * 0.95) {
            return true;
          }
        }
      }
    }
    return false;
  }

  bool _isImageInteractionAt(Offset globalPos) {
    if (coreInfo.readOnly) return false;
    final pIdx = onWhichPageIsFocalPoint(globalPos);
    if (pIdx == null) return false;
    final page = coreInfo.pages[pIdx];
    if (page.renderBox == null || page.images.isEmpty) return false;
    final localPos = page.renderBox!.globalToLocal(globalPos);
    if (currentTool is Select && _isPointInsideActiveSelection(pIdx, localPos)) {
      return false;
    }
    final hit = _hitTestPageImage(page, localPos, includeHandles: true);
    if (hit == null || hit.locked) return false;
    return identical(hit, CanvasImage.activeImage);
  }

  // Lenovo Tab Pen Plus Bluetooth button controller (keyCodes 600-604)
  LenovoStylusButtonController? _lenovoStylusController;
  var _isDrawingStroke = false;

  // Temporary 1-finger tap + drag Lasso state
  Tool? _toolBeforeFingerLasso;
  int? _fingerLassoPageIndex;

  void _syncLenovoStylusButtonListener() {
    if (stows.evoruLenovoStylusButtonEnabled.value) {
      _lenovoStylusController ??= LenovoStylusButtonController(
        getCurrentTool: () => currentTool,
        setCurrentTool: (tool) {
          currentTool = tool;
          if (mounted) setState(() {});
        },
        isActivelyDrawing: () => _isDrawingStroke,
        onBeforeActivateTempEraser: () {
          if (Pen.currentStroke != null) {
            Pen.currentStroke = null;
          }
        },
      );
      final controller = _lenovoStylusController!;
      unawaited(
        StylusButtonService.instance.attach(controller.handleKeyEvent),
      );
    } else {
      final prev = _lenovoStylusController;
      if (prev != null) {
        unawaited(StylusButtonService.instance.detach(prev.handleKeyEvent));
      }
      prev?.dispose();
      _lenovoStylusController = null;
    }
  }

  /// Global safety net: no transient gesture flag may ever stay stuck
  /// after a pointer up/cancel, an exception, or a tool switch. A stuck
  /// _editingEditableShape/_rotatingSelection/_resizingSelection/
  /// _isDrawingStroke (or a stale Pen.currentStroke/dragPageIndex) made
  /// every later gesture a no-op: no drawing, no erasing, no tool use.
  void _resetTransientGestureFlags() {
    _cancelHoldToSnap();
    _isDrawingStroke = false;
    if (_editingEditableShape) {
      final pageIdx = _editableShapePageIndex;
      if (pageIdx != null && pageIdx >= 0 && pageIdx < coreInfo.pages.length) {
        try {
          coreInfo.pages[pageIdx].editableShapesController.onPointerUp();
        } catch (_) {}
      }
    }
    _editingEditableShape = false;
    _editableShapePageIndex = null;
    _rotatingSelection = false;
    Select.currentSelect.isRotatingSelection = false;
    _resizingSelection = false;
    _rotatePivot = null;
    _rotateAppliedAngle = 0;
    _resizeFixedCorner = null;
    _resizeLastBounds = null;
    _resizeOrigBounds = null;
    _resizeOrigShapeJsons = const [];
    _stretchingLine = null;
    _stretchingEndIndex = -1;
    _stretchAnchorEnd = null;
    _stretchOrigStart = null;
    _stretchOrigEnd = null;
    // Discarding a live stroke must repaint its layer: clearing
    // Pen.currentStroke alone left the ink painted on the live
    // canvas with no model entry (ghost the eraser cannot reach)
    // after a pointer cancel / early return / exception.
    final livePageIndex = Pen.currentStroke?.pageIndex ?? dragPageIndex;
    dragPageIndex = null;
    if (Pen.currentStroke != null) {
      Pen.currentStroke = null;
      if (livePageIndex != null &&
          livePageIndex >= 0 &&
          livePageIndex < coreInfo.pages.length) {
        coreInfo.pages[livePageIndex].redrawLiveStroke();
        coreInfo.pages[livePageIndex].redrawStrokes();
      }
    }
    LaserPointer.isDrawing = false;
    if (currentTool is RecolorPen) {
      (currentTool as RecolorPen).cancelDrag();
    }
    if (currentTool is Eraser) {
      final eraser = currentTool as Eraser;
      eraser.onDragEnd();
      eraser.onPreciseDragEnd();
    }
  }

  void _restoreToolAfterFingerLasso() {
    final prev = _toolBeforeFingerLasso;
    _toolBeforeFingerLasso = null;
    if (prev != null &&
        currentTool is Select &&
        !Select.currentSelect.doneSelecting) {
      currentTool = prev;
    }
  }

  void _onFingerLassoStart(Offset startGlobalPos, Offset currentGlobalPos) {
    try {
      _onFingerLassoStartImpl(startGlobalPos, currentGlobalPos);
    } catch (e, st) {
      log.warning('Finger lasso start failed; resetting gesture state', e, st);
      _fingerLassoPageIndex = null;
      Select.currentSelect.unselect();
      _restoreToolAfterFingerLasso();
      _resetTransientGestureFlags();
      if (mounted) setState(() {});
    }
  }

  void _onFingerLassoStartImpl(Offset startGlobalPos, Offset currentGlobalPos) {
    if (coreInfo.readOnly) return;
    final pageIdx =
        onWhichPageIsFocalPoint(startGlobalPos) ??
        onWhichPageIsFocalPoint(currentGlobalPos);
    if (pageIdx == null) return;
    final page = coreInfo.pages[pageIdx];
    if (page.renderBox == null) return;

    HapticFeedback.selectionClick();
    Pen.currentStroke = null;
    _isDrawingStroke = false;
    if (currentTool is! Select) {
      _toolBeforeFingerLasso ??= currentTool;
      currentTool = Select.currentSelect;
    }
    _fingerLassoPageIndex = pageIdx;
    final localStart = page.renderBox!.globalToLocal(startGlobalPos);
    final localCurrent = page.renderBox!.globalToLocal(currentGlobalPos);
    Select.currentSelect.rectangleMode =
        stows.evoruSelectRectangleMode.value;
    Select.currentSelect.onDragStart(localStart, pageIdx);
    Select.currentSelect.onDragUpdate(localCurrent);
    page.redrawStrokes();
    if (mounted) setState(() {});
  }

  void _onFingerLassoUpdate(Offset currentGlobalPos) {
    try {
      final pageIdx = _fingerLassoPageIndex;
      if (pageIdx == null || pageIdx >= coreInfo.pages.length) return;
      final page = coreInfo.pages[pageIdx];
      if (page.renderBox == null) return;
      final localPos = page.renderBox!.globalToLocal(currentGlobalPos);
      Select.currentSelect.onDragUpdate(localPos);
      _schedulePageRedraw(page);
    } catch (e, st) {
      log.warning('Finger lasso update failed; cancelling lasso', e, st);
      _onFingerLassoCancel();
    }
  }

  void _onFingerLassoEnd(Offset endGlobalPos) {
    final pageIdx = _fingerLassoPageIndex;
    _fingerLassoPageIndex = null;
    try {
      if (pageIdx == null || pageIdx >= coreInfo.pages.length) return;
      final page = coreInfo.pages[pageIdx];
      if (page.renderBox != null) {
        final localPos = page.renderBox!.globalToLocal(endGlobalPos);
        Select.currentSelect.onDragUpdate(localPos);
      }
      Select.currentSelect.onDragEnd(
        page.strokes,
        page.images,
        page.editableShapesController,
        _transformationController.value.approxScale,
      );
      page.redrawStrokes();
    } catch (e, st) {
      log.warning('Finger lasso end failed; resetting gesture state', e, st);
      Select.currentSelect.unselect();
    } finally {
      // Empty selection, missing page, or exception: the temporary
      // Select tool must never stay stuck after a finger scribble.
      if (Select.currentSelect.selectResult.isEmpty) {
        Select.currentSelect.unselect();
        _restoreToolAfterFingerLasso();
      }
      _isDrawingStroke = false;
      Pen.currentStroke = null;
      if (mounted) setState(() {});
    }
  }

  void _onFingerLassoCancel() {
    final pageIdx = _fingerLassoPageIndex;
    _fingerLassoPageIndex = null;
    try {
      Select.currentSelect.unselect();
      if (pageIdx != null && pageIdx < coreInfo.pages.length) {
        coreInfo.pages[pageIdx].redrawStrokes();
      }
    } finally {
      _restoreToolAfterFingerLasso();
      _isDrawingStroke = false;
      Pen.currentStroke = null;
      if (mounted) setState(() {});
    }
  }

  // Interactive line endpoint stretching & shape corner resizing in Select tool
  Stroke? _stretchingLine;
  var _stretchingEndIndex = -1; // 0 = start, 1 = end
  Offset? _stretchAnchorEnd;
  Offset? _stretchOrigStart;
  Offset? _stretchOrigEnd;

  var _resizingSelection = false;
  var _rotatingSelection = false;
  Offset? _rotatePivot;
  double _rotateStartAngle = 0;
  double _rotateAppliedAngle = 0;
  Offset? _resizeFixedCorner;
  // Pointer-to-content-corner offset captured when a (padded) corner
  // handle is grabbed, so resizing does not jump by the padding.
  Offset _resizeGrabOffset = Offset.zero;
  Rect? _resizeLastBounds;
  Rect? _resizeOrigBounds;
  List<Map<String, dynamic>> _resizeOrigShapeJsons = const [];

  /// A4 hard-wall rect: inset by half the thickest common pen
  /// (size 7 -> 3.5) so a centreline stopped at the wall puts its
  /// ink edge exactly flush with the sheet edge instead of half a
  /// line hanging outside the page vertically/horizontally. Ink
  /// still reaches the very edge; only the centreline stops half
  /// a stroke short. Shape drags (via the controller) and lasso
  /// move/resize/rotate/stretch all stop here; the infinite
  /// whiteboard never sets pageBounds.
  static Rect _pageWallRect(Size pageSize) =>
      (Offset.zero & pageSize).deflate(3.5);

  // Parametric editable shapes + Hold-to-Snap (deliberate 700ms still pause)
  var _editingEditableShape = false;
  int? _editableShapePageIndex;
  Timer? _holdToSnapTimer;
  Offset? _holdAnchorPos;
  static const _holdToSnapDuration = Duration(milliseconds: 550);
  static const _holdMoveThresholdPx = 16.0; // screen px; 4 world units reset on hand tremor, timer never fired
  static var _nextEditableShapeId = 0;
  final List<EditableShape> _erasedEditableShapes = [];
  var _dynamicEraserRadius = 10.0;
  final Set<EditorPage> _dirtyPagesForFrame = {};
  var _frameRedrawScheduled = false;
  var _lastEvictedCenterPage = -1;
  double? _initialScrollY;

  void _onViewportTransformChanged() {
    if (!mounted || coreInfo.pages.isEmpty) return;
    final center = currentPageIndex;
    if (stows.rememberLastPage.value &&
        !_isLoadingNote &&
        coreInfo.filePath.isNotEmpty &&
        coreInfo.filePath != Whiteboard.filePath) {
      NotePositionService.instance.savePosition(
        coreInfo.filePath,
        pageIndex: center,
        scrollY: scrollY,
      );
    }
    if (coreInfo.pages.length <= 3) return;
    if (center == _lastEvictedCenterPage) return;
    _lastEvictedCenterPage = center;
    _evictDerivedCachesOutsideWindow(center, windowRadius: 1);
  }

  void _evictDerivedCachesOutsideWindow(
    int centerPageIndex, {
    int windowRadius = 1,
  }) {
    for (int i = 0; i < coreInfo.pages.length; i++) {
      if ((i - centerPageIndex).abs() > windowRadius) {
        coreInfo.pages[i].releaseDerivedCaches();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      unawaited(_handleAppPaused());
    }
  }

  Future<void> _handleAppPaused() async {
    if (stows.rememberLastPage.value &&
        !_isLoadingNote &&
        coreInfo.filePath.isNotEmpty &&
        coreInfo.filePath != Whiteboard.filePath) {
      NotePositionService.instance.savePosition(
        coreInfo.filePath,
        pageIndex: currentPageIndex,
        scrollY: scrollY,
        immediate: true,
      );
    }
    if (!coreInfo.readOnly && savingState.value == SavingState.waitingToSave) {
      await saveToFile();
    }
    if (!coreInfo.readOnly && coreInfo.filePath.isNotEmpty) {
      _hasUnsyncedDriveChanges = false;
      unawaited(DriveBackupService.instance.backupSingleNote(coreInfo.filePath));
    }
    PaintingBinding.instance.imageCache.clear();
    if (mounted && coreInfo.pages.isNotEmpty) {
      final activePage = currentPageIndex;
      for (int i = 0; i < coreInfo.pages.length; i++) {
        if (i != activePage && !coreInfo.pages[i].isRendered) {
          coreInfo.pages[i].releaseDerivedCaches();
        }
      }
    }
  }

  void _schedulePageRedraw(EditorPage page) {
    _dirtyPagesForFrame.add(page);
    if (_frameRedrawScheduled) return;
    _frameRedrawScheduled = true;
    SchedulerBinding.instance.scheduleFrameCallback((_) {
      _frameRedrawScheduled = false;
      if (!mounted) {
        _dirtyPagesForFrame.clear();
        return;
      }
      final pagesToRedraw = List<EditorPage>.from(_dirtyPagesForFrame);
      _dirtyPagesForFrame.clear();
      for (final p in pagesToRedraw) {
        p.redrawStrokes();
      }
    });
  }

  final Set<EditorPage> _dirtyLivePagesForFrame = {};
  var _liveFrameRedrawScheduled = false;

  /// Coalesced per-frame repaint of ONLY the live-stroke layer.
  /// Committed strokes, selection and shapes are not repainted.
  void _scheduleLiveStrokeRedraw(EditorPage page) {
    _dirtyLivePagesForFrame.add(page);
    if (_liveFrameRedrawScheduled) return;
    _liveFrameRedrawScheduled = true;
    SchedulerBinding.instance.scheduleFrameCallback((_) {
      _liveFrameRedrawScheduled = false;
      final pages = List<EditorPage>.from(_dirtyLivePagesForFrame);
      _dirtyLivePagesForFrame.clear();
      if (!mounted) return;
      for (final p in pages) {
        p.redrawLiveStroke();
      }
    });
  }

  void _cancelHoldToSnap() {
    _holdToSnapTimer?.cancel();
    _holdToSnapTimer = null;
    _holdAnchorPos = null;
  }

  void _resetHoldToSnap(Offset pos, EditorPage page) {
    if (!stows.evoruShapeAssistantEnabled.value ||
        _editingEditableShape ||
        currentTool is! Pen ||
        currentTool is Highlighter ||
        currentTool is ShapePen ||
        Pen.currentStroke == null) {
      _cancelHoldToSnap();
      return;
    }
    final scale = _transformationController.value.approxScale;
    if (_holdAnchorPos == null ||
        (pos - _holdAnchorPos!).distance >= _holdMoveThresholdPx / scale) {
      _holdAnchorPos = pos;
      _holdToSnapTimer?.cancel();
      _holdToSnapTimer = Timer(
        _holdToSnapDuration,
        () => _triggerHoldToSnap(page),
      );
    }
  }

  EditableShape _buildEditableShapeFromDetected(
    DetectedShape detected,
    Stroke stroke,
  ) {
    final id = 'shape_${++_nextEditableShapeId}';
    final squareCaps = stows.evoruSquareLineCaps.value;
    return switch (detected) {
      DetectedLine(:final start, :final end) => EditableLine(
        id: id,
        start: start,
        end: end,
        color: stroke.color,
        strokeWidth: stroke.options.size,
        squareCaps: squareCaps,
      ),
      DetectedArrow(:final start, :final end) => EditableArrow(
        id: id,
        tail: start,
        tip: end,
        color: stroke.color,
        strokeWidth: stroke.options.size,
        squareCaps: squareCaps,
      ),
      DetectedChevron(:final arm1, :final tip, :final arm2) => EditableChevron(
        id: id,
        arm1: arm1,
        tip: tip,
        arm2: arm2,
        color: stroke.color,
        strokeWidth: stroke.options.size,
        squareCaps: squareCaps,
      ),
      DetectedOval(:final rect) => EditableOval(
        id: id,
        rect: rect,
        color: stroke.color,
        strokeWidth: stroke.options.size,
        squareCaps: squareCaps,
      ),
      DetectedRect(:final rect) => EditableRect(
        id: id,
        rect: rect,
        color: stroke.color,
        strokeWidth: stroke.options.size,
        squareCaps: squareCaps,
      ),
      DetectedPolygon(:final vertices) => EditablePolygon(
        id: id,
        vertices: List<Offset>.from(vertices),
        color: stroke.color,
        strokeWidth: stroke.options.size,
        squareCaps: squareCaps,
      ),
      DetectedParabola(:final points) => EditableParabola.fromPoints(
        id: id,
        points: points,
        color: stroke.color,
        strokeWidth: stroke.options.size,
        squareCaps: squareCaps,
      ),
      DetectedSine(:final points) => EditableSine.fromPoints(
        id: id,
        points: points,
        color: stroke.color,
        strokeWidth: stroke.options.size,
        squareCaps: squareCaps,
      ),
      DetectedDelimiter(
        :final kind,
        :final start,
        :final end,
        :final depth
      ) =>
        EditableDelimiter(
          id: id,
          kind: kind,
          start: start,
          end: end,
          depth: depth,
          color: stroke.color,
          strokeWidth: stroke.options.size,
          squareCaps: squareCaps,
        ),
    };
  }

  /// If [shape] is a parabola sharing an endpoint with an existing
  /// same-side parabola, connect them into one sine-like shape with a
  /// junction max/min handle. Returns (shapeToAdd, removedParabola).
  (EditableShape, EditableParabola?) _maybeConnectParabola(
    EditableShapesController controller,
    EditableShape shape,
    double scale,
  ) {
    if (shape is! EditableParabola) return (shape, null);
    final connected = controller.tryConnectParabola(
      shape,
      tolerance: 40.0 / scale,
      id: 'shape_${++_nextEditableShapeId}',
    );
    if (connected == null) return (shape, null);
    return (connected.$1, connected.$2);
  }

  void _triggerHoldToSnap(EditorPage page) {
    if (!stows.evoruShapeAssistantEnabled.value ||
        !mounted ||
        _editingEditableShape ||
        dragPageIndex == null) return;
    final stroke = Pen.currentStroke;
    if (stroke == null) return;

    try {
      final detected = ShapeRecognizer.recognize(
        stroke.rawCenterPoints,
        scale: _transformationController.value.approxScale,
      );
      if (detected == null) return;

      var shape = _buildEditableShapeFromDetected(detected, stroke);

      stroke
        ..options.isComplete = true
        ..markPolygonNeedsUpdating();
      Pen.currentStroke = null;
      final controller = page.editableShapesController;
      controller.canonicalArrowMold = stows.evoruCanonicalArrowMold.value;
      controller.mirrorHandles = stows.evoruMirrorShapeHandles.value;
      controller.pageBounds = _pageWallRect(page.size);
      if (shape is EditableLine) {
        final merged = controller.tryMergeContinuationLine(
          shape,
          snapRadius: 28.0 / _transformationController.value.approxScale,
        );
        if (merged != null) {
          final (mergedLine, beforeJson) = merged;
          controller.selectedShape = mergedLine;
          _cancelHoldToSnap();
          history.recordChange(
            HistoricShapeEdit(
              pageIndex: dragPageIndex!,
              beforeJson: beforeJson,
              afterJson: mergedLine.toJson(),
            ),
          );
          HapticFeedback.selectionClick();
          page.redrawStrokes();
          setState(() {});
          autosaveAfterDelay();
          return;
        }
      }
      controller.snapNewShapeToNeighbors(
        shape,
        snapRadius: 28.0 / _transformationController.value.approxScale,
      );
      final snapSideEffects = List<ShapeEditDelta>.of(
        controller.lastSnapSideEffects,
      );
      final (connectedShape, removedParabola) = _maybeConnectParabola(
        controller,
        shape,
        _transformationController.value.approxScale,
      );
      shape = connectedShape;
      final added = controller.addShape(
        shape,
        clampToPageRect: Offset.zero & page.size,
      );
      if (removedParabola != null) {
        history.recordChange(
          HistoricShapeDelete(
            pageIndex: dragPageIndex!,
            shapes: [removedParabola.clone()],
          ),
        );
      }
      // Only live-adjust the handle actually under the pen: a lone '<'
      // ends on arm2, and grabbing its tip (handle 1) collapsed it
      // into a '7'; a flipped shaft must adjust its tail, not the joint.
      controller.beginLiveAdjustAfterSnap(
        added,
        handleIndex: EditableShapesController.liveAdjustHandleIndex(
          added,
          stroke.rawCenterPoints.last,
          _transformationController.value.approxScale,
        ),
      );
      _editingEditableShape = true;
      _editableShapePageIndex = dragPageIndex;
      _cancelHoldToSnap();
      if (snapSideEffects.isNotEmpty) {
        // Single-step Undo/Redo: removes the new column/row and restores all
        // auto-extended table lines atomically.
        history.recordChange(
          HistoricShapeAdd(
            pageIndex: dragPageIndex!,
            shapes: [shape.clone()],
            sideEffects: [
              for (final e in snapSideEffects) (e.beforeJson, e.afterJson),
            ],
          ),
        );
      } else {
        // 2-step Undo: 1st = raw freehand stroke added, 2nd = converted to EditableShape
        history.recordChange(HistoricAdd(strokes: [stroke], images: []));
        history.recordChange(
          HistoricShapeConvert(
            pageIndex: dragPageIndex!,
            rawStroke: stroke,
            shape: shape.clone(),
          ),
        );
      }
      HapticFeedback.selectionClick();
      page.redrawStrokes();
      setState(() {});
      autosaveAfterDelay();
    } catch (_) {
      // Never leave hold-to-snap or gesture/scroll state trapped on recognition error
      _cancelHoldToSnap();
      _isDrawingStroke = false;
      _editingEditableShape = false;
      _editableShapePageIndex = null;
      Pen.currentStroke = null;
      if (mounted) setState(() {});
    }
  }

  @override
  void initState() {
    WidgetsBinding.instance.addObserver(this);
    _transformationController.addListener(_onViewportTransformChanged);
    DynamicMaterialApp.addFullscreenListener(_setState);
    if (stows.stylusOnlyOnOpen.value && stows.editorFingerDrawing.value) {
      stows.editorFingerDrawing.value = false;
    }
    _drivePeriodicBackupTimer = Timer.periodic(
      const Duration(minutes: 15),
      (_) {
        if (!mounted ||
            coreInfo.readOnly ||
            coreInfo.filePath.isEmpty ||
            !_hasUnsyncedDriveChanges) {
          return;
        }
        final idleSec = DateTime.now()
            .difference(_lastStylusActivityTime)
            .inSeconds;
        if (idleSec >= 10) {
          _hasUnsyncedDriveChanges = false;
          unawaited(
            DriveBackupService.instance.backupSingleNote(coreInfo.filePath),
          );
        }
      },
    );

    _initAsync();
    _assignKeybindings();
    stows.evoruLenovoStylusButtonEnabled.addListener(
      _syncLenovoStylusButtonListener,
    );
    _syncLenovoStylusButtonListener();

    super.initState();
  }

  void _initAsync() async {
    try {
      final filePath = await widget.initialPath;
      if (!mounted) return;
      filenameTextEditingController.text = p.basename(filePath);

      if (needsNaming) {
        filenameTextEditingController.selection = TextSelection(
          baseOffset: 0,
          extentOffset: filenameTextEditingController.text.length,
        );
      }

      await _loadCoreInfo(filePath);
      if (!mounted) return;

      if (widget.pdfPath != null) {
        await importPdfFromFilePath(widget.pdfPath!);
      }
    } finally {
      if (mounted && _isLoadingNote) {
        setState(() => _isLoadingNote = false);
      }
    }
  }

  Future _loadCoreInfo(String filePath) async {
    // Load the saved scroll position in parallel only for existing notes
    // (brand-new unsaved paths have no persisted position to restore).
    final shouldLoadPos = stows.rememberLastPage.value &&
        filePath.isNotEmpty &&
        filePath != Whiteboard.filePath &&
        (FileManager.doesFileExist('$filePath${Editor.extension}') ||
            FileManager.doesFileExist('$filePath${Editor.extensionOldJson}'));
    final positionLoaded = shouldLoadPos
        ? NotePositionService.instance.ensureLoaded()
        : null;
    final loadedInfo = await EditorCoreInfo.loadFromFilePath(filePath);
    if (positionLoaded != null) {
      await positionLoaded;
    }
    if (!mounted) {
      loadedInfo.dispose();
      return;
    }
    coreInfo = loadedInfo;
    if (coreInfo.readOnly) {
      log.info('Loaded file as read-only: ${coreInfo.readOnlyReason}');
    }

    if (stows.rememberLastPage.value &&
        filePath.isNotEmpty &&
        filePath != Whiteboard.filePath) {
      final savedPos = NotePositionService.instance.getPosition(filePath);
      if (savedPos != null) {
        _initialScrollY = savedPos.scrollY;
        if (savedPos.pageIndex >= 0 &&
            savedPos.pageIndex < coreInfo.pages.length) {
          coreInfo.initialPageIndex = savedPos.pageIndex;
        }
      }
    }

    for (int pageIndex = 0; pageIndex < coreInfo.pages.length; pageIndex++) {
      listenToQuillChanges(coreInfo.pages[pageIndex].quill, pageIndex);
    }

    if (coreInfo.isEmpty) {
      createPage(-1);
    } else {
      for (final page in coreInfo.pages) {
        page.backgroundImage?.onMoveImage = onMoveImage;
        page.backgroundImage?.onDeleteImage = onDeleteImage;
        page.backgroundImage?.onMiscChange = _markNonHistoryChangeAndAutosave;
        for (final image in page.images) {
          image.onMoveImage = onMoveImage;
          image.onDeleteImage = onDeleteImage;
          image.onMiscChange = _markNonHistoryChangeAndAutosave;
        }
      }
    }

    if (currentTool == Tool.textEditing) {
      int pageIndex;
      if (coreInfo.initialPageIndex != null) {
        pageIndex = coreInfo.initialPageIndex!;
      } else {
        pageIndex = 0;
      }
      assert(pageIndex < coreInfo.pages.length);

      quillFocus.value = coreInfo.pages[pageIndex].quill
        ..focusNode.requestFocus();
    }

    if (coreInfo.filePath == Whiteboard.filePath &&
        stows.autoClearWhiteboardOnExit.value &&
        Whiteboard.needsToAutoClearWhiteboard) {
      // clear whiteboard (and add to history)
      clearAllPages();

      // save cleared whiteboard
      await saveToFile();
      Whiteboard.needsToAutoClearWhiteboard = false;
    } else {
      setState(() {});
    }

    // Defer non-essential post-open bookkeeping until after the first frame paints
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (coreInfo.filePath.isNotEmpty &&
          coreInfo.filePath != Whiteboard.filePath &&
          coreInfo.readOnlyReason != .corrupted) {
        stows.lastOpenedNotePath.value = coreInfo.filePath;
      }
      if (stows.autoOpenInProgress.value) {
        stows.autoOpenInProgress.value = false;
      }
    });
  }

  void _setState() => setState(() {});

  Keybinding? _ctrlZ, _ctrlY, _ctrlShiftZ;
  void _assignKeybindings() {
    _ctrlZ = Keybinding([
      KeyCode.ctrl,
      KeyCode.from(LogicalKeyboardKey.keyZ),
    ], inclusive: true);
    _ctrlY = Keybinding([
      KeyCode.ctrl,
      KeyCode.from(LogicalKeyboardKey.keyY),
    ], inclusive: true);
    _ctrlShiftZ = Keybinding([
      KeyCode.ctrl,
      KeyCode.shift,
      KeyCode.from(LogicalKeyboardKey.keyZ),
    ], inclusive: true);
    Keybinder.bind(_ctrlZ!, undo);
    Keybinder.bind(_ctrlY!, redo);
    Keybinder.bind(_ctrlShiftZ!, redo);
  }

  void _removeKeybindings() {
    if (_ctrlZ != null) Keybinder.remove(_ctrlZ!);
    if (_ctrlY != null) Keybinder.remove(_ctrlY!);
    if (_ctrlShiftZ != null) Keybinder.remove(_ctrlShiftZ!);
  }

  /// Creates pages until the given page index exists,
  /// plus an extra blank page
  void createPage(int pageIndex) {
    while (pageIndex >= coreInfo.pages.length - 1) {
      final page = EditorPage();
      coreInfo.pages.add(page);
      listenToQuillChanges(page.quill, coreInfo.pages.length - 1);
    }
  }

  void removeExcessPages() {
    bool removedAPage = false;

    // remove excess pages if all pages >= this one are empty
    for (int i = coreInfo.pages.length - 1; i >= 1; --i) {
      final thisPage = coreInfo.pages[i];
      final prevPage = coreInfo.pages[i - 1];
      if (thisPage.isEmpty && prevPage.isEmpty) {
        final page = coreInfo.pages.removeAt(i);
        page.dispose();
        removedAPage = true;
      } else {
        break;
      }
    }

    if (removedAPage) {
      // scroll to the last page (only if we're below the last page)

      final scrollY = this.scrollY;
      late final topOfLastPage = -CanvasGestureDetector.getTopOfPage(
        pageIndex: coreInfo.pages.length - 1,
        pages: coreInfo.pages,
        screenWidth: MediaQuery.sizeOf(context).width,
      );
      final bottomOfLastPage = -CanvasGestureDetector.getTopOfPage(
        pageIndex: coreInfo.pages.length,
        pages: coreInfo.pages,
        screenWidth: MediaQuery.sizeOf(context).width,
      );

      if (scrollY < bottomOfLastPage) {
        _transformationController.value = Matrix4.translationValues(
          0,
          // Slight upwards offset so that the page is not flush with the top of the screen
          topOfLastPage + 50,
          0,
        );
      }
    }
  }

  void undo([Historic? historic]) {
    // Set when undoing/redoing a rotation that matches the active
    // selection: that selection stays open (with its outline rebuilt
    // as a clean axis-aligned box) instead of being dropped below.
    var keepSelectionAfterUndo = false;
    if (historic == null) {
      if (!history.canUndo) return;

      // if we disabled redo, re-enable it
      if (!history.canRedo) {
        // no redo is possible, so clear the redo stack
        history.clearRedo();
        // don't disable redoing anymore
        history.canRedo = true;
      }

      historic = history.undo();
    }

    switch (historic) {
      case (final HistoricAdd historic):
        for (final stroke in historic.strokes) {
          coreInfo.pages[stroke.pageIndex].strokes.remove(stroke);
        }
        for (final image in historic.images) {
          coreInfo.pages[image.pageIndex].images.remove(image);
        }
        if (historic.shapes.isNotEmpty && historic.shapesPageIndex != null) {
          final page = coreInfo.pages[historic.shapesPageIndex!];
          for (final s in historic.shapes) {
            page.editableShapesController.removeById(s.id);
          }
          page.redrawStrokes();
        }
        removeExcessPages();

      case (final HistoricDelete historic):
        for (final stroke in historic.strokes) {
          createPage(stroke.pageIndex);
          coreInfo.pages[stroke.pageIndex].insertStroke(stroke);
        }
        for (final image in historic.images) {
          createPage(image.pageIndex);
          coreInfo.pages[image.pageIndex].images.add(image);
          image.newImage = true;
        }
        if (historic.shapes.isNotEmpty && historic.shapesPageIndex != null) {
          createPage(historic.shapesPageIndex!);
          final page = coreInfo.pages[historic.shapesPageIndex!];
          for (final s in historic.shapes) {
            page.editableShapesController.addShape(s.clone());
          }
          page.redrawStrokes();
        }

      case (final HistoricPageDelete historic):
        // make sure we already have a (blank/otherwise) page at this index
        createPage(historic.pageIndex - 1);

        // insert the page at the correct index
        coreInfo.pages.insert(historic.pageIndex, historic.page);

        // fix the page indices of all following pages
        for (int i = historic.pageIndex + 1; i < coreInfo.pages.length; ++i) {
          final page = coreInfo.pages[i];
          page.updatePageIndex(i);
        }

      case (final HistoricMultiplePageDelete historic):
        // make sure we already have a (blank/otherwise) page at this index
        createPage(historic.pageIndex - 1);

        // insert the pages at the correct index
        coreInfo.pages.insertAll(historic.pageIndex, historic.pages);

        // fix the page indices of all following pages
        for (
          var i = historic.pageIndex + historic.pages.length;
          i < coreInfo.pages.length;
          ++i
        ) {
          final page = coreInfo.pages[i];
          page.updatePageIndex(i);
        }

      case (final HistoricPageInsert historic):
        // remove the page at the given index
        coreInfo.pages.removeAt(historic.pageIndex);

        // fix the page indices of all following pages
        for (int i = historic.pageIndex; i < coreInfo.pages.length; ++i) {
          final page = coreInfo.pages[i];
          page.updatePageIndex(i);
        }

      case (final HistoricMultiplePageInsert historic):
        // remove the page at the given index
        coreInfo.pages.removeRange(
          historic.pageIndex,
          historic.pageIndex + historic.pages.length,
        );

        // fix the page indices of all following pages
        for (var i = historic.pageIndex; i < coreInfo.pages.length; ++i) {
          final page = coreInfo.pages[i];
          page.updatePageIndex(i);
        }

      case (final HistoricMove historic):
        for (final stroke in historic.strokes) {
          stroke.shift(Offset(-historic.offset.left, -historic.offset.top));
          if (historic.pageIndex != historic.prevPageIndex) {
            moveStrokeToPage(
              stroke,
              historic.pageIndex,
              historic.prevPageIndex,
            );
          }
        }
        final select = Select.currentSelect;
        if (select.doneSelecting) {
          final matchesActiveSelection =
              (historic.strokes.isNotEmpty &&
                  historic.strokes.every(
                    select.selectResult.strokes.contains,
                  )) ||
              (historic.images.isNotEmpty &&
                  historic.images.every(
                    select.selectResult.images.contains,
                  )) ||
              (historic.shapes.isNotEmpty &&
                  historic.shapes.every(
                    select.selectResult.shapes.contains,
                  ));
          if (matchesActiveSelection) {
            select.selectResult.path = select.selectResult.path.shift(
              Offset(-historic.offset.left, -historic.offset.top),
            );
            if (historic.pageIndex != historic.prevPageIndex) {
              select.selectResult.pageIndexStart = historic.prevPageIndex;
              select.selectResult.pageIndex = historic.prevPageIndex;
            }
          }
        }
        for (final image in historic.images) {
          image.dstRect = .fromLTRB(
            image.dstRect.left - historic.offset.left,
            image.dstRect.top - historic.offset.top,
            image.dstRect.right - historic.offset.right,
            image.dstRect.bottom - historic.offset.bottom,
          );
          if (historic.pageIndex != historic.prevPageIndex) {
            moveImageToPage(image, historic.pageIndex, historic.prevPageIndex);
          }
        }
        if (historic.shapes.isNotEmpty) {
          final delta = Offset(-historic.offset.left, -historic.offset.top);
          final origPage = coreInfo.pages[historic.pageIndex];
          final destPage = coreInfo.pages[historic.prevPageIndex];
          for (final shape in historic.shapes) {
            shape.translate(delta);
            if (historic.pageIndex != historic.prevPageIndex) {
              origPage.editableShapesController.removeById(shape.id);
              destPage.editableShapesController.addShape(shape);
            }
          }
          origPage.redrawStrokes();
          if (historic.pageIndex != historic.prevPageIndex) {
            destPage.redrawStrokes();
          }
        }

      case (final HistoricQuillChange historic):
        final quill = coreInfo.pages[historic.pageIndex].quill;
        quill.controller.undo();

      case (final HistoricQuillReverseChange historic):
        final quill = coreInfo.pages[historic.pageIndex].quill;
        quill.controller.redo();

      case (final HistoricColorChange historic):
        for (final entry in historic.colorChanges.entries) {
          entry.key.color = entry.value.previous;
        }
        for (final entry in historic.shapeColorChanges.entries) {
          entry.key.color = entry.value.previous;
        }
        if (historic.pageIndex >= 0 &&
            historic.pageIndex < coreInfo.pages.length) {
          final page = coreInfo.pages[historic.pageIndex];
          page.editableShapesController.repaint.notify();
          page.redrawStrokes();
        }

      case (final HistoricBackgroundPatternChange historic):
        coreInfo.backgroundPattern = historic.change.previous;

      case (final HistoricLineStretch historic):
        historic.stroke.setLineEndpoints(historic.oldStart, historic.oldEnd);
        coreInfo.pages[historic.stroke.pageIndex].redrawStrokes();

      case (final HistoricResizeStrokes historic):
        for (final s in historic.strokes) {
          s.resizeBounds(historic.newBounds, historic.oldBounds);
          coreInfo.pages[s.pageIndex].redrawStrokes();
        }
        if (historic.beforeShapeJsons.isNotEmpty &&
            historic.shapesPageIndex != null) {
          final page = coreInfo.pages[historic.shapesPageIndex!];
          for (final json in historic.beforeShapeJsons) {
            page.editableShapesController.replaceFromJson(json);
          }
          page.redrawStrokes();
        }

      case (final HistoricShapeConvert historic):
        createPage(historic.pageIndex);
        final page = coreInfo.pages[historic.pageIndex];
        if (!historic.reversed) {
          // Undo: remove editable shape and restore original freehand stroke
          page.editableShapesController.removeById(historic.shape.id);
          page.insertStroke(historic.rawStroke);
        } else {
          // Redo: remove freehand stroke and restore editable shape
          page.strokes.remove(historic.rawStroke);
          page.editableShapesController.addShape(historic.shape.clone());
        }
        page.redrawStrokes();

      case (final HistoricShapeAdd historic):
        createPage(historic.pageIndex);
        final page = coreInfo.pages[historic.pageIndex];
        for (final s in historic.shapes) {
          page.editableShapesController.removeById(s.id);
        }
        for (final (before, _) in historic.sideEffects) {
          page.editableShapesController.replaceFromJson(before);
        }
        page.redrawStrokes();
        removeExcessPages();

      case (final HistoricShapeDelete historic):
        createPage(historic.pageIndex);
        final page = coreInfo.pages[historic.pageIndex];
        for (final (_, after) in historic.sideEffects) {
          page.editableShapesController.replaceFromJson(after);
        }
        for (final s in historic.shapes) {
          page.editableShapesController.addShape(s.clone());
        }
        page.redrawStrokes();

      case (final HistoricShapeEdit historic):
        createPage(historic.pageIndex);
        final page = coreInfo.pages[historic.pageIndex];
        page.editableShapesController.replaceFromJson(historic.beforeJson);
        for (final (before, _) in historic.extraEdits) {
          page.editableShapesController.replaceFromJson(before);
        }
        page.redrawStrokes();

      case (final HistoricRotateSelection historic):
        createPage(historic.pageIndex);
        final page = coreInfo.pages[historic.pageIndex];
        final currentSel = Select.currentSelect;
        final matchesActiveSelection =
            currentSel.doneSelecting &&
            currentSel.selectResult.pageIndex == historic.pageIndex &&
            (historic.strokes.any(currentSel.selectResult.strokes.contains) ||
                historic.images.any(currentSel.selectResult.images.contains) ||
                historic.shapes.any(currentSel.selectResult.shapes.contains));
        final result = SelectResult(
          pageIndex: historic.pageIndex,
          strokes: historic.strokes,
          images: historic.images,
          shapes: historic.shapes,
          path: Path(),
          pageIndexStart: historic.pageIndex,
        );
        Select.applyRotation(result, historic.pivot, -historic.angleRad);
        if (matchesActiveSelection) {
          // Never leave the rotated-diamond outline behind: rebuild
          // the clean axis-aligned box around the un-rotated content
          // and keep the selection (and its handles) alive.
          Select.rebuildSelectionPath(currentSel.selectResult,
              _transformationController.value.approxScale);
          keepSelectionAfterUndo = true;
        }
        page.redrawStrokes();

      case (final HistoricReplaceStrokes historic):
        final affectedPages = <int>{};
        for (final stroke in historic.added) {
          if (stroke.pageIndex < coreInfo.pages.length) {
            coreInfo.pages[stroke.pageIndex].strokes.remove(stroke);
            affectedPages.add(stroke.pageIndex);
          }
        }
        for (final stroke in historic.removed) {
          createPage(stroke.pageIndex);
          coreInfo.pages[stroke.pageIndex].insertStroke(stroke);
          affectedPages.add(stroke.pageIndex);
        }
        for (final pIdx in affectedPages) {
          if (pIdx < coreInfo.pages.length) {
            coreInfo.pages[pIdx].redrawStrokes();
          }
        }
        removeExcessPages();

      case (final HistoricClearBoard historic):
        // Undoing the clear restores everything; redoing it
        // (historic.reversed) clears everything again.
        _applyClearBoard(historic, restore: !historic.reversed);
    }

    if (historic is! HistoricMove && !keepSelectionAfterUndo) {
      Select.currentSelect.unselect();
    }

    if (mounted) setState(() {});

    autosaveAfterDelay();
  }

  void redo() {
    if (!history.canRedo) return;
    final historic = history.redo();
    undo(historic.reverse());
  }

  int? onWhichPageIsFocalPoint(Offset focalPoint) {
    for (int i = 0; i < coreInfo.pages.length; ++i) {
      if (coreInfo.pages[i].renderBox == null) continue;
      final pageBounds = Offset.zero & coreInfo.pages[i].size;
      if (pageBounds.contains(
        coreInfo.pages[i].renderBox!.globalToLocal(focalPoint),
      ))
        return i;
    }
    return null;
  }

  /// The position of the previous draw gesture event.
  /// Used to move a selection.
  Offset previousPosition = .zero;

  /// The total offset of the current move gesture.
  /// Used to record a move in the history.
  Offset moveOffset = .zero;

  var isHovering = true;
  int? dragPageIndex;
  PointerDeviceKind? currentPointerKind;
  double? currentPressure;
  bool isDrawGesture(ScaleStartDetails details) {
    try {
      return _isDrawGestureImpl(details);
    } catch (e, st) {
      // A throw here wedges the scale recognizer for every later
      // gesture; fail closed to pan/zoom with clean flags instead.
      log.warning('isDrawGesture failed; resetting gesture state', e, st);
      _resetTransientGestureFlags();
      lastSeenPointerCount = 0;
      return false;
    }
  }

  bool _isDrawGestureImpl(ScaleStartDetails details) {
    StylusPalmGuard.drawingToolActive =
        currentTool is Pen || currentTool is Eraser || currentTool is RecolorPen;
    if (coreInfo.readOnly) return false;
    if (_canvasGestureDetectorKey.currentState?.isFingerLassoActive ?? false) {
      return false;
    }

    final initialPageIdx = onWhichPageIsFocalPoint(details.focalPoint);
    final startsOnInteractiveImage = () {
      if (initialPageIdx == null) return false;
      final p = coreInfo.pages[initialPageIdx];
      if (p.renderBox == null || p.images.isEmpty) return false;
      final local = p.renderBox!.globalToLocal(details.focalPoint);
      if (_isLockBadgeVisible &&
          _hitTestPageImageLockBadge(p, local) != null) {
        return true;
      }
      // If a lasso selection is already active and the user touches inside it
      // (even over an image), let Select drag the selection instead of letting
      // CanvasImage swallow the pointer.
      if (currentTool is Select &&
          _isPointInsideActiveSelection(initialPageIdx, local)) {
        return false;
      }
      final hit = _hitTestPageImage(p, local, includeHandles: true);
      return hit != null &&
          !hit.locked &&
          (identical(hit, CanvasImage.activeImage) || currentTool is Select);
    }();
    if (!startsOnInteractiveImage) {
      CanvasImage.activeListener
          .notifyListenersPlease(); // un-select active image
    } else if (details.pointerCount == 1) {
      // Let CanvasImage handle single-pointer tap/drag/resize/unlock without
      // Select lasso or InteractiveCanvasViewer stealing the gesture.
      return false;
    }

    _lastSeenPointerCountTimer?.cancel();
    if (lastSeenPointerCount >= 2) {
      // was a zoom gesture, ignore
      return false;
    } else if (details.pointerCount >= 2) {
      // is a zoom gesture, remove accidental stroke
      if (lastSeenPointerCount == 1 &&
          stows.editorFingerDrawing.value &&
          (currentTool is Pen || currentTool is Eraser)) {
        final item = history.removeAccidentalStroke();
        if (item != null) undo(item);
      }
      lastSeenPointerCount = details.pointerCount;
      return false;
    } else {
      // is a stroke
      lastSeenPointerCount = details.pointerCount;
    }

    if (currentTool == Tool.textEditing) return false;

    final kind = currentPointerKind ?? PointerDeviceKind.touch;
    final isStylus =
        kind == PointerDeviceKind.stylus ||
        kind == PointerDeviceKind.invertedStylus;
    final pageIdx = onWhichPageIsFocalPoint(details.focalPoint);

    // Both finger and stylus control active selection when Select tool is active;
    // stylus on another tool closes selection and writes immediately.
    final activeSelect = Select.currentSelect;
    if (pageIdx != null &&
        activeSelect.doneSelecting &&
        activeSelect.selectResult.pageIndex == pageIdx &&
        details.pointerCount == 1) {
      if (isStylus && currentTool is! Select) {
        activeSelect.unselect();
        setState(() {});
      } else if (currentTool is Eraser || currentTool is RecolorPen) {
        // Explicitly chosen eraser/recolor always acts, even inside an
        // open selection left behind by a finger scribble/lasso.
        activeSelect.unselect();
        setState(() {});
      } else {
        final selPage = coreInfo.pages[pageIdx];
        final localPos = selPage.renderBox!.globalToLocal(details.focalPoint);
        final scale = _transformationController.value.approxScale.clamp(0.4, 2.5);
        final handleHitRadius = (44.0 / scale).clamp(28.0, 85.0);
        bool hitSelection = activeSelect.selectResult.path.contains(localPos);
        if (!hitSelection) {
          for (final s in activeSelect.selectResult.strokes) {
            if (Select.distanceToStroke(localPos, s) <= 32.0 / scale) {
              hitSelection = true;
              break;
            }
          }
        }
        if (!hitSelection) {
          for (final s in activeSelect.selectResult.shapes) {
            if (s.hitTestBody(localPos, 32.0 / scale)) {
              hitSelection = true;
              break;
            }
          }
        }
        if (!hitSelection && activeSelect.isResizeMode) {
          // Handles live on the padded selection box (same box the
          // painter draws), not on the raw content bounds.
          final box = Select.selectionBox(activeSelect.selectResult, scale);
          if (!box.isEmpty) {
            final rotPos = Select.rotationHandlePosition(box, scale,
                aboveWouldClip:
                    Select.rotationHandleAboveWouldClip(box, scale));
            if ((localPos - rotPos).distance <= handleHitRadius) {
              hitSelection = true;
            }
            for (final corner in [
              box.topLeft,
              box.topRight,
              box.bottomRight,
              box.bottomLeft,
            ]) {
              if ((localPos - corner).distance <= handleHitRadius * 0.95) {
                hitSelection = true;
                break;
              }
            }
          }
        }
        if (hitSelection) {
          dragPageIndex = pageIdx;
          return true;
        }
      }
    }

    // Finger/mouse can always grab & edit editable shapes even when finger drawing is off
    if (!isStylus &&
        pageIdx != null &&
        details.pointerCount == 1 &&
        ((currentTool is Pen && currentTool is! Highlighter) ||
            currentTool is Select)) {
      final page = coreInfo.pages[pageIdx];
      final localPos = page.renderBox!.globalToLocal(details.focalPoint);
      final scale = _transformationController.value.approxScale;
      if ((page.editableShapesController
              ..mirrorHandles = stows.evoruMirrorShapeHandles.value
              ..pageBounds = _pageWallRect(page.size))
          .onPointerDown(localPos, scale, kind)) {
        _editingEditableShape = true;
        _editableShapePageIndex = pageIdx;
        dragPageIndex = pageIdx;
        if (page.editableShapesController
            .didToggleArrowLinkOnLastPointerDown) {
          // Double-tap disconnected/reconnected a two-piece arrow.
          HapticFeedback.selectionClick();
          autosaveAfterDelay();
        }
        _cancelHoldToSnap();
        Select.currentSelect.unselect();
        page.redrawStrokes();
        setState(() {});
        return true;
      }
      page.redrawStrokes();
    }

    if (!stows.editorFingerDrawing.value &&
        !isStylus &&
        currentPressure == null &&
        currentTool is! Eraser &&
        currentTool is! RecolorPen) {
      // Finger drawing off only blocks finger ink. Eraser/RecolorPen
      // were chosen explicitly in the toolbar, so a finger must always
      // be able to erase/recolor (also after a finger scribble).
      log.fine('Non-stylus found, rejected stroke');
      return false;
    }

    dragPageIndex = pageIdx;
    return dragPageIndex != null;
  }

  static const changePageThreshold = 50.0;

  void onDrawStart(ScaleStartDetails details) {
    try {
      _onDrawStartImpl(details);
    } catch (e, st) {
      log.warning('onDrawStart failed; resetting gesture state', e, st);
      if (currentTool is RecolorPen) {
        (currentTool as RecolorPen).cancelDrag();
      }
      _erasedEditableShapes.clear();
      _resetTransientGestureFlags();
      if (mounted) setState(() {});
    }
  }

  void _onDrawStartImpl(ScaleStartDetails details) {
    if (dragPageIndex == null ||
        dragPageIndex! < 0 ||
        dragPageIndex! >= coreInfo.pages.length ||
        coreInfo.pages[dragPageIndex!].renderBox == null) {
      _resetTransientGestureFlags();
      return;
    }
    _isDrawingStroke = true;
    _lenovoStylusController?.onStrokeStarted();
    _lastStylusActivityTime = DateTime.now();
    final page = coreInfo.pages[dragPageIndex!];
    final position = page.renderBox!.globalToLocal(details.focalPoint);
    history.canRedo = false;

    // Already claimed by finger hit-test in isDrawGesture
    if (_editingEditableShape) {
      return;
    }

    final scale = _transformationController.value.approxScale;
    final kind = currentPointerKind ?? PointerDeviceKind.touch;
    final isStylus =
        kind == PointerDeviceKind.stylus ||
        kind == PointerDeviceKind.invertedStylus;

    // If stylus touches down with a non-Select tool while a selection is open, close it and write right away
    if (isStylus && currentTool is! Select && Select.currentSelect.doneSelecting) {
      Select.currentSelect.unselect();
    }

    if ((currentTool is Pen && currentTool is! Highlighter) ||
        (currentTool is Select && !Select.currentSelect.doneSelecting)) {
      if ((page.editableShapesController
              ..mirrorHandles = stows.evoruMirrorShapeHandles.value
              ..pageBounds = _pageWallRect(page.size))
          .onPointerDown(position, scale, kind,
              drawingTool: currentTool is Pen)) {
        _editingEditableShape = true;
        _editableShapePageIndex = dragPageIndex;
        if (page.editableShapesController
            .didToggleArrowLinkOnLastPointerDown) {
          // Double-tap disconnected/reconnected a two-piece arrow:
          // claimed above, so the stylus leaves no ink dot.
          HapticFeedback.selectionClick();
          autosaveAfterDelay();
        }
        _cancelHoldToSnap();
        Select.currentSelect.unselect();
        page.redrawStrokes();
        setState(() {});
        return;
      }
      page.redrawStrokes();
    }

    if (currentTool is Pen) {
      (currentTool as Pen).onDragStart(
        position,
        page,
        dragPageIndex!,
        currentPressure,
        coordinateScale: _transformationController.value.approxScale,
      );
      _cancelHoldToSnap();
      _resetHoldToSnap(position, page);
    } else if (currentTool is Eraser) {
      _erasedEditableShapes.clear();
      final eraser = currentTool as Eraser;
      _dynamicEraserRadius = eraser.size;
      page.eraserCursorRadius = _dynamicEraserRadius;
      page.eraserCursorPos.value = position;
      if (stows.eraserMode.value == EraserMode.precise) {
        if (eraser.checkAndSplitPrecise(
          position,
          position,
          _dynamicEraserRadius,
          page.strokes,
        )) {
          page.redrawStrokes();
        }
      } else {
        for (final stroke in eraser.checkForOverlappingStrokes(
          position,
          page.strokes,
          radiusOverride: _dynamicEraserRadius,
        )) {
          page.strokes.remove(stroke);
        }
        final erasedShapes = page.editableShapesController.eraseAt(
          position,
          _dynamicEraserRadius,
        );
        if (erasedShapes.isNotEmpty) {
          _erasedEditableShapes.addAll(erasedShapes.map((s) => s.clone()));
          page.redrawStrokes();
        }
      }
      removeExcessPages();
    } else if (currentTool is Select) {
      final select = currentTool as Select;
      _stretchingLine = null;
      _stretchingEndIndex = -1;
      _stretchAnchorEnd = null;
      _stretchOrigStart = null;
      _stretchOrigEnd = null;
      _resizingSelection = false;
      _rotatingSelection = false;
      select.isRotatingSelection = false;
      _rotatePivot = null;
      _rotateAppliedAngle = 0;
      _resizeFixedCorner = null;
      _resizeGrabOffset = Offset.zero;
      _resizeLastBounds = null;
      _resizeOrigBounds = null;
      _resizeOrigShapeJsons = const [];

      final scale = _transformationController.value.approxScale.clamp(0.4, 2.5);
      final handleHitRadius = (44.0 / scale).clamp(28.0, 85.0);

      // Rotation handle (5th) hit-test, finger or stylus.
      if (select.isResizeMode &&
          select.doneSelecting &&
          select.selectResult.pageIndex == dragPageIndex! &&
          !select.selectResult.isEmpty) {
        final box = Select.selectionBox(select.selectResult, scale);
        if (!box.isEmpty) {
          final rotPos = Select.rotationHandlePosition(box, scale,
              aboveWouldClip:
                  Select.rotationHandleAboveWouldClip(box, scale));
          if ((position - rotPos).distance <= handleHitRadius) {
            _rotatingSelection = true;
            // Painters read this to hide the corner handles while
            // the outline is a rotated diamond.
            select.isRotatingSelection = true;
            _rotatePivot = box.center;
            _rotateStartAngle = math.atan2(position.dy - box.center.dy,
                position.dx - box.center.dx);
            _rotateAppliedAngle = 0;
          }
        }
      }

      // Allow handle/resize hit-testing with finger or stylus when resize mode is enabled
      if (!_rotatingSelection &&
          select.isResizeMode &&
          select.doneSelecting &&
          select.selectResult.pageIndex == dragPageIndex! &&
          (select.selectResult.strokes.isNotEmpty ||
              select.selectResult.shapes.isNotEmpty)) {
        if (select.selectResult.strokes.length == 1 &&
            select.selectResult.shapes.isEmpty &&
            select.selectResult.strokes.first.isStraightLineShape) {
          final s = select.selectResult.strokes.first;
          final a = Offset(s.points.first.x, s.points.first.y);
          final b = Offset(s.points.last.x, s.points.last.y);
          final da = (position - a).distance;
          final db = (position - b).distance;
          if (da <= handleHitRadius && da <= db) {
            _stretchingLine = s;
            _stretchingEndIndex = 0;
            _stretchAnchorEnd = b;
            _stretchOrigStart = a;
            _stretchOrigEnd = b;
          } else if (db <= handleHitRadius) {
            _stretchingLine = s;
            _stretchingEndIndex = 1;
            _stretchAnchorEnd = a;
            _stretchOrigStart = a;
            _stretchOrigEnd = b;
          }
        } else {
          final bounds = Select.computeSelectionBounds(select.selectResult);
          if (!bounds.isEmpty) {
            // Grab targets are the padded box corners (where the
            // circles are painted); resize geometry stays in content
            // bounds, with the grab offset compensating the padding
            // so the content does not jump on the first move.
            final box = Select.selectionBox(select.selectResult, scale);
            final corners = [
              (box.topLeft, bounds.topLeft, bounds.bottomRight),
              (box.topRight, bounds.topRight, bounds.bottomLeft),
              (box.bottomRight, bounds.bottomRight, bounds.topLeft),
              (box.bottomLeft, bounds.bottomLeft, bounds.topRight),
            ];
            var bestDist = double.infinity;
            (Offset, Offset, Offset)? bestCorner;
            for (final c in corners) {
              final d = (position - c.$1).distance;
              if (d <= handleHitRadius * 0.9 && d < bestDist) {
                bestDist = d;
                bestCorner = c;
              }
            }
            if (bestCorner != null) {
              final (_, contentCorner, opposite) = bestCorner;
              {
                _resizingSelection = true;
                _resizeFixedCorner = opposite;
                _resizeGrabOffset = position - contentCorner;
                _resizeLastBounds = bounds;
                _resizeOrigBounds = bounds;
                _resizeOrigShapeJsons = [
                  for (final sh in select.selectResult.shapes) sh.toJson(),
                ];
              }
            }
          }
        }
      }

      bool insideExistingSelection = false;
      if (select.doneSelecting &&
          select.selectResult.pageIndex == dragPageIndex!) {
        if (select.selectResult.path.contains(position)) {
          insideExistingSelection = true;
        } else {
          for (final s in select.selectResult.strokes) {
            if (Select.distanceToStroke(position, s) <= 32.0 / scale) {
              insideExistingSelection = true;
              break;
            }
          }
          if (!insideExistingSelection) {
            for (final s in select.selectResult.shapes) {
              if (s.hitTestBody(position, 32.0 / scale)) {
                insideExistingSelection = true;
                break;
              }
            }
          }
        }
      }

      if (_stretchingLine != null || _resizingSelection || _rotatingSelection) {
        // Handled in onDrawUpdate!
      } else if (insideExistingSelection) {
        // Drag/move selection in onDrawUpdate!
      } else {
        select.rectangleMode = stows.evoruSelectRectangleMode.value;
        select.onDragStart(position, dragPageIndex!);
        history.canRedo = true; // selection doesn't affect history
      }
    } else if (currentTool is RecolorPen) {
      final recolor = currentTool as RecolorPen;
      if (recolor.recolorAt(
        position,
        page.strokes,
        shapes: page.editableShapesController.shapes,
      )) {
        page.editableShapesController.repaint.notify();
        page.redrawStrokes();
      }
    } else if (currentTool is LaserPointer) {
      (currentTool as LaserPointer).onDragStart(position, page, dragPageIndex!);
    }

    previousPosition = position;
    moveOffset = .zero;

    if (currentTool is! Select) {
      Select.currentSelect.unselect();
    }

    // setState to let canvas know about currentStroke
    setState(() {});
  }

  void onDrawUpdate(ScaleUpdateDetails details) {
    try {
      _onDrawUpdateImpl(details);
    } catch (e, st) {
      log.warning('onDrawUpdate failed; resetting gesture state', e, st);
      if (currentTool is RecolorPen) {
        (currentTool as RecolorPen).cancelDrag();
      }
      _erasedEditableShapes.clear();
      _resetTransientGestureFlags();
      if (mounted) {
        setState(() {});
        _markNonHistoryChangeAndAutosave();
      }
    }
  }

  void _onDrawUpdateImpl(ScaleUpdateDetails details) {
    if (dragPageIndex == null ||
        dragPageIndex! < 0 ||
        dragPageIndex! >= coreInfo.pages.length ||
        coreInfo.pages[dragPageIndex!].renderBox == null) {
      return;
    }
    final page = coreInfo.pages[dragPageIndex!];
    Offset position = page.renderBox!.globalToLocal(details.focalPoint);
    Offset offset = position - previousPosition;

    if (_editingEditableShape) {
      final shapePage =
          (_editableShapePageIndex != null &&
              _editableShapePageIndex! < coreInfo.pages.length)
          ? coreInfo.pages[_editableShapePageIndex!]
          : page;
      final shapePos =
          shapePage.renderBox?.globalToLocal(details.focalPoint) ?? position;
      // Zero dry-ink repaint per move: onPointerMove notifies the shapes
      // controller's lightweight repaint listenable, which repaints only
      // the shapes layer (its own RepaintBoundary in InnerCanvas). Do NOT
      // call shapePage.redrawStrokes() here â€” that repainted every stroke
      // on the page per frame. Sync/history/save happen once in
      // onDrawEnd when the pointer is released.
      shapePage.editableShapesController.pageBounds =
          _pageWallRect(shapePage.size);
      shapePage.editableShapesController.onPointerMove(
        shapePos,
        _transformationController.value.approxScale,
      );
      return;
    }

    if (currentTool is Pen) {
      (currentTool as Pen).onDragUpdate(
        position,
        currentPressure,
        coordinateScale: _transformationController.value.approxScale,
      );
      // At high zoom many stylus moves dedupe to no new point (sub-pixel,
      // anchored last point); scheduling a redraw and resetting
      // hold-to-snap for each one is wasted frame work.
      if (!(currentTool as Pen).lastPointAdded &&
          _transformationController.value.approxScale > 1.0) {
        return;
      }
      _resetHoldToSnap(position, page);
      // Live ink only: repainting the whole dry page per stylus move
      // re-rasterised every committed stroke. The live stroke lives in
      // its own RepaintBoundary (InnerCanvas) with its own listenable.
      _scheduleLiveStrokeRedraw(page);
      if (currentTool is ShapePen) {
        setState(() {});
      }
    } else if (currentTool is Eraser) {
      final eraser = currentTool as Eraser;
      if (stows.eraserMode.value == EraserMode.precise) {
        _dynamicEraserRadius = eraser.size;
        page.eraserCursorRadius = _dynamicEraserRadius;
        page.eraserCursorPos.value = position;
        if (eraser.checkAndSplitPrecise(
          previousPosition,
          position,
          _dynamicEraserRadius,
          page.strokes,
        )) {
          _schedulePageRedraw(page);
        }
      } else {
        final stepDist = (position - previousPosition).distance;
        _dynamicEraserRadius = (_dynamicEraserRadius + stepDist * 0.08).clamp(
          eraser.size,
          eraser.size * 3.0,
        );
        page.eraserCursorRadius = _dynamicEraserRadius;
        page.eraserCursorPos.value = position;
        for (final stroke in eraser.checkForOverlappingStrokes(
          position,
          page.strokes,
          radiusOverride: _dynamicEraserRadius,
        )) {
          page.strokes.remove(stroke);
        }
        final erasedShapes = page.editableShapesController.eraseAt(
          position,
          _dynamicEraserRadius,
        );
        if (erasedShapes.isNotEmpty) {
          _erasedEditableShapes.addAll(erasedShapes.map((s) => s.clone()));
        }
        _schedulePageRedraw(page);
      }
      removeExcessPages();
    } else if (currentTool is Select) {
      final select = currentTool as Select;
      if (_rotatingSelection && _rotatePivot != null) {
        final pivot = _rotatePivot!;
        final ang = math.atan2(position.dy - pivot.dy, position.dx - pivot.dx);
        var total = ang - _rotateStartAngle;
        // Normalize to [-pi, pi] then soft-snap total rotation.
        while (total > math.pi) { total -= 2 * math.pi; }
        while (total < -math.pi) { total += 2 * math.pi; }
        total = Select.snapRotationAngle(total);
        final delta = total - _rotateAppliedAngle;
        if (delta != 0) {
          // Hard wall without breaking undo: HistoricRotateSelection
          // only records pivot+angle, so a push-in translation could
          // not be undone. Instead a frame that would push content
          // further out of the page is not applied (rotation stops
          // at the wall and resumes when dragged back); a frame that
          // reduces existing overflow (legacy off-page content) is
          // allowed. Net applied angle stays exact for undo.
          final wall = _pageWallRect(page.size);
          final beforeOverflow = pageOverflowAmount(
              Select.computeSelectionBounds(select.selectResult), wall);
          Select.applyRotation(select.selectResult, pivot, delta);
          final afterOverflow = pageOverflowAmount(
              Select.computeSelectionBounds(select.selectResult), wall);
          if (afterOverflow > beforeOverflow + 0.01) {
            Select.applyRotation(select.selectResult, pivot, -delta);
          } else {
            _rotateAppliedAngle = total;
          }
        }
        page.redrawStrokes();
      } else if (_stretchingLine != null && _stretchAnchorEnd != null) {
        // Live stretch & rotate selected line with 0Â°/45Â°/90Â° + magnetic table snap!
        final anchor = _stretchAnchorEnd!;
        final dx = position.dx - anchor.dx;
        final dy = position.dy - anchor.dy;
        final dist = math.sqrt(dx * dx + dy * dy);
        var moved = position;
        if (dist > 15) {
          final ang = math.atan2(dy, dx);
          const step = math.pi / 4.0;
          final nearest = (ang / step).round() * step;
          if ((ang - nearest).abs() < 0.14) {
            moved = Offset(anchor.dx + math.cos(nearest) * dist, anchor.dy + math.sin(nearest) * dist);
          }
        }
        final otherStrokes = page.strokes.where((st) => st != _stretchingLine).toList();
        moved = ShapePen.snapPointToExistingLines(moved, otherStrokes);
        moved = clampPointToPage(moved, _pageWallRect(page.size));
        if (_stretchingEndIndex == 0) {
          _stretchingLine!.setLineEndpoints(moved, anchor);
        } else {
          _stretchingLine!.setLineEndpoints(anchor, moved);
        }
        Select.rebuildSelectionPath(select.selectResult,
            _transformationController.value.approxScale);
        page.redrawStrokes();
      } else if (_resizingSelection &&
          _resizeFixedCorner != null &&
          _resizeLastBounds != null) {
        final fixed = _resizeFixedCorner!;
        // Effective pointer in content-corner terms (see
        // _resizeGrabOffset): grabbing the padded handle must not
        // grow the content by the padding on the first move.
        final wall = _pageWallRect(page.size);
        final effective =
            clampPointToPage(position - _resizeGrabOffset, wall);
        final dx = (effective.dx - fixed.dx).abs() < 12
            ? (effective.dx >= fixed.dx ? 12.0 : -12.0)
            : (effective.dx - fixed.dx);
        final dy = (effective.dy - fixed.dy).abs() < 12
            ? (effective.dy >= fixed.dy ? 12.0 : -12.0)
            : (effective.dy - fixed.dy);
        var newBounds = Rect.fromPoints(
          fixed,
          Offset(fixed.dx + dx, fixed.dy + dy),
        );
        // Min-size (12px) can still poke past an edge when the fixed
        // corner sits near it: intersect with the wall. Scaling stays
        // around [fixed], so only the dragged side shrinks.
        newBounds = newBounds.intersect(wall);
        if (newBounds.isEmpty) newBounds = _resizeLastBounds!;
        final oldW = _resizeLastBounds!.width;
        final oldH = _resizeLastBounds!.height;
        final sx = oldW > 1e-3 ? newBounds.width / oldW : 1.0;
        final sy = oldH > 1e-3 ? newBounds.height / oldH : 1.0;
        for (final s in select.selectResult.strokes) {
          s.resizeBounds(_resizeLastBounds!, newBounds);
        }
        for (final shape in select.selectResult.shapes) {
          shape.scaleAround(fixed, sx, sy);
        }
        _resizeLastBounds = newBounds;
        Select.rebuildSelectionPath(select.selectResult,
            _transformationController.value.approxScale);
        page.redrawStrokes();
      } else if (select.doneSelecting) {
        // Between -1 and 1
        int pageOffset = 0;
        if (position.dy > page.size.height + changePageThreshold) {
          // Selection is dragged past the bottom of the original page
          if (coreInfo.pages.length > select.selectResult.pageIndex + 1) {
            offset = Offset(
              offset.dx,
              offset.dy - (page.size.height + changePageThreshold),
            );
            pageOffset = 1;
          }
        } else if (position.dy < -changePageThreshold) {
          // Selection is dragged past the top of the original page
          if (select.selectResult.pageIndex > 0) {
            offset = Offset(
              offset.dx,
              offset.dy + (page.size.height + changePageThreshold),
            );
            pageOffset = -1;
          }
        }
        // Hard walls on the selection bounds. X always stops at the
        // page edge. Y stops too, EXCEPT the deliberate cross-page
        // drag above (pointer past the threshold with a neighbouring
        // page): that feature moves the selection to the next page
        // instead of leaving it off-page, so Y is left free only
        // for that frame.
        final selBounds =
            Select.computeSelectionBounds(select.selectResult);
        if (!selBounds.isEmpty) {
          offset = clampDeltaToPage(
            selBounds,
            offset,
            _pageWallRect(page.size),
            clampY: pageOffset == 0,
          );
        }
        for (final stroke in select.selectResult.strokes) {
          stroke.shift(offset);
        }
        for (final image in select.selectResult.images) {
          image.dstRect = image.dstRect.shift(offset);
        }
        for (final shape in select.selectResult.shapes) {
          shape.translate(offset);
        }
        select.selectResult.path = select.selectResult.path.shift(offset);

        if (pageOffset != 0) {
          // Undo bookkeeping must match what was actually applied:
          // keep the wall-clamped dx, recompute only dy as before.
          final appliedDx = offset.dx;
          offset = Offset(appliedDx, position.dy - previousPosition.dy);
          selectionOffsetPage(select, pageOffset);
          final destPageIndex = select.selectResult.pageIndex;
          if (destPageIndex < 0 || destPageIndex >= coreInfo.pages.length) {
            return;
          }
          dragPageIndex = destPageIndex;
          final pageNew = coreInfo.pages[destPageIndex];
          final newRenderBox = pageNew.renderBox;
          if (newRenderBox != null) {
            // Recalculate position according to the new drag page
            position = newRenderBox.globalToLocal(details.focalPoint);
          }
          final refHeight =
              pageOffset < 0 ? pageNew.size.height : page.size.height;
          // Recalculate the offset as if the selection were always moving to one page. Important for undo/redo
          offset = Offset(
            offset.dx,
            offset.dy - pageOffset * (refHeight + changePageThreshold),
          );
          pageNew.redrawStrokes();
        }
      } else {
        select.onDragUpdate(position);
      }
      page.redrawStrokes();
    } else if (currentTool is RecolorPen) {
      final recolor = currentTool as RecolorPen;
      if (recolor.recolorAt(
        position,
        page.strokes,
        previousPosition: previousPosition,
        shapes: page.editableShapesController.shapes,
      )) {
        page.editableShapesController.repaint.notify();
        _schedulePageRedraw(page);
      }
    } else if (currentTool is LaserPointer) {
      (currentTool as LaserPointer).onDragUpdate(position);
      page.redrawStrokes();
    }
    previousPosition = position;
    moveOffset += offset;
  }

  bool moveStrokeToPage(Stroke stroke, int pageIndexOrig, int pageIndexDest) {
    if (pageIndexOrig == pageIndexDest ||
        pageIndexOrig == -1 ||
        pageIndexDest == -1) {
      return false;
    }
    if (pageIndexOrig < 0 || pageIndexOrig > coreInfo.pages.length - 1) {
      return false;
    }
    if (pageIndexDest < 0 || pageIndexDest > coreInfo.pages.length - 1) {
      return false;
    }
    final pageOrig = coreInfo.pages[pageIndexOrig];
    final pageDest = coreInfo.pages[pageIndexDest];

    pageOrig.strokes.remove(stroke);
    stroke.pageIndex = pageIndexDest;
    stroke.page = pageDest;
    pageDest.insertStroke(stroke);
    return true;
  }

  bool moveImageToPage(
    EditorImage image,
    int pageIndexOrig,
    int pageIndexDest,
  ) {
    if (pageIndexOrig == pageIndexDest ||
        pageIndexOrig == -1 ||
        pageIndexDest == -1) {
      return false;
    }
    if (pageIndexOrig < 0 || pageIndexOrig > coreInfo.pages.length - 1) {
      return false;
    }
    if (pageIndexDest < 0 || pageIndexDest > coreInfo.pages.length - 1) {
      return false;
    }
    final pageOrig = coreInfo.pages[pageIndexOrig];
    final pageDest = coreInfo.pages[pageIndexDest];

    pageOrig.images.remove(image);
    image.pageIndex = pageIndexDest;
    pageDest.images.add(image);
    return true;
  }

  void selectionOffsetPage(Select select, int pageOffset) {
    final int oldPage = select.selectResult.pageIndex;
    final int newPage = select.selectResult.pageIndex + pageOffset;
    if (oldPage < 0 || oldPage > coreInfo.pages.length - 1) {
      return;
    }
    if (newPage < 0 || newPage > coreInfo.pages.length - 1) {
      return;
    }
    final strokes = select.selectResult.strokes;
    final images = select.selectResult.images;
    final shapes = select.selectResult.shapes;

    setState(() {
      for (final stroke in strokes) {
        moveStrokeToPage(stroke, oldPage, newPage);
      }
      for (final image in images) {
        moveImageToPage(image, oldPage, newPage);
      }
      for (final shape in shapes) {
        coreInfo.pages[oldPage].editableShapesController.removeById(shape.id);
        coreInfo.pages[newPage].editableShapesController.addShape(shape);
      }
      if (shapes.isNotEmpty) {
        coreInfo.pages[oldPage].redrawStrokes();
        coreInfo.pages[newPage].redrawStrokes();
      }
      select.selectResult.pageIndex += pageOffset;
    });
  }

  Future<void> _showInsertTableDialog() async {
    int rows = 3;
    int cols = 3;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(t.evoru.editor.insertTableTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(t.evoru.editor.rowsLabel),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove),
                        onPressed: rows > 1 ? () => setDlgState(() => rows--) : null,
                      ),
                      Text('$rows', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: rows < 12 ? () => setDlgState(() => rows++) : null,
                      ),
                    ],
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(t.evoru.editor.columnsLabel),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove),
                        onPressed: cols > 1 ? () => setDlgState(() => cols--) : null,
                      ),
                      Text('$cols', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: cols < 8 ? () => setDlgState(() => cols++) : null,
                      ),
                    ],
                  ),
                ],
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
              child: Text(t.evoru.editor.insertButton),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted || coreInfo.pages.isEmpty) return;

    final pIdx = currentPageIndex.clamp(0, coreInfo.pages.length - 1);
    final page = coreInfo.pages[pIdx];
    final pen = Pen.currentPen;
    final squareCaps = stows.evoruSquareLineCaps.value;
    final opts = pen.options.copyWith(
      isComplete: true,
      smoothing: 0,
      streamline: 0,
      start: StrokeEndOptions.start(cap: !squareCaps, taperEnabled: false),
      end: StrokeEndOptions.end(cap: !squareCaps, taperEnabled: false),
    );

    final marginX = page.size.width * 0.1;
    final tableW = page.size.width * 0.8;
    final availableH = math.max(40.0, page.size.height - 160.0);
    final rowH = math.min(65.0, availableH / rows);
    final tableH = rows * rowH;
    final minStartY = math.min(80.0, math.max(0.0, page.size.height - tableH));
    final maxStartY = math.max(minStartY, page.size.height - tableH - 80.0);
    final startY = (page.size.height * 0.25).clamp(minStartY, maxStartY);

    final added = <Stroke>[];
    // Horizontal lines
    for (int r = 0; r <= rows; r++) {
      final y = startY + r * rowH;
      final s = Stroke(
        color: pen.color,
        pressureEnabled: false,
        options: opts.copyWith(),
        pageIndex: pIdx,
        page: page,
        toolId: pen.toolId,
      )..addPoints(Stroke.samplePolyline([Offset(marginX, y), Offset(marginX + tableW, y)]));
      added.add(s);
    }
    // Vertical lines
    final colW = tableW / cols;
    for (int c = 0; c <= cols; c++) {
      final x = marginX + c * colW;
      final s = Stroke(
        color: pen.color,
        pressureEnabled: false,
        options: opts.copyWith(),
        pageIndex: pIdx,
        page: page,
        toolId: pen.toolId,
      )..addPoints(Stroke.samplePolyline([Offset(x, startY), Offset(x, startY + tableH)]));
      added.add(s);
    }

    setState(() {
      createPage(pIdx);
      for (final s in added) {
        page.insertStroke(s);
      }
      history.recordChange(HistoricAdd(strokes: added, images: []));
      page.redrawStrokes();
    });
    autosaveAfterDelay();
  }

  void onDrawEnd(ScaleEndDetails details) {
    try {
      _onDrawEndImpl(details);
    } catch (e, st) {
      log.warning('onDrawEnd failed; resetting gesture state', e, st);
      if (currentTool is RecolorPen) {
        (currentTool as RecolorPen).cancelDrag();
      }
      _erasedEditableShapes.clear();
      if (mounted) _markNonHistoryChangeAndAutosave();
    } finally {
      // Whatever happened above (early return or exception), no flag
      // survives pointer-up: the next gesture always starts clean.
      _resetTransientGestureFlags();
      _lenovoStylusController?.onStrokeEnded();
    }
  }

  /// Pointer cancel (finger lifted by the system, palm takeover,
  /// gesture arena loss): discard the live stroke and repaint its
  /// layer instead of leaving a ghost. Safe if onDrawEnd also
  /// fires for the same cancel: Pen.onDragEnd then returns null.
  void onDrawCancel() {
    _erasedEditableShapes.clear();
    _resetTransientGestureFlags();
    if (mounted) setState(() {});
  }

  void _onDrawEndImpl(ScaleEndDetails details) {
    _isDrawingStroke = false;
    _lastStylusActivityTime = DateTime.now();
    _cancelHoldToSnap();
    if (dragPageIndex == null) {
      _lenovoStylusController?.onStrokeEnded();
      return;
    }
    final page = coreInfo.pages[dragPageIndex!];
    if (_editingEditableShape) {
      final shapePage =
          (_editableShapePageIndex != null &&
              _editableShapePageIndex! < coreInfo.pages.length)
          ? coreInfo.pages[_editableShapePageIndex!]
          : page;
      final delta = shapePage.editableShapesController.onPointerUp();
      if (delta != null) {
        history.recordChange(
          HistoricShapeEdit(
            pageIndex: _editableShapePageIndex ?? dragPageIndex!,
            beforeJson: delta.beforeJson,
            afterJson: delta.afterJson,
            extraEdits: [
              for (final e in delta.extraEdits)
                (e.beforeJson, e.afterJson),
            ],
          ),
        );
        autosaveAfterDelay();
      }
      _editingEditableShape = false;
      _editableShapePageIndex = null;
      shapePage.redrawStrokes();
      setState(() {});
      return;
    }
    bool shouldSave = true;
    setState(() {
      if (currentTool is Pen) {
        final newStroke = (currentTool as Pen).onDragEnd();
        if (newStroke == null) return;
        if (newStroke.isEmpty) return;

        // Geometric Scratch-to-Erase (only on pen-up for normal Pen, never Highlighter/ShapePen)
        if (stows.evoruMicroGesturesEnabled.value &&
            currentTool is! Highlighter &&
            currentTool is! ShapePen &&
            (page.strokes.isNotEmpty ||
                page.editableShapesController.shapes.isNotEmpty)) {
          final penTool = currentTool as Pen;
          final rawPts = penTool.lastRawGesturePoints.length >= 4
              ? penTool.lastRawGesturePoints
              : newStroke.rawCenterPoints;
          final res = GestureEraser.evaluate(
            scratchRawPoints: rawPts,
            existingStrokePolylines: [
              for (final s in page.strokes)
                if (s is CircleStroke || s is RectangleStroke)
                  s.lowQualityPolygon
                else
                  s.rawCenterPoints,
            ],
            existingStrokeBounds: [
              for (final s in page.strokes) s.fastBounds,
            ],
            existingShapes: page.editableShapesController.shapes,
            scratchStrokeWidth: newStroke.options.size,
            existingStrokeWidths: [
              for (final s in page.strokes) s.options.size,
            ],
            sensitivity: stows.evoruScribbleSensitivity.value,
          );
          if (res.isScratch) {
            final scratchErased = <Stroke>[
              for (final idx in res.hitStrokeIndices) page.strokes[idx],
            ];
            final erasedShapes = <EditableShape>[];
            for (final shape in res.hitShapes) {
              if (page.editableShapesController.removeById(shape.id)) {
                erasedShapes.add(shape.clone());
              }
            }
            if (scratchErased.isNotEmpty || erasedShapes.isNotEmpty) {
              for (final s in scratchErased) {
                page.strokes.remove(s);
              }
              page.redrawStrokes();
              HapticFeedback.lightImpact();
              // Una sola operaciÃ³n atÃ³mica y reversible en el historial (descarta el tachÃ³n)
              history.recordChange(
                HistoricDelete(
                  strokes: scratchErased,
                  images: const [],
                  shapes: erasedShapes,
                  shapesPageIndex:
                      erasedShapes.isNotEmpty ? dragPageIndex : null,
                ),
              );
              shouldSave = true;
              return;
            }
          }
        }

        // Guarantee visible dot if a very light stylus tap barely crossed slop
        if (currentTool is! ShapePen &&
            newStroke is! CircleStroke &&
            newStroke is! RectangleStroke &&
            newStroke.points.isNotEmpty &&
            newStroke.points.length <= 3) {
          final first = newStroke.points.first;
          bool isTinyDot = true;
          for (final pt in newStroke.points) {
            if ((Offset(pt.x, pt.y) - Offset(first.x, first.y)).distance >
                4.0) {
              isTinyDot = false;
              break;
            }
          }
          if (isTinyDot) {
            newStroke.options.start.taperEnabled = false;
            newStroke.options.end.taperEnabled = false;
            if (newStroke.pressureEnabled) {
              for (int i = 0; i < newStroke.points.length; i++) {
                final pt = newStroke.points[i];
                if ((pt.pressure ?? 0.0) < 0.5) {
                  newStroke.points[i] = PointVector(pt.x, pt.y, 0.5);
                }
              }
            }
            if (newStroke.points.length == 1) {
              final pt = newStroke.points.first;
              newStroke.points.add(PointVector(pt.x + 0.5, pt.y, pt.pressure));
            }
            newStroke.markPolygonNeedsUpdating();
          }
        }

        // Auto-shapes on lift: runs ONLY when toggled ON in the toolbar.
        // When OFF (default), zero extra recognition work runs on pen-up.
        if (stows.evoruAutoShapeOnLift.value &&
            currentTool is! Highlighter &&
            currentTool is! ShapePen) {
          newStroke.finishedAt ??= DateTime.now();
          // Shaft/V may already have auto-snapped to EditableLine /
          // EditableChevron: combine those too, otherwise palo+V in a
          // notebook almost never assembled (each part snapped alone).
          {
            final ctrl = page.editableShapesController;
            final candShapes = ctrl.shapes
                .where((s) =>
                    (s is EditableLine && !s.isArrow) || s is EditableChevron)
                .toList();
            final recentShapes = candShapes.length <= 2
                ? candShapes
                : candShapes.sublist(candShapes.length - 2);
            List<Offset> polyOf(EditableShape s) => s is EditableChevron
                ? [s.arm1, s.tip, s.arm2]
                : [(s as EditableLine).start, s.end];
            final shapeMatch = recentShapes.isEmpty
                ? null
                : ShapeRecognizer.tryRecognizeMultiStrokeArrow(
                    [...recentShapes.map(polyOf), newStroke.rawCenterPoints],
                    scale: _transformationController.value.approxScale,
                    strokeTimes: [
                      for (final sh in recentShapes) sh.createdAt,
                      newStroke.finishedAt,
                    ],
                  );
            if (shapeMatch != null) {
              final consume = shapeMatch.consumedStrokeCount - 1;
              final removedShapes =
                  recentShapes.sublist(recentShapes.length - consume);
              final removedSnapshots = [
                for (final s in removedShapes) s.clone(),
              ];
              for (final s in removedShapes) {
                ctrl.removeById(s.id);
              }
              createPage(newStroke.pageIndex);
              ctrl.canonicalArrowMold = stows.evoruCanonicalArrowMold.value;
              final (shaft, head) = ctrl.addMultiStrokeArrow(
                shapeMatch,
                id: 'shape_${++_nextEditableShapeId}',
                color: newStroke.color,
                strokeWidth: newStroke.options.size,
                squareCaps: stows.evoruSquareLineCaps.value,
                clampToPageRect: Offset.zero & page.size,
              );
              page.redrawStrokes();
              if (removedSnapshots.isNotEmpty) {
                history.recordChange(
                  HistoricShapeDelete(
                    pageIndex: dragPageIndex!,
                    shapes: removedSnapshots,
                  ),
                );
              }
              history.recordChange(
                HistoricAdd(
                  strokes: [],
                  images: [],
                  // Both pieces, so redo restores shaft and head.
                  shapes: [shaft.clone(), head.clone()],
                  shapesPageIndex: dragPageIndex,
                ),
              );
              HapticFeedback.selectionClick();
              return;
            }
          }
          // Multi-stroke arrow (shaft + wing(s)): previously only the
          // whiteboard assembled these, so the natural way to draw an
          // arrow in a notebook never snapped.
          if (page.strokes.isNotEmpty) {
            final recentCount = page.strokes.length < 2 ? 1 : 2;
            final recent = page.strokes.sublist(
              page.strokes.length - recentCount,
            );
            final match = ShapeRecognizer.tryRecognizeMultiStrokeArrow(
              [
                for (final st in recent) st.rawCenterPoints,
                newStroke.rawCenterPoints,
              ],
              scale: _transformationController.value.approxScale,
              strokeTimes: [
                for (final st in recent) st.finishedAt,
                newStroke.finishedAt,
              ],
            );
            if (match != null) {
              final consumePrev = match.consumedStrokeCount - 1;
              final removed = recent.sublist(recent.length - consumePrev);
              for (final st in removed) {
                page.strokes.remove(st);
              }
              createPage(newStroke.pageIndex);
              final ctrl = page.editableShapesController;
              ctrl.canonicalArrowMold = stows.evoruCanonicalArrowMold.value;
              final (shaft, head) = ctrl.addMultiStrokeArrow(
                match,
                id: 'shape_${++_nextEditableShapeId}',
                color: newStroke.color,
                strokeWidth: newStroke.options.size,
                squareCaps: stows.evoruSquareLineCaps.value,
                clampToPageRect: Offset.zero & page.size,
              );
              page.redrawStrokes();
              history.recordChange(
                HistoricDelete(strokes: removed, images: []),
              );
              history.recordChange(
                HistoricAdd(
                  strokes: [],
                  images: [],
                  // Both pieces, so redo restores shaft and head.
                  shapes: [shaft.clone(), head.clone()],
                  shapesPageIndex: dragPageIndex,
                ),
              );
              HapticFeedback.selectionClick();
              return;
            }
          }
          DetectedShape? detected;
          try {
            detected = ShapeRecognizer.recognizeOnLift(
              newStroke.rawCenterPoints,
              enabled: true,
              scale: _transformationController.value.approxScale,
              // Finger only: kind decides, never pressure (a finger
              // can report pressure and a stylus can report none).
              isTouch: currentPointerKind == PointerDeviceKind.touch,
            );
          } catch (_) {
            detected = null;
          }
          // Safety net for the whole conversion, not just
          // recognition: if snap/connect/add/history throws,
          // fall through and commit the raw stroke below so it
          // stays visible and erasable instead of a ghost left
          // on the live layer with no model entry.
          EditableShape? addedShape;
          try {
            if (detected != null) {
              var shape = _buildEditableShapeFromDetected(detected, newStroke);
              createPage(newStroke.pageIndex);
              page.editableShapesController.canonicalArrowMold =
                  stows.evoruCanonicalArrowMold.value;
              if (shape is EditableLine) {
                final merged = page.editableShapesController
                    .tryMergeContinuationLine(
                      shape,
                      snapRadius:
                          28.0 / _transformationController.value.approxScale,
                    );
                if (merged != null) {
                  final (mergedLine, beforeJson) = merged;
                  page.editableShapesController.selectedShape = mergedLine;
                  page.redrawStrokes();
                  history.recordChange(
                    HistoricShapeEdit(
                      pageIndex: newStroke.pageIndex,
                      beforeJson: beforeJson,
                      afterJson: mergedLine.toJson(),
                    ),
                  );
                  HapticFeedback.selectionClick();
                  return;
                }
              }
              page.editableShapesController.snapNewShapeToNeighbors(
                shape,
                snapRadius: 28.0 / _transformationController.value.approxScale,
              );
              final snapSideEffects = List<ShapeEditDelta>.of(
                page.editableShapesController.lastSnapSideEffects,
              );
              final (connectedShape, removedParabola) = _maybeConnectParabola(
                page.editableShapesController,
                shape,
                _transformationController.value.approxScale,
              );
              shape = connectedShape;
              final added = addedShape = page.editableShapesController.addShape(
                shape,
                clampToPageRect: Offset.zero & page.size,
              );
              if (removedParabola != null) {
                history.recordChange(
                  HistoricShapeDelete(
                    pageIndex: newStroke.pageIndex,
                    shapes: [removedParabola.clone()],
                  ),
                );
              }
              final isUnlinkedPiece = (added is EditableChevron ||
                      (added is EditableLine && !added.isArrow)) &&
                  added.linkId == null;
              page.editableShapesController.selectedShape =
                  isUnlinkedPiece ? null : added;
              page.redrawStrokes();
              if (snapSideEffects.isNotEmpty) {
                history.recordChange(
                  HistoricShapeAdd(
                    pageIndex: newStroke.pageIndex,
                    shapes: [shape.clone()],
                    sideEffects: [
                      for (final e in snapSideEffects)
                        (e.beforeJson, e.afterJson),
                    ],
                  ),
                );
              } else {
                history.recordChange(
                  HistoricAdd(strokes: [newStroke], images: []),
                );
                history.recordChange(
                  HistoricShapeConvert(
                    pageIndex: newStroke.pageIndex,
                    rawStroke: newStroke,
                    shape: shape.clone(),
                  ),
                );
              }
              HapticFeedback.selectionClick();
              return;
            }
          } catch (_) {
            if (addedShape != null) {
              page.editableShapesController.removeById(addedShape.id);
            }
            page.redrawStrokes();
          }
        }

        createPage(newStroke.pageIndex);
        page.insertStroke(newStroke);
        page.redrawStrokes();
        history.recordChange(HistoricAdd(strokes: [newStroke], images: []));
      } else if (currentTool is Eraser) {
        final eraser = currentTool as Eraser;
        _dynamicEraserRadius = eraser.size;
        _clearEraserCursor();
        final erased = eraser.onDragEnd();
        final (preciseRemoved, preciseAdded) = eraser.onPreciseDragEnd();
        final erasedShapes = List<EditableShape>.from(_erasedEditableShapes);
        _erasedEditableShapes.clear();
        if (stylusButtonWasPressed || stows.disableEraserAfterUse.value) {
          stylusButtonWasPressed = false;
          currentTool = _lastNonEraserTool;
        }
        if (erased.isEmpty &&
            erasedShapes.isEmpty &&
            preciseRemoved.isEmpty) {
          shouldSave = false;
          return;
        }
        if (preciseRemoved.isNotEmpty) {
          history.recordChange(
            HistoricReplaceStrokes(
              removed: preciseRemoved,
              added: preciseAdded,
            ),
          );
          page.redrawStrokes();
        }
        if (erased.isNotEmpty && erasedShapes.isNotEmpty) {
          history.recordChange(
            HistoricDelete(
              strokes: erased,
              images: [],
              shapes: erasedShapes,
              shapesPageIndex: dragPageIndex,
            ),
          );
        } else if (erased.isNotEmpty) {
          history.recordChange(HistoricDelete(strokes: erased, images: []));
        } else if (erasedShapes.isNotEmpty) {
          history.recordChange(
            HistoricShapeDelete(
              pageIndex: dragPageIndex!,
              shapes: erasedShapes,
            ),
          );
        }
      } else if (currentTool is Select) {
        if (_rotatingSelection) {
          final select = currentTool as Select;
          if (_rotatePivot != null && _rotateAppliedAngle != 0) {
            history.recordChange(
              HistoricRotateSelection(
                pageIndex: select.selectResult.pageIndex,
                pivot: _rotatePivot!,
                angleRad: _rotateAppliedAngle,
                strokes: List<Stroke>.from(select.selectResult.strokes),
                images: List<EditorImage>.from(select.selectResult.images),
                shapes:
                    List<EditableShape>.from(select.selectResult.shapes),
              ),
            );
          }
          // Release: replace the rotated-diamond outline with the
          // clean axis-aligned box around the rotated content, so
          // dashed outline, corner handles and â†» all share it.
          Select.rebuildSelectionPath(select.selectResult,
              _transformationController.value.approxScale);
          _rotatingSelection = false;
          select.isRotatingSelection = false;
          _rotatePivot = null;
          _rotateAppliedAngle = 0;
          page.redrawStrokes();
          shouldSave = true;
        } else if (_stretchingLine != null) {
          final line = _stretchingLine!;
          final newA = Offset(line.points.first.x, line.points.first.y);
          final newB = Offset(line.points.last.x, line.points.last.y);
          if (_stretchOrigStart != null &&
              _stretchOrigEnd != null &&
              (newA != _stretchOrigStart || newB != _stretchOrigEnd)) {
            history.recordChange(
              HistoricLineStretch(
                stroke: line,
                oldStart: _stretchOrigStart!,
                oldEnd: _stretchOrigEnd!,
                newStart: newA,
                newEnd: newB,
              ),
            );
          }
          _stretchingLine = null;
          _stretchingEndIndex = -1;
          _stretchAnchorEnd = null;
          _stretchOrigStart = null;
          _stretchOrigEnd = null;
          page.redrawStrokes();
        } else if (_resizingSelection) {
          final select = currentTool as Select;
          if (_resizeOrigBounds != null &&
              _resizeLastBounds != null &&
              _resizeOrigBounds != _resizeLastBounds) {
            history.recordChange(
              HistoricResizeStrokes(
                strokes: List<Stroke>.from(select.selectResult.strokes),
                oldBounds: _resizeOrigBounds!,
                newBounds: _resizeLastBounds!,
                shapesPageIndex: select.selectResult.shapes.isNotEmpty
                    ? select.selectResult.pageIndex
                    : null,
                beforeShapeJsons: _resizeOrigShapeJsons,
                afterShapeJsons: [
                  for (final sh in select.selectResult.shapes) sh.toJson(),
                ],
              ),
            );
          }
          _resizingSelection = false;
          _resizeFixedCorner = null;
          _resizeLastBounds = null;
          _resizeOrigBounds = null;
          _resizeOrigShapeJsons = const [];
          page.redrawStrokes();
        } else {
          final select = currentTool as Select;
          if (select.doneSelecting) {
            if (moveOffset == .zero) return;
            history.recordChange(
              HistoricMove(
                pageIndex: select.selectResult.pageIndex,
                prevPageIndex: select.selectResult.pageIndexStart!,
                strokes: select.selectResult.strokes,
                images: select.selectResult.images,
                shapes: List<EditableShape>.from(select.selectResult.shapes),
                offset: .fromLTRB(
                  moveOffset.dx,
                  moveOffset.dy,
                  moveOffset.dx,
                  moveOffset.dy,
                ),
              ),
            );
            select.selectResult.pageIndexStart = select.selectResult.pageIndex;
          } else {
            shouldSave = false;
            select.onDragEnd(
              page.strokes,
              page.images,
              page.editableShapesController,
              _transformationController.value.approxScale,
            );

            if (select.selectResult.isEmpty) {
              Select.currentSelect.unselect();
            }
          }
        }
      } else if (currentTool is RecolorPen) {
        final recolor = currentTool as RecolorPen;
        final changes = recolor.finishDrag();
        if (changes.strokes.isEmpty && changes.shapes.isEmpty) {
          shouldSave = false;
        } else {
          history.recordChange(
            HistoricColorChange(
              pageIndex: dragPageIndex!,
              colorChanges: changes.strokes,
              shapeColorChanges: changes.shapes,
            ),
          );
          page.editableShapesController.repaint.notify();
          page.redrawStrokes();
        }
      } else if (currentTool is LaserPointer) {
        shouldSave = false;
        final newStroke = (currentTool as LaserPointer).onDragEnd(
          page.redrawStrokes,
          (Stroke stroke) {
            page.laserStrokes.remove(stroke);
          },
        );
        if (newStroke != null) page.laserStrokes.add(newStroke);
      }
    });

    _lenovoStylusController?.onStrokeEnded();
    if (shouldSave) autosaveAfterDelay();
  }

  void onInteractionEnd(ScaleEndDetails details) {
    // reset after 1ms to keep track of the same gesture only
    _lastSeenPointerCountTimer?.cancel();
    _lastSeenPointerCountTimer = Timer(const Duration(milliseconds: 10), () {
      lastSeenPointerCount = 0;
    });
  }

  void updatePointerData(PointerDeviceKind kind, double? pressure) {
    currentPointerKind = kind;
    currentPressure = pressure;
  }

  void onHovering() {
    isHovering = true;
  }

  void onHoverPosition(Offset globalPos) {
    if (currentTool is! Eraser) {
      _clearEraserCursor();
      return;
    }
    final pIdx = onWhichPageIsFocalPoint(globalPos);
    final eraser = currentTool as Eraser;
    for (int i = 0; i < coreInfo.pages.length; i++) {
      final page = coreInfo.pages[i];
      if (i == pIdx && page.renderBox != null) {
        page.eraserCursorRadius = eraser.size;
        page.eraserCursorPos.value = page.renderBox!.globalToLocal(globalPos);
      } else if (page.eraserCursorPos.value != null) {
        page.eraserCursorPos.value = null;
      }
    }
  }

  void onHoveringEnd() {
    isHovering = false;
    _clearEraserCursor();
  }

  void onStylusButtonChanged(bool buttonIsPressed) {
    if (buttonIsPressed) {
      stylusButtonWasPressed = true;
      if (Pen.currentStroke != null) {
        Pen.currentStroke = null;
      }
      if (currentTool is! Eraser) {
        currentTool = Eraser();
      }
    } else {
      if (stylusButtonWasPressed && currentTool is Eraser) {
        stylusButtonWasPressed = false;
        currentTool = _lastNonEraserTool;
      }
    }

    if (mounted) setState(() {});
  }

  void onMoveImage(EditorImage image, Rect offset) {
    history.recordChange(
      HistoricMove(
        pageIndex: image.pageIndex,
        prevPageIndex: image.pageIndex,
        strokes: [],
        images: [image],
        offset: offset,
      ),
    );
    // setState to update undo button
    setState(() {});
    autosaveAfterDelay();
  }

  void onDeleteImage(EditorImage image) {
    history.recordChange(HistoricDelete(strokes: [], images: [image]));
    setState(() {
      coreInfo.pages[image.pageIndex].images.remove(image);
    });
    autosaveAfterDelay();
  }

  void listenToQuillChanges(QuillStruct quill, int pageIndex) {
    quill.changeSubscription?.cancel();
    quill.changeSubscription = quill.controller.changes.listen((event) {
      if (_suppressQuillHistory || !mounted) return;
      final currentIdx = coreInfo.pages.indexWhere((p) => p.quill == quill);
      if (currentIdx < 0) return;
      final undoRedoButtonsNeedUpdating = !history.canUndo || history.canRedo;
      _addQuillChangeToHistory(
        quill: quill,
        pageIndex: currentIdx,
        event: event,
      );
      createPage(currentIdx); // create empty last page
      if (undoRedoButtonsNeedUpdating) {
        setState(() {});
      }
      autosaveAfterDelay();
    });
    quill.focusNode.removeListener(_onQuillFocusChange);
    quill.focusNode.addListener(_onQuillFocusChange);
  }

  void _onQuillFocusChange() {
    for (final page in coreInfo.pages) {
      if (!page.quill.focusNode.hasFocus) continue;
      quillFocus.value = page.quill;
    }
  }

  void _addQuillChangeToHistory({
    required QuillStruct quill,
    required int pageIndex,
    required flutter_quill.DocChange event,
  }) {
    final eventWasUndo = quill.controller.hasRedo;
    if (eventWasUndo) return;

    // the change subscription sometimes fires multiple times for the same change
    // so compare the "before" of each change to merge them
    if (history.canUndo && !history.canRedo) {
      final lastChange = history.peekUndo();
      if (lastChange is HistoricQuillChange &&
          lastChange.pageIndex == pageIndex &&
          lastChange.quillChange.before == event.before) {
        // Remove the last change, to be replaced.
        // This only pops it from the list; [this.undo] is not called.
        history.undo();
      }
    }

    history.recordChange(
      HistoricQuillChange(pageIndex: pageIndex, quillChange: event),
    );
  }

  void autosaveAfterDelay() {
    if (history.isCurrentStateSaved && !_hasUnsavedNonHistoryChanges) {
      return cancelAutosaveAndMarkSaved();
    }
    _consecutiveSaveFailures = 0;

    late final void Function() callback;

    void startTimer() {
      _delayedSaveTimer?.cancel();
      if (stows.autosaveDelay.value < 0) return;
      _delayedSaveTimer = Timer(
        Duration(milliseconds: stows.autosaveDelay.value),
        callback,
      );
    }

    callback = () {
      if (_disposed) return;
      if (Pen.currentStroke != null) {
        // don't save yet if the pen is currently drawing
        startTimer();
        return;
      }
      saveToFile();
    };

    if (!_disposed && savingState.value != .saving) {
      savingState.value = .waitingToSave;
    }
    startTimer();
  }

  var _hasUnsavedNonHistoryChanges = false;

  void _markNonHistoryChangeAndAutosave() {
    _hasUnsavedNonHistoryChanges = true;
    autosaveAfterDelay();
  }

  void cancelAutosaveAndMarkSaved() {
    _delayedSaveTimer?.cancel();
    _consecutiveSaveFailures = 0;
    if (!_disposed) {
      savingState.value = .saved;
    }
    history.markLastChangeAsSaved();
    _hasUnsavedNonHistoryChanges = false;
  }

  Future<void>? _activeSaveFuture;
  var _disposed = false;

  Future<void> saveToFile() async {
    if (coreInfo.readOnly || _disposed) return;

    switch (savingState.value) {
      case .saved:
        // avoid saving if nothing has changed
        return;
      case .saving:
        // avoid re-entrant concurrent saves; wait for the active save to finish
        log.warning('saveToFile() called while already saving');
        final inFlight = _activeSaveFuture;
        if (inFlight != null) {
          await inFlight;
        }
        return;
      case .waitingToSave:
        // continue
        _delayedSaveTimer?.cancel();
        savingState.value = .saving;
    }
    if (history.isCurrentStateSaved && !_hasUnsavedNonHistoryChanges) {
      return cancelAutosaveAndMarkSaved();
    }

    final future = _saveToFileImpl();
    _activeSaveFuture = future;
    try {
      await future;
    } finally {
      if (identical(_activeSaveFuture, future)) {
        _activeSaveFuture = null;
      }
      // Never leave savingState wedged in SavingState.saving after any throw/exit.
      if (!_disposed && savingState.value == .saving) {
        savingState.value = .waitingToSave;
      }
    }
  }

  Future<void> _saveToFileImpl() async {
    final bool writingNonHistory = _hasUnsavedNonHistoryChanges;
    final Historic? savedSnapshot = history.lastChange;
    String filePath = coreInfo.filePath + Editor.extension;
    try {
      if (debugSaveOverride != null) {
        await debugSaveOverride!().timeout(const Duration(seconds: 15));
      } else {
        await _renameFileNow().timeout(const Duration(seconds: 10));
        filePath = coreInfo.filePath + Editor.extension;

        final Uint8List bson;
        final OrderedAssetCache assets;
        coreInfo.assetCache.allowRemovingAssets = false;
        try {
          (bson, assets) = coreInfo.saveToBinary(
            currentPageIndex: currentPageIndex,
          );
        } finally {
          coreInfo.assetCache.allowRemovingAssets = true;
        }

        await Future.wait([
          FileManager.writeFile(filePath, bson, awaitWrite: true),
          for (int i = 0; i < assets.length; ++i)
            assets
                .getBytes(i)
                .then(
                  (bytes) => FileManager.writeFile(
                    '$filePath.$i',
                    bytes,
                    awaitWrite: true,
                  ),
                ),
          FileManager.removeUnusedAssets(filePath, numAssets: assets.length),
        ]).timeout(const Duration(seconds: 15));
      }

      _consecutiveSaveFailures = 0;
      history.markLastChangeAsSaved(savedSnapshot);
      if (writingNonHistory) _hasUnsavedNonHistoryChanges = false;
      final stillDirty =
          !history.isCurrentStateSaved || _hasUnsavedNonHistoryChanges;
      if (!_disposed) {
        savingState.value = stillDirty ? .waitingToSave : .saved;
      }
      _hasUnsyncedDriveChanges = true;
      if (stillDirty && mounted) autosaveAfterDelay();
    } catch (e, st) {
      _consecutiveSaveFailures++;
      log.severe(
        'Failed to save file (attempt $_consecutiveSaveFailures): $e',
        e,
        st,
      );
      if (!_disposed) {
        savingState.value = .waitingToSave;
      }
      return;
    }

    if (debugSaveOverride != null) return;
    if (!mounted || coreInfo.pages.isEmpty) return;
    try {
      final page = coreInfo.pages.first;
      if (page.size.width <= 0) return;
      final previewHeight = page.previewHeight(lineHeight: coreInfo.lineHeight);
      final thumbnailSize = Size(720, 720 * previewHeight / page.size.width);
      final thumbnail = await EditorExporter.screenshotPage(
        coreInfo: coreInfo,
        pageIndex: 0,
        rasterizeAllStrokes: true,
        targetSize: thumbnailSize,
        cropHeight: previewHeight,
        pixelRatio: 1,
      );
      ByteData? thumbnailPng;
      try {
        thumbnailPng = await thumbnail.toByteData(format: .png);
      } finally {
        thumbnail.dispose();
      }
      if (thumbnailPng != null) {
        await FileManager.writeFile(
          // Note that this ends with .sbn2.p
          '$filePath.p',
          thumbnailPng.buffer.asUint8List(),
          awaitWrite: true,
        );
      }
    } catch (e, st) {
      log.warning('Failed to generate preview thumbnail: $e', e, st);
    }
  }

  Future<void> _handleExitWhileUnsaved() async {
    if (_exitPending) {
      // Second back press while save is still running/failing: never trap user.
      if (!mounted) return;
      setState(() => _allowForcedPop = true);
      Navigator.of(context).pop();
      return;
    }

    _exitPending = true;
    snackBarNeedsToSaveBeforeExiting();
    try {
      final saveFuture = savingState.value == .saving
          ? (_activeSaveFuture ?? Future<void>.value())
          : saveToFile();
      await saveFuture.timeout(exitSaveTimeout);
    } catch (e) {
      log.warning('Save on exit timed out or failed: $e');
    } finally {
      _exitPending = false;
    }

    if (!mounted) return;
    if (savingState.value == .saved) {
      Navigator.of(context).pop();
      return;
    }

    // Save failed or timed out: allow clean exit instead of trapping the user.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(EvoruExtraStrings.saveFailedExiting)),
    );
    setState(() => _allowForcedPop = true);
    Navigator.of(context).pop();
  }

  late final _filenameFormKey = GlobalKey<FormState>();
  late final filenameTextEditingController = TextEditingController();
  Timer? _renameTimer;
  void renameFile([String? _]) {
    _renameTimer?.cancel();
    _renameTimer = Timer(const Duration(seconds: 5), _renameFileNow);
  }

  Future<void> _renameFileNow() async {
    final newName = filenameTextEditingController.text.trim();
    if (newName == coreInfo.fileName) return;

    if (_filenameFormKey.currentState?.validate() ??
        _validateFilenameTextField(newName) == null) {
      coreInfo.filePath = await FileManager.moveFile(
        coreInfo.filePath + Editor.extension,
        newName.trim() + Editor.extension,
      );
      coreInfo.filePath = coreInfo.filePath.substring(
        0,
        coreInfo.filePath.lastIndexOf(Editor.extension),
      );
      needsNaming = false;
    }

    final actualName = coreInfo.fileName;
    if (actualName != newName) {
      // update text field if renamed differently
      filenameTextEditingController.value = filenameTextEditingController.value
          .copyWith(
            text: actualName,
            selection: TextSelection.fromPosition(
              TextPosition(offset: actualName.length),
            ),
            composing: TextRange.empty,
          );
    }
  }

  String? _validateFilenameTextField(String? newName) {
    if (newName == null) return null;
    return FileManager.validateFilename(newName);
  }

  void updateColorBar(Color color) {
    if (stows.recentColorsDontSavePresets.value) {
      if (ColorBar.colorPresets.any(
        (colorPreset) => colorPreset.color == color,
      )) {
        return;
      }
    }

    final newColorString = color.toARGB32().toString();

    // migrate from old pref format
    if (stows.recentColorsChronological.value.length !=
        stows.recentColorsPositioned.value.length) {
      log.info(
        'MIGRATING recentColors: ${stows.recentColorsChronological.value.length} vs ${stows.recentColorsPositioned.value.length}',
      );
      stows.recentColorsChronological.value = List.of(
        stows.recentColorsPositioned.value,
      );
    }

    if (stows.pinnedColors.value.contains(newColorString)) {
      // do nothing, color is already pinned
    } else if (stows.recentColorsPositioned.value.contains(newColorString)) {
      // if it's already a recent color, move it to the top
      stows.recentColorsChronological.value.remove(newColorString);
      stows.recentColorsChronological.value.add(newColorString);
      stows.recentColorsChronological.notifyListeners();
    } else {
      if (stows.recentColorsPositioned.value.length >=
          stows.recentColorsLength.value) {
        // if full, replace the oldest color with the new one
        final removedColorString = stows.recentColorsChronological.value
            .removeAt(0);
        stows.recentColorsChronological.value.add(newColorString);
        final int removedColorPosition = stows.recentColorsPositioned.value
            .indexOf(removedColorString);
        stows.recentColorsPositioned.value[removedColorPosition] =
            newColorString;
      } else {
        // if not full, add the new color to the end
        stows.recentColorsChronological.value.add(newColorString);
        stows.recentColorsPositioned.value.insert(0, newColorString);
      }
      stows.recentColorsChronological.notifyListeners();
      stows.recentColorsPositioned.notifyListeners();
    }
  }

  /// Prompts the user to pick photos from their device.
  /// Returns the number of photos picked.
  ///
  /// If [photoInfos] is provided, it will be used instead of the file picker.
  Future<int> _pickPhotos([List<_PhotoInfo>? photoInfos]) async {
    if (coreInfo.readOnly) return 0;

    final currentPageIndex = this.currentPageIndex;

    photoInfos ??= await _pickPhotosWithFilePicker();
    if (!mounted || photoInfos.isEmpty || coreInfo.pages.isEmpty) return 0;

    final safePageIndex = currentPageIndex.clamp(0, coreInfo.pages.length - 1);

    /// Some Android platforms allow selecting a pdf here.
    /// Tell user to use the Import PDF function instead.
    var triedToPickPdf = false;

    final images = <EditorImage>[];
    for (final _PhotoInfo photoInfo in photoInfos) {
      if (photoInfo.extension.toLowerCase() == '.pdf') {
        triedToPickPdf = true;
        continue;
      } else if (photoInfo.extension.toLowerCase() == '.svg') {
        images.add(
          SvgEditorImage(
            id: coreInfo.nextImageId++,
            svgString: utf8.decode(photoInfo.bytes),
            svgFile: null,
            pageIndex: safePageIndex,
            pageSize: coreInfo.pages[safePageIndex].size,
            onMoveImage: onMoveImage,
            onDeleteImage: onDeleteImage,
            onMiscChange: _markNonHistoryChangeAndAutosave,
            onLoad: () {
              if (mounted) setState(() {});
            },
            assetCache: coreInfo.assetCache,
          ),
        );
      } else {
        images.add(
          PngEditorImage(
            id: coreInfo.nextImageId++,
            extension: photoInfo.extension,
            imageProvider: MemoryImage(photoInfo.bytes),
            pageIndex: safePageIndex,
            pageSize: coreInfo.pages[safePageIndex].size,
            onMoveImage: onMoveImage,
            onDeleteImage: onDeleteImage,
            onMiscChange: _markNonHistoryChangeAndAutosave,
            onLoad: () {
              if (mounted) setState(() {});
            },
            assetCache: coreInfo.assetCache,
          ),
        );
      }
    }

    if (images.isNotEmpty) {
      // use the Select tool so that the user can move the new image
      currentTool = Select.currentSelect;

      history.recordChange(HistoricAdd(strokes: const [], images: images));
      createPage(safePageIndex);
      coreInfo.pages[safePageIndex].images.addAll(images);
      autosaveAfterDelay();
    }

    if (triedToPickPdf && mounted) {
      await showDialog(
        context: context,
        builder: (context) => AdaptiveAlertDialog(
          title: Text(t.editor.photoPdfError.title),
          content: Text(t.editor.photoPdfError.message),
          actions: [
            CupertinoDialogAction(
              child: Text(t.common.done),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      );
    }

    return images.length;
  }

  Future<List<_PhotoInfo>> _pickPhotosWithFilePicker() async {
    final List<PlatformFile> files = await FilePicker.pickFiles(
      type: FileType.custom,
      // Taken from
      // https://github.com/brendan-duncan/image/blob/main/doc/formats.md
      // (plus .svg)
      allowedExtensions: [
        'jpg',
        'jpeg',
        'png',
        'gif',
        'tiff',
        'bmp',
        'tga',
        'ico',
        'pvrtc',
        'svg',
        'webp',
        'psd',
        'exr',
      ],
    );
    if (files.isEmpty) return const [];

    return Future.wait([
      for (final file in files)
        () async {
          final extension = p.extension(file.path ?? file.name);
          if (extension.isEmpty) return null;
          final bytes = await file.readAsBytes();
          return _PhotoInfo(bytes, extension);
        }(),
    ]).then((list) => list.nonNulls.toList());
  }

  /// Prompts the user to pick a PDF to import.
  /// Returns whether a PDF was picked.
  Future<bool> importPdf() async {
    if (coreInfo.readOnly) return false;
    if (!Editor.canRasterPdf) return false;

    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (!mounted || file == null || file.path == null) return false;

    return importPdfFromFilePath(file.path!);
  }

  Future<bool> importPdfFromFilePath(String path) async {
    final pdfDocument = await coreInfo.assetCache.pdfDocumentCache.load(path);
    if (!mounted || pdfDocument.pages.isEmpty) {
      return false;
    }

    if (coreInfo.pages.isEmpty) {
      createPage(-1);
    }

    // insert before the empty page
    final startPageIndex = coreInfo.pages.length - 1;
    final newPages = <EditorPage>[];

    for (final pdfPage in pdfDocument.pages) {
      assert(pdfPage.pageNumber >= 1, 'pdfrx page numbers start at 1');

      // Resize to a similar size to other pages
      final pageSize = EditorPage.normalizePageSize(
        pdfPage.width,
        pdfPage.height,
      );

      final pageIndex = coreInfo.pages.length - 1;
      final page = EditorPage(
        size: pageSize,
        backgroundImage: PdfEditorImage(
          id: coreInfo.nextImageId++,
          pdfBytes: null,
          pdfFile: File(path),
          pdfPage: pdfPage.pageNumber - 1,
          pageIndex: pageIndex,
          pageSize: pageSize,
          naturalSize: pdfPage.size,
          onMoveImage: onMoveImage,
          onDeleteImage: onDeleteImage,
          onMiscChange: _markNonHistoryChangeAndAutosave,
          onLoad: () {
            if (mounted) setState(() {});
          },
          assetCache: coreInfo.assetCache,
        ),
      );
      coreInfo.pages.insert(pageIndex, page);
      listenToQuillChanges(page.quill, pageIndex);
      newPages.add(page);
    }

    for (var i = startPageIndex; i < coreInfo.pages.length; ++i) {
      coreInfo.pages[i].updatePageIndex(i);
    }

    history.recordChange(
      HistoricMultiplePageInsert(pageIndex: startPageIndex, pages: newPages),
    );

    if (mounted) setState(() {});

    autosaveAfterDelay();

    return true;
  }

  Future<void> _copySelection() async {
    if (currentTool is! Select) return;
    final select = currentTool as Select;
    if (!select.doneSelecting || select.selectResult.isEmpty) return;

    final status = await EvoruClipboard.instance.copy(
      strokes: select.selectResult.strokes,
      shapes: select.selectResult.shapes,
      images: select.selectResult.images,
    );
    if (!mounted) return;
    if (status == ClipboardCopyStatus.ok) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(milliseconds: 1400),
            content: Text(EvoruExtraStrings.copiedToClipboard),
          ),
        );
    } else if (status == ClipboardCopyStatus.tooLarge) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(EvoruExtraStrings.clipboardTooLarge)),
        );
    }
  }

  Future paste() async {
    if (coreInfo.readOnly ||
        EvoruClipboard.instance.isEmpty ||
        coreInfo.pages.isEmpty ||
        !mounted) {
      return;
    }

    final screenSize = MediaQuery.sizeOf(context);
    final screenCenter = Offset(screenSize.width * 0.5, screenSize.height * 0.5);
    final targetPageIndex =
        (onWhichPageIsFocalPoint(screenCenter) ?? currentPageIndex).clamp(
          0,
          coreInfo.pages.length - 1,
        );
    final page = coreInfo.pages[targetPageIndex];
    Offset targetCenter = Offset(page.size.width * 0.5, page.size.height * 0.5);
    if (page.renderBox != null) {
      final local = page.renderBox!.globalToLocal(screenCenter);
      if (local.dx.isFinite && local.dy.isFinite) {
        targetCenter = Offset(
          local.dx.clamp(0.0, page.size.width).toDouble(),
          local.dy.clamp(0.0, page.size.height).toDouble(),
        );
      }
    }

    final pasted = EvoruClipboard.instance.materialize(
      targetCenter: targetCenter,
      pageIndex: targetPageIndex,
      page: page,
      includeImages: true,
      clampToPageBounds: _pageWallRect(page.size),
      allocateImageId: () => coreInfo.nextImageId++,
      assetCache: coreInfo.assetCache,
      pageSize: page.size,
      onMoveImage: onMoveImage,
      onDeleteImage: onDeleteImage,
      onMiscChange: _markNonHistoryChangeAndAutosave,
      onImageLoad: () {
        if (mounted) setState(() {});
      },
    );
    if (pasted == null || pasted.isEmpty) return;

    setState(() {
      createPage(targetPageIndex);
      page.strokes.addAll(pasted.strokes);
      page.images.addAll(pasted.images);
      for (final sh in pasted.shapes) {
        page.editableShapesController.addShape(sh);
      }

      currentTool = Select.currentSelect;
      final select = Select.currentSelect;
      select.doneSelecting = true;
      select.isResizeMode = false;
      select.isRotatingSelection = false;
      select.selectResult = SelectResult(
        pageIndex: targetPageIndex,
        strokes: pasted.strokes,
        images: pasted.images,
        shapes: pasted.shapes,
        path: Path(),
        pageIndexStart: targetPageIndex,
      );
      Select.rebuildSelectionPath(
        select.selectResult,
        _transformationController.value.approxScale,
      );

      history.recordChange(
        HistoricAdd(
          strokes: pasted.strokes,
          images: pasted.images,
          shapes: pasted.shapes.map((s) => s.clone()).toList(),
          shapesPageIndex: pasted.shapes.isNotEmpty ? targetPageIndex : null,
        ),
      );
      page.redrawStrokes();
      autosaveAfterDelay();
    });
  }

  Future exportAsPdf(BuildContext context) async {
    final totalPages = coreInfo.pages.length;
    if (totalPages == 0) return;

    final selection = await showExportPagesDialog(
      context: context,
      totalPages: totalPages,
      isPdfMode: true,
      initialFileName: coreInfo.fileName,
    );
    if (selection == null) return;
    if (!selection.mergeAll && selection.selectedIndices.isEmpty) return;

    if (!context.mounted) return;
    if (selection.mergeAll || selection.mergeSelectedInOnePdf) {
      final List<int>? selectedIndices = selection.mergeAll
          ? null
          : selection.selectedIndices;
      final pdf = await EditorExporter.generatePdf(
        coreInfo,
        context,
        selectedPageIndices: selectedIndices,
      );
      final bytes = await pdf.save();
      if (!context.mounted) return;
      await FileManager.exportFile(
        buildExportFileName(
          baseName: selection.fileName,
          extension: 'pdf',
          isSingleOutput: true,
        ),
        bytes,
        context: context,
      );
    } else {
      for (final pageIndex in selection.selectedIndices) {
        if (!context.mounted) return;
        if (pageIndex < 0 || pageIndex >= coreInfo.pages.length) continue;
        final pdf = await EditorExporter.generatePdf(
          coreInfo,
          context,
          selectedPageIndices: [pageIndex],
        );
        final bytes = await pdf.save();
        if (!context.mounted) return;
        await FileManager.exportFile(
          buildExportFileName(
            baseName: selection.fileName,
            extension: 'pdf',
            isSingleOutput: false,
            pageNumber: pageIndex + 1,
          ),
          bytes,
          context: context,
        );
      }
    }
  }

  /// Exports the current note as an SBA (Saber Archive) file.
  Future exportAsSba(BuildContext context) async {
    final sba = await coreInfo.saveToSba(currentPageIndex: currentPageIndex);
    if (!context.mounted) return;
    await FileManager.exportFile(
      '${coreInfo.fileName}.sba',
      Uint8List.fromList(sba),
      context: context,
    );
  }

  /// Exports the selected pages as PNG image files via the system share sheet
  /// (separate images or stitched into one vertical PNG), or as a single merged
  /// PDF if the user enabled "Merge selected pages into one PDF".
  Future exportAsPng(BuildContext context) async {
    final totalPages = coreInfo.pages.length;
    if (totalPages == 0 || !mounted) return;

    final selection = await showExportPagesDialog(
      context: this.context,
      totalPages: totalPages,
      isPdfMode: false,
      initialFileName: coreInfo.fileName,
    );
    if (selection == null || selection.selectedIndices.isEmpty || !mounted) {
      return;
    }

    if (selection.mergeSelectedInOnePdf) {
      final pdf = await EditorExporter.generatePdf(
        coreInfo,
        this.context,
        selectedPageIndices: selection.selectedIndices,
      );
      final bytes = await pdf.save();
      if (!mounted) return;
      await FileManager.exportFile(
        buildExportFileName(
          baseName: selection.fileName,
          extension: 'pdf',
          isSingleOutput: true,
        ),
        bytes,
        context: this.context,
      );
      return;
    }

    if (selection.mergeSelectedInOneImage &&
        selection.selectedIndices.length >= 2) {
      var shared = false;
      try {
        final stitchedBytes = await EditorExporter.exportPagesAsStitchedPngBytes(
          coreInfo: coreInfo,
          pageIndices: selection.selectedIndices,
        );
        if (stitchedBytes != null && stitchedBytes.isNotEmpty && mounted) {
          shared = await FileManager.exportFile(
            buildExportFileName(
              baseName: selection.fileName,
              extension: 'png',
              isSingleOutput: true,
            ),
            stitchedBytes,
            isImage: true,
            shareImage: true,
            context: this.context,
          );
        }
      } catch (e, st) {
        log.severe('Failed to stitch multi-page PNG export', e, st);
      }
      if (!mounted) return;
      if (!shared) {
        ScaffoldMessenger.maybeOf(this.context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(EvoruExtraStrings.pngExportFailed)));
      }
      return;
    }

    final isSingleImage = selection.selectedIndices.length == 1;
    final exportedFiles = <({String fileName, Uint8List bytes})>[];
    var failedCount = 0;
    for (final pageIndex in selection.selectedIndices) {
      if (!mounted) return;
      if (pageIndex < 0 || pageIndex >= coreInfo.pages.length) continue;

      try {
        final pngBytes = await EditorExporter.exportPageAsPngBytes(
          coreInfo: coreInfo,
          pageIndex: pageIndex,
        );
        if (pngBytes == null || pngBytes.isEmpty) {
          failedCount++;
          continue;
        }
        exportedFiles.add((
          fileName: buildExportFileName(
            baseName: selection.fileName,
            extension: 'png',
            isSingleOutput: isSingleImage,
            pageNumber: pageIndex + 1,
          ),
          bytes: pngBytes,
        ));
      } catch (e, st) {
        failedCount++;
        log.severe('Failed to render PNG for page ${pageIndex + 1}', e, st);
      }
    }

    if (!mounted) return;
    var shared = false;
    if (exportedFiles.isNotEmpty) {
      try {
        if (exportedFiles.length == 1) {
          shared = await FileManager.exportFile(
            exportedFiles.first.fileName,
            exportedFiles.first.bytes,
            isImage: true,
            shareImage: true,
            context: this.context,
          );
        } else {
          shared = await FileManager.exportFiles(
            exportedFiles,
            context: this.context,
          );
        }
      } catch (e, st) {
        log.severe('Failed to share exported PNG file(s)', e, st);
      }
    }

    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(this.context);
    if (messenger != null) {
      if (!shared || exportedFiles.isEmpty) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(EvoruExtraStrings.pngExportFailed)),
          );
      } else if (failedCount > 0) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                EvoruExtraStrings.pngExportPartial(
                  exportedFiles.length,
                  failedCount,
                ),
              ),
            ),
          );
      }
    }
  }

  void insertPageAfterCurrent() {
    if (!mounted) return;
    setState(() {
      final idx = currentPageIndex;
      insertPageAfter(idx);
      CanvasGestureDetector.scrollToPage(
        pageIndex: idx + 1,
        pages: coreInfo.pages,
        screenWidth: MediaQuery.sizeOf(context).width,
        transformationController: _transformationController,
      );
    });
  }

  void showPageManagerDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AdaptiveAlertDialog(
        title: Text(t.editor.pages),
        content: pageManager(context),
        actions: const [],
      ),
    );
  }

  void showOptionsBottomSheet() {
    if (!mounted) return;
    final colorScheme = ColorScheme.of(context);
    showModalBottomSheet(
      context: context,
      builder: (context) => bottomSheet(context),
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: colorScheme.surface,
      constraints: const BoxConstraints(maxWidth: 500),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final platform = Theme.of(context).platform;
    final isToolbarVertical =
        stows.editorToolbarAlignment.value == .left ||
        stows.editorToolbarAlignment.value == .right;

    StylusPalmGuard.drawingToolActive =
        currentTool is Pen || currentTool is Eraser || currentTool is RecolorPen;
    final Widget canvas = CanvasGestureDetector(
      key: _canvasGestureDetectorKey,
      filePath: coreInfo.filePath,
      isDrawGesture: isDrawGesture,
      onInteractionEnd: onInteractionEnd,
      onDrawStart: onDrawStart,
      onDrawUpdate: onDrawUpdate,
      onDrawEnd: onDrawEnd,
      onDrawCancel: onDrawCancel,
      onHovering: onHovering,
      onHoverPosition: onHoverPosition,
      onHoveringEnd: onHoveringEnd,
      onStylusButtonChanged: onStylusButtonChanged,
      fingerLassoAllowed: () =>
          !stows.editorFingerDrawing.value &&
          currentTool is! Eraser &&
          currentTool is! RecolorPen,
      // Finger on a shape body/handle/filled table button, or inside
      // an active lasso selection: no tap+drag lasso steal.
      fingerLassoBlockedAt: (globalPos) {
        final pIdx = onWhichPageIsFocalPoint(globalPos);
        if (pIdx == null) return false;
        final page = coreInfo.pages[pIdx];
        if (page.renderBox == null) return false;
        final localPos = page.renderBox!.globalToLocal(globalPos);
        if (currentTool is Select &&
            Select.currentSelect.doneSelecting &&
            Select.currentSelect.selectResult.pageIndex == pIdx &&
            Select.currentSelect.selectResult.path.contains(localPos)) {
          return true;
        }
        if (_isLockBadgeVisible &&
            _hitTestPageImageLockBadge(page, localPos) != null) {
          return true;
        }
        if ((currentTool is Select || CanvasImage.activeImage != null) &&
            _hitTestPageImage(page, localPos, includeHandles: true) != null) {
          return true;
        }
        final scale = _transformationController.value.approxScale;
        return page.editableShapesController
            .hitTestShapeForFingerLasso(localPos, scale);
      },
      imageInteractionAt: _isImageInteractionAt,
      onFingerLassoStart: _onFingerLassoStart,
      onFingerLassoUpdate: _onFingerLassoUpdate,
      onFingerLassoEnd: _onFingerLassoEnd,
      onFingerLassoCancel: _onFingerLassoCancel,
      updatePointerData: updatePointerData,
      onStylusTap: (Offset globalPos) {
        if (coreInfo.readOnly) return;
        if (_isLockBadgeVisible) {
          final pIdx = onWhichPageIsFocalPoint(globalPos);
          if (pIdx != null) {
            final page = coreInfo.pages[pIdx];
            if (page.renderBox != null) {
              final localPos = page.renderBox!.globalToLocal(globalPos);
              final lockedHit = _hitTestPageImageLockBadge(page, localPos);
              if (lockedHit != null) {
                lockedHit.locked = false;
                lockedHit.onMiscChange?.call();
                if (currentTool is Select) {
                  CanvasImage.activateImage(lockedHit);
                }
                setState(() {});
                return;
              }
            }
          }
        }
        if (currentTool is Select) {
          final pIdx = onWhichPageIsFocalPoint(globalPos);
          if (pIdx == null) return;
          final page = coreInfo.pages[pIdx];
          if (page.renderBox == null) return;
          final localPos = page.renderBox!.globalToLocal(globalPos);
          final hitImg = _hitTestPageImage(page, localPos);
          if (hitImg != null) {
            CanvasImage.activateImage(hitImg);
            return;
          }
          final scale = _transformationController.value.approxScale.clamp(
            0.4,
            2.5,
          );
          final select = currentTool as Select;
          setState(() {
            final selected = select.selectAtTap(
              localPos,
              pIdx,
              page.strokes,
              hitRadius: (36.0 / scale).clamp(24.0, 75.0),
            );
            if (!selected) {
              _restoreToolAfterFingerLasso();
            }
            page.redrawStrokes();
          });
          return;
        }
        if (currentTool is! Pen) return;
        final pIdx = onWhichPageIsFocalPoint(globalPos);
        if (pIdx == null) return;
        final page = coreInfo.pages[pIdx];
        if (page.renderBox == null) return;
        final localPos = page.renderBox!.globalToLocal(globalPos);
        final pen = currentTool as Pen;
        final dotOptions = pen.options.copyWith(
          isComplete: true,
          simulatePressure: false,
          start: StrokeEndOptions.start(taperEnabled: false),
          end: StrokeEndOptions.end(taperEnabled: false),
        );
        final dotPressure = pen.pressureEnabled
            ? math.max(0.5, currentPressure ?? 0.5)
            : null;

        Select.currentSelect.unselect();
        final dotStroke = Stroke(
          color: pen.color,
          pressureEnabled: pen.pressureEnabled,
          options: dotOptions,
          pageIndex: pIdx,
          page: page,
          toolId: pen.toolId,
        )
          ..addPoint(localPos, dotPressure)
          ..addPoint(localPos + const Offset(1.0, 0.0), dotPressure)
          ..markPolygonNeedsUpdating();

        createPage(pIdx);
        page.insertStroke(dotStroke);
        history.recordChange(HistoricAdd(strokes: [dotStroke], images: []));
        page.redrawStrokes();
        setState(() {});
        autosaveAfterDelay();
      },
      onQuickTap: (Offset globalPos) {
        if (coreInfo.readOnly) return;
        final pIdx = onWhichPageIsFocalPoint(globalPos);
        if (pIdx == null) return;
        final page = coreInfo.pages[pIdx];
        if (page.renderBox == null) return;
        final localPos = page.renderBox!.globalToLocal(globalPos);
        if (_isLockBadgeVisible &&
            _hitTestPageImageLockBadge(page, localPos) != null) {
          return;
        }
        if (currentTool is Pen &&
            currentTool is! Highlighter &&
            !stows.editorFingerDrawing.value) {
          final hitImg = _hitTestPageImage(page, localPos);
          if (hitImg != null) {
            setState(() {
              currentTool = Select.currentSelect;
            });
            CanvasImage.activateImage(hitImg);
            return;
          }
        }
        if (currentTool is! Select) return;
        final hitImg = _hitTestPageImage(page, localPos);
        if (hitImg != null) {
          CanvasImage.activateImage(hitImg);
          return;
        }
        final scale = _transformationController.value.approxScale.clamp(
          0.4,
          2.5,
        );
        final select = currentTool as Select;
        setState(() {
          final selected = select.selectAtTap(
            localPos,
            pIdx,
            page.strokes,
            hitRadius: (36.0 / scale).clamp(24.0, 75.0),
          );
          if (!selected) {
            _restoreToolAfterFingerLasso();
          }
          page.redrawStrokes();
        });
      },
      undo: undo,
      redo: redo,
      pages: coreInfo.pages,
      initialPageIndex: coreInfo.initialPageIndex,
      initialScrollY: _initialScrollY,
      pageBuilder: pageBuilder,
      isTextEditing: () => currentTool == Tool.textEditing,
      placeholderPageBuilder: (BuildContext context, int pageIndex) {
        return Canvas(
          path: coreInfo.filePath,
          page: coreInfo.pages[pageIndex],
          pageIndex: 0,
          textEditing: false,
          coreInfo: EditorCoreInfo.placeholder,
          currentStroke: null,
          currentStrokeDetectedShape: null,
          currentSelection: null,
          placeholder: true,
          setAsBackground: null,
          currentTool: currentTool,
          currentScale: double.minPositive,
        );
      },
      transformationController: _transformationController,
    );

    final readonlyBanner = ReadOnlyBanner(
      coreInfo.readOnlyReason,
      action: coreInfo.readOnlyReason == .versionTooNew
          ? showVersionTooNewDialog
          : null,
    );

    final Widget toolbar = Collapsible(
      axis: isToolbarVertical ? .horizontal : .vertical,
      collapsed:
          DynamicMaterialApp.isFullscreen &&
          !stows.editorToolbarShowInFullscreen.value,
      maintainState: true,
      child: SafeArea(
        bottom: stows.editorToolbarAlignment.value != .up,
        child: Toolbar(
          readOnly: coreInfo.readOnly,
          // Long-press Select-mode menu in notebooks and A4 whiteboard.
          enableSelectModeMenu: true,
          setTool: (tool) {
            _toolBeforeFingerLasso = null;
            // Changing tool always recovers from any stuck gesture.
            _canvasGestureDetectorKey.currentState?.resetFingerLasso();
            if (currentTool == Tool.textEditing && tool != Tool.textEditing) {
              _dismissTextEditing();
            }
            if (currentTool is RecolorPen && tool is! RecolorPen) {
              (currentTool as RecolorPen).cancelDrag();
            }
            _resetTransientGestureFlags();
            lastSeenPointerCount = 0;
            if (tool is Eraser && currentTool is Eraser) {
              // setTool(Eraser) is a special case to toggle the eraser on/off
              tool = _lastNonEraserTool;
            }

            currentTool = tool;

            if (tool is Highlighter) {
              Highlighter.currentHighlighter = tool;
            } else if (tool is Pencil) {
              Pencil.currentPencil = tool;
            } else if (tool is ShapePen) {
              ShapePen.currentShapePen = tool;
            } else if (tool is Pen) {
              Pen.currentPen = tool;
            }

            if (mounted) setState(() {});
          },
          currentTool: currentTool,
          copySelection: _copySelection,
          duplicateSelection: () {
            final select = currentTool as Select;
            if (!select.doneSelecting) return;

            setState(() {
              final page = coreInfo.pages[select.selectResult.pageIndex];
              final strokes = select.selectResult.strokes;
              final images = select.selectResult.images;
              final shapes = select.selectResult.shapes;

              const duplicationFeedbackOffset = Offset(25, -25);

              final duplicatedStrokes = strokes.map((stroke) {
                return stroke.copy()..shift(duplicationFeedbackOffset);
              }).toList();

              final duplicatedImages = images.map((image) {
                return image.copy()
                  ..id = coreInfo.nextImageId++
                  ..dstRect = image.dstRect.shift(duplicationFeedbackOffset);
              }).toList();

              final duplicatedShapes =
                  EditableShapesController.cloneShapesWithFreshIds(
                    shapes,
                    offset: duplicationFeedbackOffset,
                    prefix: 'dup',
                  );
              for (final copy in duplicatedShapes) {
                page.editableShapesController.addShape(copy);
              }

              page.strokes.addAll(duplicatedStrokes);
              page.images.addAll(duplicatedImages);
              if (duplicatedShapes.isNotEmpty) {
                page.redrawStrokes();
              }

              select.selectResult = select.selectResult.copyWith(
                strokes: duplicatedStrokes,
                images: duplicatedImages,
                shapes: duplicatedShapes,
                path: select.selectResult.path.shift(duplicationFeedbackOffset),
              );

              history.recordChange(
                HistoricAdd(
                  strokes: duplicatedStrokes,
                  images: duplicatedImages,
                  shapes: duplicatedShapes.map((s) => s.clone()).toList(),
                  shapesPageIndex: duplicatedShapes.isNotEmpty
                      ? select.selectResult.pageIndex
                      : null,
                ),
              );
              autosaveAfterDelay();
            });
          },
          deleteSelection: () {
            final select = currentTool as Select;
            if (!select.doneSelecting) {
              return;
            }

            setState(() {
              final pageIndex = select.selectResult.pageIndex;
              final page = coreInfo.pages[pageIndex];
              final strokes = select.selectResult.strokes;
              final images = select.selectResult.images;
              final shapes = List<EditableShape>.from(select.selectResult.shapes);

              for (final stroke in strokes) {
                page.strokes.remove(stroke);
              }
              for (final image in images) {
                page.images.remove(image);
              }
              final removedShapes = <EditableShape>[];
              for (final shape in shapes) {
                if (page.editableShapesController.removeById(shape.id)) {
                  removedShapes.add(shape.clone());
                }
              }
              if (removedShapes.isNotEmpty) {
                page.redrawStrokes();
              }

              select.unselect();

              history.recordChange(
                HistoricDelete(
                  strokes: strokes,
                  images: images,
                  shapes: removedShapes,
                  shapesPageIndex: removedShapes.isNotEmpty ? pageIndex : null,
                ),
              );
              autosaveAfterDelay();
            });
          },
          isResizeMode: Select.currentSelect.isResizeMode,
          toggleResizeMode: () {
            setState(() {
              Select.currentSelect.isResizeMode =
                  !Select.currentSelect.isResizeMode;
            });
            final pIdx = Select.currentSelect.selectResult.pageIndex;
            if (pIdx >= 0 && pIdx < coreInfo.pages.length) {
              coreInfo.pages[pIdx].redrawStrokes();
            }
          },
          setColor: (color) {
            setState(() {
              updateColorBar(color);

              if (currentTool is Highlighter) {
                (currentTool as Highlighter).color = color.withAlpha(
                  Highlighter.alpha,
                );
              } else if (currentTool is Pen) {
                (currentTool as Pen).color = color;
              } else if (currentTool is RecolorPen) {
                (currentTool as RecolorPen).color = color;
              } else if (currentTool is Select) {
                // Changes color of selected strokes and editable shapes
                final select = currentTool as Select;
                if (select.doneSelecting &&
                    !select.selectResult.isEmpty) {
                  final strokes = select.selectResult.strokes;
                  final shapes = select.selectResult.shapes;

                  final colorChanges = <Stroke, Change<Color>>{};
                  for (final stroke in strokes) {
                    if (stroke.color == color) continue;
                    colorChanges[stroke] = Change(
                      previous: stroke.color,
                      current: color,
                    );
                    stroke.color = color;
                  }
                  final shapeColorChanges =
                      <EditableShape, Change<Color>>{};
                  for (final shape in shapes) {
                    if (shape.color == color) continue;
                    shapeColorChanges[shape] = Change(
                      previous: shape.color,
                      current: color,
                    );
                    shape.color = color;
                  }

                  if (colorChanges.isNotEmpty ||
                      shapeColorChanges.isNotEmpty) {
                    final pageIndex = select.selectResult.pageIndex;
                    history.recordChange(
                      HistoricColorChange(
                        pageIndex: pageIndex,
                        colorChanges: colorChanges,
                        shapeColorChanges: shapeColorChanges,
                      ),
                    );
                    if (pageIndex >= 0 &&
                        pageIndex < coreInfo.pages.length) {
                      final page = coreInfo.pages[pageIndex];
                      page.editableShapesController.repaint.notify();
                      page.redrawStrokes();
                    }
                    autosaveAfterDelay();
                  }
                }
              }
            });
          },
          quillFocus: quillFocus,
          textEditing: currentTool == Tool.textEditing,
          toggleTextEditing: () => setState(() {
            if (currentTool == Tool.textEditing) {
              currentTool = Pen.currentPen;
              _dismissTextEditing();
            } else {
              currentTool = Tool.textEditing;
              final page = coreInfo.pages[currentPageIndex];
              page.quill.controller.skipRequestKeyboard = false;
              page.quill.controller.ignoreFocusOnTextChange = false;
              page.quill.focusNode.canRequestFocus = !coreInfo.readOnly;
              quillFocus.value = page.quill..focusNode.requestFocus();
            }
          }),
          undo: undo,
          isUndoPossible: history.canUndo,
          redo: redo,
          isRedoPossible: history.canRedo,
          toggleFingerDrawing: () {
            stows.editorFingerDrawing.value = !stows.editorFingerDrawing.value;
            lastSeenPointerCount = 0;
          },
          pickPhoto: _pickPhotos,
          paste: paste,
          exportAsSba: exportAsSba,
          exportAsPdf: exportAsPdf,
          exportAsPng: exportAsPng,
          onToggleCollapse: () {
            setState(() {
              _toolbarCollapsed = !_toolbarCollapsed;
            });
          },
          onInsertTable: _showInsertTableDialog,
        ),
      ),
    );

    final Widget body;
    if (isToolbarVertical) {
      final editorToolbarAlignment = stows.editorToolbarAlignment.value;
      body = Row(
        textDirection: editorToolbarAlignment == .left ? .ltr : .rtl,
        children: [
          toolbar,
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: SafeArea(
                    left: editorToolbarAlignment != .left,
                    right: editorToolbarAlignment != .right,
                    child: canvas,
                  ),
                ),
                readonlyBanner,
              ],
            ),
          ),
        ],
      );
    } else {
      final editorToolbarAlignment = stows.editorToolbarAlignment.value;
      body = Stack(
        children: [
          Column(
            verticalDirection: editorToolbarAlignment == .up ? .up : .down,
            children: [
              Expanded(
                child: SafeArea(
                  top: editorToolbarAlignment != .up || _toolbarCollapsed,
                  bottom: editorToolbarAlignment != .down,
                  child: canvas,
                ),
              ),
              Collapsible(
                axis: .vertical,
                maintainState: true,
                collapsed: _toolbarCollapsed,
                child: toolbar,
              ),
              readonlyBanner,
            ],
          ),
          if (_toolbarCollapsed)
            PositionedDirectional(
              top: MediaQuery.paddingOf(context).top + 8,
              end: 12,
              child: Material(
                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.92),
                elevation: 3,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => setState(() => _toolbarCollapsed = false),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.keyboard_arrow_down, size: 20, color: colorScheme.onSurface),
                        const SizedBox(width: 4),
                        Text(
                          t.evoru.editor.showToolbarLabel,
                          style: TextStyle(fontSize: 12, color: colorScheme.onSurface),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    }

    return ValueListenableBuilder(
      valueListenable: savingState,
      builder: (context, savingState, child) {
        // Trigger save on exit, with bounded timeout & safe fallback so a failed
        // or hung save never traps the user on the editor screen.
        return PopScope(
          canPop: savingState == .saved || _allowForcedPop,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            unawaited(_handleExitWhileUnsaved());
          },
          child: child!,
        );
      },
      child: Scaffold(
        appBar: (DynamicMaterialApp.isFullscreen || widget.embeddedInWhiteboard)
            ? null
            : AppBar(
                toolbarHeight: kToolbarHeight,
                title: widget.customTitle != null
                    ? Text(widget.customTitle!)
                    : Form(
                        key: _filenameFormKey,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        child: TextFormField(
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                          ),
                          controller: filenameTextEditingController,
                          onChanged: renameFile,
                          autofocus: needsNaming,
                          validator: _validateFilenameTextField,
                        ),
                      ),
                leading: SaveIndicator(
                  savingState: savingState,
                  triggerSave: saveToFile,
                ),
                actions: [
                  IconButton(
                    icon: const AdaptiveIcon(
                      icon: Icons.insert_page_break,
                      cupertinoIcon: CupertinoIcons.add,
                    ),
                    tooltip: t.editor.menu.insertPage,
                    onPressed: insertPageAfterCurrent,
                  ),
                  IconButton(
                    icon: const AdaptiveIcon(
                      icon: Icons.grid_view,
                      cupertinoIcon: CupertinoIcons.rectangle_grid_2x2,
                    ),
                    tooltip: t.editor.pages,
                    onPressed: showPageManagerDialog,
                  ),
                  IconButton(
                    icon: const AdaptiveIcon(
                      icon: Icons.more_vert,
                      cupertinoIcon: CupertinoIcons.ellipsis_vertical,
                    ),
                    onPressed: showOptionsBottomSheet,
                  ),
                ],
              ),
        body: Stack(
          children: [
            body,
            if (DynamicMaterialApp.isFullscreen &&
                (!stows.editorToolbarShowInFullscreen.value ||
                    _toolbarCollapsed ||
                    !stows.toolbarShowFullscreen.value))
              PositionedDirectional(
                top: MediaQuery.paddingOf(context).top + 8,
                start: 12,
                child: Material(
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.92,
                  ),
                  elevation: 3,
                  borderRadius: BorderRadius.circular(20),
                  child: IconButton(
                    tooltip: t.editor.toolbar.fullscreen,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.fullscreen_exit, size: 20),
                    onPressed: () {
                      DynamicMaterialApp.setFullscreen(
                        false,
                        updateSystem: true,
                      );
                    },
                  ),
                ),
              ),
            if (_isLoadingNote)
              Positioned.fill(
                child: ColoredBox(
                  color: colorScheme.surface.withValues(alpha: 0.85),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 12),
                        Text(t.evoru.editor.loadingNote),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        floatingActionButton:
            (DynamicMaterialApp.isFullscreen &&
                !stows.editorToolbarShowInFullscreen.value)
            ? FloatingActionButton(
                shape: platform.isCupertino ? const CircleBorder() : null,
                onPressed: () {
                  DynamicMaterialApp.setFullscreen(false, updateSystem: true);
                },
                child: const Icon(Icons.fullscreen_exit),
              )
            : null,
      ),
    );
  }

  void snackBarNeedsToSaveBeforeExiting() {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(t.editor.needsToSaveBeforeExiting)));
  }

  Widget bottomSheet(BuildContext context) {
    final Brightness brightness = Theme.brightnessOf(context);
    final invert = stows.editorAutoInvert.value && brightness == .dark;
    final int currentPageIndex = this.currentPageIndex;

    return EditorBottomSheet(
      invert: invert,
      coreInfo: coreInfo,
      currentPageIndex: currentPageIndex,
      setBackgroundPattern: (pattern) => setState(() {
        if (coreInfo.readOnly) return;
        final previous = coreInfo.backgroundPattern;
        coreInfo.backgroundPattern = pattern;
        stows.lastBackgroundPattern.value = pattern;
        history.recordChange(
          HistoricBackgroundPatternChange(
            pageIndex: currentPageIndex,
            change: Change(previous: previous, current: pattern),
          ),
        );
        autosaveAfterDelay();
      }),
      setLineHeight: (lineHeight) => setState(() {
        if (coreInfo.readOnly) return;
        coreInfo.lineHeight = lineHeight;
        stows.lastLineHeight.value = lineHeight;
        _markNonHistoryChangeAndAutosave();
      }),
      setLineThickness: (lineThickness) => setState(() {
        if (coreInfo.readOnly) return;
        coreInfo.lineThickness = lineThickness;
        stows.lastLineThickness.value = lineThickness;
        _markNonHistoryChangeAndAutosave();
      }),
      removeBackgroundImage: () => setState(() {
        if (coreInfo.readOnly) return;

        final page = coreInfo.pages[currentPageIndex];
        if (page.backgroundImage == null) return;
        page.images.add(page.backgroundImage!);
        page.backgroundImage = null;

        _markNonHistoryChangeAndAutosave();
      }),
      redrawImage: () => setState(() {}),
      clearPage: () {
        clearPage(currentPageIndex);
      },
      clearAllPages: clearAllPages,
      redrawAndSave: () => setState(() {
        if (coreInfo.readOnly) return;
        _markNonHistoryChangeAndAutosave();
      }),
      pickPhotos: _pickPhotos,
      importPdf: importPdf,
      canRasterPdf: Editor.canRasterPdf,
      getIsWatchingServer: () => false,
      setIsWatchingServer: (_) {},
      exportAsPdf: () => unawaited(exportAsPdf(this.context)),
      exportAsPng: () => unawaited(exportAsPng(this.context)),
      exportAsSba: () => unawaited(exportAsSba(this.context)),
    );
  }

  Widget pageBuilder(BuildContext context, int pageIndex) {
    final page = coreInfo.pages[pageIndex];
    final currentStroke = Pen.currentStroke?.pageIndex == pageIndex
        ? Pen.currentStroke
        : null;
    return Canvas(
      path: coreInfo.filePath,
      page: page,
      pageIndex: pageIndex,
      textEditing: currentTool == Tool.textEditing,
      coreInfo: coreInfo,
      currentStroke: currentStroke,
      currentStrokeDetectedShape:
          currentTool is ShapePen && currentStroke != null
          ? ShapePen.detectedShape
          : null,
      currentSelection: () {
        if (currentTool is! Select) return null;
        final selectResult = (currentTool as Select).selectResult;
        if (selectResult.pageIndex != pageIndex) return null;
        return selectResult;
      }(),
      setAsBackground: (EditorImage image) {
        if (page.backgroundImage != null) {
          // restore previous background image as normal image
          page.images.add(page.backgroundImage!);
        }
        page.images.remove(image);
        page.backgroundImage = image;

        CanvasImage.activeListener
            .notifyListenersPlease(); // un-select active image

        autosaveAfterDelay();
        setState(() {});
      },
      currentTool: currentTool,
      currentScale: _transformationController.value.approxScale,
    );
  }

  Widget pageManager(BuildContext context) {
    return EditorPageManager(
      coreInfo: coreInfo,
      currentPageIndex: currentPageIndex,
      redrawAndSave: () => setState(() {
        if (coreInfo.readOnly) return;
        autosaveAfterDelay();
      }),
      insertPageAfter: insertPageAfter,
      duplicatePage: (int pageIndex) => setState(() {
        if (coreInfo.readOnly) return;
        final page = coreInfo.pages[pageIndex];
        final newPage = page.copyWith(
          strokes: page.strokes
              .map((stroke) => stroke.copy()..pageIndex += 1)
              .toList(),
          images: page.images
              .map((image) => image.copy()..pageIndex += 1)
              .toList(),
          quill: QuillStruct(
            controller: flutter_quill.QuillController(
              document: flutter_quill.Document.fromDelta(
                page.quill.controller.document.toDelta(),
              ),
              selection: const TextSelection.collapsed(offset: 0),
            ),
            focusNode: FocusNode(debugLabel: 'Quill Focus Node'),
          ),
          backgroundImage: page.backgroundImage?.copy()?..pageIndex += 1,
        );
        coreInfo.pages.insert(pageIndex + 1, newPage);
        for (var i = pageIndex + 1; i < coreInfo.pages.length; ++i) {
          coreInfo.pages[i].updatePageIndex(i);
        }
        listenToQuillChanges(newPage.quill, pageIndex + 1);
        history.recordChange(
          HistoricPageInsert(pageIndex: pageIndex + 1, page: newPage),
        );
        autosaveAfterDelay();
      }),
      clearPage: clearPage,
      deletePage: (int pageIndex) => setState(() {
        if (coreInfo.readOnly) return;
        final page = coreInfo.pages.removeAt(pageIndex);
        createPage(pageIndex - 1);
        for (var i = pageIndex; i < coreInfo.pages.length; ++i) {
          coreInfo.pages[i].updatePageIndex(i);
        }
        history.recordChange(
          HistoricPageDelete(pageIndex: pageIndex, page: page),
        );
        autosaveAfterDelay();
      }),
      transformationController: _transformationController,
    );
  }

  void insertPageAfter(int pageIndex) => setState(() {
    if (coreInfo.readOnly) return;
    final page = EditorPage();
    coreInfo.pages.insert(pageIndex + 1, page);
    for (var i = pageIndex + 1; i < coreInfo.pages.length; ++i) {
      coreInfo.pages[i].updatePageIndex(i);
    }
    listenToQuillChanges(page.quill, pageIndex + 1);
    history.recordChange(
      HistoricPageInsert(pageIndex: pageIndex + 1, page: page),
    );
    autosaveAfterDelay();
  });

  /// Returns true if any page has drawn ink, editable shapes, images, or text.
  bool get hasWhiteboardContent {
    for (final page in coreInfo.pages) {
      if (page.isNotEmpty || page.editableShapesController.shapes.isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  /// Saves a valid `.sbn2` copy of the current document into the user's library
  /// with automatic `(2)` / `(3)` collision resolution, never overwriting
  /// existing notebooks. Optionally clears the whiteboard afterwards.
  Future<String?> saveCopyAsNote(
    String sanitizedName, {
    bool clearAfterSave = false,
  }) async {
    if (!hasWhiteboardContent) return null;

    final rawTarget = '/$sanitizedName${Editor.extension}';
    final uniqueFilePath = await FileManager.suffixFilePathToMakeItUnique(
      rawTarget,
    );

    final Uint8List bson;
    final OrderedAssetCache assets;
    coreInfo.assetCache.allowRemovingAssets = false;
    try {
      (bson, assets) = coreInfo.saveToBinary(
        currentPageIndex: currentPageIndex,
      );
    } finally {
      coreInfo.assetCache.allowRemovingAssets = true;
    }

    await Future.wait([
      FileManager.writeFile(uniqueFilePath, bson, awaitWrite: true),
      for (int i = 0; i < assets.length; ++i)
        assets
            .getBytes(i)
            .then(
              (bytes) => FileManager.writeFile(
                '$uniqueFilePath.$i',
                bytes,
                awaitWrite: true,
              ),
            ),
    ]);

    // Best-effort preview thumbnail so it shows up crisply in Recents/Browse
    try {
      if (mounted && coreInfo.pages.isNotEmpty) {
        final page = coreInfo.pages.first;
        final previewHeight = page.previewHeight(
          lineHeight: coreInfo.lineHeight,
        );
        final thumbnailSize = Size(720, 720 * previewHeight / page.size.width);
        final thumbnail = await EditorExporter.screenshotPage(
          coreInfo: coreInfo,
          pageIndex: 0,
          rasterizeAllStrokes: true,
          targetSize: thumbnailSize,
          cropHeight: previewHeight,
          pixelRatio: 1,
        );
        final thumbnailPng = await thumbnail.toByteData(format: .png);
        thumbnail.dispose();
        if (thumbnailPng != null) {
          await FileManager.writeFile(
            '$uniqueFilePath.p',
            thumbnailPng.buffer.asUint8List(),
            awaitWrite: true,
          );
        }
      }
    } catch (_) {
      // Preview generation is non-critical; the .sbn2 note is already saved.
    }

    if (clearAfterSave && mounted) {
      setState(() {
        for (final page in coreInfo.pages) {
          page.strokes.clear();
          page.images.clear();
          page.editableShapesController.shapes.clear();
          page.editableShapesController.selectedShape = null;
          page.redrawStrokes();
        }
        removeExcessPages();
        savingState.value = .waitingToSave;
      });
      await saveToFile();
    }

    return uniqueFilePath.endsWith(Editor.extension)
        ? uniqueFilePath.substring(
            0,
            uniqueFilePath.length - Editor.extension.length,
          )
        : uniqueFilePath;
  }

  void clearPage(int pageIndex) {
    if (coreInfo.readOnly) return;
    final page = coreInfo.pages[pageIndex];
    setState(() {
      final removedStrokes = page.strokes.toList();
      final removedImages = page.images.toList();
      final removedShapes = [
        for (final s in page.editableShapesController.shapes) s.clone(),
      ];
      page.strokes.clear();
      page.images.clear();
      page.editableShapesController.shapes.clear();
      page.editableShapesController.deselect();
      page.redrawStrokes();
      removeExcessPages();
      history.recordChange(
        HistoricDelete(
          strokes: removedStrokes,
          images: removedImages,
          shapes: removedShapes,
          shapesPageIndex: removedShapes.isNotEmpty ? pageIndex : null,
        ),
      );
      autosaveAfterDelay();
    });
  }

  void clearAllPages() {
    if (coreInfo.readOnly) return;
    setState(() {
      final removedStrokes = <Stroke>[];
      final removedImages = <EditorImage>[];
      final removedShapesByPage = <int, List<EditableShape>>{};
      for (int i = 0; i < coreInfo.pages.length; i++) {
        final page = coreInfo.pages[i];
        removedStrokes.addAll(page.strokes);
        removedImages.addAll(page.images);
        if (page.editableShapesController.shapes.isNotEmpty) {
          removedShapesByPage[i] = [
            for (final s in page.editableShapesController.shapes) s.clone(),
          ];
          page.editableShapesController.shapes.clear();
          page.editableShapesController.deselect();
        }
        page.strokes.clear();
        page.images.clear();
        page.redrawStrokes();
      }
      removeExcessPages();
      if (removedStrokes.isNotEmpty || removedImages.isNotEmpty) {
        history.recordChange(
          HistoricDelete(strokes: removedStrokes, images: removedImages),
        );
      }
      for (final entry in removedShapesByPage.entries) {
        history.recordChange(
          HistoricShapeDelete(pageIndex: entry.key, shapes: entry.value),
        );
      }
    });
    autosaveAfterDelay();
  }

  /// Clears the A4 whiteboard: strokes, editable shapes, images
  /// (including background images) and Quill text on every page,
  /// recorded as one [HistoricClearBoard] so a single Undo restores
  /// everything.
  ///
  /// Whiteboard-only: this is a no-op for notebooks. Both the embedded
  /// flag and the reserved whiteboard path must match, so no notebook
  /// can ever be cleared through here even if called by mistake.
  void clearWhiteboardA4() {
    if (coreInfo.readOnly) return;
    if (!widget.embeddedInWhiteboard ||
        coreInfo.filePath != Whiteboard.filePath) {
      return;
    }
    if (!hasWhiteboardContent) return;

    final removedStrokes = <Stroke>[];
    final removedImages = <EditorImage>[];
    final shapesByPage = <int, List<EditableShape>>{};
    final backgroundImagesByPage = <int, EditorImage>{};
    final quillDeltasByPage = <int, List<dynamic>>{};
    for (int i = 0; i < coreInfo.pages.length; i++) {
      final page = coreInfo.pages[i];
      removedStrokes.addAll(page.strokes);
      removedImages.addAll(page.images);
      if (page.editableShapesController.shapes.isNotEmpty) {
        shapesByPage[i] = page.editableShapesController.shapes.toList();
      }
      if (page.backgroundImage != null) {
        backgroundImagesByPage[i] = page.backgroundImage!;
      }
      if (!page.quill.controller.document.isEmpty()) {
        quillDeltasByPage[i] =
            page.quill.controller.document.toDelta().toJson();
      }
    }

    final historic = HistoricClearBoard(
      strokes: removedStrokes,
      images: removedImages,
      shapesByPage: shapesByPage,
      backgroundImagesByPage: backgroundImagesByPage,
      quillDeltasByPage: quillDeltasByPage,
    );
    setState(() {
      _applyClearBoard(historic, restore: false);
      history.recordChange(historic);
    });
    autosaveAfterDelay();
  }

  /// Applies a [HistoricClearBoard]: with [restore] false it removes
  /// everything the historic captured; with true it puts it all back.
  /// Repaints every affected page; the caller handles setState/autosave
  /// (undo/redo already do, [clearWhiteboardA4] wraps this in setState).
  void _applyClearBoard(HistoricClearBoard historic, {required bool restore}) {
    Select.currentSelect.unselect();

    // Wholesale Quill document swaps must not add their own history
    // entries. Change events are delivered asynchronously, so the
    // flag is only lifted in a microtask queued after them.
    _suppressQuillHistory = true;
    scheduleMicrotask(() => _suppressQuillHistory = false);

    if (restore) {
      for (final stroke in historic.strokes) {
        createPage(stroke.pageIndex);
        coreInfo.pages[stroke.pageIndex].insertStroke(stroke);
      }
      for (final image in historic.images) {
        createPage(image.pageIndex);
        coreInfo.pages[image.pageIndex].images.add(image);
        image.newImage = true;
      }
      for (final entry in historic.shapesByPage.entries) {
        createPage(entry.key);
        final page = coreInfo.pages[entry.key];
        for (final shape in entry.value) {
          page.editableShapesController.addShape(shape.clone());
        }
      }
      for (final entry in historic.backgroundImagesByPage.entries) {
        createPage(entry.key);
        coreInfo.pages[entry.key].backgroundImage = entry.value;
        entry.value.newImage = true;
      }
      for (final entry in historic.quillDeltasByPage.entries) {
        createPage(entry.key);
        final controller = coreInfo.pages[entry.key].quill.controller;
        controller.document = flutter_quill.Document.fromJson(entry.value);
        controller.updateSelection(
          const TextSelection.collapsed(offset: 0),
          flutter_quill.ChangeSource.local,
        );
      }
    } else {
      for (final page in coreInfo.pages) {
        page.strokes.clear();
        page.laserStrokes.clear();
        page.images.clear();
        page.backgroundImage = null;
        page.editableShapesController.shapes.clear();
        page.editableShapesController.selectedShape = null;
        page.editableShapesController.activeHandleIndex = null;
        if (!page.quill.controller.document.isEmpty()) {
          final controller = page.quill.controller;
          controller.document = flutter_quill.Document();
          controller.updateSelection(
            const TextSelection.collapsed(offset: 0),
            flutter_quill.ChangeSource.local,
          );
        }
      }
      removeExcessPages();
    }

    for (final page in coreInfo.pages) {
      page.redrawStrokes();
      page.editableShapesController.repaint.notify();
    }
  }

  Future<void> showVersionTooNewDialog() async {
    final disableReadOnly =
        await showDialog(
          context: context,
          builder: (context) => AdaptiveAlertDialog(
            title: Text(t.editor.versionTooNew.title),
            content: Text(t.editor.versionTooNew.subtitle),
            actions: [
              CupertinoDialogAction(
                child: Text(t.common.cancel),
                onPressed: () => Navigator.pop(context, false),
              ),
              CupertinoDialogAction(
                child: Text(t.editor.versionTooNew.allowEditing),
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        ) ??
        false;

    if (!mounted) return;
    if (!disableReadOnly) return;

    if (coreInfo.readOnlyReason == .versionTooNew) {
      coreInfo.readOnlyReason = null;
      if (mounted) setState(() {});
    }
  }

  late int _lastCurrentPageIndex = coreInfo.initialPageIndex ?? 0;

  /// The index of the page that is currently centered on screen.
  int get currentPageIndex {
    if (_disposed || !mounted) return _lastCurrentPageIndex;

    final screenWidth = MediaQuery.sizeOf(context).width;
    final transformation = _transformationController.value;
    final scale = transformation.approxScale;
    final translation = transformation.getTranslation();
    final gestureDetector = _canvasGestureDetectorKey.currentState;
    final double centerY;
    if (gestureDetector != null &&
        gestureDetector.containerBounds.hasBoundedHeight &&
        scale.isFinite &&
        scale > 0) {
      final middle = gestureDetector.containerBounds.maxHeight / 2;
      centerY = (middle - translation.y) / scale;
    } else {
      centerY = -scrollY;
    }

    return _lastCurrentPageIndex = getPageIndexFromScrollPosition(
      scrollY: centerY,
      screenWidth: screenWidth,
      pages: coreInfo.pages,
    );
  }

  @visibleForTesting
  static int getPageIndexFromScrollPosition({
    required double scrollY,
    required double screenWidth,
    required List<EditorPage> pages,
  }) {
    if (pages.isEmpty) return 0;
    for (int pageIndex = 0; pageIndex < pages.length; pageIndex++) {
      final bottomOfPage = CanvasGestureDetector.getTopOfPage(
        pageIndex: pageIndex + 1, // top of next page
        pages: pages,
        screenWidth: screenWidth,
      );

      if (scrollY < bottomOfPage) {
        return pageIndex;
      }
    }
    // below the last page
    return pages.length - 1;
  }

  @override
  void dispose() {
    _disposed = true;
    if (stows.rememberLastPage.value &&
        !_isLoadingNote &&
        coreInfo.filePath.isNotEmpty &&
        coreInfo.filePath != Whiteboard.filePath) {
      NotePositionService.instance.savePosition(
        coreInfo.filePath,
        pageIndex: _lastCurrentPageIndex,
        scrollY: scrollY,
        immediate: true,
      );
    }
    WidgetsBinding.instance.removeObserver(this);
    _transformationController.removeListener(_onViewportTransformChanged);
    unawaited(_cleanUpAsync());

    DynamicMaterialApp.removeFullscreenListener(_setState);

    _delayedSaveTimer?.cancel();
    _drivePeriodicBackupTimer?.cancel();
    _lastSeenPointerCountTimer?.cancel();
    _cancelHoldToSnap();

    _removeKeybindings();
    stows.evoruLenovoStylusButtonEnabled.removeListener(
      _syncLenovoStylusButtonListener,
    );
    final stylusController = _lenovoStylusController;
    if (stylusController != null) {
      unawaited(
        StylusButtonService.instance.detach(stylusController.handleKeyEvent),
      );
      stylusController.dispose();
    }
    _lenovoStylusController = null;

    // manually save pen properties since the listeners don't fire if a property is changed
    stows.lastFountainPenOptions.notifyListeners();
    stows.lastBallpointPenOptions.notifyListeners();
    stows.lastHighlighterOptions.notifyListeners();
    stows.lastPencilOptions.notifyListeners();
    stows.lastShapePenOptions.notifyListeners();

    super.dispose();
  }

  Future<void> _cleanUpAsync() async {
    try {
      // Wait for any in-flight save before running the final rename/save and
      // disposing coreInfo so we never dispose pages mid-serialization.
      final pendingSave = _activeSaveFuture;
      if (pendingSave != null) {
        await pendingSave
            .timeout(const Duration(seconds: 6))
            .catchError((_) {});
      }
      if (_renameTimer?.isActive ?? false) {
        _renameTimer!.cancel();
        await _renameFileNow()
            .timeout(const Duration(seconds: 4))
            .catchError((_) {});
      }
      await saveToFile()
          .timeout(const Duration(seconds: 6))
          .catchError((_) {});
      if (!coreInfo.readOnly && coreInfo.filePath.isNotEmpty) {
        unawaited(
          DriveBackupService.instance.backupSingleNote(coreInfo.filePath),
        );
      }
    } finally {
      _disposed = true;
      filenameTextEditingController.dispose();
      savingState.dispose();
      quillFocus.dispose();
      _transformationController.dispose();
      for (final page in coreInfo.pages) {
        page.releaseDerivedCaches();
      }
      PaintingBinding.instance.imageCache.clear();
      coreInfo.dispose();
    }
  }
}
