import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/home/home_layout_button.dart';
import 'package:saber/components/home/sort_button.dart';
import 'package:saber/components/navbar/responsive_navbar.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/sentry/sentry_consent.dart';
import 'package:saber/data/tools/eraser.dart';
import 'package:saber/data/tools/highlighter.dart';
import 'package:saber/data/tools/pen.dart';
import 'package:sbn/canvas_background_pattern.dart';
import 'package:sbn/tool_id.dart';
import 'package:stow/stow.dart';
import 'package:stow_codecs/stow_codecs.dart';
import 'package:stow_plain/stow_plain.dart';

/// If false, all stows are stuck at their default values.
var _isOnMainIsolate = false;

final stows = Stows();

class Stows {
  new() {
    recentColorsLength.addListener(() {
      // truncate if needed
      final targetLen = recentColorsLength.value < 0 ? 0 : recentColorsLength.value;
      var changed = false;
      while (targetLen < recentColorsPositioned.value.length) {
        // remove oldest color
        if (recentColorsChronological.value.isNotEmpty) {
          final removed = recentColorsChronological.value.removeAt(0);
          if (!recentColorsPositioned.value.remove(removed) &&
              recentColorsPositioned.value.isNotEmpty) {
            recentColorsPositioned.value.removeLast();
          }
        } else {
          recentColorsPositioned.value.removeLast();
        }
        changed = true;
      }
      if (changed) {
        recentColorsChronological.notifyListeners();
        recentColorsPositioned.notifyListeners();
      }
    });
  }

  /// Call this before [runApp] to set [_isOnMainIsolate] to true.
  static void markAsOnMainIsolate() {
    _isOnMainIsolate = true;
  }

  final log = Logger('Stows');

  final customDataDir = PlainStow<String?>(
    'customDataDir',
    null,
    volatile: !_isOnMainIsolate,
  );

  final appTheme = PlainStow(
    'appTheme',
    ThemeMode.system,
    codec: const EnumCodec(ThemeMode.values),
    volatile: !_isOnMainIsolate,
  );

  /// The type of platform to theme. Default value is [defaultTargetPlatform].
  final platform = PlainStow(
    'platform',
    defaultTargetPlatform,
    codec: const EnumCodec(TargetPlatform.values),
    volatile: !_isOnMainIsolate,
  );
  final layoutSize = PlainStow(
    'layoutSize',
    LayoutSize.auto,
    codec: LayoutSize.codec,
    volatile: !_isOnMainIsolate,
  );

