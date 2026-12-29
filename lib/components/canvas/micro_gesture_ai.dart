import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';
import 'editable_shapes.dart';

class ScratchEvalResult {
  final bool isScratch;
  final double confidence;
  final List<int> hitStrokeIndices;
  final List<EditableShape> hitShapes;
  final Float32List features;

  const ScratchEvalResult({
    required this.isScratch,
    required this.confidence,
    required this.hitStrokeIndices,
    required this.hitShapes,
    required this.features,
  });

  static final empty = ScratchEvalResult(
    isScratch: false,
    confidence: 0.0,
    hitStrokeIndices: const [],
    hitShapes: const [],
    features: Float32List(MicroGestureAI.numFeatures),
  );
}

/// Detector heurístico geométrico de tachones para borrado rápido (<0.15 ms, 0 MB RAM extra).
/// Basado en la heurística original previa al commit 612ed75 (PCA 2D + oscilaciones +
/// intersección real de segmentos), con filtro anti-rulos simples (`o`, `0`, `g`, `a`, `e`,
/// `ס`, `ם`) y candado obligatorio de al menos 2 pasadas/cruces reales sobre tinta existente.
class MicroGestureAI {
  static const int numFeatures = 12;

  /// Umbral por defecto (Sensibilidad Normal).
  static const double threshold = 0.55;

  /// Tolerancia geométrica punto/segmento contra trazos y formas previas (en unidades del lienzo).
  static const double _hitRadius = 16.0;

  /// Mapea la preferencia `evoruScribbleSensitivity` a un umbral heurístico:
  /// 0 = Sensible, 1 = Normal, 2 = Estricto.
  static double thresholdForSensitivity(int level) {
    switch (level) {
      case 0:
        return 0.42;
      case 2:
        return 0.72;
      case 1:
      default:
        return threshold;
    }
  }

  static bool isQuickCandidate(List<Offset> rawPoints) => rawPoints.length >= 4;

  static ScratchEvalResult evaluateScratch({
    required List<Offset> scratchRawPoints,
    required List<List<Offset>> existingStrokePolylines,
    required List<Rect> existingStrokeBounds,
    required List<EditableShape> existingShapes,
    double confidenceThreshold = threshold,
  }) {
    if (scratchRawPoints.length < 4) return ScratchEvalResult.empty;

    // Candado obligatorio: si no hay tinta existente en la página, jamás dispara borrado.
    if (existingStrokePolylines.isEmpty && existingShapes.isEmpty) {
      return ScratchEvalResult.empty;
    }

    // 1. Interpolación + remuestreo uniforme a ~5px (máx 128 pts, sin truncar el final)
    final dense = <Offset>[scratchRawPoints.first];
    for (int i = 1; i < scratchRawPoints.length; i++) {
      final a = dense.last;
      final b = scratchRawPoints[i];
      final d = (b - a).distance;
      if (d < 5.0) continue;
      if (d > 10.0) {
        final steps = (d / 6.0).ceil();
        for (int s = 1; s < steps; s++) {
          final t = s / steps;
          dense.add(Offset(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t));
        }
      }
      dense.add(b);
    }
    final List<Offset> sampled;
    if (dense.length > 128) {
      sampled = [
        for (int i = 0; i < 128; i++)
          dense[((i * (dense.length - 1)) / 127).round()],
      ];
    } else {
      sampled = dense;
    }
    final n = sampled.length;
    if (n < 5) return ScratchEvalResult.empty;

    // 2. Caja, centroide y longitud
    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;
    double pathLen = 0.0, mx = 0.0, my = 0.0;
    for (int i = 0; i < n; i++) {
      final p = sampled[i];
      if (p.dx < minX) minX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy > maxY) maxY = p.dy;
      mx += p.dx;
      my += p.dy;
      if (i > 0) pathLen += (p - sampled[i - 1]).distance;
    }
    mx /= n;
    my /= n;

