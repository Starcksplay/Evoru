import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/gesture_eraser.dart';

List<Offset> _genO({
  double cx = 100,
  double cy = 100,
  double rx = 28,
  double ry = 34,
  double turns = 1.15,
}) {
  const n = 48;
  return [
    for (int i = 0; i < n; i++)
      Offset(
        cx + rx * math.cos(turns * 2 * math.pi * i / (n - 1)),
        cy + ry * math.sin(turns * 2 * math.pi * i / (n - 1)),
      ),
  ];
}

List<Offset> _genZero({double cx = 100, double cy = 100}) =>
    _genO(cx: cx, cy: cy, rx: 20, ry: 38, turns: 1.1);

List<Offset> _genG({double cx = 100, double cy = 100, double scale = 40}) {
  final pts = <Offset>[];
  for (int i = 0; i < 30; i++) {
    final a = -0.3 - 2 * math.pi * (i / 29.0);
    pts.add(Offset(
      cx + 0.45 * scale * math.cos(a),
      cy + (-0.35 + 0.42 * math.sin(a)) * scale,
    ));
  }
  const tail = [
    Offset(0.45, -0.1),
    Offset(0.45, 0.4),
    Offset(0.42, 0.85),
    Offset(0.15, 1.05),
    Offset(-0.22, 0.85),
    Offset(-0.12, 0.45),
    Offset(0.50, 0.15),
  ];
  for (final p in tail) {
    pts.add(Offset(cx + p.dx * scale, cy + p.dy * scale));
  }
  return pts;
}

List<Offset> _genA({double cx = 100, double cy = 100, double scale = 36}) {
  final pts = <Offset>[];
  for (int i = 0; i < 28; i++) {
    final a = -0.25 - 2 * math.pi * (i / 27.0);
    pts.add(Offset(cx + 0.45 * scale * math.cos(a), cy + 0.48 * scale * math.sin(a)));
  }
  const stem = [
    Offset(0.45, -0.1),
    Offset(0.45, 0.25),
    Offset(0.48, 0.52),
    Offset(0.60, 0.55),
  ];
  for (final p in stem) {
    pts.add(Offset(cx + p.dx * scale, cy + p.dy * scale));
  }
  return pts;
}

List<Offset> _genE({double cx = 100, double cy = 100, double scale = 36}) {
  final pts = <Offset>[
    Offset(cx - 0.35 * scale, cy),
    Offset(cx + 0.45 * scale, cy - 0.05 * scale),
  ];
  for (int i = 0; i < 28; i++) {
    final a = -0.1 - 1.85 * math.pi * (i / 27.0);
    pts.add(Offset(cx + 0.46 * scale * math.cos(a), cy + 0.48 * scale * math.sin(a)));
  }
  return pts;
}

List<Offset> _gen8({double cx = 100, double cy = 100, double scale = 42}) {
  const n = 56;
  return [
    for (int i = 0; i < n; i++)
      Offset(
        cx + 0.5 * scale * math.sin(4 * math.pi * i / (n - 1)),
        cy + 0.95 * scale * math.sin(2 * math.pi * i / (n - 1)),
      ),
  ];
}

List<Offset> _genHebrewSamekh({double cx = 100, double cy = 100, double scale = 42}) {
  const n = 44;
  return [
    for (int i = 0; i < n; i++)
      () {
        final a = -0.5 * math.pi + 1.1 * 2 * math.pi * i / (n - 1);
        final ry = math.sin(a) < 0 ? 0.55 : 0.72;
        return Offset(cx + 0.58 * scale * math.cos(a), cy + ry * scale * math.sin(a));
      }(),
  ];
}

