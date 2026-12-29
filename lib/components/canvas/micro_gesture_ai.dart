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
    features: Float32List(12),
  );
}

/// Micro-IA entrenada (MLP 12 -> 24 -> 12 -> 1) en Dart puro (<0.15 ms, 0 MB RAM extra).
/// Reconoce tachones (olas, zig-zag, bucles) e ignora gráficos de ondas sobre ejes y cursiva rápida.
class MicroGestureAI {
  static const double threshold = 0.48;
  static const double _hitRadius = 16.0;

  static final Float32List _mean = Float32List.fromList([
    1.142526, 0.751530, 0.253530, 0.838077, 0.156157, 0.524418, 0.801090, 0.112471,
    0.387704, 0.512772, 0.513411, 0.330985,
  ]);

  static final Float32List _std = Float32List.fromList([
    0.659084, 0.301312, 0.419455, 0.568402, 0.278027, 0.334101, 0.322573, 0.337086,
    0.328236, 0.483632, 0.245735, 0.173462,
  ]);

  static final Float32List _w1 = Float32List.fromList([
    0.370796, 0.688477, -0.519306, -0.209237, -0.257805, -0.259209, 1.059635, 0.242167,
    -0.344446, 0.023772, -0.977077, -0.361087, -0.447404, 0.288463, 0.177701, -0.089809,
    -0.037657, 1.270881, -0.664465, 0.319165, 1.059230, 0.174604, 0.265251, -0.034251,
    1.780745, 0.001051, 0.473320, 0.383785, -0.090574, -0.311707, -1.113851, -0.416790,
    -0.300902, -1.099856, 0.755510, 0.439918, -0.399401, 0.507846, -0.113071, -0.121780,
    -0.271805, -0.301228, 0.490594, -0.240116, -0.287731, 0.323895, -1.061603, -0.109312,
    0.064415, 0.075305, 0.043353, -0.128825, 0.159659, -0.195347, -0.085467, 0.006520,
    -0.103732, 0.152035, 0.024368, -0.147250, -0.182521, 0.013755, -0.065567, -0.030468,
    0.024683, -0.074572, 0.003399, 0.006554, 0.027767, 0.086197, 0.074318, -0.082535,
    -0.114074, -0.277189, -0.008406, 0.152763, 0.031762, 0.060827, 0.021311, 0.033954,
    0.078665, 0.000887, 0.246021, 0.086963, 0.059970, -0.087135, -0.025910, 0.156259,
    0.118854, 0.087972, -0.139147, 0.066616, -0.054995, -0.070344, 0.282715, 0.301999,
    -0.627334, 0.452686, -0.056642, -0.141067, -0.141963, 0.888620, -0.734741, 0.247266,
    0.791771, -0.073281, 0.214830, -0.468469, 0.048239, 0.008047, -0.049825, 0.060902,
    0.051402, 0.006418, -0.068730, -0.000026, 0.044279, -0.011569, 0.039954, -0.021345,
    -0.005589, 0.002492, -0.002320, 0.013003, -0.002402, -0.052182, 0.006654, -0.000569,
    -0.031780, 0.000138, -0.006921, -0.003446, -0.040374, 0.097614, -0.004224, -0.108846,
    0.128392, 0.066740, -0.024795, -0.091065, 0.205102, 0.257811, -1.077656, -0.254937,
    0.542663, 0.063286, 0.073159, -0.023725, 0.299954, -0.315036, -0.590917, 0.070235,
    -0.099913, -0.178024, 0.191194, -0.034459, -0.076201, 0.003668, -0.018069, -0.006851,
    0.005904, -0.088834, 0.010686, 0.000865, -0.038530, 0.041829, 0.062627, -0.010447,
    -1.085128, -0.437862, -0.088247, -0.048025, 0.384561, -0.565084, 0.271766, 0.232572,
    -0.015436, 0.977615, 0.193835, -0.241766, -0.010872, 0.009794, -0.000265, 0.007737,
    0.009252, 0.021112, 0.002627, 0.000221, 0.024719, 0.000713, 0.017954, 0.007894,
    0.000000, 0.000000, 0.000000, -0.000000, 0.000000, -0.000000, -0.000000, 0.000000,
    0.000001, -0.000000, -0.000000, -0.000000, -0.009757, 0.005266, -0.048392, 0.033215,
    0.071187, -0.056722, -0.033341, 0.044300, 0.040246, 0.079353, -0.003660, -0.078145,
    0.156638, -0.221327, -0.631176, 0.731803, 0.033413, 0.380923, -0.277485, -0.178585,
    -0.015233, -0.223561, 0.563582, -0.320742, -0.066767, -0.117315, -0.105410, -0.416492,
    0.343773, 0.579993, -0.262984, -0.059725, 0.632015, 0.133986, 0.188829, -0.140001,
    0.002487, 0.009909, 0.005067, 0.004114, 0.002530, 0.022238, 0.005127, 0.011311,
    0.057424, 0.000940, -0.032174, -0.014786, 0.003400, 0.000020, -0.000135, 0.000031,
    0.002219, 0.008490, 0.000003, -0.000000, 0.032214, -0.000039, 0.019407, 0.000041,
    0.342636, -0.136081, 0.069032, -0.540713, 0.110106, -0.296015, -0.169638, 0.263230,
    0.017593, -0.019393, -0.158443, 0.399773, -1.294867, -0.214561, -0.244082, 0.014978,
    -0.110980, -0.513286, 0.413639, 0.084188, 0.304850, 1.136270, 0.136322, -0.059246,
  ]);