    final w = maxX - minX;
    final h = maxY - minY;
    final diag = math.sqrt(w * w + h * h);
    if (diag < 10.0 || pathLen < diag * 1.15) return ScratchEvalResult.empty;

    // 3. Veto anti-rulo simple (`o`, `O`, `0`, `g`, `a`, `e`, `ס`, `ם`):
    // Si el trazo gira casi todo en un mismo sentido (|ánguloNeto| / ánguloAbsoluto > 0.55)
    // y completa menos de ~1.8 vueltas (|ánguloNeto| < 3.6 * pi), nunca es un tachón.
    // En cambio, un garabato rápido en espiral/bucle apretado de 2+ vueltas SÍ continúa.
    double netAngle = 0.0;
    double absAngle = 0.0;
    Offset? prevDir;
    for (int i = 1; i < n; i++) {
      final seg = sampled[i] - sampled[i - 1];
      final segLen = seg.distance;
      if (segLen < 1e-3) continue;
      final dir = Offset(seg.dx / segLen, seg.dy / segLen);
      if (prevDir != null) {
        final cross = prevDir.dx * dir.dy - prevDir.dy * dir.dx;
        final dot = (prevDir.dx * dir.dx + prevDir.dy * dir.dy).clamp(-1.0, 1.0);
        final da = math.atan2(cross, dot);
        netAngle += da;
        absAngle += da.abs();
      }
      prevDir = dir;
    }
    final sameDirRatio = absAngle > 1e-6 ? netAngle.abs() / absAngle : 0.0;
    final fullTurns = netAngle.abs() / (2.0 * math.pi);

    // 4. Oscilaciones por eje principal y secundario (PCA 2D, invariante a rotación)
    double cxx = 0.0, cyy = 0.0, cxy = 0.0;
    for (final p in sampled) {
      final dx = p.dx - mx, dy = p.dy - my;
      cxx += dx * dx;
      cyy += dy * dy;
      cxy += dx * dy;
    }
    final theta = 0.5 * math.atan2(2.0 * cxy, cxx - cyy);
    final ux = math.cos(theta), uy = math.sin(theta);

    final uVals = List<double>.filled(n, 0.0);
    final vVals = List<double>.filled(n, 0.0);
    double minU = double.infinity, maxU = double.negativeInfinity;
    double minV = double.infinity, maxV = double.negativeInfinity;
    for (int i = 0; i < n; i++) {
      final dx = sampled[i].dx - mx, dy = sampled[i].dy - my;
      final u = dx * ux + dy * uy;
      final v = -dx * uy + dy * ux;
      uVals[i] = u;
      vVals[i] = v;
      if (u < minU) minU = u;
      if (u > maxU) maxU = u;
      if (v < minV) minV = v;
      if (v > maxV) maxV = v;
    }
    final spanU = maxU - minU;
    final spanV = maxV - minV;
    final aspect = spanV / math.max(1.0, spanU);

    // Veto anti-rulo simple (`o`, `O`, `0`, `g`, `a`, `e`, `ס`, `ם`):
    // Si el trazo gira casi todo en un mismo sentido (|ánguloNeto| / ánguloAbsoluto > 0.55),
    // completa menos de ~1.8 vueltas (|ánguloNeto| < 3.6 * pi) y no es un tachón plano/alargado,
    // nunca es un tachón. Un garabato rápido en espiral/bucle de 2+ vueltas SÍ continúa.
    if (sameDirRatio > 0.55 && netAngle.abs() < 3.6 * math.pi && aspect >= 0.45) {
      return ScratchEvalResult.empty;
    }

    final uTurnIndices = _findAxisOscillationIndices(uVals, math.max(6.0, spanU * 0.34));
    final vTurnIndices = _findAxisOscillationIndices(vVals, math.max(5.5, spanV * 0.28));
    final oscU = uTurnIndices.length;
    final oscV = vTurnIndices.length;
    if (math.max(oscU, oscV) < 2) return ScratchEvalResult.empty;

