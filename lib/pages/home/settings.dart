import 'dart:io';

import 'package:collapsible/collapsible.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/navbar/responsive_navbar.dart';
import 'package:saber/components/settings/app_info.dart';
import 'package:saber/components/settings/evoru_update_tile.dart';
import 'package:saber/components/settings/google_drive_backup_card.dart';
import 'package:saber/components/settings/settings_button.dart';
import 'package:saber/components/settings/settings_color.dart';
import 'package:saber/components/settings/settings_directory_selector.dart';
import 'package:saber/components/settings/settings_dropdown.dart';
import 'package:saber/components/settings/settings_selection.dart';
import 'package:saber/components/settings/settings_subtitle.dart';
import 'package:saber/components/settings/settings_switch.dart';
import 'package:saber/components/theming/adaptive_alert_dialog.dart';
import 'package:saber/components/theming/adaptive_toggle_buttons.dart';
import 'package:saber/components/theming/saber_theme.dart';
import 'package:saber/components/theming/uni_icon.dart';
import 'package:saber/data/evoru_build_config.dart';
import 'package:saber/data/evoru_updater.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/is_this_a_test.dart';
import 'package:saber/data/locales.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/pen.dart';
import 'package:saber/i18n/evoru_extra_strings.dart';
import 'package:saber/i18n/extensions/canvas_background_pattern_localized.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:saber/pages/home/evoru_tutorial.dart';
import 'package:sbn/canvas_background_pattern.dart';
import 'package:stow/stow.dart';

class const SettingsPage({super.key}) extends StatefulWidget {
  @override
  State<SettingsPage> createState() => _SettingsPageState();

  static Future<bool?> showResetDialog({
    required BuildContext context,
    required Stow pref,
    required String prefTitle,
  }) async {
    if (pref.value == pref.defaultValue) return null;
    return await showDialog(
      context: context,
      builder: (context) => AdaptiveAlertDialog(
        title: Text(t.settings.reset.title),
        content: Text(prefTitle),
        actions: [
          CupertinoDialogAction(
            onPressed: () {
              Navigator.of(context).pop(false);
            },
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              pref.value = pref.defaultValue;
              Navigator.of(context).pop(true);
            },
            child: Text(t.settings.reset.button),
          ),
        ],
      ),
    );
  }
}

abstract class _SettingsStows {
  static final appTheme = TransformedStow(
    stows.appTheme,
    (ThemeMode value) => value.index,
    (int value) => ThemeMode.values[value],
  );

  static final platform = TransformedStow(
    stows.platform,
    (TargetPlatform value) => value.index,
    (int value) => TargetPlatform.values[value],
  );

  static final layoutSize = TransformedStow(
    stows.layoutSize,
    (LayoutSize value) => value.index,
    (int value) => LayoutSize.values[value],
  );

  static final editorToolbarAlignment = TransformedStow(
    stows.editorToolbarAlignment,
    (AxisDirection value) => value.index,
    (int value) => AxisDirection.values[value],
  );

  static final defaultBackgroundPattern = TransformedStow(
    stows.lastBackgroundPattern,
    (CanvasBackgroundPattern value) => value.name,
    (String value) => CanvasBackgroundPattern.fromName(value),
  );
}

class _SettingsPageState extends State<SettingsPage> {
  late TargetPlatform platform;

  @override
  void initState() {
    stows.locale.addListener(onChanged);
    super.initState();
  }

  void onChanged() {
    setState(() {});
  }

  // In tests, pretend the current platform is the defaultTargetPlatform
  bool get usesCupertinoByDefault =>
      switch (isThisATest ? platform : defaultTargetPlatform) {
        .iOS => true,
        .macOS => true,
        _ => false,
      };
  bool get usesYaruByDefault =>
      switch (isThisATest ? platform : defaultTargetPlatform) {
        .linux => true,
        _ => false,
      };
  bool get usesMaterialByDefault =>
      !usesCupertinoByDefault && !usesYaruByDefault;

