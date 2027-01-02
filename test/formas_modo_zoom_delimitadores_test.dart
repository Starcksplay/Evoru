import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/shape_recognizer.dart';

/// Densifies a polyline and adds a little deterministic hand noise.
List<Offset> densify(List<Offset> pts, {double noise = 0.8}) {
  final out = <Offset>[];
  var i = 0;
  for (int s = 0; s < pts.length - 1; s++) {
    for (int k = 0; k < 20; k++) {
      final p = Offset.lerp(pts[s], pts[s + 1], k / 20)!;
      out.add(p + Offset(math.sin(i * 1.7) * noise, math.cos(i * 2.3) * noise));
      i++;
    }
  }
  out.add(pts.last);
  return out;
}

List<Offset> delimiterPts(
  DelimiterKind kind, {
  required Offset start,
  required Offset end,
  required double depth,
  double noise = 0.8,
}) {
  final shape = EditableDelimiter(
    id: 'gen',
    kind: kind,
    start: start,
    end: end,
    depth: depth,
    color: const Color(0xFF000000),
    strokeWidth: 3,
  );
  return densify(shape.samplePoints(), noise: noise);
}

/// Vertical delimiter, drawn top -> bottom. depth > 0 bulges left
/// ({ [ (), depth < 0 bulges right (} ] )).
List<Offset> vertical(DelimiterKind kind, double depth) => delimiterPts(
      kind,
      start: const Offset(100, 50),
      end: const Offset(100, 150),
      depth: depth,
    );

/// Horizontal delimiter, drawn left -> right. depth > 0 bulges down
/// (underbrace etc.), depth < 0 bulges up.
List<Offset> horizontal(DelimiterKind kind, double depth) => delimiterPts(
      kind,
      start: const Offset(50, 100),
      end: const Offset(150, 100),
      depth: depth,
    );

List<Offset> circlePts(double r) => [
      for (int i = 0; i <= 48; i++)
        Offset(100 + r * math.cos(i / 48 * 2 * math.pi),
            100 + r * math.sin(i / 48 * 2 * math.pi)),
    ];

List<Offset> rectPts(double w, double h) => densify([
      Offset(100 - w / 2, 100 - h / 2),
      Offset(100 + w / 2, 100 - h / 2),
      Offset(100 + w / 2, 100 + h / 2),
      Offset(100 - w / 2, 100 + h / 2),
      Offset(100 - w / 2, 100 - h / 2),
    ], noise: 0.6);

List<Offset> trianglePts() => densify(const [
      Offset(100, 70),
      Offset(72, 118),
      Offset(128, 118),
      Offset(100, 70),
    ], noise: 0.6);

List<Offset> linePts() => densify(
    const [Offset(60, 100), Offset(140, 104)],
    noise: 0.5);

List<Offset> parabolaPts(double w, double d) => [
      for (int i = 0; i <= 40; i++)
        Offset(
          100 + (i / 40 - 0.5) * w,
          70 + d * math.pow(i / 20 - 1, 2).toDouble(),
        ),
    ];

List<Offset> atZoom(List<Offset> pts, double zoom) =>
    [for (final p in pts) p / zoom];

DetectedShape? lift(List<Offset> pts, {double zoom = 1.0}) =>
    ShapeRecognizer.recognizeOnLift(atZoom(pts, zoom),
        enabled: true, scale: zoom);

