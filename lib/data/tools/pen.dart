import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/_tool.dart';
import 'package:saber/data/tools/highlighter.dart';
import 'package:saber/data/tools/one_euro_filter.dart';
import 'package:saber/data/tools/pencil.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:sbn/tool_id.dart';

class Pen extends Tool {
  @protected
  @visibleForTesting
  new({
    required this.name,
    required this.sizeMin,
    required this.sizeMax,
    required this.sizeStep,
    required this.icon,
    required this.options,
    required this.pressureEnabled,
    required this.color,
    required this.toolId,
  });

  new fountainPen()
    : name = t.editor.pens.fountainPen,
      sizeMin = 1,
      sizeMax = 25,
      sizeStep = 1,
      icon = fountainPenIcon,
      options = stows.lastFountainPenOptions.value,
      pressureEnabled = true,
      color = Color(stows.lastFountainPenColor.value),
      toolId = .fountainPen;

  new ballpointPen()
    : name = t.editor.pens.ballpointPen,
      sizeMin = 1,
      sizeMax = 25,
      sizeStep = 1,
      icon = ballpointPenIcon,
      options = stows.lastBallpointPenOptions.value,
      pressureEnabled = false,
      color = Color(stows.lastBallpointPenColor.value),
      toolId = .ballpointPen;

  final String name;
  final double sizeMin, sizeMax, sizeStep;
  late final int sizeStepsBetweenMinAndMax = ((sizeMax - sizeMin) / sizeStep)
      .round();
  final Object icon;

  @override
  final ToolId toolId;

  static const fountainPenIcon = FontAwesomeIcons.penFancy;
  static const ballpointPenIcon = FontAwesomeIcons.pen;

  static Stroke? currentStroke;
  Color color;
  bool pressureEnabled;
  StrokeOptions options;

  final OneEuroFilter2D _stabilizer = OneEuroFilter2D();
  final List<Offset> _rawGesturePoints = [];

  /// Unfiltered raw points of the most recent stroke so [GestureEraser]
  /// remains 100% responsive even at 80–100% stabilization.
  List<Offset> get lastRawGesturePoints => _rawGesturePoints;

  /// Only handwriting pens (Fountain, Ballpoint, Pencil) support stabilization
  /// and stroke-tuning sliders; ShapePen, Highlighter, Select, Eraser, Laser do not.
  bool get supportsStrokeTuning =>
      toolId == .fountainPen || toolId == .ballpointPen || toolId == .pencil;

  PenStrokeTuning get currentTuning {
    switch (toolId) {
      case .fountainPen:
        return PenStrokeTuning(
          stabilization: stows.fountainPenStabilization.value,
          pressureSensitivity: stows.fountainPenPressure.value,
          taper: stows.fountainPenTaper.value,
        );
      case .ballpointPen:
        return PenStrokeTuning(
          stabilization: stows.ballpointPenStabilization.value,
          pressureSensitivity: stows.ballpointPenPressure.value,
          taper: stows.ballpointPenTaper.value,
        );
      case .pencil:
        return PenStrokeTuning(
          stabilization: stows.pencilStabilization.value,
          pressureSensitivity: stows.pencilPressure.value,
          taper: stows.pencilTaper.value,
        );
      default:
        return PenStrokeTuning.ballpointDefaults;
    }
  }

  PenStrokeTuning get defaultTuning {
    switch (toolId) {
      case .fountainPen:
        return PenStrokeTuning.fountainDefaults;
      case .pencil:
        return PenStrokeTuning.pencilDefaults;
      case .ballpointPen:
      default:
        return PenStrokeTuning.ballpointDefaults;
    }
  }

  /// Updates persisted sliders and applies them to [options] & [pressureEnabled].
  void updateStrokeTuning({
    double? stabilization,
    double? pressureSensitivity,
    double? taper,
  }) {
    if (!supportsStrokeTuning) return;
    final prev = currentTuning;
    final next = PenStrokeTuning(
      stabilization: (stabilization ?? prev.stabilization).clamp(0.0, 1.0),
      pressureSensitivity:
          (pressureSensitivity ?? prev.pressureSensitivity).clamp(0.0, 1.0),
      taper: (taper ?? prev.taper).clamp(0.0, 1.0),
    );

    switch (toolId) {
      case .fountainPen:
        stows.fountainPenStabilization.value = next.stabilization;
        stows.fountainPenPressure.value = next.pressureSensitivity;
        stows.fountainPenTaper.value = next.taper;
      case .ballpointPen:
        stows.ballpointPenStabilization.value = next.stabilization;
        stows.ballpointPenPressure.value = next.pressureSensitivity;
        stows.ballpointPenTaper.value = next.taper;
      case .pencil:
        stows.pencilStabilization.value = next.stabilization;
        stows.pencilPressure.value = next.pressureSensitivity;
        stows.pencilTaper.value = next.taper;
      default:
        break;
    }

    applyTuningToOptions(next);
  }

