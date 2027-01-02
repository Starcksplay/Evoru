import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Color;
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';
import 'package:saber/components/toolbar/toolbar_button.dart';
import 'package:saber/data/editor/editor_history.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/recolor_pen.dart';
import 'package:saber/data/tools/select.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:saber/pages/home/whiteboard.dart';
import 'package:sbn/has_size.dart';
import 'package:sbn/tool_id.dart';

import 'utils/test_mock_channel_handlers.dart';

/// Regression tests for the beta.20 fix batch (bugs 1-5):
/// RecolorPen over EditableShapes, finger-scribble lockups, huge A4
/// shapes, rotated-selection handles, and RTL layout.
void main() {
  _bloqueosMain();
  _rotacionMain();
  _rtlMain();
}

/// Bloqueos/recolor front only (bugs 1-3): RecolorPen over
/// EditableShapes, linked-arrow partner, and A4 clamping of huge /
/// degenerate shapes. RTL tests live in the other front's section.
void _bloqueosMain() {
  const black = Color(0xFF000000);
  const red = Color(0xFFFF0000);
  const pageRect = Rect.fromLTWH(0, 0, 595, 842); // A4-ish

  RecolorPen recolorPen() => RecolorPen.currentRecolorPen..color = red;

  void expectInsidePage(EditableShape shape) {
    final bounds = shape.bounds;
    expect(bounds.left.isFinite, isTrue);
    expect(bounds.top.isFinite, isTrue);
    expect(bounds.right.isFinite, isTrue);
    expect(bounds.bottom.isFinite, isTrue);
    expect(bounds.left, greaterThanOrEqualTo(pageRect.left - 0.01));
    expect(bounds.top, greaterThanOrEqualTo(pageRect.top - 0.01));
    expect(bounds.right, lessThanOrEqualTo(pageRect.right + 0.01));
    expect(bounds.bottom, lessThanOrEqualTo(pageRect.bottom + 0.01));
    for (final handle in shape.handles) {
      expect(handle.dx.isFinite, isTrue);
      expect(handle.dy.isFinite, isTrue);
      expect(handle.dx, inInclusiveRange(pageRect.left, pageRect.right));
      expect(handle.dy, inInclusiveRange(pageRect.top, pageRect.bottom));
    }
  }

  group('RecolorPen over EditableShapes', () {
    test('parabola recolors immediately and undo/redo in one step', () {
      final parabola = EditableParabola(
        id: 'p1',
        left: const Offset(50, 150),
        apex: const Offset(150, 50),
        right: const Offset(250, 150),
        color: black,
        strokeWidth: 3,
      );
      final pen = recolorPen();
      final changed = pen.recolorAt(
        const Offset(150, 50),
        const [],
        shapes: [parabola],
      );
      expect(changed, isTrue);
      expect(parabola.color, red);

      final changes = pen.finishDrag();
      expect(changes.strokes, isEmpty);
      expect(changes.shapes.length, 1);
      expect(changes.shapes[parabola]?.previous, black);
      expect(changes.shapes[parabola]?.current, red);

      final history = EditorHistory();
      history.recordChange(
        HistoricColorChange(
          pageIndex: 0,
          colorChanges: changes.strokes,
          shapeColorChanges: changes.shapes,
        ),
      );
      final undone = history.undo() as HistoricColorChange;
      for (final entry in undone.shapeColorChanges.entries) {
        entry.key.color = entry.value.previous;
      }
      expect(parabola.color, black);
      history.canRedo = true;
      final redone = history.redo().reverse() as HistoricColorChange;
      for (final entry in redone.shapeColorChanges.entries) {
        entry.key.color = entry.value.previous;
      }
      expect(parabola.color, red);
    });

    test('delimiter recolors when the brush crosses its spine', () {
      final delimiter = EditableDelimiter(
        id: 'd1',
        kind: DelimiterKind.brace,
        start: const Offset(100, 50),
        end: const Offset(100, 250),
        depth: 30,
        color: black,
        strokeWidth: 3,
      );
      final pen = recolorPen();
      // Mid-handle sits on the brace peak.
      final changed = pen.recolorAt(
        delimiter.midHandle,
        const [],
        previousPosition: delimiter.midHandle + const Offset(-40, 0),
        shapes: [delimiter],
      );
      expect(changed, isTrue);
      expect(delimiter.color, red);
      expect(pen.finishDrag().shapes.length, 1);
    });

    test('touching one linked arrow piece recolors both pieces', () {
      final shaft = EditableLine(
        id: 'a1_shaft',
        start: const Offset(50, 100),
        end: const Offset(200, 100),
        color: black,
        strokeWidth: 3,
      )..linkId = 'link_a1';
      final head = EditableChevron(
        id: 'a1',
        arm1: const Offset(170, 75),
        tip: const Offset(200, 100),
        arm2: const Offset(170, 125),
        color: black,
        strokeWidth: 3,
      )..linkId = 'link_a1';
      final pen = recolorPen();
      // Touch only the shaft, far from the head.
      final changed = pen.recolorAt(
        const Offset(80, 100),
        const [],
        shapes: [shaft, head],
      );
      expect(changed, isTrue);
      expect(shaft.color, red);
      expect(head.color, red);
      expect(pen.finishDrag().shapes.length, 2);
    });

    test('linked partner recolors even if touched piece already red', () {
      final shaft = EditableLine(
        id: 'a2_shaft',
        start: const Offset(50, 100),
        end: const Offset(200, 100),
        color: red,
        strokeWidth: 3,
      )..linkId = 'link_a2';
      final head = EditableChevron(
        id: 'a2',
        arm1: const Offset(170, 75),
        tip: const Offset(200, 100),
        arm2: const Offset(170, 125),
        color: black,
        strokeWidth: 3,
      )..linkId = 'link_a2';
      final pen = recolorPen();
      expect(
        pen.recolorAt(const Offset(80, 100), const [], shapes: [shaft, head]),
        isTrue,
      );
      expect(head.color, red);
      pen.finishDrag();
    });

    test('cancelDrag restores live colors and clears pending', () {
      final parabola = EditableParabola(
        id: 'p2',
        left: const Offset(50, 150),
        apex: const Offset(150, 50),
        right: const Offset(250, 150),
        color: black,
        strokeWidth: 3,
      );
      final pen = recolorPen();
      pen.recolorAt(const Offset(150, 50), const [], shapes: [parabola]);
      expect(parabola.color, red);
      pen.cancelDrag();
      expect(parabola.color, black);
      expect(pen.hasPendingChanges, isFalse);
      expect(pen.finishDrag().shapes, isEmpty);
    });
  });

  group('A4 clamping of new shapes', () {
    test('huge sine outside the page is clamped inside, no NaN', () {
      final points = [
        for (var i = 0; i <= 80; i++)
          Offset(-2000 + i * 100.0, 400 + 1500 * math.sin(i / 80 * 4 * math.pi)),
      ];
      final sine = EditableSine.fromPoints(
        id: 's-huge',
        points: points,
        color: black,
        strokeWidth: 3,
      );
      expect(sine.bounds.width, greaterThan(pageRect.width));
      sine.clampToRect(pageRect);
      expectInsidePage(sine);
      for (final point in sine.samplePoints()) {
        expect(point.dx.isFinite, isTrue);
        expect(point.dy.isFinite, isTrue);
      }
    });

    test('degenerate sine template (apexV ~ 0) cannot explode', () {
      final sine = EditableSine(
        id: 's-degenerate',
        left: const Offset(50, 400),
        apex: const Offset(300, 300),
        right: const Offset(550, 400),
        normalizedPoints: const [
          Offset(0, 0),
          Offset(0.25, 0.4),
          Offset(0.5, 0),
          Offset(0.75, -0.4),
          Offset(1, 0),
        ],
        apexU: 0.25,
        apexV: 1e-9,
        color: black,
        strokeWidth: 3,
      );
      sine.clampToRect(pageRect);
      expectInsidePage(sine);
      for (final point in sine.samplePoints()) {
        expect(point.dx.isFinite, isTrue);
        expect(point.dy.isFinite, isTrue);
        expect(point.dy.abs(), lessThan(pageRect.height * 2));
      }
    });

    test('NaN geometry is sanitized into the page', () {
      final parabola = EditableParabola(
        id: 'p-nan',
        left: const Offset(double.nan, 100),
        apex: const Offset(300, double.infinity),
        right: const Offset(500, 100),
        color: black,
        strokeWidth: double.nan,
      );
      parabola.clampToRect(pageRect);
      expectInsidePage(parabola);
      expect(parabola.strokeWidth.isFinite, isTrue);
    });

    test('huge thin rect clamps despite the 10px scaleAround guard', () {
      final rect = EditableRect(
        id: 'r-huge',
        rect: const Rect.fromLTWH(-5000, 400, 10000, 6),
        color: black,
        strokeWidth: 3,
      );
      rect.clampToRect(pageRect);
      expectInsidePage(rect);
    });

    test('group clamp keeps a linked arrow joined', () {
      final shaft = EditableLine(
        id: 'a3_shaft',
        start: const Offset(-1000, 400),
        end: const Offset(1500, 400),
        color: black,
        strokeWidth: 3,
      )..linkId = 'link_a3';
      final head = EditableChevron(
        id: 'a3',
        arm1: const Offset(1400, 300),
        tip: const Offset(1500, 400),
        arm2: const Offset(1400, 500),
        color: black,
        strokeWidth: 3,
      )..linkId = 'link_a3';
      EditableShape.clampGroupToRect([shaft, head], pageRect);
      expectInsidePage(shaft);
      expectInsidePage(head);
      expect((shaft.end - head.tip).distance, lessThan(0.01));
    });

    test('shape already inside the page is left untouched', () {
      final parabola = EditableParabola(
        id: 'p-inside',
        left: const Offset(50, 150),
        apex: const Offset(150, 50),
        right: const Offset(250, 150),
        color: black,
        strokeWidth: 3,
      );
      expect(parabola.clampToRect(pageRect), isFalse);
      expect(parabola.left, const Offset(50, 150));
      expect(parabola.apex, const Offset(150, 50));
      expect(parabola.right, const Offset(250, 150));
    });
  });
}

