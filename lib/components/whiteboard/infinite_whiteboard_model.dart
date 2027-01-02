import 'dart:convert';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_circle_stroke.dart';
import 'package:saber/components/canvas/_rectangle_stroke.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:sbn/has_size.dart';
import 'package:sbn/tool_id.dart';

/// Camera model for the infinite whiteboard supporting arbitrary positive and
/// negative world coordinates (`X`, `Y`) and smooth pinch-zoom (`0.10x`–`10.0x`).
class InfiniteCamera {
  const new({
    this.offset = Offset.zero,
    this.scale = 1.0,
  });

  static const minScale = 0.10;
  static const maxScale = 10.0;

  /// Screen position of world origin `(0, 0)`.
  final Offset offset;

  /// Zoom factor (`0.10` to `10.0`, i.e. 10% to 1000%).
  final double scale;

  double get _safeScale =>
      (scale.isFinite && scale > 0) ? scale.clamp(minScale, maxScale) : 1.0;

  static double _clampScale(double value) =>
      value.isFinite ? value.clamp(minScale, maxScale) : 1.0;

  Offset worldToScreen(Offset world) => Offset(
    world.dx * _safeScale + offset.dx,
    world.dy * _safeScale + offset.dy,
  );

  Offset screenToWorld(Offset screen) => Offset(
    (screen.dx - offset.dx) / _safeScale,
    (screen.dy - offset.dy) / _safeScale,
  );

  /// Visible world-space point at the center of [viewportSize].
  Offset visibleWorldCenter(Size viewportSize) => screenToWorld(
    Offset(viewportSize.width * 0.5, viewportSize.height * 0.5),
  );

  /// Constructs a camera centered on [worldCenter] at [scale] for [viewportSize].
  factory fromWorldCenter({
    required Offset worldCenter,
    required double scale,
    required Size viewportSize,
  }) {
    final clampedScale = _clampScale(scale);
    return InfiniteCamera(
      offset: Offset(
        viewportSize.width * 0.5 - worldCenter.dx * clampedScale,
        viewportSize.height * 0.5 - worldCenter.dy * clampedScale,
      ),
      scale: clampedScale,
    );
  }

  /// Computes the visible world-space rectangle for [viewportSize], expanded by
  /// [screenMargin] logical screen pixels so strokes near edges never pop.
  Rect visibleWorldRect(Size viewportSize, {double screenMargin = 64.0}) {
    final topLeft = screenToWorld(Offset(-screenMargin, -screenMargin));
    final bottomRight = screenToWorld(
      Offset(
        viewportSize.width + screenMargin,
        viewportSize.height + screenMargin,
      ),
    );
    return Rect.fromLTRB(
      topLeft.dx,
      topLeft.dy,
      bottomRight.dx,
      bottomRight.dy,
    );
  }

  /// Returns a new camera zoomed to [nextScale] anchored at [focalScreen],
  /// plus an optional screen-space [panDelta].
  ///
  /// When [zoomLocked] is true, scale changes are blocked while panning
  /// continues freely.
  InfiniteCamera zoomAtFocalPoint({
    required double nextScale,
    required Offset focalScreen,
    Offset panDelta = Offset.zero,
    bool zoomLocked = false,
  }) {
    if (zoomLocked) {
      return panBy(panDelta);
    }
    final clampedScale = _clampScale(nextScale);
    final focalWorld = screenToWorld(focalScreen);
    final nextOffset = Offset(
      focalScreen.dx + panDelta.dx - focalWorld.dx * clampedScale,
      focalScreen.dy + panDelta.dy - focalWorld.dy * clampedScale,
    );
    return InfiniteCamera(offset: nextOffset, scale: clampedScale);
  }

  InfiniteCamera panBy(Offset screenDelta) => InfiniteCamera(
    offset: offset + screenDelta,
    scale: scale,
  );

  /// Centers [contentBounds] inside [viewportSize], or returns to world `(0, 0)`
  /// at `1.0x` zoom when the canvas is empty.
  ///
  /// When [lockedScale] is provided, pans to content / `(0, 0)` while keeping
  /// the locked scale unchanged.
  factory fitBoundsOrCenter(
    Rect? contentBounds,
    Size viewportSize, {
    double padding = 48.0,
    double? lockedScale,
  }) {
    final viewCenter = Offset(
      viewportSize.width * 0.5,
      viewportSize.height * 0.5,
    );
    if (contentBounds == null ||
        (contentBounds.width <= 0 && contentBounds.height <= 0)) {
      final targetScale = (lockedScale ?? 1.0).clamp(minScale, maxScale);
      return InfiniteCamera(offset: viewCenter, scale: targetScale);
    }
    final double targetScale;
    if (lockedScale != null) {
      targetScale = lockedScale.clamp(minScale, maxScale);
    } else {
      final availW = math.max(100.0, viewportSize.width - padding * 2);
      final availH = math.max(100.0, viewportSize.height - padding * 2);
      final fitScaleX =
          contentBounds.width > 1 ? availW / contentBounds.width : 1.0;
      final fitScaleY =
          contentBounds.height > 1 ? availH / contentBounds.height : 1.0;
      targetScale =
          math.min(1.0, math.min(fitScaleX, fitScaleY)).clamp(minScale, maxScale);
    }
    final contentCenter = contentBounds.center;
    final nextOffset = Offset(
      viewCenter.dx - contentCenter.dx * targetScale,
      viewCenter.dy - contentCenter.dy * targetScale,
    );
    return InfiniteCamera(offset: nextOffset, scale: targetScale);
  }
}

