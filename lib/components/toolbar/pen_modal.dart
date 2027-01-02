import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/toolbar/size_picker.dart';
import 'package:saber/data/evoru_build_config.dart';
import 'package:saber/data/extensions/axis_extensions.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/highlighter.dart';
import 'package:saber/data/tools/one_euro_filter.dart';
import 'package:saber/data/tools/pen.dart';
import 'package:saber/data/tools/pencil.dart';
import 'package:saber/i18n/strings.g.dart';

class PenModal<T extends Pen> extends StatefulWidget {
  const new({super.key, required this.getTool, required this.setTool});

  /// Gets the current/last-used tool of type [T],
  /// e.g. [Pen.currentPen] or [Highlighter.currentHighlighter].
  final T Function() getTool;

  /// Sets a pen to be the current pen.
  final void Function(Pen) setTool;

  @override
  State<PenModal<T>> createState() => _PenModalState<T>();
}

class _PenModalState<T extends Pen> extends State<PenModal<T>> {
  Future<void> _showPenTuningDialog(Pen pen) async {
    if (!kEvoruBetaBuild) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => _PenTuningDialog(pen: pen),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final axis = stows.editorToolbarAlignment.value.axis.opposite;
    final pen = widget.getTool();

    return Flex(
      direction: axis,
      mainAxisAlignment: .center,
      spacing: 8,
      children: [
        SizePicker(axis: axis, pen: pen),

        if (pen is! Highlighter && pen is! Pencil) ...[
          _PenSelector(
            isSelected: Pen.currentPen.icon == Pen.fountainPenIcon,
            onPressed: () => setState(() {
              widget.setTool(Pen.fountainPen());
            }),
            tooltip: t.editor.pens.fountainPen,
            icon: SvgPicture.asset(
              'assets/images/scribble_fountain.svg',
              width: 32,
              height: 32 / 508 * 374,
              theme: SvgTheme(
                currentColor: Pen.currentPen.icon == Pen.fountainPenIcon
                    ? ColorScheme.of(context).secondary
                    : ColorScheme.of(context).onSurface,
              ),
            ),
          ),
          _PenSelector(
            isSelected: Pen.currentPen.icon == Pen.ballpointPenIcon,
            onPressed: () => setState(() {
              widget.setTool(Pen.ballpointPen());
            }),
            tooltip: t.editor.pens.ballpointPen,
            icon: SvgPicture.asset(
              'assets/images/scribble_ballpoint.svg',
              width: 32,
              height: 32 / 508 * 374,
              theme: SvgTheme(
                currentColor: Pen.currentPen.icon == Pen.ballpointPenIcon
                    ? ColorScheme.of(context).secondary
                    : ColorScheme.of(context).onSurface,
              ),
            ),
          ),
        ],

        if (kEvoruBetaBuild && pen.supportsStrokeTuning)
          ValueListenableBuilder<bool>(
            valueListenable: stows.evoruExperimentalPenTuning,
            builder: (context, enabled, _) {
              if (!enabled) return const SizedBox.shrink();
              return IconButton(
                onPressed: () => _showPenTuningDialog(pen),
                tooltip: t.evoru.penTuning.title,
                icon: const Icon(Icons.tune_rounded, size: 22),
              );
            },
          ),
      ],
    );
  }
}

class _PenTuningDialog extends StatefulWidget {
  const new({required this.pen});

  final Pen pen;

  @override
  State<_PenTuningDialog> createState() => _PenTuningDialogState();
}

class _PenTuningDialogState extends State<_PenTuningDialog> {
  late double _stabilization;
  late double _pressure;
  late double _taper;

  @override
  void initState() {
    super.initState();
    final tuning = widget.pen.currentTuning;
    _stabilization = tuning.stabilization.isFinite
        ? tuning.stabilization.clamp(0.0, 1.0)
        : 0.0;
    _pressure = tuning.pressureSensitivity.isFinite
        ? tuning.pressureSensitivity.clamp(0.0, 1.0)
        : 0.0;
    _taper = tuning.taper.isFinite ? tuning.taper.clamp(0.0, 1.0) : 0.0;
  }

  void _apply() {
    widget.pen.updateStrokeTuning(
      stabilization: _stabilization,
      pressureSensitivity: _pressure,
      taper: _taper,
    );
  }

  void _reset() {
    widget.pen.resetStrokeTuning();
    final d = widget.pen.currentTuning;
    setState(() {
      _stabilization = d.stabilization;
      _pressure = d.pressureSensitivity;
      _taper = d.taper;
    });
  }

