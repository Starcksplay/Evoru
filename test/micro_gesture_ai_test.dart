import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/micro_gesture_ai.dart';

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
  // Square-ish closed loop (ם)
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

List<Offset> _genZigZag({
  double cx = 100,
  double cy = 100,
  double width = 120,
  double height = 40,
  int passes = 6,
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

/// Fast human scribble with smooth rounded U-turns (cosine back-and-forth with drift).
List<Offset> _genRoundedUScribble({
  double cx = 100,
  double cy = 100,
  double ampX = 55,
  double driftY = 24,
  int passes = 4,
  double angleRad = 0.0,
}) {
  final n = passes * 12;
  final c = math.cos(angleRad);
  final s = math.sin(angleRad);
  return [
    for (int i = 0; i < n; i++)
      () {
        final t = i / (n - 1);
        final ang = passes * math.pi * t;
        final lx = ampX * math.cos(ang);
        final ly = driftY * (t - 0.5) + 7.0 * math.sin(ang);
        return Offset(cx + lx * c - ly * s, cy + lx * s + ly * c);
      }(),
  ];
}

/// Tight 3-turn spiral scribble over a word.
List<Offset> _genTightSpiral({
  double cx = 100,
  double cy = 100,
  double rx = 38,
  double ry = 24,
  double turns = 3.0,
}) {
  const n = 96;
  return [
    for (int i = 0; i < n; i++)
      () {
        final t = i / (n - 1);
        final a = turns * 2 * math.pi * t;
        final scale = 0.55 + 0.45 * t;
        return Offset(
          cx + rx * scale * math.cos(a) + (t - 0.5) * 28.0,
          cy + ry * scale * math.sin(a),
        );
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

/// Creates a neighboring vertical letter stroke positioned so that `letter`
/// barely grazes it once on its left edge (1 single contact, never a back-and-forth scratch).
List<Offset> _grazingNeighborFor(List<Offset> letter) {
  final b = _boundsOf(letter);
  // Place a vertical stem right at the leftmost edge of the letter,
  // offset slightly so only 1 edge point grazes it.
  final x = b.left - 8.0;
  return [Offset(x, b.top - 5.0), Offset(x, b.bottom + 5.0)];
}

void main() {
  group('MicroGestureAI realistic human scribbles (must return true)', () {
    test('detects horizontal zig-zag, diagonal zig-zag, rounded U-turn, 3-pass short, and 3-turn spiral over ink', () {
      // Simulated word (3 strokes) centered around (100, 100)
      final wordStrokes = <List<Offset>>[
        [const Offset(65, 85), const Offset(65, 115)],
        [const Offset(100, 82), const Offset(100, 118)],
        [const Offset(135, 85), const Offset(135, 115)],
      ];
      final wordBounds = [for (final s in wordStrokes) _boundsOf(s)];

      final positives = <String, List<Offset>>{
        'zigzag_horizontal': _genZigZag(passes: 5, width: 120, height: 34, angleRad: 0.0),
        'zigzag_diagonal': _genZigZag(passes: 4, width: 110, height: 34, angleRad: math.pi / 4),
        'rounded_u_fast': _genRoundedUScribble(passes: 4, ampX: 52, driftY: 22, angleRad: 0.12),
        'rounded_u_diagonal': _genRoundedUScribble(passes: 3, ampX: 48, driftY: 20, angleRad: math.pi / 4),
        'short_3pass_zigzag': _genZigZag(passes: 3, width: 80, height: 26, angleRad: 0.25),
        'tight_3turn_spiral': _genTightSpiral(turns: 3.0),
      };

      for (final entry in positives.entries) {
        final res = MicroGestureAI.evaluateScratch(
          scratchRawPoints: entry.value,
          existingStrokePolylines: wordStrokes,
          existingStrokeBounds: wordBounds,
          existingShapes: const [],
        );
        expect(
          res.isScratch,
          isTrue,
          reason: '${entry.key} SHOULD trigger scratch erase (conf=${res.confidence})',
        );
        expect(res.hitStrokeIndices, isNotEmpty);
      }
    });

    test('erases a short minus sign with a short 3-pass diagonal scribble', () {
      final shortMinus = [const Offset(91, 100), const Offset(109, 100)];
      final shortDiagScratch = _genRoundedUScribble(
        cx: 100,
        cy: 100,
        ampX: 28,
        driftY: 16,
        passes: 3,
        angleRad: math.pi / 4,
      );
      final res = MicroGestureAI.evaluateScratch(
        scratchRawPoints: shortDiagScratch,
        existingStrokePolylines: [shortMinus],
        existingStrokeBounds: [_boundsOf(shortMinus)],
        existingShapes: const [],
      );
      expect(res.isScratch, isTrue, reason: 'conf=${res.confidence}');
      expect(res.hitStrokeIndices, equals([0]));
    });
  });

  group('MicroGestureAI anti-o/g & ink-lock negatives (must return false)', () {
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
    };

    test('all letters in empty space return false', () {
      for (final entry in letters.entries) {
        final res = MicroGestureAI.evaluateScratch(
          scratchRawPoints: entry.value,
          existingStrokePolylines: const [],
          existingStrokeBounds: const [],
          existingShapes: const [],
        );
        expect(
          res.isScratch,
          isFalse,
          reason: '${entry.key} in blank space must NEVER erase',
        );
      }
    });

    test('all letters grazing a neighboring letter once return false', () {
      for (final entry in letters.entries) {
        final neighbor = _grazingNeighborFor(entry.value);
        final res = MicroGestureAI.evaluateScratch(
          scratchRawPoints: entry.value,
          existingStrokePolylines: [neighbor],
          existingStrokeBounds: [_boundsOf(neighbor)],
          existingShapes: const [],
        );
        expect(
          res.isScratch,
          isFalse,
          reason: '${entry.key} grazing a neighbor once must NEVER erase (conf=${res.confidence})',
        );
      }
    });

    test('single-loop letters (o, O, 0, g, a, e, ס, ם) never erase even directly on top of a line', () {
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
        final res = MicroGestureAI.evaluateScratch(
          scratchRawPoints: entry.value,
          existingStrokePolylines: [existingLine],
          existingStrokeBounds: [_boundsOf(existingLine)],
          existingShapes: const [],
        );
        expect(
          res.isScratch,
          isFalse,
          reason: '${entry.key} directly over ink must be vetoed (conf=${res.confidence})',
        );
        expect(res.hitStrokeIndices, isEmpty);
      }
    });
  });

  group('MicroGestureAI selective erasure & sensitivity', () {
    test('erases ONLY geometrically crossed strokes, never distant neighboring strokes', () {
      final crossedStroke = [const Offset(100, 70), const Offset(100, 130)];
      // L-shaped stroke whose bounding box overlaps the scratch's bbox,
      // but whose actual segments stay > 25px away from the scratch.
      final nearbyBboxOnlyStroke = [
        const Offset(20, 155),
        const Offset(180, 155),
        const Offset(180, 55),
      ];

      final scratch = _genRoundedUScribble(cx: 100, cy: 100, ampX: 50, driftY: 28, passes: 5);
      final res = MicroGestureAI.evaluateScratch(
        scratchRawPoints: scratch,
        existingStrokePolylines: [crossedStroke, nearbyBboxOnlyStroke],
        existingStrokeBounds: [_boundsOf(crossedStroke), _boundsOf(nearbyBboxOnlyStroke)],
        existingShapes: const [],
      );

      expect(res.isScratch, isTrue);
      expect(res.hitStrokeIndices, equals([0]));
    });

    test('sensitivity mapping is strictly ordered (Sensible < Normal < Estricto)', () {
      final s0 = MicroGestureAI.thresholdForSensitivity(0);
      final s1 = MicroGestureAI.thresholdForSensitivity(1);
      final s2 = MicroGestureAI.thresholdForSensitivity(2);
      expect(s0, lessThan(s1));
      expect(s1, lessThan(s2));
    });
  });
}