/// Adaptive ink sizing (Mode B) and LOD tier helpers for Infinite Whiteboard.
abstract final class InfiniteAdaptiveInk {
  /// World-space stroke size for a new stroke drawn at [zoom].
  static double resolveWorldStrokeSize({
    required double chosenSize,
    required double zoom,
    required bool screenConstantInk,
  }) {
    if (!screenConstantInk) return chosenSize;
    final safeZoom = zoom.clamp(InfiniteCamera.minScale, InfiniteCamera.maxScale);
    return (chosenSize / safeZoom).clamp(0.05, 200.0);
  }

  /// Normalizes stylus pressure identically to A4 [CanvasGestureDetector]:
  /// maps `[pressureMin, pressureMax]` to `[0.0, 1.0]`, returning `null` for
  /// non-stylus devices or when `pressureMin == pressureMax`.
  static double? normalizeStylusPressure(PointerEvent event) {
    if (event.kind != PointerDeviceKind.stylus &&
        event.kind != PointerDeviceKind.invertedStylus) {
      return null;
    }
    if (event.pressureMin == event.pressureMax) return null;
    return ((event.pressure - event.pressureMin) /
            (event.pressureMax - event.pressureMin))
        .clamp(0.0, 1.0);
  }

  /// Applies screen-constant adaptive ink sizing (and proportional `customTaper`)
  /// to [stroke] so taper & width proportions match A4 across `0.10x..10.0x`.
  static void applyAdaptiveStrokeOptions(
    Stroke stroke, {
    required double chosenSize,
    required double zoom,
    required bool screenConstantInk,
  }) {
    final worldSize = resolveWorldStrokeSize(
      chosenSize: chosenSize,
      zoom: zoom,
      screenConstantInk: screenConstantInk,
    );
    stroke.options.size = worldSize;
    if (screenConstantInk && chosenSize > 0) {
      final ratio = worldSize / chosenSize;
      final start = stroke.options.start;
      if (start.taperEnabled && start.customTaper != null) {
        stroke.options.start = StrokeEndOptions.start(
          cap: start.cap,
          taperEnabled: true,
          customTaper: start.customTaper! * ratio,
          easing: start.easing,
        );
      }
      final end = stroke.options.end;
      if (end.taperEnabled && end.customTaper != null) {
        stroke.options.end = StrokeEndOptions.end(
          cap: end.cap,
          taperEnabled: true,
          customTaper: end.customTaper! * ratio,
          easing: end.easing,
        );
      }
    }
    stroke.markPolygonNeedsUpdating();
  }

  /// Minimum capture distance between consecutive pointer samples in world units.
  /// Kept sub-pixel (`<= 0.75` screen px) across `10%..1000%` zoom so curve peaks
  /// and fast turns are never stripped into chords before `perfect_freehand`.
  static double minCaptureDistanceWorld(double zoom) {
    final safeZoom = zoom.clamp(InfiniteCamera.minScale, InfiniteCamera.maxScale);
    return (0.75 / safeZoom).clamp(0.05, 7.5);
  }

  /// Whether [stroke] should render with [Stroke.highQualityPath] at [scale].
  ///
  /// Never degrades to [Stroke.lowQualityPath] merely because `scale < 0.45`:
  /// uses `highQualityPath` whenever effective screen stroke thickness is
  /// `>= 1.5 px` OR screen-space bounding-box max side is `>= 40 px`, reserving
  /// `lowQualityPath`/centerline strictly for genuinely tiny strokes on screen.
  static bool shouldUseHighQualityPath(Stroke stroke, double scale) {
    final safeScale = scale.clamp(InfiniteCamera.minScale, InfiniteCamera.maxScale);
    if (stroke.options.size * safeScale >= 1.5) return true;
    final bounds = InfiniteSpatialGrid.strokeWorldBounds(stroke);
    final maxScreenSide = math.max(bounds.width, bounds.height) * safeScale;
    return maxScreenSide >= 40.0;
  }

  /// Discrete LOD tier whose boundaries are `0.15`, `0.25`, `0.45`, `0.75`, `1.0`, `2.0`, `4.0`.
  /// Dry-layer cached Pictures are invalidated only when crossing a boundary on pinch end.
  static int lodTierForScale(double scale) {
    if (scale < 0.15) return 0;
    if (scale < 0.25) return 1;
    if (scale < 0.45) return 2;
    if (scale < 0.75) return 3;
    if (scale < 1.0) return 4;
    if (scale < 2.0) return 5;
    if (scale < 4.0) return 6;
    return 7;
  }