const _black = Color(0xFF000000);

Stroke _stroke(List<Offset> pts) => Stroke(
      color: _black,
      pressureEnabled: false,
      options: StrokeOptions(size: 4),
      pageIndex: 0,
      page: const HasSize(Size(1000, 1000)),
      toolId: ToolId.fountainPen,
    )..addPoints(pts);

void _rotacionMain() {
  group('selección rotada: caja recta y handle ↻ fuera del borde', () {
    test(
        'al terminar la rotación (~45°) selectResult.path es la caja '
        'alineada con padding, no el rombo rotado', () {
      const scale = 0.8;
      // Contenido ancho y bajo, como el de la captura en A4.
      final stroke = _stroke(const [
        Offset(100, 200),
        Offset(300, 200),
        Offset(300, 260),
        Offset(100, 260),
      ]);
      final result = SelectResult(
        pageIndex: 0,
        strokes: [stroke],
        images: const [],
        shapes: const [],
        path: Path(),
        pageIndexStart: 0,
      );
      Select.rebuildSelectionPath(result, scale);
      final pivot = Select.selectionBox(result, scale).center;

      // Mid-gesture the outline is the rotated diamond...
      Select.applyRotation(result, pivot, math.pi / 4);
      final diamondBounds = result.path.getBounds();
      expect(
        result.path.contains(diamondBounds.topLeft + const Offset(2, 2)),
        isFalse,
        reason: 'el rombo no cubre las esquinas de su bounding box',
      );

      // ...and on release it is rebuilt as a clean axis-aligned box:
      // content bounds inflated by the shared padding, exactly the
      // box the dashed outline, corners and ↻ all hang from.
      final box = Select.rebuildSelectionPath(result, scale);
      final expected = Select.computeSelectionBounds(result)
          .inflate(Select.selectionBoxPadding / scale);
      expect(box, expected);
      final pathBounds = result.path.getBounds();
      expect(pathBounds.left, closeTo(expected.left, 1e-4));
      expect(pathBounds.top, closeTo(expected.top, 1e-4));
      expect(pathBounds.right, closeTo(expected.right, 1e-4));
      expect(pathBounds.bottom, closeTo(expected.bottom, 1e-4));
      // Axis-aligned rectangle: it covers points just inside every
      // corner (a diamond would not) and nothing just outside.
      for (final corner in [
        expected.topLeft,
        expected.topRight,
        expected.bottomRight,
        expected.bottomLeft,
      ]) {
        final inward = Offset(
          corner.dx + (corner.dx == expected.left ? 2 : -2),
          corner.dy + (corner.dy == expected.top ? 2 : -2),
        );
        expect(result.path.contains(inward), isTrue,
            reason: 'esquina $corner cubierta por la caja recta');
      }
      expect(
        result.path.contains(expected.topCenter - const Offset(0, 2)),
        isFalse,
      );
      expect(
        result.path.contains(expected.bottomCenter + const Offset(0, 2)),
        isFalse,
      );

      // Undoing the rotation rebuilds the same kind of clean box.
      Select.applyRotation(result, pivot, -math.pi / 4);
      final undoneBox = Select.rebuildSelectionPath(result, scale);
      expect(result.path.getBounds(), undoneBox);
      expect(
        undoneBox,
        Select.computeSelectionBounds(result)
            .inflate(Select.selectionBoxPadding / scale),
      );
    });

    test(
        'el handle ↻ queda estrictamente afuera del borde de la caja '
        '(arriba y abajo, a todo zoom)', () {
      const box = Rect.fromLTRB(100, 200, 400, 320);
      for (final scale in [0.3, 0.45, 0.8, 1.0, 1.5, 2.5, 5.0]) {
        final radius = Select.rotationHandleRadius(scale);

        final above = Select.rotationHandlePosition(box, scale);
        expect(above.dx, box.center.dx, reason: 'scale=$scale');
        // Whole circle strictly above the top edge: it neither
        // steps on the dashed outline nor on the content.
        expect(above.dy + radius, lessThan(box.top),
            reason: 'scale=$scale arriba');

        final below = Select.rotationHandlePosition(box, scale,
            aboveWouldClip: true);
        expect(below.dx, box.center.dx, reason: 'scale=$scale');
        expect(below.dy - radius, greaterThan(box.bottom),
            reason: 'scale=$scale abajo');
      }
    });
  });
}