  static final Float32List _b1 = Float32List.fromList([
    0.113385, 0.515972, 0.304767, 0.021595, -0.133512, 0.275521, -0.092506, -0.141489,
    0.666548, -0.026961, -0.169633, 0.180940, 0.306880, 0.108675, -0.556811, -0.196651,
    -0.109907, 0.217298, -0.047918, 0.091580, -0.086156, -0.155271, -0.473362, -0.805437,
  ]);

  static final Float32List _w2 = Float32List.fromList([
    -0.000000, 0.001775, -0.000083, -0.000056, -0.000000, -0.000000, 0.000002, 0.000000,
    0.000778, -0.000000, -0.000000, 0.000002, -0.000000, 0.000000, -0.000000, -0.000000,
    0.000000, 0.000001, 0.000006, 0.009791, -0.000089, 0.000005, -0.000007, -0.000001,
    -0.007505, -0.006749, 0.002902, -0.008083, -0.000000, -0.000001, -0.000068, -0.000143,
    -0.000013, -0.000002, -0.000000, -0.000012, -0.000078, -0.000687, -0.000000, -0.000000,
    0.000000, -0.000021, -0.000012, -0.005113, 0.000001, -0.000002, 0.000002, 0.000000,
    -0.096807, -0.138062, 0.022860, 0.195863, -0.002312, 0.129269, 0.071508, -0.032372,
    -0.042344, 0.000662, 0.002245, -0.048208, 0.029522, 0.035572, 0.465343, -0.000008,
    0.000000, 0.016189, -0.005443, -0.065830, -0.001229, 0.000014, -0.027186, 0.516569,
    0.818786, 0.797952, -0.884831, 0.441554, -0.062707, 0.184976, 0.045826, -0.009408,
    0.681945, -0.003375, 0.018746, 0.303206, -0.056407, 0.205605, -0.625546, -0.000663,
    0.000000, 0.084938, -0.319173, 0.378647, -0.005646, 0.001335, -0.245494, -0.650605,
    -0.000033, -0.008723, 0.001529, -0.000669, -0.000000, -0.000002, -0.000174, -0.000025,
    -0.000101, 0.000000, 0.000000, -0.000029, -0.000003, -0.000000, 0.000197, -0.000000,
    0.000000, -0.000000, -0.000000, 0.028870, 0.000236, -0.000002, 0.000034, 0.000000,
    -0.252999, -0.338535, 0.769545, -0.201060, 0.029429, 0.089800, 0.033656, 0.102273,
    -0.338556, 0.004809, -0.001090, -0.119847, 0.130486, 0.112298, 0.498713, 0.000053,
    0.000000, 0.030047, 0.305124, -0.117466, 0.001814, -0.000003, 0.180470, 0.562666,
    0.519649, 0.479799, -0.545200, 0.408419, -0.027938, 0.093643, 0.137633, 0.024835,
    0.463854, 0.001283, 0.012654, 0.235598, -0.044313, 0.044999, -0.346961, -0.001927,
    -0.000000, 0.012306, -0.214596, 0.235040, 0.018544, 0.000105, -0.160777, -0.472549,
    0.000000, -0.015400, -0.000000, 0.000066, -0.000029, -0.000087, 0.000000, 0.000000,
    0.006019, 0.000000, 0.000000, -0.002133, -0.004029, -0.000008, 0.000000, -0.000170,
    0.000001, -0.000000, -0.000000, 0.017841, 0.039892, -0.000343, 0.005330, -0.000000,
    0.176101, 0.667239, -0.319132, 0.237531, -0.050388, 0.139744, -0.146704, -0.242707,
    0.739940, 0.054746, 0.002104, 0.215140, -0.091251, -0.038078, -0.312609, -0.010784,
    0.001278, 0.102529, -0.030623, 0.427136, 0.085379, 0.008559, -0.142223, -0.328541,
    0.185663, 0.174854, -0.221022, 0.094774, -0.003213, 0.011367, 0.027614, 0.008807,
    0.180523, 0.001243, 0.001128, 0.062990, -0.026299, 0.003073, -0.156875, 0.000036,
    0.000000, 0.011734, -0.079718, 0.079020, 0.005721, 0.000220, -0.067944, -0.197726,
    -0.428104, -0.300848, 0.865465, -0.248070, 0.088391, 0.097781, 0.110390, 0.114290,
    -0.514852, 0.038922, 0.015582, -0.317666, 0.207236, 0.235725, 0.581573, -0.056467,
    0.000614, 0.099586, 0.556143, -0.020615, 0.081402, 0.002267, 0.293034, 0.790428,
    -0.407095, -0.692017, 0.962785, -0.352699, 0.108489, 0.209072, 0.113005, -0.054321,
    -0.541333, 0.036667, 0.005380, -0.269671, 0.266129, -0.040640, 0.876912, -0.001032,
    0.000000, 0.068739, 0.545586, -0.227727, -0.026106, -0.000378, 0.315212, 1.032906,
  ]);