  /// Safe point deduplication for Infinite Whiteboard strokes.
  ///
  /// Unlike [Stroke.optimisePoints], this NEVER drops points whose `pressure`
  /// is `null` (ballpoint pen, highlighter, mouse, or finger strokes), scales
  /// its sub-pixel threshold with [zoom] (rather than inflating with large
  /// low-zoom world `options.size`), and preserves curve peaks/turns whenever
  /// the turning angle exceeds ~10° or chord deviation exceeds threshold.
  static void safeOptimiseStrokePoints(Stroke stroke, {double zoom = 1.0}) {
    final pts = stroke.points;
    if (pts.length <= 3) {
      stroke.markPolygonNeedsUpdating();
      return;
    }
    final safeZoom = zoom.clamp(InfiniteCamera.minScale, InfiniteCamera.maxScale);
    final sizeBased = stroke.options.size * 0.04;
    final screenBased = 0.45 / safeZoom;
    final minDist = math.min(sizeBased, screenBased).clamp(0.02, 2.5);
    final minDistSq = minDist * minDist;
    final maxChordDevSq = (minDist * 0.25) * (minDist * 0.25);
    // cos(10°) ≈ 0.9848: never drop a point where direction bends >= 10°
    const minCollinearCos = 0.9848;

    bool removedAny = false;
    for (int i = 1; i < pts.length - 1; i++) {
      final prev = pts[i - 1];
      final cur = pts[i];
      final next = pts[i + 1];
      final dx1 = cur.x - prev.x;
      final dy1 = cur.y - prev.y;
      final dx2 = next.x - cur.x;
      final dy2 = next.y - cur.y;
      final d1Sq = dx1 * dx1 + dy1 * dy1;
      final d2Sq = dx2 * dx2 + dy2 * dy2;

      // Exact/near-exact duplicate sample (< 1e-6 world units)
      if (d1Sq < 1e-8 || d2Sq < 1e-8) {
        pts.removeAt(i);
        i--;
        removedAny = true;
        continue;
      }

      if (d1Sq < minDistSq && d2Sq < minDistSq) {
        final d1 = math.sqrt(d1Sq);
        final d2 = math.sqrt(d2Sq);
        final cosAngle = (dx1 * dx2 + dy1 * dy2) / (d1 * d2);
        if (cosAngle < minCollinearCos) {
          // Turning peak / curve apex -> keep!
          continue;
        }
        final cdx = next.x - prev.x;
        final cdy = next.y - prev.y;
        final cLenSq = cdx * cdx + cdy * cdy;
        if (cLenSq > 1e-8) {
          final t = ((dx1 * cdx + dy1 * cdy) / cLenSq).clamp(0.0, 1.0);
          final px = prev.x + t * cdx - cur.x;
          final py = prev.y + t * cdy - cur.y;
          if (px * px + py * py > maxChordDevSq) {
            continue;
          }
        }
        pts.removeAt(i);
        i--;
        removedAny = true;
      }
    }
    if (removedAny) {
      stroke.markPolygonNeedsUpdating();
    }
  }
}

/// `1024x1024` spatial hash grid with single owner cell per stroke and a small
/// overflow list for strokes spanning more than one cell.
class InfiniteSpatialGrid {
  static const cellSize = 1024.0;

  final Map<(int, int), List<Stroke>> cells = {};
  final List<Stroke> overflowStrokes = [];
  final Map<Stroke, (int, int)?> _ownerCell = {};

  static Rect strokeWorldBounds(Stroke s) {
    if (s is CircleStroke) {
      final pad = s.options.size * 0.5 + 2.0;
      return Rect.fromCircle(center: s.center, radius: s.radius + pad);
    }
    if (s is RectangleStroke) {
      return s.rect.inflate(s.options.size * 0.5 + 2.0);
    }
    return s.fastBounds;
  }

  /// Returns the single `(cx, cy)` owner cell if [bounds] fits completely inside
  /// one `1024x1024` cell, or `null` if it spans more than one cell (overflow).
  static (int, int)? singleOwnerCellForBounds(Rect bounds) {
    final minCx = (bounds.left / cellSize).floor();
    final maxCx = (bounds.right / cellSize).floor();
    final minCy = (bounds.top / cellSize).floor();
    final maxCy = (bounds.bottom / cellSize).floor();
    if (minCx == maxCx && minCy == maxCy) {
      return (minCx, minCy);
    }
    return null;
  }

  /// Returns the owner cell of [stroke], or `null` if it lives in [overflowStrokes].
  (int, int)? cellOf(Stroke stroke) => _ownerCell[stroke];

  /// Inserts [stroke] into its single owner cell or [overflowStrokes].
  /// Returns the dirty cell key (or `null` if inserted into overflow).
  (int, int)? add(Stroke stroke) {
    final owner = singleOwnerCellForBounds(strokeWorldBounds(stroke));
    _ownerCell[stroke] = owner;
    if (owner != null) {
      cells.putIfAbsent(owner, () => []).add(stroke);
    } else {
      overflowStrokes.add(stroke);
    }
    return owner;
  }

  /// Removes [stroke] from its owner cell or [overflowStrokes].
  /// Returns the dirty cell key (or `null` if removed from overflow).
  (int, int)? remove(Stroke stroke) {
    if (!_ownerCell.containsKey(stroke)) {
      overflowStrokes.remove(stroke);
      return null;
    }
    final owner = _ownerCell.remove(stroke);
    if (owner != null) {
      final list = cells[owner];
      if (list != null) {
        list.remove(stroke);
        if (list.isEmpty) {
          cells.remove(owner);
        }
      }
    } else {
      overflowStrokes.remove(stroke);
    }
    return owner;
  }

  /// Re-indexes [stroke] after its geometry moved. Returns all affected cell keys.
  Set<(int, int)> updateStroke(Stroke stroke) {
    final dirty = <(int, int)>{};
    final oldCell = remove(stroke);
    if (oldCell != null) dirty.add(oldCell);
    final newCell = add(stroke);
    if (newCell != null) dirty.add(newCell);
    return dirty;
  }

  void rebuild(Iterable<Stroke> strokes) {
    clear();
    for (final s in strokes) {
      add(s);
    }
  }

  void clear() {
    cells.clear();
    overflowStrokes.clear();
    _ownerCell.clear();
  }

  /// Returns all populated cell keys overlapping [visibleWorldRect].
  List<(int, int)> visibleCells(Rect visibleWorldRect) {
    if (cells.isEmpty) return const [];
    final minCx = (visibleWorldRect.left / cellSize).floor();
    final maxCx = (visibleWorldRect.right / cellSize).floor();
    final minCy = (visibleWorldRect.top / cellSize).floor();
    final maxCy = (visibleWorldRect.bottom / cellSize).floor();

    final spanX = maxCx - minCx + 1;
    final spanY = maxCy - minCy + 1;
    final result = <(int, int)>[];

    if (spanX > 0 && spanY > 0 && spanX * spanY <= cells.length) {
      for (int cx = minCx; cx <= maxCx; cx++) {
        for (int cy = minCy; cy <= maxCy; cy++) {
          final key = (cx, cy);
          if (cells.containsKey(key)) {
            result.add(key);
          }
        }
      }
    } else {
      for (final key in cells.keys) {
        if (key.$1 >= minCx &&
            key.$1 <= maxCx &&
            key.$2 >= minCy &&
            key.$2 <= maxCy) {
          result.add(key);
        }
      }
    }
    return result;
  }

