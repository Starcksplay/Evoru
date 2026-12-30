import 'dart:async';
import 'dart:io';

import 'package:collapsible/collapsible.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';
import 'package:saber/components/theming/dynamic_material_app.dart';
import 'package:saber/components/toolbar/toolbar.dart';
import 'package:saber/components/whiteboard/infinite_whiteboard_model.dart';
import 'package:saber/components/whiteboard/infinite_whiteboard_painter.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/stylus_button_service.dart';
import 'package:saber/data/tools/_tool.dart';
import 'package:saber/data/tools/eraser.dart';
import 'package:saber/data/tools/highlighter.dart';
import 'package:saber/data/tools/pen.dart';
import 'package:saber/data/tools/pencil.dart';
import 'package:saber/data/tools/recolor_pen.dart';
import 'package:saber/data/tools/select.dart';
import 'package:saber/data/tools/shape_pen.dart';
import 'package:saber/i18n/strings.g.dart';

class _CanvasRepaintNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// Low-RAM infinite canvas whiteboard with two `RepaintBoundary` layers
/// (cached `1024x1024` spatial-grid dry layer + lightweight live layer),
/// adaptive ink (Mode B), op-based Undo/Redo, and isolate JSON autosave.
class InfiniteWhiteboard extends StatefulWidget {
  const InfiniteWhiteboard({
    super.key,
    required this.zoomNotifier,
  });

  final ValueNotifier<double> zoomNotifier;

  @override
  State<InfiniteWhiteboard> createState() => InfiniteWhiteboardState();
}

class InfiniteWhiteboardState extends State<InfiniteWhiteboard> {
  static final _log = Logger('InfiniteWhiteboard');
  static const Duration autosaveDebounce = Duration(milliseconds: 2000);

  final List<Stroke> _strokes = [];
  final InfiniteSpatialGrid _spatialGrid = InfiniteSpatialGrid();
  final InfiniteCellPictureCache _pictureCache = InfiniteCellPictureCache();
  final EditableShapesController _shapesController = EditableShapesController();
  final EditorPage _virtualPage = EditorPage(
    size: InfiniteWhiteboardDocument.virtualPage.size,
  );
  final WhiteboardHistory _history = WhiteboardHistory(maxHistory: 60);

  InfiniteCamera _camera = const InfiniteCamera();
  bool _hasInitializedViewport = false;
  Size _lastViewportSize = Size.zero;
  Offset? _pendingWorldCenter;
  double? _pendingCameraScale;

  Tool _currentTool = Pen.currentPen;
  Tool _lastNonEraserTool = Pen.currentPen;
  Stroke? _currentStroke;
  final _CanvasRepaintNotifier _dryRepaint = _CanvasRepaintNotifier();
  final _CanvasRepaintNotifier _liveRepaint = _CanvasRepaintNotifier();
  final ValueNotifier<QuillStruct?> _dummyQuillFocus = ValueNotifier(null);

  // Multi-touch pinch zoom / pan state
  final Map<int, Offset> _activePointers = {};
  final Map<int, PointerDeviceKind> _pointerKinds = {};
  bool _isTwoFingerGesture = false;
  Offset? _lastTwoFingerFocal;
  double? _lastTwoFingerSpan;

  // Single-pointer interaction state
  int? _activeDrawPointer;
  bool _isPanningWithFinger = false;
  Offset? _lastPanPos;
  bool _isMovingSelection = false;
  Offset? _lastSelectionDragWorld;
  Offset _selectionMoveTotalDelta = Offset.zero;
  bool _editingEditableShape = false;
  String? _editingShapeId;
  Map<String, dynamic>? _editingShapeBeforeJson;
  Offset? _lastEraserWorld;
  Offset? _lastRecolorWorld;
  Offset? _eraserCursorWorld;
  Offset? _lastCapturedWorldPos;
  bool _modifiedDuringGesture = false;
  bool _isDrawingStroke = false;

  // Grouped eraser undo accumulators for a single drag
  final List<Stroke> _gestureErasedStrokes = [];
  final List<EditableShape> _gestureErasedShapes = [];

  // Finger Tap+Drag temporary lasso state
  DateTime? _lastFingerTapUpTime;
  Offset? _lastFingerTapUpPos;
  DateTime? _fingerDownTime;
  Offset? _fingerDownPos;
  Tool? _toolBeforeFingerLasso;
  bool _isTempFingerLassoActive = false;

  // Hold-to-Snap state
  Timer? _holdToSnapTimer;
  Offset? _holdAnchorWorld;
  int _nextShapeId = 0;

  // Lenovo Stylus Bluetooth button (600–604)
  LenovoStylusButtonController? _lenovoStylusController;

  // Isolated debounced autosave
  Timer? _autosaveTimer;
  bool _dirty = false;
  bool _isLoaded = false;
  bool _saveInFlight = false;
  bool _saveRequestedWhileInFlight = false;
  bool _toolbarCollapsed = false;

  @visibleForTesting
  bool get isLoaded => _isLoaded;
  @visibleForTesting
  bool get isDirty => _dirty;
  @visibleForTesting
  bool get isToolbarCollapsed => _toolbarCollapsed;
  @visibleForTesting
  InfiniteCamera get camera => _camera;
  @visibleForTesting
  List<Stroke> get strokes => _strokes;
  @visibleForTesting
  InfiniteSpatialGrid get spatialGrid => _spatialGrid;
  @visibleForTesting
  InfiniteCellPictureCache get pictureCache => _pictureCache;
  @visibleForTesting
  WhiteboardHistory get history => _history;
  @visibleForTesting
  Offset? get eraserCursorWorld => _eraserCursorWorld;
  @visibleForTesting
  double get eraserWorldRadius => _currentEraserWorldRadius();

  @override
  void initState() {
    super.initState();
    DynamicMaterialApp.addFullscreenListener(_onFullscreenChanged);
    _initLenovoStylus();
    _loadFromDisk();
  }

