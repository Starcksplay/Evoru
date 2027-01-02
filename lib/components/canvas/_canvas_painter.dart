import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:one_dollar_unistroke_recognizer/one_dollar_unistroke_recognizer.dart';
import 'package:path_drawing/path_drawing.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_circle_stroke.dart';
import 'package:saber/components/canvas/_rectangle_stroke.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/extensions/color_extensions.dart';
import 'package:saber/data/tools/highlighter.dart';
import 'package:saber/data/tools/laser_pointer.dart';
import 'package:saber/data/tools/select.dart';
import 'package:saber/data/tools/shape_pen.dart';

/// Dry-ink painter for an A4 page: strokes, current stroke, selection,
/// eraser cursor and page indicator. Editable shapes are NOT painted
/// here; they live in [EditableShapesPainter] in their own
/// `RepaintBoundary`, so dragging a shape repaints only the shapes layer
/// and never this dry ink.
class CanvasPainter extends CustomPainter {
  const new({
    super.repaint,
    this.invert = false,
    required this.strokes,
    required this.laserStrokes,
    required this.currentStroke,
    required this.currentSelection,
    required this.primaryColor,
    required this.page,
    required this.showPageIndicator,
    required this.pageIndex,
    required this.totalPages,
    required this.currentScale,
    required this.defaultTextStyle,
    this.liveStrokeOnly = false,
  });

  final bool invert;
  final List<Stroke> strokes;
  final List<LaserStroke> laserStrokes;
  final Stroke? currentStroke;
  final SelectResult? currentSelection;
  final Color primaryColor;
  final EditorPage page;
  final bool showPageIndicator;
  final int pageIndex;
  final int totalPages;
  final double currentScale;
  final TextStyle defaultTextStyle;

  /// When true, paints only the in-progress stroke (and its detected
  /// shape preview) so it can live in its own RepaintBoundary above
  /// the dry ink. Same draw code as the dry layer: zero visual jump
  /// when the stroke is committed on pen-up.
  final bool liveStrokeOnly;

  @override
  void paint(Canvas canvas, Size size) {
    final canvasRect = Offset.zero & size;

    if (liveStrokeOnly) {
      _drawCurrentStroke(canvas);
      _drawDetectedShape(canvas);
      return;
    }
    _drawHighlighterStrokes(canvas, canvasRect);
    _drawNonHighlighterStrokes(canvas);
    for (final stroke in laserStrokes) _drawLaserStroke(canvas, stroke);
    _drawCurrentStroke(canvas);
    // Detected-shape preview belongs to the live layer; dry layer has
    // currentStroke == null and must not draw it a second time.
    if (currentStroke != null) _drawDetectedShape(canvas);
    _drawSelection(canvas);
    // Editable shapes: painted by EditableShapesPainter (separate layer).
    _drawEraserCursor(canvas);
    _drawPageIndicator(canvas, size);
  }

  @override
  bool shouldRepaint(CanvasPainter oldDelegate) {
    return
        // Current stroke is being drawn, so always repaint if present
        (currentStroke != null || oldDelegate.currentStroke != null) ||
        // Laser strokes are always fading out, so always repaint if present
        (laserStrokes.isNotEmpty || oldDelegate.laserStrokes.isNotEmpty) ||
        // Check for any other changes
        invert != oldDelegate.invert ||
        strokes.length != oldDelegate.strokes.length ||
        currentSelection != oldDelegate.currentSelection ||
        primaryColor != oldDelegate.primaryColor ||
        page != oldDelegate.page ||
        showPageIndicator != oldDelegate.showPageIndicator ||
        pageIndex != oldDelegate.pageIndex ||
        totalPages != oldDelegate.totalPages ||
        currentScale != oldDelegate.currentScale ||
        liveStrokeOnly != oldDelegate.liveStrokeOnly;
  }