// Regression tests for the beta.20 fix batch.
//
// This file currently contains only the RTL layout part (bug 5):
// whiteboard header controls and the Select-mode menu button/popover
// must mirror naturally under Directionality.rtl (he/ar/fa) instead
// of clustering against the mode selector or leaving the screen.



void _rtlMain() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    setupMockPathProvider();
    setupMockWindowManager();
    FlavorConfig.setup();
    await FileManager.init();
  });

  group('RTL layout (bug 5)', () {
    Future<void> pumpWhiteboardRtl(
      WidgetTester tester, {
      required String mode,
      required Size size,
    }) async {
      final originalMode = stows.evoruWhiteboardMode.value;
      final originalAlignment = stows.editorToolbarAlignment.value;
      addTearDown(() {
        stows.evoruWhiteboardMode.value = originalMode;
        stows.editorToolbarAlignment.value = originalAlignment;
      });
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      stows.evoruWhiteboardMode.value = mode;
      stows.editorToolbarAlignment.value = AxisDirection.down;

      await tester.pumpWidget(
        TranslationProvider(
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(body: Whiteboard()),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets(
      'infinite header: selector at start (right), clear at end (left), '
      'no overlap or overflow in RTL',
      (tester) async {
        await pumpWhiteboardRtl(
          tester,
          mode: 'infinite',
          size: const Size(960, 600),
        );

        final selector = tester.getRect(
          find.byType(SegmentedButton<String>),
        );
        final clear = tester.getRect(
          find.byTooltip(t.evoru.whiteboard.clearBoardTitle),
        );
        final resetCenter = tester.getRect(
          find.byTooltip(t.evoru.whiteboard.resetCenterTooltip),
        );

        // Start edge is the physical right in RTL.
        expect(selector.right, greaterThan(960 - 16));
        // Actions hug the end edge (physical left), clear of the
        // selector, instead of clustering against it.
        expect(clear.left, lessThan(60));
        expect(clear.right, lessThan(selector.left));
        expect(resetCenter.right, lessThan(selector.left));
        expect(tester.takeException(), isNull);

        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets(
      'A4 header: save/pages/clear/menu at end (left) without overflow '
      'in RTL portrait',
      (tester) async {
        await pumpWhiteboardRtl(
          tester,
          mode: 'a4',
          size: const Size(400, 800),
        );

        final selector = tester.getRect(
          find.byType(SegmentedButton<String>),
        );
        final menu = tester.getRect(find.byIcon(Icons.more_vert));
        final clear = tester.getRect(
          find.byTooltip(t.evoru.whiteboard.clearBoardTitle),
        );

        expect(selector.right, greaterThan(400 - 16));
        // The overflow menu is the last header action, so in RTL it
        // sits closest to the end (left) edge.
        expect(menu.left, lessThan(60));
        expect(clear.right, lessThan(selector.left));
        expect(
          find.byTooltip(t.evoru.whiteboard.saveAsNoteTitle),
          findsOneWidget,
        );
        expect(
          find.byTooltip(t.editor.pages),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // Flush editor timers before the test ends.
        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets(
      'select button triangle at bottom-end corner and select-mode '
      'popover anchored on screen in RTL',
      (tester) async {
        final originalRectangleMode = stows.evoruSelectRectangleMode.value;
        addTearDown(
          () => stows.evoruSelectRectangleMode.value = originalRectangleMode,
        );
        stows.evoruSelectRectangleMode.value = false;

        await pumpWhiteboardRtl(
          tester,
          mode: 'infinite',
          size: const Size(960, 600),
        );

        final triangle = find.byIcon(Icons.arrow_drop_down);
        expect(triangle, findsOneWidget);
        final selectButton = find.ancestor(
          of: triangle,
          matching: find.byType(ToolbarIconButton),
        );
        expect(selectButton, findsOneWidget);

        final triangleRect = tester.getRect(triangle);
        final buttonRect = tester.getRect(selectButton);
        // End corner in RTL is bottom-left.
        expect(triangleRect.center.dx, lessThan(buttonRect.center.dx));
        expect(triangleRect.center.dy, greaterThan(buttonRect.center.dy));
        expect(tester.takeException(), isNull);

        // Long-press opens the select-mode popover above the toolbar.
        await tester.longPress(selectButton);
        await tester.pump();

        final lassoLabel = find.text(t.evoru.editor.selectModeLasso);
        expect(lassoLabel, findsOneWidget);
        expect(
          find.text(t.evoru.editor.selectModeRectangle),
          findsOneWidget,
        );
        final labelRect = tester.getRect(lassoLabel);
        expect(labelRect.left, greaterThanOrEqualTo(0));
        expect(labelRect.right, lessThanOrEqualTo(960));
        expect(labelRect.top, greaterThanOrEqualTo(0));
        expect(labelRect.bottom, lessThanOrEqualTo(600));
        // Anchored to the button, not mirrored to the opposite side.
        expect(
          (labelRect.center.dx - buttonRect.center.dx).abs(),
          lessThan(160),
        );

        // Menu rows mirror too: the row icon (start) is right of its
        // label in RTL. The menu lasso is the upper of the two lasso
        // icons (the other one is the toolbar button itself).
        final lassoIcons = find.byIcon(CupertinoIcons.lasso);
        expect(lassoIcons, findsNWidgets(2));
        final iconRects = [
          tester.getRect(lassoIcons.at(0)),
          tester.getRect(lassoIcons.at(1)),
        ]..sort((a, b) => a.top.compareTo(b.top));
        expect(iconRects.first.center.dx, greaterThan(labelRect.center.dx));
        expect(tester.takeException(), isNull);

        // Choosing a mode closes the popover.
        await tester.tap(lassoLabel);
        await tester.pump();
        expect(lassoLabel, findsNothing);
        expect(tester.takeException(), isNull);

        await tester.pump(const Duration(seconds: 3));
      },
    );
  });
}

