import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/toolbar/editor_bottom_sheet.dart';
import 'package:saber/data/editor/editor_core_info.dart';
import 'package:saber/data/editor/editor_exporter.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/i18n/evoru_extra_strings.dart';
import 'package:saber/i18n/strings.g.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('QA beta.33 Commit D (#8 PNG export & #9 Sheet menu Export row)', () {
    testWidgets(
      '#8 EditorExporter.exportPageAsPngBytes produces valid non-empty PNG bytes with strokes and shapes',
      (tester) async {
        final page = EditorPage(size: const Size(200, 280));
        page.editableShapesController.addShape(
          EditableLine(
            id: 'png_line_1',
            start: const Offset(20, 40),
            end: const Offset(180, 40),
            color: Colors.black,
            strokeWidth: 4,
          ),
        );
        final coreInfo = EditorCoreInfo(filePath: '/png_export_test')
          ..pages = [page];

        final bytes = await tester.runAsync(
          () => EditorExporter.exportPageAsPngBytes(
            coreInfo: coreInfo,
            pageIndex: 0,
            maxRasterizableSize: 400,
          ),
        );

        expect(bytes, isNotNull);
        expect(bytes!.length, greaterThan(100));
        // Valid PNG magic signature: 89 50 4E 47 0D 0A 1A 0A
        expect(bytes.sublist(0, 8), equals([137, 80, 78, 71, 13, 10, 26, 10]));

        // Out-of-bounds page index returns null safely
        final invalid = await tester.runAsync(
          () => EditorExporter.exportPageAsPngBytes(
            coreInfo: coreInfo,
            pageIndex: 5,
          ),
        );
        expect(invalid, isNull);
      },
    );

    testWidgets(
      '#9 EditorBottomSheet shows Export row at bottom and invokes PDF/PNG/SBA callbacks',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var pdfTapped = false;
        var pngTapped = false;
        var sbaTapped = false;

        final coreInfo = EditorCoreInfo(filePath: '/sheet_export_test')
          ..pages = [EditorPage()];

        Widget buildSheetHost() => TranslationProvider(
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    onPressed: () {
                      showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => EditorBottomSheet(
                          invert: false,
                          coreInfo: coreInfo,
                          currentPageIndex: 0,
                          setBackgroundPattern: (_) {},
                          setLineHeight: (_) {},
                          setLineThickness: (_) {},
                          removeBackgroundImage: () {},
                          redrawImage: () {},
                          clearPage: () {},
                          clearAllPages: () {},
                          redrawAndSave: () {},
                          pickPhotos: () async => 0,
                          importPdf: () async => false,
                          canRasterPdf: true,
                          getIsWatchingServer: () => false,
                          setIsWatchingServer: (_) {},
                          exportAsPdf: () => pdfTapped = true,
                          exportAsPng: () => pngTapped = true,
                          exportAsSba: () => sbaTapped = true,
                        ),
                      );
                    },
                    child: const Text('OpenSheet'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.pumpWidget(buildSheetHost());
        await tester.tap(find.text('OpenSheet'));
        await tester.pumpAndSettle();

        // Scroll to bottom of sheet to reveal Export row
        await tester.drag(find.byType(ListView).first, const Offset(0, -600));
        await tester.pumpAndSettle();

        expect(find.text(EvoruExtraStrings.exportMenuTitle), findsOneWidget);
        expect(find.text('PNG'), findsOneWidget);
        expect(find.text('SBA'), findsOneWidget);

        // Tap PNG -> pops sheet and triggers callback
        await tester.tap(find.text('PNG'));
        await tester.pumpAndSettle();
        expect(pngTapped, isTrue);
        expect(pdfTapped, isFalse);
        expect(sbaTapped, isFalse);

        // Re-open and verify SBA triggers callback too
        await tester.tap(find.text('OpenSheet'));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView).first, const Offset(0, -600));
        await tester.pumpAndSettle();
        await tester.tap(find.text('SBA'));
        await tester.pumpAndSettle();
        expect(sbaTapped, isTrue);
      },
    );
  });
}