  /// Applies [tuning] onto this pen's live [StrokeOptions] and persists options stow.
  void applyTuningToOptions([PenStrokeTuning? tuning]) {
    if (!supportsStrokeTuning) return;
    final tVal = tuning ?? currentTuning;
    pressureEnabled = tVal.pressureEnabled;
    options
      ..thinning = tVal.thinning
      ..smoothing = tVal.smoothing
      ..streamline = tVal.streamline
      ..simulatePressure = tVal.pressureEnabled
      ..start = StrokeEndOptions.start(
        taperEnabled: tVal.taperEnabled,
        customTaper: tVal.customTaper,
      )
      ..end = StrokeEndOptions.end(
        taperEnabled: tVal.taperEnabled,
        customTaper: tVal.customTaper,
      );

    switch (toolId) {
      case .fountainPen:
        stows.lastFountainPenOptions.notifyListeners();
      case .ballpointPen:
        stows.lastBallpointPenOptions.notifyListeners();
      case .pencil:
        stows.lastPencilOptions.notifyListeners();
      default:
        break;
    }
  }

  void resetStrokeTuning() {
    final d = defaultTuning;
    updateStrokeTuning(
      stabilization: d.stabilization,
      pressureSensitivity: d.pressureSensitivity,
      taper: d.taper,
    );
  }

  static var _currentPen = Pen.fountainPen();
  static Pen get currentPen => _currentPen;
  static set currentPen(Pen currentPen) {
    assert(
      currentPen is! Highlighter,
      'Use Highlighter.currentHighlighter instead',
    );
    assert(currentPen is! Pencil, 'Use Pencil.currentPencil instead');
    _currentPen = currentPen;
  }

  void onDragStart(
    Offset position,
    EditorPage page,
    int pageIndex,
    double? pressure,
  ) {
    _stabilizer.reset();
    _rawGesturePoints.clear();
    if (supportsStrokeTuning && stows.evoruExperimentalPenTuning.value) {
      applyTuningToOptions();
    }
    currentStroke = Stroke(
      color: color,
      pressureEnabled: pressureEnabled,
      // Use isComplete: true during live drag so the exact final thickness,
      // pressure thinning, and tapered tips render in real time (zero jump on pen-up).
      options: options.copyWith(isComplete: true),
      pageIndex: pageIndex,
      page: page,
      toolId: toolId,
    )..isActivelyDrawing = true;
    onDragUpdate(position, pressure);
  }

  void onDragUpdate(Offset position, double? pressure) {
    _rawGesturePoints.add(position);
    Offset effectivePos = position;
    if (supportsStrokeTuning && stows.evoruExperimentalPenTuning.value) {
      final stab = currentTuning.stabilization;
      if (stab > 0.0) {
        final tsSec = DateTime.now().microsecondsSinceEpoch / 1e6;
        final (fx, fy) = _stabilizer.filter(
          position.dx,
          position.dy,
          tsSec,
          stabilization: stab,
        );
        effectivePos = Offset(fx, fy);
      }
    }
    currentStroke?.addPoint(effectivePos, pressure);
  }

  Stroke? onDragEnd() {
    final stroke = currentStroke;
    currentStroke = null;
    if (stroke == null) return null;

    stroke.isActivelyDrawing = false;
    if (!stroke.options.isComplete) {
      stroke
        ..options.isComplete = true
        ..markPolygonNeedsUpdating();
    }
    return stroke;
  }

  /// The default stroke options.
  ///
  /// Note that these are different to the default options in [StrokeOptions]
  /// e.g. [StrokeOptions.defaultSize] for historical reasons
  /// (i.e. [StrokeOptions.toJson] does not include default values.)
  static final defaultOptions = StrokeOptions(
    size: 4.5,
    thinning: 0.45,
    smoothing: 0.15,
    streamline: 0.18,
  );

  static StrokeOptions get fountainPenOptions => defaultOptions.copyWith();
  static StrokeOptions get ballpointPenOptions => defaultOptions.copyWith(
    size: 4.0,
    thinning: 0.0,
    smoothing: 0.15,
    streamline: 0.15,
  );
  static StrokeOptions get shapePenOptions =>
      defaultOptions.copyWith(smoothing: 0, streamline: 0);
  static StrokeOptions get highlighterOptions => defaultOptions.copyWith(
    size: 40,
    thinning: 0.0,
    smoothing: 0.10,
    streamline: 0.25,
  );
  static StrokeOptions get pencilOptions => defaultOptions.copyWith(
    size: 4.5,
    thinning: 0.35,
    smoothing: 0.10,
    streamline: 0.10,
    start: StrokeEndOptions.start(taperEnabled: true, customTaper: 1),
    end: StrokeEndOptions.end(taperEnabled: true, customTaper: 1),
  );
}