  void _drawHighlighterStrokes(Canvas canvas, Rect canvasRect) {
    if (strokes.isEmpty) return;
    final layerPaint = Paint()
      ..blendMode = invert ? BlendMode.lighten : BlendMode.darken
      ..color = Colors.white.withAlpha(Highlighter.alpha);
    bool needToRestoreCanvasLayer = false;

    final strokePaint = Paint();
    Color? lastColor;
    try {
      for (final stroke in strokes) {
        if (stroke.toolId != .highlighter) continue;

        final color = stroke.color.withValues(alpha: 1).withInversion(invert);

        if (color != lastColor) {
          // new layer for each color
          if (needToRestoreCanvasLayer) canvas.restore();
          canvas.saveLayer(canvasRect, layerPaint);

          needToRestoreCanvasLayer = true;
          lastColor = color;
        }

        strokePaint
          ..color = color
          ..style = PaintingStyle.fill;
        if (_isDotStroke(stroke)) {
          final first = stroke.points.first;
          final radius = stroke.options.size * 0.5;
          canvas.drawCircle(Offset(first.x, first.y), radius, strokePaint);
        } else {
          canvas.drawPath(_selectPath(stroke), strokePaint);
        }
      }
    } finally {
      if (needToRestoreCanvasLayer) canvas.restore();
    }
  }

  void _drawNonHighlighterStrokes(Canvas canvas) {
    if (strokes.isEmpty) return;
    final paint = Paint();
    final shapePaint = Paint()
      ..style = .stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final background = invert ? Colors.black : Colors.white;

    // O(1) selection lookup instead of scanning the selection list
    // for every stroke on the page (O(strokes x selected) per repaint).
    final selectedStrokes = currentSelection == null
        ? null
        : Set<Stroke>.of(currentSelection!.strokes);

    for (final stroke in strokes) {
      if (stroke.toolId == .highlighter) continue;

      var color = stroke.color.withInversion(invert);
      if (selectedStrokes?.contains(stroke) ?? false) {
        color = Color.lerp(color, primaryColor, 0.5)!;
      }

      paint.color = color;
      paint.shader = null;
      paint.maskFilter = null;
      if (stroke.toolId == .pencil) {
        if (shouldUsePencilShader(stroke.options.size)) {
          paint.color = Colors.white;
          paint.shader = page.pencilShader
            ..setFloat(0, color.r)
            ..setFloat(1, color.g)
            ..setFloat(2, color.b);
          paint.maskFilter = _getPencilMaskFilter(stroke.options.size);
        } else {
          // Fast imitation of pencil when zoomed out
          paint.color = Color.lerp(background, color, 0.6)!;
        }
      }
      final shapeColor = paint.shader != null ? color : paint.color;

      if (stroke is CircleStroke) {
        shapePaint
          ..color = shapeColor
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = max(stroke.options.size, 1.5);
        canvas.drawCircle(stroke.center, stroke.radius, shapePaint);
      } else if (stroke is RectangleStroke) {
        final strokeSize = max(stroke.options.size, 1.5);
        final isSquare = stroke.hasSquareCaps;
        shapePaint
          ..color = shapeColor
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
      } else if (stroke.isVectorShapeStroke) {
        if (stroke.drawCanonicalArrowIfMatch(
          canvas,
          color,
          stroke.options.size,
        )) {
          continue;
        }
        final isSquare = stroke.hasSquareCaps;
        shapePaint
          ..color = shapeColor
          ..strokeMiterLimit = 4.0
          ..strokeCap = isSquare ? StrokeCap.square : StrokeCap.round
          ..strokeJoin = stroke.vectorPolylineJoin
          ..strokeWidth = stroke.options.size;
        canvas.drawPath(stroke.vectorPolylinePath, shapePaint);
      } else if (_isDotStroke(stroke)) {
        final first = stroke.points.first;
        final radius = stroke.options.size * 0.5;
        paint
          ..color = color
          ..shader = null
          ..maskFilter = null
          ..style = PaintingStyle.fill;
        canvas.drawCircle(Offset(first.x, first.y), radius, paint);
      } else {
        paint.style = PaintingStyle.fill;
        canvas.drawPath(_selectPath(stroke), paint);
      }
    }
  }