  /// The accent color of the app. If 0, the system accent color will be used.
  final accentColor = PlainStow<Color?>(
    'accentColor',
    null,
    codec: const ColorCodec(),
    volatile: !_isOnMainIsolate,
  );
  final hyperlegibleFont = PlainStow(
    'hyperlegibleFont',
    false,
    volatile: !_isOnMainIsolate,
  );
  final pureDarkMode = PlainStow(
    'pureDarkMode',
    false,
    volatile: !_isOnMainIsolate,
  );
  /// Days to retain trashed items before permanent auto-deletion (0 = never).
  final trashRetentionDays = PlainStow<int>(
    'trashRetentionDays',
    30,
    volatile: !_isOnMainIsolate,
  );
  final evoruShapeAssistantEnabled = PlainStow(
    'evoruShapeAssistantEnabled',
    true,
    volatile: !_isOnMainIsolate,
  );
  /// Automatically converts well-formed lines/shapes on pen lift (toolbar toggle, OFF by default).
  final evoruAutoShapeOnLift = PlainStow(
    'evoruAutoShapeOnLift',
    false,
    volatile: !_isOnMainIsolate,
  );
  /// Last onboarding tutorial version seen (110 = v1.1.0, 0 = never).
  final evoruOnboardingVersionSeen = PlainStow(
    'evoruOnboardingVersionSeen',
    0,
    volatile: !_isOnMainIsolate,
  );
  final evoruMicroGesturesEnabled = PlainStow(
    'evoruMicroGesturesEnabled',
    true,
    volatile: !_isOnMainIsolate,
  );
  /// Enables Lenovo Tab Pen Plus Bluetooth key interception (keyCodes 600–604).
  final evoruLenovoStylusButtonEnabled = PlainStow(
    'evoruLenovoStylusButtonEnabled',
    true,
    volatile: !_isOnMainIsolate,
  );
  /// Enables 1-finger tap + drag gesture for instant temporary Lasso.
  final evoruFingerTapDragLassoEnabled = PlainStow(
    'evoruFingerTapDragLassoEnabled',
    true,
    volatile: !_isOnMainIsolate,
  );
  /// Uses square line caps and miter joins for newly drawn lines and shapes.
  /// Mirror/sync side handles of arrows ('<' tips) and parabolas.
  /// OFF by default: each handle moves independently.
  final evoruMirrorShapeHandles = PlainStow(
    'evoruMirrorShapeHandles',
    false,
    volatile: !_isOnMainIsolate,
  );
  /// Replace a connected '<' head with the standard symmetric arrow
  /// mold (22% of the shaft, ±32°). OFF by default: connecting shaft
  /// and '<' keeps the head's real size and angle.
  final evoruCanonicalArrowMold = PlainStow(
    'evoruCanonicalArrowMold',
    false,
    volatile: !_isOnMainIsolate,
  );
  final evoruSquareLineCaps = PlainStow(
    'evoruSquareLineCaps',
    false,
    volatile: !_isOnMainIsolate,
  );
  /// How long a laser stroke stays before it starts disappearing (ms).
  final evoruLaserFadeDelayMs = PlainStow(
    'evoruLaserFadeDelayMs',
    2000,
    volatile: !_isOnMainIsolate,
  );
  /// Whiteboard mode: `'infinite'` (default) or `'a4'`.
  final evoruWhiteboardMode = PlainStow(
    'evoruWhiteboardMode',
    'infinite',
    volatile: !_isOnMainIsolate,
  );
  /// Select tool mode: `false` (default) = free lasso,
  /// `true` = rectangular selection. Chosen from the long-press
  /// menu on the toolbar's Select button (A4 + infinite whiteboard);
  /// read by the Select tool to decide how a drag selects.
  final evoruSelectRectangleMode = PlainStow(
    'evoruSelectRectangleMode',
    false,
    volatile: !_isOnMainIsolate,
  );
  /// Keeps new ink strokes visually constant on screen regardless of zoom in Infinite Whiteboard.
  final evoruWhiteboardScreenConstantInk = PlainStow(
    'evoruWhiteboardScreenConstantInk',
    true,
    volatile: !_isOnMainIsolate,
  );
  /// Automatically opens the full color bar when activating RecolorPen.
  final evoruRecolorPenAutoOpenColorBar = PlainStow(
    'evoruRecolorPenAutoOpenColorBar',
    true,
    volatile: !_isOnMainIsolate,
  );
  /// 0 = Sensible (0.40), 1 = Normal (0.58), 2 = Estricto (0.78)
  final evoruScribbleSensitivity = PlainStow(
    'evoruScribbleSensitivity',
    1,
    volatile: !_isOnMainIsolate,
  );
  final stylusOnlyOnOpen = PlainStow(
    'stylusOnlyOnOpen',
    true,
    volatile: !_isOnMainIsolate,
  );
  final rememberLastPage = PlainStow(
    'rememberLastPage',
    true,
    volatile: !_isOnMainIsolate,
  );
  final openLastNoteOnStartup = PlainStow(
    'openLastNoteOnStartup',
    false,
    volatile: !_isOnMainIsolate,
  );
  final showTopSyncButton = PlainStow(
    'evoruShowTopSyncButton',
    true,
    volatile: !_isOnMainIsolate,
  );
  /// Keep the lock/unlock badge visible on locked images regardless of active tool.
  final alwaysShowImageLock = PlainStow(
    'evoruAlwaysShowImageLock',
    false,
    volatile: !_isOnMainIsolate,
  );
  /// Experimental pen tuning (One Euro stabilization, pressure sensitivity, tapered tips) - OFF by default.
  final evoruExperimentalPenTuning = PlainStow(
    'evoruExperimentalPenTuning',
    false,
    volatile: !_isOnMainIsolate,
  );
  /// Opt-in to receive pre-release / beta builds from GitHub Releases.
  /// Defaults to `false` (OFF) in both Beta and Stable builds.
  final evoruReceiveBetaUpdates = PlainStow(
    'evoruReceiveBetaUpdates',
    false,
    volatile: !_isOnMainIsolate,
  );
  /// Enables periodic background notifications and silent startup popup for updates.
  final evoruAutoUpdateNotifications = PlainStow(
    'evoruAutoUpdateNotifications',
    true,
    volatile: !_isOnMainIsolate,
  );
  /// Epoch ms of the last successful silent update check (6-hour throttle).
  final evoruLastUpdateCheckMs = PlainStow(
    'evoruLastUpdateCheckMs',
    0,
    volatile: !_isOnMainIsolate,
  );
  /// Release tag dismissed via "Later" on startup so it doesn't nag every launch.
  final evoruLastDismissedUpdateTag = PlainStow(
    'evoruLastDismissedUpdateTag',
    '',
    volatile: !_isOnMainIsolate,
  );