  void _onFullscreenChanged() {
    if (mounted) setState(() {});
  }

  void _initLenovoStylus() {
    _lenovoStylusController = LenovoStylusButtonController(
      getCurrentTool: () => _currentTool,
      setCurrentTool: (tool) {
        if (!mounted) return;
        setState(() {
          if (tool is! Eraser) _lastNonEraserTool = tool;
          _currentTool = tool;
        });
      },
      isActivelyDrawing: () => _isDrawingStroke,
      onBeforeActivateTempEraser: () {
        _cancelHoldToSnap();
        _currentStroke = null;
        Pen.currentStroke = null;
        _repaintLive();
      },
    );
    StylusButtonService.instance.attach((event) {
      if (!stows.evoruLenovoStylusButtonEnabled.value) return;
      _lenovoStylusController?.handleKeyEvent(event);
    });
  }

  Future<File> _getStorageFile() async {
    final docsDir = await FileManager.getDocumentsDirectory();
    return File(p.join(docsDir, InfiniteWhiteboardDocument.fileName));
  }

  Future<void> _loadFromDisk() async {
    try {
      final file = await _getStorageFile();
      if (await file.exists()) {
        final raw = await file.readAsString();
        final decodedMap = await InfiniteWhiteboardDocument.decodeInIsolate(raw);
        if (!mounted) return;
        if (decodedMap != null) {
          final doc = InfiniteWhiteboardDocument.fromJson(decodedMap);
          setState(() {
            _strokes
              ..clear()
              ..addAll(doc.strokes);
            _spatialGrid.rebuild(_strokes);
            _pictureCache.invalidateAll();
            _shapesController.loadFromJson(
              [for (final s in doc.shapes) s.toJson()],
            );
            if (doc.cameraWorldCenter != null) {
              if (!_lastViewportSize.isEmpty) {
                _camera = InfiniteCamera.fromWorldCenter(
                  worldCenter: doc.cameraWorldCenter!,
                  scale: doc.camera.scale,
                  viewportSize: _lastViewportSize,
                );
                _hasInitializedViewport = true;
              } else {
                _pendingWorldCenter = doc.cameraWorldCenter;
                _pendingCameraScale = doc.camera.scale;
                _camera = InfiniteCamera(scale: doc.camera.scale);
              }
            } else {
              _camera = doc.camera;
              _hasInitializedViewport =
                  doc.camera.offset != Offset.zero || doc.camera.scale != 1.0;
            }
            _pictureCache.maybeInvalidateOnZoomEnd(_camera.scale);
            widget.zoomNotifier.value = _camera.scale;
            _isLoaded = true;
          });
          _repaintAll();
          return;
        }
      }
    } catch (e, st) {
      _log.warning('Failed to load infinite whiteboard: $e', e, st);
    }
    if (mounted) {
      setState(() => _isLoaded = true);
    }
  }

  void _scheduleAutosave() {
    _dirty = true;
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(autosaveDebounce, () {
      flushSave();
    });
  }

  Future<void> flushSave() async {
    _autosaveTimer?.cancel();
    if (!_isLoaded || !_dirty) return;
    if (_saveInFlight) {
      _saveRequestedWhileInFlight = true;
      return;
    }
    _saveInFlight = true;
    _dirty = false;
    try {
      // Snapshot plain Dart JSON synchronously before any await
      final worldCenter = _lastViewportSize.isEmpty
          ? (_pendingWorldCenter ?? Offset.zero)
          : _camera.visibleWorldCenter(_lastViewportSize);
      final doc = InfiniteWhiteboardDocument(
        strokes: List<Stroke>.from(_strokes),
        shapes: List<EditableShape>.from(_shapesController.shapes),
        camera: _camera,
        cameraWorldCenter: worldCenter,
      );
      final plainJson = doc.toJson();
      final file = await _getStorageFile();
      final encoded = await InfiniteWhiteboardDocument.encodeInIsolate(
        plainJson,
      );
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(encoded, flush: true);
      await tmp.rename(file.path);
    } catch (e, st) {
      _dirty = true;
      _log.warning('Failed to save infinite whiteboard: $e', e, st);
    } finally {
      _saveInFlight = false;
      if (_saveRequestedWhileInFlight) {
        _saveRequestedWhileInFlight = false;
        if (_dirty && _isLoaded) {
          unawaited(flushSave());
        }
      }
    }
  }

  void resetView() {
    if (_lastViewportSize.isEmpty) return;
    final bounds = InfiniteWhiteboardCulling.computeContentBounds(
      _strokes,
      _shapesController.shapes,
    );
    final lockedScale = stows.lastZoomLock.value ? _camera.scale : null;
    _camera = InfiniteCamera.fitBoundsOrCenter(
      bounds,
      _lastViewportSize,
      lockedScale: lockedScale,
    );
    widget.zoomNotifier.value = _camera.scale;
    _pictureCache.maybeInvalidateOnZoomEnd(_camera.scale);
    _repaintAll();
    _scheduleAutosave();
  }

  Future<void> clearBoard() async {
    if (_strokes.isEmpty && _shapesController.shapes.isEmpty) return;
    _history.record(
      ClearBoardOp(
        strokes: List<Stroke>.from(_strokes),
        shapes: List<EditableShape>.from(_shapesController.shapes),
      ),
    );
    setState(() {
      _strokes.clear();
      _spatialGrid.clear();
      _pictureCache.invalidateAll();
      _shapesController.shapes.clear();
      _shapesController.selectedShape = null;
      if (_currentTool is Select) {
        (_currentTool as Select).unselect();
      }
    });
    _repaintAll();
    _dirty = true;
    await flushSave();
  }

  void _repaintDry() => _dryRepaint.notify();
  void _repaintLive() => _liveRepaint.notify();
  void _repaintAll() {
    _dryRepaint.notify();
    _liveRepaint.notify();
  }

