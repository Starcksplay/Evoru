import 'package:collapsible/collapsible.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/toolbar/color_bar.dart';
import 'package:saber/components/toolbar/toolbar.dart';
import 'package:saber/data/editor/editor_history.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/_tool.dart';
import 'package:saber/data/tools/pen.dart';
import 'package:saber/data/tools/recolor_pen.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:sbn/has_size.dart';
import 'package:sbn/tool_id.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    FlavorConfig.setup();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('window_manager'),
          (_) async => null,
        );
  });

  group('RecolorPen', () {
    tearDown(() {
      stows.evoruRecolorPenAutoOpenColorBar.value = true;
    });

    test('evoruRecolorPenAutoOpenColorBar defaults to true', () {
      expect(stows.evoruRecolorPenAutoOpenColorBar.defaultValue, isTrue);
    });

    test('uses fixed default radius (9.0) and recolors strokes letter-by-letter in one Undo/Redo step', () {
      expect(RecolorPen.currentRecolorPen.size, RecolorPen.defaultRadius);
      expect(RecolorPen.defaultRadius, inInclusiveRange(8.0, 10.0));

      const page = HasSize(Size(500, 500));
      final opts = StrokeOptions(size: 4);

      final letterA1 = Stroke(
        color: Colors.black,
        pressureEnabled: false,
        options: opts,
        pageIndex: 0,
        page: page,
        toolId: ToolId.fountainPen,
      )
        ..addPoint(const Offset(50, 100))
        ..addPoint(const Offset(60, 70))
        ..addPoint(const Offset(70, 100));

      final letterA2 = Stroke(
        color: Colors.blue,
        pressureEnabled: false,
        options: opts,
        pageIndex: 0,
        page: page,
        toolId: ToolId.fountainPen,
      )
        ..addPoint(const Offset(54, 88))
        ..addPoint(const Offset(66, 88));

      // Nearby letter B (at x=100..120), untouched by brush at x=50..70
      final letterB = Stroke(
        color: Colors.black,
        pressureEnabled: false,
        options: opts,
        pageIndex: 0,
        page: page,
        toolId: ToolId.fountainPen,
      )
        ..addPoint(const Offset(100, 70))
        ..addPoint(const Offset(100, 100));

      final strokes = [letterA1, letterA2, letterB];
      final recolor = RecolorPen.currentRecolorPen..color = Colors.red;

      // Drag across letter A only
      final hit1 = recolor.recolorAt(const Offset(55, 88), strokes);
      final hit2 = recolor.recolorAt(
        const Offset(68, 92),
        strokes,
        previousPosition: const Offset(55, 88),
      );
      expect(hit1 || hit2, isTrue);
      expect(letterA1.color, Colors.red);
      expect(letterA2.color, Colors.red);
      expect(letterB.color, Colors.black);

      // Finalize drag into a single history action
      final changes = recolor.onDragEnd();
      expect(changes.length, 2);
      expect(changes[letterA1]?.previous, Colors.black);
      expect(changes[letterA1]?.current, Colors.red);
      expect(changes[letterA2]?.previous, Colors.blue);
      expect(changes[letterA2]?.current, Colors.red);

      final history = EditorHistory();
      history.recordChange(
        HistoricColorChange(pageIndex: 0, colorChanges: changes),
      );

      // Undo restores both strokes to their original colors in 1 step
      final undone = history.undo() as HistoricColorChange;
      for (final entry in undone.colorChanges.entries) {
        entry.key.color = entry.value.previous;
      }
      expect(letterA1.color, Colors.black);
      expect(letterA2.color, Colors.blue);
      expect(history.canUndo, isFalse);

      // Redo reapplies red in 1 step
      history.canRedo = true;
      final redone = history.redo().reverse() as HistoricColorChange;
      for (final entry in redone.colorChanges.entries) {
        entry.key.color = entry.value.previous;
      }
      expect(letterA1.color, Colors.red);
      expect(letterA2.color, Colors.red);
    });

    testWidgets('Toolbar opens ColorBar automatically when pref is true, stays closed when false, and updating RecolorPen color does not alter Pen color', (tester) async {
      final initialPenColor = Colors.indigo;
      Pen.currentPen.color = initialPenColor;
      RecolorPen.currentRecolorPen.color = Colors.red;

      Tool activeTool = Pen.currentPen;
      final quillFocus = ValueNotifier<QuillStruct?>(null);
      addTearDown(quillFocus.dispose);

      Future<void> pumpToolbar(StateSetter? externalSetState) async {
        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              home: Scaffold(
                body: StatefulBuilder(
                  builder: (context, setState) {
                    return Toolbar(
                      readOnly: false,
                      currentTool: activeTool,
                      setTool: (tool) => setState(() => activeTool = tool),
                      setColor: (color) {
                        setState(() {
                          if (activeTool is RecolorPen) {
                            (activeTool as RecolorPen).color = color;
                          } else if (activeTool is Pen) {
                            (activeTool as Pen).color = color;
                          }
                        });
                      },
                      quillFocus: quillFocus,
                      textEditing: false,
                      toggleTextEditing: () {},
                      undo: () {},
                      isUndoPossible: false,
                      redo: () {},
                      isRedoPossible: false,
                      toggleFingerDrawing: () {},
                      pickPhoto: () {},
                      paste: () {},
                      duplicateSelection: () {},
                      deleteSelection: () {},
                      exportAsSba: null,
                      exportAsPdf: null,
                      exportAsPng: null,
                    );
                  },
                ),
              ),
            ),
          ),
        );
      }

      // Case 1: evoruRecolorPenAutoOpenColorBar == true -> opens full ColorBar
      stows.evoruRecolorPenAutoOpenColorBar.value = true;
      await pumpToolbar(null);

      final recolorBtn = find.byTooltip(t.evoru.editor.recolorPenTooltip);
      expect(recolorBtn, findsOneWidget);
      await tester.tap(recolorBtn);
      await tester.pumpAndSettle();

      expect(activeTool, isA<RecolorPen>());
      // No size slider in the toolbar for RecolorPen
      expect(find.byType(Slider), findsNothing);
      // Full ColorBar is visible and expanded (not collapsed)
      final colorBarFinder = find.byType(ColorBar);
      expect(colorBarFinder, findsOneWidget);
      final colorBarCollapsible1 = tester.widget<Collapsible>(
        find.ancestor(of: colorBarFinder, matching: find.byType(Collapsible)).first,
      );
      expect(colorBarCollapsible1.collapsed, isFalse);

      // Picking a color updates RecolorPen without altering Pen.currentPen.color
      // and the custom RecolorPenToolbarIcon reflects the active color (no bucket icon)
      expect(find.byIcon(Icons.format_color_fill), findsNothing);
      final iconBefore = tester.widget<RecolorPenToolbarIcon>(
        find.byType(RecolorPenToolbarIcon),
      );
      expect(iconBefore.color.toARGB32(), Colors.red.toARGB32());

      final greenPreset = ColorBar.colorPresets.firstWhere(
        (c) => c.color.toARGB32() != initialPenColor.toARGB32() &&
            c.color.toARGB32() != Colors.red.toARGB32(),
      );
      final colorBarWidget = tester.widget<ColorBar>(colorBarFinder);
      colorBarWidget.setColor(greenPreset.color);
      await tester.pump();
      expect(RecolorPen.currentRecolorPen.color, greenPreset.color);
      expect(Pen.currentPen.color, initialPenColor);

      final iconAfter = tester.widget<RecolorPenToolbarIcon>(
        find.byType(RecolorPenToolbarIcon),
      );
      expect(iconAfter.color.toARGB32(), greenPreset.color.toARGB32());

      // Switching active tool AWAY from RecolorPen auto-closes ColorBar
      await tester.tap(find.byTooltip(Pen.currentPen.name));
      await tester.pumpAndSettle();
      expect(activeTool, Pen.currentPen);
      final colorBarAfterSwitch = tester.widget<Collapsible>(
        find.ancestor(of: find.byType(ColorBar), matching: find.byType(Collapsible)).first,
      );
      expect(colorBarAfterSwitch.collapsed, isTrue);

      // Case 2: evoruRecolorPenAutoOpenColorBar == false -> button still visible,
      // activates RecolorPen WITHOUT opening ColorBar
      activeTool = Pen.currentPen;
      stows.evoruRecolorPenAutoOpenColorBar.value = false;
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpToolbar(null);

      expect(find.byTooltip(t.evoru.editor.recolorPenTooltip), findsOneWidget);
      await tester.tap(find.byTooltip(t.evoru.editor.recolorPenTooltip));
      await tester.pumpAndSettle();

      expect(activeTool, isA<RecolorPen>());
      final colorBarCollapsible2 = tester.widget<Collapsible>(
        find.ancestor(of: find.byType(ColorBar), matching: find.byType(Collapsible)).first,
      );
      expect(colorBarCollapsible2.collapsed, isTrue);
    });
  });
}
