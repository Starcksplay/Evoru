import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/_circle_stroke.dart';
import 'package:saber/components/canvas/_rectangle_stroke.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/whiteboard/infinite_whiteboard_model.dart';
import 'package:saber/data/extensions/color_extensions.dart';
import 'package:saber/data/tools/highlighter.dart';
import 'package:saber/data/tools/laser_pointer.dart';
import 'package:saber/data/tools/select.dart';

/// Per-cell `ui.Picture` cache for the `1024x1024` spatial hash grid.
///
/// Pictures are recorded in cell-local coordinates (`0..1024`) and translated
/// by cell origin in double precision on draw, avoiding float32 jitter up to
/// 1000% zoom.
class InfiniteCellPictureCache {
  static const maxCachedCells = 64;

  final Map<(int, int), ui.Picture> _pictures = {};
  final Map<(int, int), double> _cellScales = {};
  bool? _lastIsDark;
  int _lodTier = InfiniteAdaptiveInk.lodTierForScale(1.0);
  var _recordScale = 1.0;

  int get cachedCount => _pictures.length;
  int get lodTier => _lodTier;
  @visibleForTesting
  ui.Picture? pictureForCell((int, int) key) => _pictures[key];

  void invalidateCell((int, int) key) {
    _pictures.remove(key)?.dispose();
    _cellScales.remove(key);
  }

  void invalidateCells(Iterable<(int, int)> keys) {
    for (final k in keys) {
      _pictures.remove(k)?.dispose();
      _cellScales.remove(k);
    }
  }

  void invalidateAll() {
    for (final pic in _pictures.values) {
      pic.dispose();
    }
    _pictures.clear();
    _cellScales.clear();
  }

  /// Called ONLY on pinch/zoom END (never mid-pinch). Invalidates cached
  /// cell Pictures when [scale] crosses a LOD tier or changes by >18% from
  /// the last recorded scale (including cells recorded mid-pinch at a
  /// transient scale).
  bool maybeInvalidateOnZoomEnd(double scale) {
    final nextTier = InfiniteAdaptiveInk.lodTierForScale(scale);
    final ratio = _recordScale > 0
        ? (scale > _recordScale ? scale / _recordScale : _recordScale / scale)
        : 2.0;
    if (nextTier != _lodTier || ratio >= 1.18) {
      _lodTier = nextTier;
      _recordScale = scale;
      invalidateAll();
      return true;
    }
    // Also evict any individual cell recorded mid-pinch at a mismatched scale.
    final staleKeys = <(int, int)>[];
    for (final entry in _cellScales.entries) {
      final cellScale = entry.value;
      final cellTier = InfiniteAdaptiveInk.lodTierForScale(cellScale);
      final cellRatio = cellScale > 0
          ? (scale > cellScale ? scale / cellScale : cellScale / scale)
          : 2.0;
      if (cellTier != nextTier || cellRatio >= 1.18) {
        staleKeys.add(entry.key);
      }
    }
    if (staleKeys.isNotEmpty) {
      invalidateCells(staleKeys);
      return true;
    }
    return false;
  }

  ui.Picture getOrRecordCell({
    required (int, int) key,
    required List<Stroke> strokes,
    required double currentScale,
    required bool isDark,
  }) {
    if (_lastIsDark != isDark) {
      _lastIsDark = isDark;
      invalidateAll();
    }
    final existing = _pictures.remove(key);
    if (existing != null) {
      // Touch for LRU ordering
      _pictures[key] = existing;
      return existing;
    }

    final scaleForRecord = currentScale > 0
        ? currentScale
        : (_recordScale > 0 ? _recordScale : 1.0);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    final originX = key.$1 * InfiniteSpatialGrid.cellSize;
    final originY = key.$2 * InfiniteSpatialGrid.cellSize;
    canvas.translate(-originX, -originY);

    _drawStrokeGroup(
      canvas,
      strokes,
      scale: scaleForRecord,
      isDark: isDark,
    );

    final pic = recorder.endRecording();
    _pictures[key] = pic;
    _cellScales[key] = scaleForRecord;
    while (_pictures.length > maxCachedCells) {
      final oldestKey = _pictures.keys.first;
      _pictures.remove(oldestKey)?.dispose();
      _cellScales.remove(oldestKey);
    }
    return pic;
  }

