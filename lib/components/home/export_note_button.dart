import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/theming/adaptive_circular_progress_indicator.dart';
import 'package:saber/components/toolbar/export_pages_dialog.dart';
import 'package:saber/data/editor/editor_core_info.dart';
import 'package:saber/data/editor/editor_exporter.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/i18n/strings.g.dart';

class ExportNoteButton extends StatefulWidget {
  const new({super.key, required this.selectedFiles});

  final List<String> selectedFiles;

  @override
  State<ExportNoteButton> createState() => _ExportNoteButtonState();
}

class _ExportNoteButtonState extends State<ExportNoteButton> {
  final ValueNotifier<bool> isDialOpen = ValueNotifier(false);
  var _currentlyExporting = false;

  @override
  void dispose() {
    isDialOpen.dispose();
    super.dispose();
  }

  Future exportFile(List<String> selectedFiles, bool exportPdf) async {
    if (_currentlyExporting) return;
    final filesSnapshot = List<String>.of(selectedFiles);
    setState(() => _currentlyExporting = true);

    try {
      final files = <ArchiveFile>[];
      for (final filePath in filesSnapshot) {
        final coreInfo = await EditorCoreInfo.loadFromFilePath(filePath);
        if (!mounted) return;

        final fileNameWithoutExtension = coreInfo.filePath.substring(
          coreInfo.filePath.lastIndexOf('/') + 1,
        );

        if (exportPdf) {
          if (filesSnapshot.length == 1 && coreInfo.pages.isNotEmpty) {
            final selection = await showExportPagesDialog(
              context: context,
              totalPages: coreInfo.pages.length,
              isPdfMode: true,
              initialFileName: fileNameWithoutExtension,
            );
            if (selection == null ||
                (!selection.mergeAll && selection.selectedIndices.isEmpty)) {
              return;
            }
            if (!mounted) return;
            if (selection.mergeAll || selection.mergeSelectedInOnePdf) {
              final pdfDoc = await EditorExporter.generatePdf(
                coreInfo,
                context,
                selectedPageIndices:
                    selection.mergeAll ? null : selection.selectedIndices,
              );
              final pdfBytes = await pdfDoc.save();
              if (!mounted) return;
              await FileManager.exportFile(
                buildExportFileName(
                  baseName: selection.fileName,
                  extension: 'pdf',
                  isSingleOutput: true,
                ),
                pdfBytes,
                context: context,
              );
            } else {
              for (final pageIndex in selection.selectedIndices) {
                if (!mounted) return;
                final pdfDoc = await EditorExporter.generatePdf(
                  coreInfo,
                  context,
                  selectedPageIndices: [pageIndex],
                );
                final pdfBytes = await pdfDoc.save();
                if (!mounted) return;
                await FileManager.exportFile(
                  buildExportFileName(
                    baseName: selection.fileName,
                    extension: 'pdf',
                    isSingleOutput: false,
                    pageNumber: pageIndex + 1,
                  ),
                  pdfBytes,
                  context: context,
                );
              }
            }
            return;
          }
          if (!mounted) return;
          final pdfDoc = await EditorExporter.generatePdf(
            coreInfo,
            context,
          );
          final pdfBytes = await pdfDoc.save();
          files.add(
            ArchiveFile(
              '$fileNameWithoutExtension.pdf',
              pdfBytes.length,
              pdfBytes,
            ),
          );
        } else {
          final sba = await coreInfo.saveToSba(currentPageIndex: null);
          files.add(
            ArchiveFile('$fileNameWithoutExtension.sba', sba.length, sba),
          );
        }
      }

      if (!mounted) return;
      if (filesSnapshot.length == 1 && files.isNotEmpty) {
        await FileManager.exportFile(
          files.single.name,
          files.single.content,
          context: context,
        );
      } else if (filesSnapshot.length > 1 && files.isNotEmpty) {
        final archive = Archive();
        for (final archiveFile in files) {
          archive.addFile(archiveFile);
        }
        await FileManager.exportFile(
          '${files.first.name}.zip',
          Uint8List.fromList(ZipEncoder().encode(archive)),
          context: context,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _currentlyExporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SpeedDial(
      spacing: 3,
      mini: true,
      openCloseDial: isDialOpen,
      childPadding: const .all(5),
      spaceBetweenChildren: 4,
      switchLabelPosition: Directionality.of(context) == .rtl,
      dialRoot: (context, open, toggleChildren) {
        return _currentlyExporting
            ? AdaptiveCircularProgressIndicator.textStyled()
            : IconButton(
                padding: .zero,
                tooltip: t.home.tooltips.exportNote,
                onPressed: toggleChildren,
                icon: const Icon(Icons.share),
              );
      },
      children: [
        SpeedDialChild(
          child: const Icon(CupertinoIcons.doc_text),
          label: 'PDF',
          onTap: () => exportFile(widget.selectedFiles, true),
        ),
        SpeedDialChild(
          child: const Icon(Icons.note),
          label: 'SBA',
          onTap: () => exportFile(widget.selectedFiles, false),
        ),
      ],
    );
  }
}