  Widget _buildSliderRow({
    required String label,
    required double value,
    required ValueChanged<double> onChanged,
  }) {
    final pct = (value * 100).round();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            Text(
              '$pct%',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: ColorScheme.of(context).primary,
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
          ),
          child: Slider(
            value: value,
            min: 0.0,
            max: 1.0,
            divisions: 20,
            onChanged: (v) {
              setState(() => onChanged(v));
              _apply();
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final tuning = PenStrokeTuning(
      stabilization: _stabilization,
      pressureSensitivity: _pressure,
      taper: _taper,
    );

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      actionsPadding: const EdgeInsets.fromLTRB(12, 0, 16, 12),
      title: Row(
        children: [
          Icon(Icons.tune_rounded, size: 20, color: colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${t.evoru.penTuning.title} · ${widget.pen.name}',
              style: Theme.of(context).textTheme.titleMedium,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Live vector stroke preview reflecting size + pressure + taper
              Container(
                height: 58,
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.45,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: CustomPaint(
                  painter: _StrokePreviewPainter(
                    color: widget.pen.color,
                    size: widget.pen.options.size.clamp(2.0, 14.0),
                    tuning: tuning,
                  ),
                ),
              ),
              _buildSliderRow(
                label: t.evoru.penTuning.stabilization,
                value: _stabilization,
                onChanged: (v) => _stabilization = v,
              ),
              _buildSliderRow(
                label: t.evoru.penTuning.pressureSensitivity,
                value: _pressure,
                onChanged: (v) => _pressure = v,
              ),
              _buildSliderRow(
                label: t.evoru.penTuning.taper,
                value: _taper,
                onChanged: (v) => _taper = v,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton.icon(
          onPressed: _reset,
          icon: const Icon(Icons.restart_alt_rounded, size: 18),
          label: Text(t.evoru.penTuning.reset),
        ),
        FilledButton.tonal(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.evoru.cover.closeButton),
        ),
      ],
    );
  }
}

class _StrokePreviewPainter extends CustomPainter {
  const new({
    required this.color,
    required this.size,
    required this.tuning,
  });

  final Color color;
  final double size;
  final PenStrokeTuning tuning;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    const n = 44;
    final pts = <PointVector>[];
    const padX = 20.0;
    final w = canvasSize.width - padX * 2;
    final cy = canvasSize.height * 0.5;
    final amp = canvasSize.height * 0.24;

    for (int i = 0; i < n; i++) {
      final tNorm = i / (n - 1);
      final x = padX + w * tNorm;
      final y = cy - amp * math.sin(tNorm * 2.0 * math.pi);
      // Expressive synthetic pressure curve (light ends, firm mid-strokes)
      final pressure = tuning.pressureEnabled
          ? (0.22 + 0.72 * math.sin(tNorm * math.pi))
          : 0.5;
      pts.add(PointVector(x, y, pressure));
    }

    final opts = StrokeOptions(
      size: size * 1.15,
      thinning: tuning.thinning,
      smoothing: tuning.smoothing,
      streamline: tuning.streamline,
      simulatePressure: false,
      isComplete: true,
      start: StrokeEndOptions.start(
        taperEnabled: tuning.taperEnabled,
        customTaper: tuning.customTaper != null
            ? (tuning.customTaper! * 0.85)
            : null,
      ),
      end: StrokeEndOptions.end(
        taperEnabled: tuning.taperEnabled,
        customTaper: tuning.customTaper != null
            ? (tuning.customTaper! * 0.85)
            : null,
      ),
    );

    final outline = getStroke(pts, options: opts);
    if (outline.isEmpty) return;
    final path = Stroke.smoothPathFromPolygon(outline);
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_StrokePreviewPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.size != size ||
      oldDelegate.tuning.stabilization != tuning.stabilization ||
      oldDelegate.tuning.pressureSensitivity != tuning.pressureSensitivity ||
      oldDelegate.tuning.taper != tuning.taper;
}

class const _PenSelector({
  required final bool isSelected,
  required final void Function() onPressed,
  required final String tooltip,
  required final Widget icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      isSelected: isSelected,
      style: IconButton.styleFrom(
        foregroundColor: isSelected
            ? ColorScheme.of(context).secondary
            : ColorScheme.of(context).onSurface,
        backgroundColor: isSelected
            ? ColorScheme.of(context).secondary.withValues(alpha: 0.1)
            : Colors.transparent,
        shape: const CircleBorder(),
      ),
      tooltip: tooltip,
      icon: icon,
    );
  }
}