List<Offset> _genHebrewMemSofit({double cx = 100, double cy = 100, double scale = 42}) {
  const ctrl = [
    Offset(-0.55, -0.55),
    Offset(0.55, -0.55),
    Offset(0.55, 0.55),
    Offset(-0.55, 0.55),
    Offset(-0.55, -0.50),
  ];
  final pts = <Offset>[];
  for (int i = 0; i < ctrl.length - 1; i++) {
    for (int s = 0; s < 8; s++) {
      final t = s / 8.0;
      pts.add(Offset(
        cx + (ctrl[i].dx + t * (ctrl[i + 1].dx - ctrl[i].dx)) * scale,
        cy + (ctrl[i].dy + t * (ctrl[i + 1].dy - ctrl[i].dy)) * scale,
      ));
    }
  }
  pts.add(Offset(cx + ctrl.last.dx * scale, cy + ctrl.last.dy * scale));
  return pts;
}

List<Offset> _genLetterM({double cx = 100, double cy = 100, double scale = 40}) {
  const ctrl = [
    Offset(-0.9, 0.4),
    Offset(-0.85, -0.45),
    Offset(-0.55, -0.5),
    Offset(-0.3, 0.35),
    Offset(-0.25, -0.45),
    Offset(0.15, -0.5),
    Offset(0.35, 0.35),
    Offset(0.4, -0.45),
    Offset(0.8, -0.45),
    Offset(0.95, 0.42),
  ];
  final pts = <Offset>[];
  for (int i = 0; i < ctrl.length - 1; i++) {
    for (int s = 0; s < 5; s++) {
      final t = s / 5.0;
      pts.add(Offset(
        cx + (ctrl[i].dx + t * (ctrl[i + 1].dx - ctrl[i].dx)) * scale,
        cy + (ctrl[i].dy + t * (ctrl[i + 1].dy - ctrl[i].dy)) * scale,
      ));
    }
  }
  pts.add(Offset(cx + ctrl.last.dx * scale, cy + ctrl.last.dy * scale));
  return pts;
}

List<Offset> _genLetterW({double cx = 100, double cy = 100, double scale = 38}) {
  const ctrl = [
    Offset(-0.85, -0.45),
    Offset(-0.45, 0.45),
    Offset(0.0, -0.30),
    Offset(0.45, 0.45),
    Offset(0.85, -0.45),
  ];
  final pts = <Offset>[];
  for (int i = 0; i < ctrl.length - 1; i++) {
    for (int s = 0; s < 6; s++) {
      final t = s / 6.0;
      pts.add(Offset(
        cx + (ctrl[i].dx + t * (ctrl[i + 1].dx - ctrl[i].dx)) * scale,
        cy + (ctrl[i].dy + t * (ctrl[i + 1].dy - ctrl[i].dy)) * scale,
      ));
    }
  }
  pts.add(Offset(cx + ctrl.last.dx * scale, cy + ctrl.last.dy * scale));
  return pts;
}

List<Offset> _genZigZag({
  double cx = 100,
  double cy = 100,
  double width = 120,
  double height = 40,
  int passes = 5,
  double angleRad = 0.0,
}) {
  final verts = <Offset>[];
  for (int p = 0; p <= passes; p++) {
    final x = (p.isEven ? -0.5 : 0.5) * width;
    final y = -0.5 * height + height * (p / passes);
    verts.add(Offset(x, y));
  }
  final pts = <Offset>[];
  final c = math.cos(angleRad);
  final s = math.sin(angleRad);
  for (int i = 0; i < verts.length - 1; i++) {
    for (int k = 0; k < 6; k++) {
      final t = k / 6.0;
      final lx = verts[i].dx + t * (verts[i + 1].dx - verts[i].dx);
      final ly = verts[i].dy + t * (verts[i + 1].dy - verts[i].dy);
      pts.add(Offset(cx + lx * c - ly * s, cy + lx * s + ly * c));
    }
  }
  final last = verts.last;
  pts.add(Offset(cx + last.dx * c - last.dy * s, cy + last.dx * s + last.dy * c));
  return pts;
}

/// Fast human scribble with smooth alternating rounded U-turns (back-and-forth with drift).
List<Offset> _genRoundedUScribble({
  double cx = 100,
  double cy = 100,
  double ampX = 55,
  double driftY = 26,
  int passes = 4,
  double angleRad = 0.0,
}) {
  final n = passes * 14;
  final c = math.cos(angleRad);
  final s = math.sin(angleRad);
  return [
    for (int i = 0; i < n; i++)
      () {
        final t = i / (n - 1);
        final ang = passes * math.pi * t;
        final lx = ampX * math.cos(ang);
        final ly = driftY * (t - 0.5);
        return Offset(cx + lx * c - ly * s, cy + lx * s + ly * c);
      }(),
  ];
}

