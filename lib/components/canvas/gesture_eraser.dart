import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:saber/components/canvas/editable_shapes.dart';

/// Log compacto por trazo (`EVORU_SCRIBBLE ...`) para calibración opcional por ADB.
const kDebugLogScribble = false;

class GestureEraseResult {
  final bool isScratch;
  final String reason;
  final List<int> hitStrokeIndices;
  final List<EditableShape> hitShapes;
  final double pathLength;
  final double diagonal;
  final double pathRatio;
  final int maxReversals;
  final double netWinding;
  final double purity;
  final int crossEvents;

  const new({
    required this.isScratch,
    required this.reason,
    required this.hitStrokeIndices,
    required this.hitShapes,
    this.pathLength = 0.0,
    this.diagonal = 0.0,
    this.pathRatio = 0.0,
    this.maxReversals = 0,
    this.netWinding = 0.0,
    this.purity = 0.0,
    this.crossEvents = 0,
  });

  static const empty = GestureEraseResult(
    isScratch: false,
    reason: 'empty',
    hitStrokeIndices: [],
    hitShapes: [],
  );
}

/// Detector geométrico puro de tachado automático (Scratch-out ONLY, sin strikethrough,
/// sin IA/MLP y sin OCR). Opera en coordenadas de página independientes del zoom (< 1 ms).
class GestureEraser {
  static const _resampleCount = 56;
  static const List<double> _projectionAnglesRad = [
    0.0,
    math.pi / 6.0, // 30°
    math.pi / 3.0, // 60°
    math.pi / 2.0, // 90°
    2.0 * math.pi / 3.0, // 120°
    5.0 * math.pi / 6.0, // 150°
  ];

