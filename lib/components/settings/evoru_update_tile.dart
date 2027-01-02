import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:saber/components/settings/settings_button.dart';
import 'package:saber/data/evoru_updater.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> showEvoruUpdateDialog(
  BuildContext context, {
  required EvoruReleaseInfo release,
  required bool expectedBetaApk,
  bool allowLaterDismiss = false,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _EvoruUpdateDialog(
      release: release,
      expectedBetaApk: expectedBetaApk,
      allowLaterDismiss: allowLaterDismiss,
    ),
  );
}

class EvoruCheckUpdatesTile extends StatefulWidget {
  const new({super.key});

  @override
  State<EvoruCheckUpdatesTile> createState() => _EvoruCheckUpdatesTileState();
}

class _EvoruCheckUpdatesTileState extends State<EvoruCheckUpdatesTile> {
  var _checking = false;

  Future<void> _checkForUpdates() async {
    if (_checking) return;
    setState(() => _checking = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await EvoruUpdater.checkForUpdate(
        includeBeta: stows.evoruReceiveBetaUpdates.value,
      );
      EvoruUpdater.pendingUpdate.value =
          result.updateAvailable ? result.latestRelease : null;
      if (!mounted) return;
      if (result.updateAvailable && result.latestRelease != null) {
        await showEvoruUpdateDialog(
          context,
          release: result.latestRelease!,
          expectedBetaApk: result.includeBeta,
          allowLaterDismiss: false,
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              t.evoru.settings.upToDate(
                version: EvoruUpdater.installedVersionDisplay,
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(t.evoru.settings.updateCheckError)),
      );
    } finally {
      if (mounted) {
        setState(() => _checking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: stows.evoruReceiveBetaUpdates,
      builder: (context, isBetaPref, _) {
        final effectiveBeta =
            EvoruUpdater.shouldUseBetaChannel(includeBeta: isBetaPref);
        final channelLabel = effectiveBeta
            ? t.evoru.settings.updateChannelBeta
            : t.evoru.settings.updateChannelStable;
        final subtitle = _checking
            ? t.evoru.settings.checkingForUpdates
            : t.evoru.settings.checkForUpdatesSubtitle(
                version: EvoruUpdater.installedVersionDisplay,
                channel: channelLabel,
              );
        return SettingsButton(
          title: t.evoru.settings.checkForUpdatesTitle,
          subtitle: subtitle,
          icon: _checking
              ? Icons.hourglass_top_rounded
              : Icons.system_update_rounded,
          onPressed: _checking ? null : _checkForUpdates,
        );
      },
    );
  }
}

class _EvoruUpdateDialog extends StatefulWidget {
  const new({
    required this.release,
    required this.expectedBetaApk,
    required this.allowLaterDismiss,
  });

  final EvoruReleaseInfo release;
  final bool expectedBetaApk;
  final bool allowLaterDismiss;

  @override
  State<_EvoruUpdateDialog> createState() => _EvoruUpdateDialogState();
}

class _EvoruUpdateDialogState extends State<_EvoruUpdateDialog> {
  var _downloading = false;
  var _installing = false;
  var _receivedBytes = 0;
  var _totalBytes = 0;
  String? _error;
  var _needsPermission = false;
  File? _downloadedFile;
  EvoruDownloadCancelToken? _cancelToken;

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }

  String _formatMb(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

  Future<void> _startDownloadAndInstall() async {
    if (!Platform.isAndroid) {
      final url = Uri.tryParse(widget.release.htmlUrl);
      if (url != null) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      }
      if (mounted) Navigator.of(context).pop();
      return;
    }

    // If we already downloaded the APK and the user just returned from granting permission:
    if (_downloadedFile != null && _downloadedFile!.existsSync()) {
      await _triggerInstall(_downloadedFile!);
      return;
    }

    final token = EvoruDownloadCancelToken();
    setState(() {
      _downloading = true;
      _error = null;
      _needsPermission = false;
      _receivedBytes = 0;
      _totalBytes = widget.release.apkAsset.size;
      _cancelToken = token;
    });

    try {
      final file = await EvoruUpdater.downloadApk(
        widget.release,
        cancelToken: token,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _receivedBytes = received;
            _totalBytes = total;
          });
        },
      );
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _downloadedFile = file;
      });
      await _triggerInstall(file);
    } on EvoruDownloadCancelledException {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _error = t.evoru.settings.updateDownloadCancelled;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _error = t.evoru.settings.updateDownloadError(error: e.toString());
      });
    }
  }

  Future<void> _triggerInstall(File apkFile) async {
    if (_installing) return;
    _installing = true;
    try {
      final canInstall = await EvoruUpdater.canRequestPackageInstalls();
      if (!mounted) return;
      if (!canInstall) {
        setState(() {
          _needsPermission = true;
        });
        await EvoruUpdater.openInstallPermissionSettings();
        return;
      }
      setState(() => _needsPermission = false);
      await EvoruUpdater.installApk(apkFile.path);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = t.evoru.settings.updateDownloadError(error: e.toString());
      });
    } finally {
      _installing = false;
    }
  }

  void _cancelOrClose() {
    if (_downloading) {
      _cancelToken?.cancel();
    } else {
      if (widget.allowLaterDismiss) {
        stows.evoruLastDismissedUpdateTag.value = widget.release.tagName;
      }
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final textTheme = TextTheme.of(context);
    final sizeMb = _formatMb(widget.release.apkAsset.size);
    final progress = (_totalBytes > 0)
        ? (_receivedBytes / _totalBytes).clamp(0.0, 1.0)
        : null;
    final percent = progress != null ? (progress * 100).round() : 0;

    return PopScope(
      canPop: !_downloading,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _downloading) {
          _cancelToken?.cancel();
        } else if (didPop && widget.allowLaterDismiss && !_downloading) {
          stows.evoruLastDismissedUpdateTag.value = widget.release.tagName;
        }
      },
      child: AlertDialog(
      title: Row(
        children: [
          Expanded(
            child: Text(
              '${t.evoru.settings.updateAvailableTitle} — v${widget.release.version.normalized}',
            ),
          ),
          if (widget.release.prerelease) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: colorScheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'BETA',
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.onTertiaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.evoru.settings.updateSizeLabel(size: sizeMb),
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              if (widget.expectedBetaApk && !widget.release.apkAsset.isBetaApk) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 20,
                        color: colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          t.evoru.settings.updateMissingBetaApkWarning,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onErrorContainer,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (widget.release.body.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  widget.release.body,
                  style: textTheme.bodyMedium,
                ),
              ],
              if (_downloading) ...[
                const SizedBox(height: 16),
                Text(
                  t.evoru.settings.updateDownloading,
                  style: textTheme.labelMedium,
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(value: progress),
                const SizedBox(height: 6),
                Text(
                  t.evoru.settings.updateDownloadProgress(
                    downloaded: _formatMb(_receivedBytes),
                    total: _formatMb(_totalBytes > 0 ? _totalBytes : widget.release.apkAsset.size),
                    percent: percent,
                  ),
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (_needsPermission) ...[
                const SizedBox(height: 12),
                Text(
                  t.evoru.settings.updatePermissionNeeded,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _cancelOrClose,
          child: Text(
            _downloading
                ? t.evoru.settings.updateCancel
                : (widget.allowLaterDismiss
                    ? t.evoru.settings.updateLater
                    : t.evoru.settings.updateClose),
          ),
        ),
        if (_needsPermission && _downloadedFile != null)
          TextButton(
            onPressed: () async {
              try {
                await EvoruUpdater.openInstallPermissionSettings();
              } catch (_) {}
            },
            child: Text(t.evoru.settings.updateOpenSettings),
          ),
        if (!_downloading)
          FilledButton(
            onPressed: _startDownloadAndInstall,
            child: Text(
              _downloadedFile != null
                  ? t.evoru.settings.updateInstallNow
                  : t.evoru.settings.updateDownloadAndInstall,
            ),
          ),
      ],
    ),
    );
  }
}
