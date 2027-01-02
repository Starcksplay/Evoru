import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:collapsible/collapsible.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:saber/components/canvas/_circle_stroke.dart';
import 'package:saber/components/canvas/_rectangle_stroke.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/finger_tap_drag_lasso.dart';
import 'package:saber/components/canvas/gesture_eraser.dart';
import 'package:saber/components/canvas/palm_rejection.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';
import 'package:saber/components/theming/dynamic_material_app.dart';
import 'package:saber/components/toolbar/toolbar.dart';
import 'package:saber/components/whiteboard/infinite_whiteboard_model.dart';
import 'package:saber/components/whiteboard/infinite_whiteboard_painter.dart';
import 'package:saber/data/editor/evoru_clipboard.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/file_manager/file_manager.dart';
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

class _CanvasRepaintNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// Low-RAM infinite canvas whiteboard with two `RepaintBoundary` layers
/// (cached `1024x1024` spatial-grid dry layer + lightweight live layer),
/// adaptive ink (Mode B), op-based Undo/Redo, and isolate JSON autosave.
class InfiniteWhiteboard extends StatefulWidget {
  const new({
    super.key,
    required this.zoomNotifier,
  });

  final ValueNotifier<double> zoomNotifier;

  @override
  State<InfiniteWhiteboard> createState() => InfiniteWhiteboardState();
}