  static const cupertinoDirectionIcons = [
    CupertinoIcons.arrow_up_to_line,
    CupertinoIcons.arrow_right_to_line,
    CupertinoIcons.arrow_down_to_line,
    CupertinoIcons.arrow_left_to_line,
  ];
  static const materialDirectionIcons = [
    Icons.north,
    Icons.east,
    Icons.south,
    Icons.west,
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    platform = Theme.of(context).platform;
    final cupertino = platform.isCupertino;

    final materialIcon = switch (defaultTargetPlatform) {
      .windows => FontAwesomeIcons.windows,
      _ => Icons.android,
    };

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const .only(bottom: 8),
            sliver: SliverAppBar(
              collapsedHeight: kToolbarHeight,
              expandedHeight: platform.isMaterialNative ? 200 : null,
              pinned: true,
              backgroundColor: colorScheme.surface,
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: colorScheme.surface == Colors.black
                  ? 0
                  : 1,
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  t.home.titles.settings,
                  style: TextStyle(color: colorScheme.onSurface),
                ),
                centerTitle: false,
                titlePadding: const EdgeInsetsDirectional.only(
                  start: 16,
                  bottom: 16,
                ),
              ),
            ),
          ),
          SliverSafeArea(
            sliver: SliverList.list(
              children: [
                const GoogleDriveBackupCard(),
                SettingsButton(
                  title: t.evoru.tutorial.viewTutorial,
                  icon: Icons.help_outline_rounded,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) => const EvoruTutorialPage(),
                        fullscreenDialog: true,
                      ),
                    );
                  },
                ),
                SettingsSubtitle(subtitle: t.settings.prefCategories.general),
                SettingsDropdown(
                  title: t.settings.prefLabels.locale,
                  icon: cupertino ? CupertinoIcons.globe : Icons.language,
                  pref: stows.locale,
                  options: [
                    ToggleButtonsOption('', Text(t.settings.systemLanguage)),
                    ...AppLocaleUtils.supportedLocales.map((locale) {
                      final localeCode = locale.toLanguageTag();
                      final localeName = localeNames[localeCode];
                      assert(
                        localeName != null,
                        'Missing locale name for $localeCode',
                      );
                      return ToggleButtonsOption(
                        localeCode,
                        Text(localeName ?? localeCode),
                      );
                    }),
                  ],
                ),
                SettingsSelection(
                  title: t.settings.prefLabels.appTheme,
                  iconBuilder: (i) {
                    if (i == ThemeMode.system.index)
                      return Icons.brightness_auto;
                    if (i == ThemeMode.light.index) return Icons.light_mode;
                    if (i == ThemeMode.dark.index) return Icons.dark_mode;
                    return null;
                  },
                  pref: _SettingsStows.appTheme,
                  optionsWidth: 60,
                  options: [
                    ToggleButtonsOption(
                      ThemeMode.system.index,
                      Icon(
                        Icons.brightness_auto,
                        semanticLabel: t.settings.themeModes.system,
                      ),
                    ),
                    ToggleButtonsOption(
                      ThemeMode.light.index,
                      Icon(
                        Icons.light_mode,
                        semanticLabel: t.settings.themeModes.light,
                      ),
                    ),
                    ToggleButtonsOption(
                      ThemeMode.dark.index,
                      Icon(
                        Icons.dark_mode,
                        semanticLabel: t.settings.themeModes.dark,
                      ),
                    ),
                  ],
                ),
                SettingsSelection(
                  title: t.settings.prefLabels.platform,
                  iconBuilder: (i) => switch (stows.platform.value) {
                    .iOS || .macOS => Icons.apple,
                    .linux => FontAwesomeIcons.ubuntu,
                    _ => materialIcon,
                  },
                  pref: _SettingsStows.platform,
                  optionsWidth: 60,
                  options: [
                    ToggleButtonsOption(() {
                      if (usesMaterialByDefault)
                        return defaultTargetPlatform.index;
                      return TargetPlatform.android.index;
                    }(), UniIcon(materialIcon, semanticLabel: 'Material')),
                    ToggleButtonsOption(() {
                      // Hack to allow screenshot golden tests
                      if (kDebugMode && stows.platform.value.isCupertino)
                        return stows.platform.value.index;
                      if (usesCupertinoByDefault)
                        return defaultTargetPlatform.index;
                      return TargetPlatform.iOS.index;
                    }(), const Icon(Icons.apple, semanticLabel: 'Cupertino')),
                    ToggleButtonsOption(
                      () {
                        if (usesYaruByDefault)
                          return defaultTargetPlatform.index;
                        return TargetPlatform.linux.index;
                      }(),
                      const UniIcon(
                        FontAwesomeIcons.ubuntu,
                        semanticLabel: 'Yaru',
                      ),
                    ),
                  ],
                ),
                SettingsSelection(
                  title: t.settings.prefLabels.layoutSize,
                  subtitle: switch (stows.layoutSize.value) {
                    .auto => t.settings.layoutSizes.auto,
                    .phone => t.settings.layoutSizes.phone,
                    .tablet => t.settings.layoutSizes.tablet,
                  },
                  afterChange: (_) => setState(() {}),
                  iconBuilder: (i) => switch (LayoutSize.values[i]) {
                    .auto => Icons.aspect_ratio,
                    .phone => Icons.smartphone,
                    .tablet => Icons.tablet,
                  },
                  pref: _SettingsStows.layoutSize,
                  optionsWidth: 60,
                  options: [
                    ToggleButtonsOption(
                      LayoutSize.auto.index,
                      Icon(
                        Icons.aspect_ratio,
                        semanticLabel: t.settings.layoutSizes.auto,
                      ),
                    ),
                    ToggleButtonsOption(
                      LayoutSize.phone.index,
                      Icon(
                        Icons.smartphone,
                        semanticLabel: t.settings.layoutSizes.phone,
                      ),
                    ),
                    ToggleButtonsOption(
                      LayoutSize.tablet.index,
                      Icon(
                        Icons.tablet,
                        semanticLabel: t.settings.layoutSizes.tablet,
                      ),
                    ),
                  ],
                ),
                SettingsSwitch(
                  title: t.evoru.settings.pureDarkTitle,
                  subtitle: t.evoru.settings.pureDarkSubtitle,
                  icon: Icons.contrast_rounded,
                  pref: stows.pureDarkMode,
                ),
                SettingsColor(
                  title: t.settings.prefLabels.customAccentColor,
                  icon: Icons.colorize,
                  pref: stows.accentColor,
                ),
                const _EvoruQuickAccentRow(),
                SettingsSwitch(
                  title: t.settings.prefLabels.hyperlegibleFont,
                  subtitle: t.settings.prefDescriptions.hyperlegibleFont,
                  iconBuilder: (b) {
                    if (b)
                      return cupertino
                          ? CupertinoIcons.textformat
                          : Icons.font_download;
                    return cupertino
                        ? CupertinoIcons.textformat_alt
                        : Icons.font_download_off;
                  },
                  pref: stows.hyperlegibleFont,
                ),

                SettingsSubtitle(subtitle: t.evoru.settings.toolsSection),
                SettingsSwitch(
                  title: t.evoru.settings.shapeAssistantTitle,
                  subtitle: t.evoru.settings.shapeAssistantSubtitle,
                  icon: FontAwesomeIcons.shapes,
                  pref: stows.evoruShapeAssistantEnabled,
                ),
                SettingsSwitch(
                  title: t.evoru.settings.microGesturesTitle,
                  subtitle: t.evoru.settings.microGesturesSubtitle,
                  icon: Icons.gesture_rounded,
                  pref: stows.evoruMicroGesturesEnabled,
                ),
                SettingsSwitch(
                  title: t.evoru.settings.lenovoStylusButtonTitle,
                  subtitle: t.evoru.settings.lenovoStylusButtonSubtitle,
                  icon: Icons.draw_outlined,
                  pref: stows.evoruLenovoStylusButtonEnabled,
                ),
                SettingsSwitch(
                  title: t.evoru.settings.fingerTapDragLassoTitle,
                  subtitle: t.evoru.settings.fingerTapDragLassoSubtitle,
                  icon: CupertinoIcons.lasso,
                  pref: stows.evoruFingerTapDragLassoEnabled,
                ),
                SettingsSwitch(
                  title: t.evoru.settings.mirrorShapeHandlesTitle,
                  subtitle: t.evoru.settings.mirrorShapeHandlesSubtitle,
                  icon: Icons.flip_rounded,
                  pref: stows.evoruMirrorShapeHandles,
                ),
                SettingsSwitch(
                  title: t.evoru.settings.canonicalArrowMoldTitle,
                  subtitle: t.evoru.settings.canonicalArrowMoldSubtitle,
                  icon: Icons.straighten_rounded,
                  pref: stows.evoruCanonicalArrowMold,
                ),
                SettingsSelection(
                  title: t.evoru.settings.laserFadeTitle,
                  subtitle: t.evoru.settings.laserFadeSubtitle,
                  icon: Icons.highlight_alt_rounded,
                  pref: stows.evoruLaserFadeDelayMs,
                  optionsWidth: 56,
                  options: const [
                    ToggleButtonsOption(500, Text('0.5s')),
                    ToggleButtonsOption(1000, Text('1s')),
                    ToggleButtonsOption(2000, Text('2s')),
                    ToggleButtonsOption(3000, Text('3s')),
                    ToggleButtonsOption(5000, Text('5s')),
                  ],
                ),
                SettingsSwitch(
                  title: t.evoru.settings.squareLineCapsTitle,
                  subtitle: t.evoru.settings.squareLineCapsSubtitle,
                  icon: Icons.crop_square_rounded,
                  pref: stows.evoruSquareLineCaps,
                ),
                SettingsSwitch(
                  title: t.evoru.settings.recolorPenAutoOpenColorBarTitle,
                  subtitle: t.evoru.settings.recolorPenAutoOpenColorBarSubtitle,
                  icon: Icons.palette_outlined,
                  pref: stows.evoruRecolorPenAutoOpenColorBar,
                ),
                SettingsSwitch(
                  title: t.evoru.settings.whiteboardScreenConstantInkTitle,
                  subtitle: t.evoru.settings.whiteboardScreenConstantInkSubtitle,
                  icon: Icons.zoom_in_outlined,
                  pref: stows.evoruWhiteboardScreenConstantInk,
                ),
                SettingsSelection(
                  title: t.evoru.settings.scribbleSensitivityTitle,
                  icon: Icons.tune_rounded,
                  pref: stows.evoruScribbleSensitivity,
                  optionsWidth: 76,
                  options: [
                    ToggleButtonsOption(
                      0,
                      Text(t.evoru.settings.scribbleSensitivitySensitive),
                    ),
                    ToggleButtonsOption(
                      1,
                      Text(t.evoru.settings.scribbleSensitivityNormal),
                    ),
                    ToggleButtonsOption(
                      2,
                      Text(t.evoru.settings.scribbleSensitivityStrict),
                    ),
                  ],
                ),
                SettingsSwitch(
                  title: t.evoru.settings.stylusOnlyTitle,
                  subtitle: t.evoru.settings.stylusOnlySubtitle,
                  icon: CupertinoIcons.pencil_outline,
                  pref: stows.stylusOnlyOnOpen,
                  afterChange: (enabled) {
                    if (enabled) {
                      stows.editorFingerDrawing.value = false;
                    }
                  },
                ),
                SettingsSwitch(
                  title: t.evoru.settings.rememberLastPageTitle,
                  subtitle: t.evoru.settings.rememberLastPageSubtitle,
                  icon: Icons.bookmark_outline_rounded,
                  pref: stows.rememberLastPage,
                ),
                SettingsSwitch(
                  title: t.evoru.settings.openLastNoteTitle,
                  subtitle: t.evoru.settings.openLastNoteSubtitle,
                  icon: Icons.play_circle_outline_rounded,
                  pref: stows.openLastNoteOnStartup,
                ),
                SettingsSwitch(
                  title: t.evoru.settings.showTopSyncButtonTitle,
                  subtitle: t.evoru.settings.showTopSyncButtonSubtitle,
                  icon: Icons.cloud_sync_rounded,
                  pref: stows.showTopSyncButton,
                ),
                SettingsSwitch(
                  title: EvoruExtraStrings.alwaysShowImageLockTitle,
                  subtitle: EvoruExtraStrings.alwaysShowImageLockSubtitle,
                  icon: Icons.lock_outline_rounded,
                  pref: stows.alwaysShowImageLock,
                ),

                SettingsSubtitle(subtitle: t.settings.prefCategories.writing),
                SettingsSwitch(
                  title: t.settings.prefLabels.preferGreyscale,
                  subtitle: t.settings.prefDescriptions.preferGreyscale,
                  iconBuilder: (b) {
                    return b
                        ? Icons.monochrome_photos
                        : Icons.enhance_photo_translate;
                  },
                  pref: stows.preferGreyscale,
                ),
                SettingsSwitch(
                  title: t.settings.prefLabels.autoClearWhiteboardOnExit,
                  subtitle:
                      t.settings.prefDescriptions.autoClearWhiteboardOnExit,
                  icon: Icons.cleaning_services,
                  pref: stows.autoClearWhiteboardOnExit,
                ),
                SettingsSwitch(
                  title: t.settings.prefLabels.disableEraserAfterUse,
                  subtitle: t.settings.prefDescriptions.disableEraserAfterUse,
                  icon: FontAwesomeIcons.eraser,
                  pref: stows.disableEraserAfterUse,
                ),
                ListenableBuilder(
                  listenable: Listenable.merge([
                    stows.hideFingerDrawingToggle,
                    stows.editorFingerDrawing,
                  ]),
                  builder: (context, _) {
                    return SettingsSwitch(
                      title: t.settings.prefLabels.hideFingerDrawingToggle,
                      subtitle: () {
                        if (!stows.hideFingerDrawingToggle.value) {
                          return t
                              .settings
                              .prefDescriptions
                              .hideFingerDrawing
                              .shown;
                        } else if (stows.editorFingerDrawing.value) {
                          return t
                              .settings
                              .prefDescriptions
                              .hideFingerDrawing
                              .fixedOn;
                        } else {
                          return t
                              .settings
                              .prefDescriptions
                              .hideFingerDrawing
                              .fixedOff;
                        }
                      }(),
                      icon: CupertinoIcons.hand_draw_fill,
                      pref: stows.hideFingerDrawingToggle,
                    );
                  },
                ),
                ValueListenableBuilder(
                  valueListenable: stows.hideFingerDrawingToggle,
                  builder: (context, hideFingerDrawing, _) {
                    return Collapsible(
                      collapsed: hideFingerDrawing,
                      axis: .vertical,
                      child: SettingsSwitch(
                        title: t
                            .settings
                            .prefLabels
                            .autoDisableFingerDrawingWhenStylusDetected,
                        subtitle: t
                            .settings
                            .prefDescriptions
                            .autoDisableFingerDrawingWhenStylusDetected,
                        icon: CupertinoIcons.pencil,
                        pref: stows.autoDisableFingerDrawingWhenStylusDetected,
                      ),
                    );
                  },
                ),

                SettingsSubtitle(subtitle: t.settings.prefCategories.editor),
                SettingsDropdown(
                  title: t.evoru.settings.defaultTemplateTitle,
                  subtitle: t.evoru.settings.defaultTemplateSubtitle,
                  icon: Icons.grid_on_rounded,
                  pref: _SettingsStows.defaultBackgroundPattern,
                  options: [
                    for (final pattern in CanvasBackgroundPattern.values)
                      ToggleButtonsOption(
                        pattern.name,
                        Text(pattern.localizedName),
                      ),
                  ],
                ),
                const _DefaultPaperColorRow(),
                SettingsSelection(
                  title: t.evoru.settings.lineSpacingTitle,
                  subtitle: t.evoru.settings.lineSpacingSubtitle,
                  icon: Icons.format_line_spacing_rounded,
                  pref: stows.lastLineHeight,
                  options: const [
                    ToggleButtonsOption(20, Text('20')),
                    ToggleButtonsOption(25, Text('25')),
                    ToggleButtonsOption(30, Text('30')),
                    ToggleButtonsOption(32, Text('32')),
                    ToggleButtonsOption(40, Text('40')),
                    ToggleButtonsOption(50, Text('50')),
                    ToggleButtonsOption(60, Text('60')),
                    ToggleButtonsOption(70, Text('70')),
                    ToggleButtonsOption(80, Text('80')),
                    ToggleButtonsOption(90, Text('90')),
                    ToggleButtonsOption(100, Text('100')),
                  ],
                ),
                SettingsSelection(
                  title: t.evoru.settings.lineThicknessTitle,
                  icon: Icons.line_weight_rounded,
                  pref: stows.lastLineThickness,
                  options: const [
                    ToggleButtonsOption(1, Text('1')),
                    ToggleButtonsOption(2, Text('2')),
                    ToggleButtonsOption(3, Text('3')),
                    ToggleButtonsOption(4, Text('4')),
                    ToggleButtonsOption(5, Text('5')),
                  ],
                ),
                SettingsSelection(
                  title: t.evoru.settings.patternIntensityTitle,
                  subtitle: t.evoru.settings.patternIntensitySubtitle,
                  icon: Icons.opacity_rounded,
                  pref: stows.paperPatternOpacity,
                  options: [
                    ToggleButtonsOption(
                      0.14,
                      Text(t.evoru.settings.intensitySoft),
                    ),
                    ToggleButtonsOption(
                      0.22,
                      Text(t.evoru.settings.intensityNormal),
                    ),
                    ToggleButtonsOption(
                      0.38,
                      Text(t.evoru.settings.intensityBold),
                    ),
                  ],
                ),
                const _ToolbarCustomizationTile(),
                SettingsSelection(
                  title: t.settings.prefLabels.editorToolbarAlignment,
                  subtitle:
                      t.settings.axisDirections[_SettingsStows
                          .editorToolbarAlignment
                          .value],
                  iconBuilder: (num i) {
                    if (i is! int || i >= materialDirectionIcons.length)
                      return null;
                    return cupertino
                        ? cupertinoDirectionIcons[i]
                        : materialDirectionIcons[i];
                  },
                  pref: _SettingsStows.editorToolbarAlignment,
                  optionsWidth: 60,
                  options: [
                    for (final AxisDirection direction in AxisDirection.values)
                      ToggleButtonsOption(
                        direction.index,
                        Icon(
                          cupertino
                              ? cupertinoDirectionIcons[direction.index]
                              : materialDirectionIcons[direction.index],
                          semanticLabel:
                              t.settings.axisDirections[direction.index],
                        ),
                      ),
                  ],
                  afterChange: (_) => setState(() {}),
                ),
                SettingsSwitch(
                  title: t.settings.prefLabels.editorToolbarShowInFullscreen,
                  icon: cupertino
                      ? CupertinoIcons.fullscreen
                      : Icons.fullscreen,
                  pref: stows.editorToolbarShowInFullscreen,
                ),
                SettingsSwitch(
                  title: t.settings.prefLabels.editorAutoInvert,
                  iconBuilder: (b) {
                    return b ? Icons.invert_colors_on : Icons.invert_colors_off;
                  },
                  pref: stows.editorAutoInvert,
                ),
                SettingsSwitch(
                  title: t.settings.prefLabels.editorPromptRename,
                  subtitle: t.settings.prefDescriptions.editorPromptRename,
                  iconBuilder: (b) {
                    if (b)
                      return cupertino
                          ? CupertinoIcons.keyboard
                          : Icons.keyboard;
                    return cupertino
                        ? CupertinoIcons.keyboard_chevron_compact_down
                        : Icons.keyboard_hide;
                  },
                  pref: stows.editorPromptRename,
                ),
                SettingsSwitch(
                  title: t.settings.prefLabels.recentColorsDontSavePresets,
                  icon: Icons.palette,
                  pref: stows.recentColorsDontSavePresets,
                ),
                SettingsSelection(
                  title: t.settings.prefLabels.recentColorsLength,
                  icon: Icons.history,
                  pref: stows.recentColorsLength,
                  options: const [
                    ToggleButtonsOption(5, Text('5')),
                    ToggleButtonsOption(10, Text('10')),
                  ],
                ),
                SettingsSwitch(
                  title: t.settings.prefLabels.printPageIndicators,
                  subtitle: t.settings.prefDescriptions.printPageIndicators,
                  icon: Icons.numbers,
                  pref: stows.printPageIndicators,
                ),
                SettingsSubtitle(
                  subtitle: t.settings.prefCategories.performance,
                ),
                SettingsSelection(
                  title: t.settings.prefLabels.maxImageSize,
                  subtitle: t.settings.prefDescriptions.maxImageSize,
                  icon: Icons.photo_size_select_large,
                  pref: stows.maxImageSize,
                  options: const <ToggleButtonsOption<double>>[
                    ToggleButtonsOption(1000, Text('1000')),
                    ToggleButtonsOption(2000, Text('2000')),
                    ToggleButtonsOption(3000, Text('3000')),
                  ],
                ),
                SettingsSelection(
                  title: t.settings.prefLabels.autosave,
                  subtitle: t.settings.prefDescriptions.autosave,
                  icon: Icons.save,
                  pref: stows.autosaveDelay,
                  options: [
                    const ToggleButtonsOption(5000, Text('5s')),
                    const ToggleButtonsOption(10000, Text('10s')),
                    ToggleButtonsOption(-1, Text(t.settings.autosaveDisabled)),
                  ],
                ),
                SettingsSubtitle(subtitle: t.settings.prefCategories.advanced),
                SettingsSelection<int>(
                  title: EvoruExtraStrings.trashRetentionTitle,
                  subtitle: EvoruExtraStrings.trashRetentionSubtitle(
                    stows.trashRetentionDays.value,
                  ),
                  icon: Icons.auto_delete_outlined,
                  pref: stows.trashRetentionDays,
                  optionsWidth: 60,
                  afterChange: (_) => setState(() {}),
                  options: [
                    ToggleButtonsOption(
                      7,
                      Text(EvoruExtraStrings.trashRetentionOption(7)),
                    ),
                    ToggleButtonsOption(
                      14,
                      Text(EvoruExtraStrings.trashRetentionOption(14)),
                    ),
                    ToggleButtonsOption(
                      30,
                      Text(EvoruExtraStrings.trashRetentionOption(30)),
                    ),
                    ToggleButtonsOption(
                      60,
                      Text(EvoruExtraStrings.trashRetentionOption(60)),
                    ),
                    ToggleButtonsOption(
                      0,
                      Text(EvoruExtraStrings.trashRetentionOption(0)),
                    ),
                  ],
                ),
                if (Platform.isAndroid)
                  SettingsDirectorySelector(
                    title: t.settings.prefLabels.customDataDir,
                    icon: Icons.folder,
                  ),
                if (Platform.isWindows || Platform.isLinux || Platform.isMacOS)
                  SettingsButton(
                    title: t.settings.openDataDir,
                    icon: Icons.folder_open,
                    onPressed: () {
                      if (Platform.isWindows) {
                        Process.run('explorer', [
                          FileManager.documentsDirectory,
                        ]);
                      } else if (Platform.isLinux) {
                        Process.run('xdg-open', [
                          FileManager.documentsDirectory,
                        ]);
                      } else if (Platform.isMacOS) {
                        Process.run('open', [FileManager.documentsDirectory]);
                      }
                    },
                  ),
                const EvoruCheckUpdatesTile(),
                SettingsSwitch(
                  title: t.evoru.settings.notifyUpdatesTitle,
                  subtitle: t.evoru.settings.notifyUpdatesSubtitle,
                  icon: Icons.notifications_active_outlined,
                  pref: stows.evoruAutoUpdateNotifications,
                  afterChange: (enabled) => EvoruUpdater.configureUpdateNotifier(
                    isBetaBuild: kEvoruBetaBuild,
                    receiveBetaUpdates: stows.evoruReceiveBetaUpdates.value,
                    enabled: enabled,
                  ),
                ),
                SettingsSwitch(
                  title: t.evoru.settings.receiveBetaUpdatesTitle,
                  subtitle: t.evoru.settings.receiveBetaUpdatesSubtitle,
                  icon: Icons.new_releases_outlined,
                  pref: stows.evoruReceiveBetaUpdates,
                  afterChange: (receiveBeta) =>
                      EvoruUpdater.configureUpdateNotifier(
                    isBetaBuild: kEvoruBetaBuild,
                    receiveBetaUpdates: receiveBeta,
                    enabled: stows.evoruAutoUpdateNotifications.value,
                  ),
                ),
                if (kEvoruBetaBuild) ...[
                  SettingsSubtitle(
                    subtitle: t.evoru.settings.experimentalSection,
                  ),
                  SettingsSwitch(
                    title: t.evoru.settings.experimentalPenTuningTitle,
                    subtitle: t.evoru.settings.experimentalPenTuningSubtitle,
                    icon: Icons.science_outlined,
                    pref: stows.evoruExperimentalPenTuning,
                    afterChange: (_) => Pen.refreshActivePenOptions(),
                  ),
                ],
                const Divider(height: 24),
                const Padding(padding: .all(8), child: AppInfo()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    stows.locale.removeListener(onChanged);
    super.dispose();
  }
}

