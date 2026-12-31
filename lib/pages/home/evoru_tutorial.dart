import 'dart:async';

import 'package:flutter/material.dart';
import 'package:saber/data/drive/drive_backup_service.dart';
import 'package:saber/data/evoru_tutorial_logic.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/i18n/strings.g.dart';

/// Mini welcome tutorial for Evoru v1.1.0.
///
/// Shown once on app open (see [evoruShouldShowTutorial]) and reopenable
/// from Settings. Layout uses directional padding/alignment and [Wrap]
/// so it mirrors correctly in RTL locales (he, ar, fa).
class EvoruTutorialPage extends StatefulWidget {
  const EvoruTutorialPage({super.key});

  @override
  State<EvoruTutorialPage> createState() => _EvoruTutorialPageState();
}

class _EvoruTutorialPageState extends State<EvoruTutorialPage> {
  final _pageController = PageController();
  int _page = 0;
  static const _pageCount = 4;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _markSeen() {
    stows.evoruOnboardingVersionSeen.value = evoruTutorialSeenValue();
  }

  void _finish() {
    _markSeen();
    if (mounted) Navigator.of(context).pop();
  }

  void _finishWithSignIn() {
    _markSeen();
    if (mounted) Navigator.of(context).pop();
    // Real existing login flow: Google Drive backup sign-in.
    unawaited(DriveBackupService.instance.signIn());
  }

  void _goTo(int page) {
    _pageController.animateToPage(
      page.clamp(0, _pageCount - 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tutorial = t.evoru.tutorial;
    final colorScheme = ColorScheme.of(context);
    final pages = <(IconData, String, String)>[
      (
        Icons.menu_book_rounded,
        tutorial.step1Title,
        tutorial.step1Body,
      ),
      (
        Icons.auto_awesome_rounded,
        tutorial.step2Title,
        tutorial.step2Body,
      ),
      (
        Icons.table_chart_rounded,
        tutorial.step3Title,
        tutorial.step3Body,
      ),
      (
        Icons.cloud_sync_rounded,
        tutorial.step4Title,
        tutorial.step4Body,
      ),
    ];
    final isLast = _page == _pageCount - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.topEnd,
              child: TextButton(
                onPressed: _finish,
                child: Text(tutorial.skip),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pageCount,
                onPageChanged: (page) => setState(() => _page = page),
                itemBuilder: (context, index) {
                  final (icon, title, body) = pages[index];
                  return Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 44,
                          backgroundColor: colorScheme.primaryContainer,
                          child: Icon(
                            icon,
                            size: 44,
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          body,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pageCount; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsetsDirectional.symmetric(
                      horizontal: 4,
                    ),
                    width: i == _page ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: i == _page
                          ? colorScheme.primary
                          : colorScheme.outlineVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 24),
              child: isLast
                  ? Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        FilledButton.icon(
                          onPressed: _finishWithSignIn,
                          icon: const Icon(Icons.login_rounded),
                          label: Text(tutorial.signIn),
                        ),
                        OutlinedButton(
                          onPressed: _finish,
                          child: Text(tutorial.optional),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        if (_page > 0)
                          TextButton(
                            onPressed: () => _goTo(_page - 1),
                            child: Text(tutorial.back),
                          )
                        else
                          const SizedBox(width: 72),
                        const Spacer(),
                        FilledButton(
                          onPressed: () => _goTo(_page + 1),
                          child: Text(tutorial.next),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
