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

  @override
  Widget build(BuildContext context) {
    final service = DriveBackupService.instance;
    final colorScheme = ColorScheme.of(context);
    final textTheme = TextTheme.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([
        service,
        stows.driveBackupWifiOnly,
        stows.driveBackupLastSuccessIso,
        stows.driveBackupUserEmail,
      ]),
      builder: (context, _) {
        final email = service.signedInEmail;
        final isSignedIn = email != null;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Card(
            elevation: 0,
            color: colorScheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.cloud_done_outlined, color: colorScheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Copia de seguridad con Google Drive',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (service.sessionExpired) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'La sesión de Google venció. Tocá "Iniciar sesión con Google" para reconectar.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (isSignedIn) ...[
                    Row(
                      children: [
                        Icon(
                          Icons.account_circle,
                          size: 18,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            email,
                            style: textTheme.bodyMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton(
                          onPressed: service.isBusy ? null : service.signOut,
                          child: const Text('Cerrar sesión'),
                        ),
                      ],
                    ),
                    if (service.sessionExpired)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: FilledButton.icon(
                          onPressed: service.isBusy ? null : service.signIn,
                          icon: const Icon(Icons.login),
                          label: const Text('Iniciar sesión con Google'),
                        ),
                      ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: service.isBusy
                              ? null
                              : () async {
                                  final res = await service.backupAll(
                                    interactive: true,
                                  );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(res.message)),
                                    );
                                  }
                                },
                          icon: const Icon(Icons.backup),
                          label: const Text('Respaldar ahora'),
                        ),
                        OutlinedButton.icon(
                          onPressed: service.isBusy
                              ? null
                              : () async {
                                  final res = await service.restoreAll();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(res.message)),
                                    );
                                  }
                                },
                          icon: const Icon(Icons.cloud_download_outlined),
                          label: const Text('Restaurar desde Drive'),
                        ),
                      ],
                    ),
                  ] else ...[
                    Text(
                      'Guardá tus cuadernos (.sbn2) en la carpeta SaberM11_Backup sin duplicados.',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: service.isBusy ? null : service.signIn,
                      icon: const Icon(Icons.login),
                      label: const Text('Iniciar sesión con Google'),
                    ),
                  ],
                  if (service.isBusy) ...[
                    const SizedBox(height: 12),
                    LinearProgressIndicator(value: service.progress),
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
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text('Respaldar solo con Wi-Fi'),
                    value: stows.driveBackupWifiOnly.value,
                    onChanged: (value) {
                      stows.driveBackupWifiOnly.value = value;
                    },
                  ),
                  Text(
                    _formatLastBackup(stows.driveBackupLastSuccessIso.value),
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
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