  /// Evalúa un trazo recién finalizado (solo `Pen` normal al levantar el lápiz)
  /// contra los trazos y formas preexistentes de la página.
  ///
  /// `sensitivity`: `0` = Sensible, `1` = Normal, `2` = Estricto.
  static GestureEraseResult evaluate({
    required List<Offset> scratchRawPoints,
    required List<List<Offset>> existingStrokePolylines,
    required List<Rect> existingStrokeBounds,
    required List<EditableShape> existingShapes,
    double scratchStrokeWidth = 4.0,
    List<double>? existingStrokeWidths,
    int sensitivity = 1,
    bool enableLog = kDebugLogScribble,
  }) {
    final sens = sensitivity.clamp(0, 2);

    GestureEraseResult finish(GestureEraseResult r) {
      if (enableLog) {
        final erasedCount = r.isScratch
            ? (r.hitStrokeIndices.length + r.hitShapes.length)
            : 0;
        debugPrint(
          'EVORU_SCRIBBLE ok=${r.isScratch} reason=${r.reason} sens=$sens '
          'len=${r.pathLength.toStringAsFixed(1)} diag=${r.diagonal.toStringAsFixed(1)} '
          'ratio=${r.pathRatio.toStringAsFixed(2)} rev=${r.maxReversals} '
          'wind=${(r.netWinding / math.pi).toStringAsFixed(2)}pi '
          'pure=${r.purity.toStringAsFixed(2)} hits=${r.crossEvents} erased=$erasedCount',
        );
      }
      return r;
    }

    if (scratchRawPoints.length < 4) {
      return finish(const GestureEraseResult(
        isScratch: false,
        reason: 'too_few_raw_pts',
        hitStrokeIndices: [],
        hitShapes: [],
      ));
    }

    // Candado obligatorio: sin tinta previa en la página, jamás borra.
    if (existingStrokePolylines.isEmpty && existingShapes.isEmpty) {
      return finish(const GestureEraseResult(
        isScratch: false,
        reason: 'empty_page',
        hitStrokeIndices: [],
        hitShapes: [],
      ));
    }

    // 1. Preprocesamiento limpio (< 1 ms):
    // a) Filtrar puntos duplicados (dist < 0.5)
    final dedup = <Offset>[scratchRawPoints.first];
    for (int i = 1; i < scratchRawPoints.length; i++) {
      if ((scratchRawPoints[i] - dedup.last).distance >= 0.5) {
        dedup.add(scratchRawPoints[i]);
      }
    }
    if (dedup.length < 4) {
      return finish(const GestureEraseResult(
        isScratch: false,
        reason: 'too_few_dedup_pts',
        hitStrokeIndices: [],
        hitShapes: [],
      ));
    }

    // b) Suavizado leve: promedio móvil de 3 puntos conservando extremos
    final smoothed = List<Offset>.filled(dedup.length, Offset.zero);
    smoothed[0] = dedup.first;
    smoothed[dedup.length - 1] = dedup.last;
    for (int i = 1; i < dedup.length - 1; i++) {
      smoothed[i] = Offset(
        (dedup[i - 1].dx + dedup[i].dx + dedup[i + 1].dx) / 3.0,
        (dedup[i - 1].dy + dedup[i].dy + dedup[i + 1].dy) / 3.0,
      );
    }

    // c) Remuestreo uniforme por longitud de arco (56 puntos)
    final sampled = _resampleByArcLength(smoothed, _resampleCount);
    final n = sampled.length;
    if (n < 8) {
      return finish(const GestureEraseResult(
        isScratch: false,
        reason: 'too_short_path',
        hitStrokeIndices: [],
        hitShapes: [],
      ));
    }

    // 2. Métricas básicas del garabato
    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;
    double pathLen = 0.0;
    for (int i = 0; i < n; i++) {
      final p = sampled[i];
      if (p.dx < minX) minX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy > maxY) maxY = p.dy;
      if (i > 0) pathLen += (p - sampled[i - 1]).distance;
    }
    final w = maxX - minX;
    final h = maxY - minY;
    final diag = math.sqrt(w * w + h * h);
    if (diag < 6.0 || pathLen < 12.0) {
      return finish(GestureEraseResult(
        isScratch: false,
        reason: 'too_small',
        hitStrokeIndices: const [],
        hitShapes: const [],
        pathLength: pathLen,
        diagonal: diag,
      ));
    }
    final pathRatio = pathLen / math.max(1.0, diag);

    // 3. Giro neto (netWinding), giro absoluto (absTurning) y amplitud de bucle -> veto anti-rulos
    double netWinding = 0.0;
    double absTurning = 0.0;
    double minWinding = 0.0;
    double maxWinding = 0.0;
    Offset? prevDir;
    for (int i = 1; i < n; i++) {
      final seg = sampled[i] - sampled[i - 1];
      final segLen = seg.distance;
      if (segLen < 1e-4) continue;
      final dir = Offset(seg.dx / segLen, seg.dy / segLen);
      if (prevDir != null) {
        final cross = prevDir.dx * dir.dy - prevDir.dy * dir.dx;
        final dot = (prevDir.dx * dir.dx + prevDir.dy * dir.dy).clamp(-1.0, 1.0);
        final da = math.atan2(cross, dot);
        netWinding += da;
        absTurning += da.abs();
        if (netWinding < minWinding) minWinding = netWinding;
        if (netWinding > maxWinding) maxWinding = netWinding;
      }
      prevDir = dir;
    }
    final purity = absTurning > 1e-6 ? netWinding.abs() / absTurning : 0.0;
    final windingSpan = maxWinding - minWinding;

