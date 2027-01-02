import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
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
  const new({super.key});

  @override
  State<EvoruTutorialPage> createState() => _EvoruTutorialPageState();
}

class _EvoruTutorialPageState extends State<EvoruTutorialPage> {
  final _pageController = PageController();
  var _page = 0;
  static const _pageCount = 4;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  var _didMarkSeen = false;

  void _markSeen(EvoruTutorialExit exit) {
    if (_didMarkSeen) return;
    _didMarkSeen = true;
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
            icon: Icons.category_outlined,
            iconWidget: const _AutoShapeButtonReplica(),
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
  const new({
    required this.icon,
    this.iconWidget,
    required this.title,
    required this.body,
  });

  final IconData icon;

  /// Optional exact replica of a real toolbar button; when present it
  /// replaces [icon] so the tutorial shows what the user really sees.
  final Widget? iconWidget;
  final String? title;
  final String body;
}

/// Exact replica of the editor toolbar's Auto-shapes button
/// (`_AutoShapeToolbarIcon` in toolbar.dart): the shapes/category icon
/// with a small sparkle badge at the top-end corner, NOT the generic
/// three-sparkles `Icons.auto_awesome_rounded`.
class _AutoShapeButtonReplica extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final color = ColorScheme.of(context).onPrimaryContainer;
    return SizedBox(
      width: 26,
      height: 26,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Align(
            alignment: AlignmentDirectional.bottomStart,
            child: Icon(Icons.category_outlined, size: 22, color: color),
          ),
          PositionedDirectional(
            top: -2,
            end: -3,
            child: Icon(Icons.auto_awesome, size: 13, color: color),
          ),
        ],
      ),
    );
  }
}

class _TutorialStep {
  const new({
    required this.art,
    required this.title,
    required this.items,
  });

  final _TutorialArt art;
  final String title;
  final List<_TutorialItem> items;
}

class _TutorialStepView extends StatelessWidget {
  const new({required this.step});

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
              if (step.art == _TutorialArt.sync)
                // Final step: open layout, no square card/box around
                // the explanation.
                for (final item in step.items)
                  Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 8,
                    ),
                    child: Text(
                      item.body,
                      textAlign: TextAlign.center,
                      style: textTheme.bodyLarge,
                    ),
                  )
              else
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
                          child:
                              item.iconWidget ??
                              Icon(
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
  const new({required this.art});

  final _TutorialArt art;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    if (art == _TutorialArt.sync) {
      // Open, floating sync visual: soft circle only, no heavy
      // rectangular box.
      return SizedBox(
        width: 220,
        height: 150,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 132,
              height: 132,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colorScheme.primaryContainer.withValues(alpha: 0.55),
              ),
            ),
            CustomPaint(
              size: const Size(220, 150),
              painter: _TutorialArtPainter(
                art: art,
                colorScheme: colorScheme,
              ),
            ),
          ],
        ),
      );
    }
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
      child: switch (art) {
        _TutorialArt.gestures || _TutorialArt.shapes =>
          _AnimatedTutorialArt(art: art),
        _ => CustomPaint(
          painter: _TutorialArtPainter(art: art, colorScheme: colorScheme),
        ),
      },
    );
  }
}

/// Looping GIF-like animation for the gestures and shapes steps.
/// The [AnimationController] is created here and disposed with the
/// widget, so leaving the tutorial never leaks a ticker.
class _AnimatedTutorialArt extends StatefulWidget {
  const new({required this.art});

  final _TutorialArt art;

  @override
  State<_AnimatedTutorialArt> createState() => _AnimatedTutorialArtState();
}

class _AnimatedTutorialArtState extends State<_AnimatedTutorialArt>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: widget.art == _TutorialArt.gestures
        ? const Duration(milliseconds: 5600)
        : const Duration(milliseconds: 4600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      if (_controller.isAnimating) _controller.stop();
      _controller.value = 1.0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => CustomPaint(
        painter: _TutorialArtPainter(
          art: widget.art,
          colorScheme: colorScheme,
          progress: _controller.value,
        ),
      ),
    );
  }
}

class _TutorialArtPainter extends CustomPainter {
  const new({
    required this.art,
    required this.colorScheme,
    this.progress = 1,
  });

  final _TutorialArt art;
  final ColorScheme colorScheme;