  void dispose() {
    invalidateAll();
  }
}

void _drawStrokeGroup(
  Canvas canvas,
  List<Stroke> strokes, {
  required double scale,
  required bool isDark,
}) {
  // 1. Highlighter strokes grouped by color, with saveLayer bounded to stroke bounds
  final highlightersByColor = <int, List<Stroke>>{};
  for (final s in strokes) {
    if (s.toolId != .highlighter) continue;
    final c = s.color.withValues(alpha: 1).withInversion(isDark);
    highlightersByColor.putIfAbsent(c.toARGB32(), () => []).add(s);
  }

  if (highlightersByColor.isNotEmpty) {
    final layerPaint = Paint()
      ..blendMode = isDark ? BlendMode.lighten : BlendMode.darken
      ..color = Colors.white.withAlpha(Highlighter.alpha);
    final fillPaint = Paint()..style = PaintingStyle.fill;

    for (final entry in highlightersByColor.entries) {
      final group = entry.value;
      Rect? groupBounds;
      for (final s in group) {
        final b = InfiniteSpatialGrid.strokeWorldBounds(s);
        groupBounds = groupBounds == null ? b : groupBounds.expandToInclude(b);
      }
      if (groupBounds == null) continue;

      final color = Color(entry.key);
      canvas.saveLayer(groupBounds.inflate(4.0), layerPaint);
      fillPaint.color = color;
      for (final stroke in group) {
        _drawDryHighlighterStroke(canvas, stroke, color, fillPaint, scale);
      }
      canvas.restore();
    }
  }

  // 2. Non-highlighter opaque strokes
  for (final stroke in strokes) {
    if (stroke.toolId == .highlighter) continue;
    _drawDryOpaqueStroke(canvas, stroke, scale: scale, isDark: isDark);
  }
}

void _drawDryHighlighterStroke(
  Canvas canvas,
  Stroke stroke,
  Color color,
  Paint fillPaint,
  double scale,
) {
  final size = stroke.options.size;
  if (_isDotStroke(stroke, scale)) {
    final first = stroke.points.first;
    final r = math.max(size * 0.5, 0.5 / scale);
    canvas.drawCircle(Offset(first.x, first.y), r, fillPaint);
    return;
  }

  final useHighQuality = InfiniteAdaptiveInk.shouldUseHighQualityPath(
    stroke,
    scale,
  );
  if (!useHighQuality && size * scale < 1.0) {
    final isSquare = stroke.hasSquareCaps;
    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = isSquare ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = isSquare ? StrokeJoin.miter : StrokeJoin.round
      ..strokeWidth = math.max(size, 1.0 / scale);
    canvas.drawPath(stroke.livePreviewPath, linePaint);
    return;
  }

  canvas.drawPath(
    useHighQuality ? stroke.highQualityPath : stroke.lowQualityPath,
    fillPaint,
  );
}