  // Per-pen stroke tuning (0.0 - 1.0) for Fountain, Ballpoint, and Pencil
  final fountainPenStabilization = PlainStow<double>(
    'evoruFountainStabilization',
    0.25,
    volatile: !_isOnMainIsolate,
  );
  final fountainPenPressure = PlainStow<double>(
    'evoruFountainPressure',
    0.60,
    volatile: !_isOnMainIsolate,
  );
  final fountainPenTaper = PlainStow<double>(
    'evoruFountainTaper',
    0.25,
    volatile: !_isOnMainIsolate,
  );
  final ballpointPenStabilization = PlainStow<double>(
    'evoruBallpointStabilization',
    0.25,
    volatile: !_isOnMainIsolate,
  );
  final ballpointPenPressure = PlainStow<double>(
    'evoruBallpointPressure',
    0.0,
    volatile: !_isOnMainIsolate,
  );
  final ballpointPenTaper = PlainStow<double>(
    'evoruBallpointTaper',
    0.0,
    volatile: !_isOnMainIsolate,
  );
  final pencilStabilization = PlainStow<double>(
    'evoruPencilStabilization',
    0.15,
    volatile: !_isOnMainIsolate,
  );
  final pencilPressure = PlainStow<double>(
    'evoruPencilPressure',
    0.45,
    volatile: !_isOnMainIsolate,
  );
  final pencilTaper = PlainStow<double>(
    'evoruPencilTaper',
    0.15,
    volatile: !_isOnMainIsolate,
  );
  final lastOpenedNotePath = PlainStow(
    'lastOpenedNotePath',
    '',
    volatile: !_isOnMainIsolate,
  );
  final autoOpenInProgress = PlainStow(
    'autoOpenInProgress',
    false,
    volatile: !_isOnMainIsolate,
  );
  final toolbarShowPencil = PlainStow(
    'toolbarShowPencil',
    true,
    volatile: !_isOnMainIsolate,
  );
  final toolbarShowLaser = PlainStow(
    'toolbarShowLaser',
    true,
    volatile: !_isOnMainIsolate,
  );
  final toolbarShowPhoto = PlainStow(
    'toolbarShowPhoto',
    true,
    volatile: !_isOnMainIsolate,
  );
  final toolbarShowText = PlainStow(
    'toolbarShowText',
    true,
    volatile: !_isOnMainIsolate,
  );
  final toolbarShowFullscreen = PlainStow(
    'toolbarShowFullscreen',
    true,
    volatile: !_isOnMainIsolate,
  );