  void _drawCurrentStroke(Canvas canvas) {
    if (currentStroke == null) return;

    if (currentStroke! is LaserStroke) {
      return _drawLaserStroke(canvas, currentStroke as LaserStroke);
    }

    final color = currentStroke!.color.withInversion(invert);

    if (currentStroke is CircleStroke) {
      final circle = currentStroke as CircleStroke;
      final shapePaint = Paint()
        ..color = color
        ..style = .stroke
        ..strokeWidth = circle.options.size;
      canvas.drawCircle(circle.center, circle.radius, shapePaint);
      return;
    } else if (currentStroke is RectangleStroke) {
      final rectStroke = currentStroke as RectangleStroke;
      final strokeSize = rectStroke.options.size;
      final isSquare = rectStroke.hasSquareCaps;
      final shapePaint = Paint()
        ..color = color
        ..style = .stroke
        ..strokeCap = isSquare ? StrokeCap.square : StrokeCap.round
        ..strokeJoin = isSquare ? StrokeJoin.miter : StrokeJoin.round
        ..strokeWidth = strokeSize;
      if (isSquare) {
        canvas.drawRect(rectStroke.rect, shapePaint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            rectStroke.rect,
            Radius.circular(strokeSize / 4),
          ),
          shapePaint,
        );
      }
      return;
    } else if (currentStroke!.isVectorShapeStroke) {
      if (currentStroke!.drawCanonicalArrowIfMatch(
        canvas,
        color,
        currentStroke!.options.size,
      )) {
        return;
      }
      final isSquare = currentStroke!.hasSquareCaps;
      final shapePaint = Paint()
        ..color = color
        ..style = .stroke
        ..strokeMiterLimit = 4.0
        ..strokeCap = isSquare ? StrokeCap.square : StrokeCap.round
        ..strokeJoin = currentStroke!.vectorPolylineJoin
        ..strokeWidth = currentStroke!.options.size;
      canvas.drawPath(currentStroke!.vectorPolylinePath, shapePaint);
      return;
    }

    final stroke = currentStroke!;
    final paint = Paint()
      ..color = stroke.toolId == .highlighter
          ? color.withAlpha(Highlighter.alpha)
          : color
      ..style = PaintingStyle.fill;

    if (stroke.toolId == .pencil) {
      if (shouldUsePencilShader(stroke.options.size)) {
        paint.color = Colors.white;
        paint.shader = page.pencilShader
          ..setFloat(0, color.r)
          ..setFloat(1, color.g)
          ..setFloat(2, color.b);
        paint.maskFilter = _getPencilMaskFilter(stroke.options.size);
      } else {
        final background = invert ? Colors.black : Colors.white;
        paint.color = Color.lerp(background, color, 0.6)!;
      }
    }