void _drawDryOpaqueStroke(
  Canvas canvas,
  Stroke stroke, {
  required double scale,
  required bool isDark,
}) {
  final baseColor = stroke.color.withInversion(isDark);
  final rawSize = stroke.options.size;
  final minVisibleWidth = 1.0 / scale;
  final color = stroke.toolId == .pencil
      ? Color.lerp(
          isDark ? const Color(0xFF141518) : const Color(0xFFFAFAFC),
          baseColor,
          0.72,
        )!
      : baseColor;
  final pencilMask = stroke.toolId == .pencil && rawSize * scale >= 3.0
      ? MaskFilter.blur(BlurStyle.normal, math.min(rawSize * 0.2, 3.0 / scale))
      : null;

  if (stroke is CircleStroke) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = math.max(rawSize, minVisibleWidth);
    canvas.drawCircle(stroke.center, stroke.radius, paint);
    return;
  }

  if (stroke is RectangleStroke) {
    final strokeSize = math.max(rawSize, minVisibleWidth);
    final isSquare = stroke.hasSquareCaps;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeMiterLimit = 4.0
      ..strokeCap = isSquare ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = isSquare ? StrokeJoin.miter : StrokeJoin.round
      ..strokeWidth = strokeSize;
    if (isSquare) {
      canvas.drawRect(stroke.rect, paint);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          stroke.rect,
          Radius.circular(strokeSize / 4),
        ),
        paint,
      );
    }
    return;
  }

  if (stroke.isVectorShapeStroke) {
    final resolvedWidth = math.max(rawSize, minVisibleWidth);
    if (stroke.drawCanonicalArrowIfMatch(canvas, color, resolvedWidth)) {
      return;
    }
    final isSquare = stroke.hasSquareCaps;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeMiterLimit = 4.0
      ..strokeCap = isSquare ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = stroke.vectorPolylineJoin
      ..strokeWidth = resolvedWidth;
    canvas.drawPath(stroke.vectorPolylinePath, paint);
    return;
  }

  if (_isDotStroke(stroke, scale)) {
    final first = stroke.points.first;
    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final r = math.max(rawSize * 0.5, 0.5 / scale);
    canvas.drawCircle(Offset(first.x, first.y), r, fillPaint);
    return;
  }

  final useHighQuality = InfiniteAdaptiveInk.shouldUseHighQualityPath(
    stroke,
    scale,
  );

  // Prevent zoomed-out disappearance for genuinely tiny strokes on screen
  if (!useHighQuality && rawSize * scale < 1.0) {
    final isSquare = stroke.hasSquareCaps;
    final fallbackPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = isSquare ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = isSquare ? StrokeJoin.miter : StrokeJoin.round
      ..strokeWidth = math.max(rawSize, minVisibleWidth);
    canvas.drawPath(stroke.livePreviewPath, fallbackPaint);
    return;
  }

  final fillPaint = Paint()
    ..color = color
    ..maskFilter = pencilMask
    ..style = PaintingStyle.fill;
  final polygon = useHighQuality
      ? stroke.highQualityPolygon
      : stroke.lowQualityPolygon;
  if (polygon.length < 3) {
    final isSquare = stroke.hasSquareCaps;
    final fallbackPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = isSquare ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = isSquare ? StrokeJoin.miter : StrokeJoin.round
      ..strokeWidth = math.max(rawSize, minVisibleWidth);
    canvas.drawPath(stroke.livePreviewPath, fallbackPaint);
    return;
  }
  final path = useHighQuality ? stroke.highQualityPath : stroke.lowQualityPath;
  canvas.drawPath(path, fillPaint);
}

bool _isDotStroke(Stroke stroke, double scale) {
  if (stroke is CircleStroke ||
      stroke is RectangleStroke ||
      stroke.isVectorShapeStroke) {
    return false;
  }
  if (stroke.points.isEmpty) return false;
  if (stroke.points.length == 1) return true;
  if (stroke.points.length > 16) return false;
  final safeScale = scale.clamp(InfiniteCamera.minScale, InfiniteCamera.maxScale);
  final maxDistWorld = 2.0 / safeScale;
  final maxDistSq = maxDistWorld * maxDistWorld;
  final first = stroke.points.first;
  for (final pt in stroke.points) {
    final dx = pt.x - first.x;
    final dy = pt.y - first.y;
    if (dx * dx + dy * dy > maxDistSq) return false;
  }
  return true;
}

/// Dry-layer [CustomPainter] wrapped in its own `RepaintBoundary`.
///
/// Renders background, procedural dot grid (`drawPoints`), cached `1024x1024`
/// cell `ui.Picture`s, culled overflow strokes, and editable shapes.
/// Never repainted while actively writing a live stroke, and never
/// repainted per pointer-move while dragging an editable shape: while
/// [isEditingShape] is true the selected shape and its linked partner are
/// skipped here and painted by [InfiniteWhiteboardLivePainter] instead.
/// The dry layer repaints once when the drag starts (to drop those two
/// shapes) and once when it ends/cancels (to take them back).
class InfiniteWhiteboardDryPainter extends CustomPainter {
  new({
    required this.getCamera,
    required this.grid,
    required this.pictureCache,
    required this.editableShapesController,
    this.isEditingShape,
    required this.isDark,
    required this.primaryColor,
    super.repaint,
  });

  final InfiniteCamera Function() getCamera;
  final InfiniteSpatialGrid grid;
  final InfiniteCellPictureCache pictureCache;
  final EditableShapesController editableShapesController;

