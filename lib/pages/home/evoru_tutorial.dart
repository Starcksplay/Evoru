import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:saber/data/drive/drive_backup_service.dart';
import 'package:saber/data/evoru_tutorial_logic.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/i18n/strings.g.dart';

/// Mini welcome tutorial for Evoru v1.1.0.
///
/// Shown automatically only the very first time (see
/// [evoruShouldShowTutorial]) and reopenable from Settings. Every exit
/// path — Skip, the final buttons, and the Android back button/gesture
/// (via [PopScope]) — marks it as seen so it never reappears on its own.
/// Layout uses directional padding/alignment and [Wrap] so it mirrors
/// correctly in RTL locales (he, ar, fa).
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

  void _markSeen(EvoruTutorialExit exit) {
    stows.evoruOnboardingVersionSeen.value =
        evoruTutorialSeenValueAfter(exit);
  }

  void _finish() {
    _markSeen(EvoruTutorialExit.skip);
    if (mounted) Navigator.of(context).pop();
  }

  void _finishWithSignIn() {
    _markSeen(EvoruTutorialExit.signIn);
    if (mounted) Navigator.of(context).pop();
    // Real existing login flow: Google Drive backup sign-in.
    unawaited(DriveBackupService.instance.signIn());
  }

  void _finishOptional() {
    _markSeen(EvoruTutorialExit.optional);
    if (mounted) Navigator.of(context).pop();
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
    final pages = <_TutorialStep>[
      _TutorialStep(
        art: _TutorialArt.gestures,
        title: tutorial.step1Title,
        items: [
          _TutorialItem(
            icon: Icons.touch_app_rounded,
            title: tutorial.step1Item1Title,
            body: tutorial.step1Item1Body,
          ),
          _TutorialItem(
            icon: Icons.gesture_rounded,
            title: tutorial.step1Item2Title,
            body: tutorial.step1Item2Body,
          ),
        ],
      ),
      _TutorialStep(
        art: _TutorialArt.shapes,
        title: tutorial.step2Title,
        items: [
          _TutorialItem(
            icon: Icons.pan_tool_alt_rounded,
            title: tutorial.step2Item1Title,
            body: tutorial.step2Item1Body,
          ),
          _TutorialItem(
            icon: Icons.auto_awesome_rounded,
            title: tutorial.step2Item2Title,
            body: tutorial.step2Item2Body,
          ),
        ],
      ),
      _TutorialStep(
        art: _TutorialArt.customize,
        title: tutorial.step3Title,
        items: [
          _TutorialItem(
            icon: Icons.tune_rounded,
            title: null,
            body: tutorial.step3Body,
          ),
        ],
      ),
      _TutorialStep(
        art: _TutorialArt.sync,
        title: tutorial.step4Title,
        items: [
          _TutorialItem(
            icon: Icons.cloud_sync_rounded,
            title: null,
            body: tutorial.step4Body,
          ),
        ],
      ),
    ];
    final isLast = _page == _pageCount - 1;

    return PopScope(
      // Leaving with the Android back button/gesture also counts as
      // seen: the tutorial must never reappear automatically.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _markSeen(EvoruTutorialExit.systemBack);
      },
      child: Scaffold(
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
                  itemBuilder: (context, index) =>
                      _TutorialStepView(step: pages[index]),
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
                            onPressed: _finishOptional,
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
      ),
    );
  }
}

enum _TutorialArt { gestures, shapes, customize, sync }

