import 'package:flutter_test/flutter_test.dart';
import 'package:saber/data/editor/editor_history.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/prefs.dart';

void main() {
  setUpAll(() {
    FlavorConfig.setup();
  });

  group('evoruSelectRectangleMode preference', () {
    test('defaults to free lasso (false)', () {
      expect(stows.evoruSelectRectangleMode.defaultValue, isFalse);
    });

    test('can be switched to rectangular and back', () {
      final original = stows.evoruSelectRectangleMode.value;
      addTearDown(() => stows.evoruSelectRectangleMode.value = original);

      stows.evoruSelectRectangleMode.value = true;
      expect(stows.evoruSelectRectangleMode.value, isTrue);

      stows.evoruSelectRectangleMode.value = false;
      expect(stows.evoruSelectRectangleMode.value, isFalse);
    });
  });

  group('HistoricClearBoard (A4 whiteboard clear)', () {
    test('reverse toggles reversed and keeps captured content', () {
      const historic = HistoricClearBoard(
        strokes: [],
        images: [],
        quillDeltasByPage: {
          0: [
            {'insert': 'hola\n'},
          ],
        },
      );

      expect(historic.reversed, isFalse);
      final reversed = historic.reverse();
      expect(reversed.reversed, isTrue);
      expect(reversed.quillDeltasByPage, historic.quillDeltasByPage);
      expect(reversed.reverse().reversed, isFalse);
    });
  });
}