  /// Returns only overflow strokes whose bounds overlap [visibleWorldRect].
  List<Stroke> queryOverflowVisible(Rect visibleWorldRect) {
    if (overflowStrokes.isEmpty) return const [];
    final visible = <Stroke>[];
    for (final s in overflowStrokes) {
      if (strokeWorldBounds(s).overlaps(visibleWorldRect)) {
        visible.add(s);
      }
    }
    return visible;
  }

  /// Queries strokes from cells overlapping [worldRect] plus [overflowStrokes].
  List<Stroke> queryRect(Rect worldRect) {
    final result = <Stroke>[];
    for (final key in visibleCells(worldRect)) {
      final cellStrokes = cells[key];
      if (cellStrokes == null) continue;
      for (final s in cellStrokes) {
        if (strokeWorldBounds(s).overlaps(worldRect)) {
          result.add(s);
        }
      }
    }
    for (final s in overflowStrokes) {
      if (strokeWorldBounds(s).overlaps(worldRect)) {
        result.add(s);
      }
    }
    return result;
  }
}

/// World-space eraser hit-testing routed through [InfiniteSpatialGrid].
abstract final class InfiniteEraserHitTest {
  static List<Stroke> findHitStrokes(
    InfiniteSpatialGrid grid,
    Offset fromWorld,
    Offset toWorld,
    double worldRadius,
  ) {
    final queryBounds = Rect.fromPoints(fromWorld, toWorld).inflate(
      worldRadius + 4.0,
    );
    final candidates = grid.queryRect(queryBounds);
    final hits = <Stroke>[];
    for (final s in candidates) {
      if (strokeHitBySegment(s, fromWorld, toWorld, worldRadius)) {
        hits.add(s);
      }
    }
    return hits;
  }

  static bool strokeHitBySegment(
    Stroke stroke,
    Offset from,
    Offset to,
    double worldRadius,
  ) {
    final effectiveRadius = worldRadius + stroke.options.size * 0.5;
    final segBounds = Rect.fromPoints(from, to).inflate(effectiveRadius + 2.0);
    if (!segBounds.overlaps(InfiniteSpatialGrid.strokeWorldBounds(stroke))) {
      return false;
    }

    if (stroke is CircleStroke) {
      final dFrom = (from - stroke.center).distance;
      final dTo = (to - stroke.center).distance;
      final dMin = _distPointToSegment(stroke.center, from, to);
      final dMax = math.max(dFrom, dTo);
      return dMin <= stroke.radius + effectiveRadius &&
          dMax >= stroke.radius - effectiveRadius;
    }

    if (stroke is RectangleStroke) {
      final r = stroke.rect;
      final edges = [
        (r.topLeft, r.topRight),
        (r.topRight, r.bottomRight),
        (r.bottomRight, r.bottomLeft),
        (r.bottomLeft, r.topLeft),
      ];
      for (final (a, b) in edges) {
        if (_distSegmentToSegment(a, b, from, to) <= effectiveRadius) {
          return true;
        }
      }
      return false;
    }

    final pts = stroke.rawCenterPoints;
    if (pts.isNotEmpty) {
      if (pts.length == 1) {
        return _distPointToSegment(pts.first, from, to) <= effectiveRadius;
      }
      for (int i = 0; i < pts.length - 1; i++) {
        if (_distSegmentToSegment(pts[i], pts[i + 1], from, to) <=
            effectiveRadius) {
          return true;
        }
      }
      return false;
    }

    final poly = stroke.lowQualityPolygon;
    for (final p in poly) {
      if (_distPointToSegment(p, from, to) <= effectiveRadius) return true;
    }
    return false;
  }

  static double _distPointToSegment(Offset p, Offset a, Offset b) {
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    final len2 = dx * dx + dy * dy;
    if (len2 == 0.0) return (p - a).distance;
    final t = (((p.dx - a.dx) * dx + (p.dy - a.dy) * dy) / len2).clamp(
      0.0,
      1.0,
    );
    return (p - Offset(a.dx + t * dx, a.dy + t * dy)).distance;
  }

  static double _cross(Offset a, Offset b, Offset c) =>
      (b.dx - a.dx) * (c.dy - a.dy) - (b.dy - a.dy) * (c.dx - a.dx);

  static bool _onSegment(Offset a, Offset b, Offset p) {
    const eps = 1e-6;
    return p.dx >= math.min(a.dx, b.dx) - eps &&
        p.dx <= math.max(a.dx, b.dx) + eps &&
        p.dy >= math.min(a.dy, b.dy) - eps &&
        p.dy <= math.max(a.dy, b.dy) + eps;
  }

  static bool _segsIntersect(Offset a, Offset b, Offset c, Offset d) {
    const eps = 1e-9;
    final d1 = _cross(c, d, a);
    final d2 = _cross(c, d, b);
    final d3 = _cross(a, b, c);
    final d4 = _cross(a, b, d);
    if (((d1 > eps && d2 < -eps) || (d1 < -eps && d2 > eps)) &&
        ((d3 > eps && d4 < -eps) || (d3 < -eps && d4 > eps))) {
      return true;
    }
    if (d1.abs() <= eps && _onSegment(c, d, a)) return true;
    if (d2.abs() <= eps && _onSegment(c, d, b)) return true;
    if (d3.abs() <= eps && _onSegment(a, b, c)) return true;
    if (d4.abs() <= eps && _onSegment(a, b, d)) return true;
    return false;
  }

