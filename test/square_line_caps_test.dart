import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/shape_pen.dart';
import 'package:sbn/has_size.dart';

void main() {
  setUpAll(FlavorConfig.setup);

  group('Square line caps (evoruSquareLineCaps)', () {
    tearDown(() {
      stows.evoruSquareLineCaps.value = false;
    });

    test('ShapePen line created with evoruSquareLineCaps=true preserves square caps across JSON roundtrip even after toggling pref off', () {
      stows.evoruSquareLineCaps.value = true;
      final page = EditorPage();
      final pen = ShapePen()..selectedShape = ShapeKind.line;

      pen.onDragStart(const Offset(20, 20), page, 0, null);
      pen.onDragUpdate(const Offset(220, 20), null);
      final stroke = pen.onDragEnd();

      expect(stroke, isNotNull);
      expect(stroke!.hasSquareCaps, isTrue);
      expect(stroke.options.start.cap, isFalse);
      expect(stroke.options.end.cap, isFalse);

      // Serialize and deserialize (.sbn2 JSON layer)
      final json = stroke.toJson();
      expect(json['cs'], isFalse);
      expect(json['ce'], isFalse);

      // Turn setting OFF afterwards — existing serialized stroke MUST stay square
      stows.evoruSquareLineCaps.value = false;
      final restored = Stroke.fromJson(
        json,
        fileVersion: 19,
        pageIndex: 0,
        page: const HasSize(Size(500, 500)),
      );
      expect(restored.hasSquareCaps, isTrue);
      expect(restored.options.start.cap, isFalse);
      expect(restored.options.end.cap, isFalse);
    });

    test('EditableLine preserves squareCaps across toJson/fromJson and old shapes default to false', () {
      final line = EditableLine(
        id: 'line_sq',
        start: const Offset(10, 10),
        end: const Offset(200, 10),
        color: Colors.black,
        strokeWidth: 4.0,
        squareCaps: true,
      );
      final json = line.toJson();
      expect(json['squareCaps'], isTrue);

      final restored = EditableShape.fromJson(json);
      expect(restored, isA<EditableLine>());
      expect(restored!.squareCaps, isTrue);

      // Legacy JSON without squareCaps defaults to false
      final legacyJson = Map<String, dynamic>.from(json)..remove('squareCaps');
      final legacy = EditableShape.fromJson(legacyJson);
      expect(legacy!.squareCaps, isFalse);
    });
  });
}