    // 5. Autocruces
    int selfCross = 0;
    for (int i = 0; i < n - 3 && selfCross < 6; i++) {
      for (int j = i + 2; j < n - 1; j++) {
        if (_segsIntersect(sampled[i], sampled[i + 1], sampled[j], sampled[j + 1])) {
          selfCross++;
          break;
        }
      }
    }

    // 6. Cruces y cercanía real contra trazos y formas existentes (nunca solo por bounding box)
    final scratchBox = Rect.fromLTRB(minX, minY, maxX, maxY);
    final scratchPadBox = scratchBox.inflate(_hitRadius);

    final hitStrokeIndices = <int>[];
    final hitShapes = <EditableShape>[];
    final hitSampleSet = <int>{};
    final inContact = List<bool>.filled(n - 1, false);
    final minDistPerSample = List<double>.filled(n - 1, diag);
    int exactCrossings = 0;
    double sumInterArea = 0.0;

    for (int idx = 0; idx < existingStrokePolylines.length; idx++) {
      final b = existingStrokeBounds[idx];
      if (!scratchPadBox.overlaps(b)) continue;
      final pts = existingStrokePolylines[idx];
      if (pts.isEmpty) continue;

      bool strokeHit = false;
      int lastCrossSample = -10;

      if (pts.length == 1) {
        for (int i = 0; i < n - 1; i++) {
          final d = _distPointToSeg(pts[0], sampled[i], sampled[i + 1]);
          if (d < minDistPerSample[i]) minDistPerSample[i] = d;
          if (d <= _hitRadius) {
            strokeHit = true;
            inContact[i] = true;
            hitSampleSet.add(i);
            if (i - lastCrossSample >= 2) {
              exactCrossings++;
              lastCrossSample = i;
            }
          }
        }
      } else {
        final step = pts.length > 50 ? (pts.length ~/ 36) : 1;
        for (int i = 0; i < n - 1; i++) {
          final a = sampled[i], bPt = sampled[i + 1];
          double bestD = minDistPerSample[i];
          bool segCrossed = false;
          for (int j = 0; j < pts.length - 1; j += step) {
            final nj = math.min(j + step, pts.length - 1);
            final c = pts[j], dPt = pts[nj];
            if (_segsIntersect(a, bPt, c, dPt)) {
              strokeHit = true;
              segCrossed = true;
              inContact[i] = true;
              hitSampleSet.add(i);
              bestD = 0.0;
              break;
            }
            final d = _distSegToSeg(a, bPt, c, dPt);
            if (d < bestD) bestD = d;
            if (d <= _hitRadius) {
              strokeHit = true;
              inContact[i] = true;
              hitSampleSet.add(i);
            }
          }
          if (segCrossed && i - lastCrossSample >= 2) {
            exactCrossings++;
            lastCrossSample = i;
          }
          minDistPerSample[i] = bestD;
        }
      }

      if (strokeHit) {
        hitStrokeIndices.add(idx);
        sumInterArea += _interArea(scratchBox, b.inflate(6.0));
      }
    }

