import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/theming/adaptive_alert_dialog.dart';
import 'package:saber/data/file_manager/trash_service.dart';

class TrashPage extends StatefulWidget {
  const TrashPage({super.key});

  @override
  State<TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends State<TrashPage> {
  @override
  void initState() {
    super.initState();
    TrashService.instance.ensureLoaded();
  }

  Future<void> _confirmEmptyTrash(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AdaptiveAlertDialog(
        title: const Text('Vaciar papelera'),
        content: const Text(
          'Se eliminarán definitivamente todas las notas de la papelera local. Esta acción no se puede deshacer.',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Vaciar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await TrashService.instance.emptyTrash();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Papelera vaciada')),
        );
      }
    }
  }

  Future<void> _confirmPermanentDelete(
    BuildContext context,
    TrashedNote note,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AdaptiveAlertDialog(
        title: const Text('Borrar definitivamente'),
        content: Text(
          '¿Eliminar "${note.name}" de forma permanente? Esta acción no se puede deshacer.',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await TrashService.instance.permanentlyDelete(note.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('"${note.name}" eliminada definitivamente')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final textTheme = TextTheme.of(context);

    return ListenableBuilder(
      listenable: TrashService.instance,
      builder: (context, _) {
        final items = TrashService.instance.items;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              items.isEmpty ? 'Papelera' : 'Papelera (${items.length})',
            ),
            actions: [
              if (items.isNotEmpty)
                TextButton.icon(
                  onPressed: () => _confirmEmptyTrash(context),
                  icon: Icon(
                    Icons.delete_sweep_rounded,
                    color: colorScheme.error,
                  ),
                  label: Text(
                    'Vaciar papelera',
                    style: TextStyle(color: colorScheme.error),
                  ),
                ),
            ],
          ),
          body: items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 64,
                          color: colorScheme.onSurfaceVariant.withValues(
                            alpha: 0.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'La papelera está vacía',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Las notas eliminadas se conservan 30 días antes de borrarse automáticamente.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final note = items[index];
                    final days = note.daysRemaining;
                    final daysLabel = days <= 0
                        ? 'Expira hoy'
                        : (days == 1
                              ? 'Queda 1 día'
                              : 'Quedan $days días');
                    return Card(
                      elevation: 0,
                      color: colorScheme.surfaceContainerLow,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: colorScheme.outlineVariant),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: colorScheme.secondaryContainer,
                          child: Icon(
                            Icons.description_outlined,
                            color: colorScheme.onSecondaryContainer,
                          ),
                        ),
                        title: Text(
                          note.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          'Carpeta: ${note.displayFolder} • $daysLabel',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Restaurar',
                              icon: Icon(
                                Icons.restore_from_trash_rounded,
                                color: colorScheme.primary,
                              ),
                              onPressed: () async {
                                final restored = await TrashService.instance
                                    .restoreNote(note.id);
                                if (context.mounted && restored != null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        '"${note.name}" restaurada',
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                            IconButton(
                              tooltip: 'Borrar definitivamente',
                              icon: Icon(
                                Icons.delete_forever_rounded,
                                color: colorScheme.error,
                              ),
                              onPressed: () =>
                                  _confirmPermanentDelete(context, note),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
