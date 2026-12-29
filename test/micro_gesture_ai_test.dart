import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/micro_gesture_ai.dart';

List<Offset> _genO({double cx = 100, double cy = 100, double rx = 35, double ry = 42, double turns = 1.15}) {
  const n = 48;
  return [
    for (int i = 0; i < n; i++)
      Offset(
        cx + rx * math.cos(turns * 2 * math.pi * i / (n - 1)),
        cy + ry * math.sin(turns * 2 * math.pi * i / (n - 1)),
      ),
  ];
}

List<Offset> _genG({double cx = 100, double cy = 100, double scale = 40}) {
  final pts = <Offset>[];
  // Top closed bowl
  for (int i = 0; i < 30; i++) {
    final a = -0.3 - 2 * math.pi * (i / 29.0);
    pts.add(Offset(cx + 0.45 * scale * math.cos(a), cy + (-0.35 + 0.42 * math.sin(a)) * scale));
  }
  // Downward stem + bottom loop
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

List<Offset> _gen8({double cx = 100, double cy = 100, double scale = 45}) {
  const n = 56;
  return [
    for (int i = 0; i < n; i++)
      Offset(
        cx + 0.5 * scale * math.sin(4 * math.pi * i / (n - 1)),
        cy + 0.95 * scale * math.sin(2 * math.pi * i / (n - 1)),
      ),
  ];
}

List<Offset> _genInfinity({double cx = 100, double cy = 100, double scale = 50}) {
  const n = 56;
  return [
    for (int i = 0; i < n; i++)
      Offset(
        cx + 1.0 * scale * math.sin(2 * math.pi * i / (n - 1)),
        cy + 0.48 * scale * math.sin(4 * math.pi * i / (n - 1)),
      ),
  ];
}

List<Offset> _genHebrewSamekh({double cx = 100, double cy = 100, double scale = 45}) {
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

void main() {
  group('MicroGestureAI MLP classifier', () {
    test('rejects round letters and hard negatives (o, double-o, g, 8, ס, ∞, m)', () {
      final negatives = <String, List<Offset>>{
        'o': _genO(),
        'double_o': _genO(turns: 2.05),
        'g': _genG(),
        '8': _gen8(),
        'samekh_ס': _genHebrewSamekh(),
        'infinity_∞': _genInfinity(),
        'm': _genLetterM(),
      };

      for (final entry in negatives.entries) {
        final prob = MicroGestureAI.predictProbability(entry.value);
        expect(
          prob,
          lessThan(MicroGestureAI.threshold),
          reason: '${entry.key} should NOT be classified as a scratch (prob=$prob)',
        );
      }
    });

    test('detects real horizontal, diagonal, and vertical scratch-out zig-zags', () {
      final positives = <String, List<Offset>>{
        'horiz_6': _genZigZag(passes: 6, angleRad: 0.0),
        'diag_7': _genZigZag(passes: 7, angleRad: math.pi / 4),
        'vert_6': _genZigZag(passes: 6, angleRad: math.pi / 2),
        'horiz_4': _genZigZag(passes: 4, width: 110, height: 32),
      };

      for (final entry in positives.entries) {
        final prob = MicroGestureAI.predictProbability(entry.value);
        expect(
          prob,
          greaterThanOrEqualTo(MicroGestureAI.threshold),
          reason: '${entry.key} SHOULD be classified as a scratch (prob=$prob)',
        );
      }
    });

    test('feature extraction is scale-invariant', () {
      final small = _genZigZag(cx: 50, cy: 50, width: 60, height: 20, passes: 6);
      final large = _genZigZag(cx: 300, cy: 400, width: 240, height: 80, passes: 6);
      final fSmall = MicroGestureAI.extractFeatures(small);
      final fLarge = MicroGestureAI.extractFeatures(large);
      for (int i = 0; i < MicroGestureAI.numFeatures; i++) {
        expect(fSmall[i], closeTo(fLarge[i], 1e-4), reason: 'Feature $i must be scale-invariant');
      }
    });
  });

  group('MicroGestureAI physical guardrails & geometric intersection', () {
    test('never erases when writing o or g directly on top of existing ink', () {
      final existingLine = [const Offset(60, 100), const Offset(140, 100)];
      for (final stroke in [_genO(), _genO(turns: 2.0), _genG(), _genHebrewSamekh()]) {
        final res = MicroGestureAI.evaluateScratch(
          scratchRawPoints: stroke,
          existingStrokePolylines: [existingLine],
          existingStrokeBounds: [_boundsOf(existingLine)],
          existingShapes: const [],
        );
        expect(res.isScratch, isFalse);
        expect(res.hitStrokeIndices, isEmpty);
      }
    });

    test('rejects short/tiny scratch or scratch with fewer than 4 passes', () {
      final existing = [const Offset(80, 100), const Offset(120, 100)];
      // Only 2 passes
      final twoPasses = _genZigZag(passes: 2, width: 100, height: 30);
      final resShort = MicroGestureAI.evaluateScratch(
        scratchRawPoints: twoPasses,
        existingStrokePolylines: [existing],
        existingStrokeBounds: [_boundsOf(existing)],
        existingShapes: const [],
      );
      expect(resShort.isScratch, isFalse);

      // Tiny 10px scratch
      final tiny = _genZigZag(passes: 6, width: 10, height: 4);
      final resTiny = MicroGestureAI.evaluateScratch(
        scratchRawPoints: tiny,
        existingStrokePolylines: [existing],
        existingStrokeBounds: [_boundsOf(existing)],
        existingShapes: const [],
      );
      expect(resTiny.isScratch, isFalse);
    });

    test('erases ONLY geometrically crossed strokes, never neighboring strokes whose bbox merely overlaps', () {
      // Stroke 0: vertical line right through the middle of the scratch (crossed >= 5 times)
      final crossedStroke = [const Offset(100, 70), const Offset(100, 130)];
      // Stroke 1: L-shaped stroke whose bounding box overlaps the scratch's bbox,
      //           but whose actual segments stay well outside (> 18px away) from the scratch.
      final nearbyBboxOnlyStroke = [
        const Offset(30, 145),
        const Offset(170, 145),
        const Offset(170, 65),
      ];

      final scratch = _genZigZag(cx: 100, cy: 100, width: 100, height: 36, passes: 6);
      final res = MicroGestureAI.evaluateScratch(
        scratchRawPoints: scratch,
        existingStrokePolylines: [crossedStroke, nearbyBboxOnlyStroke],
        existingStrokeBounds: [_boundsOf(crossedStroke), _boundsOf(nearbyBboxOnlyStroke)],
        existingShapes: const [],
      );

      expect(res.isScratch, isTrue);
      expect(res.confidence, greaterThanOrEqualTo(MicroGestureAI.threshold));
      expect(res.hitStrokeIndices, equals([0]));
    });

    test('requires at least 2 real geometric crossings to erase', () {
      // A short line that only crosses the very first pass of the scratch once
      final singleTouch = [const Offset(100, 60), const Offset(100, 77)];
      final scratch = _genZigZag(cx: 100, cy: 100, width: 100, height: 60, passes: 6);
      final res = MicroGestureAI.evaluateScratch(
        scratchRawPoints: scratch,
        existingStrokePolylines: [singleTouch],
        existingStrokeBounds: [_boundsOf(singleTouch)],
        existingShapes: const [],
      );
      expect(res.isScratch, isFalse);
    });
  });
}
