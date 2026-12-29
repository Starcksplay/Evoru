import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/theming/adaptive_icon.dart';
import 'package:saber/data/drive/drive_backup_service.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/routes.dart';
import 'package:saber/i18n/strings.g.dart';

class const SyncingButton({super.key}) extends HookWidget {
  /// Kept for backward compatibility with legacy tests.
  static final filesTransferred = ValueNotifier(0);

  /// Whether to force the button to look tappable (for screenshots/tests).
  @visibleForTesting
  static var debugForceButtonActive = false;

  Future<void> _handlePressed(BuildContext context) async {
    final service = DriveBackupService.instance;
    if (service.isBusy) return;

    // Sin sesión o con sesión expirada -> abrir Ajustes (donde está Google Drive)
    if (!service.isSignedIn || service.sessionExpired) {
      context.go(HomeRoutes.routes.last.path);
      return;
    }

    // Conectado (al día o reintento tras error) -> sincronización manual inmediata
    final res = await service.backupAll(interactive: true);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(res.message),
          duration: const Duration(seconds: 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final service = DriveBackupService.instance;
    useListenable(service);
    useListenable(stows.driveBackupUserEmail);
    useListenable(stows.showTopSyncButton);
    useListenable(stows.locale);

    if (!stows.showTopSyncButton.value && !debugForceButtonActive) {
      return const SizedBox.shrink();
    }

    final colorScheme = ColorScheme.of(context);
    final isSignedIn = service.isSignedIn || debugForceButtonActive;
    final isBusy = service.isBusy;
    final hasError = service.hasError;

    final String tooltip;
    if (isBusy) {
      tooltip = (service.statusMessage != null &&
              service.statusMessage!.isNotEmpty)
          ? service.statusMessage!
          : t.evoru.drive.msgPreparingBackup;
    } else if (!isSignedIn) {
      tooltip = t.evoru.drive.signInButton;
    } else if (service.sessionExpired) {
      tooltip = t.evoru.drive.sessionExpiredBanner;
    } else if (hasError) {
      tooltip = (service.statusMessage != null &&
              service.statusMessage!.isNotEmpty)
          ? service.statusMessage!
          : t.evoru.drive.msgBackupConnectionError;
    } else {
      tooltip = t.evoru.drive.backupNowButton;
    }

    final Color? iconColor;
    final Widget iconWidget;
    if (isBusy) {
      iconColor = colorScheme.primary;
      iconWidget = const AdaptiveIcon(
        icon: Icons.sync,
        cupertinoIcon: CupertinoIcons.arrow_2_circlepath,
      );
    } else if (!isSignedIn) {
      iconColor = null;
      iconWidget = const Opacity(
        opacity: 0.65,
        child: AdaptiveIcon(
          icon: Icons.cloud_off_rounded,
          cupertinoIcon: CupertinoIcons.cloud,
        ),
      );
    } else if (hasError) {
      iconColor = colorScheme.error;
      iconWidget = const AdaptiveIcon(
        icon: Icons.sync_problem_rounded,
        cupertinoIcon: CupertinoIcons.exclamationmark_triangle,
      );
    } else {
      iconColor = colorScheme.primary;
      iconWidget = const AdaptiveIcon(
        icon: Icons.cloud_done_rounded,
        cupertinoIcon: CupertinoIcons.cloud_upload,
      );
    }

    return IconButton(
      tooltip: tooltip,
      color: iconColor,
      onPressed: () => _handlePressed(context),
      padding: const .all(4),
      constraints: const BoxConstraints(
        minWidth: kMinInteractiveDimension,
        minHeight: kMinInteractiveDimension,
      ),
      icon: Stack(
        alignment: .center,
        children: [
          Positioned.fill(
            child: AnimatedOpacity(
              opacity: isBusy ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: _AnimatedCircularProgressIndicator(
                duration: const Duration(milliseconds: 200),
                percentage: isBusy ? service.progress : 0.0,
              ),
            ),
          ),
          Padding(
            padding: const .all(4),
            child: AspectRatio(
              aspectRatio: 1,
              child: iconWidget,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedCircularProgressIndicator extends ImplicitlyAnimatedWidget {
  const new({required super.duration, required this.percentage});

  final double? percentage;

  @override
  ImplicitlyAnimatedWidgetState<ImplicitlyAnimatedWidget> createState() =>
      _AnimatedCircularProgressIndicatorState();
}

class _AnimatedCircularProgressIndicatorState
    extends AnimatedWidgetBaseState<_AnimatedCircularProgressIndicator> {
  Tween<double>? _valueTween;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _valueTween = visitor(
      _valueTween,
      widget.percentage ?? 0.0,
      (dynamic value) => Tween<double>(begin: (value ?? 0.0) as double),
    ) as Tween<double>?;
  }

  @override
  Widget build(BuildContext context) {
    double? percentage = _valueTween?.evaluate(animation);
    if (percentage == 0 && widget.percentage == null) {
      percentage = null;
    }
    return CircularProgressIndicator(
      semanticsLabel: 'Syncing progress',
      strokeWidth: 2.5,
      value: percentage,
    );
  }
}