  /// Loop position 0..1 for the animated steps; 1 = static final pose.
  final double progress;

  /// The first [fraction] of [path], for drawing strokes progressively.
  Path _partial(Path path, double fraction) {
    if (fraction >= 1) return path;
    if (fraction <= 0) return Path();
    final result = Path();
    for (final metric in path.computeMetrics()) {
      result.addPath(
        metric.extractPath(0, metric.length * fraction.clamp(0.0, 1.0)),
        Offset.zero,
      );
    }
    return result;
  }

  /// Endpoint of the first [fraction] of [path] (the moving fingertip /
  /// pen tip).
  Offset _tipAt(Path path, double fraction) {
    final metrics = path.computeMetrics().iterator;
    if (!metrics.moveNext()) return Offset.zero;
    final metric = metrics.current;
    final tangent = metric.getTangentForOffset(
      metric.length * fraction.clamp(0.0, 1.0),
    );
    return tangent?.position ?? Offset.zero;
  }

  void _dashed(Canvas canvas, Path path, Paint paint) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + 7, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + 5;
      }
    }
  }

  double _phase(double t, double start, double end) =>
      ((t - start) / (end - start)).clamp(0.0, 1.0);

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
        // Looping demo, two actions back to back:
        //  1) finger touches and drags a dashed lasso around an ink
        //     stroke; closing it highlights/selects the stroke.
        //  2) a zig-zag scratch-out crosses another stroke and both
        //     fade away before the loop restarts.
        final t = progress;
        final inkStroke = Path()
          ..moveTo(p(0.30, 0.62).dx, p(0.30, 0.62).dy)
          ..cubicTo(
            p(0.40, 0.38).dx,
            p(0.40, 0.38).dy,
            p(0.52, 0.66).dx,
            p(0.52, 0.66).dy,
            p(0.62, 0.44).dx,
            p(0.62, 0.44).dy,
          )
          ..cubicTo(
            p(0.68, 0.34).dx,
            p(0.68, 0.34).dy,
            p(0.72, 0.48).dx,
            p(0.72, 0.48).dy,
            p(0.74, 0.58).dx,
            p(0.74, 0.58).dy,
          );
        if (t < 0.52) {
          final loop = Path()
            ..moveTo(p(0.18, 0.74).dx, p(0.18, 0.74).dy)
            ..cubicTo(
              p(0.14, 0.34).dx,
              p(0.14, 0.34).dy,
              p(0.44, 0.16).dx,
              p(0.44, 0.16).dy,
              p(0.64, 0.30).dx,
              p(0.64, 0.30).dy,
            )
            ..cubicTo(
              p(0.84, 0.44).dx,
              p(0.84, 0.44).dy,
              p(0.78, 0.80).dx,
              p(0.78, 0.80).dy,
              p(0.50, 0.84).dx,
              p(0.50, 0.84).dy,
            )
            ..cubicTo(
              p(0.30, 0.86).dx,
              p(0.30, 0.86).dy,
              p(0.20, 0.84).dx,
              p(0.20, 0.84).dy,
              p(0.18, 0.74).dx,
              p(0.18, 0.74).dy,
            );
          final draw = _phase(t, 0.04, 0.40);
          final selected = _phase(t, 0.40, 0.46);
          if (selected > 0) {
            canvas.drawPath(
              loop,
              Paint()..color = colorScheme.primary.withValues(
                alpha: 0.18 * selected,
              ),
            );
          }
          canvas.drawPath(
            inkStroke,
            Paint()
              ..color = Color.lerp(
                colorScheme.onPrimaryContainer,
                colorScheme.primary,
                selected,
              )!
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5 + 2 * selected
              ..strokeCap = StrokeCap.round,
          );
          _dashed(canvas, _partial(loop, draw), accent);
          if (draw > 0 && draw < 1) {
            final finger = _tipAt(loop, draw);
            canvas.drawCircle(
              finger,
              11,
              Paint()
                ..color = colorScheme.primary.withValues(alpha: 0.30),
            );
            canvas.drawCircle(finger, 6, fill);
          }
        } else {
          final scratch = Path()
            ..moveTo(p(0.24, 0.66).dx, p(0.24, 0.66).dy)
            ..lineTo(p(0.78, 0.36).dx, p(0.78, 0.36).dy)
            ..lineTo(p(0.28, 0.46).dx, p(0.28, 0.46).dy)
            ..lineTo(p(0.80, 0.62).dx, p(0.80, 0.62).dy)
            ..lineTo(p(0.32, 0.72).dx, p(0.32, 0.72).dy);
          final draw = _phase(t, 0.56, 0.84);
          final fade = 1 - _phase(t, 0.86, 0.97);
          canvas.drawPath(
            inkStroke,
            Paint()
              ..color = colorScheme.onPrimaryContainer.withValues(
                alpha: fade,
              )
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawPath(
            _partial(scratch, draw),
            Paint()
              ..color = colorScheme.primary.withValues(alpha: fade)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round,
          );
        }
      case _TutorialArt.shapes:
        // Looping demo: a wobbly freehand circle is drawn, the pen
        // holds still at the end (progress ring pulsing at the tip),
        // then it snaps into a perfect circle.
        final t = progress;
        final center = p(0.50, 0.50);
        final radiusX = size.width * 0.24;
        final radiusY = size.height * 0.32;
        Path wobblyCircle(double fraction) {
          final path = Path();
          const steps = 48;
          for (var i = 0; i <= steps; i++) {
            final angle = -math.pi / 2 + i / steps * 2 * math.pi;
            final wobble = 1 + 0.11 * math.sin(angle * 3 + 0.7);
            final point = Offset(
              center.dx + math.cos(angle) * radiusX * wobble,
              center.dy + math.sin(angle) * radiusY * wobble,
            );
            if (i == 0) {
              path.moveTo(point.dx, point.dy);
            } else {
              path.lineTo(point.dx, point.dy);
            }
          }
          return _partial(path, fraction);
        }

        final draw = _phase(t, 0.02, 0.42);
        final hold = _phase(t, 0.42, 0.66);
        final snapped = t >= 0.66;
        final fade = 1 - _phase(t, 0.94, 1.0);
        if (!snapped) {
          canvas.drawPath(
            wobblyCircle(draw),
            Paint()
              ..color = colorScheme.onPrimaryContainer.withValues(
                alpha: fade,
              )
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round,
          );
          if (draw > 0) {
            final tip = _tipAt(wobblyCircle(1), draw);
            canvas.drawCircle(tip, 5, fill);
            if (hold > 0) {
              // Hold-to-snap wait indicator: progress ring filling
              // around the still pen tip.
              canvas.drawCircle(
                tip,
                13,
                Paint()
                  ..color = colorScheme.primary.withValues(alpha: 0.25)
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 3,
              );
              canvas.drawArc(
                Rect.fromCircle(center: tip, radius: 13),
                -math.pi / 2,
                hold * 2 * math.pi,
                false,
                Paint()
                  ..color = colorScheme.primary
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 3.5
                  ..strokeCap = StrokeCap.round,
              );
            }
          }
        } else {
          final pop = 1 + 0.05 * (1 - _phase(t, 0.66, 0.76));
          canvas.drawOval(
            Rect.fromCenter(
              center: center,
              width: radiusX * 2 * pop,
              height: radiusY * 2 * pop,
            ),
            Paint()
              ..color = colorScheme.primary.withValues(alpha: fade)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5,
          );
          for (final sparkleCenter in [
            p(0.16, 0.18),
            p(0.86, 0.14),
            p(0.82, 0.86),
          ]) {
            final sparkle = Path()
              ..moveTo(sparkleCenter.dx, sparkleCenter.dy - 9)
              ..lineTo(sparkleCenter.dx + 3, sparkleCenter.dy - 3)
              ..lineTo(sparkleCenter.dx + 9, sparkleCenter.dy)
              ..lineTo(sparkleCenter.dx + 3, sparkleCenter.dy + 3)
              ..lineTo(sparkleCenter.dx, sparkleCenter.dy + 9)
              ..lineTo(sparkleCenter.dx - 3, sparkleCenter.dy + 3)
              ..lineTo(sparkleCenter.dx - 9, sparkleCenter.dy)
              ..lineTo(sparkleCenter.dx - 3, sparkleCenter.dy - 3)
              ..close();
            canvas.drawPath(
              sparkle,
              Paint()
                ..color = colorScheme.primary.withValues(alpha: fade),
            );
          }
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
      art != oldDelegate.art ||
      colorScheme != oldDelegate.colorScheme ||
      progress != oldDelegate.progress;
}