/// WWWW wave scribble horizontally over a word.
List<Offset> _genWWWWScribble({
  double cx = 100,
  double cy = 100,
  double width = 130,
  double ampY = 22,
  int humps = 5,
}) {
  const n = 72;
  return [
    for (int i = 0; i < n; i++)
      () {
        final t = i / (n - 1);
        final x = cx - 0.5 * width + width * t;
        final y = cy + ampY * math.sin(humps * 2 * math.pi * t);
        return Offset(x, y);
      }(),
  ];
}

/// Tight 3-turn circular scribble over ink.
List<Offset> _genTightSpiral({
  double cx = 100,
  double cy = 100,
  double rx = 34,
  double ry = 24,
  double turns = 3.0,
}) {
  const n = 108;
  return [
    for (int i = 0; i < n; i++)
      () {
        final t = i / (n - 1);
        final a = turns * 2 * math.pi * t;
        final scale = 0.65 + 0.35 * t;
        return Offset(
          cx + rx * scale * math.cos(a) + (t - 0.5) * 16.0,
          cy + ry * scale * math.sin(a),
        );
      }(),
  ];
}

List<Offset> _genLetterS({double cx = 100, double cy = 100, double scale = 18}) {
  // Realistic handwritten 's' (top curve right->left, diagonal down-right, bottom curve right->left)
  const ctrl = [
    Offset(0.45, -0.55),
    Offset(0.10, -0.75),
    Offset(-0.35, -0.55),
    Offset(-0.30, -0.15),
    Offset(0.25, 0.10),
    Offset(0.42, 0.45),
    Offset(0.05, 0.72),
    Offset(-0.45, 0.55),
  ];
  final pts = <Offset>[];
  for (int i = 0; i < ctrl.length - 1; i++) {
    for (int s = 0; s < 5; s++) {
      final t = s / 5.0;
      pts.add(Offset(
        cx + (ctrl[i].dx + t * (ctrl[i + 1].dx - ctrl[i].dx)) * scale,
        cy + (ctrl[i].dy + t * (ctrl[i + 1].dy - ctrl[i].dy)) * scale,
      ));
    }
  }
  pts.add(Offset(cx + ctrl.last.dx * scale, cy + ctrl.last.dy * scale));
  return pts;
}

/// Fast wide low-amplitude 4-reversal scribble across a word (matches M11 logcat:
/// len ~108, diag ~76, ratio ~1.43, rev = 4).
List<Offset> _genWideFastM11Scribble({
  double cx = 100,
  double cy = 100,
  double width = 76,
  double ampY = 9.5,
}) {
  const n = 60;
  return [
    for (int i = 0; i < n; i++)
      () {
        final t = i / (n - 1);
        final x = cx - 0.5 * width + width * t;
        final y = cy + ampY * math.sin(2.5 * 2 * math.pi * t);
        return Offset(x, y);
      }(),
  ];
}

Rect _boundsOf(List<Offset> pts) {
  double minX = double.infinity, minY = double.infinity;
  double maxX = double.negativeInfinity, maxY = double.negativeInfinity;
  for (final p in pts) {
    if (p.dx < minX) minX = p.dx;
    if (p.dy < minY) minY = p.dy;
    if (p.dx > maxX) maxX = p.dx;
    if (p.dy > maxY) maxY = p.dy;
  }
  return Rect.fromLTRB(minX, minY, maxX, maxY);
}

/// Neighboring stroke placed so `letter` barely grazes it once on one side.
List<Offset> _grazingNeighborFor(List<Offset> letter) {
  final b = _boundsOf(letter);
  final x = b.left - 8.0;
  return [Offset(x, b.top - 4.0), Offset(x, b.bottom + 4.0)];
}