    // Render live stroke with the exact same path & paint as committed page.strokes
    // so there is zero visual jump when lifting the stylus.
    if (_isDotStroke(stroke)) {
      final first = stroke.points.first;
      final radius = stroke.options.size * 0.5;
      paint
        ..color = stroke.toolId == .highlighter
            ? color.withAlpha(Highlighter.alpha)
            : color
        ..shader = null
        ..maskFilter = null
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(first.x, first.y), radius, paint);
    } else {
      canvas.drawPath(_selectPath(stroke), paint);
    }
  }

  static final _laserInnerPaint = Paint()..color = const Color(0xDDffffff);

  void _drawLaserStroke(Canvas canvas, LaserStroke stroke) {
    canvas.drawPath(
      _selectPath(stroke),
      Paint()
        ..color = stroke.color.withInversion(invert)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.solid,
          stroke.options.size * 0.4,
        ),
    );
    canvas.drawPath(stroke.innerPath, _laserInnerPaint);
  }

  void _drawDetectedShape(Canvas canvas) {
    final shape = ShapePen.detectedShape;
    if (shape == null) return;

    final color = currentStroke?.color.withInversion(invert) ?? Colors.black;
    final shapePaint = Paint()
      ..color = Color.lerp(color, primaryColor, 0.5)!.withValues(alpha: 0.7)
      ..style = .stroke
      ..strokeWidth = currentStroke?.options.size ?? 3;

    switch (shape.name) {
      case null:
        break;
      case DefaultUnistrokeNames.line:
        var (firstPoint, lastPoint) = shape.convertToLine();
        (firstPoint, lastPoint) = Stroke.snapLine(
          firstPoint is PointVector
              ? firstPoint
              : PointVector.fromOffset(offset: firstPoint),
          lastPoint is PointVector
              ? lastPoint
              : PointVector.fromOffset(offset: lastPoint),
        );
        canvas.drawLine(firstPoint, lastPoint, shapePaint);
      case DefaultUnistrokeNames.rectangle:
        final rect = shape.convertToRect();
        canvas.drawRect(rect, shapePaint);
      case DefaultUnistrokeNames.circle:
        final (center, radius) = shape.convertToCircle();
        canvas.drawCircle(center, radius, shapePaint);
      case DefaultUnistrokeNames.triangle:
      case DefaultUnistrokeNames.star:
        final polygon = shape.convertToCanonicalPolygon();
        canvas.drawPath(Path()..addPolygon(polygon, true), shapePaint);
    }
  }

  void _drawSelection(Canvas canvas) {
    if (currentSelection == null) return;
    final select = Select.currentSelect;
    final selection = currentSelection!;

    // One box for everything: while selecting (lasso/rect drag) or
    // while rotating, the outline is the live `path` (the lasso, or
    // the rotated diamond mid-rotation). Once the selection is done
    // and not rotating, the outline is the clean axis-aligned
    // selection box — the same box the corner handles sit on and the
    // ↻ stem leaves from — recomputed at the current scale so its
    // padding stays constant in screen px across zooms. (The stored
    // path is rebuilt to this same box when a rotation ends; see
    // Select.rebuildSelectionPath.)
    final box = (select.doneSelecting && !select.isRotatingSelection)
        ? Select.selectionBox(selection, currentScale)
        : Rect.zero;
    final outlinePath = box.isEmpty
        ? selection.path
        : (Path()..addRect(box));

    // draw translucent fill
    canvas.drawPath(
      outlinePath,
      Paint()..color = primaryColor.withValues(alpha: 0.1),
    );

    // draw dashed stroke
    canvas.drawPath(
      dashPath(
        outlinePath,
        dashArray: CircularIntervalList([10, 10]),
      ),
      Paint()
        ..color = primaryColor
        ..strokeWidth = 3
        ..style = .stroke,
    );

    // Only show resize/endpoint handles when resize mode is toggled on
    if (!select.isResizeMode) return;

    final fill = Paint()
      ..color = primaryColor
      ..style = .fill;
    // Adaptive VISUAL radius (same rule as shape handles): small
    // selections get smaller circles so they stop covering the
    // content. Grab hit-testing in the editor is unchanged, and the
    // rotation (↻) handle below keeps its full size. Content bounds
    // (not the padded box) drive the span, or the 24px padding would
    // keep every tiny selection at nearly full size.
    final contentBounds = Select.computeSelectionBounds(selection);
    double adaptiveRadius(List<Offset> positions, Rect bounds) =>
        adaptiveHandleRadius(
          handlePositions: positions,
          bounds: bounds,
          zoom: currentScale,
        );
    Paint ringFor(double radius) {
      final safeScale =
          currentScale.isFinite && currentScale > 0 ? currentScale : 1.0;
      final rScreen = radius * safeScale;
      return Paint()
        ..color = Colors.white
        ..strokeWidth = (2.8 / safeScale.clamp(0.5, 1.5))
                .clamp(2.0, 5.0) *
            (rScreen / 11.0).clamp(0.4, 1.0)
        ..style = .stroke;
    }

    // Box the handles hang from. Mid-rotation the stored path is a
    // diamond whose axis-aligned extent can poke past the live
    // content box, so the ↻ stem starts from the union of both and
    // never crosses the dashed diamond; at rest the union is just
    // the selection box (the path was rebuilt to it on release).
    final liveBox = Select.selectionBox(selection, currentScale);
    if (liveBox.isEmpty) return;
    final handleBox = select.isRotatingSelection
        ? liveBox.expandToInclude(selection.path.getBounds())
        : liveBox;
    final aboveWouldClip =
        Select.rotationHandleAboveWouldClip(handleBox, currentScale);

    // If a single straight line is selected, draw crisp blue draggable endpoint handles!
    if (selection.strokes.length == 1 &&
        selection.shapes.isEmpty &&
        selection.images.isEmpty &&
        selection.strokes.first.isStraightLineShape &&
        selection.strokes.first.points.isNotEmpty) {
      final line = selection.strokes.first;
      final a = Offset(line.points.first.x, line.points.first.y);
      final b = Offset(line.points.last.x, line.points.last.y);
      final r = adaptiveRadius([a, b], Rect.fromPoints(a, b));
      final ring = ringFor(r);
      for (final endPt in [a, b]) {
        canvas.drawCircle(endPt, r, fill);
        canvas.drawCircle(endPt, r, ring);
      }
      // The line can be rotated by the ↻ handle too (the editor
      // hit-tests it), so paint it here as well instead of leaving
      // an invisible grab target above the box.
      Select.paintRotationHandle(canvas, handleBox, currentScale, primaryColor,
          aboveWouldClip: aboveWouldClip);
    } else if (!selection.isEmpty) {
      // 4 corner resize handles ON the corners of the dashed box —
      // but hidden while rotating: mid-gesture the outline is a
      // rotated diamond and axis-aligned corner circles would float
      // outside it. They come back on release, on the rebuilt box.
      // (Image-only selections get no corners: the editor only
      // resizes strokes/shapes, but they do get the ↻ handle below,
      // which the editor hit-tests for any non-empty selection.)
      if (!select.isRotatingSelection &&
          (selection.strokes.isNotEmpty || selection.shapes.isNotEmpty)) {
        final corners = [
          liveBox.topLeft,
          liveBox.topRight,
          liveBox.bottomRight,
          liveBox.bottomLeft,
        ];
        final r = adaptiveRadius(corners, contentBounds);
        final ring = ringFor(r);
        for (final corner in corners) {
          canvas.drawCircle(corner, r, fill);
          canvas.drawCircle(corner, r, ring);
        }
      }
      Select.paintRotationHandle(canvas, handleBox, currentScale, primaryColor,
          aboveWouldClip: aboveWouldClip);
    }
  }

  void _drawEraserCursor(Canvas canvas) {
    final pos = page.eraserCursorPos.value;
    if (pos == null) return;

    final radius = page.eraserCursorRadius;
    final safeScale =
        currentScale.isFinite && currentScale > 0 ? currentScale : 1.0;
    final strokeWidth = (1.5 / safeScale).clamp(0.6, 3.0);

    // Outer dark semi-opaque ring (visible on light pages)
    final ringPaint = Paint()
      ..color = const Color(0xAA000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * 2.0;
    canvas.drawCircle(pos, radius, ringPaint);

    // Inner thin white ring (visible on dark pages)
    ringPaint
      ..color = Colors.white
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(pos, radius, ringPaint);
  }

  static const double _pageIndicatorFontSize = 20;
  static const double _pageIndicatorPadding = 5;
  void _drawPageIndicator(Canvas canvas, Size pageSize) {
    if (!showPageIndicator) return;

    final style = ui.ParagraphStyle(
      textAlign: .end,
      textDirection: .ltr,
      maxLines: 1,
    );

    final builder = ui.ParagraphBuilder(style)
      ..pushStyle(
        ui.TextStyle(
          color: Colors.black.withInversion(invert).withValues(alpha: 0.5),
          fontSize: _pageIndicatorFontSize,
          fontFamily: defaultTextStyle.fontFamily,
          fontFamilyFallback: defaultTextStyle.fontFamilyFallback,
        ),
      )
      ..addText('${pageIndex + 1} / $totalPages');

    final paragraph = builder.build();
    try {
      paragraph.layout(
        ui.ParagraphConstraints(
          width: max(0.0, pageSize.width - 2 * _pageIndicatorPadding),
        ),
      );

      canvas.drawParagraph(
        paragraph,
        Offset(
          _pageIndicatorPadding,
          pageSize.height - _pageIndicatorPadding - _pageIndicatorFontSize * 1.2,
        ),
      );
    } finally {
      paragraph.dispose();
    }
  }

  static bool _isDotStroke(Stroke stroke) {
    if (stroke is CircleStroke ||
        stroke is RectangleStroke ||
        stroke.isVectorShapeStroke) {
      return false;
    }
    if (stroke.points.isEmpty || stroke.points.length > 16) return false;
    final first = stroke.points.first;
    for (final pt in stroke.points) {
      final dx = pt.x - first.x;
      final dy = pt.y - first.y;
      if (dx * dx + dy * dy > 16.0) return false;
    }
    return true;
  }

  static MaskFilter _getPencilMaskFilter(double size) =>
      MaskFilter.blur(BlurStyle.normal, min(size * 0.2, 3));
  bool shouldUsePencilShader(double strokeSize) =>
      currentScale >= _zoomThreshold && (strokeSize * currentScale) >= 3;

  // Keep highQualityPath active at normal tablet zoom (~0.70-0.90)
  // so pressure thinning and tapered tips always render crisply; only drop
  // to lowQuality when zoomed far out (< 0.45).
  static const _zoomThreshold = 0.45;
  Path _selectPath(Stroke stroke) => switch (currentScale) {
    < _zoomThreshold => stroke.lowQualityPath,
    _ => stroke.highQualityPath,
  };
}

