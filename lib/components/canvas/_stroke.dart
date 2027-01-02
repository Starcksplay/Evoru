import 'dart:math';

import 'package:collection/collection.dart';
import 'package:fixnum/fixnum.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:one_dollar_unistroke_recognizer/one_dollar_unistroke_recognizer.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_circle_stroke.dart';
import 'package:saber/components/canvas/_rectangle_stroke.dart';
import 'package:saber/data/extensions/list_extensions.dart';
import 'package:saber/data/extensions/point_extensions.dart';
import 'package:sbn/has_size.dart';
import 'package:sbn/tool_id.dart';

class Stroke {
  static final log = Logger('Stroke');

  final List<PointVector> points = [];

  /// Transient (never persisted): when the pen lifted. Loaded strokes
  /// stay null so old ink never combines into a multi-stroke arrow.
  DateTime? finishedAt;

  bool get isEmpty => points.isEmpty;
  int get length => points.length;

  /// True centerline points drawn by the stylus (not the filled outline polygon).
  List<Offset> get rawCenterPoints =>
      [for (final p in points) Offset(p.x, p.y)];

  /// Whether this stroke uses square line caps and miter joins (persisted via
  /// `options.start.cap == false && options.end.cap == false` in `.sbn2`).
  bool get hasSquareCaps => !options.start.cap && !options.end.cap;

  /// Returns true if this stroke is a straight line segment (even when densely sampled).
  bool get isStraightLineShape {
    if (points.length < 2) return false;
    final a = Offset(points.first.x, points.first.y);
    final b = Offset(points.last.x, points.last.y);
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    final lenSq = dx * dx + dy * dy;
    if (lenSq < 100) return false; // at least 10px long
    for (int i = 1; i < points.length - 1; i++) {
      final p = Offset(points[i].x, points[i].y);
      final t = (((p.dx - a.dx) * dx + (p.dy - a.dy) * dy) / lenSq).clamp(0.0, 1.0);
      final proj = Offset(a.dx + t * dx, a.dy + t * dy);
      if ((p - proj).distance > 2.5) return false;
    }
    return true;
  }

  /// Samples points along straight segments (compact for fast BSON load & low RAM,
  /// with at least 6 points per segment so legacy paths never collapse on zoom out).
  static List<Offset> samplePolyline(List<Offset> vertices, {double step = 24.0}) {
    if (vertices.length < 2) return vertices;
    final out = <Offset>[];
    for (int i = 0; i < vertices.length - 1; i++) {
      final a = vertices[i];
      final b = vertices[i + 1];
      final dist = (b - a).distance;
      final steps = (dist / step).ceil().clamp(6, 32);
      for (int s = 0; s < steps; s++) {
        final t = s / steps;
        out.add(Offset(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t));
      }
    }
    out.add(vertices.last);
    return out;
  }

  /// Updates endpoints of a straight line stroke in place with dense sampling.
  void setLineEndpoints(Offset a, Offset b) {
    final sampled = samplePolyline([a, b]);
    points
      ..clear()
      ..addAll([for (final p in sampled) PointVector(p.dx, p.dy, 0.5)]);
    options.isComplete = true;
    options.simulatePressure = false;
    options.start.taperEnabled = false;
    options.end.taperEnabled = false;
    markPolygonNeedsUpdating();
  }

