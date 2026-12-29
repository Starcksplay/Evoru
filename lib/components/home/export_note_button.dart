import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/theming/adaptive_circular_progress_indicator.dart';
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

  Future exportFile(List<String> selectedFiles, bool exportPdf) async {
    setState(() => _currentlyExporting = true);

    final files = <ArchiveFile>[];
    for (final filePath in selectedFiles) {
      final coreInfo = await EditorCoreInfo.loadFromFilePath(filePath);
      if (!mounted) break;

      final fileNameWithoutExtension = coreInfo.filePath.substring(
        coreInfo.filePath.lastIndexOf('/') + 1,
      );

      if (exportPdf) {
        List<int>? selectedIndices;
        if (selectedFiles.length == 1) {
          final nonEmptyCount =
              (coreInfo.pages.length > 1 && coreInfo.pages.last.isEmpty)
                  ? coreInfo.pages.length - 1
                  : coreInfo.pages.length;
          if (nonEmptyCount >= 1) {
            final rangeController = TextEditingController(
              text: '1-$nonEmptyCount',
            );
            final choice = await showDialog<List<int>?>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(t.evoru.exportPdf.title),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.evoru.exportPdf.pageCount(n: nonEmptyCount)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: rangeController,
                      decoration: InputDecoration(
                        labelText: t.evoru.exportPdf.pagesHint,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(const <int>[]),
                    child: Text(t.common.cancel),
                  ),
                  FilledButton(
                    onPressed: () {
                      final parsed = _parsePageRange(
                        rangeController.text,
                        nonEmptyCount,
                      );
                      Navigator.of(ctx).pop(parsed);
                    },
                    child: Text(t.evoru.exportPdf.exportButton),
                  ),
                ],
              ),
            );
            rangeController.dispose();
            if (choice == null || choice.isEmpty) {
              if (mounted) setState(() => _currentlyExporting = false);
              return;
            }
            selectedIndices = choice;
          }
        }
        if (!mounted) break;
        final pdfDoc = await EditorExporter.generatePdf(
          coreInfo,
          context,
          selectedPageIndices: selectedIndices,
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
    if (selectedFiles.length == 1) {
      await FileManager.exportFile(
        files.single.name,
        files.single.content,
        context: context,
      );
    } else if (selectedFiles.length > 1) {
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

    setState(() => _currentlyExporting = false);
  }

  List<int> _parsePageRange(String input, int maxPages) {
    final result = <int>{};
    for (final rawPart in input.split(',')) {
      final part = rawPart.trim();
      if (part.isEmpty) continue;
      if (part.contains('-')) {
        final bounds = part.split('-');
        final start = int.tryParse(bounds[0].trim());
        final end = bounds.length > 1 ? int.tryParse(bounds[1].trim()) : null;
        if (start != null && end != null) {
          final a = start.clamp(1, maxPages);
          final b = end.clamp(1, maxPages);
          for (int i = math.min(a, b); i <= math.max(a, b); i++) {
            result.add(i - 1);
          }
        }
      } else {
        final single = int.tryParse(part);
        if (single != null && single >= 1 && single <= maxPages) {
          result.add(single - 1);
        }
      }
    }
    final list = result.toList()..sort();
    return list.isEmpty ? List.generate(maxPages, (i) => i) : list;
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