  static double _distSegmentToSegment(
    Offset a,
    Offset b,
    Offset c,
    Offset d,
  ) {
    if (_segsIntersect(a, b, c, d)) return 0.0;
    return math.min(
      math.min(_distPointToSegment(a, c, d), _distPointToSegment(b, c, d)),
      math.min(_distPointToSegment(c, a, b), _distPointToSegment(d, a, b)),
    );
  }
}

/// Lightweight delta operations for op-based Undo/Redo (no full-board copies).
sealed class WhiteboardOp {
  const new();
}

class AddStrokesOp extends WhiteboardOp {
  const new(this.strokes);
  final List<Stroke> strokes;
}

class RemoveStrokesOp extends WhiteboardOp {
  const new(this.strokes);
  final List<Stroke> strokes;
}

class ReplaceStrokesOp extends WhiteboardOp {
  const new({required this.removed, required this.added});
  final List<Stroke> removed;
  final List<Stroke> added;
}

class MoveItemsOp extends WhiteboardOp {
  const new({
    required this.strokes,
    required this.shapes,
    required this.delta,
  });
  final List<Stroke> strokes;
  final List<EditableShape> shapes;
  final Offset delta;
}

class RotateItemsOp extends WhiteboardOp {
  const new({
    required this.strokes,
    required this.shapes,
    required this.pivot,
    required this.angleRad,
  });
  final List<Stroke> strokes;
  final List<EditableShape> shapes;
  final Offset pivot;
  final double angleRad;
}

class RecolorItemsOp extends WhiteboardOp {
  const new({
    this.strokeChanges = const [],
    this.shapeChanges = const [],
  });
  final List<({Stroke stroke, Color oldColor, Color newColor})> strokeChanges;
  final List<({EditableShape shape, Color oldColor, Color newColor})>
      shapeChanges;
}

class AddShapeOp extends WhiteboardOp {
  const new(this.shape);
  final EditableShape shape;
}

class RemoveShapesOp extends WhiteboardOp {
  const new(this.shapes);
  final List<EditableShape> shapes;
}

class ModifyShapeOp extends WhiteboardOp {
  const new({
    required this.shapeId,
    required this.beforeJson,
    required this.afterJson,
  });
  final String shapeId;
  final Map<String, dynamic> beforeJson;
  final Map<String, dynamic> afterJson;
}

class ClearBoardOp extends WhiteboardOp {
  const new({required this.strokes, required this.shapes});
  final List<Stroke> strokes;
  final List<EditableShape> shapes;
}

class CompositeOp extends WhiteboardOp {
  const new(this.ops);
  final List<WhiteboardOp> ops;
}

/// Op-based Undo/Redo stack returning affected spatial-grid cells to invalidate.
class WhiteboardHistory {
  new({this.maxHistory = 60});

  final int maxHistory;
  final List<WhiteboardOp> _undoStack = [];
  final List<WhiteboardOp> _redoStack = [];

  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  /// The op the next undo/redo would apply, without applying it.
  /// Lets the host keep an active selection alive (with a rebuilt
  /// outline) when the op is a rotation of that selection.
  WhiteboardOp? get nextUndoOp =>
      _undoStack.isEmpty ? null : _undoStack.last;
  WhiteboardOp? get nextRedoOp =>
      _redoStack.isEmpty ? null : _redoStack.last;
  int get undoCount => _undoStack.length;
  int get redoCount => _redoStack.length;

  void record(WhiteboardOp op) {
    _undoStack.add(op);
    if (_undoStack.length > maxHistory) {
      _undoStack.removeAt(0);
    }
    _redoStack.clear();
  }

  void clear() {
    _undoStack.clear();
    _redoStack.clear();
  }

  Set<(int, int)> undo(
    List<Stroke> strokes,
    InfiniteSpatialGrid grid,
    EditableShapesController shapesController,
  ) {
    if (_undoStack.isEmpty) return const {};
    final op = _undoStack.removeLast();
    _redoStack.add(op);
    return _applyOp(op, strokes, grid, shapesController, reverse: true);
  }

  Set<(int, int)> redo(
    List<Stroke> strokes,
    InfiniteSpatialGrid grid,
    EditableShapesController shapesController,
  ) {
    if (_redoStack.isEmpty) return const {};
    final op = _redoStack.removeLast();
    _undoStack.add(op);
    return _applyOp(op, strokes, grid, shapesController, reverse: false);
  }