class InfiniteWhiteboardState extends State<InfiniteWhiteboard>
    with WidgetsBindingObserver {
  static final _log = Logger('InfiniteWhiteboard');
  static const autosaveDebounce = Duration(milliseconds: 2000);
  static const int palmRejectionCooldownMs = PalmRejection.hardCooldownMs;
  static const maxSingleFramePanPx = 220.0;
  static const minPinchSpanPx = 12.0;
  static const maxSingleFrameScaleRatio = 2.0;

  final List<Stroke> _strokes = [];
  final _spatialGrid = InfiniteSpatialGrid();
  final _pictureCache = InfiniteCellPictureCache();
  final _shapesController = EditableShapesController();
  final _virtualPage = EditorPage(
    size: InfiniteWhiteboardDocument.virtualPage.size,
  );
  final _history = WhiteboardHistory(maxHistory: 60);

  var _camera = const InfiniteCamera();
  var _hasInitializedViewport = false;
  Size _lastViewportSize = Size.zero;
  Offset? _pendingWorldCenter;
  double? _pendingCameraScale;

  Tool _currentTool = Pen.currentPen;
  Tool _lastNonEraserTool = Pen.currentPen;
  Stroke? _currentStroke;

  /// Ephemeral laser strokes: painted over the canvas, fade out, and
  /// are NEVER added to _strokes, history, or the saved document.
  final List<LaserStroke> _laserStrokes = [];
  final _dryRepaint = _CanvasRepaintNotifier();
  final _liveRepaint = _CanvasRepaintNotifier();
  final ValueNotifier<QuillStruct?> _dummyQuillFocus = ValueNotifier(null);

  // Multi-touch pinch zoom / pan & palm-rejection state
  final Map<int, Offset> _activePointers = {};
  final Map<int, PointerDeviceKind> _pointerKinds = {};
  final Set<int> _ignoredTouchPointerIds = {};
  final _palm = PalmRejection();
  final Map<int, int> _touchDownMs = {};
  final Map<int, Offset> _touchDownPos = {};
  // Camera snapshot taken when a first touch lands, so a palm that
  // arrived just before the stylus can have its accidental pan undone.
  InfiniteCamera? _cameraBeforeFirstTouch;
  var _firstTouchDownMs = 0;
  var _lastStylusActivityMs = -1000000;
  var _isTwoFingerGesture = false;
  Offset? _lastTwoFingerFocal;
  double? _lastTwoFingerSpan;

  // Single-pointer interaction state
  int? _activeDrawPointer;
  var _isPanningWithFinger = false;
  Offset? _lastPanPos;
  var _isMovingSelection = false;
  var _isRotatingSelection = false;
  Offset? _rotatePivot;
  double _rotateStartAngle = 0;
  double _rotateAppliedAngle = 0;
  Offset? _lastSelectionDragLocal;
  Offset _selectionMoveTotalDelta = Offset.zero;
  var _editingEditableShape = false;
  String? _editingShapeId;
  Map<String, dynamic>? _editingShapeBeforeJson;
  Offset? _lastEraserWorld;
  Offset? _lastRecolorWorld;
  Offset? _eraserCursorWorld;
  Offset? _lastCapturedWorldPos;
  var _modifiedDuringGesture = false;
  var _isDrawingStroke = false;
  var _usingInvertedStylusEraser = false;

  void _commitCancelledEraserIfNeeded() {
    if (_currentTool is! Eraser) return;
    final eraser = _currentTool as Eraser;
    eraser.onDragEnd();
    final (preciseRemoved, preciseAdded) = eraser.onPreciseDragEnd();
    final ops = <WhiteboardOp>[
      if (_gestureErasedStrokes.isNotEmpty)
        RemoveStrokesOp(List<Stroke>.from(_gestureErasedStrokes)),
      if (preciseRemoved.isNotEmpty || preciseAdded.isNotEmpty)
        ReplaceStrokesOp(removed: preciseRemoved, added: preciseAdded),
      if (_gestureErasedShapes.isNotEmpty)
        RemoveShapesOp(List<EditableShape>.from(_gestureErasedShapes)),
    ];
    _gestureErasedStrokes.clear();
    _gestureErasedShapes.clear();
    if (ops.isNotEmpty) {
      _history.record(ops.length == 1 ? ops.first : CompositeOp(ops));
      _dirty = true;
      _scheduleAutosave();
    }
  }

  // Grouped eraser undo accumulators for a single drag
  final List<Stroke> _gestureErasedStrokes = [];
  final List<EditableShape> _gestureErasedShapes = [];

  // Finger Tap+Drag temporary lasso state
  final _fingerLassoDetector =
      FingerTapDragLassoDetector();
  InfiniteCamera? _cameraBeforeFingerLasso;
  Tool? _toolBeforeFingerLasso;
  var _isTempFingerLassoActive = false;

  // Hold-to-Snap state
  Timer? _holdToSnapTimer;
  Offset? _holdAnchorWorld;
  var _nextShapeId = 0;

  // Lenovo Stylus Bluetooth button (600–604)
  LenovoStylusButtonController? _lenovoStylusController;

  // Isolated debounced autosave
  Timer? _autosaveTimer;
  var _dirty = false;
  var _isLoaded = false;
  var _saveInFlight = false;
  var _saveRequestedWhileInFlight = false;
  var _toolbarCollapsed = false;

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
  Tool get currentTool => _currentTool;
  @visibleForTesting
  EditableShapesController get shapesController => _shapesController;
  @visibleForTesting
  Offset? get eraserCursorWorld => _eraserCursorWorld;
  @visibleForTesting
  double get eraserWorldRadius => _currentEraserWorldRadius();
  @visibleForTesting
  int get ignoredTouchCount => _ignoredTouchPointerIds.length;
  @visibleForTesting
  void setCameraForTest(InfiniteCamera nextCamera) {
    _camera = nextCamera;
    _hasInitializedViewport = true;
    widget.zoomNotifier.value = _camera.scale;
    _pictureCache.maybeInvalidateOnZoomEnd(_camera.scale);
    _repaintAll();
  }

  @override
  void initState() {
    super.initState();
    Select.currentSelect.unselect();
    WidgetsBinding.instance.addObserver(this);
    DynamicMaterialApp.addFullscreenListener(_onFullscreenChanged);
    _initLenovoStylus();
    _loadFromDisk();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _resetTransientGestureState();
    }
  }

  @override
  void deactivate() {
    _resetTransientGestureState();
    super.deactivate();
  }

  /// Reliably clears all transient pointer, palm-rejection, pan/pinch,
  /// selection-drag, and finger-lasso state so gestures never lock up after
  /// canceled pointers, focus loss, or tool switches.
  void _resetTransientGestureState({bool clearSelection = false}) {
    _cancelHoldToSnap();
    _activePointers.clear();
    _pointerKinds.clear();
    _ignoredTouchPointerIds.clear();
    _touchDownMs.clear();
    _touchDownPos.clear();
    _cameraBeforeFirstTouch = null;
    _palm.reset();
    _isTwoFingerGesture = false;
    _lastTwoFingerFocal = null;
    _lastTwoFingerSpan = null;
    _activeDrawPointer = null;
    _isPanningWithFinger = false;
    _lastPanPos = null;
    _isMovingSelection = false;
    _isRotatingSelection = false;
    Select.currentSelect.isRotatingSelection = false;
    _rotatePivot = null;
    _rotateAppliedAngle = 0;
    _lastSelectionDragLocal = null;
    _selectionMoveTotalDelta = Offset.zero;
    final wasEditingShape = _editingEditableShape;
    if (_editingEditableShape) {
      final delta = _shapesController.onPointerUp();
      if (delta != null) {
        _shapesController.replaceFromJson(delta.beforeJson);
        for (final e in delta.extraEdits) {
          _shapesController.replaceFromJson(e.beforeJson);
        }
      } else if (_editingShapeBeforeJson != null) {
        _shapesController.replaceFromJson(_editingShapeBeforeJson!);
      }
      _editingEditableShape = false;
      _editingShapeId = null;
      _editingShapeBeforeJson = null;
    }
    _lastEraserWorld = null;
    _lastRecolorWorld = null;
    _eraserCursorWorld = null;
    _lastCapturedWorldPos = null;
    _modifiedDuringGesture = false;
    _isDrawingStroke = false;
    _fingerLassoDetector.reset();
    _cameraBeforeFingerLasso = null;
    _currentStroke = null;
    Pen.currentStroke = null;
    LaserPointer.isDrawing = false;
    if (_currentTool is RecolorPen) {
      final recolor = _currentTool as RecolorPen;
      if (recolor.hasPendingChanges) {
        recolor.cancelDrag();
        _pictureCache.invalidateAll();
        _repaintDry();
      }
    }
    if (_currentTool is Eraser) {
      _commitCancelledEraserIfNeeded();
    } else {
      _gestureErasedStrokes.clear();
      _gestureErasedShapes.clear();
    }
    if (_usingInvertedStylusEraser) {
      _usingInvertedStylusEraser = false;
      _currentTool = _lastNonEraserTool;
    }
    if (_isTempFingerLassoActive) {
      Select.currentSelect.unselect();
      _restoreToolAfterTempFingerLasso();
    } else if (clearSelection ||
        (_currentTool is Select && !(_currentTool as Select).doneSelecting)) {
      Select.currentSelect.unselect();
      _restoreToolAfterTempFingerLasso();
    }
    // The dry layer skipped the dragged shape + partner during the drag;
    // take them back with a single dry repaint.
    if (wasEditingShape) _repaintDry();
    _repaintLive();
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
    StylusButtonService.instance.attach(_onStylusKeyEvent);
  }

  void _onStylusKeyEvent(StylusKeyEvent event) {
    if (!stows.evoruLenovoStylusButtonEnabled.value) return;
    _lenovoStylusController?.handleKeyEvent(event);
  }

  Future<File> _getStorageFile() async {
    final docsDir = await FileManager.getDocumentsDirectory();
    return File(p.join(docsDir, InfiniteWhiteboardDocument.fileName));
  }

  Future<void> _loadFromDisk() async {
    try {
      final file = await _getStorageFile();
      if (file.existsSync()) {
        final raw = file.readAsStringSync();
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
        } else {
          // Corrupt/unparseable whiteboard JSON: quarantine before starting empty
          try {
            final ts = DateTime.now().millisecondsSinceEpoch;
            await file.rename('${file.path}.corrupt-$ts');
          } catch (e) {
            _log.warning('Could not quarantine corrupt whiteboard file: $e');
          }
        }
      }
    } catch (e, st) {
      _log.warning('Failed to load infinite whiteboard: $e', e, st);
      try {
        final file = await _getStorageFile();
        if (file.existsSync()) {
          final ts = DateTime.now().millisecondsSinceEpoch;
          await file.rename('${file.path}.corrupt-$ts');
        }
      } catch (_) {}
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
      final bak = File('${file.path}.bak');
      await tmp.writeAsString(encoded, flush: true);
      if (file.existsSync()) {
        try {
          if (file.lengthSync() > 0) {
            await file.copy(bak.path);
          }
        } catch (e) {
          _log.warning('Could not update whiteboard .bak: $e');
        }
      }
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
        _restoreToolAfterTempFingerLasso();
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

  /// After undo/redo of a rotation that matches the active
  /// selection, keep that selection open with its outline rebuilt
  /// as a clean axis-aligned box (never the rotated diamond).
  /// Returns true if the selection was kept.
  bool _keepSelectionAfterRotateHistory(WhiteboardOp? op) {
    if (op is! RotateItemsOp || _currentTool is! Select) return false;
    final select = _currentTool as Select;
    if (!select.doneSelecting || select.selectResult.isEmpty) return false;
    final matches =
        op.strokes.any(select.selectResult.strokes.contains) ||
            op.shapes.any(select.selectResult.shapes.contains);
    if (!matches) return false;
    Select.rebuildSelectionPath(select.selectResult, _camera.scale);
    return true;
  }

  void _undo() {
    if (!_history.canUndo) return;
    final op = _history.nextUndoOp;
    final dirtyCells = _history.undo(_strokes, _spatialGrid, _shapesController);
    _pictureCache.invalidateCells(dirtyCells);
    if (_currentTool is Select && !_keepSelectionAfterRotateHistory(op)) {
      (_currentTool as Select).unselect();
      _restoreToolAfterTempFingerLasso();
    }
    setState(() {});
    _repaintAll();
    _scheduleAutosave();
  }

  void _redo() {
    if (!_history.canRedo) return;
    final op = _history.nextRedoOp;
    final dirtyCells = _history.redo(_strokes, _spatialGrid, _shapesController);
    _pictureCache.invalidateCells(dirtyCells);
    if (_currentTool is Select && !_keepSelectionAfterRotateHistory(op)) {
      (_currentTool as Select).unselect();
      _restoreToolAfterTempFingerLasso();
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
        (worldPos - _holdAnchorWorld!).distance >= 16.0 / _camera.scale) {
      _holdAnchorWorld = worldPos;
      _holdToSnapTimer?.cancel();
      _holdToSnapTimer = Timer(
        const Duration(milliseconds: 520),
        _triggerHoldToSnap,
      );
    }
  }

  (EditableShape, EditableParabola?) _maybeConnectParabola(
      EditableShape shape) {
    if (shape is! EditableParabola) return (shape, null);
    final connected = _shapesController.tryConnectParabola(
      shape,
      tolerance: 40.0 / _camera.scale,
      id: 'inf_shape_${DateTime.now().microsecondsSinceEpoch}_${++_nextShapeId}',
    );
    if (connected == null) return (shape, null);
    return (connected.$1, connected.$2);
  }

  void _triggerHoldToSnap() {
    if (!mounted) return;
    final stroke = _currentStroke;
    if (stroke == null || stroke.points.length < 2) return;
    try {
      final detected = ShapeRecognizer.recognize(
        stroke.rawCenterPoints,
        scale: _camera.scale,
      );
      if (detected == null) return;

      var shape = _buildEditableShapeFromDetected(detected, stroke);
      _shapesController.canonicalArrowMold =
          stows.evoruCanonicalArrowMold.value;
      if (shape is EditableLine) {
        final merged = _shapesController.tryMergeContinuationLine(
          shape,
          snapRadius: 28.0 / _camera.scale,
        );
        if (merged != null) {
          final (mergedLine, beforeJson) = merged;
          _shapesController.selectedShape = mergedLine;
          _history.record(
            ModifyShapeOp(
              shapeId: mergedLine.id,
              beforeJson: beforeJson,
              afterJson: mergedLine.toJson(),
            ),
          );
          _currentStroke = null;
          Pen.currentStroke = null;
          _isDrawingStroke = false;
          _cancelHoldToSnap();
          HapticFeedback.selectionClick();
          setState(() {});
          _repaintAll();
          _scheduleAutosave();
          return;
        }
      }
      _shapesController.snapNewShapeToNeighbors(
        shape,
        snapRadius: 28.0 / _camera.scale,
      );
      final snapSideEffects = List<ShapeEditDelta>.of(
        _shapesController.lastSnapSideEffects,
      );
      final (connectedShape, removedParabola) =
          _maybeConnectParabola(shape);
      shape = connectedShape;
      _shapesController.addShape(shape);
      _shapesController.selectedShape =
          _shapesController.shapes.contains(shape)
              ? shape
              : _shapesController.selectedShape;
      final ops = <WhiteboardOp>[
        if (removedParabola != null) RemoveShapesOp([removedParabola]),
        for (final e in snapSideEffects)
          ModifyShapeOp(
            shapeId: e.id,
            beforeJson: e.beforeJson,
            afterJson: e.afterJson,
          ),
        AddShapeOp(shape),
      ];
      _history.record(ops.length == 1 ? ops.first : CompositeOp(ops));
      _currentStroke = null;
      Pen.currentStroke = null;
      _isDrawingStroke = false;
      _cancelHoldToSnap();
      HapticFeedback.selectionClick();
      setState(() {});
      _repaintAll();
      _scheduleAutosave();
    } catch (_) {
      _cancelHoldToSnap();
      _isDrawingStroke = false;
      _editingEditableShape = false;
      _currentStroke = null;
      Pen.currentStroke = null;
      if (mounted) {
        setState(() {});
        _repaintAll();
      }
    }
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

  bool _isStylus(PointerDeviceKind? kind) =>
      kind == PointerDeviceKind.stylus ||
      kind == PointerDeviceKind.invertedStylus;

  bool get _isStylusActivelyDown =>
      _pointerKinds.values.any(_isStylus) ||
      (_activeDrawPointer != null &&
          _activePointers.containsKey(_activeDrawPointer!) &&
          _isStylus(_pointerKinds[_activeDrawPointer!]));

  static bool isLikelyPalmContact(PointerEvent event) =>
      PalmRejection.isLikelyPalm(event);

  int get _acceptedTouchCount => _pointerKinds.values
      .where((k) => k == PointerDeviceKind.touch)
      .length;

  List<Offset> _acceptedTouchPositions() {
    final pts = <Offset>[];
    for (final entry in _activePointers.entries) {
      if (_pointerKinds[entry.key] == PointerDeviceKind.touch) {
        pts.add(entry.value);
      }
    }
    return pts;
  }

  bool _hitActiveSelection(Select select, Offset worldPos) {
    if (!select.doneSelecting || select.selectResult.isEmpty) return false;
    if (select.selectResult.path.contains(worldPos)) return true;
    final tol = (32.0 / _camera.scale).clamp(3.0, 320.0);
    for (final s in select.selectResult.strokes) {
      if (Select.distanceToStroke(worldPos, s) <= tol) return true;
    }
    for (final sh in select.selectResult.shapes) {
      if (sh.hitTestBody(worldPos, tol)) return true;
    }
    return false;
  }

  /// True if the ↻ handle above [box] would leave the top of the
  /// screen (full handle extent: gap + radius, in screen space).
  bool _rotationHandleAboveWouldClip(Rect box) {
    final handleTopScreen = _camera
        .worldToScreen(Offset(
            box.center.dx,
            box.top -
                Select.rotationHandleGap(_camera.scale) -
                Select.rotationHandleRadius(_camera.scale)))
        .dy;
    return handleTopScreen < 0;
  }

  bool _isRotationHandleHit(Select select, Offset worldPos) {
    if (!select.doneSelecting ||
        select.selectResult.isEmpty) {
      return false;
    }
    // Handle hangs from the padded selection box (same box the
    // painter draws), not the raw content bounds.
    final box = Select.selectionBox(select.selectResult, _camera.scale);
    if (box.isEmpty) return false;
    final pos = Select.rotationHandlePosition(box, _camera.scale,
        aboveWouldClip: _rotationHandleAboveWouldClip(box));
    return (worldPos - pos).distance <= 28.0 / _camera.scale;
  }

  bool _tryStartRotateSelection(Select select, Offset worldPos) {
    if (!select.doneSelecting ||
        select.selectResult.isEmpty) {
      return false;
    }
    final box = Select.selectionBox(select.selectResult, _camera.scale);
    if (box.isEmpty) return false;
    final pos = Select.rotationHandlePosition(box, _camera.scale,
        aboveWouldClip: _rotationHandleAboveWouldClip(box));
    if ((worldPos - pos).distance > 28.0 / _camera.scale) return false;
    _isRotatingSelection = true;
    // Painters read this to hide corner handles / keep the ↻ stem
    // clear of the rotated-diamond outline mid-gesture.
    select.isRotatingSelection = true;
    _rotatePivot = box.center;
    _rotateStartAngle =
        math.atan2(worldPos.dy - box.center.dy, worldPos.dx - box.center.dx);
    _rotateAppliedAngle = 0;
    _modifiedDuringGesture = false;
    return true;
  }

  void _restoreToolAfterTempFingerLasso() {
    if (_isTempFingerLassoActive && _toolBeforeFingerLasso != null) {
      _currentTool = _toolBeforeFingerLasso!;
      _toolBeforeFingerLasso = null;
      _isTempFingerLassoActive = false;
    }
  }

  void _onPointerDown(PointerDownEvent event) {
    try {
      _onPointerDownImpl(event);
    } catch (e, st) {
      _log.warning('Whiteboard pointer down failed; resetting', e, st);
      _resetTransientGestureState();
      if (mounted) setState(() {});
    }
  }

  void _onPointerDownImpl(PointerDownEvent event) {
    // Clean up any stale pointer lock if _activeDrawPointer is no longer in _activePointers
    if (_activeDrawPointer != null &&
        !_activePointers.containsKey(_activeDrawPointer!)) {
      _activeDrawPointer = null;
      _isDrawingStroke = false;
      _isPanningWithFinger = false;
      _isMovingSelection = false;
      if (_editingEditableShape) {
        _editingEditableShape = false;
        _shapesController.onPointerUp();
        // Dry layer skipped the dragged shape + partner; take them back.
        _repaintDry();
      }
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;

    // Palm rejection: any touch pointer starting while a stylus is down,
    // hovering, or within post-stylus-up cooldown, OR reporting palm geometry,
    // OR exceeding a 2-finger gesture (chaotic palm cluster) is ignored until
    // its own onPointerUp / onPointerCancel — never promoted mid-contact.
    if (event.kind == PointerDeviceKind.touch) {
      if (_palm.shouldIgnoreTouch(
        event,
        nowMs: nowMs,
        acceptedTouches: _acceptedTouchPositions(),
        viewportSize: _lastViewportSize,
        stylusStrokeActive: _isStylusActivelyDown && _isDrawingStroke,
      )) {
        _ignoredTouchPointerIds.add(event.pointer);
        return;
      }
      if (_acceptedTouchCount == 0) {
        _cameraBeforeFirstTouch = _camera;
        _firstTouchDownMs = nowMs;
      }
      _touchDownMs[event.pointer] = nowMs;
      _touchDownPos[event.pointer] = event.localPosition;
    }

    // Stylus wins over active finger pan / two-finger gesture / temp finger lasso
    if (_isStylus(event.kind)) {
      _lastStylusActivityMs = nowMs;
      _palm.stylusDownAt(nowMs);
      // Palm arrived first and panned: undo it if the stylus followed
      // within the palm-first window.
      if (_cameraBeforeFirstTouch != null &&
          nowMs - _firstTouchDownMs <= PalmRejection.palmFirstWindowMs &&
          _acceptedTouchCount > 0) {
        _camera = _cameraBeforeFirstTouch!;
        widget.zoomNotifier.value = _camera.scale;
        _repaintDry();
      }
      _cameraBeforeFirstTouch = null;
      // A finger-drawn stroke in progress is the palm's, not the user's:
      // cancel it instead of leaving it orphaned when demoting touches.
      if (_activeDrawPointer != null &&
          _pointerKinds[_activeDrawPointer!] == PointerDeviceKind.touch &&
          _isDrawingStroke) {
        _cancelActiveSinglePointerStroke();
      }
      _fingerLassoDetector.onPointerDown(
        pointerId: event.pointer,
        kind: event.kind,
        position: event.localPosition,
        timestampMs: nowMs,
        screenSize: _lastViewportSize,
        enabled: stows.evoruFingerTapDragLassoEnabled.value,
        isTextEditing: false,
      );
      _cameraBeforeFingerLasso = null;
      // Demote any currently resting touch pointers into _ignoredTouchPointerIds
      // so they can never resume panning or pinching when the stylus lifts.
      final existingTouchIds = <int>[
        for (final entry in _pointerKinds.entries)
          if (entry.value == PointerDeviceKind.touch) entry.key,
      ];
      if (existingTouchIds.isNotEmpty) {
        _ignoredTouchPointerIds.addAll(existingTouchIds);
        for (final id in existingTouchIds) {
          _activePointers.remove(id);
          _pointerKinds.remove(id);
          _touchDownMs.remove(id);
          _touchDownPos.remove(id);
        }
      }
      if (_isPanningWithFinger ||
          _isTwoFingerGesture ||
          existingTouchIds.isNotEmpty) {
        _isPanningWithFinger = false;
        _lastPanPos = null;
        _isTwoFingerGesture = false;
        _lastTwoFingerFocal = null;
        _lastTwoFingerSpan = null;
        _activeDrawPointer = null;
      }
      if (stows.autoDisableFingerDrawingWhenStylusDetected.value &&
          !stows.hideFingerDrawingToggle.value) {
        stows.editorFingerDrawing.value = false;
      }
      if (_isTempFingerLassoActive &&
          Select.currentSelect.doneSelecting &&
          _toolBeforeFingerLasso != null) {
        // Stylus touching down with a non-Select tool closes temporary finger selection and writes immediately
        Select.currentSelect.unselect();
        _restoreToolAfterTempFingerLasso();
      }
    }

    _activePointers[event.pointer] = event.localPosition;
    _pointerKinds[event.pointer] = event.kind;

    // 2 accepted touch pointers -> pinch zoom & pan (never draw)
    final touchCount = _acceptedTouchCount;
    if (touchCount >= 2 ||
        (_activePointers.length >= 2 && !_isStylus(event.kind))) {
      if (event.kind == PointerDeviceKind.touch) {
        _fingerLassoDetector.onPointerDown(
          pointerId: event.pointer,
          kind: event.kind,
          position: event.localPosition,
          timestampMs: nowMs,
          screenSize: _lastViewportSize,
          enabled: stows.evoruFingerTapDragLassoEnabled.value,
          isTextEditing: false,
        );
      }
      _cameraBeforeFingerLasso = null;
      if (_isTempFingerLassoActive) {
        Select.currentSelect.unselect();
        _restoreToolAfterTempFingerLasso();
      }
      _cancelActiveSinglePointerStroke();
      _isTwoFingerGesture = true;
      _lastPanPos = null;
      _updateTwoFingerBaseline();
      return;
    }

    if (_isTwoFingerGesture) return;

    final isTouch = event.kind == PointerDeviceKind.touch;
    final fingerDrawing = stows.editorFingerDrawing.value;
    final worldPos = _camera.screenToWorld(event.localPosition);

    // 1-finger in stylus-only mode:
    // 1) Move an active selection box / selected strokes directly with finger
    // 2) Grab/move an EditableShape handle/body directly with finger
    // 3) Select tool explicitly chosen in toolbar -> lasso / move selection with finger
    // 4) Tap + Drag instant temporary lasso (via FingerTapDragLassoDetector)
    // 5) Otherwise normal 1-finger camera pan
    if (isTouch && !fingerDrawing) {
      _activeDrawPointer = event.pointer;
      final activeSelect = _currentTool is Select
          ? (_currentTool as Select)
          : Select.currentSelect;

      // (0) Explicitly chosen Eraser/RecolorPen always act with a
      // finger, even in stylus-only mode and even inside an open
      // selection left by a finger scribble. Finger drawing off only
      // blocks finger ink, never erasing/recoloring.
      if (_currentTool is Eraser || _currentTool is RecolorPen) {
        _fingerLassoDetector.reset();
        _cameraBeforeFingerLasso = null;
        if (Select.currentSelect.doneSelecting) {
          Select.currentSelect.unselect();
        }
        _toolBeforeFingerLasso = null;
        _isTempFingerLassoActive = false;
        _startToolPointerDown(worldPos, event.localPosition, null, event.kind);
        return;
      }

      if (_tryStartRotateSelection(activeSelect, worldPos)) {
        if (_currentTool is! Select) {
          _toolBeforeFingerLasso ??= _currentTool;
          _isTempFingerLassoActive = true;
          _currentTool = activeSelect;
        }
        return;
      }
      // (1) Finger drags an active selection directly (even when current tool is Pen or temp lasso)
      if (_hitActiveSelection(activeSelect, worldPos)) {
        _fingerLassoDetector.reset();
        _cameraBeforeFingerLasso = null;
        if (_currentTool is! Select) {
          _toolBeforeFingerLasso ??= _currentTool;
          _isTempFingerLassoActive = true;
          _currentTool = activeSelect;
        }
        _modifiedDuringGesture = false;
        _isMovingSelection = true;
        _lastSelectionDragLocal = event.localPosition;
        _selectionMoveTotalDelta = Offset.zero;
        return;
      }

      // If a temporary finger selection was open and user touches outside it, dismiss it cleanly
      if (_isTempFingerLassoActive && activeSelect.doneSelecting) {
        activeSelect.unselect();
        _restoreToolAfterTempFingerLasso();
        _repaintLive();
        setState(() {});
      }

      // (2) Finger can always grab & adjust EditableShapes in stylus-only mode (when not in Eraser/RecolorPen)
      if (_currentTool is! Eraser &&
          _currentTool is! RecolorPen &&
          (_currentTool is! Select || !(_currentTool as Select).doneSelecting)) {
        final hadSelectedShape = _shapesController.selectedShape != null;
        if ((_shapesController
              ..mirrorHandles = stows.evoruMirrorShapeHandles.value
              ..pageBounds = null) // infinite: no hard walls
          .onPointerDown(worldPos, _camera.scale, event.kind)) {
          _fingerLassoDetector.reset();
          _cameraBeforeFingerLasso = null;
          final sel = _shapesController.selectedShape;
          _modifiedDuringGesture =
              _shapesController.didToggleArrowLinkOnLastPointerDown;
          if (_modifiedDuringGesture) {
            // Double-tap disconnected/reconnected a two-piece arrow.
            HapticFeedback.selectionClick();
            _scheduleAutosave(); // marks dirty
          }
          _editingEditableShape = true;
          _editingShapeId = sel?.id;
          _editingShapeBeforeJson = sel?.toJson();
          _repaintAll();
          return;
        } else if (hadSelectedShape ||
            _shapesController.selectedShape != null) {
          _shapesController.selectedShape = null;
          _repaintAll();
        }
      }

      // (3) If user explicitly selected the Lasso (Select) tool in the toolbar, allow 1-finger lasso directly
      if (_currentTool is Select && !_isTempFingerLassoActive) {
        _fingerLassoDetector.reset();
        _cameraBeforeFingerLasso = null;
        _activeDrawPointer = event.pointer;
        _startToolPointerDown(worldPos, event.localPosition, null, event.kind);
        return;
      }

      // (4) Track Tap + Drag instant temporary lasso (awaits >10px drag on 2nd tap before activating).
      // Finger on a shape body/handle/filled table button blocks
      // the lasso so the table can be grabbed/detached calmly;
      // empty cell interiors still lasso text as before.
      if (stows.evoruFingerTapDragLassoEnabled.value &&
          !_shapesController.hitTestShapeForFingerLasso(
              worldPos, _camera.scale)) {
        _fingerLassoDetector.onPointerDown(
          pointerId: event.pointer,
          kind: event.kind,
          position: event.localPosition,
          timestampMs: nowMs,
          screenSize: _lastViewportSize,
          enabled: true,
          isTextEditing: false,
        );
        if (_fingerLassoDetector.isAwaitingSecondDrag) {
          _cameraBeforeFingerLasso = _camera;
        } else {
          _cameraBeforeFingerLasso = null;
        }
      }

      // (5) Default to immediate 1-finger camera pan (restored seamlessly if 2nd-tap drag activates lasso)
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
      _usingInvertedStylusEraser = true;
    }
    _startToolPointerDown(
      worldPos,
      event.localPosition,
      InfiniteAdaptiveInk.normalizeStylusPressure(event),
      event.kind,
    );
  }

  void _startToolPointerDown(
    Offset worldPos,
    Offset localPos,
    double? pressure,
    PointerDeviceKind kind,
  ) {
    _modifiedDuringGesture = false;

    // 0. Laser pointer: ephemeral overlay stroke, never saved.
    if (_currentTool is LaserPointer) {
      _isDrawingStroke = true;
      (_currentTool as LaserPointer).onDragStart(worldPos, _virtualPage, 0);
      _currentStroke = Pen.currentStroke;
      _repaintLive();
      return;
    }

    // 1. Check editable shape handles/body first when not
    //    erasing/recoloring. Select without a closed selection also
    //    goes through the controller (editor parity): otherwise a
    //    double-tap on an arrow joint with Select active never
    //    reaches the toggle and the arrow never releases. A closed
    //    selection still moves as a selection (step 2 below), and a
    //    controller miss falls through to the lasso.
    if (_currentTool is! Eraser &&
        _currentTool is! RecolorPen &&
        !(_currentTool is Select &&
            (_hitActiveSelection(_currentTool as Select, worldPos) ||
                _isRotationHandleHit(_currentTool as Select, worldPos)))) {
      final hadSelectedShape = _shapesController.selectedShape != null;
      final hit = (_shapesController
            ..mirrorHandles = stows.evoruMirrorShapeHandles.value
            ..pageBounds = null) // infinite: no hard walls
        .onPointerDown(worldPos, _camera.scale, kind,
            drawingTool: _currentTool is Pen);
      if (hit) {
        final sel = _shapesController.selectedShape;
        if (_shapesController.didToggleArrowLinkOnLastPointerDown) {
          // Double-tap disconnected/reconnected a two-piece arrow:
          // claimed above, so the stylus leaves no ink dot.
          _modifiedDuringGesture = true;
          HapticFeedback.selectionClick();
          _scheduleAutosave(); // marks dirty
        }
        _editingEditableShape = true;
        _editingShapeId = sel?.id;
        _editingShapeBeforeJson = sel?.toJson();
        _repaintAll();
        return;
      } else if (hadSelectedShape || _shapesController.selectedShape != null) {
        _shapesController.selectedShape = null;
        _repaintAll();
      }
    }

    // 2. Select (lasso)
    if (_currentTool is Select) {
      final select = _currentTool as Select;
      if (_tryStartRotateSelection(select, worldPos)) {
        return;
      }
      if (_hitActiveSelection(select, worldPos)) {
        _isMovingSelection = true;
        _lastSelectionDragLocal = localPos;
        _selectionMoveTotalDelta = Offset.zero;
        return;
      }
      select.rectangleMode = stows.evoruSelectRectangleMode.value;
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
      pen.onDragStart(
        worldPos,
        _virtualPage,
        0,
        pressure,
        coordinateScale: _camera.scale,
      );
      final stroke = Pen.currentStroke;
      if (stroke != null) {
        InfiniteAdaptiveInk.applyAdaptiveStrokeOptions(
          stroke,
          chosenSize: pen.options.size,
          zoom: _camera.scale,
          screenConstantInk: stows.evoruWhiteboardScreenConstantInk.value,
        );
      }
      _currentStroke = stroke;
      _updateHoldToSnap(worldPos);
      _repaintLive();
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    try {
      _onPointerMoveImpl(event);
    } catch (e, st) {
      _log.warning('Whiteboard pointer move failed; resetting', e, st);
      _resetTransientGestureState();
      if (mounted) setState(() {});
    }
  }

  void _onPointerMoveImpl(PointerMoveEvent event) {
    if (_ignoredTouchPointerIds.contains(event.pointer)) return;
    if (!_activePointers.containsKey(event.pointer)) return;

    if (_isStylus(event.kind)) {
      _lastStylusActivityMs = DateTime.now().millisecondsSinceEpoch;
      _palm.stylusMovedAt(_lastStylusActivityMs);
    } else if (event.kind == PointerDeviceKind.touch &&
        PalmRejection.grewIntoPalm(event, viewportSize: _lastViewportSize)) {
      // Mid-contact palm expansion: demote permanently until pointer up/cancel
      _ignoredTouchPointerIds.add(event.pointer);
      _activePointers.remove(event.pointer);
      _pointerKinds.remove(event.pointer);
      _touchDownMs.remove(event.pointer);
      _touchDownPos.remove(event.pointer);
      if (_isTwoFingerGesture && _acceptedTouchCount < 2) {
        _isTwoFingerGesture = false;
        _lastTwoFingerFocal = null;
        _lastTwoFingerSpan = null;
      }
      if (event.pointer == _activeDrawPointer) {
        _cancelActiveSinglePointerStroke();
      }
      _lastPanPos = null;
      return;
    }

    _activePointers[event.pointer] = event.localPosition;

    if (_isTwoFingerGesture && _acceptedTouchCount >= 2) {
      _handleTwoFingerMove();
      return;
    }

    if (event.pointer != _activeDrawPointer) return;

    if (_isPanningWithFinger) {
      if (event.kind == PointerDeviceKind.touch &&
          stows.evoruFingerTapDragLassoEnabled.value) {
        final action = _fingerLassoDetector.onPointerMove(
          pointerId: event.pointer,
          kind: event.kind,
          position: event.localPosition,
          timestampMs: DateTime.now().millisecondsSinceEpoch,
          enabled: true,
          isTextEditing: false,
        );
        if (action.type == FingerLassoActionType.start) {
          if (_cameraBeforeFingerLasso != null) {
            _camera = _cameraBeforeFingerLasso!;
            _cameraBeforeFingerLasso = null;
          }
          _isPanningWithFinger = false;
          _lastPanPos = null;
          _toolBeforeFingerLasso ??= _currentTool;
          _isTempFingerLassoActive = true;
          _currentTool = Select.currentSelect;
          final startWorld = _camera.screenToWorld(
            action.startPosition ?? event.localPosition,
          );
          final curWorld = _camera.screenToWorld(
            action.currentPosition ?? event.localPosition,
          );
          Select.currentSelect.rectangleMode =
              stows.evoruSelectRectangleMode.value;
          Select.currentSelect.onDragStart(startWorld, 0);
          Select.currentSelect.onDragUpdate(
            curWorld,
            minPointDistance: (2.0 / _camera.scale).clamp(0.15, 20.0),
          );
          _isDrawingStroke = true;
          _repaintAll();
          setState(() {});
          return;
        }
      }
      final prev = _lastPanPos ?? event.localPosition;
      final delta = event.localPosition - prev;
      _lastPanPos = event.localPosition;
      // Guard against absurd single-frame palm/digitizer teleports
      if (delta.distance > maxSingleFramePanPx) {
        return;
      }
      _camera = _camera.panBy(delta);
      _repaintAll();
      return;
    }

    final worldPos = _camera.screenToWorld(event.localPosition);

    if (_editingEditableShape) {
      _shapesController.onPointerMove(worldPos, _camera.scale);
      _modifiedDuringGesture = true;
      // Zero dry-layer repaint per move: the dragged shape + its linked
      // partner are skipped by the dry painter while editing and painted
      // by the live painter. Dry repaints once on down (drop them) and
      // once on up/cancel (take them back at their final position).
      _repaintLive();
      return;
    }

    if (_isRotatingSelection && _currentTool is Select) {
      final select = _currentTool as Select;
      final pivot = _rotatePivot!;
      final ang = math.atan2(worldPos.dy - pivot.dy, worldPos.dx - pivot.dx);
      var total = ang - _rotateStartAngle;
      while (total > math.pi) { total -= 2 * math.pi; }
      while (total < -math.pi) { total += 2 * math.pi; }
      total = Select.snapRotationAngle(total);
      final delta = total - _rotateAppliedAngle;
      if (delta != 0) {
        // Update spatial grid around rotated strokes.
        final dirty = <(int, int)>{};
        for (final stroke in select.selectResult.strokes) {
          final oldCell = _spatialGrid.remove(stroke);
          if (oldCell != null) dirty.add(oldCell);
        }
        Select.applyRotation(select.selectResult, pivot, delta);
        for (final stroke in select.selectResult.strokes) {
          final newCell = _spatialGrid.add(stroke);
          if (newCell != null) dirty.add(newCell);
        }
        _pictureCache.invalidateCells(dirty);
        _rotateAppliedAngle = total;
        _modifiedDuringGesture = true;
      }
      _repaintAll();
      return;
    }

    if (_isMovingSelection && _currentTool is Select) {
      final select = _currentTool as Select;
      final prevLocal = _lastSelectionDragLocal ?? event.localPosition;
      final localDelta = event.localPosition - prevLocal;
      _lastSelectionDragLocal = event.localPosition;
      final delta = localDelta / _camera.scale;
      if (delta == Offset.zero) return;
      _selectionMoveTotalDelta += delta;
      for (final s in select.selectResult.strokes) {
        final dirty = <(int, int)>{};
        final oldCell = _spatialGrid.remove(s);
        if (oldCell != null) dirty.add(oldCell);
        s.shift(delta);
        final newCell = _spatialGrid.add(s);
        if (newCell != null) dirty.add(newCell);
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
      (_currentTool as Select).onDragUpdate(
        worldPos,
        minPointDistance: (2.0 / _camera.scale).clamp(0.15, 20.0),
      );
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

    if (_currentTool is LaserPointer && _currentStroke != null) {
      (_currentTool as LaserPointer).onDragUpdate(worldPos);
      _currentStroke = Pen.currentStroke;
      _repaintLive();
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
        InfiniteAdaptiveInk.normalizeStylusPressure(event),
        coordinateScale: _camera.scale,
      );
      _currentStroke = Pen.currentStroke;
      _updateHoldToSnap(worldPos);
      // Zero dry-layer repaint while writing!
      _repaintLive();
    }
  }

  void _onPointerUpOrCancel(PointerEvent event) {
    try {
      _onPointerUpOrCancelImpl(event);
    } catch (e, st) {
      _log.warning('Whiteboard pointer up/cancel failed; resetting', e, st);
      _resetTransientGestureState();
      if (mounted) {
        setState(() {});
        _scheduleAutosave();
      }
    } finally {
      // No transient flag may survive the last pointer leaving, even
      // on an early return above. A finished temp-lasso selection is
      // not transient, so it is deliberately not cleared here.
      if (_activePointers.isEmpty &&
          (_editingEditableShape ||
              _isRotatingSelection ||
              _isMovingSelection ||
              _isPanningWithFinger ||
              _isDrawingStroke ||
              _activeDrawPointer != null)) {
        _resetTransientGestureState();
      }
      if (_activePointers.isEmpty) {
        _isDrawingStroke = false;
        if (_currentStroke == null && _currentTool is! LaserPointer) {
          Pen.currentStroke = null;
        } else if (_currentStroke != null && _activeDrawPointer == null) {
          // Orphaned live stroke after a cancel/early return: no
          // pointer owns it and it never entered _strokes, so it
          // would paint forever and the eraser could not reach it.
          _currentStroke = null;
          Pen.currentStroke = null;
          _repaintLive();
        }
      }
    }
  }

  void _onPointerUpOrCancelImpl(PointerEvent event) {
    final isCancel = event is PointerCancelEvent;
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    if (_ignoredTouchPointerIds.remove(event.pointer)) {
      return;
    }

    if (_isStylus(event.kind)) {
      _lastStylusActivityMs = nowMs;
      _palm.stylusUpAt(nowMs);
    }
    _touchDownMs.remove(event.pointer);
    _touchDownPos.remove(event.pointer);

    if (!_activePointers.containsKey(event.pointer) &&
        event.pointer != _activeDrawPointer) {
      if (event.kind == PointerDeviceKind.touch) {
        if (isCancel) {
          _fingerLassoDetector.onPointerCancel(
            pointerId: event.pointer,
            kind: event.kind,
            timestampMs: nowMs,
          );
        } else {
          _fingerLassoDetector.onPointerUp(
            pointerId: event.pointer,
            kind: event.kind,
            position: event.localPosition,
            timestampMs: nowMs,
            enabled: stows.evoruFingerTapDragLassoEnabled.value,
            isTextEditing: false,
          );
        }
      }
      return;
    }
    _activePointers.remove(event.pointer);
    _pointerKinds.remove(event.pointer);

    if (_isTwoFingerGesture) {
      if (event.kind == PointerDeviceKind.touch) {
        if (isCancel) {
          _fingerLassoDetector.onPointerCancel(
            pointerId: event.pointer,
            kind: event.kind,
            timestampMs: nowMs,
          );
        } else {
          _fingerLassoDetector.onPointerUp(
            pointerId: event.pointer,
            kind: event.kind,
            position: event.localPosition,
            timestampMs: nowMs,
            enabled: stows.evoruFingerTapDragLassoEnabled.value,
            isTextEditing: false,
          );
        }
      }
      if (_acceptedTouchCount < 2) {
        _isTwoFingerGesture = false;
        _lastTwoFingerFocal = null;
        _lastTwoFingerSpan = null;
        _lastPanPos = null;
        if (_activePointers.isEmpty) {
          _fingerLassoDetector.reset();
        }
        if (_pictureCache.maybeInvalidateOnZoomEnd(_camera.scale)) {
          _repaintDry();
        }
        _scheduleAutosave();
      } else {
        _updateTwoFingerBaseline();
      }
      return;
    }

    if (event.pointer != _activeDrawPointer) {
      if (event.kind == PointerDeviceKind.touch) {
        if (isCancel) {
          _fingerLassoDetector.onPointerCancel(
            pointerId: event.pointer,
            kind: event.kind,
            timestampMs: nowMs,
          );
        } else {
          _fingerLassoDetector.onPointerUp(
            pointerId: event.pointer,
            kind: event.kind,
            position: event.localPosition,
            timestampMs: nowMs,
            enabled: stows.evoruFingerTapDragLassoEnabled.value,
            isTextEditing: false,
          );
        }
      }
      if (_activePointers.isEmpty && _activeDrawPointer == null) {
        _resetTransientGestureState();
      }
      return;
    }
    _activeDrawPointer = null;
    _lastCapturedWorldPos = null;
    _cancelHoldToSnap();

    if (_isStylus(event.kind)) {
      _fingerLassoDetector.recordStylusActivity(nowMs);
    } else if (event.kind == PointerDeviceKind.touch) {
      if (isCancel) {
        _fingerLassoDetector.onPointerCancel(
          pointerId: event.pointer,
          kind: event.kind,
          timestampMs: nowMs,
        );
      } else {
        _fingerLassoDetector.onPointerUp(
          pointerId: event.pointer,
          kind: event.kind,
          position: event.localPosition,
          timestampMs: nowMs,
          enabled: stows.evoruFingerTapDragLassoEnabled.value,
          isTextEditing: false,
        );
      }
    }
    _cameraBeforeFingerLasso = null;

    if (isCancel) {
      _cancelActiveSinglePointerStroke();
      if (_currentTool is Select && !(_currentTool as Select).doneSelecting) {
        (_currentTool as Select).unselect();
        _restoreToolAfterTempFingerLasso();
      }
      if (_activePointers.isEmpty) {
        _fingerLassoDetector.reset();
      }
      _repaintAll();
      setState(() {});
      return;
    }

    if (_isPanningWithFinger) {
      _isPanningWithFinger = false;
      _lastPanPos = null;
      _scheduleAutosave();
      return;
    }

    _isDrawingStroke = false;

    if (_editingEditableShape) {
      final delta = _shapesController.onPointerUp();
      _editingEditableShape = false;
      final shapeId = _editingShapeId;
      final beforeJson = _editingShapeBeforeJson;
      _editingShapeId = null;
      _editingShapeBeforeJson = null;
      if ((_modifiedDuringGesture && shapeId != null && beforeJson != null) ||
          delta != null) {
        final id = delta?.id ?? shapeId!;
        final bJson = delta?.beforeJson ?? beforeJson!;
        EditableShape? currentShape;
        for (final s in _shapesController.shapes) {
          if (s.id == id) {
            currentShape = s;
            break;
          }
        }
        final afterJson = delta?.afterJson ?? currentShape?.toJson();
        if (afterJson != null) {
          final mainOp = ModifyShapeOp(
            shapeId: id,
            beforeJson: bJson,
            afterJson: afterJson,
          );
          _history.record(
            (delta?.extraEdits.isEmpty ?? true)
                ? mainOp
                : CompositeOp([
                    mainOp,
                    for (final e in delta!.extraEdits)
                      ModifyShapeOp(
                        shapeId: e.id,
                        beforeJson: e.beforeJson,
                        afterJson: e.afterJson,
                      ),
                  ]),
          );
          _dirty = true;
          _scheduleAutosave();
        }
      }
      _repaintAll();
      setState(() {});
      return;
    }

    if (_isRotatingSelection) {
      _isRotatingSelection = false;
      if (_currentTool is Select) {
        final select = _currentTool as Select;
        select.isRotatingSelection = false;
        // Release: replace the rotated-diamond outline with the
        // clean axis-aligned box around the rotated content.
        Select.rebuildSelectionPath(select.selectResult, _camera.scale);
      }
      if (_modifiedDuringGesture &&
          _rotateAppliedAngle != 0 &&
          _rotatePivot != null &&
          _currentTool is Select) {
        final sel = (_currentTool as Select).selectResult;
        _history.record(
          RotateItemsOp(
            strokes: List<Stroke>.from(sel.strokes),
            shapes: List<EditableShape>.from(sel.shapes),
            pivot: _rotatePivot!,
            angleRad: _rotateAppliedAngle,
          ),
        );
        _scheduleAutosave();
      }
      _rotatePivot = null;
      _rotateAppliedAngle = 0;
      _repaintAll();
      setState(() {});
      return;
    }

    if (_isMovingSelection) {
      _isMovingSelection = false;
      _lastSelectionDragLocal = null;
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
      final endWorld = _camera.screenToWorld(event.localPosition);
      select.onDragUpdate(
        endWorld,
        minPointDistance: (2.0 / _camera.scale).clamp(0.15, 20.0),
      );
      final pad = 64.0 / _camera.scale;
      final lassoBounds = select.selectResult.path.getBounds().inflate(pad);
      final candidates = _spatialGrid.queryRect(lassoBounds);
      select.onDragEnd(candidates, const [], _shapesController, _camera.scale);
      if (select.selectResult.isEmpty) {
        select.unselect();
        _restoreToolAfterTempFingerLasso();
        _isDrawingStroke = false;
        _isMovingSelection = false;
        _lastSelectionDragLocal = null;
        _selectionMoveTotalDelta = Offset.zero;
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
      if ((_usingInvertedStylusEraser || stows.disableEraserAfterUse.value) &&
          _currentTool is Eraser) {
        _usingInvertedStylusEraser = false;
        _currentTool = _lastNonEraserTool;
      }
      _repaintAll();
      setState(() {});
      return;
    }

    if (_currentTool is RecolorPen) {
      final changes = (_currentTool as RecolorPen).finishDrag();
      _lastRecolorWorld = null;
      if (changes.strokes.isNotEmpty || changes.shapes.isNotEmpty) {
        _history.record(
          RecolorItemsOp(
            strokeChanges: [
              for (final e in changes.strokes.entries)
                (
                  stroke: e.key,
                  oldColor: e.value.previous,
                  newColor: e.value.current,
                ),
            ],
            shapeChanges: [
              for (final e in changes.shapes.entries)
                (
                  shape: e.key,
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

    if (_currentTool is LaserPointer) {
      // Fade out over the canvas; not committed, no history, no save.
      final finishedLaser = (_currentTool as LaserPointer).onDragEnd(
        () {
          if (mounted) _repaintLive();
        },
        (stroke) {
          _laserStrokes.remove(stroke);
          if (mounted) _repaintLive();
        },
      );
      if (finishedLaser != null) _laserStrokes.add(finishedLaser);
      _currentStroke = null;
      _repaintLive();
      return;
    }

    if (_currentTool is Pen) {
      final pen = _currentTool as Pen;
      final endWorld = _camera.screenToWorld(event.localPosition);
      if (_currentStroke != null &&
          (_lastCapturedWorldPos == null ||
              (endWorld - _lastCapturedWorldPos!).distance > 1e-4)) {
        pen.onDragUpdate(
          endWorld,
          InfiniteAdaptiveInk.normalizeStylusPressure(event),
          coordinateScale: _camera.scale,
        );
      }
      final finished = pen.onDragEnd();
      if (finished != null && !finished.isEmpty) {
        // Geometric Scribble-to-Erase ("tachar para borrar") on pen-up before committing
        if (stows.evoruMicroGesturesEnabled.value &&
            pen is! Highlighter &&
            pen is! ShapePen &&
            (_strokes.isNotEmpty || _shapesController.shapes.isNotEmpty)) {
          final rawWorldPts = pen.lastRawGesturePoints.length >= 4
              ? List<Offset>.from(pen.lastRawGesturePoints)
              : finished.rawCenterPoints;
          if (_tryApplyScribbleToErase(finished, rawWorldPts)) {
            return;
          }
        }

        InfiniteAdaptiveInk.safeOptimiseStrokePoints(
          finished,
          zoom: _camera.scale,
        );
        finished.markPolygonNeedsUpdating();

        // Auto-shapes on lift
        if (stows.evoruAutoShapeOnLift.value &&
            pen is! Highlighter &&
            pen is! ShapePen) {
          finished.finishedAt ??= DateTime.now();
          if (_trySnapMultiStrokeCanonicalArrow(finished)) {
            return;
          }
          DetectedShape? detected;
          try {
            detected = ShapeRecognizer.recognizeOnLift(
              finished.rawCenterPoints,
              enabled: true,
              scale: _camera.scale,
              // Finger only: kind decides, never pressure (a finger
              // can report pressure and a stylus can report none).
              isTouch: event.kind == PointerDeviceKind.touch,
            );
          } catch (_) {
            detected = null;
          }
          // Safety net for the whole conversion (see editor):
          // on any failure fall through to committing the raw
          // stroke, which clears _currentStroke and repaints
          // live, instead of leaving an unerasable ghost.
          EditableShape? addedShape;
          try {
            if (detected != null) {
              var shape = _buildEditableShapeFromDetected(detected, finished);
              _shapesController.canonicalArrowMold =
                  stows.evoruCanonicalArrowMold.value;
              if (shape is EditableLine) {
                final merged = _shapesController.tryMergeContinuationLine(
                  shape,
                  snapRadius: 28.0 / _camera.scale,
                );
                if (merged != null) {
                  final (mergedLine, beforeJson) = merged;
                  _shapesController.selectedShape = mergedLine;
                  _history.record(
                    ModifyShapeOp(
                      shapeId: mergedLine.id,
                      beforeJson: beforeJson,
                      afterJson: mergedLine.toJson(),
                    ),
                  );
                  _dirty = true;
                  _currentStroke = null;
                  _repaintAll();
                  HapticFeedback.selectionClick();
                  setState(() {});
                  _scheduleAutosave();
                  return;
                }
              }
              _shapesController.snapNewShapeToNeighbors(
                shape,
                snapRadius: 28.0 / _camera.scale,
              );
              final snapSideEffects = List<ShapeEditDelta>.of(
                _shapesController.lastSnapSideEffects,
              );
              final (connectedShape, removedParabola) =
                  _maybeConnectParabola(shape);
              shape = connectedShape;
              final added = addedShape = _shapesController.addShape(shape);
              final isUnlinkedPiece = (added is EditableChevron ||
                      (added is EditableLine && !added.isArrow)) &&
                  added.linkId == null;
              _shapesController.selectedShape = isUnlinkedPiece ? null : added;
              final ops = <WhiteboardOp>[
                if (removedParabola != null) RemoveShapesOp([removedParabola]),
                for (final e in snapSideEffects)
                  ModifyShapeOp(
                    shapeId: e.id,
                    beforeJson: e.beforeJson,
                    afterJson: e.afterJson,
                  ),
                AddShapeOp(shape),
              ];
              _history.record(ops.length == 1 ? ops.first : CompositeOp(ops));
              _dirty = true;
              _repaintDry();
              _currentStroke = null;
              _repaintLive();
              HapticFeedback.selectionClick();
              setState(() {});
              _scheduleAutosave();
              return;
            }
          } catch (_) {
            if (addedShape != null) {
              _shapesController.removeById(addedShape.id);
            }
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

  /// Checks if [finished] completes a 2-stroke (shaft + V-head) or 3-stroke
  /// (shaft + wing1 + wing2) arrow with recent strokes or recent [EditableLine]s,
  /// replacing them with the two connected pieces of an arrow: the '<'
  /// exactly as drawn by default, or the canonical symmetric mold when
  /// `evoruCanonicalArrowMold` is on.
  bool _trySnapMultiStrokeCanonicalArrow(Stroke finished) {
    final finishedPts = finished.rawCenterPoints;
    if (finishedPts.length < 2) return false;

    // 1. Try matching against the last 1–2 regular strokes
    if (_strokes.isNotEmpty) {
      final recentCount = math.min(2, _strokes.length);
      final recentStrokes = _strokes.sublist(_strokes.length - recentCount);
      final match = ShapeRecognizer.tryRecognizeMultiStrokeArrow(
        [
          for (final s in recentStrokes) s.rawCenterPoints,
          finishedPts,
        ],
        scale: _camera.scale,
        strokeTimes: [
          for (final s in recentStrokes) s.finishedAt,
          finished.finishedAt,
        ],
      );
      if (match != null) {
        final consumePrev = match.consumedStrokeCount - 1;
        final removed = _strokes.sublist(_strokes.length - consumePrev);
        final dirtyCells = <(int, int)>{};
        for (final s in removed) {
          _strokes.remove(s);
          final c = _spatialGrid.remove(s);
          if (c != null) dirtyCells.add(c);
        }
        _shapesController.canonicalArrowMold =
            stows.evoruCanonicalArrowMold.value;
        final (shaft, head) = _shapesController.addMultiStrokeArrow(
          match,
          id: 'inf_shape_${DateTime.now().microsecondsSinceEpoch}_${++_nextShapeId}',
          color: finished.color,
          strokeWidth: finished.options.size,
          squareCaps: stows.evoruSquareLineCaps.value,
        );
        _pictureCache.invalidateCells(dirtyCells);
        _history.record(
          CompositeOp([
            RemoveStrokesOp(removed),
            // Both pieces, so redo restores shaft and head.
            AddShapeOp(shaft),
            AddShapeOp(head),
          ]),
        );
        _dirty = true;
        _repaintDry();
        _currentStroke = null;
        _repaintLive();
        HapticFeedback.selectionClick();
        setState(() {});
        _scheduleAutosave();
        return true;
      }
    }

    // 2. Try matching against recent EditableLines (when shaft/wing1 auto-snapped to EditableLine)
    final shapes = _shapesController.shapes;
    if (shapes.isNotEmpty) {
      final recentCount = math.min(2, shapes.length);
      final recentShapes = shapes.sublist(shapes.length - recentCount);
      final linePolylines = <List<Offset>>[];
      final lineRefs = <EditableShape>[];
      for (final sh in recentShapes) {
        if (sh is EditableLine && !sh.isArrow) {
          linePolylines.add([sh.start, sh.end]);
          lineRefs.add(sh);
        } else if (sh is EditableChevron) {
          linePolylines.add([sh.arm1, sh.tip, sh.arm2]);
          lineRefs.add(sh);
        }
      }
      if (linePolylines.isNotEmpty) {
        final match = ShapeRecognizer.tryRecognizeMultiStrokeArrow(
          [...linePolylines, finishedPts],
          scale: _camera.scale,
          strokeTimes: [
            for (final sh in lineRefs) sh.createdAt,
            finished.finishedAt,
          ],
        );
        if (match != null) {
          final consumePrev = match.consumedStrokeCount - 1;
          final removedShapes = lineRefs.sublist(lineRefs.length - consumePrev);
          for (final sh in removedShapes) {
            _shapesController.removeById(sh.id);
          }
          _shapesController.canonicalArrowMold =
              stows.evoruCanonicalArrowMold.value;
          final (shaft, head) = _shapesController.addMultiStrokeArrow(
            match,
            id: 'inf_shape_${DateTime.now().microsecondsSinceEpoch}_${++_nextShapeId}',
            color: finished.color,
            strokeWidth: finished.options.size,
            squareCaps: stows.evoruSquareLineCaps.value,
          );
          _history.record(
            CompositeOp([
              RemoveShapesOp(removedShapes),
              // Both pieces, so redo restores shaft and head.
              AddShapeOp(shaft),
              AddShapeOp(head),
            ]),
          );
          _dirty = true;
          _repaintDry();
          _currentStroke = null;
          _repaintLive();
          HapticFeedback.selectionClick();
          setState(() {});
          _scheduleAutosave();
          return true;
        }
      }
    }

    return false;
  }

  /// Evaluates [finished] against overlapping spatial-grid cells (+ overflow strokes
  /// and culled editable shapes) in screen-normalized coordinates so thresholds
  /// (`diag >= 6`, `pathLen >= 12`, `contactTol`, `hyst`) behave identically from
  /// `10%` to `1000%` zoom (both `evoruWhiteboardScreenConstantInk` ON and OFF).
  bool _tryApplyScribbleToErase(Stroke finished, List<Offset> rawWorldPts) {
    if (rawWorldPts.length < 4) return false;
    final scale = _camera.scale.clamp(
      InfiniteCamera.minScale,
      InfiniteCamera.maxScale,
    );
    final queryMarginWorld = math.max(finished.options.size * 1.5, 24.0 / scale);
    final queryRect = finished.fastBounds.inflate(queryMarginWorld);
    final candidateStrokes = _spatialGrid.queryRect(queryRect);
    final candidateShapes = InfiniteWhiteboardCulling.cullShapes(
      _shapesController.shapes,
      queryRect,
    );
    if (candidateStrokes.isEmpty && candidateShapes.isEmpty) return false;

    final origin = queryRect.topLeft;
    Offset toScreenNorm(Offset w) => Offset(
      (w.dx - origin.dx) * scale,
      (w.dy - origin.dy) * scale,
    );
    Rect rectToScreenNorm(Rect r) => Rect.fromLTRB(
      (r.left - origin.dx) * scale,
      (r.top - origin.dy) * scale,
      (r.right - origin.dx) * scale,
      (r.bottom - origin.dy) * scale,
    );

    final scratchScreenPts = [
      for (final p in rawWorldPts) toScreenNorm(p),
    ];
    final existingPolylines = <List<Offset>>[
      for (final s in candidateStrokes)
        [
          for (final p in ((s is CircleStroke || s is RectangleStroke)
              ? s.lowQualityPolygon
              : s.rawCenterPoints))
            toScreenNorm(p),
        ],
    ];
    final existingBounds = <Rect>[
      for (final s in candidateStrokes)
        rectToScreenNorm(InfiniteSpatialGrid.strokeWorldBounds(s)),
    ];
    final existingWidths = <double>[
      for (final s in candidateStrokes)
        (s.options.size * scale).clamp(1.0, 40.0),
    ];

    final scaledShapes = <EditableShape>[];
    final scaledToOriginalShape = <String, EditableShape>{};
    for (final sh in candidateShapes) {
      final copy = sh.clone();
      copy.translate(-origin);
      copy.scaleAround(Offset.zero, scale, scale);
      copy.strokeWidth = (sh.strokeWidth * scale).clamp(1.0, 40.0);
      scaledShapes.add(copy);
      scaledToOriginalShape[copy.id] = sh;
    }

    final res = GestureEraser.evaluate(
      scratchRawPoints: scratchScreenPts,
      existingStrokePolylines: existingPolylines,
      existingStrokeBounds: existingBounds,
      existingShapes: scaledShapes,
      scratchStrokeWidth: (finished.options.size * scale).clamp(1.0, 40.0),
      existingStrokeWidths: existingWidths,
      sensitivity: stows.evoruScribbleSensitivity.value,
    );

    if (!res.isScratch) return false;

    final erasedStrokes = <Stroke>[
      for (final idx in res.hitStrokeIndices) candidateStrokes[idx],
    ];
    final shapesBefore = List<EditableShape>.of(_shapesController.shapes);
    for (final hitScaled in res.hitShapes) {
      final orig = scaledToOriginalShape[hitScaled.id];
      if (orig != null) {
        _shapesController.removeById(orig.id);
      }
    }
    final remainingIds = {for (final s in _shapesController.shapes) s.id};
    final erasedShapes = <EditableShape>[
      for (final s in shapesBefore)
        if (!remainingIds.contains(s.id)) s,
    ];

    if (erasedStrokes.isEmpty && erasedShapes.isEmpty) return false;

    final dirtyCells = <(int, int)>{};
    for (final s in erasedStrokes) {
      _strokes.remove(s);
      final cell = _spatialGrid.remove(s);
      if (cell != null) dirtyCells.add(cell);
    }
    if (dirtyCells.isNotEmpty) {
      _pictureCache.invalidateCells(dirtyCells);
    }

    final ops = <WhiteboardOp>[
      if (erasedStrokes.isNotEmpty) RemoveStrokesOp(erasedStrokes),
      if (erasedShapes.isNotEmpty) RemoveShapesOp(erasedShapes),
    ];
    _history.record(ops.length == 1 ? ops.first : CompositeOp(ops));

    _dirty = true;
    _repaintDry();
    _currentStroke = null;
    _repaintLive();
    HapticFeedback.lightImpact();
    setState(() {});
    _scheduleAutosave();
    return true;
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

    final midWorld = Offset.lerp(fromWorld, toWorld, 0.5)!;
    final erasedShapes = _shapesController.eraseAlongPoints(
      [fromWorld, midWorld, toWorld],
      worldRadius,
    );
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
    // Shapes live outside the stroke spatial grid: a shape-only area
    // must still recolor (this early return was why parabolas etc.
    // never painted on the whiteboard).
    final prevColors = <Stroke, Color>{
      for (final s in candidates) s: s.color,
    };
    final changed = recolor.recolorAt(
      toWorld,
      candidates,
      previousPosition: fromWorld,
      radiusOverride: worldRadius,
      shapes: _shapesController.shapes,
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
    if (_currentStroke != null || Pen.currentStroke is LaserStroke) {
      _currentStroke = null;
      Pen.currentStroke = null;
    }
    if (_isMovingSelection &&
        _modifiedDuringGesture &&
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
    if (_isRotatingSelection) {
      // Cancel mid-rotation finishes like a release: record the
      // rotation already applied, rebuild the clean axis-aligned
      // outline (never leave the diamond), and clear the flags —
      // previously the rotating flag leaked into the next gesture.
      _isRotatingSelection = false;
      if (_currentTool is Select) {
        final select = _currentTool as Select;
        select.isRotatingSelection = false;
        Select.rebuildSelectionPath(select.selectResult, _camera.scale);
        if (_modifiedDuringGesture &&
            _rotateAppliedAngle != 0 &&
            _rotatePivot != null) {
          final sel = select.selectResult;
          _history.record(
            RotateItemsOp(
              strokes: List<Stroke>.from(sel.strokes),
              shapes: List<EditableShape>.from(sel.shapes),
              pivot: _rotatePivot!,
              angleRad: _rotateAppliedAngle,
            ),
          );
          _scheduleAutosave();
        }
      }
      _rotatePivot = null;
      _rotateAppliedAngle = 0;
    }
    if (_currentTool is Select && !(_currentTool as Select).doneSelecting) {
      (_currentTool as Select).unselect();
      _restoreToolAfterTempFingerLasso();
    }
    _activeDrawPointer = null;
    _lastCapturedWorldPos = null;
    _isDrawingStroke = false;
    _isPanningWithFinger = false;
    _lastPanPos = null;
    _isMovingSelection = false;
    _isRotatingSelection = false;
    Select.currentSelect.isRotatingSelection = false;
    _rotatePivot = null;
    _rotateAppliedAngle = 0;
    _lastSelectionDragLocal = null;
    _selectionMoveTotalDelta = Offset.zero;
    _lastRecolorWorld = null;
    if (_currentTool is RecolorPen) {
      final recolor = _currentTool as RecolorPen;
      if (recolor.hasPendingChanges) {
        recolor.cancelDrag();
        _pictureCache.invalidateAll();
        _repaintDry();
      }
    }
    if (_currentTool is Eraser) {
      _commitCancelledEraserIfNeeded();
    } else {
      _gestureErasedStrokes.clear();
      _gestureErasedShapes.clear();
    }
    if (_usingInvertedStylusEraser) {
      _usingInvertedStylusEraser = false;
      _currentTool = _lastNonEraserTool;
    }
    _modifiedDuringGesture = false;
    LaserPointer.isDrawing = false;
    final wasEditingShape = _editingEditableShape;
    if (_editingEditableShape) {
      // Clear the controller's drag state and revert in-place edits so a
      // canceled drag cannot leak half-mutated geometry or skip undo history.
      final delta = _shapesController.onPointerUp();
      if (delta != null) {
        _shapesController.replaceFromJson(delta.beforeJson);
        for (final e in delta.extraEdits) {
          _shapesController.replaceFromJson(e.beforeJson);
        }
      } else if (_editingShapeBeforeJson != null) {
        _shapesController.replaceFromJson(_editingShapeBeforeJson!);
      }
      _editingEditableShape = false;
      _editingShapeId = null;
      _editingShapeBeforeJson = null;
    }
    _cameraBeforeFingerLasso = null;
    _eraserCursorWorld = null;
    // Single dry repaint on cancel: the dry layer skipped the dragged
    // shape + partner during the drag and must take them back.
    if (wasEditingShape) _repaintDry();
    _repaintLive();
  }

  void _updateTwoFingerBaseline() {
    final pts = _acceptedTouchPositions();
    if (pts.length < 2) {
      _lastTwoFingerFocal = null;
      _lastTwoFingerSpan = null;
      return;
    }
    _lastTwoFingerFocal = (pts[0] + pts[1]) * 0.5;
    _lastTwoFingerSpan = (pts[0] - pts[1]).distance.clamp(1.0, 1e9);
  }

  void _handleTwoFingerMove() {
    final pts = _acceptedTouchPositions();
    if (pts.length < 2) return;
    final focal = (pts[0] + pts[1]) * 0.5;
    final span = (pts[0] - pts[1]).distance.clamp(1.0, 1e9);
    final prevFocal = _lastTwoFingerFocal ?? focal;
    final prevSpan = _lastTwoFingerSpan ?? span;
    final panDelta = focal - prevFocal;

    _lastTwoFingerFocal = focal;
    _lastTwoFingerSpan = span;

    // Guard against absurd single-frame focal jumps from palm/digitizer glitches
    if (panDelta.distance > maxSingleFramePanPx) {
      return;
    }

    double scaleFactor = 1.0;
    if (prevSpan >= minPinchSpanPx && span >= minPinchSpanPx) {
      scaleFactor = (span / prevSpan).clamp(
        1.0 / maxSingleFrameScaleRatio,
        maxSingleFrameScaleRatio,
      );
    }

    _camera = _camera.zoomAtFocalPoint(
      nextScale: _camera.scale * scaleFactor,
      focalScreen: focal,
      panDelta: panDelta,
      zoomLocked: stows.lastZoomLock.value,
    );
    widget.zoomNotifier.value = _camera.scale;
    _repaintAll();
  }

  Future<void> _copySelection() async {
    if (_currentTool is! Select) return;
    final select = _currentTool as Select;
    if (!select.doneSelecting || select.selectResult.isEmpty) return;

    final status = await EvoruClipboard.instance.copy(
      strokes: select.selectResult.strokes,
      shapes: select.selectResult.shapes,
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

  void _pasteFromClipboard() {
    if (EvoruClipboard.instance.isEmpty) return;
    final targetCenter = _lastViewportSize.isEmpty
        ? Offset.zero
        : _camera.visibleWorldCenter(_lastViewportSize);
    final pasted = EvoruClipboard.instance.materialize(
      targetCenter: targetCenter,
      pageIndex: 0,
      page: InfiniteWhiteboardDocument.virtualPage,
      includeImages: false,
    );
    if (pasted == null) return;

    if (pasted.skippedImageCount > 0 && mounted) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(EvoruExtraStrings.clipboardSkippedImagesWhiteboard),
          ),
        );
    }
    if (pasted.isEmpty) return;

    for (final s in pasted.strokes) {
      _strokes.add(s);
      final cell = _spatialGrid.add(s);
      if (cell != null) _pictureCache.invalidateCell(cell);
    }
    for (final sh in pasted.shapes) {
      _shapesController.addShape(sh);
    }

    final ops = <WhiteboardOp>[
      if (pasted.strokes.isNotEmpty) AddStrokesOp(pasted.strokes),
      for (final sh in pasted.shapes) AddShapeOp(sh),
    ];
    if (ops.isNotEmpty) {
      _history.record(ops.length == 1 ? ops.first : CompositeOp(ops));
    }

    final select = Select.currentSelect;
    _currentTool = select;
    select.doneSelecting = true;
    select.isResizeMode = false;
    select.isRotatingSelection = false;
    select.selectResult = SelectResult(
      pageIndex: 0,
      strokes: pasted.strokes,
      images: const [],
      shapes: pasted.shapes,
      path: Path(),
      pageIndexStart: 0,
    );
    Select.rebuildSelectionPath(
      select.selectResult,
      _camera.scale.clamp(InfiniteCamera.minScale, InfiniteCamera.maxScale),
    );

    _repaintAll();
    setState(() {});
    _scheduleAutosave();
  }

  void _duplicateSelection() {
    if (_currentTool is! Select) return;
    final select = _currentTool as Select;
    if (!select.doneSelecting || select.selectResult.isEmpty) return;

    final safeScale = _camera.scale.clamp(
      InfiniteCamera.minScale,
      InfiniteCamera.maxScale,
    );
    final offset = Offset(24.0 / safeScale, -24.0 / safeScale);
    final dupStrokes = [
      for (final s in select.selectResult.strokes) s.copy()..shift(offset),
    ];
    final dupShapes = EditableShapesController.cloneShapesWithFreshIds(
      select.selectResult.shapes,
      offset: offset,
      prefix: 'dup',
    );
    for (final copy in dupShapes) {
      _shapesController.addShape(copy);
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
    final shapesBefore = List<EditableShape>.of(_shapesController.shapes);

    for (final s in removedStrokes) {
      _strokes.remove(s);
      final cell = _spatialGrid.remove(s);
      if (cell != null) _pictureCache.invalidateCell(cell);
    }
    for (final sh in select.selectResult.shapes) {
      _shapesController.removeById(sh.id);
    }
    final remainingIds = {for (final s in _shapesController.shapes) s.id};
    final removedShapes = <EditableShape>[
      for (final s in shapesBefore)
        if (!remainingIds.contains(s.id)) s,
    ];

    final ops = <WhiteboardOp>[
      if (removedStrokes.isNotEmpty) RemoveStrokesOp(removedStrokes),
      if (removedShapes.isNotEmpty) RemoveShapesOp(removedShapes),
    ];
    if (ops.isNotEmpty) {
      _history.record(ops.length == 1 ? ops.first : CompositeOp(ops));
    }

    select.unselect();
    _restoreToolAfterTempFingerLasso();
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
    Select.currentSelect.unselect();
    WidgetsBinding.instance.removeObserver(this);
    DynamicMaterialApp.removeFullscreenListener(_onFullscreenChanged);
    _cancelHoldToSnap();
    _laserStrokes.clear();
    _lenovoStylusController?.dispose();
    StylusButtonService.instance.detach(_onStylusKeyEvent);
    flushSave();
    _pictureCache.dispose();
    _shapesController.dispose();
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
        enableSelectModeMenu: true,
        setTool: (tool) {
          if (tool is Select) {
            // Promote any active temporary finger-lasso selection instead of
            // discarding it inside _resetTransientGestureState().
            _toolBeforeFingerLasso = null;
            _isTempFingerLassoActive = false;
          }
          _resetTransientGestureState();
          _lastStylusActivityMs = -1000000;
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
        paste: _pasteFromClipboard,
        copySelection: _copySelection,
        duplicateSelection: _duplicateSelection,
        deleteSelection: _deleteSelection,
        exportAsSba: null,
        exportAsPdf: null,
        exportAsPng: null,
        showExport: false,
        showPhoto: false,
        showText: false,
        showPaste: true,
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
              final nextScale = _camera.scale;
              if (widget.zoomNotifier.value != nextScale) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) widget.zoomNotifier.value = nextScale;
                });
              }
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
              _palm.stylusHoverAt(false, DateTime.now().millisecondsSinceEpoch);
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
                if (_isStylus(event.kind)) {
                  final nowMs = DateTime.now().millisecondsSinceEpoch;
                  _palm.stylusHoverAt(!event.synthesized, nowMs);
                  if (!event.synthesized) {
                    _lastStylusActivityMs = nowMs;
                  }
                  if (stows.evoruFingerTapDragLassoEnabled.value) {
                    _fingerLassoDetector.setStylusHovering(
                      !event.synthesized,
                      nowMs,
                    );
                  }
                }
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
                        isEditingShape: () => _editingEditableShape,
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
                        getLaserStrokes: () => _laserStrokes,
                        getCurrentSelection: () {
                          if (_currentTool is! Select) return null;
                          final res = (_currentTool as Select).selectResult;
                          return res.pageIndex == -1 ? null : res;
                        },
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
                    PositionedDirectional(
                      top: (isFullscreen ? MediaQuery.paddingOf(context).top : 0) + 8,
                      end: 12,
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
                                  t.evoru.editor.showToolbarLabel,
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
                    PositionedDirectional(
                      top: MediaQuery.paddingOf(context).top + 8,
                      start: 12,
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