  void _undo() {
    if (!_history.canUndo) return;
    final dirtyCells = _history.undo(_strokes, _spatialGrid, _shapesController);
    _pictureCache.invalidateCells(dirtyCells);
    if (_currentTool is Select) {
      (_currentTool as Select).unselect();
    }
    setState(() {});
    _repaintAll();
    _scheduleAutosave();
  }

  void _redo() {
    if (!_history.canRedo) return;
    final dirtyCells = _history.redo(_strokes, _spatialGrid, _shapesController);
    _pictureCache.invalidateCells(dirtyCells);
    if (_currentTool is Select) {
      (_currentTool as Select).unselect();
    }
    setState(() {});
    _repaintAll();
    _scheduleAutosave();
  }

  void _cancelHoldToSnap() {
    _holdToSnapTimer?.cancel();
    _holdToSnapTimer = null;
    _holdAnchorWorld = null;
  }

  void _updateHoldToSnap(Offset worldPos) {
    if (!stows.evoruShapeAssistantEnabled.value ||
        _editingEditableShape ||
        _currentTool is! Pen ||
        _currentTool is Highlighter ||
        _currentTool is ShapePen ||
        _currentStroke == null) {
      _cancelHoldToSnap();
      return;
    }
    if (_holdAnchorWorld == null ||
        (worldPos - _holdAnchorWorld!).distance >= 9.0 / _camera.scale) {
      _holdAnchorWorld = worldPos;
      _holdToSnapTimer?.cancel();
      _holdToSnapTimer = Timer(
        const Duration(milliseconds: 520),
        _triggerHoldToSnap,
      );
    }
  }

  void _triggerHoldToSnap() {
    final stroke = _currentStroke;
    if (stroke == null || stroke.points.length < 2) return;
    final detected = ShapeRecognizer.recognize(stroke.rawCenterPoints);
    if (detected == null) return;

    final shape = _buildEditableShapeFromDetected(detected, stroke);
    _shapesController.snapNewShapeToNeighbors(shape);
    _shapesController.addShape(shape);
    _shapesController.selectedShape = shape;
    _history.record(AddShapeOp(shape));
    _currentStroke = null;
    Pen.currentStroke = null;
    _isDrawingStroke = false;
    HapticFeedback.selectionClick();
    setState(() {});
    _repaintAll();
    _scheduleAutosave();
  }

  EditableShape _buildEditableShapeFromDetected(
    DetectedShape detected,
    Stroke stroke,
  ) {
    final id =
        'inf_shape_${DateTime.now().microsecondsSinceEpoch}_${++_nextShapeId}';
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
      DetectedArrow(:final start, :final end) => EditableLine(
        id: id,
        start: start,
        end: end,
        color: stroke.color,
        strokeWidth: stroke.options.size,
        squareCaps: squareCaps,
        isArrow: true,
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
    };
  }

  bool _isStylus(PointerDeviceKind? kind) =>
      kind == PointerDeviceKind.stylus ||
      kind == PointerDeviceKind.invertedStylus;

  bool get _isStylusActivelyDrawing =>
      _activeDrawPointer != null &&
      _isStylus(_pointerKinds[_activeDrawPointer!]);

  void _onPointerDown(PointerDownEvent event) {
    // Palm rejection: ignore touch pointers while a stylus pointer is drawing
    if (event.kind == PointerDeviceKind.touch && _isStylusActivelyDrawing) {
      return;
    }

    // Stylus wins over active finger pan / two-finger gesture
    if (_isStylus(event.kind) && (_isPanningWithFinger || _isTwoFingerGesture)) {
      _isPanningWithFinger = false;
      _lastPanPos = null;
      _isTwoFingerGesture = false;
      _lastTwoFingerFocal = null;
      _lastTwoFingerSpan = null;
      _activePointers.removeWhere(
        (id, _) => _pointerKinds[id] == PointerDeviceKind.touch,
      );
      _pointerKinds.removeWhere((_, kind) => kind == PointerDeviceKind.touch);
      _activeDrawPointer = null;
    }

    _activePointers[event.pointer] = event.localPosition;
    _pointerKinds[event.pointer] = event.kind;

    // 2+ touch pointers -> pinch zoom & pan (never draw)
    final touchCount = _pointerKinds.values
        .where((k) => k == PointerDeviceKind.touch)
        .length;
    if (touchCount >= 2 ||
        (_activePointers.length >= 2 && !_isStylus(event.kind))) {
      _cancelActiveSinglePointerStroke();
      _isTwoFingerGesture = true;
      _updateTwoFingerBaseline();
      return;
    }

    if (_isTwoFingerGesture) return;

    final isTouch = event.kind == PointerDeviceKind.touch;
    final fingerDrawing = stows.editorFingerDrawing.value;
    final worldPos = _camera.screenToWorld(event.localPosition);

    // 1-finger in stylus-only mode: check Tap+Drag Lasso or Pan
    if (isTouch && !fingerDrawing) {
      _activeDrawPointer = event.pointer;
      final now = DateTime.now();
      final isQuickSecondTap =
          stows.evoruFingerTapDragLassoEnabled.value &&
          _lastFingerTapUpTime != null &&
          _lastFingerTapUpPos != null &&
          now.difference(_lastFingerTapUpTime!) <=
              const Duration(milliseconds: 340) &&
          (event.localPosition - _lastFingerTapUpPos!).distance <= 48.0;

      if (isQuickSecondTap) {
        _lastFingerTapUpTime = null;
        _toolBeforeFingerLasso = _currentTool;
        _isTempFingerLassoActive = true;
        _currentTool = Select.currentSelect;
        _startToolPointerDown(worldPos, event.pressure, event.kind);
        setState(() {});
        return;
      }

      _fingerDownTime = now;
      _fingerDownPos = event.localPosition;
      _isPanningWithFinger = true;
      _lastPanPos = event.localPosition;
      return;
    }

    // Stylus, mouse, or finger with finger-drawing enabled
    _activeDrawPointer = event.pointer;
    if (event.kind == PointerDeviceKind.invertedStylus &&
        _currentTool is! Eraser) {
      _lastNonEraserTool = _currentTool;
      _currentTool = Eraser();
    }
    _startToolPointerDown(
      worldPos,
      _isStylus(event.kind) ? event.pressure : null,
      event.kind,
    );
  }