  Set<(int, int)> _applyOp(
    WhiteboardOp op,
    List<Stroke> strokes,
    InfiniteSpatialGrid grid,
    EditableShapesController shapesController, {
    required bool reverse,
  }) {
    final dirty = <(int, int)>{};

    void addStrokeList(List<Stroke> list) {
      for (final s in list) {
        strokes.add(s);
        final cell = grid.add(s);
        if (cell != null) dirty.add(cell);
      }
    }

    void removeStrokeList(List<Stroke> list) {
      for (final s in list) {
        strokes.remove(s);
        final cell = grid.remove(s);
        if (cell != null) dirty.add(cell);
      }
    }

    switch (op) {
      case AddStrokesOp(:final strokes):
        if (reverse) {
          removeStrokeList(strokes);
        } else {
          addStrokeList(strokes);
        }
      case RemoveStrokesOp(:final strokes):
        if (reverse) {
          addStrokeList(strokes);
        } else {
          removeStrokeList(strokes);
        }
      case ReplaceStrokesOp(:final removed, :final added):
        if (reverse) {
          removeStrokeList(added);
          addStrokeList(removed);
        } else {
          removeStrokeList(removed);
          addStrokeList(added);
        }
      case MoveItemsOp(:final strokes, :final shapes, :final delta):
        final d = reverse ? -delta : delta;
        for (final s in strokes) {
          final oldCell = grid.remove(s);
          if (oldCell != null) dirty.add(oldCell);
          s.shift(d);
          final newCell = grid.add(s);
          if (newCell != null) dirty.add(newCell);
        }
        for (final sh in shapes) {
          sh.translate(d);
        }
      case RotateItemsOp(
          :final strokes,
          :final shapes,
          :final pivot,
          :final angleRad
        ):
        final a = reverse ? -angleRad : angleRad;
        for (final s in strokes) {
          final oldCell = grid.remove(s);
          if (oldCell != null) dirty.add(oldCell);
          s.rotateAround(pivot, a);
          final newCell = grid.add(s);
          if (newCell != null) dirty.add(newCell);
        }
        for (final sh in shapes) {
          sh.rotateAround(pivot, a);
        }
      case RecolorItemsOp(:final strokeChanges, :final shapeChanges):
        for (final c in strokeChanges) {
          c.stroke.color = reverse ? c.oldColor : c.newColor;
          final cell = grid.cellOf(c.stroke);
          if (cell != null) dirty.add(cell);
        }
        for (final c in shapeChanges) {
          c.shape.color = reverse ? c.oldColor : c.newColor;
        }
      case AddShapeOp(:final shape):
        if (reverse) {
          shapesController.removeById(shape.id);
        } else {
          shapesController.addShape(shape);
        }
      case RemoveShapesOp(:final shapes):
        if (reverse) {
          for (final sh in shapes) {
            shapesController.addShape(sh);
          }
        } else {
          for (final sh in shapes) {
            shapesController.removeById(sh.id);
          }
        }
      case ModifyShapeOp(:final shapeId, :final beforeJson, :final afterJson):
        final targetJson = reverse ? beforeJson : afterJson;
        final restored = EditableShape.fromJson(targetJson);
        if (restored != null) {
          final idx = shapesController.shapes.indexWhere((s) => s.id == shapeId);
          if (idx >= 0) {
            shapesController.shapes[idx] = restored;
          } else {
            shapesController.addShape(restored);
          }
          if (shapesController.selectedShape?.id == shapeId) {
            shapesController.selectedShape = restored;
          }
        }
      case ClearBoardOp(strokes: final savedStrokes, shapes: final savedShapes):
        if (reverse) {
          addStrokeList(savedStrokes);
          for (final sh in savedShapes) {
            shapesController.addShape(sh);
          }
        } else {
          dirty.addAll(grid.cells.keys);
          strokes.clear();
          grid.clear();
          shapesController.shapes.clear();
          shapesController.selectedShape = null;
        }
      case CompositeOp(:final ops):
        final iter = reverse ? ops.reversed : ops;
        for (final sub in iter) {
          dirty.addAll(
            _applyOp(sub, strokes, grid, shapesController, reverse: reverse),
          );
        }
    }
    return dirty;
  }
}

/// Strict viewport culling helpers for 4 GB RAM devices.
abstract final class InfiniteWhiteboardCulling {
  /// Returns only strokes whose bounding box overlaps [visibleWorldRect].
  static List<Stroke> cullStrokes(
    List<Stroke> strokes,
    Rect visibleWorldRect,
  ) {
    final visible = <Stroke>[];
    for (final s in strokes) {
      if (InfiniteSpatialGrid.strokeWorldBounds(s).overlaps(visibleWorldRect)) {
        visible.add(s);
      }
    }
    return visible;
  }

  /// Returns only editable shapes whose bounding box overlaps [visibleWorldRect].
  static List<EditableShape> cullShapes(
    List<EditableShape> shapes,
    Rect visibleWorldRect,
  ) {
    final visible = <EditableShape>[];
    for (final s in shapes) {
      if (s.bounds.inflate(s.strokeWidth + 8.0).overlaps(visibleWorldRect)) {
        visible.add(s);
      }
    }
    return visible;
  }

  /// Computes the combined world-space bounds of all strokes and editable shapes,
  /// or `null` if the board is empty.
  static Rect? computeContentBounds(
    List<Stroke> strokes,
    List<EditableShape> shapes,
  ) {
    Rect? acc;
    for (final s in strokes) {
      final Rect b;
      if (s is CircleStroke) {
        b = Rect.fromCircle(center: s.center, radius: s.radius);
      } else if (s is RectangleStroke) {
        b = s.rect;
      } else {
        b = s.fastBounds;
      }
      acc = acc == null ? b : acc.expandToInclude(b);
    }
    for (final s in shapes) {
      final b = s.bounds;
      acc = acc == null ? b : acc.expandToInclude(b);
    }
    return acc;
  }
}

/// Isolated JSON persistence model for `_evoru_infinite_whiteboard.json`.
///
/// Persists the camera as visible world center `(cx, cy)` + `scale` (with
/// backwards-compatible fallback for legacy `ox`/`oy` files).
class InfiniteWhiteboardDocument {
  new({
    List<Stroke>? strokes,
    List<EditableShape>? shapes,
    this.camera = const InfiniteCamera(),
    this.cameraWorldCenter,
  }) : strokes = strokes ?? [],
       shapes = shapes ?? [];

  static const currentVersion = 2;
  static const fileName = '_evoru_infinite_whiteboard.json';
  static const virtualPage = HasSize(Size(100000, 100000));

  final List<Stroke> strokes;
  final List<EditableShape> shapes;
  final InfiniteCamera camera;
  final Offset? cameraWorldCenter;

