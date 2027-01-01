import 'dart:math' as math;
import 'dart:typed_data' show Float64List;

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

  /// True while the user is dragging the rotation (↻) handle. Hosts
  /// (editor / infinite whiteboard) own the gesture, but painters only
  /// see this tool, so they read the flag from here: while it is set,
  /// `selectResult.path` is the rotated outline (a diamond at ~45°) and
  /// the axis-aligned corner handles must stay hidden; on release the
  /// host rebuilds the path as a clean axis-aligned box (see
  /// [rebuildSelectionPath]) and clears this flag.
  var isRotatingSelection = false;

  /// Rectangular selection instead of free lasso. Hosts set this from
  /// the persisted preference before a drag starts.
  var rectangleMode = false;
  Offset? _rectDragStart;
  Offset? _rectDragCurrent;
  Rect? get rectangleDragRect => _rectDragStart == null || _rectDragCurrent == null
      ? null
      : Rect.fromPoints(_rectDragStart!, _rectDragCurrent!);

  static Offset rotatePoint(Offset p, Offset pivot, double angleRad) {
    final c = math.cos(angleRad), sn = math.sin(angleRad);
    final d = p - pivot;
    return pivot + Offset(d.dx * c - d.dy * sn, d.dx * sn + d.dy * c);
  }

  /// Soft snap to multiples of 45 degrees within ~4 degrees.
  static double snapRotationAngle(double angleRad) {
    const step = math.pi / 4;
    final nearest = (angleRad / step).round() * step;
    return (angleRad - nearest).abs() <= 4 * math.pi / 180 ? nearest : angleRad;
  }

  /// Padding (screen px) between the selected content and the
  /// selection box. The dashed outline, the 4 corner handles and the
  /// rotation (↻) handle stem all derive from the SAME box:
  /// `computeSelectionBounds(result).inflate(padding / scale)`
  /// (see [selectionBox]). Before this, the dashed outline used the
  /// padded `path` while the corners/↻ used the unpadded content
  /// bounds, so the blue circles floated inside the dashed box and
  /// the ↻ circle (26/scale from the content edge) landed right on
  /// the dashed line (24/scale from the content edge).
  static const double selectionBoxPadding = 24.0;

  /// The one selection box: axis-aligned content bounds inflated by
  /// [selectionBoxPadding] screen px at [scale]. Empty selections
  /// yield [Rect.zero].
  static Rect selectionBox(SelectResult result, double scale) {
    if (result.isEmpty) return Rect.zero;
    final content = computeSelectionBounds(result);
    return content.inflate(selectionBoxPadding / scale.clamp(0.1, 10.0));
  }

  /// Rebuilds [SelectResult.path] as a clean axis-aligned rectangle:
  /// [selectionBox] around the (possibly rotated) content. Called
  /// when a rotation drag ends and after undo/redo of a rotation, so
  /// the outline never stays as the rotated diamond that
  /// [applyRotation] produces mid-gesture. Returns the box.
  static Rect rebuildSelectionPath(SelectResult result, double scale) {
    final box = selectionBox(result, scale);
    if (!box.isEmpty) {
      result.path = Path()..addRect(box);
    }
    return box;
  }

  /// Radius (world units) of the rotation (↻) handle circle.
  static double rotationHandleRadius(double scale) =>
      13.0 / scale.clamp(0.45, 1.5);

  /// Distance (world units) from the selection-box edge to the centre
  /// of the ↻ circle. Always strictly greater than
  /// [rotationHandleRadius], so the whole circle — not just its
  /// centre — sits outside the box, clear of the dashed outline and
  /// of the content, at every zoom.
  static double rotationHandleGap(double scale) =>
      rotationHandleRadius(scale) + 14.0 / scale.clamp(0.45, 1.5);

  /// Position of the 5th (rotation) handle: outside [box] (the padded
  /// selection box, see [selectionBox]), centred above it; below it
  /// if [aboveWouldClip]. The stem starts at the box edge and runs
  /// outward, so it never crosses the dashed outline or the content.
  static Offset rotationHandlePosition(Rect box, double scale,
      {bool aboveWouldClip = false}) {
    final gap = rotationHandleGap(scale);
    return Offset(
        box.center.dx, aboveWouldClip ? box.bottom + gap : box.top - gap);
  }

  /// True if the ↻ handle above [box] would cross [topLimit] (page
  /// coordinates in the editor, so 0; hosts with a camera convert the
  /// handle's top edge to screen space themselves). Accounts for the
  /// full handle extent (gap + radius), not just its centre.
  static bool rotationHandleAboveWouldClip(Rect box, double scale,
      {double topLimit = 0}) {
    return box.top - rotationHandleGap(scale) - rotationHandleRadius(scale) <
        topLimit;
  }

  /// Draws the 5th rotation handle: stem from the selection-box edge
  /// outward + circle with a curved-arrow (↻) glyph stroked inside,
  /// sized in screen px. [box] must be the padded selection box (see
  /// [selectionBox]) so the stem starts exactly on the dashed edge.
  static void paintRotationHandle(Canvas canvas, Rect box, double scale,
      Color color, {bool aboveWouldClip = false}) {
    final pos = rotationHandlePosition(box, scale,
        aboveWouldClip: aboveWouldClip);
    final edge = Offset(box.center.dx, aboveWouldClip ? box.bottom : box.top);
    final r = rotationHandleRadius(scale);
    // Stem only up to the circle's rim: it touches the dashed edge at
    // [edge] and otherwise stays strictly outside the box.
    final stemEnd = pos + Offset(0, aboveWouldClip ? -r : r);
    canvas.drawLine(
        edge,
        stemEnd,
        Paint()
          ..color = color
          ..strokeWidth = 2.0 / scale.clamp(0.5, 1.5));
    canvas.drawCircle(pos, r, Paint()..color = color);
    canvas.drawCircle(
        pos,
        r,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 / scale.clamp(0.5, 1.5));
    // Curved arrow arc + arrowhead.
    final arcPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.22
      ..strokeCap = StrokeCap.round;
    final arcRect = Rect.fromCircle(center: pos, radius: r * 0.55);
    canvas.drawArc(arcRect, -math.pi * 0.35, math.pi * 1.45, false, arcPaint);
    final tipAngle = -math.pi * 0.35 + math.pi * 1.45;
    final tip = pos +
        Offset(math.cos(tipAngle), math.sin(tipAngle)) * (r * 0.55);
    final tangent = Offset(-math.sin(tipAngle), math.cos(tipAngle));
    final normal = Offset(math.cos(tipAngle), math.sin(tipAngle));
    final head = Path()
      ..moveTo(tip.dx + tangent.dx * r * 0.42,
          tip.dy + tangent.dy * r * 0.42)
      ..lineTo(tip.dx - normal.dx * r * 0.34, tip.dy - normal.dy * r * 0.34)
      ..lineTo(tip.dx + normal.dx * r * 0.34, tip.dy + normal.dy * r * 0.34)
      ..close();
    canvas.drawPath(head, Paint()..color = Colors.white);
  }

  /// Rotates every selected item by [deltaAngle] around [pivot] in one
  /// step, including the selection outline path.
  static void applyRotation(
      SelectResult result, Offset pivot, double deltaAngle) {
    if (deltaAngle == 0) return;
    for (final stroke in result.strokes) {
      stroke.rotateAround(pivot, deltaAngle);
    }
    for (final shape in result.shapes) {
      shape.rotateAround(pivot, deltaAngle);
    }
    for (final image in result.images) {
      final center = rotatePoint(image.dstRect.center, pivot, deltaAngle);
      image.rotation += deltaAngle;
      image.dstRect = Rect.fromCenter(
          center: center,
          width: image.dstRect.width,
          height: image.dstRect.height);
    }
    final c = math.cos(deltaAngle), sn = math.sin(deltaAngle);
    // Matrix4 column-major rotation about pivot.
    result.path = result.path.transform(Float64List.fromList([
      c, sn, 0, 0, -sn, c, 0, 0, 0, 0, 1, 0,
      pivot.dx - c * pivot.dx + sn * pivot.dy,
      pivot.dy - sn * pivot.dx - c * pivot.dy,
      0, 1,
    ]));
  }

  @override
  ToolId get toolId => .select;

  void unselect() {
    doneSelecting = false;
    isResizeMode = false;
    isRotatingSelection = false;
    _dragPoints.clear();
    selectResult = SelectResult(
      pageIndex: -1,
      strokes: const [],
      images: const [],
      shapes: const [],
      path: Path(),
      pageIndexStart: null,
    );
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
    isRotatingSelection = false;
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
    _rectDragStart = rectangleMode ? position : null;
    _rectDragCurrent = rectangleMode ? position : null;
    selectResult.path.moveTo(position.dx, position.dy);
    onDragUpdate(position);
  }

  void onDragUpdate(Offset position, {double minPointDistance = 2.0}) {
    if (rectangleMode && _rectDragStart != null) {
      _rectDragCurrent = position;
      _dragPoints
        ..clear()
        ..addAll([
          _rectDragStart!,
          Offset(position.dx, _rectDragStart!.dy),
          position,
          Offset(_rectDragStart!.dx, position.dy),
        ]);
      selectResult.path = Path()
        ..addRect(Rect.fromPoints(_rectDragStart!, position));
      return;
    }
    if (_dragPoints.isEmpty ||
        (_dragPoints.last - position).distance >= minPointDistance) {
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

  static Rect _strokeBounds(Stroke s) {
    if (s is CircleStroke) {
      final pad = s.options.size * 0.5 + 2.0;
      return Rect.fromCircle(center: s.center, radius: s.radius + pad);
    }
    if (s is RectangleStroke) {
      // fastBounds is the axis-aligned box of the ROTATED corners
      // (already inflated by half the stroke size); s.rect alone
      // would under-report a rotated rectangle and the rebuilt
      // selection box would clip its corners.
      return s.fastBounds.inflate(2.0);
    }
    return s.fastBounds;
  }

  static Rect computeStrokesBounds(List<Stroke> strokes) {
    if (strokes.isEmpty) return Rect.zero;
    Rect? acc;
    for (final s in strokes) {
      final Rect b = _strokeBounds(s);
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
    for (final image in result.images) {
      // A rotated image's axis-aligned extent is the box of its
      // rotated corners, not dstRect (which keeps the unrotated
      // width/height); otherwise the selection box clips it at 45°.
      var imageBounds = image.dstRect;
      if (image.rotation != 0) {
        final r = image.dstRect;
        Rect? rotated;
        for (final corner in [
          r.topLeft,
          r.topRight,
          r.bottomRight,
          r.bottomLeft,
        ]) {
          final p = rotatePoint(corner, r.center, image.rotation);
          final pointRect = Rect.fromPoints(p, p);
          rotated =
              rotated == null ? pointRect : rotated.expandToInclude(pointRect);
        }
        imageBounds = rotated ?? r;
      }
      acc = acc == null ? imageBounds : acc.expandToInclude(imageBounds);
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
    final box = computeStrokesBounds([best]).inflate(selectionBoxPadding);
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

  /// Structural/large stroke threshold (px) for Pass 2 anti-drag guard.
  static const double _structuralMaxExtent = 160.0;
  static const int _maxExpansionHops = 2;
  static const double _fractionMaxHorizontalWidth = 180.0;
  static const double _fractionMaxDiagonalLength = 120.0;
  static const double _fractionNeighborTolerance = 8.0;
  static const double _fractionBetweenMargin = 28.0;
  static const double _fractionDirectVerticalDist = 14.0;

  /// Adds any [strokes], [images], and editable shapes that intersect or
  /// have at least one point inside the lasso selection polygon.
  ///
  /// Uses two passes:
  /// - Pass 1 (Direct selection, NO restrictions): every stroke with a point
  ///   inside the lasso polygon or a segment crossing the lasso border enters
  ///   the selection, including long lines (>160 px), table borders, and shapePen.
  /// - Pass 2 (Local expansion, up to 2 transitive hops): pulls in touching or
  ///   near-touching writing strokes (e.g. both parts of "T", "H", "A", "+")
  ///   while ignoring shapePen and large structural strokes (>160 px), plus a
  ///   targeted exception for isolated short fraction bars ("1/2" vertical or "/").
  void onDragEnd(
    List<Stroke> strokes,
    List<EditorImage> images, [
    EditableShapesController? shapesController,
    double scale = 1.0,
  ]) {
    final safeScale = scale.clamp(0.10, 10.0);
    if (rectangleMode && rectangleDragRect != null) {
      final rect = rectangleDragRect!;
      doneSelecting = true;
      isResizeMode = false;
      for (final stroke in strokes) {
        if (boundsTouchOrOverlap(_strokeBounds(stroke), rect)) {
          selectResult.strokes.add(stroke);
        }
      }
      for (final image in images) {
        if (boundsTouchOrOverlap(image.dstRect, rect)) {
          selectResult.images.add(image);
        }
      }
      if (shapesController != null) {
        for (final shape in shapesController.shapes) {
          // Same strict table rule as the free lasso: a table piece
          // only enters when really enclosed whole (4 corners of a
          // table rect, both endpoints of a table line), so boxing
          // text inside a cell never grabs the table.
          final linkId = shape.linkId;
          if (linkId != null && linkId.startsWith('table_')) {
            final anchors = switch (shape) {
              EditableLine line => [line.start, line.end],
              _ => shape.handles,
            };
            if (anchors.every(rect.contains)) {
              selectResult.shapes.add(shape);
            }
          } else if (boundsTouchOrOverlap(shape.bounds, rect)) {
            selectResult.shapes.add(shape);
          }
        }
      }
      _rectDragStart = null;
      _rectDragCurrent = null;
      if (selectResult.isEmpty) {
        unselect();
        return;
      }
      if (computeSelectionBounds(selectResult).isEmpty) {
        selectResult.path = Path()..addRect(rect);
      } else {
        rebuildSelectionPath(selectResult, safeScale);
      }
      return;
    }
    selectResult.path.close();
    doneSelecting = true;
    isResizeMode = false;

    final lassoBounds = selectResult.path.getBounds();
    final lassoPolygon = List<Offset>.unmodifiable(_dragPoints);

    // Precompute fast bounds once per stroke for O(1) pre-filtering.
    final strokeBounds = List<Rect>.generate(
      strokes.length,
      (i) => _strokeBounds(strokes[i]),
      growable: false,
    );
    final selectedIndices = <int>{};

    // Pass 1 — Direct selection (NO restrictions)
    for (int i = 0; i < strokes.length; i++) {
      final stroke = strokes[i];
      if (strokeIntersectsLasso(
        stroke,
        selectResult.path,
        lassoPolygon,
        lassoBounds,
      )) {
        selectedIndices.add(i);
      }
    }

    for (int i = 0; i < images.length; i++) {
      final image = images[i];
      if (rectIntersectsLasso(
        image.dstRect,
        selectResult.path,
        lassoPolygon,
        lassoBounds,
      )) {
        selectResult.images.add(image);
      }
    }

    if (shapesController != null) {
      final matchedShapes = shapesController.findShapesInLasso(
        selectResult.path,
        lassoPolygon: lassoPolygon,
        hitTolerance: 6.0 / safeScale,
      );
      selectResult.shapes.addAll(matchedShapes);
    }

    // Preserve original page z-order in selectResult.strokes
    for (int i = 0; i < strokes.length; i++) {
      if (selectedIndices.contains(i)) {
        selectResult.strokes.add(strokes[i]);
      }
    }

    if (selectResult.isEmpty) {
      unselect();
      return;
    }

    if ((selectResult.strokes.isNotEmpty || selectResult.shapes.isNotEmpty) &&
        selectResult.images.isEmpty) {
      rebuildSelectionPath(selectResult, safeScale);
    }
  }

  static bool _isLargeStroke(Rect bounds) {
    return bounds.width > _structuralMaxExtent ||
        bounds.height > _structuralMaxExtent;
  }

  static bool _isStructuralOrShape(Stroke stroke, Rect bounds) {
    if (stroke.toolId == ToolId.shapePen) return true;
    if (stroke is CircleStroke || stroke is RectangleStroke) return true;
    return _isLargeStroke(bounds);
  }

  static _FractionBarKind _classifyFractionBarCandidate(
    Stroke stroke,
    Rect bounds,
  ) {
    if (stroke is CircleStroke || stroke is RectangleStroke) {
      return _FractionBarKind.none;
    }
    final pts = stroke.rawCenterPoints;
    if (pts.length < 2) return _FractionBarKind.none;

    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;
    for (final p in pts) {
      if (p.dx < minX) minX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy > maxY) maxY = p.dy;
    }
    final w = maxX - minX;
    final h = maxY - minY;

    // 1. Short horizontal / nearly-horizontal bar
    if (w >= 8.0 &&
        w <= _fractionMaxHorizontalWidth &&
        h <= math.max(14.0, w * 0.25)) {
      return _FractionBarKind.horizontal;
    }

    // 2. Short diagonal "/" bar (length <= 120 px)
    final diagLen = math.sqrt(w * w + h * h);
    if (diagLen >= 8.0 &&
        diagLen <= _fractionMaxDiagonalLength &&
        w >= 4.0 &&
        h >= 4.0) {
      final a = pts.first;
      final b = pts.last;
      final chord = (b - a).distance;
      if (chord >= 8.0 && chord <= _fractionMaxDiagonalLength) {
        final maxDev = math.max(10.0, chord * 0.22);
        bool roughlyStraight = true;
        for (int i = 1; i < pts.length - 1; i++) {
          if (distanceToSegment(pts[i], a, b) > maxDev) {
            roughlyStraight = false;
            break;
          }
        }
        if (roughlyStraight) {
          return _FractionBarKind.diagonal;
        }
      }
    }

    return _FractionBarKind.none;
  }

  static bool _touchesStructuralOrShape(
    int candidateIdx,
    List<Stroke> strokes,
    List<Rect> strokeBounds,
    double tolerance,
  ) {
    final candidate = strokes[candidateIdx];
    final inflated = strokeBounds[candidateIdx].inflate(tolerance);
    for (int i = 0; i < strokes.length; i++) {
      if (i == candidateIdx) continue;
      final other = strokes[i];
      final otherBounds = strokeBounds[i];
      if (other.toolId != ToolId.shapePen &&
          other is! CircleStroke &&
          other is! RectangleStroke &&
          !_isLargeStroke(otherBounds)) {
        continue;
      }
      if (!boundsTouchOrOverlap(inflated, otherBounds)) continue;
      if (_strokeToStrokeDistance(candidate, other) <= tolerance) {
        return true;
      }
    }
    return false;
  }

  static bool _shouldIncludeFractionBar(
    Stroke bar,
    Rect barBounds,
    _FractionBarKind kind,
    List<int> writingSelected,
    List<Stroke> strokes,
    List<Rect> strokeBounds,
  ) {
    if (kind == _FractionBarKind.horizontal) {
      bool hasAbove = false;
      bool hasBelow = false;
      final barCenterY = barBounds.center.dy;
      final searchBounds = Rect.fromLTRB(
        barBounds.left,
        barBounds.top - _fractionBetweenMargin,
        barBounds.right,
        barBounds.bottom + _fractionBetweenMargin,
      );

      for (final idx in writingSelected) {
        final sb = strokeBounds[idx];
        if (!boundsTouchOrOverlap(searchBounds, sb)) continue;
        // Horizontal overlap check
        if (sb.right < barBounds.left || sb.left > barBounds.right) continue;

        final vGap = _verticalGap(barBounds, sb);
        // Direct proximity rule (<= 14 px vertical distance with horizontal overlap)
        if (vGap <= _fractionDirectVerticalDist) {
          return true;
        }
        // "In-between" rule (up to ~28 px above and below)
        if (vGap <= _fractionBetweenMargin) {
          if (sb.center.dy < barCenterY) {
            hasAbove = true;
          } else if (sb.center.dy > barCenterY) {
            hasBelow = true;
          }
          if (hasAbove && hasBelow) return true;
        }
      }
      return false;
    }

    // Diagonal "/" bar
    bool hasLeft = false;
    bool hasRight = false;
    final barCenterX = barBounds.center.dx;
    final expanded = barBounds.inflate(_fractionBetweenMargin);

    for (final idx in writingSelected) {
      final sel = strokes[idx];
      final sb = strokeBounds[idx];
      if (!boundsTouchOrOverlap(expanded, sb)) continue;

      final directThreshold =
          math.max(bar.options.size, sel.options.size) * 0.9 + 6.0;
      if (boundsTouchOrOverlap(barBounds.inflate(directThreshold), sb) &&
          _strokeToStrokeDistance(bar, sel) <= directThreshold) {
        return true;
      }

      // "In-between" rule on both sides of diagonal "/"
      final vGap = _verticalGap(barBounds, sb);
      final hGap = _horizontalGap(barBounds, sb);
      if (vGap <= _fractionBetweenMargin && hGap <= _fractionBetweenMargin) {
        if (sb.center.dx < barCenterX) {
          hasLeft = true;
        } else if (sb.center.dx > barCenterX) {
          hasRight = true;
        }
        if (hasLeft && hasRight) return true;
      }
    }
    return false;
  }

  static double _verticalGap(Rect a, Rect b) {
    if (b.bottom < a.top) return a.top - b.bottom;
    if (b.top > a.bottom) return b.top - a.bottom;
    return 0.0;
  }

  static double _horizontalGap(Rect a, Rect b) {
    if (b.right < a.left) return a.left - b.right;
    if (b.left > a.right) return b.left - a.right;
    return 0.0;
  }

  static List<Offset> _strokePolyline(Stroke s) {
    if (s is CircleStroke || s is RectangleStroke) {
      return s.lowQualityPolygon;
    }
    final raw = s.rawCenterPoints;
    if (raw.isNotEmpty) return raw;
    return s.lowQualityPolygon;
  }

  static double _segmentToSegmentDistance(
    Offset a1,
    Offset a2,
    Offset b1,
    Offset b2,
  ) {
    if (segmentsIntersect(a1, a2, b1, b2)) return 0.0;
    final d1 = distanceToSegment(a1, b1, b2);
    final d2 = distanceToSegment(a2, b1, b2);
    final d3 = distanceToSegment(b1, a1, a2);
    final d4 = distanceToSegment(b2, a1, a2);
    return math.min(math.min(d1, d2), math.min(d3, d4));
  }

  static double _strokeToStrokeDistance(Stroke a, Stroke b) {
    final polyA = _strokePolyline(a);
    final polyB = _strokePolyline(b);
    if (polyA.isEmpty || polyB.isEmpty) return double.infinity;

    final closedA = a is CircleStroke || a is RectangleStroke;
    final closedB = b is CircleStroke || b is RectangleStroke;

    if (polyA.length == 1 && polyB.length == 1) {
      return double.infinity;
    }
    if (polyA.length == 1) {
      final p = polyA.first;
      double best = double.infinity;
      final segB = closedB ? polyB.length : polyB.length - 1;
      for (int j = 0; j < segB; j++) {
        final d = distanceToSegment(p, polyB[j], polyB[(j + 1) % polyB.length]);
        if (d < best) best = d;
      }
      return best;
    }
    if (polyB.length == 1) {
      final p = polyB.first;
      double best = double.infinity;
      final segA = closedA ? polyA.length : polyA.length - 1;
      for (int i = 0; i < segA; i++) {
        final d = distanceToSegment(p, polyA[i], polyA[(i + 1) % polyA.length]);
        if (d < best) best = d;
      }
      return best;
    }

    double best = double.infinity;
    final segA = closedA ? polyA.length : polyA.length - 1;
    final segB = closedB ? polyB.length : polyB.length - 1;

    for (int i = 0; i < segA; i++) {
      final a1 = polyA[i];
      final a2 = polyA[(i + 1) % polyA.length];
      final aMinX = math.min(a1.dx, a2.dx);
      final aMaxX = math.max(a1.dx, a2.dx);
      final aMinY = math.min(a1.dy, a2.dy);
      final aMaxY = math.max(a1.dy, a2.dy);

      for (int j = 0; j < segB; j++) {
        final b1 = polyB[j];
        final b2 = polyB[(j + 1) % polyB.length];
        if (best.isFinite) {
          final bMinX = math.min(b1.dx, b2.dx);
          final bMaxX = math.max(b1.dx, b2.dx);
          final bMinY = math.min(b1.dy, b2.dy);
          final bMaxY = math.max(b1.dy, b2.dy);
          if (aMaxX + best < bMinX ||
              bMaxX + best < aMinX ||
              aMaxY + best < bMinY ||
              bMaxY + best < aMinY) {
            continue;
          }
        }
        final d = _segmentToSegmentDistance(a1, a2, b1, b2);
        if (d == 0.0) return 0.0;
        if (d < best) best = d;
      }
    }
    return best;
  }

  /// Inclusive bounding-box overlap test (handles zero-width/height lines).
  static bool boundsTouchOrOverlap(Rect a, Rect b) {
    return !(a.right < b.left ||
        a.left > b.right ||
        a.bottom < b.top ||
        a.top > b.bottom);
  }

  static double _cross(Offset a, Offset b, Offset c) {
    return (b.dx - a.dx) * (c.dy - a.dy) - (b.dy - a.dy) * (c.dx - a.dx);
  }

  static bool _onSegment(Offset a, Offset b, Offset p) {
    const eps = 1e-6;
    return p.dx >= (a.dx < b.dx ? a.dx : b.dx) - eps &&
        p.dx <= (a.dx > b.dx ? a.dx : b.dx) + eps &&
        p.dy >= (a.dy < b.dy ? a.dy : b.dy) - eps &&
        p.dy <= (a.dy > b.dy ? a.dy : b.dy) + eps;
  }

  /// Returns true if line segment [a1]-[a2] intersects segment [b1]-[b2].
  static bool segmentsIntersect(Offset a1, Offset a2, Offset b1, Offset b2) {
    const eps = 1e-9;
    final d1 = _cross(b1, b2, a1);
    final d2 = _cross(b1, b2, a2);
    final d3 = _cross(a1, a2, b1);
    final d4 = _cross(a1, a2, b2);

    if (((d1 > eps && d2 < -eps) || (d1 < -eps && d2 > eps)) &&
        ((d3 > eps && d4 < -eps) || (d3 < -eps && d4 > eps))) {
      return true;
    }
    if (d1.abs() <= eps && _onSegment(b1, b2, a1)) return true;
    if (d2.abs() <= eps && _onSegment(b1, b2, a2)) return true;
    if (d3.abs() <= eps && _onSegment(a1, a2, b1)) return true;
    if (d4.abs() <= eps && _onSegment(a1, a2, b2)) return true;
    return false;
  }

  /// Returns true if any point of [polyline] lies inside [lassoPath], OR
  /// any segment of [polyline] crosses an edge of [lassoPolygon].
  static bool polylineIntersectsLasso(
    List<Offset> polyline,
    Path lassoPath,
    List<Offset> lassoPolygon, {
    bool closed = false,
  }) {
    if (polyline.isEmpty) return false;

    for (final pt in polyline) {
      if (lassoPath.contains(pt)) return true;
    }

    final nLasso = lassoPolygon.length;
    if (nLasso < 2 || polyline.length < 2) return false;

    final segCount = closed ? polyline.length : polyline.length - 1;
    final lassoEdgeCount = nLasso >= 3 ? nLasso : 1;

    for (int i = 0; i < segCount; i++) {
      final a1 = polyline[i];
      final a2 = polyline[(i + 1) % polyline.length];
      final segMinX = a1.dx < a2.dx ? a1.dx : a2.dx;
      final segMaxX = a1.dx > a2.dx ? a1.dx : a2.dx;
      final segMinY = a1.dy < a2.dy ? a1.dy : a2.dy;
      final segMaxY = a1.dy > a2.dy ? a1.dy : a2.dy;

      for (int j = 0; j < lassoEdgeCount; j++) {
        final b1 = lassoPolygon[j];
        final b2 = lassoPolygon[(j + 1) % nLasso];
        final lMinX = b1.dx < b2.dx ? b1.dx : b2.dx;
        final lMaxX = b1.dx > b2.dx ? b1.dx : b2.dx;
        final lMinY = b1.dy < b2.dy ? b1.dy : b2.dy;
        final lMaxY = b1.dy > b2.dy ? b1.dy : b2.dy;
        if (segMaxX < lMinX ||
            segMinX > lMaxX ||
            segMaxY < lMinY ||
            segMinY > lMaxY) {
          continue;
        }
        if (segmentsIntersect(a1, a2, b1, b2)) return true;
      }
    }
    return false;
  }

  /// Fast bounding-box pre-check followed by point-in-lasso or segment-crossing check.
  static bool strokeIntersectsLasso(
    Stroke stroke,
    Path lassoPath,
    List<Offset> lassoPolygon,
    Rect lassoBounds,
  ) {
    // Strict: only real stroke points inside the closed lasso polygon.
    if (!boundsTouchOrOverlap(stroke.fastBounds, lassoBounds)) return false;
    final pts = (stroke is CircleStroke || stroke is RectangleStroke)
        ? stroke.lowQualityPolygon
        : stroke.rawCenterPoints;
    for (final pt in pts) {
      if (lassoPath.contains(pt)) return true;
    }
    return false;
  }

  /// Returns true if [rect] partially or fully intersects the lasso polygon.
  static bool rectIntersectsLasso(
    Rect rect,
    Path lassoPath,
    List<Offset> lassoPolygon,
    Rect lassoBounds,
  ) {
    if (!boundsTouchOrOverlap(rect, lassoBounds)) return false;

    final corners = [
      rect.topLeft,
      rect.topRight,
      rect.bottomRight,
      rect.bottomLeft,
    ];
    for (final c in corners) {
      if (lassoPath.contains(c)) return true;
    }
    if (lassoPath.contains(rect.center)) return true;

    for (final pt in lassoPolygon) {
      if (rect.contains(pt)) return true;
    }

    return polylineIntersectsLasso(
      corners,
      lassoPath,
      lassoPolygon,
      closed: true,
    );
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

enum _FractionBarKind { none, horizontal, diagonal }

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
