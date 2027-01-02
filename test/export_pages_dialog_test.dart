import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/toolbar/export_pages_dialog.dart';
import 'package:saber/i18n/evoru_extra_strings.dart';
import 'package:saber/i18n/strings.g.dart';

void main() {
  group('Export filename sanitization & naming', () {
    test('removes invalid path characters and trims whitespace', () {
      expect(
        sanitizeExportFileName('  Matemática / 2026: *Unidad? "1" <A>|  ', 'Fallback'),
        'Matemática  2026 Unidad 1 A',
      );
    });

    test('falls back to notebook name when empty or only invalid chars', () {
      expect(sanitizeExportFileName('   ', 'Fisica'), 'Fisica');
      expect(sanitizeExportFileName('/\\:*?"<>|', 'Quimica'), 'Quimica');
      expect(sanitizeExportFileName('', ''), 'Evoru');
    });

    test('builds single and multi-file output names', () {
      expect(
        buildExportFileName(
          baseName: 'Apuntes',
          extension: 'pdf',
          isSingleOutput: true,
        ),
        'Apuntes.pdf',
      );
      expect(
        buildExportFileName(
          baseName: 'Apuntes',
          extension: 'pdf',
          isSingleOutput: false,
          pageNumber: 3,
        ),
        'Apuntes_p3.pdf',
      );
      expect(
        buildExportFileName(
          baseName: 'Apuntes',
          extension: 'png',
          isSingleOutput: true,
          pageNumber: 1,
        ),
        'Apuntes.png',
      );
      expect(
        buildExportFileName(
          baseName: 'Apuntes',
          extension: 'png',
          isSingleOutput: false,
          pageNumber: 2,
        ),
        'Apuntes_p2.png',
      );
    });
  });

  group('ExportPagesDialog merge-selected switch logic', () {
    testWidgets(
      'PDF mode: switch appears with default false at >=2 pages and resets when <2',
      (tester) async {
        ExportPagesSelection? result;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    result = await showExportPagesDialog(
                      context: context,
                      totalPages: 4,
                      isPdfMode: true,
                      initialFileName: 'Cuaderno',
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        // Initially mergeAll is ON, merge-selected switch is hidden
        expect(find.text(t.evoru.exportPdf.mergeSelectedInOnePdf), findsNothing);

        // Turn OFF "Merge all pages into one PDF"
        await tester.tap(find.text(t.evoru.exportPdf.mergeAllInOnePdf));
        await tester.pumpAndSettle();

        // 0 pages selected -> switch hidden
        expect(find.text(t.evoru.exportPdf.mergeSelectedInOnePdf), findsNothing);

        // Select page 1 -> still hidden (only 1 page)
        await tester.tap(find.text('1'));
        await tester.pumpAndSettle();
        expect(find.text(t.evoru.exportPdf.mergeSelectedInOnePdf), findsNothing);

        // Select page 3 -> switch appears with default false
        await tester.tap(find.text('3'));
        await tester.pumpAndSettle();
        final mergeSelectedFinder = find.widgetWithText(
          SwitchListTile,
          t.evoru.exportPdf.mergeSelectedInOnePdf,
        );
        expect(mergeSelectedFinder, findsOneWidget);
        expect(tester.widget<SwitchListTile>(mergeSelectedFinder).value, isFalse);

        // Turn switch ON
        await tester.tap(mergeSelectedFinder);
        await tester.pumpAndSettle();
        expect(tester.widget<SwitchListTile>(mergeSelectedFinder).value, isTrue);

        // Unselect page 3 -> drops to 1 page -> switch hides & resets to false
        await tester.tap(find.text('3'));
        await tester.pumpAndSettle();
        expect(mergeSelectedFinder, findsNothing);

        // Re-select page 3 -> switch reappears reset to false
        await tester.tap(find.text('3'));
        await tester.pumpAndSettle();
        expect(tester.widget<SwitchListTile>(mergeSelectedFinder).value, isFalse);

        // Edit filename with invalid characters and export
        await tester.enterText(find.byType(TextField), '  Resumen/2026*  ');
        await tester.tap(find.text(t.evoru.exportPdf.exportButton));
        await tester.pumpAndSettle();

        expect(result, isNotNull);
        expect(result!.mergeAll, isFalse);
        expect(result!.mergeSelectedInOnePdf, isFalse);
        expect(result!.selectedIndices, [0, 2]);
        expect(result!.fileName, 'Resumen2026');
      },
    );

    testWidgets(
      'Images mode: hides PDF merge switch and shows combined-PNG switch at >=2 pages',
      (tester) async {
        ExportPagesSelection? result;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    result = await showExportPagesDialog(
                      context: context,
                      totalPages: 3,
                      isPdfMode: false,
                      initialFileName: 'Notas',
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('2'));
        await tester.tap(find.text('1'));
        await tester.pumpAndSettle();

        // PDF merge toggle must NEVER appear in Image (PNG) export mode.
        expect(find.text(t.evoru.exportPdf.mergeSelectedInOnePdf), findsNothing);
        expect(find.text(t.evoru.exportPdf.mergeAllInOnePdf), findsNothing);

        final mergeImageFinder = find.widgetWithText(
          SwitchListTile,
          EvoruExtraStrings.mergeSelectedInOneImage,
        );
        expect(mergeImageFinder, findsOneWidget);
        expect(tester.widget<SwitchListTile>(mergeImageFinder).value, isFalse);

        await tester.tap(mergeImageFinder);
        await tester.pumpAndSettle();

        await tester.tap(find.text(t.evoru.exportPdf.exportButton));
        await tester.pumpAndSettle();

        expect(result, isNotNull);
        expect(result!.mergeSelectedInOnePdf, isFalse);
        expect(result!.mergeSelectedInOneImage, isTrue);
        expect(result!.selectedIndices, [0, 1]);
        expect(result!.fileName, 'Notas');
      },
    );
  });
}