  /// Pure Dart `Map`/`List` serialization safe to send across [Isolate.run].
  Map<String, dynamic> toJson() {
    final camJson = <String, dynamic>{
      'scale': camera.scale,
    };
    if (cameraWorldCenter != null) {
      camJson['cx'] = cameraWorldCenter!.dx;
      camJson['cy'] = cameraWorldCenter!.dy;
    } else {
      camJson['ox'] = camera.offset.dx;
      camJson['oy'] = camera.offset.dy;
    }
    return {
      'version': currentVersion,
      'camera': camJson,
      'strokes': [for (final s in strokes) _strokeToJson(s)],
      'shapes': [for (final sh in shapes) sh.toJson()],
    };
  }

  String toJsonString() => jsonEncode(toJson());

  /// Encodes plain Dart [Map] JSON in a background isolate.
  static Future<String> encodeInIsolate(Map<String, dynamic> plainJson) =>
      Isolate.run(() => jsonEncode(plainJson));

  /// Decodes raw JSON string in a background isolate into a plain Dart [Map].
  static Future<Map<String, dynamic>?> decodeInIsolate(String raw) =>
      Isolate.run(() {
        final decoded = jsonDecode(raw);
        if (decoded is! Map) return null;
        return Map<String, dynamic>.from(decoded);
      });

  factory fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return InfiniteWhiteboardDocument();
    return InfiniteWhiteboardDocument.fromJson(
      Map<String, dynamic>.from(decoded),
    );
  }

  factory fromJson(Map<String, dynamic> json) {
    final camRaw = json['camera'];
    InfiniteCamera camera = const InfiniteCamera();
    Offset? worldCenter;
    if (camRaw is Map) {
      final scale = ((camRaw['scale'] as num?)?.toDouble() ?? 1.0).clamp(
        InfiniteCamera.minScale,
        InfiniteCamera.maxScale,
      );
      if (camRaw.containsKey('cx') && camRaw.containsKey('cy')) {
        final cx = (camRaw['cx'] as num?)?.toDouble() ?? 0.0;
        final cy = (camRaw['cy'] as num?)?.toDouble() ?? 0.0;
        worldCenter = Offset(cx, cy);
        camera = InfiniteCamera(offset: Offset.zero, scale: scale);
      } else {
        final ox = (camRaw['ox'] as num?)?.toDouble() ?? 0.0;
        final oy = (camRaw['oy'] as num?)?.toDouble() ?? 0.0;
        camera = InfiniteCamera(offset: Offset(ox, oy), scale: scale);
      }
    }

    final strokes = <Stroke>[];
    final rawStrokes = json['strokes'];
    if (rawStrokes is List) {
      for (final item in rawStrokes) {
        if (item is Map) {
          final parsed = _strokeFromJson(Map<String, dynamic>.from(item));
          if (parsed != null) strokes.add(parsed);
        }
      }
    }

    final shapes = <EditableShape>[];
    final rawShapes = json['shapes'];
    if (rawShapes is List) {
      for (final item in rawShapes) {
        if (item is Map) {
          final parsed = EditableShape.fromJson(Map<String, dynamic>.from(item));
          if (parsed != null) shapes.add(parsed);
        }
      }
    }

    return InfiniteWhiteboardDocument(
      strokes: strokes,
      shapes: shapes,
      camera: camera,
      cameraWorldCenter: worldCenter,
    );
  }

  static Map<String, dynamic> _strokeToJson(Stroke s) {
    final safeSize =
        s.options.size.isFinite && s.options.size > 0 ? s.options.size : 5.0;
    final base = <String, dynamic>{
      'toolId': s.toolId.id,
      'color': s.color.toARGB32(),
      'size': safeSize,
      'pressureEnabled': s.pressureEnabled,
      'thinning': s.options.thinning.isFinite ? s.options.thinning : 0.5,
      'smoothing': s.options.smoothing.isFinite ? s.options.smoothing : 0.5,
      'streamline': s.options.streamline.isFinite ? s.options.streamline : 0.5,
      'squareCaps': s.hasSquareCaps,
      if (s.options.start.taperEnabled) 'startTaper': true,
      if (s.options.start.customTaper != null &&
          s.options.start.customTaper!.isFinite)
        'startCustomTaper': s.options.start.customTaper,
      if (s.options.end.taperEnabled) 'endTaper': true,
      if (s.options.end.customTaper != null &&
          s.options.end.customTaper!.isFinite)
        'endCustomTaper': s.options.end.customTaper,
    };
    if (s is CircleStroke) {
      base['shape'] = 'circle';
      base['cx'] = s.center.dx.isFinite ? s.center.dx : 0.0;
      base['cy'] = s.center.dy.isFinite ? s.center.dy : 0.0;
      base['r'] = s.radius.isFinite && s.radius > 0 ? s.radius : 4.0;
    } else if (s is RectangleStroke) {
      base['shape'] = 'rect';
      base['l'] = s.rect.left.isFinite ? s.rect.left : 0.0;
      base['t'] = s.rect.top.isFinite ? s.rect.top : 0.0;
      base['r'] = s.rect.right.isFinite ? s.rect.right : 0.0;
      base['b'] = s.rect.bottom.isFinite ? s.rect.bottom : 0.0;
      if (s.rotation != 0 && s.rotation.isFinite) base['rot'] = s.rotation;
    } else {
      base['points'] = [
        for (final p in s.points)
          if (p.isFinite) [p.x, p.y, p.pressure ?? 0.5],
      ];
    }
    return base;
  }

  static Stroke? _strokeFromJson(Map<String, dynamic> json) {
    final toolId = ToolId.parsePenType(
      json['toolId'],
      fallback: ToolId.fountainPen,
    );
    final color = Color((json['color'] as num?)?.toInt() ?? 0xFF000000);
    final rawSize = (json['size'] as num?)?.toDouble() ?? 5.0;
    final size = rawSize.isFinite && rawSize > 0 ? rawSize : 5.0;
    final pressureEnabled = json['pressureEnabled'] != false;
    final rawThinning = (json['thinning'] as num?)?.toDouble() ?? 0.5;
    final thinning = rawThinning.isFinite ? rawThinning : 0.5;
    final rawSmoothing = (json['smoothing'] as num?)?.toDouble() ?? 0.5;
    final smoothing = rawSmoothing.isFinite ? rawSmoothing : 0.5;
    final rawStreamline = (json['streamline'] as num?)?.toDouble() ?? 0.5;
    final streamline = rawStreamline.isFinite ? rawStreamline : 0.5;
    final squareCaps = json['squareCaps'] == true;
    final startTaper = json['startTaper'] == true;
    final startCustomTaper = (json['startCustomTaper'] as num?)?.toDouble();
    final endTaper = json['endTaper'] == true;
    final endCustomTaper = (json['endCustomTaper'] as num?)?.toDouble();

    final options = StrokeOptions(
      size: size,
      thinning: thinning,
      smoothing: smoothing,
      streamline: streamline,
      isComplete: true,
      simulatePressure: false,
      start: startTaper
          ? StrokeEndOptions.start(
              taperEnabled: true,
              customTaper: (startCustomTaper != null &&
                      startCustomTaper.isFinite &&
                      startCustomTaper > 0)
                  ? startCustomTaper
                  : null,
            )
          : StrokeEndOptions.start(cap: !squareCaps, taperEnabled: false),
      end: endTaper
          ? StrokeEndOptions.end(
              taperEnabled: true,
              customTaper: (endCustomTaper != null &&
                      endCustomTaper.isFinite &&
                      endCustomTaper > 0)
                  ? endCustomTaper
                  : null,
            )
          : StrokeEndOptions.end(cap: !squareCaps, taperEnabled: false),
    );

    final shapeType = json['shape'] as String?;
    if (shapeType == 'circle') {
      final cx = (json['cx'] as num?)?.toDouble() ?? 0.0;
      final cy = (json['cy'] as num?)?.toDouble() ?? 0.0;
      final r = (json['r'] as num?)?.toDouble() ?? 4.0;
      if (!cx.isFinite || !cy.isFinite || !r.isFinite || r <= 0) return null;
      return CircleStroke(
        color: color,
        pressureEnabled: false,
        options: options,
        pageIndex: 0,
        page: virtualPage,
        toolId: toolId,
        center: Offset(cx, cy),
        radius: r,
      );
    }
    if (shapeType == 'rect') {
      final l = (json['l'] as num?)?.toDouble() ?? 0.0;
      final t = (json['t'] as num?)?.toDouble() ?? 0.0;
      final r = (json['r'] as num?)?.toDouble() ?? 0.0;
      final b = (json['b'] as num?)?.toDouble() ?? 0.0;
      final rot = (json['rot'] as num?)?.toDouble() ?? 0.0;
      if (!l.isFinite || !t.isFinite || !r.isFinite || !b.isFinite) return null;
      return RectangleStroke(
        color: color,
        pressureEnabled: false,
        options: options,
        pageIndex: 0,
        page: virtualPage,
        toolId: toolId,
        rect: Rect.fromLTRB(l, t, r, b),
        rotation: rot.isFinite ? rot : 0.0,
      );
    }

    final rawPts = json['points'];
    if (rawPts is! List || rawPts.isEmpty) return null;
    final stroke = Stroke(
      color: color,
      pressureEnabled: pressureEnabled,
      options: options,
      pageIndex: 0,
      page: virtualPage,
      toolId: toolId,
    );
    for (final pt in rawPts) {
      if (pt is List && pt.length >= 2 && pt[0] is num && pt[1] is num) {
        final x = (pt[0] as num).toDouble();
        final y = (pt[1] as num).toDouble();
        if (!x.isFinite || !y.isFinite) continue;
        final rawP = pt.length >= 3 && pt[2] is num
            ? (pt[2] as num).toDouble()
            : 0.5;
        final p = rawP.isFinite ? rawP : 0.5;
        stroke.points.add(PointVector(x, y, pressureEnabled ? p : null));
      }
    }
    if (stroke.isEmpty) return null;
    return stroke;
  }
}

