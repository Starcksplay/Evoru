import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_asset_cache.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/data/tools/select.dart';
import 'package:sbn/has_size.dart';
import 'package:sbn/tool_id.dart';

void main() {
  group('Select tool', () {
    test('selects the right strokes', () async {
      final select = Select.currentSelect;
      final options = StrokeOptions(size: 9);

      // Drag gesture in a 10x10 square shape, on page 0
      select.onDragStart(Offset.zero, 0);
      select.onDragUpdate(const Offset(0, 10));
      select.onDragUpdate(const Offset(10, 10));
      select.onDragUpdate(const Offset(10, 0));

      expect(
        select.selectResult.pageIndex,
        0,
        reason: 'The page index should be 0',
      );

      const page = HasSize(Size(100, 100));

      final strokes = <Stroke>[
        // index 0 is inside
        Stroke(
          color: Stroke.defaultColor,
          pressureEnabled: Stroke.defaultPressureEnabled,
          options: options,
          pageIndex: 0,
          page: page,
          toolId: .fountainPen,
        )..addPoint(const Offset(5, 5)),
        // index > 0 is outside
        Stroke(
          color: Stroke.defaultColor,
          pressureEnabled: Stroke.defaultPressureEnabled,
          options: options,
          pageIndex: 0,
          page: page,
          toolId: .fountainPen,
        )..addPoint(const Offset(11, 11)),
        Stroke(
          color: Stroke.defaultColor,
          pressureEnabled: Stroke.defaultPressureEnabled,
          options: options,
          pageIndex: 0,
          page: page,
          toolId: .fountainPen,
        )..addPoint(const Offset(15, 15)),
      ];

      select.onDragEnd(strokes, const []);

      expect(
        select.selectResult.strokes,
        hasLength(1),
        reason: 'Only one stroke should be selected',
      );
      expect(
        select.selectResult.strokes.first,
        strokes[0],
        reason: 'The first stroke should be selected',
      );
      expect(
        select.selectResult.images,
        isEmpty,
        reason: 'No images should be selected',
      );
    });

    test('selects the right images', () async {
      final select = Select.currentSelect;

      // Drag gesture in a 10x10 square shape, on page 0
      select.onDragStart(Offset.zero, 0);
      select.onDragUpdate(const Offset(0, 10));
      select.onDragUpdate(const Offset(10, 10));
      select.onDragUpdate(const Offset(10, 0));

      expect(
        select.selectResult.pageIndex,
        0,
        reason: 'The page index should be 0',
      );

      final List<EditorImage> images = [
        // index 0 is inside (100% in the selection)
        TestImage(dstRect: const .fromLTWH(0, 0, 10, 10)),
        // index 1 partially intersects the selection
        TestImage(dstRect: const .fromLTWH(6, 6, 20, 20)),
        // index 2 is clearly outside the selection
        TestImage(dstRect: const .fromLTWH(40, 40, 20, 20)),
      ];

      select.onDragEnd(const [], images);

      expect(
        select.selectResult.images,
        hasLength(2),
        reason: 'Two intersecting images should be selected',
      );
      expect(
        select.selectResult.images,
        contains(images[0]),
        reason: 'The first image should be selected',
      );
      expect(
        select.selectResult.images,
        contains(images[1]),
        reason: 'The partially intersecting image should be selected',
      );
      expect(
        select.selectResult.images,
        isNot(contains(images[2])),
        reason: 'The outside image should not be selected',
      );
      expect(
        select.selectResult.strokes,
        isEmpty,
        reason: 'No strokes should be selected',
      );
    });

    test(
      'lasso cutting through the middle of a stroke/word selects it, outside lasso does not',
      () {
        final select = Select.currentSelect;
        final options = StrokeOptions(size: 4);
        const page = HasSize(Size(500, 500));

        // Long horizontal stroke / word spanning x=20..220 at y=100
        final wordStroke = Stroke(
          color: Stroke.defaultColor,
          pressureEnabled: false,
          options: options,
          pageIndex: 0,
          page: page,
          toolId: .fountainPen,
        )
          ..addPoint(const Offset(20, 100))
          ..addPoint(const Offset(70, 100))
          ..addPoint(const Offset(120, 100))
          ..addPoint(const Offset(170, 100))
          ..addPoint(const Offset(220, 100));

        // Long diagonal segment whose endpoints are both outside the lasso,
        // but the segment itself crosses right through the lasso box (100..140, 80..120).
        final crossingLine = Stroke(
          color: Stroke.defaultColor,
          pressureEnabled: false,
          options: options,
          pageIndex: 0,
          page: page,
          toolId: .fountainPen,
        )
          ..addPoint(const Offset(50, 50))
          ..addPoint(const Offset(200, 150));

        // Far-away stroke clearly outside the lasso
        final farStroke = Stroke(
          color: Stroke.defaultColor,
          pressureEnabled: false,
          options: options,
          pageIndex: 0,
          page: page,
          toolId: .fountainPen,
        )
          ..addPoint(const Offset(350, 350))
          ..addPoint(const Offset(400, 360));

        // Small lasso cutting only the middle section (x=100..140, y=80..120)
        select.onDragStart(const Offset(100, 80), 0);
        select.onDragUpdate(const Offset(140, 80));
        select.onDragUpdate(const Offset(140, 120));
        select.onDragUpdate(const Offset(100, 120));

        select.onDragEnd([wordStroke, crossingLine, farStroke], const []);

        expect(
          select.selectResult.strokes,
          contains(wordStroke),
          reason: 'Lasso containing real stroke points must select the stroke',
        );
        expect(
          select.selectResult.strokes,
          isNot(contains(crossingLine)),
          reason:
              'Strict lasso: a 2-point line with no points inside the polygon must not be selected',
        );
        expect(
          select.selectResult.strokes,
          isNot(contains(farStroke)),
          reason: 'Stroke clearly outside lasso must not be selected',
        );

        // Now draw a lasso clearly outside all strokes (y=420..470)
        select.onDragStart(const Offset(10, 420), 0);
        select.onDragUpdate(const Offset(80, 420));
        select.onDragUpdate(const Offset(80, 470));
        select.onDragUpdate(const Offset(10, 470));

        select.onDragEnd([wordStroke, crossingLine, farStroke], const []);

        expect(
          select.selectResult.strokes,
          isEmpty,
          reason: 'Lasso clearly outside must select zero strokes',
        );
      },
    );

    test(
      '1. Letter "T": selecting lower stem grabs top bar without dragging 300px underline or side letter',
      () {
        final select = Select.currentSelect;
        final opts = StrokeOptions(size: 4);
        const page = HasSize(Size(600, 600));

        // Letter "T": vertical stem (100, 100) -> (100, 150) + top bar (80, 100) -> (120, 100)
        final tStem = _polylineStroke(
          [const Offset(100, 100), const Offset(100, 150)],
          opts,
          page,
        );
        final tTop = _polylineStroke(
          [const Offset(80, 100), const Offset(120, 100)],
          opts,
          page,
        );
        // Long 300 px underline right below the stem (y=154, within 4px of stem bottom)
        final underline = _polylineStroke(
          [const Offset(50, 154), const Offset(350, 154)],
          opts,
          page,
        );
        // Separate letter to the right (x=170..190)
        final sideLetter = _polylineStroke(
          [const Offset(170, 100), const Offset(170, 150)],
          opts,
          page,
        );

        // Lasso only around the lower part of the stem (y=125..151)
        select.onDragStart(const Offset(90, 125), 0);
        select.onDragUpdate(const Offset(110, 125));
        select.onDragUpdate(const Offset(110, 151));
        select.onDragUpdate(const Offset(90, 151));
        select.onDragEnd([tStem, tTop, underline, sideLetter], const []);

        expect(select.selectResult.strokes, contains(tStem));
        expect(
          select.selectResult.strokes,
          isNot(contains(tTop)),
          reason: 'Strict lasso: top bar outside polygon must NOT be auto-pulled',
        );
        expect(
          select.selectResult.strokes,
          isNot(contains(underline)),
          reason: '300px underline (>160px) must NOT be dragged by Pass 2',
        );
        expect(
          select.selectResult.strokes,
          isNot(contains(sideLetter)),
          reason: 'Unrelated letter to the side must NOT be selected',
        );
      },
    );

    test(
      '2. Vertical fraction 1 / — / 2 with ~10px gap grabs middle bar (freehand and shapePen)',
      () {
        final select = Select.currentSelect;
        final opts = StrokeOptions(size: 4);
        const page = HasSize(Size(600, 600));

        for (final barToolId in [ToolId.fountainPen, ToolId.shapePen]) {
          final num1 = _polylineStroke(
            [const Offset(150, 80), const Offset(150, 110)],
            opts,
            page,
          );
          // Horizontal fraction bar 10 px below "1" and 10 px above "2"
          final fracBar = _polylineStroke(
            [const Offset(125, 120), const Offset(175, 120)],
            opts,
            page,
            toolId: barToolId,
          );
          final num2 = _polylineStroke(
            [
              const Offset(140, 130),
              const Offset(160, 130),
              const Offset(140, 160),
              const Offset(160, 160),
            ],
            opts,
            page,
          );

          // Enclose both "1" and the fraction bar inside the lasso (strict lasso)
          select.onDragStart(const Offset(120, 75), 0);
          select.onDragUpdate(const Offset(180, 75));
          select.onDragUpdate(const Offset(180, 125));
          select.onDragUpdate(const Offset(120, 125));
          select.onDragEnd([num1, fracBar, num2], const []);

          expect(
            select.selectResult.strokes,
            containsAll([num1, fracBar]),
            reason:
                'Lasso enclosing numerator "1" and bar ($barToolId) must select both',
          );
          expect(select.selectResult.strokes, isNot(contains(num2)));
        }
      },
    );

    test(
      '3. Short diagonal fraction 1/2 includes "/" bar when grabbing 1 or numbers',
      () {
        final select = Select.currentSelect;
        final opts = StrokeOptions(size: 4);
        const page = HasSize(Size(600, 600));

        final num1 = _polylineStroke(
          [const Offset(100, 100), const Offset(100, 125)],
          opts,
          page,
        );
        // Short diagonal "/" bar ~7px away from "1"
        final slash = _polylineStroke(
          [const Offset(107, 130), const Offset(127, 98)],
          opts,
          page,
          toolId: ToolId.shapePen,
        );
        final num2 = _polylineStroke(
          [const Offset(134, 110), const Offset(146, 130)],
          opts,
          page,
        );

        // Enclose "1" and "/" inside the lasso (strict lasso)
        select.onDragStart(const Offset(90, 95), 0);
        select.onDragUpdate(const Offset(130, 95));
        select.onDragUpdate(const Offset(130, 134));
        select.onDragUpdate(const Offset(90, 134));
        select.onDragEnd([num1, slash, num2], const []);

        expect(select.selectResult.strokes, contains(num1));
        expect(
          select.selectResult.strokes,
          contains(slash),
          reason: 'Short diagonal "/" bar inside lasso must be included',
        );
        expect(select.selectResult.strokes, isNot(contains(num2)));
      },
    );

    test(
      '4. Table / box of shapePen: selecting text inside a cell does NOT drag table border',
      () {
        final select = Select.currentSelect;
        final opts = StrokeOptions(size: 4);
        const page = HasSize(Size(600, 600));

        // Short cell horizontal border (120 px) connected to vertical borders (all shapePen)
        final topBorder = _polylineStroke(
          [const Offset(100, 100), const Offset(220, 100)],
          opts,
          page,
          toolId: ToolId.shapePen,
        );
        final bottomBorder = _polylineStroke(
          [const Offset(100, 160), const Offset(220, 160)],
          opts,
          page,
          toolId: ToolId.shapePen,
        );
        final leftBorder = _polylineStroke(
          [const Offset(100, 100), const Offset(100, 160)],
          opts,
          page,
          toolId: ToolId.shapePen,
        );
        final rightBorder = _polylineStroke(
          [const Offset(220, 100), const Offset(220, 160)],
          opts,
          page,
          toolId: ToolId.shapePen,
        );

        // Text written close to the bottom border inside the cell (gap = 6px)
        final cellText = _polylineStroke(
          [const Offset(130, 125), const Offset(160, 154)],
          opts,
          page,
        );

        // Lasso only around cellText (does not touch any border)
        select.onDragStart(const Offset(120, 120), 0);
        select.onDragUpdate(const Offset(170, 120));
        select.onDragUpdate(const Offset(170, 156));
        select.onDragUpdate(const Offset(120, 156));
        select.onDragEnd([
          topBorder,
          bottomBorder,
          leftBorder,
          rightBorder,
          cellText,
        ], const []);

        expect(select.selectResult.strokes, [cellText]);
      },
    );

    test(
      '5. Direct table selection: lasso enclosing table or crossing borders DOES select all lines',
      () {
        final select = Select.currentSelect;
        final opts = StrokeOptions(size: 4);
        const page = HasSize(Size(600, 600));

        // Large 300x200 shapePen table
        final topBorder = _polylineStroke(
          [const Offset(50, 50), const Offset(350, 50)],
          opts,
          page,
          toolId: ToolId.shapePen,
        );
        final bottomBorder = _polylineStroke(
          [const Offset(50, 250), const Offset(350, 250)],
          opts,
          page,
          toolId: ToolId.shapePen,
        );
        final leftBorder = _polylineStroke(
          [const Offset(50, 50), const Offset(50, 250)],
          opts,
          page,
          toolId: ToolId.shapePen,
        );
        final rightBorder = _polylineStroke(
          [const Offset(350, 50), const Offset(350, 250)],
          opts,
          page,
          toolId: ToolId.shapePen,
        );

        // Lasso enclosing the entire table
        select.onDragStart(const Offset(20, 20), 0);
        select.onDragUpdate(const Offset(380, 20));
        select.onDragUpdate(const Offset(380, 280));
        select.onDragUpdate(const Offset(20, 280));
        select.onDragEnd([
          topBorder,
          bottomBorder,
          leftBorder,
          rightBorder,
        ], const []);

        expect(
          select.selectResult.strokes,
          containsAll([topBorder, bottomBorder, leftBorder, rightBorder]),
          reason: 'Direct selection must select all table borders without restriction',
        );
      },
    );

    group('getDominantStrokeColor', () {
      test('not done selecting', () {
        final select = Select.currentSelect;
        select.unselect();
        expect(select.getDominantStrokeColor(), isNull);
      });

      test('with no selected strokes', () {
        final select = Select.currentSelect;
        select.selectResult = SelectResult(
          pageIndex: 0,
          strokes: const [],
          images: const [],
          path: Path(),
          pageIndexStart: 0,
        );
        expect(select.getDominantStrokeColor(), isNull);
      });

      test('with selected strokes', () {
        final select = Select.currentSelect;
        select.selectResult = SelectResult(
          pageIndex: 0,
          strokes: [
            _strokeWithColor(Colors.red),
            _strokeWithColor(Colors.blue),
            _strokeWithColor(Colors.blue),
            _strokeWithColor(Colors.blue),
            _strokeWithColor(Colors.red),
          ],
          images: const [],
          path: Path(),
          pageIndexStart: 0,
        );
        select.doneSelecting = true;
        expect(select.getDominantStrokeColor(), Colors.blue);
      });
    });
  });
}

// ignore: missing_override_of_must_be_overridden
class TestImage extends PngEditorImage {
  static final _assetCache = AssetCache();

  new({required super.dstRect})
    : super(
        id: -1,
        extension: '.png',
        imageProvider: MemoryImage(Uint8List(0)),
        pageIndex: 0,
        pageSize: const Size(100, 100),
        onMoveImage: null,
        onDeleteImage: null,
        onMiscChange: null,
        assetCache: _assetCache,
      );

  @override
  Future<void> firstLoad() async {
    // do nothing
  }
}

Stroke _strokeWithColor(Color color) {
  return Stroke(
    color: color,
    pressureEnabled: false,
    options: StrokeOptions(),
    pageIndex: 0,
    page: const HasSize(Size.zero),
    toolId: .fountainPen,
  );
}

Stroke _polylineStroke(
  List<Offset> pts,
  StrokeOptions options,
  HasSize page, {
  ToolId toolId = ToolId.fountainPen,
}) {
  final s = Stroke(
    color: Stroke.defaultColor,
    pressureEnabled: false,
    options: options,
    pageIndex: 0,
    page: page,
    toolId: toolId,
  );
  for (final pt in pts) {
    s.addPoint(pt);
  }
  return s;
}
