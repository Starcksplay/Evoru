import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/toolbar/editor_bottom_sheet.dart';
import 'package:saber/components/toolbar/export_pages_dialog.dart';
import 'package:saber/data/editor/editor_core_info.dart';
import 'package:saber/data/editor/editor_exporter.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/file_manager/file_manager.dart';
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

  group('Beta.34 Commit C QA fixes (#2 PNG share sheet, #3 Stitched PNG, #12 i18n)', () {
    test('#3 EditorExporter.computeStitchedDimensions caps height safely for long notebooks', () {
      // 20 A4 pages (1000x1400 each = 28000px raw height) must stay <= 8192px tall.
      final dims = EditorExporter.computeStitchedDimensions(
        List.filled(20, const Size(1000, 1400)),
        maxWidth: 2000,
        maxTotalHeight: 8192,
      );
      expect(dims.height, lessThanOrEqualTo(8192));
      expect(dims.width, greaterThan(0));
      expect(dims.scale, lessThan(1.0));

      // 2 small pages stitch vertically at high quality.
      final dims2 = EditorExporter.computeStitchedDimensions(
        const [Size(200, 300), Size(200, 300)],
        maxWidth: 600,
        maxTotalHeight: 4000,
      );
      expect(dims2.width, 400);
      expect(dims2.height, 1200);
      expect(dims2.scale, 2.0);
    });

    testWidgets('#3 EditorExporter.exportPagesAsStitchedPngBytes stacks pages vertically into one valid PNG', (tester) async {
      final p1 = EditorPage(size: const Size(200, 260));
      final p2 = EditorPage(size: const Size(200, 260));
      p1.editableShapesController.addShape(
        EditableLine(
          id: 'stitch_1',
          start: const Offset(20, 40),
          end: const Offset(180, 40),
          color: Colors.black,
          strokeWidth: 3,
        ),
      );
      p2.editableShapesController.addShape(
        EditableLine(
          id: 'stitch_2',
          start: const Offset(20, 200),
          end: const Offset(180, 200),
          color: Colors.blue,
          strokeWidth: 3,
        ),
      );
      final coreInfo = EditorCoreInfo(filePath: '/stitch_test')
        ..pages = [p1, p2];

      final bytes = await tester.runAsync(
        () => EditorExporter.exportPagesAsStitchedPngBytes(
          coreInfo: coreInfo,
          pageIndices: const [0, 1],
          maxWidth: 400,
          maxTotalHeight: 2000,
        ),
      );

      expect(bytes, isNotNull);
      expect(bytes!.length, greaterThan(100));
      expect(bytes.sublist(0, 8), equals([137, 80, 78, 71, 13, 10, 26, 10]));

      // Verify decoded stitched PNG height is 2x single page height.
      final decodedSize = await tester.runAsync(() async {
        final buf = await ui.ImmutableBuffer.fromUint8List(bytes);
        final desc = await ui.ImageDescriptor.encoded(buf);
        try {
          return Size(desc.width.toDouble(), desc.height.toDouble());
        } finally {
          desc.dispose();
          buf.dispose();
        }
      });
      expect(decodedSize, const Size(400, 1040));
    });

    testWidgets('#2 & #3 ExportPagesDialog exposes combined-PNG toggle and FileManager.exportFile forwards shareImage', (tester) async {
      ExportPagesSelection? result;
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () async {
                    result = await showExportPagesDialog(
                      context: context,
                      totalPages: 3,
                      isPdfMode: false,
                      initialFileName: 'Notes',
                    );
                  },
                  child: const Text('OpenDialog'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('OpenDialog'));
      await tester.pumpAndSettle();

      // Select pages 1 and 2 to reveal combined-PNG switch
      await tester.tap(find.text('1'));
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();

      expect(find.text(EvoruExtraStrings.mergeSelectedInOneImage), findsOneWidget);
      await tester.tap(find.text(EvoruExtraStrings.mergeSelectedInOneImage));
      await tester.pumpAndSettle();

      await tester.tap(find.text(t.evoru.exportPdf.exportButton));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.selectedIndices, [0, 1]);
      expect(result!.mergeSelectedInOneImage, isTrue);
      expect(result!.mergeSelectedInOnePdf, isFalse);

      // Verify FileManager.exportFile shareImage path
      bool? capturedShareImage;
      String? capturedName;
      FileManager.debugExportInterceptor =
          (name, bytes, {required isImage, required shareImage}) async {
            capturedName = name;
            capturedShareImage = shareImage;
            return true;
          };
      try {
        final ctx = tester.element(find.text('OpenDialog'));
        final ok = await FileManager.exportFile(
          'Notes.png',
          Uint8List.fromList([137, 80, 78, 71]),
          isImage: true,
          shareImage: true,
          context: ctx,
        );
        expect(ok, isTrue);
        expect(capturedName, 'Notes.png');
        expect(capturedShareImage, isTrue);
      } finally {
        FileManager.debugExportInterceptor = null;
      }
    });

    test('#12 EvoruExtraStrings & slang Trash/Export labels resolve cleanly in es, en, and he', () async {
      final prevLocale = LocaleSettings.currentLocale;
      try {
        // Spanish
        await LocaleSettings.setLocale(AppLocale.es);
        expect(EvoruExtraStrings.trashRetentionTitle, 'Retención de la papelera');
        expect(EvoruExtraStrings.trashRetentionOption(0), 'Nunca');
        expect(EvoruExtraStrings.trashRetentionSubtitle(14), contains('14 días'));
        expect(EvoruExtraStrings.trashBanner(30), contains('30 días'));
        expect(EvoruExtraStrings.exportMenuTitle, 'Exportar');
        expect(EvoruExtraStrings.mergeSelectedInOneImage, contains('PNG'));
        expect(t.evoru.trash.daysLeftMany(n: 5), contains('5'));

        // English
        await LocaleSettings.setLocale(AppLocale.en);
        expect(EvoruExtraStrings.trashRetentionTitle, 'Trash retention');
        expect(EvoruExtraStrings.trashRetentionOption(0), 'Never');
        expect(EvoruExtraStrings.trashRetentionSubtitle(14), contains('14 days'));
        expect(EvoruExtraStrings.trashBanner(0), contains('disabled'));
        expect(EvoruExtraStrings.exportMenuTitle, 'Export');
        expect(EvoruExtraStrings.mergeSelectedInOneImage, contains('PNG'));
        expect(t.evoru.trash.daysLeftMany(n: 5), contains('5'));

        // Hebrew
        await LocaleSettings.setLocale(AppLocale.he);
        expect(EvoruExtraStrings.trashRetentionTitle, 'שמירת פריטים באשפה');
        expect(EvoruExtraStrings.trashRetentionOption(0), 'לעולם לא');
        expect(EvoruExtraStrings.trashRetentionOption(7), contains('7'));
        expect(EvoruExtraStrings.trashRetentionSubtitle(30), contains('30'));
        expect(EvoruExtraStrings.trashBanner(30), contains('30'));
        expect(EvoruExtraStrings.trashNeverExpires, 'ללא תפוגה');
        expect(EvoruExtraStrings.exportMenuTitle, 'ייצוא');
        expect(EvoruExtraStrings.mergeSelectedInOneImage, contains('PNG'));
        expect(EvoruExtraStrings.imageLock, 'נעילה');
        expect(EvoruExtraStrings.imageUnlock, 'ביטול נעילה');
        expect(t.evoru.trash.daysLeftMany(n: 5), contains('5'));
      } finally {
        await LocaleSettings.setLocale(prevLocale);
      }
    });
  });
}
