import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/data/extensions/color_extensions.dart';
import 'package:saber/data/prefs.dart';
import 'package:sbn/canvas_background_pattern.dart';

class CanvasBackgroundPainter extends CustomPainter {
  new({
    required this.invert,
    required this.backgroundColor,
    this.backgroundPattern = .none,
    required this.lineHeight,
    required this.lineThickness,
    this.primaryColor = Colors.blue,
    this.secondaryColor = Colors.red,
    this.preview = false,
  });

  final bool invert;
  final Color backgroundColor;

  /// The pattern to use for the background. See [CanvasBackgroundPatterns].
  final CanvasBackgroundPattern backgroundPattern;

  /// The height between each line in the background pattern
  final int lineHeight;
  final int lineThickness;
  final Color primaryColor, secondaryColor;

  /// Whether to draw the background pattern in a preview mode (more opaque).
  final bool preview;

  @override
  void paint(Canvas canvas, Size size) {
    final canvasRect = Offset.zero & size;
    final paint = Paint();

    paint.color = backgroundColor.withInversion(invert);
    canvas.drawRect(canvasRect, paint);

    if (backgroundPattern == .none) return;

    paint.strokeWidth = lineThickness.toDouble();

    if (backgroundPattern.requiresClipping) {
      canvas.save();
      canvas.clipRect(canvasRect);
    }

    try {
      final baseAlpha = preview
          ? 0.5
          : stows.paperPatternOpacity.value.clamp(0.08, 0.6);
      final primaryPaintColor = primaryColor.withValues(alpha: baseAlpha);
      final secondaryPaintColor = secondaryColor.withValues(
        alpha: (baseAlpha * 1.25).clamp(0.1, 0.75),
      );
      final dotRadius = paint.strokeWidth * 4 / 3;

      for (final element in getPatternElements(
        pattern: backgroundPattern,
        size: size,
        lineHeight: lineHeight,
      )) {
        paint.color = element.secondaryColor
            ? secondaryPaintColor
            : primaryPaintColor;

        if (element.isLine) {
          canvas.drawLine(element.start, element.end, paint);
        } else {
          canvas.drawCircle(element.start, dotRadius, paint);
        }
      }
    } finally {
      if (backgroundPattern.requiresClipping) {
        canvas.restore();
      }
    }
  }

  final double _patternOpacity = stows.paperPatternOpacity.value;

  @override
  bool shouldRepaint(CanvasBackgroundPainter oldDelegate) =>
      kDebugMode ||
      oldDelegate.invert != invert ||
      oldDelegate.backgroundColor != backgroundColor ||
      oldDelegate.backgroundPattern != backgroundPattern ||
      oldDelegate.lineHeight != lineHeight ||
      oldDelegate.lineThickness != lineThickness ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.secondaryColor != secondaryColor ||
      oldDelegate.preview != preview ||
      oldDelegate._patternOpacity != _patternOpacity;