/// Editable-shapes layer for an A4 page, in its own `RepaintBoundary`
/// above the dry ink ([CanvasPainter]).
///
/// Its `repaint` listenable is the controller's lightweight
/// [EditableShapesController.repaint] (merged with the page listenable in
/// `InnerCanvas` so non-drag mutations — undo, erase, add — that already
/// call `page.redrawStrokes()` still refresh the shapes). During a shape
/// drag the editor no longer calls `redrawStrokes()` per move, so only
/// this layer repaints per frame; the dry ink is untouched until the
/// pointer is released and the editor syncs/saves once.
class EditableShapesPainter extends CustomPainter {
  const new({
    super.repaint,
    required this.controller,
    required this.currentScale,
    this.invert = false,
  });

  final EditableShapesController controller;
  final double currentScale;
  final bool invert;

  @override
  void paint(Canvas canvas, Size size) {
    if (controller.shapes.isEmpty &&
        controller.selectedShape == null &&
        controller.lastSnap == null) {
      return;
    }
    // A4 page clip (the infinite whiteboard paints shapes through its
    // own painter without a page rect).
    final pageRect = Offset.zero & size;
    canvas.save();
    canvas.clipRect(pageRect);
    try {
      controller.paintOverlay(
        canvas,
        currentScale,
        visibleBounds: pageRect,
        invert: invert,
      );
    } finally {
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(EditableShapesPainter oldDelegate) =>
      controller != oldDelegate.controller ||
      currentScale != oldDelegate.currentScale ||
      invert != oldDelegate.invert;
}