    // Veto anti-rulos (`o`, `O`, `0`, `g`, `a`, `e`, `ס`, `ם`):
    // - Si gira mayormente en un mismo sentido (> 0.55) y hace menos de ~2.25 vueltas (< 4.5*pi),
    // - O si contiene un bucle cerrado simple (>= 1.75*pi en un sentido) con cola/palito
    //   (típico de `a`, `g`, `d`, `b`, `q`) y baja densidad de trazo (pathRatio < 3.2),
    // nunca es un tachón.
    final isSingleLoop = purity > 0.55 && netWinding.abs() < 4.5 * math.pi;
    final isLoopWithTail =
        windingSpan >= 1.75 * math.pi && netWinding.abs() < 4.5 * math.pi && pathRatio < 3.2;
    if (isSingleLoop || isLoopWithTail) {
      return finish(GestureEraseResult(
        isScratch: false,
        reason: 'single_loop_veto',
        hitStrokeIndices: const [],
        hitShapes: const [],
        pathLength: pathLen,
        diagonal: diag,
        pathRatio: pathRatio,
        netWinding: netWinding,
        purity: purity,
      ));
    }

    // 4. Proyección en 6 ángulos (0°, 30°, 60°, 90°, 120°, 150°) con histéresis
    final minHyst = math.max(4.0, scratchStrokeWidth * 1.1);
    int maxReversals = 0;
    List<int> bestTurnIndices = const [];
    for (final angle in _projectionAnglesRad) {
      final c = math.cos(angle);
      final s = math.sin(angle);
      final proj = List<double>.filled(n, 0.0);
      double minP = double.infinity, maxP = double.negativeInfinity;
      for (int i = 0; i < n; i++) {
        final p = sampled[i].dx * c + sampled[i].dy * s;
        proj[i] = p;
        if (p < minP) minP = p;
        if (p > maxP) maxP = p;
      }
      final span = maxP - minP;
      final hyst = math.max(minHyst, 0.18 * span);
      final turns = _findReversalIndices(proj, hyst);
      if (turns.length > maxReversals) {
        maxReversals = turns.length;
        bestTurnIndices = turns;
      }
    }

    // Umbrales geométricos calibrados con trazos reales de M11:
    // - Sensible (0): rev >= 3 y ratio >= 1.25 (o tachón corto rev == 2 solo con >= 3 cruces
    //   reales segmento-a-segmento y superposición espacial alta, jamás "os").
    // - Normal (1): rev >= 3 y ratio >= 1.32 (cubre tachones rápidos horizontales de ratio ~1.43).
    // - Estricto (2): rev >= 4 y ratio >= 1.55.
    final isShortSensible = sens == 0 && maxReversals == 2 && pathRatio >= 1.30;
    final isBackAndForth = (sens == 0 && maxReversals >= 3 && pathRatio >= 1.25) ||
        (sens == 1 && maxReversals >= 3 && pathRatio >= 1.32) ||
        (sens == 2 && maxReversals >= 4 && pathRatio >= 1.55) ||
        isShortSensible;
    final isTightSpiral = netWinding.abs() >= 5.0 * math.pi && pathRatio >= 4.5;

    if (!isBackAndForth && !isTightSpiral) {
      return finish(GestureEraseResult(
        isScratch: false,
        reason: 'low_reversals_or_ratio',
        hitStrokeIndices: const [],
        hitShapes: const [],
        pathLength: pathLen,
        diagonal: diag,
        pathRatio: pathRatio,
        maxReversals: maxReversals,
        netWinding: netWinding,
        purity: purity,
      ));
    }

    // 5. Contacto físico real (margen mínimo del grosor del trazo, sin halo ancho)
    // Esto impide que una `s` escrita al costado de una `o` cuente cruces falsos por proximidad.
    final scratchBox = Rect.fromLTRB(minX, minY, maxX, maxY);
    final hitStrokeIndices = <int>[];
    final hitShapes = <EditableShape>[];
    final inPhysicalContact = List<bool>.filled(n - 1, false);
    final exactCrossSeg = List<bool>.filled(n - 1, false);
    double sumInterArea = 0.0;