  void _startToolPointerDown(
    Offset worldPos,
    double? pressure,
    PointerDeviceKind kind,
  ) {
    _modifiedDuringGesture = false;

    // 1. Check editable shape handles/body first when not erasing/recoloring/selecting
    if (_currentTool is! Eraser &&
        _currentTool is! RecolorPen &&
        _currentTool is! Select) {
      final hit = _shapesController.onPointerDown(worldPos, _camera.scale, kind);
      if (hit) {
        final sel = _shapesController.selectedShape;
        _editingEditableShape = true;
        _editingShapeId = sel?.id;
        _editingShapeBeforeJson = sel?.toJson();
        _repaintAll();
        return;
      } else if (_shapesController.selectedShape != null) {
        _shapesController.selectedShape = null;
        _repaintLive();
      }
    }

    // 2. Select (lasso)
    if (_currentTool is Select) {
      final select = _currentTool as Select;
      if (select.doneSelecting && select.selectResult.path.contains(worldPos)) {
        _isMovingSelection = true;
        _lastSelectionDragWorld = worldPos;
        _selectionMoveTotalDelta = Offset.zero;
        return;
      }
      select.onDragStart(worldPos, 0);
      _isDrawingStroke = true;
      _repaintLive();
      return;
    }

    // 3. Eraser
    if (_currentTool is Eraser) {
      _isDrawingStroke = true;
      _lastEraserWorld = worldPos;
      _gestureErasedStrokes.clear();
      _gestureErasedShapes.clear();
      _applyEraserAt(worldPos, worldPos);
      return;
    }

    // 4. RecolorPen
    if (_currentTool is RecolorPen) {
      _isDrawingStroke = true;
      _lastRecolorWorld = worldPos;
      _applyRecolorAt(worldPos, worldPos);
      return;
    }

    // 5. Pen / Highlighter / Pencil / ShapePen (Adaptive Ink Mode B)
    if (_currentTool is Pen) {
      final pen = _currentTool as Pen;
      _isDrawingStroke = true;
      _lastCapturedWorldPos = worldPos;
      if (pen is ShapePen) {
        _virtualPage.strokes
          ..clear()
          ..addAll(_strokes);
      }
      pen.onDragStart(worldPos, _virtualPage, 0, pressure);
      final stroke = Pen.currentStroke;
      if (stroke != null) {
        final worldSize = InfiniteAdaptiveInk.resolveWorldStrokeSize(
          chosenSize: pen.options.size,
          zoom: _camera.scale,
          screenConstantInk: stows.evoruWhiteboardScreenConstantInk.value,
        );
        stroke.options.size = worldSize;
        stroke.markPolygonNeedsUpdating();
      }
      _currentStroke = stroke;
      _updateHoldToSnap(worldPos);
      _repaintLive();
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_activePointers.containsKey(event.pointer)) return;
    _activePointers[event.pointer] = event.localPosition;

    if (_isTwoFingerGesture && _activePointers.length >= 2) {
      _handleTwoFingerMove();
      return;
    }

    if (event.pointer != _activeDrawPointer) return;

    if (_isPanningWithFinger) {
      final prev = _lastPanPos ?? event.localPosition;
      final delta = event.localPosition - prev;
      _lastPanPos = event.localPosition;
      _camera = _camera.panBy(delta);
      _repaintAll();
      return;
    }

    final worldPos = _camera.screenToWorld(event.localPosition);

    if (_editingEditableShape) {
      _shapesController.onPointerMove(worldPos, _camera.scale);
      _modifiedDuringGesture = true;
      _repaintAll();
      return;
    }

    if (_isMovingSelection && _currentTool is Select) {
      final select = _currentTool as Select;
      final delta = worldPos - (_lastSelectionDragWorld ?? worldPos);
      _lastSelectionDragWorld = worldPos;
      _selectionMoveTotalDelta += delta;
      for (final s in select.selectResult.strokes) {
        final dirty = _spatialGrid.updateStroke(s);
        s.shift(delta);
        dirty.addAll(_spatialGrid.updateStroke(s));
        _pictureCache.invalidateCells(dirty);
      }
      for (final sh in select.selectResult.shapes) {
        sh.translate(delta);
      }
      select.selectResult = select.selectResult.copyWith(
        path: select.selectResult.path.shift(delta),
      );
      _modifiedDuringGesture = true;
      _repaintAll();
      return;
    }

    if (_currentTool is Select) {
      (_currentTool as Select).onDragUpdate(worldPos);
      _repaintLive();
      return;
    }

    if (_currentTool is Eraser) {
      final from = _lastEraserWorld ?? worldPos;
      _lastEraserWorld = worldPos;
      _applyEraserAt(from, worldPos);
      return;
    }

    if (_currentTool is RecolorPen) {
      final from = _lastRecolorWorld ?? worldPos;
      _lastRecolorWorld = worldPos;
      _applyRecolorAt(from, worldPos);
      return;
    }

    if (_currentTool is Pen && _currentStroke != null) {
      final minDist = InfiniteAdaptiveInk.minCaptureDistanceWorld(_camera.scale);
      if (_lastCapturedWorldPos != null &&
          (worldPos - _lastCapturedWorldPos!).distance < minDist) {
        return;
      }
      _lastCapturedWorldPos = worldPos;
      final pen = _currentTool as Pen;
      pen.onDragUpdate(
        worldPos,
        _isStylus(event.kind) ? event.pressure : null,
      );
      _currentStroke = Pen.currentStroke;
      _updateHoldToSnap(worldPos);
      // Zero dry-layer repaint while writing!
      _repaintLive();
    }
  }

