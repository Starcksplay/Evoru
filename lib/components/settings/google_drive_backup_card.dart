import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/theming/saber_theme.dart';
import 'package:saber/data/drive/drive_backup_service.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/i18n/strings.g.dart';

class GoogleDriveBackupCard extends StatelessWidget {
  const GoogleDriveBackupCard({super.key});

  String _formatLastBackup(String iso) {
    if (iso.isEmpty) return t.evoru.drive.lastBackupNever;
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return t.evoru.drive.lastBackupNever;
    return t.evoru.drive.lastBackupAt(
      date: DateFormat('dd/MM/yyyy HH:mm').format(dt),
    );
  }

  String _initials(String? name, String email) {
    final source = (name != null && name.trim().isNotEmpty)
        ? name.trim()
        : email;
    if (source.isEmpty) return 'G';
    final parts = source.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return source[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final service = DriveBackupService.instance;
    final colorScheme = ColorScheme.of(context);
    final textTheme = TextTheme.of(context);
    final platform = Theme.of(context).platform;
    final isCupertino = platform.isCupertino;
    final isYaru = platform == TargetPlatform.linux;

    final cardRadius = isCupertino ? 14.0 : (isYaru ? 10.0 : 20.0);
    final innerRadius = isCupertino ? 10.0 : (isYaru ? 8.0 : 14.0);
    final buttonRadius = isCupertino ? 10.0 : (isYaru ? 6.0 : 12.0);
    final cardPadding = isYaru ? 14.0 : 18.0;
    final borderWidth = isCupertino ? 0.6 : 1.0;

    return ListenableBuilder(
      listenable: Listenable.merge([
        service,
        stows.locale,
        stows.platform,
        stows.driveBackupWifiOnly,
        stows.driveTrashOnLocalDelete,
        stows.driveBackupLastSuccessIso,
        stows.driveBackupUserEmail,
        stows.driveBackupUserName,
        stows.driveBackupUserPhotoUrl,
      ]),
      builder: (context, _) {
        final email = service.signedInEmail;
        final name = service.signedInName;
        final photoUrl = service.signedInPhotoUrl;
        final isSignedIn = email != null;

        final primaryButtonStyle = FilledButton.styleFrom(
          padding: EdgeInsetsDirectional.symmetric(
            vertical: isYaru ? 10 : 12,
            horizontal: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
        );
        final secondaryButtonStyle = OutlinedButton.styleFrom(
          padding: EdgeInsetsDirectional.symmetric(
            vertical: isYaru ? 10 : 12,
            horizontal: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          side: BorderSide(
            color: isCupertino
                ? colorScheme.primary.withValues(alpha: 0.45)
                : colorScheme.outline,
            width: borderWidth,
          ),
        );

        return Padding(
          padding: EdgeInsetsDirectional.symmetric(
            horizontal: isCupertino ? 16 : (isYaru ? 14 : 16),
            vertical: isYaru ? 8 : 10,
          ),
          child: Card(
            elevation: 0,
            color: isCupertino
                ? colorScheme.surfaceContainerLowest
                : (isYaru
                      ? colorScheme.surfaceContainer
                      : colorScheme.surfaceContainerLow),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(cardRadius),
              side: BorderSide(
                color: colorScheme.outlineVariant.withValues(
                  alpha: isCupertino ? 0.55 : 1.0,
                ),
                width: borderWidth,
              ),
            ),
            child: Padding(
              padding: EdgeInsetsDirectional.all(cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsetsDirectional.all(isYaru ? 7 : 8),
                        decoration: BoxDecoration(
                          color: isCupertino
                              ? colorScheme.primary.withValues(alpha: 0.14)
                              : colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(innerRadius),
                        ),
                        child: Icon(
                          isCupertino
                              ? CupertinoIcons.cloud_upload_fill
                              : Icons.cloud_done_rounded,
                          color: isCupertino
                              ? colorScheme.primary
                              : colorScheme.onPrimaryContainer,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.evoru.drive.title,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              t.evoru.drive.subtitle,
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (service.sessionExpired) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsetsDirectional.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 18,
                            color: colorScheme.onErrorContainer,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              t.evoru.drive.sessionExpiredBanner,
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onErrorContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (isSignedIn) ...[
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(innerRadius),
                        border: Border.all(
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.6,
                          ),
                          width: borderWidth,
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: colorScheme.primaryContainer,
                            foregroundImage:
                                (photoUrl != null && photoUrl.isNotEmpty)
                                ? NetworkImage(photoUrl)
                                : null,
                            onForegroundImageError:
                                (photoUrl != null && photoUrl.isNotEmpty)
                                ? (_, _) {}
                                : null,
                            child: Text(
                              _initials(name, email),
                              style: textTheme.titleSmall?.copyWith(
                                color: colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        (name != null && name.isNotEmpty)
                                            ? name
                                            : email,
                                        style: textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding:
                                          const EdgeInsetsDirectional.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                      decoration: BoxDecoration(
                                        color: service.sessionExpired
                                            ? colorScheme.errorContainer
                                            : Colors.green.withValues(
                                                alpha: 0.16,
                                              ),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        service.sessionExpired
                                            ? t.evoru.drive.statusExpired
                                            : t.evoru.drive.statusConnected,
                                        style: textTheme.labelSmall?.copyWith(
                                          color: service.sessionExpired
                                              ? colorScheme.onErrorContainer
                                              : Colors.green.shade700,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (name != null && name.isNotEmpty)
                                  Text(
                                    email,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: t.evoru.drive.signOutTooltip,
                            onPressed: service.isBusy ? null : service.signOut,
                            icon: Icon(
                              isCupertino
                                  ? CupertinoIcons.square_arrow_right
                                  : Icons.logout_rounded,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (service.sessionExpired) ...[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: primaryButtonStyle,
                          onPressed: service.isBusy ? null : service.signIn,
                          icon: Icon(
                            isCupertino
                                ? CupertinoIcons.refresh
                                : Icons.refresh_rounded,
                          ),
                          label: Text(t.evoru.drive.reconnectButton),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: primaryButtonStyle,
                            onPressed: service.isBusy
                                ? null
                                : () async {
                                    final res = await service.backupAll(
                                      interactive: true,
                                    );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text(res.message),
                                            ),
                                          );
                                    }
                                  },
                            icon: Icon(
                              isCupertino
                                  ? CupertinoIcons.cloud_upload
                                  : Icons.backup_rounded,
                              size: 18,
                            ),
                            label: Text(
                              t.evoru.drive.backupNowButton,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: secondaryButtonStyle,
                            onPressed: service.isBusy
                                ? null
                                : () async {
                                    final res = await service.restoreAll();
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text(res.message),
                                            ),
                                          );
                                    }
                                  },
                            icon: Icon(
                              isCupertino
                                  ? CupertinoIcons.cloud_download
                                  : Icons.cloud_download_outlined,
                              size: 18,
                            ),
                            label: Text(
                              t.evoru.drive.restoreButton,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Text(
                      t.evoru.drive.signInDescription,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: primaryButtonStyle,
                        onPressed: service.isBusy ? null : service.signIn,
                        icon: Icon(
                          isCupertino
                              ? CupertinoIcons.person_crop_circle_badge_plus
                              : Icons.login_rounded,
                        ),
                        label: Text(t.evoru.drive.signInButton),
                      ),
                    ),
                  ],
                  if (service.isBusy) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(value: service.progress),
                    ),
                  ],
                  if (service.statusMessage != null &&
                      service.statusMessage!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      service.statusMessage!,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  const Divider(height: 16),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsetsDirectional.zero,
                    dense: true,
                    title: Text(t.evoru.drive.wifiOnlySwitch),
                    value: stows.driveBackupWifiOnly.value,
                    onChanged: (value) {
                      stows.driveBackupWifiOnly.value = value;
                    },
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsetsDirectional.zero,
                    dense: true,
                    title: Text(t.evoru.drive.trashOnDeleteSwitch),
                    value: stows.driveTrashOnLocalDelete.value,
                    onChanged: (value) {
                      stows.driveTrashOnLocalDelete.value = value;
                    },
                  ),
                  Row(
                    children: [
                      Icon(
                        isCupertino
                            ? CupertinoIcons.clock
                            : Icons.schedule_rounded,
                        size: 14,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _formatLastBackup(
                            stows.driveBackupLastSuccessIso.value,
                          ),
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