    for (int idx = 0; idx < existingStrokePolylines.length; idx++) {
      final sWidth = (existingStrokeWidths != null && idx < existingStrokeWidths.length)
          ? existingStrokeWidths[idx]
          : 4.0;
      // Margen mínimo de contacto físico real (~mitad de ambos grosores + 1.5 unidades)
      final contactTol = (0.5 * (scratchStrokeWidth + sWidth) + 1.5).clamp(2.5, 7.0);

      final b = existingStrokeBounds[idx];
      if (!scratchBox.inflate(contactTol).overlaps(b)) continue;
      final pts = existingStrokePolylines[idx];
      if (pts.isEmpty) continue;

      int strokeExactHits = 0;
      int strokeTouchHits = 0;
      int lastStrokeExactIdx = -10;

      if (pts.length == 1) {
        for (int i = 0; i < n - 1; i++) {
          final d = _distPointToSeg(pts[0], sampled[i], sampled[i + 1]);
          if (d <= contactTol) {
            strokeTouchHits++;
            inPhysicalContact[i] = true;
            if (i - lastStrokeExactIdx >= 2) {
              strokeExactHits++;
              exactCrossSeg[i] = true;
              lastStrokeExactIdx = i;
            }
          }
        }
      } else {
        final step = pts.length > 60 ? (pts.length ~/ 40) : 1;
        for (int i = 0; i < n - 1; i++) {
          final a = sampled[i], bPt = sampled[i + 1];
          bool crossedThisSeg = false;
          bool touchedThisSeg = false;
          for (int j = 0; j < pts.length - 1; j += step) {
            final nj = math.min(j + step, pts.length - 1);
            final c = pts[j], dPt = pts[nj];
            if (_segsIntersect(a, bPt, c, dPt)) {
              crossedThisSeg = true;
              touchedThisSeg = true;
              break;
            }
            if (_distSegToSeg(a, bPt, c, dPt) <= contactTol) {
              touchedThisSeg = true;
            }
          }
          if (touchedThisSeg) {
            strokeTouchHits++;
            inPhysicalContact[i] = true;
          }
          if (crossedThisSeg) {
            exactCrossSeg[i] = true;
            if (i - lastStrokeExactIdx >= 2) {
              strokeExactHits++;
              lastStrokeExactIdx = i;
            }
          }
        }
      }

      if (strokeExactHits >= 1 || strokeTouchHits >= 2) {
        hitStrokeIndices.add(idx);
        sumInterArea += _interArea(scratchBox, b.inflate(contactTol));
      }
    }

    final shapeTol = (scratchStrokeWidth + 2.0).clamp(3.5, 8.0);
    for (final shape in existingShapes) {
      final sb = shape.bounds;
      if (!scratchBox.inflate(shapeTol).overlaps(sb)) continue;
      final segs = shape.snapSegments;
      int shapeExactHits = 0;
      int shapeTouchHits = 0;

      if (segs.isNotEmpty) {
        for (int i = 0; i < n - 1; i++) {
          final a = sampled[i], bPt = sampled[i + 1];
          bool touchedThisSeg = false;
          for (final (c, dPt) in segs) {
            if (_segsIntersect(a, bPt, c, dPt)) {
              shapeExactHits++;
              touchedThisSeg = true;
              exactCrossSeg[i] = true;
              break;
            }
            if (_distSegToSeg(a, bPt, c, dPt) <= shapeTol) {
              touchedThisSeg = true;
            }
          }
          if (touchedThisSeg) {
            shapeTouchHits++;
            inPhysicalContact[i] = true;
          }
        }
      } else {
        for (int i = 0; i < n; i++) {
          if (shape.hitTestBody(sampled[i], shapeTol)) {
            shapeExactHits++;
            shapeTouchHits++;
            if (i < n - 1) {
              inPhysicalContact[i] = true;
              exactCrossSeg[i] = true;
            } else if (n >= 2) {
              inPhysicalContact[n - 2] = true;
              exactCrossSeg[n - 2] = true;
            }
          }
        }
      }

      if (shapeExactHits >= 1 || shapeTouchHits >= 2) {
        hitShapes.add(shape);
        sumInterArea += _interArea(scratchBox, sb.inflate(shapeTol));
      }
    }