/// Filename helpers for "Save as note" from the A4 Whiteboard.
abstract final class WhiteboardNoteNaming {
  static final _invalidChars = RegExp(r'[/\\:*?"<>|]');
  static final _multiSpace = RegExp(r'\s+');

  /// Default timestamped note name: `<prefix> YYYY-MM-DD HH-mm`.
  static String defaultNoteName({DateTime? now, String prefix = 'Pizarra'}) {
    final dt = now ?? DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return '$prefix ${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}-${two(dt.minute)}';
  }

  /// Strips invalid filesystem characters (`/ \ : * ? " < > |`), trims
  /// leading/trailing spaces and dots, and falls back to [defaultNoteName]
  /// when empty.
  static String sanitizeNoteName(
    String raw, {
    DateTime? now,
    String prefix = 'Pizarra',
  }) {
    var cleaned = raw
        .replaceAll(_invalidChars, ' ')
        .replaceAll(_multiSpace, ' ')
        .trim();
    while (cleaned.startsWith('.')) {
      cleaned = cleaned.substring(1).trim();
    }
    while (cleaned.endsWith('.')) {
      cleaned = cleaned.substring(0, cleaned.length - 1).trim();
    }
    if (cleaned.isEmpty) return defaultNoteName(now: now, prefix: prefix);
    return cleaned;
  }
}