  static final Float32List _b2 = Float32List.fromList([
    -0.077934, -0.038366, -0.131756, 0.664721, -0.050653, 0.111742, 0.374467, -0.133459,
    0.328029, 0.282830, 0.043229, 0.215825,
  ]);

  static final Float32List _w3 = Float32List.fromList([
    0.063317, -0.036125, -0.770200, 1.635892, -0.042693, -0.926934, 1.053970, -0.043605,
    1.160963, 0.357525, -1.366249, -1.775105,
  ]);

  static const double _b3 = 0.293470;

  static bool isQuickCandidate(List<Offset> rawPoints) => rawPoints.length >= 4;

  static ScratchEvalResult evaluateScratch({
    required List<Offset> scratchRawPoints,
    required List<List<Offset>> existingStrokePolylines,
    required List<Rect> existingStrokeBounds,
    required List<EditableShape> existingShapes,
  }) {
    if (scratchRawPoints.length < 4) return ScratchEvalResult.empty;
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

    // 3. Oscilaciones por eje (PCA 2D)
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

    final oscU = _countAxisOscillations(uVals, math.max(6.0, spanU * 0.22));
    final oscV = _countAxisOscillations(vVals, math.max(5.5, spanV * 0.26));
    if (math.max(oscU, oscV) < 2) return ScratchEvalResult.empty;

    // 4. Autocruces
    int selfCross = 0;
    for (int i = 0; i < n - 3 && selfCross < 6; i++) {
      for (int j = i + 2; j < n - 1; j++) {
        if (_segsIntersect(sampled[i], sampled[i + 1], sampled[j], sampled[j + 1])) {
          selfCross++;
          break;
        }
      }
    }

    // 5. Cruces y cercanía real contra trazos y formas
    final scratchBox = Rect.fromLTRB(minX, minY, maxX, maxY);
    final scratchPadBox = scratchBox.inflate(_hitRadius);

    final hitStrokeIndices = <int>[];
    final hitShapes = <EditableShape>[];
    final hitSampleSet = <int>{};
    final minDistPerSample = List<double>.filled(n - 1, diag);
    int totalCrossings = 0;
    double sumInterArea = 0.0;

    for (int idx = 0; idx < existingStrokePolylines.length; idx++) {
      final b = existingStrokeBounds[idx];
      if (!scratchPadBox.overlaps(b)) continue;
      final pts = existingStrokePolylines[idx];
      if (pts.isEmpty) continue;

      bool strokeHit = false;
      if (pts.length == 1) {
        for (int i = 0; i < n - 1; i++) {
          final d = _distPointToSeg(pts[0], sampled[i], sampled[i + 1]);
          if (d < minDistPerSample[i]) minDistPerSample[i] = d;
          if (d <= _hitRadius) {
            strokeHit = true;
            totalCrossings++;
            hitSampleSet.add(i);
          }
        }
      } else {
        final step = pts.length > 50 ? (pts.length ~/ 36) : 1;
        for (int i = 0; i < n - 1; i++) {
          final a = sampled[i], bPt = sampled[i + 1];
          double bestD = minDistPerSample[i];
          for (int j = 0; j < pts.length - 1; j += step) {
            final nj = math.min(j + step, pts.length - 1);
            final c = pts[j], dPt = pts[nj];
            if (_segsIntersect(a, bPt, c, dPt)) {
              strokeHit = true;
              totalCrossings++;
              hitSampleSet.add(i);
              bestD = 0.0;
              break;
            }
            final d = _distPointToSeg(a, c, dPt);
            if (d < bestD) bestD = d;
            if (d <= _hitRadius) {
              strokeHit = true;
              hitSampleSet.add(i);
            }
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

      if (segs.isNotEmpty) {
        for (int i = 0; i < n - 1; i++) {
          final a = sampled[i], bPt = sampled[i + 1];
          double bestD = minDistPerSample[i];
          for (final (c, dPt) in segs) {
            if (_segsIntersect(a, bPt, c, dPt)) {
              shapeHits++;
              totalCrossings++;
              hitSampleSet.add(i);
              bestD = 0.0;
              break;
            }
            final d = _distPointToSeg(a, c, dPt);
            if (d < bestD) bestD = d;
            if (d <= _hitRadius) {
              shapeHits++;
              hitSampleSet.add(i);
            }
          }
          minDistPerSample[i] = bestD;
        }
      } else {
        for (int i = 0; i < n - 1; i++) {
          if (shape.hitTestBody(sampled[i], _hitRadius)) {
            shapeHits++;
            hitSampleSet.add(i);
            minDistPerSample[i] = 0.0;
          }
        }
        if (shapeHits >= 2) totalCrossings += shapeHits;
      }

      if (shapeHits >= 2) {
        hitShapes.add(shape);
        sumInterArea += _interArea(scratchBox, sb.inflate(6.0));
      }
    }

    if (hitStrokeIndices.isEmpty && hitShapes.isEmpty) {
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
    for (final d in minDistPerSample) sumDist += d;
    final normMeanDist = math.min(2.0, (sumDist / minDistPerSample.length) / math.max(12.0, spanV));
    final directRatio = (sampled.last - sampled.first).distance / math.max(1.0, pathLen);

    final rawFeat = Float32List.fromList([
      math.min(2.5, diag / 120.0),
      math.min(2.5, (pathLen / math.max(1.0, diag)) / 4.0),
      math.min(2.0, oscU / 5.0),
      math.min(2.0, oscV / 5.0),
      math.min(2.5, totalCrossings / 6.0),
      math.min(1.0, hitCov),
      math.min(1.0, hitSpan),
      math.min(2.0, selfCross / 4.0),
      boxOverlap,
      normMeanDist,
      math.min(1.5, spanV / math.max(1.0, spanU)),
      directRatio,
    ]);

    double confidence = _forwardMlp(rawFeat);

    // Geometric guarantees:
    // 1) Back-and-forth zig-zag along main axis (oscU >= 2) never happens in sine/function graphs
    if (oscU >= 2 &&
        pathLen >= diag * 1.40 &&
        (totalCrossings >= 2 || hitCov >= 0.30)) {
      confidence = math.max(confidence, 0.92);
    }
    // 2) Self-crossing loops/scribbles over ink never happen in function graphs or normal cursive
    if (selfCross >= 2 && totalCrossings >= 2 && hitCov >= 0.30) {
      confidence = math.max(confidence, 0.90);
    }
    // 3) Tight wave scratch directly on top of a line or word (small vertical amplitude, high coverage)
    if (oscV >= 2 &&
        totalCrossings >= 3 &&
        hitCov >= 0.40 &&
        normMeanDist <= 0.65 &&
        spanV <= 58.0) {
      confidence = math.max(confidence, 0.85);
    }

    return ScratchEvalResult(
      isScratch: confidence >= threshold,
      confidence: confidence,
      hitStrokeIndices: hitStrokeIndices,
      hitShapes: hitShapes,
      features: rawFeat,
    );
  }

  static double _forwardMlp(Float32List raw) {
    final x = Float32List(12);
    for (int i = 0; i < 12; i++) {
      x[i] = (raw[i] - _mean[i]) / _std[i];
    }

    final h1 = Float32List(24);
    for (int j = 0; j < 24; j++) {
      double s = _b1[j];
      final base = j * 12;
      for (int i = 0; i < 12; i++) s += _w1[base + i] * x[i];
      h1[j] = s > 0.0 ? s : 0.0;
    }

    final h2 = Float32List(12);
    for (int j = 0; j < 12; j++) {
      double s = _b2[j];
      final base = j * 24;
      for (int i = 0; i < 24; i++) s += _w2[base + i] * h1[i];
      h2[j] = s > 0.0 ? s : 0.0;
    }

    double out = _b3;
    for (int i = 0; i < 12; i++) out += _w3[i] * h2[i];
    return 1.0 / (1.0 + math.exp(-out.clamp(-20.0, 20.0)));
  }

  static double _interArea(Rect a, Rect b) {
    final iw = math.max(0.0, math.min(a.right, b.right) - math.max(a.left, b.left));
    final ih = math.max(0.0, math.min(a.bottom, b.bottom) - math.max(a.top, b.top));
    return iw * ih;
  }

  static int _countAxisOscillations(List<double> vals, double thresh) {
    if (vals.length < 3) return 0;
    int dir = 0, turns = 0;
    double extreme = vals[0];
    for (int i = 1; i < vals.length; i++) {
      final v = vals[i];
      if (dir == 0) {
        if (v - extreme >= thresh) { dir = 1; extreme = v; }
        else if (extreme - v >= thresh) { dir = -1; extreme = v; }
      } else if (dir == 1) {
        if (v > extreme) extreme = v;
        else if (extreme - v >= thresh) { turns++; dir = -1; extreme = v; }
      } else {
        if (v < extreme) extreme = v;
        else if (v - extreme >= thresh) { turns++; dir = 1; extreme = v; }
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
}
