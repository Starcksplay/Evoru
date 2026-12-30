import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_circle_stroke.dart';
import 'package:saber/components/canvas/_rectangle_stroke.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:sbn/has_size.dart';
import 'package:sbn/tool_id.dart';

/// Camera model for the infinite whiteboard supporting arbitrary positive and
/// negative world coordinates (`X`, `Y`) and smooth pinch-zoom (`0.2x`–`4.0x`).
class InfiniteCamera {
  const InfiniteCamera({
    this.offset = Offset.zero,
    this.scale = 1.0,
  });

  static const double minScale = 0.2;
  static const double maxScale = 4.0;

  /// Screen position of world origin `(0, 0)`.
  final Offset offset;

  /// Zoom factor (`0.2` to `4.0`).
  final double scale;

  Offset worldToScreen(Offset world) => Offset(
    world.dx * scale + offset.dx,
    world.dy * scale + offset.dy,
  );

  Offset screenToWorld(Offset screen) => Offset(
    (screen.dx - offset.dx) / scale,
    (screen.dy - offset.dy) / scale,
  );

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
  InfiniteCamera zoomAtFocalPoint({
    required double nextScale,
    required Offset focalScreen,
    Offset panDelta = Offset.zero,
  }) {
    final clampedScale = nextScale.clamp(minScale, maxScale);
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
  static InfiniteCamera fitBoundsOrCenter(
    Rect? contentBounds,
    Size viewportSize, {
    double padding = 48.0,
  }) {
    final viewCenter = Offset(viewportSize.width * 0.5, viewportSize.height * 0.5);
    if (contentBounds == null ||
        (contentBounds.width <= 0 && contentBounds.height <= 0)) {
      return InfiniteCamera(offset: viewCenter, scale: 1.0);
    }
    final availW = math.max(100.0, viewportSize.width - padding * 2);
    final availH = math.max(100.0, viewportSize.height - padding * 2);
    final fitScaleX = contentBounds.width > 1 ? availW / contentBounds.width : 1.0;
    final fitScaleY = contentBounds.height > 1 ? availH / contentBounds.height : 1.0;
    final targetScale = math.min(1.0, math.min(fitScaleX, fitScaleY)).clamp(minScale, maxScale);
    final contentCenter = contentBounds.center;
    final nextOffset = Offset(
      viewCenter.dx - contentCenter.dx * targetScale,
      viewCenter.dy - contentCenter.dy * targetScale,
    );
    return InfiniteCamera(offset: nextOffset, scale: targetScale);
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
      final Rect bounds;
      if (s is CircleStroke) {
        final pad = s.options.size * 0.5 + 2.0;
        bounds = Rect.fromCircle(center: s.center, radius: s.radius + pad);
      } else if (s is RectangleStroke) {
        bounds = s.rect.inflate(s.options.size * 0.5 + 2.0);
      } else {
        bounds = s.fastBounds;
      }
      if (bounds.overlaps(visibleWorldRect)) {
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
class InfiniteWhiteboardDocument {
  InfiniteWhiteboardDocument({
    List<Stroke>? strokes,
    List<EditableShape>? shapes,
    this.camera = const InfiniteCamera(),
  }) : strokes = strokes ?? [],
       shapes = shapes ?? [];

  static const int currentVersion = 1;
  static const String fileName = '_evoru_infinite_whiteboard.json';
  static const HasSize virtualPage = HasSize(Size(100000, 100000));

  final List<Stroke> strokes;
  final List<EditableShape> shapes;
  final InfiniteCamera camera;

  Map<String, dynamic> toJson() => {
    'version': currentVersion,
    'camera': {
      'ox': camera.offset.dx,
      'oy': camera.offset.dy,
      'scale': camera.scale,
    },
    'strokes': [for (final s in strokes) _strokeToJson(s)],
    'shapes': [for (final sh in shapes) sh.toJson()],
  };

  String toJsonString() => jsonEncode(toJson());

  factory InfiniteWhiteboardDocument.fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return InfiniteWhiteboardDocument();
    return InfiniteWhiteboardDocument.fromJson(
      Map<String, dynamic>.from(decoded),
    );
  }

  factory InfiniteWhiteboardDocument.fromJson(Map<String, dynamic> json) {
    final camRaw = json['camera'];
    InfiniteCamera camera = const InfiniteCamera();
    if (camRaw is Map) {
      final ox = (camRaw['ox'] as num?)?.toDouble() ?? 0.0;
      final oy = (camRaw['oy'] as num?)?.toDouble() ?? 0.0;
      final scale = ((camRaw['scale'] as num?)?.toDouble() ?? 1.0).clamp(
        InfiniteCamera.minScale,
        InfiniteCamera.maxScale,
      );
      camera = InfiniteCamera(offset: Offset(ox, oy), scale: scale);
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
    );
  }

  static Map<String, dynamic> _strokeToJson(Stroke s) {
    final base = <String, dynamic>{
      'toolId': s.toolId.id,
      'color': s.color.toARGB32(),
      'size': s.options.size,
      'pressureEnabled': s.pressureEnabled,
      'thinning': s.options.thinning,
      'smoothing': s.options.smoothing,
      'streamline': s.options.streamline,
      'squareCaps': s.hasSquareCaps,
    };
    if (s is CircleStroke) {
      base['shape'] = 'circle';
      base['cx'] = s.center.dx;
      base['cy'] = s.center.dy;
      base['r'] = s.radius;
    } else if (s is RectangleStroke) {
      base['shape'] = 'rect';
      base['l'] = s.rect.left;
      base['t'] = s.rect.top;
      base['r'] = s.rect.right;
      base['b'] = s.rect.bottom;
    } else {
      base['points'] = [
        for (final p in s.points)
          if (p.isFinite) [p.x, p.y, p.pressure ?? 0.5],
      ];
    }
    return base;
  }

  static Stroke? _strokeFromJson(Map<String, dynamic> json) {
    final toolId = ToolId.parsePenType(json['toolId'], fallback: ToolId.fountainPen);
    final color = Color((json['color'] as num?)?.toInt() ?? 0xFF000000);
    final size = (json['size'] as num?)?.toDouble() ?? 5.0;
    final pressureEnabled = json['pressureEnabled'] != false;
    final thinning = (json['thinning'] as num?)?.toDouble() ?? 0.5;
    final smoothing = (json['smoothing'] as num?)?.toDouble() ?? 0.5;
    final streamline = (json['streamline'] as num?)?.toDouble() ?? 0.5;
    final squareCaps = json['squareCaps'] == true;

    final options = StrokeOptions(
      size: size,
      thinning: thinning,
      smoothing: smoothing,
      streamline: streamline,
      isComplete: true,
      simulatePressure: false,
      start: StrokeEndOptions.start(cap: !squareCaps, taperEnabled: false),
      end: StrokeEndOptions.end(cap: !squareCaps, taperEnabled: false),
    );

    final shapeType = json['shape'] as String?;
    if (shapeType == 'circle') {
      final cx = (json['cx'] as num?)?.toDouble() ?? 0.0;
      final cy = (json['cy'] as num?)?.toDouble() ?? 0.0;
      final r = (json['r'] as num?)?.toDouble() ?? 4.0;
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
      return RectangleStroke(
        color: color,
        pressureEnabled: false,
        options: options,
        pageIndex: 0,
        page: virtualPage,
        toolId: toolId,
        rect: Rect.fromLTRB(l, t, r, b),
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
      if (pt is List && pt.length >= 2) {
        final x = (pt[0] as num).toDouble();
        final y = (pt[1] as num).toDouble();
        final p = pt.length >= 3 ? (pt[2] as num?)?.toDouble() : 0.5;
        stroke.points.add(PointVector(x, y, pressureEnabled ? p : null));
      }
    }
    if (stroke.isEmpty) return null;
    return stroke;
  }
}

/// Filename helpers for "Save as note" from the A4 Whiteboard.
abstract final class WhiteboardNoteNaming {
  static final RegExp _invalidChars = RegExp(r'[/\\:*?"<>|]');
  static final RegExp _multiSpace = RegExp(r'\s+');

  /// Default timestamped note name: `Pizarra YYYY-MM-DD HH-mm`.
  static String defaultNoteName({DateTime? now}) {
    final dt = now ?? DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return 'Pizarra ${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}-${two(dt.minute)}';
  }

  /// Strips invalid filesystem characters (`/ \ : * ? " < > |`), trims
  /// leading/trailing spaces and dots, and falls back to [defaultNoteName]
  /// when empty.
  static String sanitizeNoteName(String raw, {DateTime? now}) {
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
    if (cleaned.isEmpty) return defaultNoteName(now: now);
    return cleaned;
  }
}
