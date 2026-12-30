import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_asset_cache.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/data/tools/select.dart';
import 'package:sbn/has_size.dart';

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
          reason: 'Lasso cutting through a word/stroke must select it',
        );
        expect(
          select.selectResult.strokes,
          contains(crossingLine),
          reason: 'Lasso crossed by a stroke segment must select it',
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