    for (final shape in existingShapes) {
      final sb = shape.bounds;
      if (!scratchPadBox.overlaps(sb)) continue;
      final segs = shape.snapSegments;
      int shapeHits = 0;
      int lastCrossSample = -10;

      if (segs.isNotEmpty) {
        for (int i = 0; i < n - 1; i++) {
          final a = sampled[i], bPt = sampled[i + 1];
          double bestD = minDistPerSample[i];
          bool segCrossed = false;
          for (final (c, dPt) in segs) {
            if (_segsIntersect(a, bPt, c, dPt)) {
              shapeHits++;
              segCrossed = true;
              inContact[i] = true;
              hitSampleSet.add(i);
              bestD = 0.0;
              break;
            }
            final d = _distSegToSeg(a, bPt, c, dPt);
            if (d < bestD) bestD = d;
            if (d <= _hitRadius) {
              shapeHits++;
              inContact[i] = true;
              hitSampleSet.add(i);
            }
          }
          if (segCrossed && i - lastCrossSample >= 2) {
            exactCrossings++;
            lastCrossSample = i;
          }
          minDistPerSample[i] = bestD;
        }
      } else {
        for (int i = 0; i < n - 1; i++) {
          if (shape.hitTestBody(sampled[i], _hitRadius)) {
            shapeHits++;
            inContact[i] = true;
            hitSampleSet.add(i);
            minDistPerSample[i] = 0.0;
            if (i - lastCrossSample >= 3) {
              exactCrossings++;
              lastCrossSample = i;
            }
          }
        }
      }

      if (shapeHits >= 2) {
        hitShapes.add(shape);
        sumInterArea += _interArea(scratchBox, sb.inflate(6.0));
      }
    }

    if (hitStrokeIndices.isEmpty && hitShapes.isEmpty) {
      return ScratchEvalResult.empty;
    }

    // Contar pasadas reales sobre la tinta:
    // - Cada entrada independiente a la zona de contacto (<= _hitRadius) cuenta 1 pasada.
    // - Si el tachón permanece encima de un trazo corto/horizontal sin salir del radio,
    //   cada inversión real de oscilación sobre la tinta también cuenta como una nueva pasada.
    final turnSet = <int>{...uTurnIndices, ...vTurnIndices};
    int contactPasses = 0;
    bool prevContact = false;
    int lastPassSample = -10;
    for (int i = 0; i < inContact.length; i++) {
      final c = inContact[i];
      if (c && !prevContact) {
        contactPasses++;
        lastPassSample = i;
      } else if (c && turnSet.contains(i) && i - lastPassSample >= 2) {
        contactPasses++;
        lastPassSample = i;
      }
      prevContact = c;
    }

    final realPasses = math.max(exactCrossings, contactPasses);

    // Candado obligatorio: exigir al menos 2 pasadas/cruces reales sobre tinta previa.
    // Así un roce aislado (como la colita de una `g` tocando 1 vez la letra vecina) o una
    // letra escrita cerca de otra (ej. `18` sin cruzar) jamás borra.
    final hitCovPreview = hitSampleSet.length / math.max(1, n - 1);
    final hasTwoRealCrossings = exactCrossings >= 2;
    final hasCollinearOverlapPasses = contactPasses >= 2 && hitCovPreview >= 0.45;
    if (!hasTwoRealCrossings && !hasCollinearOverlapPasses) {
      return ScratchEvalResult.empty;
    }

    int firstHit = n, lastHit = -1;
    for (final i in hitSampleSet) {
      if (i < firstHit) firstHit = i;
      if (i > lastHit) lastHit = i;
    }
    final hitSpan = lastHit >= firstHit ? (lastHit - firstHit) / math.max(1, n - 2) : 0.0;
    final hitCov = hitSampleSet.length / math.max(1, n - 1);

    final scratchArea = math.max(10.0, w) * math.max(10.0, h);
    final boxOverlap = math.min(1.0, sumInterArea / scratchArea);
    double sumDist = 0.0;
    for (final d in minDistPerSample) {
      sumDist += d;
    }
    final normMeanDist =
        math.min(2.0, (sumDist / minDistPerSample.length) / math.max(12.0, spanV));
    final directRatio = (sampled.last - sampled.first).distance / math.max(1.0, pathLen);
    final pathRatio = pathLen / math.max(1.0, diag);