  /// True while an editable shape is being dragged (handle or body).
  final bool Function()? isEditingShape;
  final bool isDark;
  final Color primaryColor;

  @override
  void paint(Canvas canvas, Size size) {
    final camera = getCamera();
    final visibleWorld = camera.visibleWorldRect(size, screenMargin: 64.0);

    // 1. Procedural background
    final bgColor = isDark ? const Color(0xFF141518) : const Color(0xFFFAFAFC);
    canvas.drawRect(Offset.zero & size, Paint()..color = bgColor);

    // 2. Procedural dot grid via single drawPoints call
    canvas.save();
    canvas.translate(camera.offset.dx, camera.offset.dy);
    canvas.scale(camera.scale);
    _drawProceduralDotGrid(canvas, camera, visibleWorld);
    canvas.restore();

    // 3. Cached 1024x1024 spatial-grid cell Pictures (double-precision origin)
    final visibleCells = grid.visibleCells(visibleWorld);
    for (final cellKey in visibleCells) {
      final cellStrokes = grid.cells[cellKey];
      if (cellStrokes == null || cellStrokes.isEmpty) continue;
      final picture = pictureCache.getOrRecordCell(
        key: cellKey,
        strokes: cellStrokes,
        currentScale: camera.scale,
        isDark: isDark,
      );
      final cellOriginScreen = camera.worldToScreen(
        Offset(
          cellKey.$1 * InfiniteSpatialGrid.cellSize,
          cellKey.$2 * InfiniteSpatialGrid.cellSize,
        ),
      );
      canvas.save();
      canvas.translate(cellOriginScreen.dx, cellOriginScreen.dy);
      canvas.scale(camera.scale);
      canvas.drawPicture(picture);
      canvas.restore();
    }

    // 4. Overflow strokes (>1 cell span) & editable shapes.
    // While a shape is being dragged, the selected shape and its linked
    // partner live in the live layer only (see class doc): skip them here
    // so this layer does not need a repaint per pointer-move and selected
    // shapes are never double-painted between dry and live layers.
    final visibleOverflow = grid.queryOverflowVisible(visibleWorld);
    final selectedShape = editableShapesController.selectedShape;
    final culledShapes = InfiniteWhiteboardCulling.cullShapes(
      editableShapesController.shapes,
      visibleWorld,
    );
    final List<EditableShape> visibleShapes;
    if (selectedShape == null || culledShapes.isEmpty) {
      visibleShapes = culledShapes;
    } else {
      final liveGroup = editableShapesController.dragGroupOf(selectedShape);
      final liveSet = liveGroup.length > 2 ? liveGroup.toSet() : null;
      visibleShapes = [
        for (final s in culledShapes)
          if (liveSet != null ? !liveSet.contains(s) : !liveGroup.contains(s))
            s,
      ];
    }

    if (visibleOverflow.isNotEmpty || visibleShapes.isNotEmpty) {
      canvas.save();
      canvas.translate(camera.offset.dx, camera.offset.dy);
      canvas.scale(camera.scale);

      if (visibleOverflow.isNotEmpty) {
        _drawStrokeGroup(
          canvas,
          visibleOverflow,
          scale: camera.scale,
          isDark: isDark,
        );
      }

      if (visibleShapes.isNotEmpty) {
        final shapePaint = Paint()..style = PaintingStyle.stroke;
        for (final shape in visibleShapes) {
          if (isDark) {
            final orig = shape.color;
            shape.color = orig.withInversion(true);
            try {
              shape.paint(canvas, shapePaint);
            } finally {
              shape.color = orig;
            }
          } else {
            shape.paint(canvas, shapePaint);
          }
        }
      }

      canvas.restore();
    }
  }

