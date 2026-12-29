import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/_circle_stroke.dart';
import 'package:saber/components/canvas/_rectangle_stroke.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/data/tools/_tool.dart';
import 'package:sbn/tool_id.dart';

class Select extends Tool {
  new _();

  static final _currentSelect = Select._();
  static Select get currentSelect => _currentSelect;

  /// The minimum ratio of points inside a stroke or image
  /// for it to be selected.
  static const minPercentInside = 0.7;

  var selectResult = SelectResult(
    pageIndex: -1,
    strokes: const [],
    images: const [],
    shapes: const [],
    path: Path(),
    pageIndexStart: null,
  );
  var doneSelecting = false;
  var isResizeMode = false;

  @override
  ToolId get toolId => .select;

  void unselect() {
    doneSelecting = false;
    isResizeMode = false;
    selectResult.pageIndex = -1;
  }

  Color? getDominantStrokeColor() {
    if (!doneSelecting) return null;
    if (selectResult.strokes.isEmpty) return null;

    final colorDistribution = <Color, int>{};
    for (final stroke in selectResult.strokes) {
      colorDistribution.update(
        stroke.color,
        (value) => value + stroke.length,
        ifAbsent: () => stroke.length,
      );
    }
    assert(colorDistribution.isNotEmpty);

    return colorDistribution.entries.reduce((a, b) {
      return a.value > b.value ? a : b;
    }).key;
  }

  final List<Offset> _dragPoints = [];

  void onDragStart(Offset position, int pageIndex) {
    doneSelecting = false;
    isResizeMode = false;
    _dragPoints
      ..clear()
      ..add(position);
    selectResult = SelectResult(
      pageIndex: pageIndex,
      strokes: [],
      images: [],
      shapes: [],
      path: Path(),
      pageIndexStart: pageIndex,
    );
    selectResult.path.moveTo(position.dx, position.dy);
    onDragUpdate(position);
  }

  void onDragUpdate(Offset position) {
    if (_dragPoints.isEmpty || (_dragPoints.last - position).distance >= 4.0) {
      _dragPoints.add(position);
    }
    selectResult.path.lineTo(position.dx, position.dy);
  }

  static double distanceToSegment(Offset p, Offset a, Offset b) {
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    final lenSq = dx * dx + dy * dy;
    if (lenSq < 1e-4) return (p - a).distance;
    final t = (((p.dx - a.dx) * dx + (p.dy - a.dy) * dy) / lenSq).clamp(
      0.0,
      1.0,
    );
    return (p - Offset(a.dx + t * dx, a.dy + t * dy)).distance;
  }

  static double distanceToStroke(Offset pt, Stroke s) {
    if (s is CircleStroke) {
      return ((pt - s.center).distance - s.radius).abs();
    } else if (s is RectangleStroke) {
      final r = s.rect;
      final dTop = distanceToSegment(pt, r.topLeft, r.topRight);
      final dRight = distanceToSegment(pt, r.topRight, r.bottomRight);
      final dBottom = distanceToSegment(pt, r.bottomLeft, r.bottomRight);
      final dLeft = distanceToSegment(pt, r.topLeft, r.bottomLeft);
      var best = dTop;
      if (dRight < best) best = dRight;
      if (dBottom < best) best = dBottom;
      if (dLeft < best) best = dLeft;
      return best;
    } else if (s.isStraightLineShape) {
      return distanceToSegment(
        pt,
        Offset(s.points.first.x, s.points.first.y),
        Offset(s.points.last.x, s.points.last.y),
      );
    }
    double best = double.infinity;
    final poly = s.lowQualityPolygon;
    for (int i = 0; i < poly.length; i++) {
      final d = (pt - poly[i]).distance;
      if (d < best) best = d;
    }
    return best;
  }

  static Rect computeStrokesBounds(List<Stroke> strokes) {
    if (strokes.isEmpty) return Rect.zero;
    Rect? acc;
    for (final s in strokes) {
      final Rect b;
      if (s is CircleStroke) {
        b = Rect.fromCircle(center: s.center, radius: s.radius);
      } else if (s is RectangleStroke) {
        b = s.rect;
      } else {
        b = s.highQualityPath.getBounds();
      }
      acc = acc == null ? b : acc.expandToInclude(b);
    }
    return acc ?? Rect.zero;
  }

  static Rect computeShapesBounds(List<EditableShape> shapes) {
    if (shapes.isEmpty) return Rect.zero;
    Rect? acc;
    for (final s in shapes) {
      final b = s.bounds;
      acc = acc == null ? b : acc.expandToInclude(b);
    }
    return acc ?? Rect.zero;
  }

  static Rect computeSelectionBounds(SelectResult result) {
    Rect? acc;
    if (result.strokes.isNotEmpty) {
      final sb = computeStrokesBounds(result.strokes);
      if (!sb.isEmpty || sb != Rect.zero) acc = sb;
    }
    if (result.shapes.isNotEmpty) {
      final eb = computeShapesBounds(result.shapes);
      if (!eb.isEmpty || eb != Rect.zero) {
        acc = acc == null ? eb : acc.expandToInclude(eb);
      }
    }
    return acc ?? Rect.zero;
  }