    if (hitStrokeIndices.isEmpty && hitShapes.isEmpty) {
      return finish(GestureEraseResult(
        isScratch: false,
        reason: 'no_ink_hit',
        hitStrokeIndices: const [],
        hitShapes: const [],
        pathLength: pathLen,
        diagonal: diag,
        pathRatio: pathRatio,
        maxReversals: maxReversals,
        netWinding: netWinding,
        purity: purity,
      ));
    }

    // 6. Conteo de intersecciones reales separadas a lo largo del recorrido
    int exactEvents = 0;
    int lastExactIdx = -10;
    int contactSamples = 0;
    for (int i = 0; i < inPhysicalContact.length; i++) {
      if (inPhysicalContact[i]) contactSamples++;
      if (exactCrossSeg[i] && i - lastExactIdx >= 2) {
        exactEvents++;
        lastExactIdx = i;
      }
    }

    // En caso de tachón colineal encima de una línea fina (0 intersecciones exactas pero
    // >55% del trazo físicamente sobre la tinta), contar inversiones sobre la tinta.
    final hitCov = contactSamples / math.max(1, inPhysicalContact.length);
    int collinearEvents = 0;
    if (exactEvents < 2 && hitCov >= 0.55) {
      final turnSet = bestTurnIndices.toSet();
      int lastColIdx = -10;
      for (int i = 0; i < inPhysicalContact.length; i++) {
        if (inPhysicalContact[i] && (i == 0 || !inPhysicalContact[i - 1] || turnSet.contains(i))) {
          if (i - lastColIdx >= 3) {
            collinearEvents++;
            lastColIdx = i;
          }
        }
      }
    }

    final crossEvents = math.max(exactEvents, collinearEvents);
    final scratchArea = math.max(10.0, w) * math.max(10.0, h);
    final overlapRatio = math.min(1.0, sumInterArea / scratchArea);

    // Exigir cruces reales según modo y sensibilidad:
    // - Short sensible (rev == 2): exige >= 3 intersecciones exactas reales Y superposición >= 0.35
    // - Spiral: exige >= 3 cruces reales
    // - Estricto: exige >= 3 cruces reales
    // - Normal / Sensible (rev >= 3): exige >= 2 cruces reales
    if (isShortSensible) {
      if (exactEvents < 3 || overlapRatio < 0.35) {
        return finish(GestureEraseResult(
          isScratch: false,
          reason: 'short_needs_3_exact_crosses',
          hitStrokeIndices: const [],
          hitShapes: const [],
          pathLength: pathLen,
          diagonal: diag,
          pathRatio: pathRatio,
          maxReversals: maxReversals,
          netWinding: netWinding,
          purity: purity,
          crossEvents: crossEvents,
        ));
      }
    } else {
      final requiredCrossings =
          (isTightSpiral && !isBackAndForth) || sens == 2 ? 3 : 2;
      if (crossEvents < requiredCrossings) {
        return finish(GestureEraseResult(
          isScratch: false,
          reason: 'too_few_crosses',
          hitStrokeIndices: const [],
          hitShapes: const [],
          pathLength: pathLen,
          diagonal: diag,
          pathRatio: pathRatio,
          maxReversals: maxReversals,
          netWinding: netWinding,
          purity: purity,
          crossEvents: crossEvents,
        ));
      }
    }

