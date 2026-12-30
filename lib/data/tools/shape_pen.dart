import 'dart:math' as math;

import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_dollar_unistroke_recognizer/one_dollar_unistroke_recognizer.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_circle_stroke.dart';
import 'package:saber/components/canvas/_rectangle_stroke.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/pen.dart';
import 'package:saber/i18n/strings.g.dart';

enum ShapeKind {
  line,
  arrow,
  rectangle,
  circle,
  triangle,
  rhombus;

  String get label => switch (this) {
    ShapeKind.line => t.evoru.shapes.line,
    ShapeKind.arrow => t.evoru.shapes.arrow,
    ShapeKind.rectangle => t.evoru.shapes.rectangle,
    ShapeKind.circle => t.evoru.shapes.circle,
    ShapeKind.triangle => t.evoru.shapes.triangle,
    ShapeKind.rhombus => t.evoru.shapes.rhombus,
  };
}

class ShapePen extends Pen {
  static ShapePen currentShapePen = ShapePen();

  /// Unused legacy field kept for compatibility with CanvasPainter.
  static RecognizedUnistroke? detectedShape;
  static Duration debounceDuration = const Duration(hours: 1);
  static Duration getDebounceFromPref() => const Duration(hours: 1);

  ShapeKind selectedShape = ShapeKind.line;

  Offset? _startPos;
  EditorPage? _page;
  int _pageIndex = 0;

  new()
    : super(
        name: t.editor.pens.shapePen,
        sizeMin: 1,
        sizeMax: 25,
        sizeStep: 1,
        icon: shapePenIcon,
        options: stows.lastShapePenOptions.value,
        pressureEnabled: false,
        color: Color(stows.lastShapePenColor.value),
        toolId: .shapePen,
      );

  static const shapePenIcon = FontAwesomeIcons.shapes;

  @override
  void onDragStart(
    Offset position,
    EditorPage page,
    int pageIndex,
    double? pressure,
  ) {
    _page = page;
    _pageIndex = pageIndex;
    if (options.size < 1.5) {
      options.size = 5.0;
    }
    // Magnetic snap start point for lines/arrows!
    _startPos =
        (selectedShape == ShapeKind.line || selectedShape == ShapeKind.arrow)
        ? snapPointToExistingLines(position, page.strokes)
        : position;
    // Start with a tiny 1px offset so currentStroke is never empty during initial frame
    Pen.currentStroke = _buildShapeStroke(
      _startPos!,
      _startPos! + const Offset(1, 1),
      isComplete: false,
    );
  }

  @override
  void onDragUpdate(Offset position, double? pressure) {
    final start = _startPos;
    final page = _page;
    if (start == null || page == null) return;
    var end = position;
    if ((end - start).distance < 2.0) {
      end = start + const Offset(2, 2);
    } else if (selectedShape == ShapeKind.line ||
        selectedShape == ShapeKind.arrow) {
      end = _snapAngle(start, end);
      end = snapPointToExistingLines(end, page.strokes);
    }

    // Mutate Pen.currentStroke IN PLACE so CanvasPainter always sees live updates immediately!
    final current = Pen.currentStroke;
    if (current is RectangleStroke && selectedShape == ShapeKind.rectangle) {
      current.rect = Rect.fromPoints(start, end);
      current.markPolygonNeedsUpdating();
      return;
    } else if (current is CircleStroke && selectedShape == ShapeKind.circle) {
      final rect = Rect.fromPoints(start, end);
      current.center = rect.center;
      current.radius = math.max(
        4.0,
        math.min(rect.width.abs(), rect.height.abs()) / 2,
      );
      current.markPolygonNeedsUpdating();
      return;
    } else if (current != null &&
        current is! RectangleStroke &&
        current is! CircleStroke) {
      final pts = _computePolylinePoints(start, end);
      current.points
        ..clear()
        ..addAll([for (final p in pts) PointVector(p.dx, p.dy, 0.5)]);
      current.markPolygonNeedsUpdating();
      return;
    }

    Pen.currentStroke = _buildShapeStroke(start, end, isComplete: false);
  }

  @override
  Stroke? onDragEnd() {
    final stroke = Pen.currentStroke;
    final start = _startPos;
    Pen.currentStroke = null;
    _startPos = null;
    _page = null;
    if (stroke == null || stroke.isEmpty) return null;
    if (start != null) {
      final bounds = stroke.fastBounds;
      if (bounds.width < 5 && bounds.height < 5) return null;
    }
    return stroke
      ..options.isComplete = true
      ..options.simulatePressure = false
      ..markPolygonNeedsUpdating();
  }

