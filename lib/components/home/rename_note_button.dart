import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/theming/adaptive_alert_dialog.dart';
import 'package:saber/components/theming/adaptive_text_field.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:saber/pages/editor/editor.dart';

class RenameNoteButton extends StatelessWidget {
  const new({
    super.key,
    required this.existingPath,
    required this.unselectNotes,
  });

  final String existingPath;
  final void Function() unselectNotes;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      padding: .zero,
      tooltip: t.home.renameNote.renameNote,
      onPressed: () {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return _RenameNoteDialog(
              existingPath: existingPath,
              unselectNotes: unselectNotes,
            );
          },
        );
      },
      icon: const Icon(Icons.edit_square),
    );
  }
}

class _RenameNoteDialog extends StatefulWidget {
  const new({required this.existingPath, required this.unselectNotes});

  final String existingPath;
  final void Function() unselectNotes;

  @override
  State<_RenameNoteDialog> createState() => _RenameNoteDialogState();
}

class _RenameNoteDialogState extends State<_RenameNoteDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  /// The parent folder of the note being renamed,
  /// including the trailing slash.
  late final parentFolder = widget.existingPath.substring(
    0,
    widget.existingPath.lastIndexOf('/') + 1,
  );
  late final oldName = widget.existingPath.substring(
    widget.existingPath.lastIndexOf('/') + 1,
  );

  String? validateNoteName(String? noteName) {
    if (noteName == null) return t.home.renameNote.noteNameEmpty;
    final error = FileManager.validateFilename(noteName);
    if (error != null) return error;
    if (noteName != oldName && doesFileExist(noteName)) {
      return t.home.renameNote.noteNameExists;
    }
    return null;
  }

  bool doesFileExist(String noteName) {
    return FileManager.doesFileExist('$parentFolder$noteName${Editor.extension}') ||
        FileManager.doesFileExist('$parentFolder$noteName${Editor.extensionOldJson}');
  }

  Future renameNote(String newName) async {
    final ext = FileManager.doesFileExist(
            widget.existingPath + Editor.extensionOldJson) &&
        !FileManager.doesFileExist(widget.existingPath + Editor.extension)
        ? Editor.extensionOldJson
        : Editor.extension;
    await FileManager.moveFile(
      widget.existingPath + ext,
      newName + ext,
    );
  }

  var _busy = false;

  @override
  void initState() {
    super.initState();
    _controller.text = oldName;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AdaptiveAlertDialog(
      title: Text(t.home.renameNote.renameNote),
      content: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: AdaptiveTextField(
          controller: _controller,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.done,
          focusOrder: const NumericFocusOrder(1),
          placeholder: t.home.renameNote.noteName,
          prefixIcon: const Icon(Icons.edit_square),
          validator: validateNoteName,
        ),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: Text(t.common.cancel),
        ),
        CupertinoDialogAction(
          onPressed: _busy
              ? null
              : () async {
                  if (!_formKey.currentState!.validate()) return;
                  setState(() => _busy = true);
                  try {
                    if (_controller.text != oldName) {
                      await renameNote(_controller.text);
                    }
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                    widget.unselectNotes();
                  } finally {
                    if (mounted) setState(() => _busy = false);
                  }
                },
          child: Text(t.home.renameNote.rename),
        ),
      ],
    );
  }
}