class _TutorialItem {
  const _TutorialItem({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String? title;
  final String body;
}

class _TutorialStep {
  const _TutorialStep({
    required this.art,
    required this.title,
    required this.items,
  });

  final _TutorialArt art;
  final String title;
  final List<_TutorialItem> items;
}

class _TutorialStepView extends StatelessWidget {
  const _TutorialStepView({required this.step});

  final _TutorialStep step;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 32,
        vertical: 16,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            children: [
              _TutorialIllustration(art: step.art),
              const SizedBox(height: 28),
              Text(
                step.title,
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              for (final item in step.items) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsetsDirectional.all(16),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsetsDirectional.all(10),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          item.icon,
                          size: 24,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (item.title != null) ...[
                              Text(
                                item.title!,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                            ],
                            Text(item.body, style: textTheme.bodyLarge),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Lightweight vector illustration per step, drawn with [CustomPaint]
/// from the current [ColorScheme] so it follows light/dark themes and
/// needs no image assets. The drawing itself is symmetric, so it reads
/// the same in RTL locales.
class _TutorialIllustration extends StatelessWidget {
  const _TutorialIllustration({required this.art});

  final _TutorialArt art;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    return Container(
      width: 220,
      height: 150,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            colorScheme.primaryContainer,
            colorScheme.secondaryContainer,
          ],
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: CustomPaint(
        painter: _TutorialArtPainter(art: art, colorScheme: colorScheme),
      ),
    );
  }
}

class _TutorialArtPainter extends CustomPainter {
  const _TutorialArtPainter({required this.art, required this.colorScheme});

  final _TutorialArt art;
  final ColorScheme colorScheme;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = colorScheme.onPrimaryContainer
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final accent = Paint()
      ..color = colorScheme.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = colorScheme.primary;

    Offset p(double x, double y) => Offset(size.width * x, size.height * y);

    switch (art) {
      case _TutorialArt.gestures:
        // A selection loop with a finger dot, crossed by a scratch-out
        // scribble.
        final loop = Path()
          ..moveTo(p(0.18, 0.72).dx, p(0.18, 0.72).dy)
          ..cubicTo(
            p(0.14, 0.34).dx,
            p(0.14, 0.34).dy,
            p(0.42, 0.18).dx,
            p(0.42, 0.18).dy,
            p(0.60, 0.34).dx,
            p(0.60, 0.34).dy,
          )
          ..cubicTo(
            p(0.76, 0.48).dx,
            p(0.76, 0.48).dy,
            p(0.66, 0.78).dx,
            p(0.66, 0.78).dy,
            p(0.44, 0.82).dx,
            p(0.44, 0.82).dy,
          )
          ..cubicTo(
            p(0.28, 0.84).dx,
            p(0.28, 0.84).dy,
            p(0.20, 0.82).dx,
            p(0.20, 0.82).dy,
            p(0.18, 0.72).dx,
            p(0.18, 0.72).dy,
          );
        canvas.drawPath(loop, ink);
        canvas.drawCircle(p(0.60, 0.34), 9, fill);
        final scratch = Path()
          ..moveTo(p(0.30, 0.62).dx, p(0.30, 0.62).dy)
          ..lineTo(p(0.78, 0.40).dx, p(0.78, 0.40).dy)
          ..lineTo(p(0.34, 0.48).dx, p(0.34, 0.48).dy)
          ..lineTo(p(0.82, 0.58).dx, p(0.82, 0.58).dy);
        canvas.drawPath(scratch, accent);
      case _TutorialArt.shapes:
        // A wobbly freehand circle next to a clean rectangle, with
        // sparkles.
        final wobbly = Path();
        for (var i = 0; i <= 24; i++) {
          final angle = i / 24 * 2 * math.pi;
          final wobble = 1 + 0.10 * math.sin(angle * 3);
          final point = Offset(
            p(0.34, 0.50).dx + math.cos(angle) * size.width * 0.16 * wobble,
            p(0.34, 0.50).dy + math.sin(angle) * size.height * 0.30 * wobble,
          );
          if (i == 0) {
            wobbly.moveTo(point.dx, point.dy);
          } else {
            wobbly.lineTo(point.dx, point.dy);
          }
        }
        canvas.drawPath(wobbly, ink);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromPoints(p(0.58, 0.26), p(0.86, 0.74)),
            const Radius.circular(10),
          ),
          accent,
        );
        for (final center in [p(0.52, 0.20), p(0.90, 0.16), p(0.56, 0.84)]) {
          final sparkle = Path()
            ..moveTo(center.dx, center.dy - 9)
            ..lineTo(center.dx + 3, center.dy - 3)
            ..lineTo(center.dx + 9, center.dy)
            ..lineTo(center.dx + 3, center.dy + 3)
            ..lineTo(center.dx, center.dy + 9)
            ..lineTo(center.dx - 3, center.dy + 3)
            ..lineTo(center.dx - 9, center.dy)
            ..lineTo(center.dx - 3, center.dy - 3)
            ..close();
          canvas.drawPath(sparkle, fill);
        }
      case _TutorialArt.customize:
        // Three sliders with knobs at different positions.
        for (var i = 0; i < 3; i++) {
          final y = 0.30 + i * 0.20;
          canvas.drawLine(p(0.20, y), p(0.80, y), ink);
          final knobX = [0.38, 0.66, 0.50][i];
          canvas.drawCircle(p(knobX, y), 11, fill);
          canvas.drawCircle(
            p(knobX, y),
            11,
            Paint()
              ..color = colorScheme.surface
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3,
          );
        }
      case _TutorialArt.sync:
        // Two devices with a circular sync arrow between them.
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromPoints(p(0.14, 0.24), p(0.38, 0.76)),
            const Radius.circular(10),
          ),
          ink,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromPoints(p(0.62, 0.24), p(0.86, 0.76)),
            const Radius.circular(10),
          ),
          ink,
        );
        canvas.drawLine(p(0.20, 0.40), p(0.32, 0.40), accent);
        canvas.drawLine(p(0.20, 0.55), p(0.32, 0.55), accent);
        canvas.drawLine(p(0.68, 0.40), p(0.80, 0.40), accent);
        canvas.drawLine(p(0.68, 0.55), p(0.80, 0.55), accent);
        final center = p(0.50, 0.50);
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: size.height * 0.16),
          -0.6,
          4.4,
          false,
          accent,
        );
        final tip = Offset(
          center.dx + math.cos(3.8) * size.height * 0.16,
          center.dy + math.sin(3.8) * size.height * 0.16,
        );
        canvas.drawPath(
          Path()
            ..moveTo(tip.dx - 10, tip.dy - 2)
            ..lineTo(tip.dx + 2, tip.dy + 6)
            ..lineTo(tip.dx + 4, tip.dy - 8)
            ..close(),
          fill,
        );
    }
  }

  @override
  bool shouldRepaint(_TutorialArtPainter oldDelegate) =>
      art != oldDelegate.art || colorScheme != oldDelegate.colorScheme;
}