  List<Offset> _computePolylinePoints(Offset start, Offset end) {
    switch (selectedShape) {
      case ShapeKind.line:
        return Stroke.samplePolyline([start, end]);
      case ShapeKind.arrow:
        const wingAngle = 32.0 * math.pi / 180.0;
        final dx = end.dx - start.dx;
        final dy = end.dy - start.dy;
        final len = math.sqrt(dx * dx + dy * dy);
        final headLen = math.min(28.0, math.max(12.0, len * 0.22));
        final ang = math.atan2(dy, dx);
        final wing1 = Offset(
          end.dx - headLen * math.cos(ang - wingAngle),
          end.dy - headLen * math.sin(ang - wingAngle),
        );
        final wing2 = Offset(
          end.dx - headLen * math.cos(ang + wingAngle),
          end.dy - headLen * math.sin(ang + wingAngle),
        );
        return Stroke.samplePolyline([start, end, wing1, end, wing2]);
      case ShapeKind.triangle:
        final rect = Rect.fromPoints(start, end);
        final top = Offset(rect.center.dx, rect.top);
        return Stroke.samplePolyline([
          top,
          rect.bottomRight,
          rect.bottomLeft,
          top,
        ]);
      case ShapeKind.rhombus:
        final rect = Rect.fromPoints(start, end);
        final top = Offset(rect.center.dx, rect.top);
        final right = Offset(rect.right, rect.center.dy);
        final bottom = Offset(rect.center.dx, rect.bottom);
        final left = Offset(rect.left, rect.center.dy);
        return Stroke.samplePolyline([top, right, bottom, left, top]);
      case ShapeKind.rectangle:
      case ShapeKind.circle:
        return [start, end];
    }
  }

  Stroke _buildShapeStroke(
    Offset start,
    Offset end, {
    required bool isComplete,
  }) {
    final page = _page!;
    final squareCaps = stows.evoruSquareLineCaps.value;
    final opts = options.copyWith(
      isComplete: true,
      simulatePressure: false,
      smoothing: 0,
      streamline: 0,
      start: StrokeEndOptions.start(cap: !squareCaps, taperEnabled: false),
      end: StrokeEndOptions.end(cap: !squareCaps, taperEnabled: false),
    );

    switch (selectedShape) {
      case ShapeKind.rectangle:
        final rect = Rect.fromPoints(start, end);
        return RectangleStroke(
          color: color,
          pressureEnabled: false,
          options: opts,
          pageIndex: _pageIndex,
          page: page,
          toolId: toolId,
          rect: rect,
        );

      case ShapeKind.circle:
        final rect = Rect.fromPoints(start, end);
        final radius = math.max(
          4.0,
          math.min(rect.width.abs(), rect.height.abs()) / 2,
        );
        return CircleStroke(
          color: color,
          pressureEnabled: false,
          options: opts,
          pageIndex: _pageIndex,
          page: page,
          toolId: toolId,
          center: rect.center,
          radius: radius,
        );

      case ShapeKind.line:
      case ShapeKind.arrow:
      case ShapeKind.triangle:
      case ShapeKind.rhombus:
        final pts = _computePolylinePoints(start, end);
        final s = Stroke(
          color: color,
          pressureEnabled: false,
          options: opts,
          pageIndex: _pageIndex,
          page: page,
          toolId: toolId,
        );
        s.points.addAll([for (final p in pts) PointVector(p.dx, p.dy, 0.5)]);
        s.markPolygonNeedsUpdating();
        return s;
    }
  }

  static Offset _snapAngle(Offset start, Offset end) {
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist < 14) return end;
    final ang = math.atan2(dy, dx);
    const step = math.pi / 4.0;
    final nearest = (ang / step).round() * step;
    if ((ang - nearest).abs() < 0.14) {
      return Offset(
        start.dx + math.cos(nearest) * dist,
        start.dy + math.sin(nearest) * dist,
      );
    }
    return end;
  }

  /// Magnetically snaps a point to nearby line endpoints or perpendicular T-junctions on existing lines.
  static Offset snapPointToExistingLines(Offset pt, List<Stroke> existingStrokes) {
    const cornerSnapDist = 24.0;
    const edgeSnapDist = 18.0;
    Offset bestCorner = pt;
    double bestCornerD = cornerSnapDist;

    for (final s in existingStrokes) {
      if (!s.isStraightLineShape) continue;
      final a = Offset(s.points.first.x, s.points.first.y);
      final b = Offset(s.points.last.x, s.points.last.y);
      for (final v in [a, b]) {
        final d = (pt - v).distance;
        if (d < bestCornerD) {
          bestCornerD = d;
          bestCorner = v;
        }
      }
    }
    if (bestCornerD < cornerSnapDist) return bestCorner;

    Offset bestEdge = pt;
    double bestEdgeD = edgeSnapDist;
    for (final s in existingStrokes) {
      if (!s.isStraightLineShape) continue;
      final a = Offset(s.points.first.x, s.points.first.y);
      final b = Offset(s.points.last.x, s.points.last.y);
      final dx = b.dx - a.dx;
      final dy = b.dy - a.dy;
      final lenSq = dx * dx + dy * dy;
      if (lenSq < 1e-4) continue;
      final t = (((pt.dx - a.dx) * dx + (pt.dy - a.dy) * dy) / lenSq).clamp(0.0, 1.0);
      final proj = Offset(a.dx + t * dx, a.dy + t * dy);
      final d = (pt - proj).distance;
      if (d < bestEdgeD) {
        bestEdgeD = d;
        bestEdge = proj;
      }
    }
    return bestEdge;
  }
}