  void _onPointerUpOrCancel(PointerEvent event) {
    if (!_activePointers.containsKey(event.pointer) &&
        event.pointer != _activeDrawPointer) {
      return;
    }
    _activePointers.remove(event.pointer);
    _pointerKinds.remove(event.pointer);

    if (_isTwoFingerGesture) {
      if (_activePointers.length < 2) {
        _isTwoFingerGesture = false;
        _lastTwoFingerFocal = null;
        _lastTwoFingerSpan = null;
        if (_pictureCache.maybeInvalidateOnZoomEnd(_camera.scale)) {
          _repaintDry();
        }
        _scheduleAutosave();
      } else {
        _updateTwoFingerBaseline();
      }
      return;
    }

    if (event.pointer != _activeDrawPointer) return;
    _activeDrawPointer = null;
    _lastCapturedWorldPos = null;
    _cancelHoldToSnap();

    if (_isPanningWithFinger) {
      _isPanningWithFinger = false;
      _lastPanPos = null;
      // Record short tap for 1-finger Tap+Drag Lasso
      if (_fingerDownTime != null && _fingerDownPos != null) {
        final dur = DateTime.now().difference(_fingerDownTime!);
        final dist = (event.localPosition - _fingerDownPos!).distance;
        if (dur <= const Duration(milliseconds: 260) && dist <= 18.0) {
          _lastFingerTapUpTime = DateTime.now();
          _lastFingerTapUpPos = event.localPosition;
        }
      }
      _scheduleAutosave();
      return;
    }

    _isDrawingStroke = false;

    if (_editingEditableShape) {
      _shapesController.onPointerUp();
      _editingEditableShape = false;
      final shapeId = _editingShapeId;
      final beforeJson = _editingShapeBeforeJson;
      _editingShapeId = null;
      _editingShapeBeforeJson = null;
      if (_modifiedDuringGesture && shapeId != null && beforeJson != null) {
        final currentShape = _shapesController.shapes.firstWhere(
          (s) => s.id == shapeId,
          orElse: () => _shapesController.selectedShape!,
        );
        _history.record(
          ModifyShapeOp(
            shapeId: shapeId,
            beforeJson: beforeJson,
            afterJson: currentShape.toJson(),
          ),
        );
        _scheduleAutosave();
      }
      _repaintAll();
      setState(() {});
      return;
    }

    if (_isMovingSelection) {
      _isMovingSelection = false;
      _lastSelectionDragWorld = null;
      if (_modifiedDuringGesture &&
          _selectionMoveTotalDelta != Offset.zero &&
          _currentTool is Select) {
        final sel = (_currentTool as Select).selectResult;
        _history.record(
          MoveItemsOp(
            strokes: List<Stroke>.from(sel.strokes),
            shapes: List<EditableShape>.from(sel.shapes),
            delta: _selectionMoveTotalDelta,
          ),
        );
        _scheduleAutosave();
      }
      _selectionMoveTotalDelta = Offset.zero;
      _repaintAll();
      setState(() {});
      return;
    }

    if (_currentTool is Select) {
      final select = _currentTool as Select;
      final lassoBounds = select.selectResult.path.getBounds().inflate(64.0);
      final candidates = _spatialGrid.queryRect(lassoBounds);
      select.onDragEnd(candidates, const [], _shapesController);
      if (select.selectResult.isEmpty) {
        select.unselect();
        if (_isTempFingerLassoActive && _toolBeforeFingerLasso != null) {
          _currentTool = _toolBeforeFingerLasso!;
          _toolBeforeFingerLasso = null;
          _isTempFingerLassoActive = false;
        }
      }
      _repaintLive();
      setState(() {});
      return;
    }

    if (_currentTool is Eraser) {
      final eraser = _currentTool as Eraser;
      eraser.onDragEnd();
      final (preciseRemoved, preciseAdded) = eraser.onPreciseDragEnd();
      _eraserCursorWorld = null;
      _lastEraserWorld = null;

      final ops = <WhiteboardOp>[];
      if (_gestureErasedStrokes.isNotEmpty) {
        ops.add(RemoveStrokesOp(List<Stroke>.from(_gestureErasedStrokes)));
      }
      if (preciseRemoved.isNotEmpty || preciseAdded.isNotEmpty) {
        ops.add(
          ReplaceStrokesOp(removed: preciseRemoved, added: preciseAdded),
        );
      }
      if (_gestureErasedShapes.isNotEmpty) {
        ops.add(RemoveShapesOp(List<EditableShape>.from(_gestureErasedShapes)));
      }
      _gestureErasedStrokes.clear();
      _gestureErasedShapes.clear();

      if (ops.isNotEmpty) {
        _history.record(ops.length == 1 ? ops.first : CompositeOp(ops));
        _scheduleAutosave();
      }

      _lenovoStylusController?.onStrokeEnded();
      if (stows.disableEraserAfterUse.value && _currentTool is Eraser) {
        _currentTool = _lastNonEraserTool;
      }
      _repaintAll();
      setState(() {});
      return;
    }

    if (_currentTool is RecolorPen) {
      final changes = (_currentTool as RecolorPen).onDragEnd();
      _lastRecolorWorld = null;
      if (changes.isNotEmpty) {
        _history.record(
          RecolorItemsOp(
            strokeChanges: [
              for (final e in changes.entries)
                (
                  stroke: e.key,
                  oldColor: e.value.previous,
                  newColor: e.value.current,
                ),
            ],
          ),
        );
        _scheduleAutosave();
      }
      _repaintDry();
      setState(() {});
      return;
    }

    if (_currentTool is Pen) {
      final pen = _currentTool as Pen;
      final finished = pen.onDragEnd();
      if (finished != null && !finished.isEmpty) {
        InfiniteAdaptiveInk.safeOptimiseStrokePoints(finished);
        finished.markPolygonNeedsUpdating();

        // Auto-shapes on lift
        if (stows.evoruAutoShapeOnLift.value &&
            pen is! Highlighter &&
            pen is! ShapePen) {
          final detected = ShapeRecognizer.recognizeOnLift(
            finished.rawCenterPoints,
            enabled: true,
          );
          if (detected != null) {
            final shape = _buildEditableShapeFromDetected(detected, finished);
            _shapesController.snapNewShapeToNeighbors(shape);
            _shapesController.addShape(shape);
            _history.record(AddShapeOp(shape));
            _dirty = true;
            _repaintDry();
            _currentStroke = null;
            _repaintLive();
            HapticFeedback.selectionClick();
            setState(() {});
            _scheduleAutosave();
            return;
          }
        }

        // Live -> Dry handoff: commit to model + spatial grid + invalidate dirty cell
        // + trigger dry RepaintBoundary BEFORE clearing live stroke
        _strokes.add(finished);
        final dirtyCell = _spatialGrid.add(finished);
        if (dirtyCell != null) {
          _pictureCache.invalidateCell(dirtyCell);
        }
        _history.record(AddStrokesOp([finished]));
        _dirty = true;
        _repaintDry();
        _currentStroke = null;
        _repaintLive();
        setState(() {});
        _scheduleAutosave();
      } else {
        _currentStroke = null;
        _repaintLive();
      }
    }
  }