  final editorToolbarAlignment = PlainStow(
    'editorToolbarAlignment',
    AxisDirection.up,
    codec: const EnumCodec(AxisDirection.values),
    volatile: !_isOnMainIsolate,
  );
  final editorToolbarShowInFullscreen = PlainStow(
    'editorToolbarShowInFullscreen',
    true,
    volatile: !_isOnMainIsolate,
  );
  final editorFingerDrawing = PlainStow(
    'editorFingerDrawing',
    false,
    volatile: !_isOnMainIsolate,
  );
  final editorAutoInvert = PlainStow(
    'editorAutoInvert',
    true,
    volatile: !_isOnMainIsolate,
  );
  final preferGreyscale = PlainStow(
    'preferGreyscale',
    false,
    volatile: !_isOnMainIsolate,
  );
  final editorPromptRename = PlainStow(
    'editorPromptRename',
    isDesktop,
    volatile: !_isOnMainIsolate,
  );
  final autosaveDelay = PlainStow(
    'autosaveDelay',
    10000,
    volatile: !_isOnMainIsolate,
  );
  final shapeRecognitionDelay = PlainStow(
    'shapeRecognitionDelay',
    500,
    volatile: !_isOnMainIsolate,
  );
  final autoStraightenLines = PlainStow(
    'autoStraightenLines',
    false,
    volatile: !_isOnMainIsolate,
  );

  final printPageIndicators = PlainStow(
    'printPageIndicators',
    false,
    volatile: !_isOnMainIsolate,
  );

  final maxImageSize = PlainStow<double>(
    'maxImageSize',
    2000,
    volatile: !_isOnMainIsolate,
  );
  /// One-time migration flag so devices where pre-beta.34 defaulted
  /// `maxImageSize` to 800 (auto-snapped & persisted to 1000 by Settings)
  /// are upgraded once to 2000 for crisp JPG rendering.
  final maxImageSizeMigratedV2 = PlainStow<bool>(
    'maxImageSizeMigratedV2',
    false,
    volatile: !_isOnMainIsolate,
  );

  final autoClearWhiteboardOnExit = PlainStow(
    'autoClearWhiteboardOnExit',
    false,
    volatile: !_isOnMainIsolate,
  );

  final disableEraserAfterUse = PlainStow(
    'disableEraserAfterUse',
    false,
    volatile: !_isOnMainIsolate,
  );
  final hideFingerDrawingToggle = PlainStow(
    'hideFingerDrawingToggle',
    false,
    volatile: !_isOnMainIsolate,
  );

  /// People don't know to turn off finger drawing when using a stylus,
  /// so we can do it automatically.
  final autoDisableFingerDrawingWhenStylusDetected = PlainStow(
    'autoDisableFingerDrawingWhenStylusDetected',
    true,
    volatile: !_isOnMainIsolate,
  );

  final recentColorsChronological = PlainStow(
    'recentColorsChronological',
    <String>[],
    volatile: !_isOnMainIsolate,
  );
  final recentColorsPositioned = PlainStow(
    'recentColorsPositioned',
    <String>[],
    volatile: !_isOnMainIsolate,
  );
  final pinnedColors = PlainStow(
    'pinnedColors',
    <String>[],
    volatile: !_isOnMainIsolate,
  );
  final recentColorsDontSavePresets = PlainStow(
    'dontSavePresetColors',
    false,
    volatile: !_isOnMainIsolate,
  );
  final recentColorsLength = PlainStow(
    'recentColorsLength',
    5,
    volatile: !_isOnMainIsolate,
  );

