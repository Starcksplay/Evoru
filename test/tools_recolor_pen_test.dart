import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/data/editor/editor_history.dart';
import 'package:saber/data/tools/recolor_pen.dart';
import 'package:sbn/has_size.dart';
import 'package:sbn/tool_id.dart';

void main() {
  group('RecolorPen', () {
    test('recolors only touched strokes letter-by-letter and groups into one Undo/Redo step', () {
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
      final recolor = RecolorPen.currentRecolorPen
        ..color = Colors.red
        ..size = 6.0;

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
  });
}
