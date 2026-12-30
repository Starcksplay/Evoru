import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';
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
import 'package:sbn/tool_id.dart';

class _BoardSnapshot {
  _BoardSnapshot({
    required this.strokes,
    required this.shapesJson,
  });

  final List<Stroke> strokes;
  final List<Map<String, dynamic>> shapesJson;
}

/// Low-RAM infinite canvas whiteboard with strict viewport culling,
/// procedural background, isolated JSON autosave, and full Evoru tool support.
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

  final List<Stroke> _strokes = [];
  final EditableShapesController _shapesController = EditableShapesController();
  final EditorPage _virtualPage = EditorPage(
    size: InfiniteWhiteboardDocument.virtualPage.size,
  );

  final List<_BoardSnapshot> _undoStack = [];
  final List<_BoardSnapshot> _redoStack = [];
  static const int _maxHistory = 60;

  InfiniteCamera _camera = const InfiniteCamera();
  bool _hasInitializedViewport = false;
  Size _lastViewportSize = Size.zero;

  Tool _currentTool = Pen.currentPen;
  Tool _lastNonEraserTool = Pen.currentPen;
  Stroke? _currentStroke;
  final ValueNotifier<int> _repaintTick = ValueNotifier<int>(0);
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
  bool _editingEditableShape = false;
  Offset? _lastEraserWorld;
  Offset? _lastRecolorWorld;
  Offset? _eraserCursorWorld;
  bool _modifiedDuringGesture = false;
  bool _isDrawingStroke = false;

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

  @override
  void initState() {
    super.initState();
    _initLenovoStylus();
    _loadFromDisk();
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
        _repaint();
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
        final doc = InfiniteWhiteboardDocument.fromJsonString(raw);
        if (!mounted) return;
        setState(() {
          _strokes
            ..clear()
            ..addAll(doc.strokes);
          _shapesController.loadFromJson(
            [for (final s in doc.shapes) s.toJson()],
          );
          _camera = doc.camera;
          _hasInitializedViewport =
              doc.camera.offset != Offset.zero || doc.camera.scale != 1.0;
          widget.zoomNotifier.value = _camera.scale;
          _isLoaded = true;
        });
        _repaint();
        return;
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
    _autosaveTimer = Timer(const Duration(milliseconds: 800), () {
      flushSave();
    });
  }

  Future<void> flushSave() async {
    _autosaveTimer?.cancel();
    if (!_dirty && _isLoaded) return;
    _dirty = false;
    try {
      final file = await _getStorageFile();
      final doc = InfiniteWhiteboardDocument(
        strokes: _strokes,
        shapes: _shapesController.shapes,
        camera: _camera,
      );
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(doc.toJsonString(), flush: true);
      await tmp.rename(file.path);
    } catch (e, st) {
      _log.warning('Failed to save infinite whiteboard: $e', e, st);
    }
  }

  void resetView() {
    if (_lastViewportSize.isEmpty) return;
    final bounds = InfiniteWhiteboardCulling.computeContentBounds(
      _strokes,
      _shapesController.shapes,
    );
    setState(() {
      _camera = InfiniteCamera.fitBoundsOrCenter(bounds, _lastViewportSize);
      widget.zoomNotifier.value = _camera.scale;
    });
    _repaint();
    _scheduleAutosave();
  }

  Future<void> clearBoard() async {
    if (_strokes.isEmpty && _shapesController.shapes.isEmpty) return;
    _pushUndoSnapshot();
    setState(() {
      _strokes.clear();
      _shapesController.shapes.clear();
      _shapesController.selectedShape = null;
      if (_currentTool is Select) {
        (_currentTool as Select).unselect();
      }
    });
    _repaint();
    await flushSave();
  }

  void _repaint() {
    _repaintTick.value++;
  }

  _BoardSnapshot _captureSnapshot() => _BoardSnapshot(
    strokes: [for (final s in _strokes) s.copy()],
    shapesJson: _shapesController.toJson(),
  );

  void _pushUndoSnapshot() {
    _undoStack.add(_captureSnapshot());
    if (_undoStack.length > _maxHistory) {
      _undoStack.removeAt(0);
    }
    _redoStack.clear();
  }

  void _restoreSnapshot(_BoardSnapshot snap) {
    _strokes
      ..clear()
      ..addAll([for (final s in snap.strokes) s.copy()]);
    _shapesController.loadFromJson(snap.shapesJson);
    if (_currentTool is Select) {
      (_currentTool as Select).unselect();
    }
    _repaint();
    _scheduleAutosave();
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    _redoStack.add(_captureSnapshot());
    final prev = _undoStack.removeLast();
    setState(() => _restoreSnapshot(prev));
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    _undoStack.add(_captureSnapshot());
    final next = _redoStack.removeLast();
    setState(() => _restoreSnapshot(next));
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

    _pushUndoSnapshot();
    final shape = _buildEditableShapeFromDetected(detected, stroke);
    _shapesController.snapNewShapeToNeighbors(shape);
    _shapesController.addShape(shape);
    _shapesController.selectedShape = shape;
    _currentStroke = null;
    Pen.currentStroke = null;
    _isDrawingStroke = false;
    HapticFeedback.selectionClick();
    setState(() {});
    _repaint();
    _scheduleAutosave();
  }

  EditableShape _buildEditableShapeFromDetected(
    DetectedShape detected,
    Stroke stroke,
  ) {
    final id = 'inf_shape_${DateTime.now().microsecondsSinceEpoch}_${++_nextShapeId}';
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

  bool _isStylus(PointerDeviceKind kind) =>
      kind == PointerDeviceKind.stylus ||
      kind == PointerDeviceKind.invertedStylus;

  void _onPointerDown(PointerDownEvent event) {
    _activePointers[event.pointer] = event.localPosition;
    _pointerKinds[event.pointer] = event.kind;

    // 2+ touch pointers -> pinch zoom & pan (never draw)
    final touchCount = _pointerKinds.values
        .where((k) => k == PointerDeviceKind.touch)
        .length;
    if (touchCount >= 2 || _activePointers.length >= 2 && !_isStylus(event.kind)) {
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
    if (event.kind == PointerDeviceKind.invertedStylus && _currentTool is! Eraser) {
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
        _pushUndoSnapshot();
        _editingEditableShape = true;
        _repaint();
        return;
      } else if (_shapesController.selectedShape != null) {
        _shapesController.selectedShape = null;
        _repaint();
      }
    }

    // 2. Select (lasso)
    if (_currentTool is Select) {
      final select = _currentTool as Select;
      if (select.doneSelecting &&
          select.selectResult.path.contains(worldPos)) {
        _pushUndoSnapshot();
        _isMovingSelection = true;
        _lastSelectionDragWorld = worldPos;
        return;
      }
      select.onDragStart(worldPos, 0);
      _isDrawingStroke = true;
      _repaint();
      return;
    }

    // 3. Eraser
    if (_currentTool is Eraser) {
      _pushUndoSnapshot();
      _isDrawingStroke = true;
      _lastEraserWorld = worldPos;
      _applyEraserAt(worldPos, worldPos);
      return;
    }

    // 4. RecolorPen
    if (_currentTool is RecolorPen) {
      _pushUndoSnapshot();
      _isDrawingStroke = true;
      _lastRecolorWorld = worldPos;
      final changed = (_currentTool as RecolorPen).recolorAt(
        worldPos,
        _strokes,
      );
      if (changed) {
        _modifiedDuringGesture = true;
        _repaint();
      }
      return;
    }

    // 5. Pen / Highlighter / Pencil / ShapePen
    if (_currentTool is Pen) {
      final pen = _currentTool as Pen;
      _isDrawingStroke = true;
      if (pen is ShapePen) {
        _virtualPage.strokes
          ..clear()
          ..addAll(_strokes);
        pen.onDragStart(worldPos, _virtualPage, 0, pressure);
        _currentStroke = Pen.currentStroke;
      } else {
        pen.onDragStart(worldPos, _virtualPage, 0, pressure);
        _currentStroke = Pen.currentStroke;
      }
      _updateHoldToSnap(worldPos);
      _repaint();
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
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
      setState(() {
        _camera = _camera.panBy(delta);
      });
      _repaint();
      return;
    }

    final worldPos = _camera.screenToWorld(event.localPosition);

    if (_editingEditableShape) {
      _shapesController.onPointerMove(worldPos, _camera.scale);
      _modifiedDuringGesture = true;
      _repaint();
      return;
    }

    if (_isMovingSelection && _currentTool is Select) {
      final select = _currentTool as Select;
      final delta = worldPos - (_lastSelectionDragWorld ?? worldPos);
      _lastSelectionDragWorld = worldPos;
      for (final s in select.selectResult.strokes) {
        s.shift(delta);
      }
      for (final sh in select.selectResult.shapes) {
        sh.translate(delta);
      }
      select.selectResult = select.selectResult.copyWith(
        path: select.selectResult.path.shift(delta),
      );
      _modifiedDuringGesture = true;
      _repaint();
      return;
    }

    if (_currentTool is Select) {
      (_currentTool as Select).onDragUpdate(worldPos);
      _repaint();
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
      final changed = (_currentTool as RecolorPen).recolorAt(
        worldPos,
        _strokes,
        previousPosition: from,
      );
      if (changed) {
        _modifiedDuringGesture = true;
        _repaint();
      }
      return;
    }

    if (_currentTool is Pen && _currentStroke != null) {
      final pen = _currentTool as Pen;
      pen.onDragUpdate(
        worldPos,
        _isStylus(event.kind) ? event.pressure : null,
      );
      _currentStroke = Pen.currentStroke;
      _updateHoldToSnap(worldPos);
      _repaint();
    }
  }

  void _onPointerUpOrCancel(PointerEvent event) {
    _activePointers.remove(event.pointer);
    _pointerKinds.remove(event.pointer);

    if (_isTwoFingerGesture) {
      if (_activePointers.length < 2) {
        _isTwoFingerGesture = false;
        _lastTwoFingerFocal = null;
        _lastTwoFingerSpan = null;
        _scheduleAutosave();
      } else {
        _updateTwoFingerBaseline();
      }
      return;
    }

    if (event.pointer != _activeDrawPointer) return;
    _activeDrawPointer = null;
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
      if (!_modifiedDuringGesture && _undoStack.isNotEmpty) {
        _undoStack.removeLast();
      } else {
        _scheduleAutosave();
      }
      _repaint();
      setState(() {});
      return;
    }

    if (_isMovingSelection) {
      _isMovingSelection = false;
      _lastSelectionDragWorld = null;
      if (!_modifiedDuringGesture && _undoStack.isNotEmpty) {
        _undoStack.removeLast();
      } else {
        _scheduleAutosave();
      }
      _repaint();
      setState(() {});
      return;
    }

    if (_currentTool is Select) {
      final select = _currentTool as Select;
      select.onDragEnd(_strokes, const [], _shapesController);
      if (select.selectResult.isEmpty) {
        select.unselect();
        if (_isTempFingerLassoActive && _toolBeforeFingerLasso != null) {
          _currentTool = _toolBeforeFingerLasso!;
          _toolBeforeFingerLasso = null;
          _isTempFingerLassoActive = false;
        }
      }
      _repaint();
      setState(() {});
      return;
    }

    if (_currentTool is Eraser) {
      final eraser = _currentTool as Eraser;
      eraser.onDragEnd();
      eraser.onPreciseDragEnd();
      _eraserCursorWorld = null;
      _lastEraserWorld = null;
      if (!_modifiedDuringGesture && _undoStack.isNotEmpty) {
        _undoStack.removeLast();
      } else {
        _scheduleAutosave();
      }
      _lenovoStylusController?.onStrokeEnded();
      if (stows.disableEraserAfterUse.value && _currentTool is Eraser) {
        _currentTool = _lastNonEraserTool;
      }
      _repaint();
      setState(() {});
      return;
    }

    if (_currentTool is RecolorPen) {
      (_currentTool as RecolorPen).onDragEnd();
      _lastRecolorWorld = null;
      if (!_modifiedDuringGesture && _undoStack.isNotEmpty) {
        _undoStack.removeLast();
      } else {
        _scheduleAutosave();
      }
      _repaint();
      setState(() {});
      return;
    }

    if (_currentTool is Pen) {
      final pen = _currentTool as Pen;
      final finished = pen.onDragEnd();
      _currentStroke = null;
      if (finished != null && !finished.isEmpty) {
        _pushUndoSnapshot();

        // Auto-shapes on lift (uses Part A short line + symmetric chevron/arrow fixes)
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
            HapticFeedback.selectionClick();
            _repaint();
            setState(() {});
            _scheduleAutosave();
            return;
          }
        }

        _strokes.add(finished);
        _repaint();
        setState(() {});
        _scheduleAutosave();
      }
    }
  }

  void _applyEraserAt(Offset fromWorld, Offset toWorld) {
    final eraser = _currentTool as Eraser;
    final radius = eraser.size / _camera.scale.clamp(0.4, 2.5);
    _eraserCursorWorld = toWorld;

    if (eraser.mode == EraserMode.precise) {
      if (eraser.checkAndSplitPrecise(fromWorld, toWorld, radius, _strokes)) {
        _modifiedDuringGesture = true;
      }
    } else {
      final hit = eraser.checkForOverlappingStrokes(
        toWorld,
        _strokes,
        radiusOverride: radius,
      );
      if (hit.isNotEmpty) {
        for (final s in hit) {
          _strokes.remove(s);
        }
        _modifiedDuringGesture = true;
      }
    }

    final erasedShapes = _shapesController.eraseAt(toWorld, radius);
    if (erasedShapes.isNotEmpty) {
      _modifiedDuringGesture = true;
    }
    _repaint();
  }

  void _cancelActiveSinglePointerStroke() {
    _cancelHoldToSnap();
    if (_currentStroke != null) {
      _currentStroke = null;
      Pen.currentStroke = null;
    }
    _activeDrawPointer = null;
    _isDrawingStroke = false;
    _isPanningWithFinger = false;
    _eraserCursorWorld = null;
    _repaint();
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

    setState(() {
      _camera = _camera.zoomAtFocalPoint(
        nextScale: _camera.scale * scaleFactor,
        focalScreen: focal,
        panDelta: panDelta,
      );
      widget.zoomNotifier.value = _camera.scale;
    });
    _repaint();
  }

  void _duplicateSelection() {
    if (_currentTool is! Select) return;
    final select = _currentTool as Select;
    if (!select.doneSelecting || select.selectResult.isEmpty) return;
    _pushUndoSnapshot();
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
    _strokes.addAll(dupStrokes);
    select.selectResult = select.selectResult.copyWith(
      strokes: dupStrokes,
      shapes: dupShapes,
      path: select.selectResult.path.shift(offset),
    );
    _repaint();
    setState(() {});
    _scheduleAutosave();
  }

  void _deleteSelection() {
    if (_currentTool is! Select) return;
    final select = _currentTool as Select;
    if (!select.doneSelecting || select.selectResult.isEmpty) return;
    _pushUndoSnapshot();
    for (final s in select.selectResult.strokes) {
      _strokes.remove(s);
    }
    for (final sh in select.selectResult.shapes) {
      _shapesController.removeById(sh.id);
    }
    select.unselect();
    _repaint();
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
          _pushUndoSnapshot();
          for (final s in select.selectResult.strokes) {
            s.color = color;
          }
          for (final sh in select.selectResult.shapes) {
            sh.color = color;
          }
          _repaint();
          _scheduleAutosave();
        }
      }
    });
  }

  @override
  void dispose() {
    _cancelHoldToSnap();
    _lenovoStylusController?.dispose();
    StylusButtonService.instance.detach();
    flushSave();
    _repaintTick.dispose();
    _dummyQuillFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final toolbarOnTop = stows.editorToolbarAlignment.value == .up;

    final toolbar = SafeArea(
      top: false,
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
          setState(() => _currentTool = tool);
          _repaint();
        },
        currentTool: _currentTool,
        setColor: _setColor,
        quillFocus: _dummyQuillFocus,
        textEditing: false,
        toggleTextEditing: () {},
        undo: _undo,
        isUndoPossible: _undoStack.isNotEmpty,
        redo: _redo,
        isRedoPossible: _redoStack.isNotEmpty,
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
      ),
    );

    final canvasWidget = Expanded(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          _lastViewportSize = size;
          if (!_hasInitializedViewport && !size.isEmpty) {
            _hasInitializedViewport = true;
            _camera = InfiniteCamera(
              offset: Offset(size.width * 0.5, size.height * 0.5),
              scale: 1.0,
            );
          }

          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _onPointerDown,
            onPointerMove: _onPointerMove,
            onPointerUp: _onPointerUpOrCancel,
            onPointerCancel: _onPointerUpOrCancel,
            onPointerSignal: (signal) {
              if (signal is PointerScrollEvent) {
                final zoomDelta = signal.scrollDelta.dy < 0 ? 1.1 : 0.9;
                setState(() {
                  _camera = _camera.zoomAtFocalPoint(
                    nextScale: _camera.scale * zoomDelta,
                    focalScreen: signal.localPosition,
                  );
                  widget.zoomNotifier.value = _camera.scale;
                });
                _repaint();
              }
            },
            child: ClipRect(
              child: CustomPaint(
                size: size,
                painter: InfiniteWhiteboardPainter(
                  camera: _camera,
                  strokes: _strokes,
                  editableShapesController: _shapesController,
                  currentStroke: _currentStroke,
                  currentSelection: _currentTool is Select
                      ? (_currentTool as Select).selectResult
                      : null,
                  isDark: isDark,
                  primaryColor: theme.colorScheme.primary,
                  eraserCursorWorld: _eraserCursorWorld,
                  eraserRadiusWorld: _currentTool is Eraser
                      ? (_currentTool as Eraser).size /
                            _camera.scale.clamp(0.4, 2.5)
                      : 12.0,
                  repaint: _repaintTick,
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