void main() {
  group('GestureEraser realistic human scribbles (must return true)', () {
    test('detects horizontal zig-zag, diagonal zig-zag, rounded U-turn, WWWW, and 3-turn spiral over ink', () {
      final wordStrokes = <List<Offset>>[
        [const Offset(60, 82), const Offset(60, 118)],
        [const Offset(100, 80), const Offset(100, 120)],
        [const Offset(140, 82), const Offset(140, 118)],
      ];
      final wordBounds = [for (final s in wordStrokes) _boundsOf(s)];

      final positives = <String, List<Offset>>{
        'zigzag_horizontal': _genZigZag(passes: 5, width: 120, height: 34, angleRad: 0.0),
        'zigzag_diagonal': _genZigZag(passes: 4, width: 110, height: 34, angleRad: math.pi / 4),
        'rounded_u_fast': _genRoundedUScribble(passes: 4, ampX: 52, driftY: 24, angleRad: 0.12),
        'wwww_over_word': _genWWWWScribble(width: 130, ampY: 16, humps: 4),
        'tight_3turn_spiral': _genTightSpiral(turns: 3.0),
      };

      for (final entry in positives.entries) {
        final res = GestureEraser.evaluate(
          scratchRawPoints: entry.value,
          existingStrokePolylines: wordStrokes,
          existingStrokeBounds: wordBounds,
          existingShapes: const [],
          enableLog: false,
        );
        expect(
          res.isScratch,
          isTrue,
          reason: '${entry.key} SHOULD trigger erase (reason=${res.reason}, rev=${res.maxReversals}, ratio=${res.pathRatio}, hits=${res.crossEvents})',
        );
        expect(res.hitStrokeIndices, isNotEmpty);
      }
    });

    test('matches real M11 logcat scribbles in Normal mode (wide low-ratio rev=4 & medium rev=4)', () {
      final wordStrokes = <List<Offset>>[
        [const Offset(72, 86), const Offset(72, 114)],
        [const Offset(92, 86), const Offset(92, 114)],
        [const Offset(112, 86), const Offset(112, 114)],
        [const Offset(130, 86), const Offset(130, 114)],
      ];
      final wordBounds = [for (final s in wordStrokes) _boundsOf(s)];

      final wideFast = _genWideFastM11Scribble(cx: 100, cy: 100, width: 76, ampY: 9.5);
      final resWide = GestureEraser.evaluate(
        scratchRawPoints: wideFast,
        existingStrokePolylines: wordStrokes,
        existingStrokeBounds: wordBounds,
        existingShapes: const [],
        sensitivity: 1,
        enableLog: false,
      );
      expect(
        resWide.isScratch,
        isTrue,
        reason: 'M11 wide fast scribble should pass in Normal (reason=${resWide.reason}, ratio=${resWide.pathRatio}, rev=${resWide.maxReversals}, hits=${resWide.crossEvents})',
      );

      final medZig = _genZigZag(cx: 100, cy: 100, width: 50, height: 22, passes: 5);
      final resMed = GestureEraser.evaluate(
        scratchRawPoints: medZig,
        existingStrokePolylines: wordStrokes,
        existingStrokeBounds: wordBounds,
        existingShapes: const [],
        sensitivity: 1,
        enableLog: false,
      );
      expect(
        resMed.isScratch,
        isTrue,
        reason: 'M11 medium scribble should pass in Normal (reason=${resMed.reason})',
      );
    });

    test('erases a short minus sign with a short scribble', () {
      final shortMinus = [const Offset(91, 100), const Offset(109, 100)];
      final shortScratch = _genRoundedUScribble(
        cx: 100,
        cy: 100,
        ampX: 28,
        driftY: 16,
        passes: 4,
        angleRad: math.pi / 4,
      );
      final res = GestureEraser.evaluate(
        scratchRawPoints: shortScratch,
        existingStrokePolylines: [shortMinus],
        existingStrokeBounds: [_boundsOf(shortMinus)],
        existingShapes: const [],
        enableLog: false,
      );
      expect(res.isScratch, isTrue, reason: 'reason=${res.reason}');
      expect(res.hitStrokeIndices, equals([0]));
    });
  });

  group('GestureEraser negatives & no-strikethrough (must return false)', () {
    final letters = <String, List<Offset>>{
      'o': _genO(),
      'O': _genO(rx: 42, ry: 50, turns: 1.12),
      '0': _genZero(),
      'g': _genG(),
      'a': _genA(),
      'e': _genE(),
      '8': _gen8(),
      'samekh_ס': _genHebrewSamekh(),
      'mem_sofit_ם': _genHebrewMemSofit(),
      'm': _genLetterM(),
      'w': _genLetterW(),
    };

    test('all letters in empty space return false', () {
      for (final entry in letters.entries) {
        final res = GestureEraser.evaluate(
          scratchRawPoints: entry.value,
          existingStrokePolylines: const [],
          existingStrokeBounds: const [],
          existingShapes: const [],
          enableLog: false,
        );
        expect(res.isScratch, isFalse, reason: '${entry.key} in blank space must NEVER erase');
      }
    });

    test('all letters grazing a neighboring letter once return false', () {
      for (final entry in letters.entries) {
        final neighbor = _grazingNeighborFor(entry.value);
        final res = GestureEraser.evaluate(
          scratchRawPoints: entry.value,
          existingStrokePolylines: [neighbor],
          existingStrokeBounds: [_boundsOf(neighbor)],
          existingShapes: const [],
          enableLog: false,
        );
        expect(
          res.isScratch,
          isFalse,
          reason: '${entry.key} grazing neighbor must NEVER erase (reason=${res.reason}, hits=${res.crossEvents})',
        );
      }
    });

    test('single-loop letters (o, O, 0, a, e, ס, ם) vetoed even directly on top of ink', () {
      final existingLine = [const Offset(50, 100), const Offset(150, 100)];
      final loopLetters = <String, List<Offset>>{
        'o': _genO(),
        'O': _genO(rx: 42, ry: 50, turns: 1.12),
        '0': _genZero(),
        'g': _genG(),
        'a': _genA(),
        'e': _genE(),
        'samekh_ס': _genHebrewSamekh(),
        'mem_sofit_ם': _genHebrewMemSofit(),
      };

      for (final entry in loopLetters.entries) {
        final res = GestureEraser.evaluate(
          scratchRawPoints: entry.value,
          existingStrokePolylines: [existingLine],
          existingStrokeBounds: [_boundsOf(existingLine)],
          existingShapes: const [],
          enableLog: false,
        );
        expect(res.isScratch, isFalse, reason: '${entry.key} over ink must be vetoed');
        expect(res.hitStrokeIndices, isEmpty);
      }
    });

    test('writing "o" followed by "s" very close NEVER erases in Sensible, Normal, or Strict', () {
      final letterO = _genO(cx: 100, cy: 100, rx: 9, ry: 12, turns: 1.15);
      final oBounds = _boundsOf(letterO);

      // Test both 's' right beside 'o' (2px gap) and barely touching 'o' on its right edge
      final tightS1 = _genLetterS(cx: oBounds.right + 10.0, cy: 100, scale: 14);
      final tightS2 = _genLetterS(cx: oBounds.right + 6.0, cy: 100, scale: 14);

      for (final sens in [0, 1, 2]) {
        for (final sStroke in [tightS1, tightS2]) {
          final res = GestureEraser.evaluate(
            scratchRawPoints: sStroke,
            existingStrokePolylines: [letterO],
            existingStrokeBounds: [oBounds],
            existingShapes: const [],
            sensitivity: sens,
            enableLog: false,
          );
          expect(
            res.isScratch,
            isFalse,
            reason: '"os" must NEVER erase at sens=$sens (reason=${res.reason}, rev=${res.maxReversals}, hits=${res.crossEvents})',
          );
        }
      }
    });

    test('simple straight strikethrough line never erases (NO strikethrough)', () {
      final wordStrokes = <List<Offset>>[
        [const Offset(70, 80), const Offset(70, 120)],
        [const Offset(100, 80), const Offset(100, 120)],
        [const Offset(130, 80), const Offset(130, 120)],
      ];
      final strikethrough = [
        for (int i = 0; i <= 20; i++) Offset(50.0 + i * 5.0, 100.0),
      ];
      final res = GestureEraser.evaluate(
        scratchRawPoints: strikethrough,
        existingStrokePolylines: wordStrokes,
        existingStrokeBounds: [for (final s in wordStrokes) _boundsOf(s)],
        existingShapes: const [],
        enableLog: false,
      );
      expect(res.isScratch, isFalse);
    });
  });

  group('GestureEraser surgical erasure & sensitivity', () {
    test('erases ONLY crossed strokes, never neighboring digits or bbox-only strokes', () {
      final crossedDigit = [const Offset(100, 75), const Offset(100, 125)];
      final neighborDigit = [const Offset(175, 75), const Offset(175, 125)];
      final bboxOnlyLShape = [
        const Offset(20, 165),
        const Offset(185, 165),
        const Offset(185, 55),
      ];

      final scratch = _genRoundedUScribble(cx: 100, cy: 100, ampX: 38, driftY: 22, passes: 4);
      final res = GestureEraser.evaluate(
        scratchRawPoints: scratch,
        existingStrokePolylines: [crossedDigit, neighborDigit, bboxOnlyLShape],
        existingStrokeBounds: [
          _boundsOf(crossedDigit),
          _boundsOf(neighborDigit),
          _boundsOf(bboxOnlyLShape),
        ],
        existingShapes: const [],
        enableLog: false,
      );

      expect(res.isScratch, isTrue);
      expect(res.hitStrokeIndices, equals([0]));
    });

    test('sensitivity controls reversal strictness (3-pass over ink works in Sensible, rejected in Strict)', () {
      final wordStrokes = <List<Offset>>[
        [const Offset(80, 75), const Offset(80, 125)],
        [const Offset(100, 75), const Offset(100, 125)],
        [const Offset(120, 75), const Offset(120, 125)],
      ];
      final wordBounds = [for (final s in wordStrokes) _boundsOf(s)];
      final threePass = _genZigZag(passes: 3, width: 90, height: 28);

      final sensible = GestureEraser.evaluate(
        scratchRawPoints: threePass,
        existingStrokePolylines: wordStrokes,
        existingStrokeBounds: wordBounds,
        existingShapes: const [],
        sensitivity: 0,
        enableLog: false,
      );
      final strict = GestureEraser.evaluate(
        scratchRawPoints: threePass,
        existingStrokePolylines: wordStrokes,
        existingStrokeBounds: wordBounds,
        existingShapes: const [],
        sensitivity: 2,
        enableLog: false,
      );

      expect(sensible.isScratch, isTrue, reason: 'reason=${sensible.reason}');
      expect(strict.isScratch, isFalse);
    });
  });

  group('GestureEraser realistic 1000px-page regression suite', () {
    List<Offset> _genLetterZ({double cx = 400, double cy = 300, double scale = 26}) {
      const ctrl = [
        Offset(-0.6, -0.6),
        Offset(0.6, -0.6),
        Offset(-0.6, 0.6),
        Offset(0.65, 0.6),
      ];
      final pts = <Offset>[];
      for (int i = 0; i < ctrl.length - 1; i++) {
        for (int s = 0; s < 6; s++) {
          final t = s / 6.0;
          pts.add(Offset(
            cx + (ctrl[i].dx + t * (ctrl[i + 1].dx - ctrl[i].dx)) * scale,
            cy + (ctrl[i].dy + t * (ctrl[i + 1].dy - ctrl[i].dy)) * scale,
          ));
        }
      }
      pts.add(Offset(cx + ctrl.last.dx * scale, cy + ctrl.last.dy * scale));
      return pts;
    }

    List<Offset> _genShortSignature({double cx = 400, double cy = 500}) {
      // Realistic cursive signature with flowing loops and horizontal tail (no tight scrubbing)
      return [
        for (int i = 0; i <= 60; i++)
          () {
            final t = i / 60.0;
            final x = cx - 90.0 + 180.0 * t + 14.0 * math.sin(t * 4 * math.pi);
            final y = cy - 22.0 * math.sin(t * 3 * math.pi) * (1.0 - 0.5 * t);
            return Offset(x, y);
          }(),
      ];
    }

    test('positives: fast horizontal, diagonal, short-over-word, and tight zigzag ALL erase', () {
      final wordStrokes = <List<Offset>>[
        [const Offset(340, 285), const Offset(340, 315)],
        [const Offset(375, 285), const Offset(375, 315)],
        [const Offset(410, 285), const Offset(410, 315)],
        [const Offset(445, 285), const Offset(445, 315)],
      ];
      final wordBounds = [for (final s in wordStrokes) _boundsOf(s)];

      final cases = <String, List<Offset>>{
        'fast_horizontal_1000px': _genWideFastM11Scribble(cx: 395, cy: 300, width: 110, ampY: 11),
        'diagonal_scribble_1000px': _genZigZag(cx: 395, cy: 300, width: 120, height: 42, passes: 5, angleRad: 0.65),
        'short_over_word_1000px': _genZigZag(cx: 395, cy: 300, width: 58, height: 26, passes: 4, angleRad: 0.1),
        'tight_zigzag_1000px': _genZigZag(cx: 395, cy: 300, width: 70, height: 18, passes: 6, angleRad: -0.15),
      };

      for (final entry in cases.entries) {
        final res = GestureEraser.evaluate(
          scratchRawPoints: entry.value,
          existingStrokePolylines: wordStrokes,
          existingStrokeBounds: wordBounds,
          existingShapes: const [],
          sensitivity: 1,
          enableLog: false,
        );
        expect(
          res.isScratch,
          isTrue,
          reason: '${entry.key} MUST erase (reason=${res.reason}, rev=${res.maxReversals}, hits=${res.crossEvents})',
        );
      }
    });

    test('negatives: cursive m/w/z/e/s, underline, 1.5-turn closed spiral, short signature, and long straight line NEVER erase', () {
      // Existing word written above/beside the test strokes
      final existingWord = <List<Offset>>[
        [const Offset(340, 260), const Offset(340, 290)],
        [const Offset(380, 260), const Offset(380, 290)],
        [const Offset(420, 260), const Offset(420, 290)],
      ];
      final existingBounds = [for (final s in existingWord) _boundsOf(s)];

      final negatives = <String, List<Offset>>{
        'cursive_m_beside_word': _genLetterM(cx: 460, cy: 275, scale: 26),
        'cursive_w_beside_word': _genLetterW(cx: 460, cy: 275, scale: 26),
        'cursive_z_over_ink': _genLetterZ(cx: 380, cy: 275, scale: 26),
        'cursive_e_over_ink': _genE(cx: 380, cy: 275, scale: 26),
        'cursive_s_over_ink': _genLetterS(cx: 380, cy: 275, scale: 18),
        'underline_below_word': [
          for (int i = 0; i <= 24; i++) Offset(320.0 + i * 6.0, 298.0),
        ],
        'closed_1_5_turn_spiral_over_ink': _genO(cx: 380, cy: 275, rx: 32, ry: 28, turns: 1.5),
        'short_signature_in_blank': _genShortSignature(cx: 400, cy: 500),
        'long_straight_line_across_word': [
          for (int i = 0; i <= 30; i++) Offset(260.0 + i * 10.0, 275.0),
        ],
      };

      for (final entry in negatives.entries) {
        final res = GestureEraser.evaluate(
          scratchRawPoints: entry.value,
          existingStrokePolylines: existingWord,
          existingStrokeBounds: existingBounds,
          existingShapes: const [],
          sensitivity: 1,
          enableLog: false,
        );
        expect(
          res.isScratch,
          isFalse,
          reason: '${entry.key} MUST NOT erase (reason=${res.reason}, rev=${res.maxReversals}, hits=${res.crossEvents})',
        );
      }
    });
  });
}