  /// Scales all points of this stroke from [oldBounds] into [newBounds].
  void resizeBounds(Rect oldBounds, Rect newBounds) {
    if (oldBounds.width < 1 && oldBounds.height < 1) return;
    final sx = oldBounds.width < 1 ? 1.0 : newBounds.width / oldBounds.width;
    final sy = oldBounds.height < 1 ? 1.0 : newBounds.height / oldBounds.height;
    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final nx = newBounds.left + (p.x - oldBounds.left) * sx;
      final ny = newBounds.top + (p.y - oldBounds.top) * sy;
      points[i] = PointVector(nx, ny, p.pressure ?? 0.5);
    }
    markPolygonNeedsUpdating();
  }

  int pageIndex;
  HasSize page;
  final ToolId toolId;

  static const defaultColor = Colors.black;
  static const defaultPressureEnabled = true;

  Color color;
  bool pressureEnabled;
  final StrokeOptions options;

  /// True while the stylus/finger is still down on this stroke (prevents
  /// `getPolygon` from mutating `options.simulatePressure` or `optimisePoints()`
  /// mid-drag while still rendering with `isComplete: true`).
  var isActivelyDrawing = false;

  /// Zoom (screen px per page unit) at which this stroke was drawn.
  /// Detail thresholds below are in page units; at 400-800% zoom the
  /// writer intentionally draws detail far finer than those thresholds,
  /// so they scale down with zoom instead of cutting corners on pen-up
  /// (live stroke would differ from the final one). Strokes loaded from
  /// disk keep 1.0: their stored detail is already final.
  var drawnCoordinateScale = 1.0;

  double get _detailScale => drawnCoordinateScale.clamp(1.0, 8.0);

  List<Offset>? _lowQualityPolygon, _highQualityPolygon;
  List<Offset> get lowQualityPolygon =>
      _lowQualityPolygon ??= getPolygon(quality: .low);
  List<Offset> get highQualityPolygon =>
      _highQualityPolygon ??= getPolygon(quality: .high);

  /// Cached single-pass scan of [points]: pressure spread and arc length.
  /// [getPolygon] needs both, and it runs once per quality level on the
  /// UI thread during the first paint of a page, so rescanning every
  /// point for each check multiplies the cost of opening a dense page.
  /// Invalidated together with the polygon caches; [shift] keeps it
  /// valid because neither value depends on absolute position.
  ({double minPressure, double maxPressure, double arcLength})?
  _pointsStats;

  ({double minPressure, double maxPressure, double arcLength})
  get _stats => _pointsStats ??= _computePointsStats();

  ({double minPressure, double maxPressure, double arcLength})
  _computePointsStats() {
    double minP = double.infinity;
    double maxP = double.negativeInfinity;
    double arcLength = 0.0;
    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final pv = p.pressure;
      if (pv != null) {
        if (pv < minP) minP = pv;
        if (pv > maxP) maxP = pv;
      }
      if (i > 0) {
        final dx = p.x - points[i - 1].x;
        final dy = p.y - points[i - 1].y;
        arcLength += sqrt(dx * dx + dy * dy);
      }
    }
    return (minPressure: minP, maxPressure: maxP, arcLength: arcLength);
  }

  Path? _lowQualityPath, _highQualityPath, _livePreviewPath, _vectorPolylinePath;
  Rect? _fastBounds;

  // Low quality = fewer polygon points (zoomed far out), NOT straight
  // segments: smoothing the reduced polygon with quadratic curves keeps
  // live and dry curves curved instead of faceted, at cached-path cost.
  Path get lowQualityPath => _lowQualityPath ??= getPath(lowQualityPolygon);
  Path get highQualityPath => _highQualityPath ??= getPath(highQualityPolygon);

  /// True ONLY for ShapePen polylines (line, arrow, triangle, rhombus).
  /// Never intercepts normal handwriting strokes (fountain, ballpoint, pencil)
  /// so freehand ink always renders faithfully without polyline simplification.
  bool get isVectorShapeStroke =>
      this is! CircleStroke &&
      this is! RectangleStroke &&
      points.length >= 2 &&
      toolId == .shapePen;

  /// Canonical symmetric arrowhead wing half-angle (`32°` from `-u`).
  static const double canonicalArrowWingAngleRad = 32.0 * pi / 180.0;

  /// Computes ONE canonical symmetric default arrowhead from shaft endpoints
  /// [tail] -> [tip] (`u = normalize(tip - tail)`): equal wing lengths
  /// clamped to `[min(strokeWidth * 3.5, L * 0.42), L * 0.42]` at exact `±32°`
  /// from `-u`, anchored strictly to the exact shared center [tip] vertex.
  static ({Offset wing1, Offset wing2, double wingLength})
  computeCanonicalArrowWings(
    Offset tail,
    Offset tip, {
    double strokeWidth = 4.0,
  }) {
    final delta = tip - tail;
    final shaftLen = delta.distance;
    if (shaftLen <= 1e-6) {
      return (wing1: tip, wing2: tip, wingLength: 0.0);
    }
    final ux = delta.dx / shaftLen;
    final uy = delta.dy / shaftLen;
    final bx = -ux;
    final by = -uy;

    final safeStroke = max(0.5, strokeWidth);
    final maxWing = shaftLen * 0.42;
    final minWing = min(safeStroke * 3.5, maxWing);
    final wingLen = (shaftLen * 0.22).clamp(minWing, maxWing);

    final cosT = cos(canonicalArrowWingAngleRad);
    final sinT = sin(canonicalArrowWingAngleRad);
    final wing1 = Offset(
      tip.dx + (bx * cosT - by * sinT) * wingLen,
      tip.dy + (bx * sinT + by * cosT) * wingLen,
    );
    final wing2 = Offset(
      tip.dx + (bx * cosT + by * sinT) * wingLen,
      tip.dy + (-bx * sinT + by * cosT) * wingLen,
    );
    return (wing1: wing1, wing2: wing2, wingLength: wingLen);
  }

  /// Returns the canonical 5-vertex arrow polyline `[tail, tip, wing1, tip, wing2]`.
  static List<Offset> canonicalArrowVertices(
    Offset tail,
    Offset tip, {
    double strokeWidth = 4.0,
  }) {
    final head = computeCanonicalArrowWings(
      tail,
      tip,
      strokeWidth: strokeWidth,
    );
    return [tail, tip, head.wing1, tip, head.wing2];
  }

  /// Builds a regular `.sbn2`-compatible canonical symmetric arrow [Stroke]
  /// (`toolId: ToolId.shapePen`) from [tail] to [tip].
  static Stroke createCanonicalArrow({
    required Offset tail,
    required Offset tip,
    required Color color,
    required double strokeWidth,
    required bool squareCaps,
    required HasSize page,
    int pageIndex = 0,
  }) {
    final opts = StrokeOptions(
      size: strokeWidth,
      thinning: 0,
      smoothing: 0,
      streamline: 0,
      isComplete: true,
      simulatePressure: false,
      start: StrokeEndOptions.start(cap: !squareCaps, taperEnabled: false),
      end: StrokeEndOptions.end(cap: !squareCaps, taperEnabled: false),
    );
    final stroke = Stroke(
      color: color,
      pressureEnabled: false,
      options: opts,
      pageIndex: pageIndex,
      page: page,
      toolId: .shapePen,
    );
    final sampled = samplePolyline(
      canonicalArrowVertices(tail, tip, strokeWidth: strokeWidth),
    );
    stroke.points.addAll([
      for (final p in sampled) PointVector(p.dx, p.dy, 0.5),
    ]);
    stroke.markPolygonNeedsUpdating();
    return stroke;
  }

  /// Builds a regular `.sbn2`-compatible smooth curve [Stroke]
  /// (`toolId: ToolId.shapePen`) from world-space sampled points.
  static Stroke createSmoothCurve({
    required List<Offset> curvePoints,
    required Color color,
    required double strokeWidth,
    required bool squareCaps,
    required HasSize page,
    int pageIndex = 0,
  }) {
    final opts = StrokeOptions(
      size: strokeWidth,
      thinning: 0,
      smoothing: 0,
      streamline: 0,
      isComplete: true,
      simulatePressure: false,
      start: StrokeEndOptions.start(cap: !squareCaps, taperEnabled: false),
      end: StrokeEndOptions.end(cap: !squareCaps, taperEnabled: false),
    );
    final stroke = Stroke(
      color: color,
      pressureEnabled: false,
      options: opts,
      pageIndex: pageIndex,
      page: page,
      toolId: .shapePen,
    );
    stroke.points.addAll([
      for (final p in curvePoints) PointVector(p.dx, p.dy, 0.5),
    ]);
    stroke.markPolygonNeedsUpdating();
    return stroke;
  }

  /// Detects the 5-vertex ShapePen arrow pattern `[start, tip, wing1, tip, wing2]`
  /// and returns its separated shaft and symmetric V-head geometry.
  ///
  /// The shaft terminates retracted behind [tip] by `0.55 * strokeWidth`
  /// along `-u` so that even with square caps it never protrudes past the
  /// continuous `±32°` mitered V-head (`miterLimit: 4.0`).
  ({Offset start, Offset tip, Offset wing1, Offset wing2, Offset retractedShaftEnd})?
  get vectorArrowGeometry {
    if (!isVectorShapeStroke) return null;
    // Use tight tolerance (0.35) first so short arrows and BSON-reloaded arrows
    // never lose their shared tip vertex; fall back to 0.6 for older saved arrows.
    var simplified = simplifyCollinearPoints(points, tolerance: 0.35);
    if (simplified.length != 5) {
      simplified = simplifyCollinearPoints(points, tolerance: 0.6);
      if (simplified.length != 5) return null;
    }
    final start = Offset(simplified[0].x, simplified[0].y);
    final tipA = Offset(simplified[1].x, simplified[1].y);
    final wing1 = Offset(simplified[2].x, simplified[2].y);
    final tipB = Offset(simplified[3].x, simplified[3].y);
    final wing2 = Offset(simplified[4].x, simplified[4].y);
    if ((tipA - tipB).distance > max(3.5, options.size * 0.8)) return null;
    final shaftDelta = tipA - start;
    final shaftLen = shaftDelta.distance;
    final retreat = shaftLen <= 1e-6
        ? 0.0
        : min(options.size * 0.55, shaftLen * 0.4);
    return (
      start: start,
      tip: tipA,
      wing1: wing1,
      wing2: wing2,
      retractedShaftEnd: shaftLen <= 1e-6
          ? tipA
          : tipA - shaftDelta / shaftLen * retreat,
    );
  }

  /// Paints a canonical symmetric arrow bypassing `perfect_freehand`:
  /// - Shaft `tail -> retractedShaftEnd`, cap honoring `evoruSquareLineCaps`.
  /// - V-head as ONE continuous path `wing1 -> tip -> wing2` with
  ///   [StrokeJoin.miter] (`strokeMiterLimit: 4.0`).
  ///
  /// Returns `true` if this stroke matched the canonical arrow pattern and was painted.
  bool drawCanonicalArrowIfMatch(
    Canvas canvas,
    Color color,
    double strokeWidth,
  ) {
    final arrow = vectorArrowGeometry;
    if (arrow == null) return false;
    final head = computeCanonicalArrowWings(
      arrow.start,
      arrow.tip,
      strokeWidth: strokeWidth,
    );
    final shaftPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = hasSquareCaps ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = StrokeJoin.miter;
    canvas.drawLine(arrow.start, arrow.retractedShaftEnd, shaftPaint);

    final headPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = hasSquareCaps ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = StrokeJoin.miter
      ..strokeMiterLimit = 4.0;
    final headPath = Path()
      ..moveTo(head.wing1.dx, head.wing1.dy)
      ..lineTo(arrow.tip.dx, arrow.tip.dy)
      ..lineTo(head.wing2.dx, head.wing2.dy);
    canvas.drawPath(headPath, headPaint);
    return true;
  }

  /// Resolves the cleanest [StrokeJoin] for a vector polyline stroke:
  /// miter (with limit 4.0) when [hasSquareCaps] is active, falling back to
  /// bevel when any interior corner angle is sharper than 30°.
  StrokeJoin get vectorPolylineJoin {
    if (!hasSquareCaps) return StrokeJoin.round;
    const acuteThreshold = 30.0 * pi / 180.0;
    final arrow = vectorArrowGeometry;
    if (arrow != null) {
      final v1 = arrow.wing1 - arrow.tip;
      final v2 = arrow.wing2 - arrow.tip;
      final d1 = v1.distance;
      final d2 = v2.distance;
      if (d1 > 1e-6 && d2 > 1e-6) {
        final dot = ((v1.dx * v2.dx + v1.dy * v2.dy) / (d1 * d2)).clamp(-1.0, 1.0);
        if (acos(dot) < acuteThreshold) return StrokeJoin.bevel;
      }
      return StrokeJoin.miter;
    }
    final simplified = simplifyCollinearPoints(points, tolerance: 0.6);
    for (int i = 1; i < simplified.length - 1; i++) {
      final a = Offset(simplified[i - 1].x, simplified[i - 1].y);
      final v = Offset(simplified[i].x, simplified[i].y);
      final b = Offset(simplified[i + 1].x, simplified[i + 1].y);
      final v1 = a - v;
      final v2 = b - v;
      final d1 = v1.distance;
      final d2 = v2.distance;
      if (d1 > 1e-6 && d2 > 1e-6) {
        final dot = ((v1.dx * v2.dx + v1.dy * v2.dy) / (d1 * d2)).clamp(-1.0, 1.0);
        if (acos(dot) < acuteThreshold) return StrokeJoin.bevel;
      }
    }
    return StrokeJoin.miter;
  }

  /// Cached simplified centerline [Path] for [ShapePen] polylines.
  /// Built lazily on first paint; reduces 100-600 collinear points to 2-5 vertices.
  Path get vectorPolylinePath =>
      _vectorPolylinePath ??= _buildVectorPolylinePath();

  Path _buildVectorPolylinePath() {
    final path = Path();
    if (points.isEmpty) return path;
    final arrow = vectorArrowGeometry;
    if (arrow != null) {
      // Retracted shaft + single continuous V-head subpath
      path
        ..moveTo(arrow.start.dx, arrow.start.dy)
        ..lineTo(arrow.retractedShaftEnd.dx, arrow.retractedShaftEnd.dy)
        ..moveTo(arrow.wing1.dx, arrow.wing1.dy)
        ..lineTo(arrow.tip.dx, arrow.tip.dy)
        ..lineTo(arrow.wing2.dx, arrow.wing2.dy);
      return path;
    }
    final simplified = simplifyCollinearPoints(points, tolerance: 0.6);
    path.moveTo(simplified.first.x, simplified.first.y);
    for (int i = 1; i < simplified.length; i++) {
      path.lineTo(simplified[i].x, simplified[i].y);
    }
    return path;
  }

  /// Fast collinear point reduction (in memory only; never mutates saved [points]).
  static List<PointVector> simplifyCollinearPoints(
    List<PointVector> pts, {
    double tolerance = 0.6,
  }) {
    if (pts.length <= 2) return pts;
    final out = <PointVector>[pts.first];
    int anchor = 0;
    final tolSq = tolerance * tolerance;
    for (int i = 2; i < pts.length; i++) {
      final a = pts[anchor];
      final b = pts[i];
      final mid = pts[i - 1];
      final dx = b.x - a.x;
      final dy = b.y - a.y;
      final lenSq = dx * dx + dy * dy;
      final double distSq;
      if (lenSq < 1e-6) {
        final mx = mid.x - a.x;
        final my = mid.y - a.y;
        distSq = mx * mx + my * my;
      } else {
        final t = (((mid.x - a.x) * dx + (mid.y - a.y) * dy) / lenSq)
            .clamp(0.0, 1.0);
        final px = a.x + t * dx;
        final py = a.y + t * dy;
        final mx = mid.x - px;
        final my = mid.y - py;
        distSq = mx * mx + my * my;
      }
      if (distSq > tolSq) {
        out.add(mid);
        anchor = i - 1;
      }
    }
    out.add(pts.last);
    return out;
  }

  /// Fast cached bounding box computed directly from [points] without building
  /// `perfect_freehand` polygons or `highQualityPath`.
  Rect get fastBounds => _fastBounds ??= _computeFastBounds();

  Rect _computeFastBounds() {
    if (points.isEmpty) return Rect.zero;
    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;
    for (final p in points) {
      if (p.x < minX) minX = p.x;
      if (p.y < minY) minY = p.y;
      if (p.x > maxX) maxX = p.x;
      if (p.y > maxY) maxY = p.y;
    }
    final pad = options.size * 0.5;
    return Rect.fromLTRB(minX - pad, minY - pad, maxX + pad, maxY + pad);
  }

  /// Lightweight centerline path for 90Hz live drawing (avoids running
  /// perfect_freehand on every stylus event; definitive highQualityPath is
  /// computed once on pointer up).
  Path get livePreviewPath => _livePreviewPath ??= _buildLivePreviewPath();

  Path _buildLivePreviewPath() {
    final path = Path();
    if (points.isEmpty) return path;
    path.moveTo(points.first.x, points.first.y);
    if (points.length == 1) {
      path.lineTo(points.first.x + 0.1, points.first.y);
      return path;
    }
    for (int i = 1; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      path.quadraticBezierTo(
        p1.x,
        p1.y,
        (p1.x + p2.x) * 0.5,
        (p1.y + p2.y) * 0.5,
      );
    }
    path.lineTo(points.last.x, points.last.y);
    return path;
  }

  void shift(Offset offset) {
    if (offset == .zero) return;

    points.shift(offset);
    _lowQualityPolygon?.shift(offset);
    _highQualityPolygon?.shift(offset);
    _lowQualityPath = _lowQualityPath?.shift(offset);
    _highQualityPath = _highQualityPath?.shift(offset);
    _livePreviewPath = _livePreviewPath?.shift(offset);
    _vectorPolylinePath = _vectorPolylinePath?.shift(offset);
    _fastBounds = _fastBounds?.shift(offset);
  }

  /// Rotates all points around [pivot], preserving pressure/options.
  void rotateAround(Offset pivot, double angleRad) {
    if (angleRad == 0) return;
    final c = cos(angleRad), sn = sin(angleRad);
    for (int i = 0; i < points.length; i++) {
      final pt = points[i];
      final dx = pt.x - pivot.dx, dy = pt.y - pivot.dy;
      points[i] = PointVector(
          pivot.dx + dx * c - dy * sn, pivot.dy + dx * sn + dy * c,
          pt.pressure);
    }
    markPolygonNeedsUpdating();
  }

  void markPolygonNeedsUpdating() {
    _lowQualityPolygon = null;
    _highQualityPolygon = null;
    _lowQualityPath = null;
    _highQualityPath = null;
    _livePreviewPath = null;
    _vectorPolylinePath = null;
    _fastBounds = null;
    _pointsStats = null;
  }

  /// Releases rebuildable polygon/Path caches while keeping raw [points] intact.
  void clearDerivedCaches() => markPolygonNeedsUpdating();

  new({
    required this.color,
    required this.pressureEnabled,
    required this.options,
    required this.pageIndex,
    required this.page,
    required this.toolId,
  });

  factory fromJson(
    Map<String, dynamic> json, {
    required int fileVersion,
    required int pageIndex,
    required HasSize page,
  }) {
    assert(json['i'] == pageIndex || json['i'] == null);
    switch (json['shape'] as String?) {
      case null:
        break;
      case 'circle':
        return CircleStroke.fromJson(
          json,
          fileVersion: fileVersion,
          pageIndex: pageIndex,
          page: page,
        );
      case 'rect':
        return RectangleStroke.fromJson(
          json,
          fileVersion: fileVersion,
          pageIndex: pageIndex,
          page: page,
        );
      default:
        log.severe('Unknown shape: ${json['shape']}');
    }

    final ToolId toolId = .parsePenType(json['ty'], fallback: .fountainPen);

    final options = StrokeOptions.fromJson(json);
    final pressureEnabled = json['pe'] ?? defaultPressureEnabled;
    if (toolId == .shapePen) {
      // Set smoothing and streamline to 0 for ShapePen
      // to mitigate https://github.com/saber-notes/saber/issues/1587
      options.smoothing = 0;
      options.streamline = 0;
    }

    final Color color;
    switch (json['c']) {
      case (final int value):
        color = Color(value);
      case (final Int64 value):
        color = Color(value.toInt());
      case null:
        color = defaultColor;
      default:
        throw Exception(
          'Invalid color value: (${json['c'].runtimeType}) ${json['c']}',
        );
    }

    final offset = Offset(
      (json['ox'] as num?)?.toDouble() ?? 0.0,
      (json['oy'] as num?)?.toDouble() ?? 0.0,
    );
    final pointsJson = json['p'] as List<dynamic>;
    final Iterable<PointVector> points;
    if (fileVersion >= 13) {
      points = pointsJson.map(
        (point) => PointExtensions.fromBsonBinary(json: point, offset: offset),
      );
    } else {
      points = pointsJson.map(
        // ignore: deprecated_member_use_from_same_package
        (point) => PointExtensions.fromJson(
          json: Map<String, dynamic>.from(point),
          offset: offset,
        ),
      );
    }

    final stroke = Stroke(
      color: color,
      pressureEnabled: pressureEnabled,
      options: options,
      pageIndex: pageIndex,
      page: page,
      toolId: toolId,
    )..points.addAll(points);

    // ShapePen strokes saved by older versions sampled every ~8px
    // (up to 200 points per segment, ~600 for a triangle), even though
    // the geometry is just a few straight segments. Those collinear
    // points are parsed for every page on open and copied back from
    // the worker isolate, so shape-heavy notebooks open slowly.
    // Compact them once at load to the same sampling new shapes use
    // today; the next save then persists the smaller file.
    if (toolId == .shapePen && stroke.points.length > 48) {
      final vertices = simplifyCollinearPoints(stroke.points, tolerance: 0.35);
      if (vertices.length < stroke.points.length) {
        final pressure = stroke.points.first.pressure;
        final sampled = samplePolyline([
          for (final v in vertices) Offset(v.x, v.y),
        ]);
        if (sampled.length < stroke.points.length) {
          stroke.points
            ..clear()
            ..addAll([
              for (final p in sampled) PointVector(p.dx, p.dy, pressure),
            ]);
        }
      }
    }

    return stroke;
  }
  Map<String, dynamic> toJson() {
    // these json keys should not be the same as the ones in [StrokeOptions.toJson]
    return {
      'shape': null,
      'p': points
          .where((point) => point.isFinite)
          .map((PointVector point) => point.toBsonBinary())
          .toList(),
      'i': pageIndex,
      'ty': toolId.id,
      'pe': pressureEnabled,
      'c': color.toARGB32(),
    }..addAll(options.toJson());
  }

  /// Adds a point. Returns false when [minDistance] (page units, derived
  /// from a screen-space threshold by the caller) dedupes it: at high
  /// zoom the stylus reports many sub-pixel page-space positions whose
  /// jitter perfect_freehand amplifies into wobble, and each one forces
  /// a full polygon rebuild. The last point stays anchored (never
  /// moved): 0.35 screen px is sub-pixel, so no visible lag, and the
  /// anchor guarantees slow writing accumulates past the threshold
  /// and the next point always lands instead of collapsing to a line.
  bool addPoint(Offset point, [double? pressure, double minDistance = 0]) {
    if (!pressureEnabled) {
      pressure = null;
    } else if (pressure != null) {
      options.simulatePressure = false;
    }

    if (minDistance > 0 && points.length > 1) {
      final last = points.last;
      final dx = point.dx - last.x;
      final dy = point.dy - last.y;
      if (dx * dx + dy * dy < minDistance * minDistance) {
        return false;
      }
    }

    points.add(PointVector(point.dx, point.dy, pressure));
    markPolygonNeedsUpdating();
    return true;
  }

  void addPoints(List<Offset> points) {
    for (final point in points) {
      addPoint(point);
    }
  }

  void popFirstPoint() {
    points.removeAt(0);
    markPolygonNeedsUpdating();
  }

  /// Points that are closer than this
  /// threshold multiplied by the stroke's size
  /// will be counted as duplicates.
  static const _optimisePointsThreshold = 0.1;

  /// Removes points that are too close together. See [_optimisePointsThreshold].
  ///
  /// This function is idempotent, so running it multiple times
  /// will not change the result.
  ///
  /// This function does not change [_polygonNeedsUpdating].
  void optimisePoints({double thresholdMultiplier = _optimisePointsThreshold}) {
    if (points.length <= 3) return;
    // Points are removed below, so the cached scan no longer applies.
    _pointsStats = null;

    final minDistance = options.size * thresholdMultiplier / _detailScale;

    // Remove points with null pressure only when other points carry real/simulated
    // pressure; never wipe pressureless strokes where every point has null pressure.
    if (pressureEnabled && points.any((point) => point.pressure != null)) {
      points.removeWhere((point) => point.pressure == null);
    }

    for (int i = 1; i < points.length - 1; i++) {
      final point = points[i];
      final prev = points[i - 1];
      final next = points[i + 1];

      if (prev.distanceSquaredTo(point) < minDistance * minDistance &&
          point.distanceSquaredTo(next) < minDistance * minDistance) {
        points.removeAt(i);
        i--;
      }
    }
  }

  /// Drops near-zero-length trailing points that create seams/pinholes.
  List<PointVector> _dedupeTrailing(List<PointVector> pts) {
    if (pts.length < 3) return pts;
    final out = List<PointVector>.of(pts);
    final minSq = 0.04 / (_detailScale * _detailScale);
    while (out.length > 2 &&
        out[out.length - 1].distanceSquaredTo(out[out.length - 2]) < minSq) {
      out.removeAt(out.length - 2);
    }
    return out;
  }

  @protected
  List<Offset> getPolygon({required StrokeQuality quality}) {
    if (points.isNotEmpty &&
        points.length <= 2 &&
        points.first.distanceSquaredTo(points.last) <= 4.0) {
      final r = options.size * 0.5;
      final cx = points.first.x;
      final cy = points.first.y;
      const segments = 16;
      return [
        for (int i = 0; i < segments; i++)
          Offset(
            cx + cos(i * 2 * pi / segments) * r,
            cy + sin(i * 2 * pi / segments) * r,
          ),
      ];
    }

    if (!pressureEnabled) {
      options.simulatePressure = false;
    }

    final effectiveSimulatePressure = options.simulatePressure;

    // Dynamically cap customTaper to 30% of stroke arc length so short accents/dots
    // never vanish even when Taper is set to 100% (42px).
    StrokeOptions effectiveOptions = options;
    final hasCustomTaper =
        (options.start.taperEnabled && options.start.customTaper != null) ||
        (options.end.taperEnabled && options.end.customTaper != null);
    if (hasCustomTaper || effectiveSimulatePressure != options.simulatePressure) {
      double? cappedStart = options.start.customTaper;
      double? cappedEnd = options.end.customTaper;
      if (hasCustomTaper && points.length >= 2) {
        final maxTaper = max(min(1.0, options.size * 0.25), _stats.arcLength * 0.30);
        if (cappedStart != null && cappedStart > maxTaper) cappedStart = maxTaper;
        if (cappedEnd != null && cappedEnd > maxTaper) cappedEnd = maxTaper;
      }
      effectiveOptions = options.copyWith(
        simulatePressure: effectiveSimulatePressure,
        start: options.start.taperEnabled
            ? StrokeEndOptions.start(
                taperEnabled: true,
                customTaper: cappedStart,
              )
            : options.start,
        end: options.end.taperEnabled
            ? StrokeEndOptions.end(
                taperEnabled: true,
                customTaper: cappedEnd,
              )
            : options.end,
      );
    }

    final rememberSimulatedPressure =
        !isActivelyDrawing &&
        quality == .high &&
        options.simulatePressure &&
        options.isComplete;

    if (effectiveOptions.thinning > 0.35) {
      effectiveOptions = effectiveOptions.copyWith(thinning: 0.35);
    }

    // When remembering simulated pressure, perfect_freehand writes pressures
    // in-place into the passed list. Dedupe trailing points in-place on `points`
    // so simulated pressures land directly on `this.points` instead of a temp copy.
    final List<PointVector> inputPoints;
    if (rememberSimulatedPressure) {
      final minSq = 0.04 / (_detailScale * _detailScale);
      while (points.length > 2 &&
          points[points.length - 1].distanceSquaredTo(points[points.length - 2]) <
              minSq) {
        points.removeAt(points.length - 2);
      }
      inputPoints = points;
    } else {
      inputPoints = _dedupeTrailing(skipPoints(points, quality.N));
    }

    final polygon = getStroke(
      inputPoints,
      options: quality.isLowQuality
          ? effectiveOptions.copyWith(
              simulatePressure: false,
              smoothing: 0,
              streamline: 0,
            )
          : effectiveOptions,
      rememberSimulatedPressure: rememberSimulatedPressure,
    );

    if (rememberSimulatedPressure) {
      // Ensure we don't simulate pressure again
      options.simulatePressure = false;
      // Remove points that are too close together
      optimisePoints();
    }

    return polygon;
  }

  /// Returns a [Path] that represents the stroke.
  ///
  /// If [smooth] is true, and the stroke is complete,
  /// the path will be a smooth curve between the points in [polygon].
  ///
  /// Otherwise, the path will use straight lines between each point
  /// in [polygon] for performance.
  @protected
  Path getPath(List<Offset> polygon, {bool smooth = true}) {
    if (smooth && options.isComplete) {
      return smoothPathFromPolygon(polygon);
    }

    return Path()
      ..fillType = PathFillType.nonZero
      ..addPolygon(polygon, true);
  }

  /// Returns a list with every Nth point in [points].
  static List<PointVector> skipPoints(List<PointVector> points, int N) {
    // Nothing is being skipped, just return [points].
    if (N <= 1) return points;

    // If we have too few points, skip less points
    final divided = points.length / N;
    const minDivided = 8;
    if (divided < minDivided) {
      N = (N * divided / minDivided).floor();
      if (N <= 1) return points;
    }

    return [
      for (int i = 0; i < points.length - 1; i += N) points[i],
      points.last,
    ];
  }

  static Path smoothPathFromPolygon(List<Offset> polygon) {
    if (polygon.isEmpty) return Path();
    final path = Path();
    path.moveTo(polygon.first.dx, polygon.first.dy);
    if (polygon.length == 2) {
      path.lineTo(polygon.last.dx, polygon.last.dy);
      return path..close();
    }
    for (int i = 1; i < polygon.length - 1; i++) {
      final p1 = polygon[i];
      final p2 = polygon[i + 1];
      final mid = (p1 + p2) / 2;
      path.quadraticBezierTo(p1.dx, p1.dy, mid.dx, mid.dy);
    }
    final pLast = polygon.last;
    final pFirst = polygon.first;
    final endMid = (pLast + pFirst) / 2;
    path.quadraticBezierTo(pLast.dx, pLast.dy, endMid.dx, endMid.dy);
    return path..close();
  }

  String toSvgPath() {
    String toSvgPoint(Offset point) {
      return '${point.dx} '
          '${page.size.height - point.dy}';
    }

    // Remove NaN points, and convert to SVG coordinates
    final svgPoints = highQualityPolygon
        .where((offset) => offset.isFinite)
        .map(toSvgPoint);

    return svgPoints.isNotEmpty ? 'M${svgPoints.join('L')}' : '';
  }

  double get maxY {
    return points.isEmpty ? 0 : points.map((point) => point.y).reduce(max);
  }

  RecognizedUnistroke? detectShape() {
    if (points.length < 3) return null;
    return recognizeUnistroke(points);
  }

  /// Minimum chord length in page units for automatic line straightening so
  /// normal handwriting strokes (`l`, `1`, `t`, `I`, `/`, `-`, etc.) are never
  /// straightened on pen-up even when `autoStraightenLines` is enabled.
  static const minAutoStraightenLength = 120.0;

  /// Pure geometric straightness check shared by [isStraightLine] and unit tests.
  /// Requires a genuinely long (`>= minLengthPx`), virtually straight stroke
  /// with high chord-to-path ratio and tiny perpendicular deviation.
  static bool isGeometricallyLongStraightLine(
    List<Offset> pts, {
    double minLengthPx = minAutoStraightenLength,
    double minStraightnessRatio = 0.965,
    double maxPerpFraction = 0.035,
    double minPerpTolerance = 5.0,
  }) {
    if (pts.length < 3) return false;
    final a = pts.first;
    final b = pts.last;
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    final chord = sqrt(dx * dx + dy * dy);
    if (chord < minLengthPx) return false;

    double pathLen = 0.0;
    for (int i = 1; i < pts.length; i++) {
      final sdx = pts[i].dx - pts[i - 1].dx;
      final sdy = pts[i].dy - pts[i - 1].dy;
      pathLen += sqrt(sdx * sdx + sdy * sdy);
    }
    if (pathLen < minLengthPx || (chord / pathLen) < minStraightnessRatio) {
      return false;
    }

    final lenSq = dx * dx + dy * dy;
    final maxAllowedPerp = max(minPerpTolerance, chord * maxPerpFraction);
    for (int i = 1; i < pts.length - 1; i++) {
      final p = pts[i];
      final t = (((p.dx - a.dx) * dx + (p.dy - a.dy) * dy) / lenSq)
          .clamp(0.0, 1.0);
      final px = a.dx + t * dx;
      final py = a.dy + t * dy;
      final perp = sqrt((p.dx - px) * (p.dx - px) + (p.dy - py) * (p.dy - py));
      if (perp > maxAllowedPerp) return false;
    }
    return true;
  }

  /// Uses strict geometric validation plus the one_dollar_unistroke_recognizer
  /// package to recognize ONLY genuinely long, intentional straight lines.
  bool isStraightLine([int minLength = 5]) {
    if (points.length < 3) return false;

    final minLengthPx = max(minAutoStraightenLength, minLength * options.size);
    if (!isGeometricallyLongStraightLine(
      rawCenterPoints,
      minLengthPx: minLengthPx,
    )) {
      return false;
    }

    final recognized = recognizeUnistroke(
      points,
      overrideReferenceUnistrokes: default$1Unistrokes
          .where((unistroke) => unistroke.name == DefaultUnistrokeNames.line)
          .toList(),
    );
    if (recognized == null) return false;
    assert(recognized.name == DefaultUnistrokeNames.line);
    return recognized.score >= 0.85;
  }

  /// Replaces the points in this stroke with a straight line.
  ///
  /// If the resulting line is close to horizontal or vertical,
  /// it will be snapped to be exactly horizontal or vertical.
  void convertToLine() {
    assert(points.length >= 2);

    // Use the average pressure
    final pressure = points.map((point) => point.pressure ?? 0.5).average;
    var firstPoint = PointVector.fromOffset(
      offset: points.first,
      pressure: pressure,
    );
    var lastPoint = PointVector.fromOffset(
      offset: points.last,
      pressure: pressure,
    );

    // Snap to the horizontal or vertical axis
    (firstPoint, lastPoint) = snapLine(firstPoint, lastPoint);

    final sampled = samplePolyline([
      Offset(firstPoint.x, firstPoint.y),
      Offset(lastPoint.x, lastPoint.y),
    ]);
    points
      ..clear()
      ..addAll([for (final p in sampled) PointVector(p.dx, p.dy, pressure)]);
    options.isComplete = true;
    options.simulatePressure = false;
    options.start.taperEnabled = false;
    options.end.taperEnabled = false;
    markPolygonNeedsUpdating();
  }

  /// Snaps a line to either horizontal or vertical
  /// if the angle is close enough.
  static (PointVector firstPoint, PointVector lastPoint) snapLine(
    PointVector firstPoint,
    PointVector lastPoint,
  ) {
    final dx = (lastPoint.dx - firstPoint.dx).abs();
    final dy = (lastPoint.dy - firstPoint.dy).abs();
    final angle = atan2(dy, dx);

    const snapAngle = 5 * pi / 180; // 5 degrees
    if (angle < snapAngle) {
      // snap to horizontal
      return (
        firstPoint,
        PointVector(lastPoint.dx, firstPoint.dy, lastPoint.pressure),
      );
    } else if (angle > pi / 2 - snapAngle) {
      // snap to vertical
      return (
        firstPoint,
        PointVector(firstPoint.dx, lastPoint.dy, lastPoint.pressure),
      );
    } else {
      return (firstPoint, lastPoint);
    }
  }

  Stroke copy() => Stroke(
    color: color,
    pressureEnabled: pressureEnabled,
    options: options.copyWith(),
    pageIndex: pageIndex,
    page: page,
    toolId: toolId,
  )..points.addAll(points);
}

class StrokeQuality {
  @visibleForTesting
  const new(this.N);

  /// We use every Nth point for this quality level.
  final int N;

  static const low = StrokeQuality(4);
  static const high = StrokeQuality(1);

  bool get isLowQuality => N > 1;
}
