import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/_circle_stroke.dart';
import 'package:saber/components/canvas/_rectangle_stroke.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/whiteboard/infinite_whiteboard_model.dart';
import 'package:saber/data/extensions/color_extensions.dart';
import 'package:saber/data/tools/highlighter.dart';
import 'package:saber/data/tools/select.dart';

/// High-performance, low-RAM [CustomPainter] for the infinite whiteboard.
///
/// - Draws a procedural dot grid strictly inside [visibleWorldRect] (no giant bitmap).
/// - Applies strict viewport culling to strokes and editable shapes.
/// - Reuses the exact same vector rendering rules (square caps, miter/bevel joins,
///   retracted arrow shafts, symmetric chevrons) as the normal Editor.
class InfiniteWhiteboardPainter extends CustomPainter {
  InfiniteWhiteboardPainter({
    required this.camera,
    required this.strokes,
    required this.editableShapesController,
    required this.currentStroke,
    required this.currentSelection,
    required this.isDark,
    required this.primaryColor,
    this.eraserCursorWorld,
    this.eraserRadiusWorld = 12.0,
    super.repaint,
  });

  final InfiniteCamera camera;
  final List<Stroke> strokes;
  final EditableShapesController editableShapesController;
  final Stroke? currentStroke;
  final SelectResult? currentSelection;
  final bool isDark;
  final Color primaryColor;
  final Offset? eraserCursorWorld;
  final double eraserRadiusWorld;

  @override
  void paint(Canvas canvas, Size size) {
    final visibleWorld = camera.visibleWorldRect(size, screenMargin: 64.0);

    // 1. Procedural background (respects light/dark theme, zero offscreen bitmap)
    final bgColor = isDark ? const Color(0xFF141518) : const Color(0xFFFAFAFC);
    canvas.drawRect(Offset.zero & size, Paint()..color = bgColor);

    canvas.save();
    canvas.translate(camera.offset.dx, camera.offset.dy);
    canvas.scale(camera.scale);

    _drawProceduralDotGrid(canvas, visibleWorld);

    // 2. Strict viewport culling
    final visibleStrokes = InfiniteWhiteboardCulling.cullStrokes(
      strokes,
      visibleWorld,
    );
    final visibleShapes = InfiniteWhiteboardCulling.cullShapes(
      editableShapesController.shapes,
      visibleWorld,
    );

    // 3. Highlighter layer
    _drawHighlighterStrokes(canvas, visibleStrokes, visibleWorld);

    // 4. Opaque strokes
    _drawNonHighlighterStrokes(canvas, visibleStrokes);

    // 5. Editable shapes (only visible ones)
    final shapePaint = Paint()..style = PaintingStyle.stroke;
    for (final shape in visibleShapes) {
      shape.paint(canvas, shapePaint);
    }

    // 6. Active stroke being drawn
    if (currentStroke != null) {
      _drawSingleStroke(canvas, currentStroke!, isLive: true);
    }

    // 7. Selection lasso + selected bounds
    _drawSelection(canvas);

    // 8. Active editable shape handles overlay
    editableShapesController.paintOverlay(canvas, camera.scale);

    // 9. Eraser cursor
    if (eraserCursorWorld != null) {
      final cursorPaint = Paint()
        ..color = primaryColor.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 / camera.scale;
      canvas.drawCircle(eraserCursorWorld!, eraserRadiusWorld, cursorPaint);
    }

    canvas.restore();
  }