  void _drawProceduralDotGrid(
    Canvas canvas,
    InfiniteCamera camera,
    Rect visibleWorld,
  ) {
    double spacing = 32.0;
    if (camera.scale < 0.22) {
      spacing = 256.0;
    } else if (camera.scale < 0.45) {
      spacing = 128.0;
    } else if (camera.scale < 0.8) {
      spacing = 64.0;
    }

    final startX = (visibleWorld.left / spacing).floor() * spacing;
    final endX = (visibleWorld.right / spacing).ceil() * spacing;
    final startY = (visibleWorld.top / spacing).floor() * spacing;
    final endY = (visibleWorld.bottom / spacing).ceil() * spacing;

    final dotRadius = (1.35 / camera.scale).clamp(0.8, 3.0);
    final dotPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = dotRadius * 2
      ..strokeCap = StrokeCap.round;

    final cols = ((endX - startX) / spacing).floor() + 1;
    final rows = ((endY - startY) / spacing).floor() + 1;
    if (cols > 0 && rows > 0) {
      final totalFloats = cols * rows * 2;
      final rawDots = Float32List(totalFloats);
      var idx = 0;
      for (int c = 0; c < cols; c++) {
        final x = startX + c * spacing;
        for (int r = 0; r < rows; r++) {
          rawDots[idx++] = x;
          rawDots[idx++] = startY + r * spacing;
        }
      }
      canvas.drawRawPoints(ui.PointMode.points, rawDots, dotPaint);
    }

    // Subtle origin crosshair at (0, 0) when visible
    if (visibleWorld.contains(Offset.zero)) {
      final originPaint = Paint()
        ..color = primaryColor.withValues(alpha: 0.25)
        ..strokeWidth = 1.2 / camera.scale;
      final arm = 10.0 / camera.scale;
      canvas.drawLine(Offset(-arm, 0), Offset(arm, 0), originPaint);
      canvas.drawLine(Offset(0, -arm), Offset(0, arm), originPaint);
    }
  }

  @override
  bool shouldRepaint(covariant InfiniteWhiteboardDryPainter oldDelegate) =>
      oldDelegate.isDark != isDark ||
      oldDelegate.primaryColor != primaryColor;
}

/// Live-layer [CustomPainter] wrapped in its own `RepaintBoundary`.
///
/// Renders ONLY active live stroke (`livePreviewPath`), selection lasso,
/// the selected editable shape + its linked partner with their handles
/// (the dry layer skips those two while they are being dragged), and the
/// eraser cursor. Triggered on every pointer move without repainting the
/// dry layer.
class InfiniteWhiteboardLivePainter extends CustomPainter {
  new({
    required this.getCamera,
    required this.getCurrentStroke,
    this.getLaserStrokes,
    required this.getCurrentSelection,
    required this.editableShapesController,
    required this.getEraserCursorWorld,
    required this.getEraserRadiusWorld,
    required this.isDark,
    required this.primaryColor,
    super.repaint,
  });

  final InfiniteCamera Function() getCamera;
  final Stroke? Function() getCurrentStroke;
  final List<LaserStroke> Function()? getLaserStrokes;
  final SelectResult? Function() getCurrentSelection;
  final EditableShapesController editableShapesController;
  final Offset? Function() getEraserCursorWorld;
  final double Function() getEraserRadiusWorld;
  final bool isDark;
  final Color primaryColor;