  static Iterable<PatternElement> getPatternElements({
    required CanvasBackgroundPattern pattern,
    required Size size,
    required int lineHeight,
  }) sync* {
    if (lineHeight <= 0 || size.width <= 0 || size.height <= 0) return;
    switch (pattern) {
      case .none:
        return;
      case .collegeLtr:
      case .collegeRtl:
      case .lined:
        // horizontal lines
        for (double y = lineHeight * 2; y < size.height; y += lineHeight) {
          yield PatternElement(
            Offset(0, y),
            Offset(size.width, y),
            isLine: true,
          );
        }

        // vertical line
        if (pattern == .collegeLtr) {
          yield PatternElement(
            Offset(lineHeight * 2, 0),
            Offset(lineHeight * 2, size.height),
            isLine: true,
            secondaryColor: true,
          );
        } else if (pattern == .collegeRtl) {
          yield PatternElement(
            Offset(size.width - lineHeight * 2, 0),
            Offset(size.width - lineHeight * 2, size.height),
            isLine: true,
            secondaryColor: true,
          );
        }
      case .grid:
        for (double y = lineHeight * 2; y < size.height; y += lineHeight) {
          yield PatternElement(
            Offset(0, y),
            Offset(size.width, y),
            isLine: true,
          );
        }
        for (double x = 0; x < size.width; x += lineHeight) {
          yield PatternElement(
            Offset(x, lineHeight * 2),
            Offset(x, size.height),
            isLine: true,
          );
        }
      case .dots:
        for (double y = lineHeight * 2; y <= size.height; y += lineHeight) {
          for (double x = 0; x <= size.width; x += lineHeight) {
            yield PatternElement(Offset(x, y), Offset(x, y), isLine: false);
          }
        }
      case .staffs:
      case .tablature:
        final staffSpaces = pattern == .staffs ? 4 : 5;
        final staffHeight = lineHeight * staffSpaces;
        final staffSpacing = lineHeight * 3;

        for (
          double topOfStaff = staffSpacing.toDouble() - lineHeight;
          topOfStaff + staffHeight < size.height;
          topOfStaff += staffHeight + staffSpacing
        ) {
          // horizontal lines
          for (int line = 0; line < staffSpaces + 1; line++) {
            yield PatternElement(
              Offset(lineHeight.toDouble(), topOfStaff + lineHeight * line),
              Offset(size.width - lineHeight, topOfStaff + lineHeight * line),
              isLine: true,
            );
          }

          // vertical lines on either side
          yield PatternElement(
            Offset(lineHeight.toDouble(), topOfStaff),
            Offset(lineHeight.toDouble(), topOfStaff + staffHeight),
            isLine: true,
          );
          yield PatternElement(
            Offset(size.width - lineHeight, topOfStaff),
            Offset(size.width - lineHeight, topOfStaff + staffHeight),
            isLine: true,
          );
        }
      case .cornell:
        // half-width line for name field
        yield PatternElement(
          Offset(lineHeight.toDouble(), lineHeight * 2),
          Offset(size.width / 2 - lineHeight / 2, lineHeight * 2),
          isLine: true,
        );
        // half-width line for date field
        yield PatternElement(
          Offset(size.width / 2 + lineHeight / 2, lineHeight * 2),
          Offset(size.width - lineHeight, lineHeight * 2),
          isLine: true,
        );
        // full-width line for title field
        yield PatternElement(
          Offset(lineHeight.toDouble(), lineHeight * 3),
          Offset(size.width - lineHeight, lineHeight * 3),
          isLine: true,
        );

        // lines for main notes
        final left = size.width * 0.35; // 35% width reserved for cues column
        final bottom = size.height * 0.7; // 30% height reserved for summary
        for (double y = lineHeight * 5; y < bottom; y += lineHeight) {
          yield PatternElement(
            Offset(left, y),
            Offset(size.width - lineHeight, y),
            isLine: true,
          );
        }
      case .graph:
        // Engineering graph paper: major lines every 5 squares in secondary color
        int row = 0;
        for (double y = lineHeight * 2; y < size.height; y += lineHeight) {
          yield PatternElement(
            Offset(0, y),
            Offset(size.width, y),
            isLine: true,
            secondaryColor: row % 5 == 0,
          );
          row++;
        }
        int col = 0;
        for (double x = 0; x < size.width; x += lineHeight) {
          yield PatternElement(
            Offset(x, lineHeight * 2),
            Offset(x, size.height),
            isLine: true,
            secondaryColor: col % 5 == 0,
          );
          col++;
        }
      case .isometric:
        // 30-degree isometric triangular grid
        final dx = lineHeight.toDouble();
        final dy = dx * math.tan(math.pi / 6); // dx / sqrt(3)
        final startY = lineHeight * 2.0;
        // Vertical lines
        for (double x = 0; x <= size.width; x += dx) {
          yield PatternElement(
            Offset(x, startY),
            Offset(x, size.height),
            isLine: true,
          );
        }
        // Diagonal lines (+30 deg and -30 deg), clipped to [0, width] x [startY, height]
        final slope = dy / dx;
        final totalH = size.height - startY;
        if (totalH > 0) {
          final spanX = size.width + totalH / math.tan(math.pi / 6);
          for (double y0 = startY - spanX * slope;
              y0 < size.height + spanX * slope;
              y0 += dy * 2) {
            final x1Min = math.max(0.0, (startY - y0) / slope);
            final x1Max = math.min(size.width, (size.height - y0) / slope);
            if (x1Min < x1Max) {
              yield PatternElement(
                Offset(x1Min, (y0 + slope * x1Min).clamp(startY, size.height)),
                Offset(x1Max, (y0 + slope * x1Max).clamp(startY, size.height)),
                isLine: true,
              );
            }
            final x2Min = math.max(0.0, (y0 - size.height) / slope);
            final x2Max = math.min(size.width, (y0 - startY) / slope);
            if (x2Min < x2Max) {
              yield PatternElement(
                Offset(x2Min, (y0 - slope * x2Min).clamp(startY, size.height)),
                Offset(x2Max, (y0 - slope * x2Max).clamp(startY, size.height)),
                isLine: true,
              );
            }
          }
        }
      case .twoColumns:
        final midX = size.width / 2;
        for (double y = lineHeight * 2; y < size.height; y += lineHeight) {
          yield PatternElement(
            Offset(0, y),
            Offset(size.width, y),
            isLine: true,
          );
        }
        yield PatternElement(
          Offset(midX, 0),
          Offset(midX, size.height),
          isLine: true,
          secondaryColor: true,
        );
      case .checklist:
        final boxSize = (lineHeight * 0.45).clamp(10.0, 26.0);
        final marginX = lineHeight * 1.4;
        for (double y = lineHeight * 2; y < size.height; y += lineHeight) {
          // Rule line
          yield PatternElement(
            Offset(marginX + boxSize + 12, y),
            Offset(size.width - lineHeight * 0.8, y),
            isLine: true,
          );
          // Checkbox outline (4 segments)
          final top = y - boxSize;
          final left = marginX;
          final right = marginX + boxSize;
          yield PatternElement(Offset(left, top), Offset(right, top), isLine: true, secondaryColor: true);
          yield PatternElement(Offset(right, top), Offset(right, y), isLine: true, secondaryColor: true);
          yield PatternElement(Offset(right, y), Offset(left, y), isLine: true, secondaryColor: true);
          yield PatternElement(Offset(left, y), Offset(left, top), isLine: true, secondaryColor: true);
        }
      case .planner:
        // 2x3 weekly/study planner grid with top header
        final pad = lineHeight.toDouble();
        final headerBottom = lineHeight * 2.5;
        yield PatternElement(
          Offset(pad, headerBottom),
          Offset(size.width - pad, headerBottom),
          isLine: true,
          secondaryColor: true,
        );
        final gridTop = headerBottom + pad * 0.5;
        final gridBottom = size.height - pad;
        if (gridBottom <= gridTop) return;
        final gridHeight = gridBottom - gridTop;
        final midX = size.width / 2;
        // Outer box
        yield PatternElement(Offset(pad, gridTop), Offset(size.width - pad, gridTop), isLine: true);
        yield PatternElement(Offset(pad, gridBottom), Offset(size.width - pad, gridBottom), isLine: true);
        yield PatternElement(Offset(pad, gridTop), Offset(pad, gridBottom), isLine: true);
        yield PatternElement(Offset(size.width - pad, gridTop), Offset(size.width - pad, gridBottom), isLine: true);
        // Center vertical divider
        yield PatternElement(Offset(midX, gridTop), Offset(midX, gridBottom), isLine: true, secondaryColor: true);
        // 3 horizontal rows
        for (int r = 1; r <= 2; r++) {
          final y = gridTop + (gridHeight / 3) * r;
          yield PatternElement(
            Offset(pad, y),
            Offset(size.width - pad, y),
            isLine: true,
            secondaryColor: true,
          );
        }
    }
  }
}

class PatternElement {
  final Offset start, end;

  /// Whether this is a line or a dot
  final bool isLine;

  /// Whether this should use a secondary color
  final bool secondaryColor;

  const new(
    this.start,
    this.end, {
    this.isLine = true,
    this.secondaryColor = false,
  });
}