  void _drawProceduralDotGrid(Canvas canvas, Rect visibleWorld) {
    // Adaptive grid spacing so zoomed-out views stay crisp and fast
    double spacing = 32.0;
    if (camera.scale < 0.45) {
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
      ..style = PaintingStyle.fill;

    for (double x = startX; x <= endX; x += spacing) {
      for (double y = startY; y <= endY; y += spacing) {
        canvas.drawCircle(Offset(x, y), dotRadius, dotPaint);
      }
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

  void _drawHighlighterStrokes(
    Canvas canvas,
    List<Stroke> visibleStrokes,
    Rect visibleWorld,
  ) {
    final layerPaint = Paint()
      ..blendMode = isDark ? BlendMode.lighten : BlendMode.darken
      ..color = Colors.white.withAlpha(Highlighter.alpha);
    bool layerOpen = false;
    Color? lastColor;
    final strokePaint = Paint()..style = PaintingStyle.fill;

    for (final stroke in visibleStrokes) {
      if (stroke.toolId != .highlighter) continue;
      final color = stroke.color.withValues(alpha: 1).withInversion(isDark);
      if (color != lastColor) {
        if (layerOpen) canvas.restore();
        canvas.saveLayer(visibleWorld, layerPaint);
        layerOpen = true;
        lastColor = color;
      }
      strokePaint.color = color;
      if (_isDotStroke(stroke)) {
        final first = stroke.points.first;
        canvas.drawCircle(
          Offset(first.x, first.y),
          math.max(stroke.options.size * 0.5, 2.0),
          strokePaint,
        );
      } else {
        canvas.drawPath(
          camera.scale < 0.6 ? stroke.lowQualityPath : stroke.highQualityPath,
          strokePaint,
        );
      }
    }
    if (layerOpen) canvas.restore();
  }

  void _drawNonHighlighterStrokes(Canvas canvas, List<Stroke> visibleStrokes) {
    final selectedStrokes = currentSelection == null
        ? null
        : Set<Stroke>.of(currentSelection!.strokes);

    for (final stroke in visibleStrokes) {
      if (stroke.toolId == .highlighter) continue;
      final isSelected = selectedStrokes?.contains(stroke) ?? false;
      _drawSingleStroke(canvas, stroke, isSelected: isSelected);
    }
  }

  void _drawSingleStroke(
    Canvas canvas,
    Stroke stroke, {
    bool isSelected = false,
    bool isLive = false,
  }) {
    var color = stroke.color.withInversion(isDark);
    if (isSelected) {
      color = Color.lerp(color, primaryColor, 0.5)!;
    }

    if (stroke is CircleStroke) {
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = math.max(stroke.options.size, 1.5);
      canvas.drawCircle(stroke.center, stroke.radius, paint);
      return;
    }

    if (stroke is RectangleStroke) {
      final strokeSize = math.max(stroke.options.size, 1.5);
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
      final isSquare = stroke.hasSquareCaps;
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeMiterLimit = 4.0
        ..strokeCap = isSquare ? StrokeCap.square : StrokeCap.round
        ..strokeJoin = stroke.vectorPolylineJoin
        ..strokeWidth = math.max(stroke.options.size, 1.5);
      canvas.drawPath(stroke.vectorPolylinePath, paint);
      return;
    }

    final fillPaint = Paint()
      ..color = (isLive && stroke.toolId == .highlighter)
          ? color.withAlpha(Highlighter.alpha)
          : color
      ..style = PaintingStyle.fill;

    if (_isDotStroke(stroke)) {
      final first = stroke.points.first;
      canvas.drawCircle(
        Offset(first.x, first.y),
        math.max(stroke.options.size * 0.5, 2.0),
        fillPaint,
      );
      return;
    }

    final path = isLive
        ? stroke.highQualityPath
        : (camera.scale < 0.6 ? stroke.lowQualityPath : stroke.highQualityPath);
    canvas.drawPath(path, fillPaint);
  }

  void _drawSelection(Canvas canvas) {
    final sel = currentSelection;
    if (sel == null) return;
    final selPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0 / camera.scale;
    canvas.drawPath(sel.path, selPaint);

    final fillPaint = Paint()
      ..color = primaryColor.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    canvas.drawPath(sel.path, fillPaint);
  }

  static bool _isDotStroke(Stroke stroke) {
    if (stroke.points.isEmpty) return false;
    if (stroke.points.length == 1) return true;
    if (stroke.points.length > 3) return false;
    final first = stroke.points.first;
    final last = stroke.points.last;
    return first.distanceSquaredTo(last) <= 4.0;
  }

  @override
  bool shouldRepaint(covariant InfiniteWhiteboardPainter oldDelegate) => true;
}