  double _currentEraserWorldRadius() {
    if (_currentTool is! Eraser) return 12.0 / _camera.scale;
    return (_currentTool as Eraser).size / _camera.scale;
  }

  void _applyEraserAt(Offset fromWorld, Offset toWorld) {
    final eraser = _currentTool as Eraser;
    final worldRadius = _currentEraserWorldRadius();
    _eraserCursorWorld = toWorld;
    bool dryChanged = false;

    if (eraser.mode == EraserMode.precise) {
      final queryBounds = Rect.fromPoints(fromWorld, toWorld).inflate(
        worldRadius + 32.0,
      );
      final candidates = _spatialGrid.queryRect(queryBounds);
      if (candidates.isNotEmpty) {
        final before = Set<Stroke>.of(candidates);
        if (eraser.checkAndSplitPrecise(
          fromWorld,
          toWorld,
          worldRadius,
          candidates,
        )) {
          final after = Set<Stroke>.of(candidates);
          for (final removed in before.difference(after)) {
            _strokes.remove(removed);
            final cell = _spatialGrid.remove(removed);
            if (cell != null) _pictureCache.invalidateCell(cell);
          }
          for (final added in after.difference(before)) {
            _strokes.add(added);
            final cell = _spatialGrid.add(added);
            if (cell != null) _pictureCache.invalidateCell(cell);
          }
          dryChanged = true;
        }
      }
    } else {
      final hit = InfiniteEraserHitTest.findHitStrokes(
        _spatialGrid,
        fromWorld,
        toWorld,
        worldRadius,
      );
      if (hit.isNotEmpty) {
        for (final s in hit) {
          _strokes.remove(s);
          final cell = _spatialGrid.remove(s);
          if (cell != null) _pictureCache.invalidateCell(cell);
          _gestureErasedStrokes.add(s);
        }
        dryChanged = true;
      }
    }

    final erasedShapes = _shapesController.eraseAt(toWorld, worldRadius);
    if (erasedShapes.isNotEmpty) {
      _gestureErasedShapes.addAll(erasedShapes);
      dryChanged = true;
    }

    if (dryChanged) {
      _modifiedDuringGesture = true;
      _dirty = true;
      _repaintDry();
    }
    _repaintLive();
  }

  void _applyRecolorAt(Offset fromWorld, Offset toWorld) {
    final recolor = _currentTool as RecolorPen;
    final worldRadius = recolor.size / _camera.scale;
    final queryBounds = Rect.fromPoints(fromWorld, toWorld).inflate(
      worldRadius + 32.0,
    );
    final candidates = _spatialGrid.queryRect(queryBounds);
    if (candidates.isEmpty) return;

    final prevColors = <Stroke, Color>{
      for (final s in candidates) s: s.color,
    };
    final changed = recolor.recolorAt(
      toWorld,
      candidates,
      previousPosition: fromWorld,
      radiusOverride: worldRadius,
    );
    if (changed) {
      for (final s in candidates) {
        if (s.color != prevColors[s]) {
          final cell = _spatialGrid.cellOf(s);
          if (cell != null) _pictureCache.invalidateCell(cell);
        }
      }
      _modifiedDuringGesture = true;
      _dirty = true;
      _repaintDry();
    }
  }

  void _cancelActiveSinglePointerStroke() {
    _cancelHoldToSnap();
    if (_currentStroke != null) {
      _currentStroke = null;
      Pen.currentStroke = null;
    }
    _activeDrawPointer = null;
    _lastCapturedWorldPos = null;
    _isDrawingStroke = false;
    _isPanningWithFinger = false;
    _eraserCursorWorld = null;
    _repaintLive();
  }

  void _updateTwoFingerBaseline() {
    final pts = _activePointers.values.toList();
    if (pts.length < 2) return;
    _lastTwoFingerFocal = (pts[0] + pts[1]) * 0.5;
    _lastTwoFingerSpan = (pts[0] - pts[1]).distance.clamp(1.0, 1e9);
  }

