import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/data/drive/drive_backup_service.dart';
import 'package:saber/data/prefs.dart';

class GoogleDriveBackupCard extends StatelessWidget {
  const GoogleDriveBackupCard({super.key});

  String _formatLastBackup(String iso) {
    if (iso.isEmpty) return 'Último respaldo: nunca';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return 'Último respaldo: nunca';
    return 'Último respaldo: ${DateFormat('dd/MM/yyyy HH:mm').format(dt)}';
  }

  String _initials(String? name, String email) {
    final source = (name != null && name.trim().isNotEmpty) ? name.trim() : email;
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

    return ListenableBuilder(
      listenable: Listenable.merge([
        service,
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

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Card(
            elevation: 0,
            color: colorScheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.cloud_done_rounded,
                          color: colorScheme.onPrimaryContainer,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Copia de seguridad con Google Drive',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Carpeta Evoru_Backup • Incremental por MD5',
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
                      padding: const EdgeInsets.all(12),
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
                              'La sesión de Google venció. Tocá "Reconectar" para seguir respaldando.',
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.6,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: colorScheme.primaryContainer,
                            foregroundImage: (photoUrl != null &&
                                    photoUrl.isNotEmpty)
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
                                      padding: const EdgeInsets.symmetric(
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
                                            ? 'Vencida'
                                            : 'Conectado',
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
                            tooltip: 'Cerrar sesión',
                            onPressed: service.isBusy ? null : service.signOut,
                            icon: const Icon(Icons.logout_rounded, size: 20),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (service.sessionExpired) ...[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: service.isBusy ? null : service.signIn,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Reconectar con Google'),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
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
                            icon: const Icon(Icons.backup_rounded, size: 18),
                            label: const Text('Respaldar ahora'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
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
                            icon: const Icon(
                              Icons.cloud_download_outlined,
                              size: 18,
                            ),
                            label: const Text('Restaurar'),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Text(
                      'Iniciá sesión con tu cuenta de Google para respaldar tus cuadernos automáticamente sin duplicados.',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: service.isBusy ? null : service.signIn,
                        icon: const Icon(Icons.login_rounded),
                        label: const Text('Iniciar sesión con Google'),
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
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text('Respaldar solo con Wi-Fi'),
                    value: stows.driveBackupWifiOnly.value,
                    onChanged: (value) {
                      stows.driveBackupWifiOnly.value = value;
                    },
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text(
                      'Enviar también a la papelera de Drive al borrar',
                    ),
                    value: stows.driveTrashOnLocalDelete.value,
                    onChanged: (value) {
                      stows.driveTrashOnLocalDelete.value = value;
                    },
                  ),
                  Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _formatLastBackup(
                          stows.driveBackupLastSuccessIso.value,
                        ),
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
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