    final rawFeat = Float32List.fromList([
      math.min(2.5, diag / 120.0),
      math.min(2.5, pathRatio / 4.0),
      math.min(2.0, oscU / 5.0),
      math.min(2.0, oscV / 5.0),
      math.min(2.5, realPasses / 6.0),
      math.min(1.0, hitCov),
      math.min(1.0, hitSpan),
      math.min(2.0, selfCross / 4.0),
      boxOverlap,
      normMeanDist,
      math.min(1.5, spanV / math.max(1.0, spanU)),
      directRatio,
    ]);

    // 7. Confianza heurística geométrica pura (sin MLP ni atajos para rulos simples):
    double confidence = 0.0;

    // A) Tachón de ida y vuelta sobre el eje principal (horizontal, vertical, diagonal o en U redondeada)
    if (oscU >= 2 && pathRatio >= 1.35) {
      final oscBonus = math.min(0.24, (oscU - 2) * 0.10);
      final pathBonus = math.min(0.14, math.max(0.0, pathRatio - 1.35) * 0.10);
      final inkBonus = math.min(0.16, (realPasses - 2) * 0.05 + hitCov * 0.10);
      final crossBonus = selfCross >= 1 ? 0.04 : 0.0;
      confidence = math.max(
        confidence,
        (0.44 + oscBonus + pathBonus + inkBonus + crossBonus).clamp(0.0, 0.99),
      );
    }

    // B) Garabato en espiral/bucle apretado de varias vueltas (>= 1.8 vueltas) sobre tinta
    if (fullTurns >= 1.8 && pathRatio >= 2.2 && hitCov >= 0.20) {
      final turnBonus = math.min(0.24, (fullTurns - 1.8) * 0.18);
      final inkBonus = math.min(0.16, (realPasses - 2) * 0.04 + hitCov * 0.12);
      confidence = math.max(
        confidence,
        (0.54 + turnBonus + inkBonus).clamp(0.0, 0.99),
      );
    }

    // C) Tachón ondulado apretado directamente encima de una palabra/línea
    if (oscV >= 3 &&
        aspect <= 0.38 &&
        realPasses >= 3 &&
        hitCov >= 0.40 &&
        normMeanDist <= 0.65 &&
        spanV <= 58.0 &&
        pathRatio >= 1.80) {
      final waveBonus = math.min(0.20, (oscV - 2) * 0.07 + (realPasses - 3) * 0.04);
      confidence = math.max(
        confidence,
        (0.62 + waveBonus).clamp(0.0, 0.99),
      );
    }

    final isScratch = confidence >= confidenceThreshold;
    return ScratchEvalResult(
      isScratch: isScratch,
      confidence: confidence,
      hitStrokeIndices: isScratch ? hitStrokeIndices : const [],
      hitShapes: isScratch ? hitShapes : const [],
      features: rawFeat,
    );
  }

  static double _interArea(Rect a, Rect b) {
    final iw = math.max(0.0, math.min(a.right, b.right) - math.max(a.left, b.left));
    final ih = math.max(0.0, math.min(a.bottom, b.bottom) - math.max(a.top, b.top));
    return iw * ih;
  }

  static List<int> _findAxisOscillationIndices(List<double> vals, double thresh) {
    final turns = <int>[];
    if (vals.length < 3) return turns;
    int dir = 0;
    double extreme = vals[0];
    int extremeIdx = 0;
    for (int i = 1; i < vals.length; i++) {
      final v = vals[i];
      if (dir == 0) {
        if (v - extreme >= thresh) {
          dir = 1;
          extreme = v;
          extremeIdx = i;
        } else if (extreme - v >= thresh) {
          dir = -1;
          extreme = v;
          extremeIdx = i;
        }
      } else if (dir == 1) {
        if (v > extreme) {
          extreme = v;
          extremeIdx = i;
        } else if (extreme - v >= thresh) {
          turns.add(extremeIdx);
          dir = -1;
          extreme = v;
          extremeIdx = i;
        }
      } else {
        if (v < extreme) {
          extreme = v;
          extremeIdx = i;
        } else if (v - extreme >= thresh) {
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