  void _handleTwoFingerMove() {
    final pts = _activePointers.values.toList();
    if (pts.length < 2) return;
    final focal = (pts[0] + pts[1]) * 0.5;
    final span = (pts[0] - pts[1]).distance.clamp(1.0, 1e9);
    final prevFocal = _lastTwoFingerFocal ?? focal;
    final prevSpan = _lastTwoFingerSpan ?? span;
    final scaleFactor = span / prevSpan;
    final panDelta = focal - prevFocal;

    _lastTwoFingerFocal = focal;
    _lastTwoFingerSpan = span;

    _camera = _camera.zoomAtFocalPoint(
      nextScale: _camera.scale * scaleFactor,
      focalScreen: focal,
      panDelta: panDelta,
      zoomLocked: stows.lastZoomLock.value,
    );
    widget.zoomNotifier.value = _camera.scale;
    _repaintAll();
  }

  void _duplicateSelection() {
    if (_currentTool is! Select) return;
    final select = _currentTool as Select;
    if (!select.doneSelecting || select.selectResult.isEmpty) return;

    const offset = Offset(24, -24);
    final dupStrokes = [
      for (final s in select.selectResult.strokes) s.copy()..shift(offset),
    ];
    final dupShapes = <EditableShape>[];
    for (int i = 0; i < select.selectResult.shapes.length; i++) {
      final json = select.selectResult.shapes[i].toJson();
      json['id'] = 'dup_${DateTime.now().microsecondsSinceEpoch}_$i';
      final copy = EditableShape.fromJson(json);
      if (copy != null) {
        copy.translate(offset);
        dupShapes.add(copy);
        _shapesController.addShape(copy);
      }
    }
    for (final s in dupStrokes) {
      _strokes.add(s);
      final cell = _spatialGrid.add(s);
      if (cell != null) _pictureCache.invalidateCell(cell);
    }

    final ops = <WhiteboardOp>[
      if (dupStrokes.isNotEmpty) AddStrokesOp(dupStrokes),
      for (final sh in dupShapes) AddShapeOp(sh),
    ];
    if (ops.isNotEmpty) {
      _history.record(ops.length == 1 ? ops.first : CompositeOp(ops));
    }

    select.selectResult = select.selectResult.copyWith(
      strokes: dupStrokes,
      shapes: dupShapes,
      path: select.selectResult.path.shift(offset),
    );
    _repaintAll();
    setState(() {});
    _scheduleAutosave();
  }

  void _deleteSelection() {
    if (_currentTool is! Select) return;
    final select = _currentTool as Select;
    if (!select.doneSelecting || select.selectResult.isEmpty) return;

    final removedStrokes = List<Stroke>.from(select.selectResult.strokes);
    final removedShapes = List<EditableShape>.from(select.selectResult.shapes);

    for (final s in removedStrokes) {
      _strokes.remove(s);
      final cell = _spatialGrid.remove(s);
      if (cell != null) _pictureCache.invalidateCell(cell);
    }
    for (final sh in removedShapes) {
      _shapesController.removeById(sh.id);
    }

    final ops = <WhiteboardOp>[
      if (removedStrokes.isNotEmpty) RemoveStrokesOp(removedStrokes),
      if (removedShapes.isNotEmpty) RemoveShapesOp(removedShapes),
    ];
    if (ops.isNotEmpty) {
      _history.record(ops.length == 1 ? ops.first : CompositeOp(ops));
    }

    select.unselect();
    _repaintAll();
    setState(() {});
    _scheduleAutosave();
  }

  void _setColor(Color color) {
    setState(() {
      if (_currentTool is Pen) {
        (_currentTool as Pen).color = color;
      } else if (_currentTool is RecolorPen) {
        (_currentTool as RecolorPen).color = color;
      } else if (_currentTool is Select) {
        final select = _currentTool as Select;
        if (select.doneSelecting && !select.selectResult.isEmpty) {
          final strokeChanges =
              <({Stroke stroke, Color oldColor, Color newColor})>[];
          final shapeChanges =
              <({EditableShape shape, Color oldColor, Color newColor})>[];
          for (final s in select.selectResult.strokes) {
            if (s.color != color) {
              strokeChanges.add((stroke: s, oldColor: s.color, newColor: color));
              s.color = color;
              final cell = _spatialGrid.cellOf(s);
              if (cell != null) _pictureCache.invalidateCell(cell);
            }
          }
          for (final sh in select.selectResult.shapes) {
            if (sh.color != color) {
              shapeChanges.add((shape: sh, oldColor: sh.color, newColor: color));
              sh.color = color;
            }
          }
          if (strokeChanges.isNotEmpty || shapeChanges.isNotEmpty) {
            _history.record(
              RecolorItemsOp(
                strokeChanges: strokeChanges,
                shapeChanges: shapeChanges,
              ),
            );
            _repaintDry();
            _scheduleAutosave();
          }
        }
      }
    });
  }