void main() {
  group('Modo Formas (Auto-formas ON) a cualquier zoom', () {
    final shapes = <String, (List<Offset>, Type)>{
      'o chica': (circlePts(16), DetectedOval),
      'rectangulo chico': (rectPts(44, 36), DetectedRect),
      'triangulo': (trianglePts(), DetectedPolygon),
      'linea': (linePts(), DetectedLine),
      'parabola': (parabolaPts(90, 45), DetectedParabola),
      'llave {': (vertical(DelimiterKind.brace, 22), DetectedDelimiter),
      'corchete [': (vertical(DelimiterKind.bracket, 18), DetectedDelimiter),
      'parentesis (': (vertical(DelimiterKind.paren, 20), DetectedDelimiter),
    };
    for (final zoom in [0.5, 1.0, 3.0, 5.0]) {
      for (final entry in shapes.entries) {
        test('${entry.key} a zoom ${zoom}x', () {
          final detected = lift(entry.value.$1, zoom: zoom);
          expect(detected.runtimeType, entry.value.$2,
              reason: '${entry.key} a ${zoom}x: $detected');
        });
      }
    }

    test('apagado no convierte nada', () {
      expect(
        ShapeRecognizer.recognizeOnLift(circlePts(16), enabled: false),
        isNull,
      );
    });

    test('tachado para borrar no se convierte con Auto-formas ON', () {
      final pts = <Offset>[];
      for (int i = 0; i <= 120; i++) {
        final t = i / 120;
        pts.add(Offset(200 * (0.5 - 0.5 * math.cos(t * math.pi * 10)),
            30 * math.sin(t * math.pi * 10)));
      }
      expect(ShapeRecognizer.isScratchLike(pts), isTrue);
      expect(lift(pts), isNull);
      expect(ShapeRecognizer.recognize(pts), isNull);
    });
  });

  group('delimitadores { } [ ] ( ) verticales y horizontales', () {
    for (final kind in DelimiterKind.values) {
      test('$kind vertical ambos lados', () {
        final left = lift(vertical(kind, 20)) as DetectedDelimiter;
        expect(left.kind, kind);
        expect(left.depth, greaterThan(0));
        final right = lift(vertical(kind, -20)) as DetectedDelimiter;
        expect(right.kind, kind);
        expect(right.depth, lessThan(0));
      });
      test('$kind horizontal ambos lados', () {
        List<Offset> horizPts(double depth) {
          if (kind != DelimiterKind.paren) return horizontal(kind, depth);
          // Horizontal paren requires fuller circular-arc shoulders (>= 0.62)
          // so flat quadratic parabolas stay DetectedParabola.
          return [
            for (int i = 0; i <= 48; i++)
              Offset(
                50.0 + 100.0 * i / 48,
                100.0 +
                    depth *
                        math.pow(math.sin(math.pi * i / 48), 0.55).toDouble(),
              ),
          ];
        }

        final down = lift(horizPts(20)) as DetectedDelimiter;
        expect(down.kind, kind);
        expect(down.depth, greaterThan(0));
        final up = lift(horizPts(-20)) as DetectedDelimiter;
        expect(up.kind, kind);
        expect(up.depth, lessThan(0));
      });
      test('$kind tambien en Hold-to-Snap', () {
        final detected = ShapeRecognizer.recognize(vertical(kind, 20));
        expect(detected, isA<DetectedDelimiter>());
        expect((detected as DetectedDelimiter).kind, kind);
      });
    }

    test('rectificacion de eje: 12 grados sale vertical exacto', () {
      const center = Offset(100, 100);
      const ang = 12 * math.pi / 180;
      final tilted = [
        for (final p in vertical(DelimiterKind.brace, 22))
          center +
              Offset(
                (p.dx - center.dx) * math.cos(ang) -
                    (p.dy - center.dy) * math.sin(ang),
                (p.dx - center.dx) * math.sin(ang) +
                    (p.dy - center.dy) * math.cos(ang),
              ),
      ];
      final d = lift(tilted) as DetectedDelimiter;
      expect(d.start.dx, closeTo(d.end.dx, 0.01));
    });

    test('no roba parabolas: profunda ni playa', () {
      // depth/span = 0.50 and 0.25; the shallow one has parabola
      // shoulders (~0.59), not paren shoulders (~0.72).
      expect(lift(parabolaPts(90, 45)), isA<DetectedParabola>());
      expect(lift(parabolaPts(200, 50)), isA<DetectedParabola>());
      expect(ShapeRecognizer.recognize(parabolaPts(200, 50)),
          isA<DetectedParabola>());
    });

    test('no roba el <: sigue siendo chevron', () {
      final pts = densify(const [
        Offset(90, 20),
        Offset(30, 80),
        Offset(90, 140),
      ], noise: 1.0);
      expect(lift(pts), isA<DetectedChevron>());
      expect(ShapeRecognizer.recognize(pts), isA<DetectedChevron>());
    });

    test('linea + { cerca del pico no arma flecha multi-trazo', () {
      final match = ShapeRecognizer.tryRecognizeMultiStrokeArrow([
        densify(const [Offset(0, 100), Offset(70, 100)], noise: 0.3),
        vertical(DelimiterKind.brace, 22),
      ]);
      expect(match, isNull);
    });
  });

  group('EditableDelimiter', () {
    EditableDelimiter make() => EditableDelimiter(
          id: 'd1',
          kind: DelimiterKind.brace,
          start: const Offset(100, 50),
          end: const Offset(100, 150),
          depth: 22,
          color: const Color(0xFF112233),
          strokeWidth: 3,
          squareCaps: true,
        );

    test('3 handles: puntas y pico en midHandle', () {
      final d = make();
      expect(d.handles.length, 3);
      expect(d.handles[0], d.start);
      expect(d.handles[2], d.end);
      // Peak of the sampled brace sits exactly on the mid handle.
      expect(
        d.samplePoints().any((p) => (p - d.midHandle).distance < 0.01),
        isTrue,
      );
    });

    test('estirar puntas no toca depth; midHandle invierte el lado', () {
      final d = make();
      d.moveHandle(0, const Offset(90, 20));
      d.moveHandle(2, const Offset(110, 190));
      expect(d.depth, 22);
      expect(d.span, greaterThan(100));
      // Drag mid across the chord: { becomes }.
      final mid = (d.start + d.end) / 2;
      d.moveHandle(1, mid + const Offset(30, 0));
      expect(d.depth, lessThan(0));
      // Never collapses flat.
      d.moveHandle(1, mid);
      expect(d.depth.abs(), greaterThanOrEqualTo(3));
    });

    test('toJson/fromJson/clone conservan todo', () {
      final d = make();
      final json = d.toJson();
      expect(json['type'], 'delimiter');
      expect(json['kind'], 'brace');
      final restored = EditableShape.fromJson(json) as EditableDelimiter;
      expect(restored.kind, d.kind);
      expect(restored.start, d.start);
      expect(restored.end, d.end);
      expect(restored.depth, d.depth);
      expect(restored.squareCaps, isTrue);
      final clone = d.clone() as EditableDelimiter;
      expect(clone.depth, d.depth);
      expect(clone.id, d.id);
    });

    test('bounds incluye la espina y hitTestBody pega en el trazo', () {
      final d = EditableDelimiter(
        id: 'b1',
        kind: DelimiterKind.bracket,
        start: const Offset(100, 50),
        end: const Offset(100, 150),
        depth: 20,
        color: const Color(0xFF000000),
        strokeWidth: 3,
      );
      // Spine is 20 left of the tips.
      expect(d.bounds.left, closeTo(80, 0.01));
      expect(d.hitTestBody(const Offset(80, 100), 4), isTrue);
      expect(d.hitTestBody(const Offset(100, 100), 4), isFalse);
      expect(d.snapSegments.length, 3);
    });

    test('scaleAround y translate conservan la forma', () {
      final d = make();
      d.translate(const Offset(10, 5));
      expect(d.start, const Offset(110, 55));
      expect(d.depth, 22);
      d.scaleAround(d.start, 2, 2);
      expect(d.span, closeTo(200, 0.01));
      expect(d.depth, closeTo(44, 0.01));
    });

    test('liveAdjust nunca agarra el handle del medio', () {
      final d = make();
      expect(
        EditableShapesController.liveAdjustHandleIndex(d, d.end, 1.0),
        2,
      );
      expect(
        EditableShapesController.liveAdjustHandleIndex(d, d.midHandle, 1.0),
        isNot(1),
      );
    });
  });

  group('pizarra: doble toque libera de verdad y reconecta', () {
    test('desconecta, arrastrar < deja el palo quieto, reconecta', () {
      final ctrl = EditableShapesController();
      final head = ctrl.addShape(EditableArrow(
        id: 'a1',
        tail: const Offset(0, 100),
        tip: const Offset(160, 100),
        color: const Color(0xFF000000),
        strokeWidth: 3,
      )) as EditableChevron;
      final shaft = ctrl.shapes.whereType<EditableLine>().single;
      expect(head.linkId, isNotNull);
      expect(shaft.linkId, head.linkId);

      void doubleTap(Offset at) {
        ctrl.onPointerDown(at, 1.0, PointerDeviceKind.touch);
        ctrl.onPointerUp();
        ctrl.onPointerDown(at, 1.0, PointerDeviceKind.touch);
        ctrl.onPointerUp();
      }

      // Double-tap on the joint disconnects BOTH pieces and selects
      // the head (3 handles; the 4th tail handle is gone).
      doubleTap(head.tip);
      expect(head.linkId, isNull);
      expect(shaft.linkId, isNull);
      expect(ctrl.selectedShape, head);
      expect(ctrl.partnerOf(head), isNull);

      // Body-drag the head away in small 5px frames: the magnetic
      // snap must not glue it back to the shaft end frame after
      // frame, and the shaft must not move.
      final shaftEndBefore = shaft.end;
      final tipBefore = head.tip;
      ctrl.selectedShape = head;
      ctrl.isDraggingBody = true;
      ctrl.lastDragPos = head.tip;
      for (int i = 1; i <= 20; i++) {
        ctrl.onPointerMove(tipBefore + Offset(i * 5.0, 0), 1.0);
      }
      ctrl.onPointerUp();
      expect((head.tip - tipBefore).distance, greaterThan(60));
      expect(shaft.end, shaftEndBefore);

      // Drag back near the shaft end, then double-tap reconnects.
      ctrl.selectedShape = head;
      ctrl.isDraggingBody = true;
      ctrl.lastDragPos = head.tip;
      final tipNow = head.tip;
      for (int i = 1; i <= 20; i++) {
        ctrl.onPointerMove(tipNow - Offset(i * 5.0, 0), 1.0);
      }
      ctrl.onPointerUp();
      expect((head.tip - shaft.end).distance, lessThan(32));

      doubleTap(head.tip);
      expect(head.linkId, isNotNull);
      expect(shaft.linkId, head.linkId);
      expect(shaft.end, head.tip);
    });
  });
}
