import 'package:file_picker/file_picker.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/navbar/bottom_navbar.dart';
import 'package:saber/components/theming/saber_theme.dart';
import 'package:saber/data/editor/sdocx_importer.dart';
import 'package:saber/data/editor/sdocx_reader.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/routes.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:saber/pages/editor/editor.dart';

class NewNoteButton extends StatefulWidget {
  const new({super.key, required this.cupertino, this.path});

  final bool cupertino;
  final String? path;

  @override
  State<NewNoteButton> createState() => _NewNoteButtonState();
}

class _NewNoteButtonState extends State<NewNoteButton> {
  final ValueNotifier<bool> isDialOpen = ValueNotifier(false);

  @override
  void dispose() {
    isDialOpen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const materialBorderRadius = BorderRadius.all(.circular(16));
    return SpeedDial(
      spacing: 3,
      mini: true,
      openCloseDial: isDialOpen,
      childPadding: const .all(5),
      spaceBetweenChildren: 4,
      switchLabelPosition: Directionality.of(context) == .rtl,
      shape: widget.cupertino
          ? const CircleBorder()
          : const RoundedRectangleBorder(borderRadius: materialBorderRadius),
      dialRoot: (context, open, toggleChildren) {
        final platform = Theme.of(context).platform;
        return GlassyContainer(
          height: 56,
          borderRadius: platform.isCupertino ? null : materialBorderRadius,
          child: AspectRatio(
            aspectRatio: 1,
            child: IconButton(
              onPressed: toggleChildren,
              tooltip: t.home.tooltips.newNote,
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(
                padding: .zero,
                shape: platform.isCupertino
                    ? const CircleBorder()
                    : const RoundedRectangleBorder(
                        borderRadius: materialBorderRadius,
                      ),
              ),
              icon: const Center(child: Icon(Icons.add)),
            ),
          ),
        );
      },
      children: [
        SpeedDialChild(
          child: const Icon(Icons.menu_book),
          label: t.evoru.notebook.newNotebookTitle,
          onTap: () async {
            final controller = TextEditingController();
            final name = await showDialog<String>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(t.evoru.notebook.newNotebookTitle),
                content: TextField(
                  controller: controller,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: t.evoru.notebook.newNotebookHint,
                    border: const OutlineInputBorder(),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(t.common.cancel),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
                    child: Text(t.evoru.notebook.create),
                  ),
                ],
              ),
            );
            controller.dispose();
            if (name == null || name.isEmpty || !context.mounted) return;
            final safeName = name.replaceAll('/', '_').replaceAll('\\', '_');
            final nbPath = '${widget.path ?? ''}/📓 $safeName';
            context.push(RoutePaths.editFilePath(nbPath));
          },
        ),
        SpeedDialChild(
          child: const Icon(Icons.create),
          label: t.home.create.newNote,
          onTap: () async {
            if (widget.path == null) {
              context.push(RoutePaths.edit);
            } else {
              final newFilePath = await FileManager.newFilePath(
                '${widget.path}/',
              );
              if (!context.mounted) return;
              context.push(RoutePaths.editFilePath(newFilePath));
            }
          },
        ),
        SpeedDialChild(
          child: const Icon(Icons.note_add),
          label: t.home.create.importNote,
          onTap: () async {
            final file = await FilePicker.pickFile(type: FileType.any);
            if (file == null) return;

            final filePath = file.path;
            final fileName = file.name;
            if (filePath == null) return;

            final lowerPath = filePath.toLowerCase();
            final lowerName = fileName.toLowerCase();
            final isSdocx =
                lowerPath.endsWith('.sdocx') || lowerName.endsWith('.sdocx');

            if (isSdocx) {
              try {
                final path = await FileManager.importFile(
                  filePath,
                  '${widget.path ?? ''}/',
                  extension: '.sdocx',
                );
                if (path == null) return;
                if (!context.mounted) return;

                context.push(RoutePaths.editFilePath(path));
              } on SdocxImportException catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(SdocxImporter.localizedErrorMessage(e.error)),
                    ),
                  );
                }
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        SdocxImporter.localizedErrorMessage(
                          SdocxImportError.corrupted,
                        ),
                      ),
                    ),
                  );
                }
              }
            } else if (lowerPath.endsWith('.sbn') ||
                lowerPath.endsWith('.sbn2') ||
                lowerPath.endsWith('.sba') ||
                lowerName.endsWith('.sbn') ||
                lowerName.endsWith('.sbn2') ||
                lowerName.endsWith('.sba')) {
              final ext = lowerName.endsWith('.sba') || lowerPath.endsWith('.sba')
                  ? '.sba'
                  : lowerName.endsWith('.sbn') || lowerPath.endsWith('.sbn')
                  ? '.sbn'
                  : '.sbn2';
              final path = await FileManager.importFile(
                filePath,
                '${widget.path ?? ''}/',
                extension: ext,
              );
              if (path == null) return;
              if (!context.mounted) return;

              context.push(RoutePaths.editFilePath(path));
            } else if (lowerPath.endsWith('.pdf') ||
                lowerName.endsWith('.pdf')) {
              if (!Editor.canRasterPdf) return;
              if (!mounted) return;

              final fileNameWithoutExtension =
                  fileName.toLowerCase().endsWith('.pdf')
                  ? fileName.substring(0, fileName.length - '.pdf'.length)
                  : fileName;
              final sbnFilePath =
                  await FileManager.suffixFilePathToMakeItUnique(
                    '${widget.path ?? ''}/$fileNameWithoutExtension',
                  );
              if (!context.mounted) return;

              context.push(RoutePaths.editImportPdf(sbnFilePath, filePath));
            } else {
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(t.home.invalidFormat)));
              }
              return;
            }
          },
        ),
      ],
    );
  }
}