  @override
  void dispose() {
    DynamicMaterialApp.removeFullscreenListener(_onFullscreenChanged);
    _cancelHoldToSnap();
    _lenovoStylusController?.dispose();
    StylusButtonService.instance.detach();
    flushSave();
    _pictureCache.dispose();
    _dryRepaint.dispose();
    _liveRepaint.dispose();
    _dummyQuillFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isFullscreen = DynamicMaterialApp.isFullscreen;
    final toolbarOnTop = stows.editorToolbarAlignment.value == .up;

    final toolbar = Collapsible(
      axis: .vertical,
      collapsed:
          _toolbarCollapsed ||
          (isFullscreen && !stows.editorToolbarShowInFullscreen.value),
      maintainState: true,
      child: SafeArea(
        top: isFullscreen && toolbarOnTop,
        bottom: !toolbarOnTop,
        child: Toolbar(
        readOnly: false,
        setTool: (tool) {
          _toolBeforeFingerLasso = null;
          _isTempFingerLassoActive = false;
          if (tool is Eraser && _currentTool is Eraser) {
            tool = _lastNonEraserTool;
          }
          if (tool is! Eraser) {
            _lastNonEraserTool = tool;
          }
          if (tool is Highlighter) {
            Highlighter.currentHighlighter = tool;
          } else if (tool is Pencil) {
            Pencil.currentPencil = tool;
          } else if (tool is ShapePen) {
            ShapePen.currentShapePen = tool;
          } else if (tool is Pen) {
            Pen.currentPen = tool;
          }
          if (tool is! Select && _currentTool is Select) {
            (_currentTool as Select).unselect();
          }
          if (tool is! Eraser) {
            _eraserCursorWorld = null;
          }
          setState(() => _currentTool = tool);
          _repaintLive();
        },
        currentTool: _currentTool,
        setColor: _setColor,
        quillFocus: _dummyQuillFocus,
        textEditing: false,
        toggleTextEditing: () {},
        undo: _undo,
        isUndoPossible: _history.canUndo,
        redo: _redo,
        isRedoPossible: _history.canRedo,
        toggleFingerDrawing: () {
          setState(() {
            stows.editorFingerDrawing.value = !stows.editorFingerDrawing.value;
          });
        },
        pickPhoto: () {},
        paste: () {},
        duplicateSelection: _duplicateSelection,
        deleteSelection: _deleteSelection,
        exportAsSba: null,
        exportAsPdf: null,
        exportAsPng: null,
        showExport: false,
        onToggleCollapse: () => setState(() => _toolbarCollapsed = true),
      ),
      ),
    );

    final canvasWidget = Expanded(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          if (!size.isEmpty) {
            if (_pendingWorldCenter != null) {
              _camera = InfiniteCamera.fromWorldCenter(
                worldCenter: _pendingWorldCenter!,
                scale: _pendingCameraScale ?? _camera.scale,
                viewportSize: size,
              );
              _pendingWorldCenter = null;
              _pendingCameraScale = null;
              _hasInitializedViewport = true;
              widget.zoomNotifier.value = _camera.scale;
            } else if (!_hasInitializedViewport) {
              _hasInitializedViewport = true;
              _camera = InfiniteCamera(
                offset: Offset(size.width * 0.5, size.height * 0.5),
                scale: 1.0,
              );
            } else if (_lastViewportSize != size && !_lastViewportSize.isEmpty) {
              // Preserve visible world center & zoom across fullscreen / orientation resize
              final prevCenter = _camera.visibleWorldCenter(_lastViewportSize);
              _camera = InfiniteCamera.fromWorldCenter(
                worldCenter: prevCenter,
                scale: _camera.scale,
                viewportSize: size,
              );
            }
          }
          _lastViewportSize = size;

          return MouseRegion(
            onExit: (_) {
              if (_eraserCursorWorld != null && !_isDrawingStroke) {
                _eraserCursorWorld = null;
                _repaintLive();
              }
            },
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: _onPointerDown,
              onPointerMove: _onPointerMove,
              onPointerUp: _onPointerUpOrCancel,
              onPointerCancel: _onPointerUpOrCancel,
              onPointerHover: (event) {
                if (_currentTool is Eraser) {
                  _eraserCursorWorld = _camera.screenToWorld(
                    event.localPosition,
                  );
                  _repaintLive();
                } else if (_eraserCursorWorld != null) {
                  _eraserCursorWorld = null;
                  _repaintLive();
                }
              },
              onPointerSignal: (signal) {
              if (signal is PointerScrollEvent) {
                if (stows.lastZoomLock.value) return;
                final zoomDelta = signal.scrollDelta.dy < 0 ? 1.1 : 0.9;
                _camera = _camera.zoomAtFocalPoint(
                  nextScale: _camera.scale * zoomDelta,
                  focalScreen: signal.localPosition,
                );
                widget.zoomNotifier.value = _camera.scale;
                _pictureCache.maybeInvalidateOnZoomEnd(_camera.scale);
                _repaintAll();
              }
            },
            child: ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      size: size,
                      painter: InfiniteWhiteboardDryPainter(
                        getCamera: () => _camera,
                        grid: _spatialGrid,
                        pictureCache: _pictureCache,
                        editableShapesController: _shapesController,
                        isDark: isDark,
                        primaryColor: theme.colorScheme.primary,
                        repaint: _dryRepaint,
                      ),
                    ),
                  ),
                  RepaintBoundary(
                    child: CustomPaint(
                      size: size,
                      painter: InfiniteWhiteboardLivePainter(
                        getCamera: () => _camera,
                        getCurrentStroke: () => _currentStroke,
                        getCurrentSelection: () => _currentTool is Select
                            ? (_currentTool as Select).selectResult
                            : null,
                        editableShapesController: _shapesController,
                        getEraserCursorWorld: () => _eraserCursorWorld,
                        getEraserRadiusWorld: _currentEraserWorldRadius,
                        isDark: isDark,
                        primaryColor: theme.colorScheme.primary,
                        repaint: _liveRepaint,
                      ),
                    ),
                  ),
                  if (_toolbarCollapsed)
                    Positioned(
                      top: (isFullscreen ? MediaQuery.paddingOf(context).top : 0) + 8,
                      right: 12,
                      child: Material(
                        color: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.92),
                        elevation: 3,
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () =>
                              setState(() => _toolbarCollapsed = false),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.keyboard_arrow_down,
                                  size: 20,
                                  color: theme.colorScheme.onSurface,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Herramientas',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (isFullscreen &&
                      (_toolbarCollapsed ||
                          !stows.editorToolbarShowInFullscreen.value ||
                          !stows.toolbarShowFullscreen.value))
                    Positioned(
                      top: MediaQuery.paddingOf(context).top + 8,
                      left: 12,
                      child: Material(
                        color: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.92),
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
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    return Column(
      children: [
        if (toolbarOnTop) toolbar,
        canvasWidget,
        if (!toolbarOnTop) toolbar,
      ],
    );
  }
}
