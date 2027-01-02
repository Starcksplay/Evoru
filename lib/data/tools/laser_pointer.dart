import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/extensions/list_extensions.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/_tool.dart';
import 'package:saber/data/tools/pen.dart';
import 'package:sbn/tool_id.dart';

class LaserPointer extends Tool {
  new _();

  static final _currentLaserPointer = LaserPointer._();
  static LaserPointer get currentLaserPointer => _currentLaserPointer;

  @override
  ToolId get toolId => .laserPointer;

  static const outerColor = Colors.red;
  final pressureEnabled = false;
  final options = StrokeOptions(smoothing: 0.7, streamline: 0.7);

  /// List of timings that correspond to the delay between each point
  /// in the stroke. The first point has a delay of 0.
  ///
  /// This is used to fade out each point in the stroke one by one.
  List<Duration> strokePointDelays = [];

  /// Stopwatch used to find the time elapsed since the last point.
  final _stopwatch = Stopwatch();

  /// Whether the user is currently drawing with the laser.
  /// This is used to prevent strokes fading out until the user
  /// has finished drawing.
  static var isDrawing = false;

  void onDragStart(Offset position, EditorPage page, int pageIndex) {
    isDrawing = true;
    Pen.currentStroke = LaserStroke(
      color: outerColor,
      pressureEnabled: pressureEnabled,
      options: options.copyWith(),
      pageIndex: pageIndex,
      page: page,
      toolId: toolId,
    );

    strokePointDelays = [];
    _stopwatch.reset();
    onDragUpdate(position);
    _stopwatch.start();
  }

  void onDragUpdate(Offset position, {@visibleForTesting Duration? elapsed}) {
    isDrawing = true;
    final stroke = Pen.currentStroke;
    if (stroke == null) return;
    if (stroke.addPoint(position)) {
      strokePointDelays.add(elapsed ?? _stopwatch.elapsed);
      _stopwatch.reset();
    }
  }

  LaserStroke? onDragEnd(
    VoidCallback redrawPage,
    void Function(Stroke) deleteStroke,
  ) {
    isDrawing = false;
    _stopwatch.stop();

    final stroke = Pen.currentStroke;
    Pen.currentStroke = null;
    if (stroke is! LaserStroke) return null;

    final delaysSnapshot = List<Duration>.of(strokePointDelays);
    strokePointDelays = [];

    unawaited(
      fadeOutStroke(
        stroke: stroke,
        strokePointDelays: delaysSnapshot,
        redrawPage: redrawPage,
        deleteStroke: deleteStroke,
      ),
    );

    return stroke
      ..options.isComplete = true
      ..markPolygonNeedsUpdating();
  }

  /// How long the stroke stays fully visible before disappearing,
  /// from the `evoruLaserFadeDelayMs` setting (default 2 s).
  @visibleForTesting
  static Duration get fadeOutDelay => Duration(
    milliseconds: stows.evoruLaserFadeDelayMs.value.clamp(300, 5000).toInt(),
  );
  @visibleForTesting
  static Future<void> fadeOutStroke({
    required LaserStroke stroke,
    required List<Duration> strokePointDelays,
    required VoidCallback redrawPage,
    required void Function(LaserStroke) deleteStroke,
    @visibleForTesting Future<void> Function(Duration) wait = Future.delayed,
    @visibleForTesting Duration? fadeDelay,
  }) async {
    final initialDelay = fadeDelay ?? fadeOutDelay;
    await wait(initialDelay);

    for (final delay in strokePointDelays) {
      await wait(delay);

      if (stroke.length <= 1) break;

      stroke.popFirstPoint();
      try {
        redrawPage();
      } catch (_) {
        // EditorPage was disposed while fading out.
        return;
      }

      if (isDrawing) {
        // if the user starts drawing again, wait until they stop (bounded
        // so a dropped pointer-up can never spin forever).
        const waitTime = Duration(milliseconds: 100);
        int maxWaitSteps = 300; // 30 seconds max
        while (isDrawing && maxWaitSteps-- > 0) {
          await wait(waitTime);
        }
        // now wait the normal delay before continuing
        await wait(
          initialDelay > waitTime ? initialDelay - waitTime : Duration.zero,
        );
      }
    }

    try {
      deleteStroke(stroke);
      redrawPage();
    } catch (_) {
      // EditorPage was disposed while fading out.
    }
  }
}

class LaserStroke extends Stroke {
  new({
    required super.color,
    required super.pressureEnabled,
    required super.options,
    required super.pageIndex,
    required EditorPage super.page,
    required super.toolId,
  });
  @visibleForTesting
  new convertStroke(Stroke stroke)
    : super(
        color: stroke.color,
        pressureEnabled: stroke.pressureEnabled,
        options: stroke.options.copyWith(streamline: 0.7, smoothing: 0.7),
        pageIndex: stroke.pageIndex,
        page: stroke.page,
        toolId: stroke.toolId,
      ) {
    points.addAll(stroke.points);
  }

  @protected
  List<Offset> get innerPolygon => _innerPolygon ??= getStroke(
    points,
    options: options.copyWith(size: options.size * 0.4),
  );
  List<Offset>? _innerPolygon;

  /// The inner part of the stroke which is thinner and white
  /// to create a glowing effect.
  Path get innerPath =>
      _innerPath ??= Stroke.smoothPathFromPolygon(innerPolygon);
  Path? _innerPath;

  /// The outer thicker part of the stroke which is colored with [color].
  @override
  List<Offset> get highQualityPolygon => super.highQualityPolygon;

  /// The outer thicker part of the stroke which is colored with [color].
  ///
  /// Note that LODs are disabled so that the outer path matches the inner path.
  @override
  List<Offset> get lowQualityPolygon => super.highQualityPolygon;

  @override
  void shift(Offset offset) {
    _innerPolygon?.shift(offset);
    _innerPath = _innerPath?.shift(offset);
    super.shift(offset);
  }

  @override
  void markPolygonNeedsUpdating() {
    _innerPolygon = null;
    _innerPath = null;
    super.markPolygonNeedsUpdating();
  }
}
