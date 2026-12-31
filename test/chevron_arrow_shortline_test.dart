import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/shape_pen.dart';

List<Offset> _sampleSegment(Offset a, Offset b, {int steps = 10}) => [
  for (int i = 0; i <= steps; i++) Offset.lerp(a, b, i / steps)!,
];

void main() {
  setUpAll(FlavorConfig.setup);

  group('Part A.1 & A.2: Symmetric chevrons and clean square-cap arrows', () {
    test('unequal "<" chevron (80 px and 45 px arms) is normalized to exact equal symmetric arms', () {
      const tip = Offset(100, 200);
      // Upper arm: 80 px at -35° from +X
      final arm1 = Offset(
        tip.dx + 80.0 * math.cos(-35.0 * math.pi / 180.0),
        tip.dy + 80.0 * math.sin(-35.0 * math.pi / 180.0),
      );
      // Lower arm: 45 px at +41° from +X
      final arm2 = Offset(
        tip.dx + 45.0 * math.cos(41.0 * math.pi / 180.0),
        tip.dy + 45.0 * math.sin(41.0 * math.pi / 180.0),
      );

      final rawPts = <Offset>[
        ..._sampleSegment(arm1, tip, steps: 10),
        ..._sampleSegment(tip, arm2, steps: 8).skip(1),
      ];

      final detected = ShapeRecognizer.recognizeOnLift(rawPts, enabled: true);
      expect(detected, isA<DetectedChevron>());
      final c = detected as DetectedChevron;

      final len1 = (c.arm1 - c.tip).distance;
      final len2 = (c.arm2 - c.tip).distance;
      const expectedAvgLen = (80.0 + 45.0) / 2.0; // 62.5 px

      expect(len1, closeTo(expectedAvgLen, 0.01));
      expect(len2, closeTo(expectedAvgLen, 0.01));
      expect(len1, closeTo(len2, 1e-6));

      // Bisector was within 12° of +X (0°), so arms must be exact horizontal mirror
      expect(c.arm1.dx, closeTo(c.arm2.dx, 0.01));
      expect((c.arm1.dy - c.tip.dy).abs(), closeTo((c.arm2.dy - c.tip.dy).abs(), 0.01));
    });

    test('EditableLine arrow has symmetric ±32° wings and retracted shaft with squareCaps=true', () {
      final arrow = EditableLine(
        id: 'arr_1',
        start: const Offset(50, 100),
        end: const Offset(200, 100),
        color: const Color(0xFF000000),
        strokeWidth: 8.0,
        squareCaps: true,
        isArrow: true,
      );

      final (wing1, wing2) = arrow.computeArrowWings();
      final w1Len = (wing1 - arrow.end).distance;
      final w2Len = (wing2 - arrow.end).distance;
      expect(w1Len, closeTo(w2Len, 1e-6));

      // Angle of each wing relative to reverse shaft (-X) must be exactly 32°
      final u1 = (wing1 - arrow.end) / w1Len;
      final u2 = (wing2 - arrow.end) / w2Len;
      final ang1 = math.acos((-u1.dx).clamp(-1.0, 1.0)) * 180.0 / math.pi;
      final ang2 = math.acos((-u2.dx).clamp(-1.0, 1.0)) * 180.0 / math.pi;
      expect(ang1, closeTo(32.0, 0.01));
      expect(ang2, closeTo(32.0, 0.01));

      // Shaft end is retracted by strokeWidth * 0.55 = 4.4 px behind tip (200, 100)
      final shaftEnd = arrow.computeShaftEnd();
      expect(shaftEnd.dx, closeTo(200.0 - 8.0 * 0.55, 0.01));
      expect(shaftEnd.dy, closeTo(100.0, 0.01));
      // Even with StrokeCap.square (+0.5 * strokeWidth = +4.0 px), shaft never protrudes past tip!
      expect(shaftEnd.dx + arrow.strokeWidth * 0.5, lessThan(arrow.end.dx));

      // Vertex join: miter for normal angle (64°), bevel fallback for ultra-acute (< 30°)
      expect(
        EditableShape.resolveVertexJoin(wing1, arrow.end, wing2, true),
        StrokeJoin.miter,
      );
      expect(
        EditableShape.resolveVertexJoin(
          const Offset(0, -10),
          const Offset(100, 0),
          const Offset(0, 10),
          true,
        ),
        StrokeJoin.bevel,
      );
    });

    test('ShapePen arrow with evoruSquareLineCaps=true separates retracted shaft and continuous V-head', () {
      stows.evoruSquareLineCaps.value = true;
      addTearDown(() => stows.evoruSquareLineCaps.value = false);

      final page = EditorPage();
      final pen = ShapePen()
        ..selectedShape = ShapeKind.arrow
        ..options.size = 6.0;
      pen.onDragStart(const Offset(40, 120), page, 0, null);
      pen.onDragUpdate(const Offset(220, 120), null);
      final stroke = pen.onDragEnd();

      expect(stroke, isNotNull);
      expect(stroke!.hasSquareCaps, isTrue);
      final geom = stroke.vectorArrowGeometry;
      expect(geom, isNotNull);
      expect(geom!.retractedShaftEnd.dx, lessThan(geom.tip.dx));
      expect(
        geom.retractedShaftEnd.dx + stroke.options.size * 0.5,
        lessThan(geom.tip.dx),
      );
      expect(stroke.vectorPolylineJoin, StrokeJoin.miter);
      // Verify vectorPolylinePath builds cleanly with 2 contours (shaft + continuous V-head)
      final metrics = stroke.vectorPolylinePath.computeMetrics().toList();
      expect(metrics, hasLength(2));
    });
  });

  group('Part A.3: Short straight line recognition on lift (evoruAutoShapeOnLift)', () {
    test('28 px straight line IS straightened when enabled, untouched when disabled', () {
      final line28 = _sampleSegment(
        const Offset(100, 100),
        const Offset(128, 100.5),
        steps: 7,
      );

      expect(
        ShapeRecognizer.recognizeOnLift(line28, enabled: false),
        isNull,
        reason: 'Must never run when evoruAutoShapeOnLift == false',
      );

      final detected = ShapeRecognizer.recognizeOnLift(line28, enabled: true);
      expect(detected, isA<DetectedLine>());
    });

    test('10 px tap is ignored on lift', () {
      final tap10 = _sampleSegment(
        const Offset(100, 100),
        const Offset(110, 100),
        steps: 4,
      );
      expect(ShapeRecognizer.recognizeOnLift(tap10, enabled: true), isNull);
    });

    test('30 px curved arc (like letter "c") is NOT flattened to a line', () {
      // Semicircular "c"-like arc with diameter ~30 px (radius 15 px)
      final arcPts = <Offset>[];
      const cx = 120.0;
      const cy = 120.0;
      const r = 15.0;
      for (int i = 0; i <= 16; i++) {
        final t = i / 16.0;
        final ang = (0.35 + t * 1.30) * math.pi; // ~63° to ~297°
        arcPts.add(Offset(cx + r * math.cos(ang), cy + r * math.sin(ang)));
      }
      // Modo Formas: a "c" arc may become a paren/parabola, but it
      // must NEVER be flattened into a straight line.
      expect(
        ShapeRecognizer.recognizeOnLift(arcPts, enabled: true),
        isNot(isA<DetectedLine>()),
        reason: 'Curved 30 px "c" arc must NEVER be flattened into a line',
      );
    });
  });

  group('Canonical symmetric default arrow (1-stroke, 2-stroke, 3-stroke)', () {
    void verifyCanonicalArrow(
      Offset tail,
      Offset tip, {
      required bool squareCaps,
    }) {
      final stroke = Stroke.createCanonicalArrow(
        tail: tail,
        tip: tip,
        color: const Color(0xFF000000),
        strokeWidth: 6.0,
        squareCaps: squareCaps,
        page: EditorPage(),
      );
      final geom = stroke.vectorArrowGeometry;
      expect(geom, isNotNull);
      expect((geom!.start - tail).distance, lessThan(0.5));
      expect((geom.tip - tip).distance, lessThan(0.5));

      final w1 = geom.wing1 - geom.tip;
      final w2 = geom.wing2 - geom.tip;
      final l1 = w1.distance;
      final l2 = w2.distance;
      expect(l1, greaterThan(10.0));
      expect(l1, closeTo(l2, 1e-4));

      final shaft = geom.tip - geom.start;
      final u = shaft / shaft.distance;
      final back = Offset(-u.dx, -u.dy);
      final ang1 =
          math.acos(((w1.dx * back.dx + w1.dy * back.dy) / l1).clamp(-1.0, 1.0)) *
          180.0 /
          math.pi;
      final ang2 =
          math.acos(((w2.dx * back.dx + w2.dy * back.dy) / l2).clamp(-1.0, 1.0)) *
          180.0 /
          math.pi;
      expect(ang1, closeTo(32.0, 0.05));
      expect(ang2, closeTo(32.0, 0.05));

      // Wings sit symmetrically on opposite sides of shaft axis
      final cross1 = u.dx * w1.dy - u.dy * w1.dx;
      final cross2 = u.dx * w2.dy - u.dy * w2.dx;
      expect(cross1 * cross2, lessThan(0));

      // Shaft retracted slightly behind tip along -u
      final retractProj =
          (geom.tip.dx - geom.retractedShaftEnd.dx) * u.dx +
          (geom.tip.dy - geom.retractedShaftEnd.dy) * u.dy;
      expect(retractProj, greaterThan(0.0));
      if (squareCaps) {
        expect(retractProj, greaterThan(stroke.options.size * 0.5));
        expect(stroke.vectorPolylineJoin, StrokeJoin.miter);
      } else {
        expect(stroke.vectorPolylineJoin, StrokeJoin.round);
      }

      // Single joined V-head path + separate retracted shaft subpath
      expect(stroke.vectorPolylinePath.computeMetrics().length, 2);

      // .sbn2 JSON roundtrip preserves canonical arrow geometry
      final restored = Stroke.fromJson(
        stroke.toJson(),
        fileVersion: 17,
        pageIndex: 0,
        page: EditorPage(),
      );
      expect(restored.vectorArrowGeometry, isNotNull);
    }

    test('1-stroke crooked arrow snaps to canonical symmetric default arrow', () {
      // Hand-drawn 1-stroke arrow with crooked unequal barb
      final pts = <Offset>[
        ..._sampleSegment(const Offset(50, 100), const Offset(210, 100), steps: 12),
        ..._sampleSegment(const Offset(210, 100), const Offset(175, 72), steps: 6).skip(1),
        ..._sampleSegment(const Offset(175, 72), const Offset(210, 100), steps: 4).skip(1),
        ..._sampleSegment(const Offset(210, 100), const Offset(192, 118), steps: 4).skip(1),
      ];
      final detected = ShapeRecognizer.recognizeOnLift(pts, enabled: true);
      expect(detected, isA<DetectedArrow>());
      final arrow = detected as DetectedArrow;
      verifyCanonicalArrow(arrow.start, arrow.end, squareCaps: true);
      verifyCanonicalArrow(arrow.start, arrow.end, squareCaps: false);
    });

    test('2-stroke crooked shaft + V-head snaps to canonical symmetric default arrow', () {
      final shaft = _sampleSegment(
        const Offset(40, 200),
        const Offset(220, 200),
        steps: 10,
      );
      // Crooked, asymmetric, slightly offset V-head near (220, 200)
      final crookedV = <Offset>[
        ..._sampleSegment(const Offset(175, 165), const Offset(224, 198), steps: 6),
        ..._sampleSegment(const Offset(224, 198), const Offset(202, 222), steps: 6).skip(1),
      ];
      final match = ShapeRecognizer.tryRecognizeMultiStrokeArrow([shaft, crookedV]);
      expect(match, isNotNull);
      expect(match!.consumedStrokeCount, 2);
      verifyCanonicalArrow(match.tail, match.tip, squareCaps: true);
      verifyCanonicalArrow(match.tail, match.tip, squareCaps: false);
    });

    test('3-stroke crooked shaft + wing1 + wing2 snaps to canonical symmetric default arrow', () {
      final shaft = _sampleSegment(
        const Offset(60, 320),
        const Offset(240, 320),
        steps: 10,
      );
      final wing1 = _sampleSegment(
        const Offset(242, 318),
        const Offset(200, 285),
        steps: 6,
      );
      final wing2 = _sampleSegment(
        const Offset(236, 324),
        const Offset(222, 345),
        steps: 6,
      );
      final match = ShapeRecognizer.tryRecognizeMultiStrokeArrow([
        shaft,
        wing1,
        wing2,
      ]);
      expect(match, isNotNull);
      expect(match!.consumedStrokeCount, 3);
      verifyCanonicalArrow(match.tail, match.tip, squareCaps: true);
      verifyCanonicalArrow(match.tail, match.tip, squareCaps: false);
    });
  });
}
