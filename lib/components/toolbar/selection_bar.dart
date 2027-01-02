import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/theming/adaptive_icon.dart';
import 'package:saber/i18n/evoru_extra_strings.dart';
import 'package:saber/i18n/strings.g.dart';

class SelectionBar extends StatelessWidget {
  final VoidCallback? copySelection;
  final VoidCallback duplicateSelection;
  final VoidCallback deleteSelection;
  final bool isResizeMode;
  final VoidCallback? toggleResizeMode;

  const new({
    super.key,
    this.copySelection,
    required this.duplicateSelection,
    required this.deleteSelection,
    this.isResizeMode = false,
    this.toggleResizeMode,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    return Row(
      mainAxisAlignment: .center,
      children: [
        if (toggleResizeMode != null)
          IconButton(
            onPressed: toggleResizeMode,
            style: TextButton.styleFrom(
              foregroundColor: isResizeMode
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.secondary,
              backgroundColor: isResizeMode
                  ? colorScheme.primaryContainer
                  : Colors.transparent,
              shape: const CircleBorder(),
            ),
            tooltip: t.evoru.editor.resizeTooltip,
            icon: const Icon(Icons.open_in_full),
          ),
        if (copySelection != null)
          IconButton(
            onPressed: copySelection,
            style: TextButton.styleFrom(
              foregroundColor: colorScheme.secondary,
              backgroundColor: Colors.transparent,
              shape: const CircleBorder(),
            ),
            tooltip: EvoruExtraStrings.copy,
            icon: const AdaptiveIcon(
              icon: Icons.content_copy_rounded,
              cupertinoIcon: CupertinoIcons.doc_on_doc,
            ),
          ),
        IconButton(
          onPressed: duplicateSelection,
          style: TextButton.styleFrom(
            foregroundColor: colorScheme.secondary,
            backgroundColor: Colors.transparent,
            shape: const CircleBorder(),
          ),
          tooltip: t.editor.selectionBar.duplicate,
          icon: const AdaptiveIcon(
            icon: Icons.control_point_duplicate_rounded,
            cupertinoIcon: CupertinoIcons.plus_square_on_square,
          ),
        ),
        IconButton(
          onPressed: deleteSelection,
          style: TextButton.styleFrom(
            foregroundColor: colorScheme.secondary,
            backgroundColor: Colors.transparent,
            shape: const CircleBorder(),
          ),
          tooltip: t.editor.selectionBar.delete,
          icon: const AdaptiveIcon(
            icon: Icons.delete,
            cupertinoIcon: CupertinoIcons.delete,
          ),
        ),
      ],
    );
  }
}