    final reason = isBackAndForth ? 'scratch_zigzag' : 'scratch_spiral';
    return finish(GestureEraseResult(
      isScratch: true,
      reason: reason,
      hitStrokeIndices: hitStrokeIndices,
      hitShapes: hitShapes,
      pathLength: pathLen,
      diagonal: diag,
      pathRatio: pathRatio,
      maxReversals: maxReversals,
      netWinding: netWinding,
      purity: purity,
      crossEvents: crossEvents,
    ));
  }

  static double _interArea(Rect a, Rect b) {
    final iw = math.max(0.0, math.min(a.right, b.right) - math.max(a.left, b.left));
    final ih = math.max(0.0, math.min(a.bottom, b.bottom) - math.max(a.top, b.top));
    return iw * ih;
  }

  static List<Offset> _resampleByArcLength(List<Offset> pts, int count) {
    if (pts.length < 2 || count < 2) return pts;
    final cum = List<double>.filled(pts.length, 0.0);
    for (int i = 1; i < pts.length; i++) {
      cum[i] = cum[i - 1] + (pts[i] - pts[i - 1]).distance;
    }
    final total = cum.last;
    if (total < 1e-4) return const [];

    final out = <Offset>[pts.first];
    int seg = 0;
    for (int k = 1; k < count - 1; k++) {
      final target = total * k / (count - 1);
      while (seg < pts.length - 2 && cum[seg + 1] < target) {
        seg++;
      }
      final segLen = cum[seg + 1] - cum[seg];
      final t = segLen > 1e-6 ? ((target - cum[seg]) / segLen).clamp(0.0, 1.0) : 0.0;
      out.add(Offset(
        pts[seg].dx + (pts[seg + 1].dx - pts[seg].dx) * t,
        pts[seg].dy + (pts[seg + 1].dy - pts[seg].dy) * t,
      ));
    }
    out.add(pts.last);
    return out;
  }

  static List<int> _findReversalIndices(List<double> vals, double hyst) {
    final turns = <int>[];
    if (vals.length < 3) return turns;
    int dir = 0;
    double extreme = vals[0];
    int extremeIdx = 0;
    for (int i = 1; i < vals.length; i++) {
      final v = vals[i];
      if (dir == 0) {
        if (v - extreme >= hyst) {
          dir = 1;
          extreme = v;
          extremeIdx = i;
        } else if (extreme - v >= hyst) {
          dir = -1;
          extreme = v;
          extremeIdx = i;
        }
      } else if (dir == 1) {
        if (v > extreme) {
          extreme = v;
          extremeIdx = i;
        } else if (extreme - v >= hyst) {
          turns.add(extremeIdx);
          dir = -1;
          extreme = v;
          extremeIdx = i;
        }
      } else {
        if (v < extreme) {
          extreme = v;
          extremeIdx = i;
        } else if (v - extreme >= hyst) {
          turns.add(extremeIdx);
          dir = 1;
          extreme = v;
          extremeIdx = i;
        }
      }
    }
    return turns;
  }

  static bool _ccw(Offset a, Offset b, Offset c) =>
      (c.dy - a.dy) * (b.dx - a.dx) > (b.dy - a.dy) * (c.dx - a.dx);

  static bool _segsIntersect(Offset a, Offset b, Offset c, Offset d) =>
      (_ccw(a, c, d) != _ccw(b, c, d)) && (_ccw(a, b, c) != _ccw(a, b, d));

  static double _distPointToSeg(Offset p, Offset a, Offset b) {
    final dx = b.dx - a.dx, dy = b.dy - a.dy;
    final len2 = dx * dx + dy * dy;
    if (len2 == 0.0) return (p - a).distance;
    final t = (((p.dx - a.dx) * dx + (p.dy - a.dy) * dy) / len2).clamp(0.0, 1.0);
    return (p - Offset(a.dx + t * dx, a.dy + t * dy)).distance;
  }

  static double _distSegToSeg(Offset a, Offset b, Offset c, Offset d) {
    if (_segsIntersect(a, b, c, d)) return 0.0;
    double best = _distPointToSeg(a, c, d);
    final d2 = _distPointToSeg(b, c, d);
    if (d2 < best) best = d2;
    final d3 = _distPointToSeg(c, a, b);
    if (d3 < best) best = d3;
    final d4 = _distPointToSeg(d, a, b);
    if (d4 < best) best = d4;
    return best;
  }
}
