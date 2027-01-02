import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/theming/adaptive_alert_dialog.dart';
import 'package:saber/components/theming/saber_theme.dart';
import 'package:saber/data/file_manager/trash_service.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/i18n/evoru_extra_strings.dart';
import 'package:saber/i18n/strings.g.dart';

class TrashPage extends StatefulWidget {
  const new({super.key});

  @override
  State<TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends State<TrashPage> {
  @override
  void initState() {
    super.initState();
    unawaited(TrashService.instance.reload());
  }

  void _showTimedSnackBar(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    final controller = messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 3),
      ),
    );
    final timer = Timer(const Duration(seconds: 3), () {
      controller.close();
    });
    controller.closed.then((_) => timer.cancel());
  }

  Future<void> _confirmEmptyTrash(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AdaptiveAlertDialog(
        title: Text(t.evoru.trash.emptyConfirmTitle),
        content: Text(t.evoru.trash.emptyConfirmBody),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(t.common.cancel),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(t.evoru.trash.emptyConfirmButton),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await TrashService.instance.emptyTrash();
      if (context.mounted) {
        _showTimedSnackBar(context, t.evoru.trash.emptiedSnack);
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
        title: Text(t.evoru.trash.deleteForeverTitle),
        content: Text(t.evoru.trash.deleteForeverBody(name: note.name)),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(t.common.cancel),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(t.evoru.trash.deleteForeverButton),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await TrashService.instance.permanentlyDelete(note.id);
      if (context.mounted) {
        _showTimedSnackBar(
          context,
          t.evoru.trash.deletedForeverSnack(name: note.name),
        );
      }
    }
  }

  String _localizedFolder(TrashedNote note) {
    if (note.originalFolder.isEmpty || note.originalFolder == '/') {
      return t.evoru.trash.rootFolderName;
    }
    return note.originalFolder.startsWith('/')
        ? note.originalFolder.substring(1)
        : note.originalFolder;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final textTheme = TextTheme.of(context);
    final platform = Theme.of(context).platform;

    return ListenableBuilder(
      listenable: Listenable.merge([
        TrashService.instance,
        stows.trashRetentionDays,
      ]),
      builder: (context, _) {
        final items = TrashService.instance.items;
        final retentionDays = stows.trashRetentionDays.value;
        final retentionBanner = EvoruExtraStrings.trashBanner(retentionDays);
        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsetsDirectional.only(bottom: 8),
                sliver: SliverAppBar(
                  automaticallyImplyLeading: false,
                  collapsedHeight: kToolbarHeight,
                  expandedHeight: platform.isMaterialNative ? 200 : null,
                  pinned: true,
                  backgroundColor: colorScheme.surface,
                  surfaceTintColor: Colors.transparent,
                  scrolledUnderElevation: colorScheme.surface == Colors.black
                      ? 0
                      : 1,
                  flexibleSpace: FlexibleSpaceBar(
                    title: Text(
                      items.isEmpty
                          ? t.evoru.trash.title
                          : t.evoru.trash.titleWithCount(n: items.length),
                      style: TextStyle(color: colorScheme.onSurface),
                    ),
                    centerTitle: false,
                    titlePadding: const EdgeInsetsDirectional.only(
                      start: 16,
                      bottom: 16,
                    ),
                  ),
                  actions: [
                    if (items.isNotEmpty)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: TextButton.icon(
                          onPressed: () => _confirmEmptyTrash(context),
                          icon: Icon(
                            Icons.delete_sweep_rounded,
                            color: colorScheme.error,
                          ),
                          label: Text(
                            t.evoru.trash.emptyAction,
                            style: TextStyle(color: colorScheme.error),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.all(32),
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
                            t.evoru.trash.emptyTitle,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            retentionBanner,
                            textAlign: TextAlign.center,
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 4),
                  sliver: SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colorScheme.outlineVariant),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            retentionDays <= 0
                                ? Icons.all_inclusive_rounded
                                : Icons.schedule_rounded,
                            size: 18,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              retentionBanner,
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SliverSafeArea(
                  top: false,
                  sliver: SliverPadding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      16,
                      8,
                      16,
                      24,
                    ),
                    sliver: SliverList.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final note = items[index];
                        final days = note.daysRemainingFor(retentionDays);
                        final daysLabel = retentionDays <= 0
                            ? EvoruExtraStrings.trashNeverExpires
                            : (days <= 0
                                  ? t.evoru.trash.expiresToday
                                  : (days == 1
                                        ? t.evoru.trash.daysLeftOne
                                        : t.evoru.trash.daysLeftMany(n: days)));
                        final folderText = t.evoru.trash.folderPrefix(
                          folder: _localizedFolder(note),
                        );
                        final subtitleText = note.isFolderEntry
                            ? '$folderText • ${EvoruExtraStrings.trashFolderNotesCount(note.folderNotes.length)} • $daysLabel'
                            : '$folderText • $daysLabel';
                        return Card(
                          elevation: 0,
                          color: colorScheme.surfaceContainerLow,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(color: colorScheme.outlineVariant),
                          ),
                          child: ListTile(
                            contentPadding:
                                const EdgeInsetsDirectional.symmetric(
                                  horizontal: 16,
                                  vertical: 6,
                                ),
                            leading: CircleAvatar(
                              backgroundColor: colorScheme.secondaryContainer,
                              child: Icon(
                                note.isFolderEntry
                                    ? Icons.folder_outlined
                                    : Icons.description_outlined,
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
                              subtitleText,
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
                                  tooltip: t.evoru.trash.restoreTooltip,
                                  icon: Icon(
                                    Icons.restore_from_trash_rounded,
                                    color: colorScheme.primary,
                                  ),
                                  onPressed: () async {
                                    final restored = await TrashService.instance
                                        .restoreNote(note.id);
                                    if (context.mounted && restored != null) {
                                      _showTimedSnackBar(
                                        context,
                                        t.evoru.trash.restoredSnack(
                                          name: note.name,
                                        ),
                                      );
                                    }
                                  },
                                ),
                                IconButton(
                                  tooltip: t.evoru.trash.deleteForeverTooltip,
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
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