  final lastTool = PlainStow(
    'lastTool',
    ToolId.fountainPen,
    codec: ToolId.codec,
    volatile: !_isOnMainIsolate,
  );
  final eraserMode = PlainStow(
    'eraserMode',
    EraserMode.stroke,
    codec: const EnumCodec(EraserMode.values),
    volatile: !_isOnMainIsolate,
  );
  final lastEraserSize = PlainStow(
    'lastEraserSize',
    12.0,
    volatile: !_isOnMainIsolate,
  );
  final driveBackupWifiOnly = PlainStow(
    'driveBackupWifiOnly',
    true,
    volatile: !_isOnMainIsolate,
  );
  final driveTrashOnLocalDelete = PlainStow(
    'driveTrashOnLocalDelete',
    true,
    volatile: !_isOnMainIsolate,
  );
  final driveBackupLastSuccessIso = PlainStow(
    'driveBackupLastSuccessIso',
    '',
    volatile: !_isOnMainIsolate,
  );
  final driveBackupLastStartupCheckMs = PlainStow(
    'driveBackupLastStartupCheckMs',
    0,
    volatile: !_isOnMainIsolate,
  );
  final driveBackupUserEmail = PlainStow(
    'driveBackupUserEmail',
    '',
    volatile: !_isOnMainIsolate,
  );
  final driveBackupUserName = PlainStow(
    'driveBackupUserName',
    '',
    volatile: !_isOnMainIsolate,
  );
  final driveBackupUserPhotoUrl = PlainStow(
    'driveBackupUserPhotoUrl',
    '',
    volatile: !_isOnMainIsolate,
  );
  static StrokeOptions _strokeOptionsFromJson(Object json) {
    final opts = StrokeOptions.fromJson(json as Map<String, dynamic>);
    // Auto-upgrade legacy blurry defaults (streamline 0.5 / smoothing 0.0)
    // to crisper handwriting settings while preserving any manual tweaks.
    if (opts.streamline == 0.5 && opts.smoothing == 0.0) {
      opts.streamline = 0.18;
      opts.smoothing = 0.15;
    }
    return opts;
  }
  final lastFountainPenOptions = PlainStow.json(
        'lastFountainPenProperties',
        Pen.fountainPenOptions,
        fromJson: _strokeOptionsFromJson,
        volatile: !_isOnMainIsolate,
      ),
      lastBallpointPenOptions = PlainStow.json(
        'lastBallpointPenProperties',
        Pen.ballpointPenOptions,
        fromJson: _strokeOptionsFromJson,
        volatile: !_isOnMainIsolate,
      ),
      lastHighlighterOptions = PlainStow.json(
        'lastHighlighterProperties',
        Pen.highlighterOptions,
        fromJson: _strokeOptionsFromJson,
        volatile: !_isOnMainIsolate,
      ),
      lastPencilOptions = PlainStow.json(
        'lastPencilProperties',
        Pen.pencilOptions,
        fromJson: _strokeOptionsFromJson,
        volatile: !_isOnMainIsolate,
      ),
      lastShapePenOptions = PlainStow.json(
        'lastShapePenProperties',
        Pen.shapePenOptions,
        fromJson: _strokeOptionsFromJson,
        volatile: !_isOnMainIsolate,
      );
  final lastFountainPenColor = PlainStow(
        'lastFountainPenColor',
        Colors.black.toARGB32(),
        volatile: !_isOnMainIsolate,
      ),
      lastBallpointPenColor = PlainStow(
        'lastBallpointPenColor',
        Colors.black.toARGB32(),
        volatile: !_isOnMainIsolate,
      ),
      lastHighlighterColor = PlainStow(
        'lastHighlighterColor',
        Colors.yellow.withAlpha(Highlighter.alpha).toARGB32(),
        volatile: !_isOnMainIsolate,
      ),
      lastPencilColor = PlainStow(
        'lastPencilColor',
        Colors.black.toARGB32(),
        volatile: !_isOnMainIsolate,
      ),
      lastShapePenColor = PlainStow(
        'lastShapePenColor',
        Colors.black.toARGB32(),
        volatile: !_isOnMainIsolate,
      );
  final lastBackgroundPattern = PlainStow(
    'lastBackgroundPattern',
    CanvasBackgroundPattern.none,
    codec: const EnumCodec(CanvasBackgroundPattern.values),
    volatile: !_isOnMainIsolate,
  );
  static const defaultLineHeight = 40;
  static const defaultLineThickness = 3;
  final lastLineHeight = PlainStow(
    'lastLineHeight',
    defaultLineHeight,
    volatile: !_isOnMainIsolate,
  );
  final lastLineThickness = PlainStow(
    'lastLineThickness',
    defaultLineThickness,
    volatile: !_isOnMainIsolate,
  );
  /// Default paper color for new notebooks (0 = standard white/theme default).
  final defaultPaperColor = PlainStow<int>(
    'defaultPaperColor',
    0,
    volatile: !_isOnMainIsolate,
  );
  /// Opacity of background pattern lines/dots (0.14 soft, 0.22 normal, 0.38 bold).
  final paperPatternOpacity = PlainStow<double>(
    'paperPatternOpacity',
    0.22,
    volatile: !_isOnMainIsolate,
  );
  final lastZoomLock = PlainStow(
        'lastZoomLock',
        false,
        volatile: !_isOnMainIsolate,
      ),
      lastSingleFingerPanLock = PlainStow(
        'lastSingleFingerPanLock',
        false,
        volatile: !_isOnMainIsolate,
      ),
      lastAxisAlignedPanLock = PlainStow(
        'lastAxisAlignedPanLock',
        false,
        volatile: !_isOnMainIsolate,
      );