class _EvoruQuickAccentRow extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final presets = [
      (t.evoru.settings.accentBlue, const Color(0xFF1E88E5)),
      (t.evoru.settings.accentCyan, const Color(0xFF00B8D4)),
      (t.evoru.settings.accentGold, const Color(0xFFFFB300)),
    ];
    return ValueListenableBuilder<Color?>(
      valueListenable: stows.accentColor,
      builder: (context, activeColor, _) {
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(56, 0, 16, 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final (label, color) in presets)
                ChoiceChip(
                  avatar: CircleAvatar(backgroundColor: color, radius: 8),
                  label: Text(label),
                  selected: activeColor?.toARGB32() == color.toARGB32(),
                  selectedColor: color.withValues(alpha: 0.2),
                  side: BorderSide(
                    color: activeColor?.toARGB32() == color.toARGB32()
                        ? color
                        : colorScheme.outlineVariant,
                  ),
                  onSelected: (_) {
                    stows.accentColor.value = color;
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}

class _DefaultPaperColorRow extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final presets = <(String, int, Color)>[
      (t.evoru.settings.paperColorWhite, 0, Colors.white),
      (t.evoru.settings.paperColorCream, 0xFFFAF6EC, const Color(0xFFFAF6EC)),
      (
        t.evoru.settings.paperColorWarmYellow,
        0xFFFFFBE6,
        const Color(0xFFFFFBE6),
      ),
      (
        t.evoru.settings.paperColorSoftGray,
        0xFFF2F4F7,
        const Color(0xFFF2F4F7),
      ),
      (t.evoru.settings.paperColorIceBlue, 0xFFF0F6FC, const Color(0xFFF0F6FC)),
    ];
    return ValueListenableBuilder<int>(
      valueListenable: stows.defaultPaperColor,
      builder: (context, selectedArgb, _) {
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.format_color_fill_rounded),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.evoru.settings.paperColorTitle,
                          style: const TextStyle(fontSize: 18),
                        ),
                        Text(
                          t.evoru.settings.paperColorSubtitle,
                          style: TextStyle(
                            fontSize: 13,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 40),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final (label, argb, color) in presets)
                      ChoiceChip(
                        avatar: CircleAvatar(backgroundColor: color, radius: 8),
                        label: Text(label),
                        selected: selectedArgb == argb,
                        onSelected: (_) {
                          stows.defaultPaperColor.value = argb;
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ToolbarCustomizationTile extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      leading: const Icon(Icons.tune_rounded),
      title: Text(
        t.evoru.settings.customizeToolbarTitle,
        style: const TextStyle(fontSize: 18),
      ),
      subtitle: Text(
        t.evoru.settings.customizeToolbarSubtitle,
        style: const TextStyle(fontSize: 13),
      ),
      children: [
        SettingsSwitch(
          title: t.evoru.settings.toolPencil,
          icon: Icons.edit_outlined,
          pref: stows.toolbarShowPencil,
        ),
        SettingsSwitch(
          title: t.evoru.settings.toolLaser,
          icon: Icons.highlight_alt_rounded,
          pref: stows.toolbarShowLaser,
        ),
        SettingsSwitch(
          title: t.evoru.settings.toolPhoto,
          icon: Icons.photo_outlined,
          pref: stows.toolbarShowPhoto,
        ),
        SettingsSwitch(
          title: t.evoru.settings.toolText,
          icon: Icons.text_fields_rounded,
          pref: stows.toolbarShowText,
        ),
        SettingsSwitch(
          title: t.evoru.settings.toolFullscreen,
          icon: Icons.fullscreen_rounded,
          pref: stows.toolbarShowFullscreen,
        ),
      ],
    );
  }
}
