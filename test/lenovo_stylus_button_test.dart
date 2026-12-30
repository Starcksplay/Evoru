import 'package:flutter_test/flutter_test.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/stylus_button_service.dart';
import 'package:saber/data/tools/_tool.dart';
import 'package:saber/data/tools/eraser.dart';
import 'package:saber/data/tools/pen.dart';
import 'package:saber/data/tools/select.dart';

void main() {
  setUpAll(FlavorConfig.setup);

  group('LenovoStylusButtonController', () {
    test('Case A (604 down + up): switches to Eraser and restores immediately when idle', () {
      Tool current = Pen.fountainPen();
      final pen = current;
      final ctrl = LenovoStylusButtonController(
        getCurrentTool: () => current,
        setCurrentTool: (t) => current = t,
        isActivelyDrawing: () => false,
        createEraser: () => Eraser(size: 10),
        getFallbackPen: () => pen,
      );

      ctrl.handleKeyEvent(const StylusKeyEvent(keyCode: 604, action: 'down'));
      expect(current, isA<Eraser>());
      expect(ctrl.toolBeforeStylusEraser, same(pen));

      ctrl.handleKeyEvent(const StylusKeyEvent(keyCode: 604, action: 'up'));
      expect(current, same(pen));
      expect(ctrl.isTempEraserActive, isFalse);
      ctrl.dispose();
    });

    test('Case A (603 down + up while drawing): waits for onStrokeEnded before restoring', () {
      Tool current = Pen.ballpointPen();
      final pen = current;
      bool drawing = true;
      final ctrl = LenovoStylusButtonController(
        getCurrentTool: () => current,
        setCurrentTool: (t) => current = t,
        isActivelyDrawing: () => drawing,
        createEraser: () => Eraser(size: 10),
        getFallbackPen: () => pen,
      );

      ctrl.handleKeyEvent(const StylusKeyEvent(keyCode: 603, action: 'down'));
      expect(current, isA<Eraser>());

      // Button released while stroke is still active -> stays in Eraser
      ctrl.handleKeyEvent(const StylusKeyEvent(keyCode: 603, action: 'up'));
      expect(current, isA<Eraser>());

      // Stroke finishes -> restores original pen
      drawing = false;
      ctrl.onStrokeEnded();
      expect(current, same(pen));
      ctrl.dispose();
    });

    test('Case B (604 up-only Lenovo quirk): activates temp Eraser and restores after stroke or timeout', () async {
      Tool current = Pen.fountainPen();
      final pen = current;
      bool drawing = false;
      final ctrl = LenovoStylusButtonController(
        getCurrentTool: () => current,
        setCurrentTool: (t) => current = t,
        isActivelyDrawing: () => drawing,
        createEraser: () => Eraser(size: 10),
        getFallbackPen: () => pen,
        upOnlyTimeout: const Duration(milliseconds: 50),
      );

      // Up-only with a stroke -> restores when stroke ends
      ctrl.handleKeyEvent(const StylusKeyEvent(keyCode: 604, action: 'up'));
      expect(current, isA<Eraser>());
      drawing = true;
      ctrl.onStrokeStarted();
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(current, isA<Eraser>(), reason: 'Must not restore mid-stroke');
      drawing = false;
      ctrl.onStrokeEnded();
      expect(current, same(pen));

      // Up-only without touching screen -> restores after timeout
      ctrl.handleKeyEvent(const StylusKeyEvent(keyCode: 604, action: 'up'));
      expect(current, isA<Eraser>());
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(current, same(pen));
      ctrl.dispose();
    });

    test('601 double-click toggles Lasso and restores previous pen; 600 single-click is no-op', () {
      Tool current = Pen.fountainPen();
      final pen = current;
      final ctrl = LenovoStylusButtonController(
        getCurrentTool: () => current,
        setCurrentTool: (t) => current = t,
        isActivelyDrawing: () => false,
        createEraser: () => Eraser(size: 10),
        getLassoTool: () => Select.currentSelect,
        getFallbackPen: () => pen,
      );

      // Single click 600 -> no-op
      ctrl.handleKeyEvent(const StylusKeyEvent(keyCode: 600, action: 'down'));
      ctrl.handleKeyEvent(const StylusKeyEvent(keyCode: 600, action: 'up'));
      expect(current, same(pen));

      // Double click 601 -> switches to Lasso
      ctrl.handleKeyEvent(const StylusKeyEvent(keyCode: 601, action: 'down'));
      ctrl.handleKeyEvent(const StylusKeyEvent(keyCode: 601, action: 'up'));
      expect(current, isA<Select>());

      // Second double click 601 -> restores pen
      ctrl.handleKeyEvent(const StylusKeyEvent(keyCode: 601, action: 'down'));
      ctrl.handleKeyEvent(const StylusKeyEvent(keyCode: 601, action: 'up'));
      expect(current, same(pen));
      ctrl.dispose();
    });
  });
}