  @override
  void paint(Canvas canvas, Size size) {
    final camera = getCamera();
    final currentStroke = getCurrentStroke();
    final selection = getCurrentSelection();
    final eraserCursor = getEraserCursorWorld();
    final hasSelectedShape = editableShapesController.selectedShape != null;

    final activeSelection =
        (selection != null && selection.pageIndex != -1) ? selection : null;

    final laserStrokes = getLaserStrokes?.call() ?? const <LaserStroke>[];
    if (currentStroke == null &&
        laserStrokes.isEmpty &&
        activeSelection == null &&
        eraserCursor == null &&
        !hasSelectedShape) {
      return;
    }

    canvas.save();
    canvas.translate(camera.offset.dx, camera.offset.dy);
    canvas.scale(camera.scale);

    // 1. Active stroke using lightweight livePreviewPath
    if (currentStroke != null && currentStroke is LaserStroke) {
      canvas.drawPath(
        currentStroke.highQualityPath,
        Paint()
          ..color = currentStroke.color
          ..maskFilter = MaskFilter.blur(
              BlurStyle.solid, currentStroke.options.size * 0.4),
      );
      canvas.drawPath(currentStroke.innerPath,
          Paint()..color = const Color(0xDDffffff));
    } else if (currentStroke != null) {
      _drawLiveStroke(canvas, currentStroke, camera.scale);
    }

    // 1b. Ephemeral laser strokes over everything, in world space so
    // they follow camera pan/zoom while fading. Never saved.
    if (laserStrokes.isNotEmpty) {
      final laserOuterPaint = Paint();
      final laserInnerPaint = Paint()..color = const Color(0xDDffffff);
      for (final laser in laserStrokes) {
        laserOuterPaint
          ..color = laser.color
          ..maskFilter =
              MaskFilter.blur(BlurStyle.solid, laser.options.size * 0.4);
        canvas.drawPath(laser.highQualityPath, laserOuterPaint);
        canvas.drawPath(laser.innerPath, laserInnerPaint);
      }
    }

    // 2. Selection outline + rotation handle. Same geometry as the
    // A4 editor: while selecting or rotating, the outline is the
    // live path (lasso, or the rotated diamond mid-rotation); once
    // done and not rotating it is the clean axis-aligned selection
    // box (content + padding), and the ↻ stem leaves that same box
    // outward. This painter has no corner resize circles (the
    // infinite board has no corner-resize gesture), so there are no
    // corner handles to hide mid-rotation here.
    if (activeSelection != null) {
      final select = Select.currentSelect;
      final box = (select.doneSelecting && !select.isRotatingSelection)
          ? Select.selectionBox(activeSelection, camera.scale)
          : Rect.zero;
      final outlinePath =
          box.isEmpty ? activeSelection.path : (Path()..addRect(box));
      final selPaint = Paint()
        ..color = primaryColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 / camera.scale;
      canvas.drawPath(outlinePath, selPaint);

      final fillPaint = Paint()
        ..color = primaryColor.withValues(alpha: 0.08)
        ..style = PaintingStyle.fill;
      canvas.drawPath(outlinePath, fillPaint);
      if (select.doneSelecting && !activeSelection.isEmpty) {
        final liveBox = Select.selectionBox(activeSelection, camera.scale);
        if (!liveBox.isEmpty) {
          // Mid-rotation, start the ↻ stem from the union with the
          // diamond path's extent so it never crosses the outline;
          // at rest the path was rebuilt to liveBox on release.
          final handleBox = select.isRotatingSelection
              ? liveBox.expandToInclude(activeSelection.path.getBounds())
              : liveBox;
          final handleTopScreen = camera
              .worldToScreen(Offset(
                  handleBox.center.dx,
                  handleBox.top -
                      Select.rotationHandleGap(camera.scale) -
                      Select.rotationHandleRadius(camera.scale)))
              .dy;
          Select.paintRotationHandle(
              canvas, handleBox, camera.scale, primaryColor,
              aboveWouldClip: handleTopScreen < 0);
        }
      }
    }

    // 3. Selected shape + linked partner + handles. NOT every shape:
    // the rest already live in the dry layer, and repainting them here
    // per pointer-move was the drag jank. While dragging, the dry layer
    // skips these two, so they are painted exactly once, here.
    if (hasSelectedShape) {
      if (isDark) {
        final sel = editableShapesController.selectedShape!;
        final group = editableShapesController.dragGroupOf(sel);
        final originals = <EditableShape, Color>{
          for (final g in group) g: g.color,
        };
        for (final g in group) {
          g.color = g.color.withInversion(true);
        }
        try {
          editableShapesController.paintOverlay(
            canvas,
            camera.scale,
            onlySelectedAndPartner: true,
          );
        } finally {
          for (final entry in originals.entries) {
            entry.key.color = entry.value;
          }
        }
      } else {
        editableShapesController.paintOverlay(
          canvas,
          camera.scale,
          onlySelectedAndPartner: true,
        );
      }
    }

    canvas.restore();

    // 4. High-contrast eraser cursor in screen space (exact visual == hit-test area)
    if (eraserCursor != null) {
      final centerScreen = camera.worldToScreen(eraserCursor);
      final screenRadius = getEraserRadiusWorld() * camera.scale;
      if (screenRadius > 0.5) {
        final fillPaint = Paint()
          ..color = (isDark ? Colors.white : Colors.black).withValues(
            alpha: isDark ? 0.10 : 0.08,
          )
          ..style = PaintingStyle.fill;
        final haloPaint = Paint()
          ..color = (isDark ? Colors.black : Colors.white).withValues(
            alpha: 0.75,
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6;
        final borderPaint = Paint()
          ..color = (isDark ? Colors.white : Colors.black).withValues(
            alpha: isDark ? 0.88 : 0.80,
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4;

        canvas.drawCircle(centerScreen, screenRadius, fillPaint);
        canvas.drawCircle(centerScreen, screenRadius, haloPaint);
        canvas.drawCircle(centerScreen, screenRadius, borderPaint);
      }
    }
  }

  void _drawLiveStroke(Canvas canvas, Stroke stroke, double scale) {
    final rawSize = stroke.options.size;
    final minVisibleWidth = 1.0 / scale;
    var color = stroke.color.withInversion(isDark);
    if (stroke.toolId == .highlighter) {
      color = color.withAlpha(Highlighter.alpha);
    } else if (stroke.toolId == .pencil) {
      color = Color.lerp(
        isDark ? const Color(0xFF141518) : const Color(0xFFFAFAFC),
        color,
        0.72,
      )!;
    }
    final pencilMask = stroke.toolId == .pencil && rawSize * scale >= 3.0
        ? MaskFilter.blur(BlurStyle.normal, math.min(rawSize * 0.2, 3.0 / scale))
        : null;

    if (stroke is CircleStroke) {
      final shapePaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = math.max(rawSize, minVisibleWidth);
      canvas.drawCircle(stroke.center, stroke.radius, shapePaint);
      return;
    }

    if (stroke is RectangleStroke) {
      final strokeSize = math.max(rawSize, minVisibleWidth);
      final isSquare = stroke.hasSquareCaps;
      final shapePaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeMiterLimit = 4.0
        ..strokeCap = isSquare ? StrokeCap.square : StrokeCap.round
        ..strokeJoin = isSquare ? StrokeJoin.miter : StrokeJoin.round
        ..strokeWidth = strokeSize;
      if (isSquare) {
        canvas.drawRect(stroke.rect, shapePaint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            stroke.rect,
            Radius.circular(strokeSize / 4),
          ),
          shapePaint,
        );
      }
      return;
    }

    if (stroke.isVectorShapeStroke) {
      final resolvedWidth = math.max(rawSize, minVisibleWidth);
      if (stroke.drawCanonicalArrowIfMatch(canvas, color, resolvedWidth)) {
        return;
      }
      final isSquare = stroke.hasSquareCaps;
      final shapePaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeMiterLimit = 4.0
        ..strokeCap = isSquare ? StrokeCap.square : StrokeCap.round
        ..strokeJoin = stroke.vectorPolylineJoin
        ..strokeWidth = resolvedWidth;
      canvas.drawPath(stroke.vectorPolylinePath, shapePaint);
      return;
    }

    if (_isDotStroke(stroke, scale)) {
      final first = stroke.points.first;
      final fillPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;
      final r = math.max(rawSize * 0.5, 0.5 / scale);
      canvas.drawCircle(Offset(first.x, first.y), r, fillPaint);
      return;
    }

    final useHighQuality = InfiniteAdaptiveInk.shouldUseHighQualityPath(
      stroke,
      scale,
    );
    if (useHighQuality || rawSize * scale >= 1.0) {
      final poly = useHighQuality
          ? stroke.highQualityPolygon
          : stroke.lowQualityPolygon;
      if (poly.length >= 3) {
        final fillPaint = Paint()
          ..color = color
          ..maskFilter = pencilMask
          ..style = PaintingStyle.fill;
        canvas.drawPath(
          useHighQuality ? stroke.highQualityPath : stroke.lowQualityPath,
          fillPaint,
        );
        return;
      }
    }

    final isSquare = stroke.hasSquareCaps;
    final livePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = isSquare ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = isSquare ? StrokeJoin.miter : StrokeJoin.round
      ..strokeWidth = math.max(rawSize, minVisibleWidth);

    canvas.drawPath(stroke.livePreviewPath, livePaint);
  }

  @override
  bool shouldRepaint(covariant InfiniteWhiteboardLivePainter oldDelegate) =>
      oldDelegate.isDark != isDark ||
      oldDelegate.primaryColor != primaryColor;
}
