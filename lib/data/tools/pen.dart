import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/evoru_build_config.dart';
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

  final OneEuroFilter2D? _stabilizer = kEvoruBetaBuild
      ? OneEuroFilter2D()
      : null;
  final List<Offset> _rawGesturePoints = [];

  /// Unfiltered raw points of the most recent stroke so [GestureEraser]
  /// remains 100% responsive even at 80–100% stabilization.
  List<Offset> get lastRawGesturePoints => _rawGesturePoints;

  /// Only handwriting pens (Fountain, Ballpoint, Pencil) in Beta builds
  /// support stabilization and stroke-tuning sliders; Stable builds omit
  /// Experimental tuning completely via [kEvoruBetaBuild] tree-shaking.
  bool get supportsStrokeTuning => kEvoruBetaBuild && _tunableKind != null;

  TunablePenKind? get _tunableKind {
    switch (toolId) {
      case .fountainPen:
        return TunablePenKind.fountainPen;
      case .ballpointPen:
        return TunablePenKind.ballpointPen;
      case .pencil:
        return TunablePenKind.pencil;
      default:
        return null;
    }
  }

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

  /// Resolves the effective stroke parameters for this pen taking into account
  /// whether `evoruExperimentalPenTuning` is currently enabled.
  ResolvedPenParams get effectiveParams {
    final kind = _tunableKind;
    if (!kEvoruBetaBuild || kind == null) {
      return PenStrokeTuning.nativeDefaultsFor(
        kind ?? TunablePenKind.ballpointPen,
      );
    }
    return currentTuning.resolve(
      kind,
      experimentalEnabled: stows.evoruExperimentalPenTuning.value,
    );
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

  /// Updates persisted sliders and applies them to [options] & [pressureEnabled]
  /// if experimental tuning is currently enabled.
  void updateStrokeTuning({
    double? stabilization,
    double? pressureSensitivity,
    double? taper,
  }) {
    if (!kEvoruBetaBuild || !supportsStrokeTuning) return;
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

    syncEffectiveOptions(persist: true);
  }

  void _applyNativeDefaultsPreservingSize() {
    switch (toolId) {
      case .fountainPen:
        pressureEnabled = true;
        options
          ..thinning = 0.45
          ..smoothing = 0.10
          ..streamline = 0.05
          ..simulatePressure = false
          ..start = StrokeEndOptions.start(taperEnabled: false)
          ..end = StrokeEndOptions.end(taperEnabled: false);
      case .ballpointPen:
        pressureEnabled = false;
        options
          ..thinning = 0.0
          ..smoothing = 0.10
          ..streamline = 0.05
          ..simulatePressure = false
          ..start = StrokeEndOptions.start(taperEnabled: false)
          ..end = StrokeEndOptions.end(taperEnabled: false);
      case .pencil:
        pressureEnabled = true;
        options
          ..thinning = 0.35
          ..smoothing = 0.08
          ..streamline = 0.05
          ..simulatePressure = false
          ..start = StrokeEndOptions.start(taperEnabled: true, customTaper: 1)
          ..end = StrokeEndOptions.end(taperEnabled: true, customTaper: 1);
      default:
        break;
    }
  }

  /// Synchronizes this pen's live [options] and [pressureEnabled] with either
  /// the experimental sliders (when ON in Beta) or the native defaults,
  /// always preserving the user's chosen stroke [options.size].
  void syncEffectiveOptions({bool persist = false}) {
    if (!kEvoruBetaBuild) {
      _applyNativeDefaultsPreservingSize();
      return;
    }
    if (!supportsStrokeTuning) return;
    final p = effectiveParams;
    pressureEnabled = p.pressureEnabled;
    _applyResolvedToStrokeOptions(options, p);

    if (persist) {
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
  }

  static void _applyResolvedToStrokeOptions(
    StrokeOptions target,
    ResolvedPenParams p,
  ) {
    target
      ..thinning = p.thinning
      ..smoothing = p.smoothing
      ..streamline = p.streamline
      ..simulatePressure = p.simulatePressure
      ..start = StrokeEndOptions.start(
        taperEnabled: p.taperEnabled,
        customTaper: p.customTaper,
      )
      ..end = StrokeEndOptions.end(
        taperEnabled: p.taperEnabled,
        customTaper: p.customTaper,
      );
  }

  /// Hot-refreshes all in-memory pen instances and persisted `last*PenOptions`
  /// when `evoruExperimentalPenTuning` is toggled ON or OFF in Settings.
  /// Never overwrites the saved slider stows so re-enabling restores them.
  static void refreshActivePenOptions() {
    if (!kEvoruBetaBuild) return;
    final experimental = stows.evoruExperimentalPenTuning.value;

    final fountainParams = PenStrokeTuning(
      stabilization: stows.fountainPenStabilization.value,
      pressureSensitivity: stows.fountainPenPressure.value,
      taper: stows.fountainPenTaper.value,
    ).resolve(TunablePenKind.fountainPen, experimentalEnabled: experimental);
    _applyResolvedToStrokeOptions(
      stows.lastFountainPenOptions.value,
      fountainParams,
    );
    stows.lastFountainPenOptions.notifyListeners();

    final ballpointParams = PenStrokeTuning(
      stabilization: stows.ballpointPenStabilization.value,
      pressureSensitivity: stows.ballpointPenPressure.value,
      taper: stows.ballpointPenTaper.value,
    ).resolve(TunablePenKind.ballpointPen, experimentalEnabled: experimental);
    _applyResolvedToStrokeOptions(
      stows.lastBallpointPenOptions.value,
      ballpointParams,
    );
    stows.lastBallpointPenOptions.notifyListeners();

    final pencilParams = PenStrokeTuning(
      stabilization: stows.pencilStabilization.value,
      pressureSensitivity: stows.pencilPressure.value,
      taper: stows.pencilTaper.value,
    ).resolve(TunablePenKind.pencil, experimentalEnabled: experimental);
    _applyResolvedToStrokeOptions(
      stows.lastPencilOptions.value,
      pencilParams,
    );
    stows.lastPencilOptions.notifyListeners();

    // Update live instances immediately (including pressureEnabled and stabilizer).
    _currentPen
      .._stabilizer?.reset()
      ..syncEffectiveOptions(persist: false);
    Pencil.currentPencil
      .._stabilizer?.reset()
      ..syncEffectiveOptions(persist: false);
  }

  void resetStrokeTuning() {
    if (!kEvoruBetaBuild) return;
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
    double? pressure, {
    double coordinateScale = 1.0,
  }) {
    if (kEvoruBetaBuild) {
      _stabilizer?.reset();
      if (supportsStrokeTuning) {
        syncEffectiveOptions(persist: false);
      }
    } else if (_tunableKind != null) {
      _applyNativeDefaultsPreservingSize();
    }
    _rawGesturePoints.clear();
    currentStroke = Stroke(
      color: color,
      pressureEnabled: pressureEnabled,
      // Use isComplete: true during live drag so the exact final thickness,
      // pressure thinning, and tapered tips render in real time (zero jump on pen-up).
      options: options.copyWith(isComplete: true),
      pageIndex: pageIndex,
      page: page,
      toolId: toolId,
    )..isActivelyDrawing = true
      ..drawnCoordinateScale = coordinateScale.clamp(0.10, 10.0);
    onDragUpdate(position, pressure, coordinateScale: coordinateScale);
  }

  /// Whether the last [onDragUpdate] added a new point (false when
  /// deduped at high zoom), so the editor can skip no-op redraws.
  /// A field, not a return value: ShapePen overrides onDragUpdate.
  bool lastPointAdded = true;

  void onDragUpdate(
    Offset position,
    double? pressure, {
    double coordinateScale = 1.0,
  }) {
    _rawGesturePoints.add(position);
    Offset effectivePos = position;
    if (kEvoruBetaBuild && supportsStrokeTuning) {
      final stab = effectiveParams.stabilization;
      if (stab > 0.0) {
        final tsSec = DateTime.now().microsecondsSinceEpoch / 1e6;
        final safeScale = coordinateScale.clamp(0.10, 10.0);
        final (fx, fy) = _stabilizer!.filter(
          position.dx * safeScale,
          position.dy * safeScale,
          tsSec,
          stabilization: stab,
        );
        effectivePos = Offset(fx / safeScale, fy / safeScale);
      }
    }
    // Dedupe in screen space: 0.35 screen px regardless of zoom. At
    // 100% that is 0.35 page units (below handwriting detail); at 800%
    // it is ~0.04 page units, keeping intentional fine detail while
    // dropping sub-pixel stylus jitter. Never dedupe the first points.
    final safeScale = coordinateScale.clamp(0.10, 10.0);
    lastPointAdded = currentStroke?.addPoint(
          effectivePos,
          pressure,
          safeScale > 1.0 ? 0.35 / safeScale : 0,
        ) ??
        false;
  }

  Stroke? onDragEnd() {
    final stroke = currentStroke;
    currentStroke = null;
    if (stroke == null) return null;

    stroke.isActivelyDrawing = false;
    stroke.finishedAt = DateTime.now();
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
    smoothing: 0.10,
    streamline: 0.05,
  );

  static StrokeOptions get fountainPenOptions => defaultOptions.copyWith();
  static StrokeOptions get ballpointPenOptions => defaultOptions.copyWith(
    size: 4.0,
    thinning: 0.0,
    smoothing: 0.10,
    streamline: 0.05,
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
    smoothing: 0.08,
    streamline: 0.05,
    start: StrokeEndOptions.start(taperEnabled: true, customTaper: 1),
    end: StrokeEndOptions.end(taperEnabled: true, customTaper: 1),
  );
}