  /// Selects a single stroke tapped at [position] on [pageIndex].
  /// Returns true if a stroke was selected.
  bool selectAtTap(
    Offset position,
    int pageIndex,
    List<Stroke> strokes, {
    double hitRadius = 34.0,
  }) {
    Stroke? best;
    double bestDist = hitRadius;
    // Prefer straight lines & shapes slightly when overlapping
    for (final s in strokes.reversed) {
      final d = distanceToStroke(position, s);
      if (d < bestDist) {
        bestDist = d;
        best = s;
      }
    }
    if (best == null) {
      unselect();
      return false;
    }
    doneSelecting = true;
    isResizeMode = false;
    final box = computeStrokesBounds([best]).inflate(24);
    selectResult = SelectResult(
      pageIndex: pageIndex,
      strokes: [best],
      images: [],
      shapes: [],
      path: Path()..addRect(box),
      pageIndexStart: pageIndex,
    );
    return true;
  }

  /// Adds the indices of any [strokes], [images], and editable shapes inside the selection area.
  void onDragEnd(
    List<Stroke> strokes,
    List<EditorImage> images, [
    EditableShapesController? shapesController,
  ]) {
    selectResult.path.close();
    doneSelecting = true;
    isResizeMode = false;

    for (int i = 0; i < strokes.length; i++) {
      final stroke = strokes[i];
      final percentInside = polygonPercentInside(
        selectResult.path,
        stroke.lowQualityPolygon,
      );
      if (percentInside > minPercentInside) {
        selectResult.strokes.add(stroke);
      }
    }

    for (int i = 0; i < images.length; i++) {
      final image = images[i];
      final percentInside = rectPercentInside(selectResult.path, image.dstRect);
      if (percentInside >= minPercentInside) {
        selectResult.images.add(image);
      }
    }

    if (shapesController != null) {
      final matchedShapes = shapesController.findShapesInLasso(
        selectResult.path,
      );
      selectResult.shapes.addAll(matchedShapes);
    }

    // Fallback: if lasso crossed/touched a line or shape without enclosing 70% of it, select it!
    if (selectResult.strokes.isEmpty &&
        selectResult.images.isEmpty &&
        selectResult.shapes.isEmpty) {
      Stroke? bestHit;
      double bestDist = 26.0;
      final probePts = _dragPoints.isNotEmpty
          ? _dragPoints
          : [selectResult.path.getBounds().center];
      for (final s in strokes.reversed) {
        for (final pt in probePts) {
          final d = distanceToStroke(pt, s);
          if (d < bestDist) {
            bestDist = d;
            bestHit = s;
          }
        }
      }
      if (bestHit != null) {
        selectResult.strokes.add(bestHit);
      } else if (shapesController != null) {
        for (final shape in shapesController.shapes.reversed) {
          if (probePts.any((pt) => shape.hitTestBody(pt, 26.0))) {
            selectResult.shapes.add(shape);
            break;
          }
        }
      }
    }

    if ((selectResult.strokes.isNotEmpty || selectResult.shapes.isNotEmpty) &&
        selectResult.images.isEmpty) {
      final box = computeSelectionBounds(selectResult).inflate(24);
      selectResult.path = Path()..addRect(box);
    }
  }

  static double rectPercentInside(Path selection, Rect rect) {
    const int gridSize = 5;
    final gridCellWidth = rect.width / (gridSize - 1);
    final gridCellHeight = rect.height / (gridSize - 1);

    int pointsInside = 0;
    for (int x = 0; x < gridSize; x++) {
      for (int y = 0; y < gridSize; y++) {
        if (selection.contains(
          Offset(rect.left + gridCellWidth * x, rect.top + gridCellHeight * y),
        )) {
          pointsInside++;
        }
      }
    }

    // times 1.25 because the grid is not very accurate
    return pointsInside / (gridSize * gridSize) * 1.25;
  }

  static double polygonPercentInside(Path selection, List<Offset> polygon) {
    int pointsInside = 0;
    for (final point in polygon) {
      if (selection.contains(point)) {
        pointsInside++;
      }
    }
    return pointsInside / polygon.length;
  }
}

class SelectResult {
  int pageIndex;
  final List<Stroke> strokes;
  final List<EditorImage> images;
  final List<EditableShape> shapes;
  Path path;
  int? pageIndexStart;

  new({
    required this.pageIndex,
    required this.strokes,
    required this.images,
    this.shapes = const [],
    required this.path,
    required this.pageIndexStart,
  });

  bool get isEmpty {
    return strokes.isEmpty && images.isEmpty && shapes.isEmpty;
  }

  SelectResult copyWith({
    int? pageIndex,
    List<Stroke>? strokes,
    List<EditorImage>? images,
    List<EditableShape>? shapes,
    Path? path,
    int? pageIndexStart,
  }) {
    return SelectResult(
      pageIndex: pageIndex ?? this.pageIndex,
      strokes: strokes ?? this.strokes,
      images: images ?? this.images,
      shapes: shapes ?? this.shapes,
      path: path ?? this.path,
      pageIndexStart: pageIndexStart ?? this.pageIndexStart,
    );
  }
}