  final homeLayout = PlainStow(
    'homeLayout',
    HomeLayout.masonryGrid,
    codec: HomeLayout.codec,
    volatile: !_isOnMainIsolate,
  );
  final browseSortMetric = PlainStow(
    'browseSortMetric',
    SortMetric.nameAToZ,
    codec: SortMetric.codec,
    volatile: !_isOnMainIsolate,
  );
  final recentFiles = PlainStow(
    'recentFiles',
    <String>[],
    volatile: !_isOnMainIsolate,
  );

  /// File paths that have been deleted locally
  final fileSyncAlreadyDeleted = PlainStow(
    'fileSyncAlreadyDeleted',
    <String>{},
    volatile: !_isOnMainIsolate,
  );

  /// File paths that are known to be corrupted on Nextcloud
  final fileSyncCorruptFiles = PlainStow(
    'fileSyncCorruptFiles',
    <String>{},
    volatile: !_isOnMainIsolate,
  );

  /// Set when we want to resync everything.
  /// Files on the server older than this date will be
  /// reuploaded with the local version.
  /// By default, we resync everything uploaded before v0.18.4, since uploads before then resulted in 0B files.
  final fileSyncResyncEverythingDate = PlainStow(
    'fileSyncResyncEverythingDate',
    DateTime.parse('2023-12-10T10:06:31.000Z'),
    codec: const DateTimeCodec(),
    volatile: !_isOnMainIsolate,
  );

  final shouldCheckForUpdates = PlainStow(
    'shouldCheckForUpdates',
    FlavorConfig.shouldCheckForUpdatesByDefault && !Platform.isLinux,
    volatile: !_isOnMainIsolate,
  );
  final shouldAlwaysAlertForUpdates = PlainStow(
    'shouldAlwaysAlertForUpdates',
    kDebugMode ? true : false,
    volatile: !_isOnMainIsolate,
  );

  final locale = PlainStow('locale', '', volatile: !_isOnMainIsolate);

  final sentryConsent = PlainStow(
    'sentryConsent',
    SentryConsent.unknown,
    codec: SentryConsent.codec,
    volatile: !_isOnMainIsolate,
  );

  @pragma('vm:platform-const')
  static final isDesktop =
      Platform.isLinux || Platform.isWindows || Platform.isMacOS;
}

/// An [Stow] that transforms the value of another [Stow].
class TransformedStow<T_in, T_out> extends Stow<dynamic, T_out, dynamic> {
  final Stow<dynamic, T_in, dynamic> parent;
  final T_out Function(T_in) transform;
  final T_in Function(T_out) reverseTransform;

  @override
  T_out get value => transform(parent.value);

  @override
  set value(T_out value) => parent.value = reverseTransform(value);

  new(this.parent, this.transform, this.reverseTransform)
    : super(parent.key, transform(parent.defaultValue), volatile: true) {
    parent.addListener(notifyListeners);
  }

  @override
  Future<dynamic> protectedRead() async => null;

  @override
  Future<void> protectedWrite(dynamic value) async {}

  @override
  String toString() {
    return 'TransformedPref<$T_in, $T_out>(from ${parent.key}, $value)';
  }

  @override
  void dispose() {
    parent.removeListener(notifyListeners);
    super.dispose();
  }
}
