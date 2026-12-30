import 'package:material_ui/material_ui.dart';
import 'package:saber/i18n/strings.g.dart';

class ExportPagesSelection {
  const ExportPagesSelection({
    required this.mergeAll,
    required this.selectedIndices,
  });

  /// True when exporting all pages merged into a single PDF.
  final bool mergeAll;

  /// 0-based page indices sorted in ascending order.
  final List<int> selectedIndices;
}

/// Shows a modal dialog with numbered page circles (`1..totalPages`).
///
/// - In PDF mode (`isPdfMode: true`): starts with a "Merge all pages into one PDF"
///   switch enabled (`true`) and circles collapsed. Turning the switch off reveals
///   all numbered circles unselected by default so the user can pick exact pages.
/// - In Image mode (`isPdfMode: false`): omits the merge switch and immediately
///   shows all numbered circles unselected by default.
Future<ExportPagesSelection?> showExportPagesDialog({
  required BuildContext context,
  required int totalPages,
  required bool isPdfMode,
}) {
  if (totalPages <= 0) return Future.value(null);
  return showDialog<ExportPagesSelection>(
    context: context,
    builder: (ctx) => _ExportPagesDialog(
      totalPages: totalPages,
      isPdfMode: isPdfMode,
    ),
  );
}

class _ExportPagesDialog extends StatefulWidget {
  const _ExportPagesDialog({
    required this.totalPages,
    required this.isPdfMode,
  });

  final int totalPages;
  final bool isPdfMode;

  @override
  State<_ExportPagesDialog> createState() => _ExportPagesDialogState();
}

class _ExportPagesDialogState extends State<_ExportPagesDialog> {
  late bool _mergeAll;
  final Set<int> _selectedPages = <int>{};

  @override
  void initState() {
    super.initState();
    _mergeAll = widget.isPdfMode;
  }

  void _togglePage(int pageIndex) {
    setState(() {
      if (_selectedPages.contains(pageIndex)) {
        _selectedPages.remove(pageIndex);
      } else {
        _selectedPages.add(pageIndex);
      }
    });
  }

  bool get _canExport => _mergeAll || _selectedPages.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final showCircles = !widget.isPdfMode || !_mergeAll;

    return AlertDialog(
      title: Text(
        widget.isPdfMode
            ? t.evoru.exportPdf.title
            : t.evoru.exportPdf.titleImages,
      ),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.evoru.exportPdf.pageCount(n: widget.totalPages),
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (widget.isPdfMode) ...[
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t.evoru.exportPdf.mergeAllInOnePdf),
                value: _mergeAll,
                onChanged: (value) {
                  setState(() {
                    _mergeAll = value;
                  });
                },
              ),
            ],
            if (showCircles) ...[
              const SizedBox(height: 8),
              Text(
                t.evoru.exportPdf.selectPagesHint,
                style: textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (int i = 0; i < widget.totalPages; i++)
                        _PageNumberCircle(
                          pageNumber: i + 1,
                          selected: _selectedPages.contains(i),
                          onTap: () => _togglePage(i),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(t.common.cancel),
        ),
        FilledButton(
          onPressed: _canExport
              ? () {
                  final sorted = _selectedPages.toList()..sort();
                  Navigator.of(context).pop(
                    ExportPagesSelection(
                      mergeAll: _mergeAll,
                      selectedIndices: sorted,
                    ),
                  );
                }
              : null,
          child: Text(t.evoru.exportPdf.exportButton),
        ),
      ],
    );
  }
}

class _PageNumberCircle extends StatelessWidget {
  const _PageNumberCircle({
    required this.pageNumber,
    required this.selected,
    required this.onTap,
  });

  final int pageNumber;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    return Material(
      color: selected ? colorScheme.primary : Colors.transparent,
      shape: CircleBorder(
        side: BorderSide(
          color: selected ? colorScheme.primary : colorScheme.outlineVariant,
          width: 1.5,
        ),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: Text(
              '$pageNumber',
              style: TextStyle(
                fontSize: 15,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? colorScheme.onPrimary : colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
