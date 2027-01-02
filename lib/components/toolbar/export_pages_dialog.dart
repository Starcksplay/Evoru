import 'package:material_ui/material_ui.dart';
import 'package:saber/i18n/evoru_extra_strings.dart';
import 'package:saber/i18n/strings.g.dart';

final _invalidFileNameChars = RegExp(r'[/\\:*?"<>|\x00-\x1F]');

/// Sanitizes an export file name by removing invalid path/control characters
/// (`/ \ : * ? " < > |`, control chars), trimming whitespace and trailing dots,
/// and rejecting dot-only names (`.` / `..`).
/// Falls back to [fallback] (also sanitized), or `'Evoru'` if both are empty.
String sanitizeExportFileName(String raw, String fallback) {
  String clean(String input) {
    final stripped = input
        .replaceAll(_invalidFileNameChars, '')
        .trim()
        .replaceAll(RegExp(r'\.+$'), '')
        .trim();
    if (stripped.isEmpty || stripped == '.' || stripped == '..') return '';
    return stripped;
  }

  final cleaned = clean(raw);
  if (cleaned.isNotEmpty) return cleaned;
  final cleanFallback = clean(fallback);
  return cleanFallback.isNotEmpty ? cleanFallback : 'Evoru';
}

/// Builds the output filename for an exported PDF or image file.
///
/// - Single merged PDF (`isSingleOutput: true`): `<name>.pdf`
/// - Multiple separate files (`isSingleOutput: false`, `pageNumber != null`):
///   `<name>_p<pageNumber>.<ext>`
/// - Single image (`isSingleOutput: true`): `<name>.<ext>`
String buildExportFileName({
  required String baseName,
  required String extension,
  required bool isSingleOutput,
  int? pageNumber,
}) {
  final cleanExt = extension.startsWith('.') ? extension.substring(1) : extension;
  if (isSingleOutput || pageNumber == null) {
    return '$baseName.$cleanExt';
  }
  return '${baseName}_p$pageNumber.$cleanExt';
}

class ExportPagesSelection {
  const new({
    required this.mergeAll,
    required this.selectedIndices,
    required this.fileName,
    this.mergeSelectedInOnePdf = false,
    this.mergeSelectedInOneImage = false,
  });

  /// True when exporting all pages merged into a single PDF.
  final bool mergeAll;

  /// 0-based page indices sorted in ascending order.
  final List<int> selectedIndices;

  /// Sanitized base file name without extension.
  final String fileName;

  /// True when the user enabled "Merge selected pages into one PDF"
  /// (only available when >= 2 pages are selected in circle mode).
  final bool mergeSelectedInOnePdf;

  /// True when the user enabled "Combine selected pages into one PNG image"
  /// (only available in image mode when >= 2 pages are selected).
  final bool mergeSelectedInOneImage;
}

/// Shows a modal dialog with an editable file name and numbered page circles (`1..totalPages`).
///
/// - In PDF mode (`isPdfMode: true`): starts with a "Merge all pages into one PDF"
///   switch enabled (`true`) and circles collapsed. Turning the switch off reveals
///   all numbered circles unselected by default so the user can pick exact pages,
///   plus a "Merge selected pages into one PDF" switch when `>= 2` pages are picked.
/// - In Image mode (`isPdfMode: false`): omits all PDF switches and immediately
///   shows all numbered circles unselected by default, plus a "Combine pages into
///   one PNG image" switch when `>= 2` pages are picked.
Future<ExportPagesSelection?> showExportPagesDialog({
  required BuildContext context,
  required int totalPages,
  required bool isPdfMode,
  String initialFileName = '',
}) {
  if (totalPages <= 0) return Future.value(null);
  return showDialog<ExportPagesSelection>(
    context: context,
    builder: (ctx) => ExportPagesDialog(
      totalPages: totalPages,
      isPdfMode: isPdfMode,
      initialFileName: initialFileName,
    ),
  );
}

@visibleForTesting
class ExportPagesDialog extends StatefulWidget {
  const new({
    super.key,
    required this.totalPages,
    required this.isPdfMode,
    this.initialFileName = '',
  });

  final int totalPages;
  final bool isPdfMode;
  final String initialFileName;

  @override
  State<ExportPagesDialog> createState() => _ExportPagesDialogState();
}

class _ExportPagesDialogState extends State<ExportPagesDialog> {
  late bool _mergeAll;
  var _mergeSelectedInOnePdf = false;
  var _mergeSelectedInOneImage = false;
  final _selectedPages = <int>{};
  late final TextEditingController _fileNameController;

  @override
  void initState() {
    super.initState();
    _mergeAll = widget.isPdfMode;
    _fileNameController = TextEditingController(text: widget.initialFileName);
  }

  @override
  void dispose() {
    _fileNameController.dispose();
    super.dispose();
  }

  void _togglePage(int pageIndex) {
    setState(() {
      if (_selectedPages.contains(pageIndex)) {
        _selectedPages.remove(pageIndex);
      } else {
        _selectedPages.add(pageIndex);
      }
      if (_selectedPages.length < 2) {
        _mergeSelectedInOnePdf = false;
        _mergeSelectedInOneImage = false;
      }
    });
  }

  bool get _canExport => _mergeAll || _selectedPages.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final showCircles = !widget.isPdfMode || !_mergeAll;
    final showMergeSelectedSwitch = showCircles && _selectedPages.length >= 2;

    return AlertDialog(
      title: Text(
        widget.isPdfMode
            ? t.evoru.exportPdf.title
            : t.evoru.exportPdf.titleImages,
      ),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _fileNameController,
                decoration: InputDecoration(
                  labelText: t.evoru.exportPdf.fileNameLabel,
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 12),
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
                      if (_mergeAll) {
                        _mergeSelectedInOnePdf = false;
                      }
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
                  constraints: const BoxConstraints(maxHeight: 220),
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
                if (showMergeSelectedSwitch) ...[
                  if (widget.isPdfMode) ...[
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(t.evoru.exportPdf.mergeSelectedInOnePdf),
                      value: _mergeSelectedInOnePdf,
                      onChanged: (value) {
                        setState(() {
                          _mergeSelectedInOnePdf = value;
                          if (value) _mergeSelectedInOneImage = false;
                        });
                      },
                    ),
                  ] else ...[
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(EvoruExtraStrings.mergeSelectedInOneImage),
                      value: _mergeSelectedInOneImage,
                      onChanged: (value) {
                        setState(() {
                          _mergeSelectedInOneImage = value;
                          if (value) _mergeSelectedInOnePdf = false;
                        });
                      },
                    ),
                  ],
                ],
              ],
            ],
          ),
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
                  final sanitizedName = sanitizeExportFileName(
                    _fileNameController.text,
                    widget.initialFileName,
                  );
                  Navigator.of(context).pop(
                    ExportPagesSelection(
                      mergeAll: _mergeAll,
                      selectedIndices: sorted,
                      fileName: sanitizedName,
                      mergeSelectedInOnePdf:
                          showMergeSelectedSwitch &&
                          widget.isPdfMode &&
                          _mergeSelectedInOnePdf,
                      mergeSelectedInOneImage:
                          showMergeSelectedSwitch &&
                          !widget.isPdfMode &&
                          _mergeSelectedInOneImage,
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
  const new({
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
