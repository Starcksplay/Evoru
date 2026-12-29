import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/theming/adaptive_alert_dialog.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/file_manager/trash_service.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:saber/pages/editor/editor.dart';

class DeleteNoteButton extends StatelessWidget {
  const new({
    super.key,
    required this.filesToDelete,
    required this.unselectNotes,
  });

  final List<String> filesToDelete;
  final void Function() unselectNotes;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      padding: EdgeInsets.zero,
      tooltip: t.home.deleteNote,
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        final trashedNotes = await showDialog<List<TrashedNote>>(
          context: context,
          builder: (context) => _DeleteNoteDialog(
            filesToDelete: List<String>.from(filesToDelete),
            unselectNotes: unselectNotes,
          ),
        );
        if (trashedNotes != null && trashedNotes.isNotEmpty) {
          final label = trashedNotes.length == 1
              ? '"${trashedNotes.first.name}" movida a la papelera'
              : '${trashedNotes.length} notas movidas a la papelera';
          messenger.clearSnackBars();
          messenger.showSnackBar(
            SnackBar(
              content: Text(label),
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: 'Deshacer',
                onPressed: () async {
                  for (final item in trashedNotes) {
                    await TrashService.instance.restoreNote(item.id);
                  }
                },
              ),
            ),
          );
        }
      },
      icon: const Icon(Icons.delete_outline_rounded),
    );
  }
}

class _DeleteNoteDialog extends StatefulWidget {
  const new({required this.filesToDelete, required this.unselectNotes});

  final List<String> filesToDelete;
  final void Function() unselectNotes;

  @override
  State<_DeleteNoteDialog> createState() => _DeleteNoteDialogState();
}

class _DeleteNoteDialogState extends State<_DeleteNoteDialog> {
  var _busy = false;

  @override
  Widget build(BuildContext context) {
    final count = widget.filesToDelete.length;
    return AdaptiveAlertDialog(
      title: count < 5
          ? Text(
              t.home.deleteNoteDialog.deleteName(
                f: widget.filesToDelete.join(', '),
              ),
            )
          : Text(t.home.deleteNoteDialog.deleteNotes(n: count)),
      content: Text(
        count == 1
            ? 'La nota se moverá a la papelera y podrás restaurarla durante 30 días.'
            : 'Las $count notas se moverán a la papelera y podrás restaurarlas durante 30 días.',
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(t.common.cancel),
        ),
        CupertinoDialogAction(
          onPressed: _busy
              ? null
              : () async {
                  setState(() => _busy = true);
                  final trashed = <TrashedNote>[];
                  for (final String filePath in widget.filesToDelete) {
                    final oldExt = FileManager.doesFileExist(
                      filePath + Editor.extensionOldJson,
                    );
                    final fullRel =
                        filePath +
                        (oldExt ? Editor.extensionOldJson : Editor.extension);
                    final item = await TrashService.instance.moveToTrash(
                      fullRel,
                    );
                    if (item != null) trashed.add(item);
                  }
                  widget.unselectNotes();
                  if (context.mounted) Navigator.of(context).pop(trashed);
                },
          isDestructiveAction: true,
          child: Text(t.home.deleteNoteDialog.delete),
        ),
      ],
    );
  }
}
