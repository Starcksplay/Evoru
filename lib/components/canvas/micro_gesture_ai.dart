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

/// Micro-IA MLP (16 -> 20 ReLU -> 12 ReLU -> 1 Sigmoid) en Dart puro (<0.15 ms, 0 MB RAM extra).
/// Entrenada por `tools/train_scribble_ai.py` sobre 23.700 trazos sintéticos realistas
/// (tachones humanos redondeados en U, bucles aplastados, 3-10 pasadas en cualquier ángulo
/// vs. negativos difíciles `o`, `g`, `8`, `ס`, `ם`, `ש`, `∞`, `m`, `w`).
class MicroGestureAI {
  static const int _nResample = 64;
  static const int numFeatures = 16;
  static const int _h1Size = 20;
  static const int _h2Size = 12;

  /// Umbral por defecto (modo Normal: >96% recall en tachones humanos, <0.3% FPR).
  static const double threshold = 0.58;

  /// Devuelve el umbral de probabilidad según la preferencia `evoruScribbleSensitivity`:
  /// 0 = Sensible (0.40), 1 = Normal (0.58), 2 = Estricto (0.78).
  static double thresholdForSensitivity(int sensitivity) => switch (sensitivity) {
        0 => 0.40,
        2 => 0.78,
        _ => threshold,
      };

  /// Proximidad geométrica punto-segmento para considerar cruce real sobre tinta.
  static const double _hitProximityRadius = 14.0;

  /// Guardrails físicos mínimos antes de clasificar/borrar (permiten tachar palabras/símbolos cortos).
  static const double _minDiagonal = 14.0;
  static const double _minPathLength = 45.0;
  static const double _minCompactnessDiag = 1.5;
  static const int _minPcaReversals = 2; // >= 3 pasadas de ida y vuelta en cualquier ángulo
  static const double _shortStrokeMaxDiag = 38.0; // signos '-', '+', '1' o letras chicas

  static const List<double> _mean = <double>[
    3.550891, 1.310809, 2.531646, 2.961498, 1.061762, 0.282639, 1.062058, 2.765324,
    0.422680, 4.294937, 2.116297, 0.444926, 0.175750, 0.497907, 0.488563, 0.254580,
  ];

  static const List<double> _std = <double>[
    1.738678, 0.667991, 2.806121, 2.873988, 1.862220, 0.394950, 1.041757, 1.401343,
    0.350692, 2.683249, 1.992477, 0.690441, 0.145884, 0.254209, 0.245008, 0.212914,
  ];

  static const List<double> _w1 = <double>[
    -0.207960, -0.334124, -0.138607, 0.501634, -0.177627, 0.301281, 0.072565, -0.216136,
    0.262479, -0.382562, -0.108368, 0.202748, -0.950013, -0.218935, -0.114086, 0.653658,
    0.126970, -0.046260, 0.186682, -0.352659, -0.245733, 0.061990, -0.196198, -0.419298,
    -0.052102, -0.108286, -0.040770, 0.036293, -0.107927, -0.013515, -0.036504, -0.186241,
    -0.630147, -0.138437, 0.241680, 0.160291, -0.463231, -0.287463, 0.075940, 0.441228,
    -0.163460, 0.046064, 0.232138, -0.154246, -0.095254, 0.016278, -0.100397, -0.529151,
    0.381087, 0.326877, -0.339546, 0.365099, -0.016798, -0.036544, 0.161441, -0.194245,
    0.003412, 0.241344, 0.046481, -0.797668, 0.134919, 0.445802, -0.523571, 0.108592,
    0.248479, 0.145242, -0.408558, -0.029349, -0.031408, -0.039115, 0.054340, -0.137211,
    0.474170, -0.083158, 0.101046, 0.243305, -0.149908, 0.144594, -0.049329, 0.379657,
    -0.268361, -0.319973, 0.009289, 0.004825, -0.166160, -0.036478, -0.138400, -0.242847,
    -0.199587, -0.184165, -0.065821, 0.143239, -0.390001, -0.077639, -0.163490, 0.704326,
    -0.050170, 0.059167, -0.051546, 0.904003, -0.517195, -0.402117, 0.092169, 0.116904,
    -0.197736, 0.299643, 0.167682, 0.443523, -0.197230, 0.069108, 0.245979, -0.145914,
    -0.196026, 0.312338, -0.090124, 0.406007, -0.002852, -0.090998, 0.559365, -0.254282,
    -0.081483, -0.249073, 0.233641, -0.199440, 0.161647, -0.691052, 0.396856, 0.642083,
    -0.753000, -0.303902, 0.181343, -0.323196, 0.072077, -0.015731, -0.231389, 0.309423,
    0.223846, 0.315349, 0.149741, 0.819174, -0.688878, -0.169987, 0.105657, -0.742995,
    -0.112033, -0.092826, -0.044249, -0.031946, -0.030509, 0.041699, -0.168815, -0.145096,
    -0.005373, -0.134556, -0.106546, 0.023471, -0.034356, 0.224446, 0.194680, -0.027643,
    -0.501831, 0.167526, -0.399820, -0.717338, -0.033400, 0.196616, 0.689974, 0.267196,
    0.197979, -0.428214, -0.006829, -0.371124, -0.024513, 0.136248, 0.231353, 0.212598,
    0.136573, 0.365791, -0.321318, -0.919926, -0.177816, 0.007167, -0.213850, -0.167715,
    -0.189400, -0.412693, 0.324731, 0.278226, 0.093349, -0.017624, -0.117286, -0.459303,
    -0.055686, -0.034833, 0.000395, -0.020819, -0.047703, 0.009693, -0.012157, 0.009597,
    -0.005108, -0.078213, 0.028205, 0.083072, -0.201439, -0.013718, 0.062120, 0.199844,
    0.984273, 0.297440, -0.273888, -0.050661, -0.335324, -0.674580, 0.208415, 0.150165,
    0.478916, 0.198001, 0.066482, -0.169042, 0.073773, 0.119678, -0.668756, -0.610920,
    0.783250, 0.539437, 0.232766, -0.056431, -0.228862, 0.307179, -0.007675, -0.399445,
    0.157866, -0.231558, -0.109495, 0.079688, 0.257967, -0.555164, -0.138609, -0.386926,
    0.121147, 0.653237, -0.701879, -0.299797, 0.271452, 0.051476, 0.261992, 0.002894,
    -0.219358, -0.739179, 0.373124, 0.224492, -0.497028, -0.331333, 0.243088, 0.074407,
    -0.183121, -0.570547, 0.473855, -0.139664, -0.101457, -0.179251, -0.052597, 0.028708,
    -0.712827, 0.251843, 0.249475, 0.354674, -0.561762, 0.377777, 0.049460, 0.361475,
    -0.076386, -0.148270, 0.686411, 0.083399, -0.053861, 0.036788, 0.044374, 0.484177,
    -0.039091, -0.130019, -0.173813, 0.120142, 0.097405, 0.002663, -0.215271, -0.164209,
    0.181286, 0.349748, 0.038091, -0.037618, 0.181092, -0.188846, 0.342470, -0.323442,
    -0.112074, 0.494739, -0.252262, -0.820974, 0.293729, -0.222485, 0.068842, 0.088923,
    0.957061, 0.643699, 0.129783, -0.132224, -0.155135, 0.155878, 0.092103, -0.085589,
    0.016462, 0.191365, 0.164782, 0.265463, -0.680745, -0.110367, -0.265313, -0.256362,
  ];

  static const List<double> _b1 = <double>[
    -0.243739, 0.483817, 0.444182, 0.130084, -0.205138, -0.169175, -0.075814, -0.095780,
    0.083631, -0.199719, 0.644095, -0.343911, -0.207209, 0.330945, 0.478333, 0.319507,
    0.137375, 0.308188, -0.366812, 0.367526,
  ];

  static const List<double> _w2 = <double>[
    -0.084920, 0.156050, -0.072416, 0.225283, 0.061047, -0.042447, 0.103921, 0.458380,
    0.143245, 0.072217, 0.261847, 0.393954, 0.013056, -0.443432, -0.127692, 0.651112,
    -0.484160, -0.159157, 0.501472, -0.125495, -0.218615, 0.199948, 0.022622, -0.312604,
    0.005060, -0.036254, -0.089669, 0.133380, 0.132791, 0.100163, 0.150128, 0.345339,
    -0.006036, -0.183091, 0.088880, 0.476173, -0.125055, -0.082634, 0.031286, -0.035858,
    -0.000000, 0.000000, -0.000000, -0.000000, -0.000000, 0.000000, -0.000000, 0.000000,
    -0.000000, -0.000000, -0.000000, -0.000000, -0.000000, 0.000002, 0.000003, 0.000000,
    -0.000000, -0.000000, -0.000032, 0.000081, 0.000000, -0.000000, 0.000000, 0.000000,
    0.000000, -0.000000, -0.000000, -0.000000, 0.000000, 0.000000, -0.000000, 0.000000,
    -0.000000, -0.000000, 0.000000, 0.000000, -0.000000, 0.000000, 0.000000, 0.000000,
    0.181185, 0.078181, -0.028852, -0.145712, -0.078964, 0.156161, -0.105772, -0.028248,
    -0.064291, 0.066792, -0.051368, -0.182414, 0.036746, -0.061650, 0.132385, -0.201982,
    0.127519, -0.110369, -0.007809, 0.059311, 0.532297, 0.175485, -0.036581, -0.378535,
    -0.219297, 0.403157, -0.255250, -0.089557, -0.159782, 0.177078, -0.111856, -0.456424,
    0.095470, -0.206034, 0.307265, -0.491198, 0.305557, -0.284620, -0.094255, 0.089343,
    -0.105681, 0.040483, 0.259650, 0.070044, 0.085115, -0.148669, 0.430303, 0.510325,
    0.524835, 0.026518, 0.187665, 0.341163, -0.012115, -0.227134, -0.367320, 0.474318,
    -0.435541, 0.259997, 0.360684, -0.237469, -0.131669, 0.484714, -0.721574, 0.170936,
    0.233339, -0.228184, -0.364424, -0.621929, -0.683631, -0.156170, -0.648547, 0.156664,
    -0.152981, 1.051417, 0.700048, -0.400748, 0.297890, 0.556273, -0.440783, 0.917564,
    -0.346376, 0.055139, -0.013433, 0.238873, 0.178818, -0.150138, -0.088719, -0.241387,
    -0.283451, -0.166467, 0.037549, 0.096798, -0.068139, 0.563826, 0.276533, -0.113192,
    -0.042100, 0.332592, -0.148263, 0.369943, -0.734693, 0.001655, 0.319197, 0.513476,
    -0.529321, -0.431567, 0.649979, 0.229010, 0.774457, 0.105071, 0.359551, 0.493071,
    -0.137653, -0.551991, -0.092947, 0.402301, -0.078755, -0.222806, 0.284267, -0.392145,
    -0.589451, 0.045287, 0.343520, 0.449871, -0.457920, -0.410657, 0.471022, 0.231024,
    0.564475, 0.102432, 0.236310, 0.386167, -0.112330, -0.421412, -0.259105, 0.356224,
    -0.109076, 0.303491, 0.306974, -0.403625, 0.677932, 0.337451, -0.153384, -0.344651,
    -0.262038, 0.554697, -0.512580, -0.220017, -0.377798, 0.281887, -0.294017, -0.654175,
    0.137298, -0.114454, 0.598125, -0.677232, 0.666318, -0.216934, 0.029079, 0.137105,
  ];

  static const List<double> _b2 = <double>[
    0.264194, -0.212803, -0.157237, -0.051543, 0.124194, 0.313974, 0.321822, 0.140028,
    -0.248194, 0.261104, 0.357627, 0.313124,
  ];

  static const List<double> _w3 = <double>[
    -1.078631, -0.759067, -0.000004, 0.000000, 0.444069, 1.209223, -1.091147, 2.110301,
    0.936859, -1.641362, -1.241318, 1.617869,
  ];

  static const double _b3 = -0.105384;

  static bool isQuickCandidate(List<Offset> rawPoints) => rawPoints.length >= 6;

  /// Remuestrea el trazo uniformemente por longitud de arco a 64 puntos.
  /// Idéntico a `resample_stroke` en `tools/train_scribble_ai.py`.
  static List<Offset> resampleStroke(List<Offset> rawPts) {
    final n = rawPts.length;
    if (n == 0) return List<Offset>.filled(_nResample, Offset.zero);
    if (n == 1) return List<Offset>.filled(_nResample, rawPts.first);

    final cum = List<double>.filled(n, 0.0);
    for (int i = 1; i < n; i++) {
      final dx = rawPts[i].dx - rawPts[i - 1].dx;
      final dy = rawPts[i].dy - rawPts[i - 1].dy;
      cum[i] = cum[i - 1] + math.sqrt(dx * dx + dy * dy);
    }

    final total = cum.last;
    if (total < 1e-6) return List<Offset>.filled(_nResample, rawPts.first);

    final out = List<Offset>.filled(_nResample, Offset.zero);
    int j = 0;
    const invDenom = 1.0 / (_nResample - 1);
    for (int k = 0; k < _nResample; k++) {
      final target = total * (k * invDenom);
      while (j < n - 2 && cum[j + 1] < target) {
        j++;
      }
      final seg = cum[j + 1] - cum[j];
      final t = seg > 1e-6 ? (target - cum[j]) / seg : 0.0;
      out[k] = Offset(
        rawPts[j].dx + t * (rawPts[j + 1].dx - rawPts[j].dx),
        rawPts[j].dy + t * (rawPts[j + 1].dy - rawPts[j].dy),
      );
    }
    return out;
  }

  /// Extrae las 16 features geométricas invariantes a escala y rotación (PCA).
  /// Idéntico 100% a `extract_features` en `tools/train_scribble_ai.py`.
  static List<double> extractFeatures(List<Offset> rawPts) {
    final pts = resampleStroke(rawPts);
    return _extractFeaturesFromResampled(pts);
  }

  static List<double> _extractFeaturesFromResampled(List<Offset> pts) {
    const n = _nResample;
    double minX = pts[0].dx;
    double maxX = pts[0].dx;
    double minY = pts[0].dy;
    double maxY = pts[0].dy;
    double mx = 0.0;
    double my = 0.0;
    double pathLen = 0.0;

    for (int i = 0; i < n; i++) {
      final px = pts[i].dx;
      final py = pts[i].dy;
      if (px < minX) minX = px;
      if (px > maxX) maxX = px;
      if (py < minY) minY = py;
      if (py > maxY) maxY = py;
      mx += px;
      my += py;
      if (i > 0) {
        final dx = px - pts[i - 1].dx;
        final dy = py - pts[i - 1].dy;
        pathLen += math.sqrt(dx * dx + dy * dy);
      }
    }

    mx /= n;
    my /= n;
    final w = maxX - minX;
    final h = maxY - minY;
    final diag = math.sqrt(w * w + h * h);
    final perim = 2.0 * (w + h);

    if (diag < 1e-3 || pathLen < 1e-3) {
      return List<double>.filled(numFeatures, 0.0);
    }

    // 1. Compacidad
    final f0 = math.min(12.0, pathLen / diag);
    final f1 = math.min(6.0, pathLen / math.max(1e-6, perim));

    // 2 & 3. Inversiones bruscas (>120°) y moderadas (>90°) + alternancia de signo
    // stride=3 capta vueltas humanas redondeadas en U sin disparar en curvas suaves de o/g.
    const stride = 3;
    final angles = List<double>.filled(n, 0.0);
    final signs = List<int>.filled(n, 0);
    for (int i = stride; i < n - stride; i++) {
      final v1x = pts[i].dx - pts[i - stride].dx;
      final v1y = pts[i].dy - pts[i - stride].dy;
      final v2x = pts[i + stride].dx - pts[i].dx;
      final v2y = pts[i + stride].dy - pts[i].dy;
      final l1 = math.sqrt(v1x * v1x + v1y * v1y);
      final l2 = math.sqrt(v2x * v2x + v2y * v2y);
      if (l1 > 1e-5 && l2 > 1e-5) {
        final cross = v1x * v2y - v1y * v2x;
        final dot = v1x * v2x + v1y * v2y;
        final ang = math.atan2(cross, dot);
        angles[i] = ang.abs();
        signs[i] = cross >= 0.0 ? 1 : -1;
      }
    }

    const deg120 = 2.0 * math.pi / 3.0;
    const deg90 = 0.5 * math.pi;

    int sharpRev = 0;
    int lastSharp = -10;
    for (int i = stride; i < n - stride; i++) {
      final a = angles[i];
      if (a >= deg120 && a >= angles[i - 1] && a >= angles[i + 1]) {
        if (i - lastSharp >= 3) {
          sharpRev++;
          lastSharp = i;
        }
      }
    }

    final modSigns = <int>[];
    int lastMod = -10;
    for (int i = stride; i < n - stride; i++) {
      final a = angles[i];
      if (a >= deg90 && a >= angles[i - 1] && a >= angles[i + 1]) {
        if (i - lastMod >= 3) {
          modSigns.add(signs[i]);
          lastMod = i;
        }
      }
    }

    final modRev = modSigns.length;
    int signFlips = 0;
    for (int i = 1; i < modRev; i++) {
      if (modSigns[i] != modSigns[i - 1]) signFlips++;
    }

    final f2 = math.min(16.0, sharpRev.toDouble());
    final f3 = math.min(20.0, modRev.toDouble());
    final f4 = math.min(18.0, signFlips.toDouble());
    final f5 = modRev >= 2 ? signFlips / (modRev - 1) : 0.0;

    // 4. Ángulo neto de enrollamiento vs absoluto acumulado
    double netTurn = 0.0;
    double absTurn = 0.0;
    for (int i = 1; i < n - 1; i++) {
      final v1x = pts[i].dx - pts[i - 1].dx;
      final v1y = pts[i].dy - pts[i - 1].dy;
      final v2x = pts[i + 1].dx - pts[i].dx;
      final v2y = pts[i + 1].dy - pts[i].dy;
      final l1 = math.sqrt(v1x * v1x + v1y * v1y);
      final l2 = math.sqrt(v2x * v2x + v2y * v2y);
      if (l1 > 1e-5 && l2 > 1e-5) {
        final ang = math.atan2(v1x * v2y - v1y * v2x, v1x * v2x + v1y * v2y);
        netTurn += ang;
        absTurn += ang.abs();
      }
    }

    const twoPi = 2.0 * math.pi;
    final f6 = math.min(6.0, netTurn.abs() / twoPi);
    final f7 = math.min(12.0, absTurn / twoPi);
    final f8 = netTurn.abs() / math.max(1e-6, absTurn);

    // 5 & 9. PCA: ejes principales invariantes a rotación + inversiones en eje principal y perpendicular
    double cxx = 0.0;
    double cyy = 0.0;
    double cxy = 0.0;
    for (int i = 0; i < n; i++) {
      final dx = pts[i].dx - mx;
      final dy = pts[i].dy - my;
      cxx += dx * dx;
      cyy += dy * dy;
      cxy += dx * dy;
    }

    final theta = 0.5 * math.atan2(2.0 * cxy, cxx - cyy);
    final ux = math.cos(theta);
    final uy = math.sin(theta);

    final uVals = List<double>.filled(n, 0.0);
    final vVals = List<double>.filled(n, 0.0);
    double minU = double.infinity;
    double maxU = double.negativeInfinity;
    double minV = double.infinity;
    double maxV = double.negativeInfinity;
    for (int i = 0; i < n; i++) {
      final dx = pts[i].dx - mx;
      final dy = pts[i].dy - my;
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
    final threshU = math.max(spanU * 0.16, diag * 0.05);
    final threshV = math.max(spanV * 0.16, diag * 0.05);
    final revU = spanU > diag * 0.06 ? _countAxisReversals(uVals, threshU) : 0;
    final revV = spanV > diag * 0.06 ? _countAxisReversals(vVals, threshV) : 0;
    final f9 = math.min(16.0, math.max(revU, revV).toDouble());
    final f10 = math.min(16.0, math.min(revU, revV).toDouble());

    // 6. Auto-intersecciones normalizadas
    int selfCross = 0;
    for (int i = 0; i < n - 3 && selfCross < 30; i++) {
      final a = pts[i];
      final b = pts[i + 1];
      for (int j = i + 2; j < n - 1; j++) {
        if (_segsIntersect(a, b, pts[j], pts[j + 1])) {
          selfCross++;
          if (selfCross >= 30) break;
        }
      }
    }
    final f11 = selfCross / 10.0;

    // 7. Relación inicio-fin / longitud
    final direct = math.sqrt(
      (pts.last.dx - pts.first.dx) * (pts.last.dx - pts.first.dx) +
          (pts.last.dy - pts.first.dy) * (pts.last.dy - pts.first.dy),
    );
    final f12 = direct / pathLen;

    // 8. Relación de aspecto alineada a PCA
    final f13 = math.min(spanU, spanV) / math.max(1e-6, math.max(spanU, spanV));

    // 9. Relación de autovalores / dispersión PCA
    final tr = cxx + cyy;
    final disc = math.sqrt(math.max(0.0, (cxx - cyy) * (cxx - cyy) + 4.0 * cxy * cxy));
    final lam1 = 0.5 * (tr + disc);
    final lam2 = math.max(0.0, 0.5 * (tr - disc));
    final f14 = math.sqrt(lam2 / math.max(1e-9, lam1));

    // 10. Cobertura repetida en grilla 5x5 alineada a PCA
    final grid = List<int>.filled(25, 0);
    int prevCell = -1;
    final invU = 5.0 / math.max(1e-6, spanU);
    final invV = 5.0 / math.max(1e-6, spanV);
    for (int i = 0; i < n; i++) {
      int gu = ((uVals[i] - minU) * invU).floor();
      int gv = ((vVals[i] - minV) * invV).floor();
      if (gu < 0) {
        gu = 0;
      } else if (gu > 4) {
        gu = 4;
      }
      if (gv < 0) {
        gv = 0;
      } else if (gv > 4) {
        gv = 4;
      }
      final cell = gv * 5 + gu;
      if (cell != prevCell) {
        grid[cell]++;
        prevCell = cell;
      }
    }
    int revisited = 0;
    for (final c in grid) {
      if (c >= 2) revisited++;
    }
    final f15 = revisited / 25.0;

    return <double>[
      f0, f1, f2, f3, f4, f5, f6, f7,
      f8, f9, f10, f11, f12, f13, f14, f15,
    ];
  }

  /// Devuelve la probabilidad [0..1] de que un trazo aislado sea un tachón de borrado.
  static double predictProbability(List<Offset> rawPoints) {
    if (rawPoints.length < 4) return 0.0;
    final feats = extractFeatures(rawPoints);
    return _forwardMlp(feats);
  }

  /// Evalúa si `scratchRawPoints` es un tachón real de borrado aplicando:
  /// 1) Guardrails físicos en eje principal PCA (`>= 2` inversiones = >= 3 pasadas en cualquier ángulo),
  /// 2) Clasificación MLP calibrada por sensibilidad (`confidenceThreshold`),
  /// 3) Intersección geométrica real (tolerancia 14px, >= 2 cruces o >= 1 cruce sobre trazo muy corto).
  static ScratchEvalResult evaluateScratch({
    required List<Offset> scratchRawPoints,
    required List<List<Offset>> existingStrokePolylines,
    required List<Rect> existingStrokeBounds,
    required List<EditableShape> existingShapes,
    double? confidenceThreshold,
  }) {
    if (scratchRawPoints.length < 6) return ScratchEvalResult.empty;
    if (existingStrokePolylines.isEmpty && existingShapes.isEmpty) {
      return ScratchEvalResult.empty;
    }

    final activeThreshold = confidenceThreshold ?? threshold;

    // 1. Remuestreo uniforme espacial a 64 puntos
    final sampled = resampleStroke(scratchRawPoints);
    const n = _nResample;

    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = double.negativeInfinity;
    double maxY = double.negativeInfinity;
    double pathLen = 0.0;
    for (int i = 0; i < n; i++) {
      final p = sampled[i];
      if (p.dx < minX) minX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy > maxY) maxY = p.dy;
      if (i > 0) {
        final dx = p.dx - sampled[i - 1].dx;
        final dy = p.dy - sampled[i - 1].dy;
        pathLen += math.sqrt(dx * dx + dy * dy);
      }
    }

    final w = maxX - minX;
    final h = maxY - minY;
    final diag = math.sqrt(w * w + h * h);

    // Guardrail físico 1: tamaño y longitud mínimos razonables
    if (diag < _minDiagonal ||
        pathLen < _minPathLength ||
        pathLen < diag * _minCompactnessDiag) {
      return ScratchEvalResult.empty;
    }

    // 2. Extracción de features (100% idéntica a Python, proyectada en PCA)
    final feats = _extractFeaturesFromResampled(sampled);
    final featFloat32 = Float32List.fromList(feats);

    // Guardrail físico 2: >= 2 inversiones reales sobre eje principal PCA (>= 3 pasadas en cualquier ángulo)
    final maxPcaReversals = feats[9].round();
    if (maxPcaReversals < _minPcaReversals) {
      return ScratchEvalResult(
        isScratch: false,
        confidence: 0.0,
        hitStrokeIndices: const [],
        hitShapes: const [],
        features: featFloat32,
      );
    }

    // 3. Inferencia MLP pura en Dart
    final confidence = _forwardMlp(feats);
    if (confidence < activeThreshold) {
      return ScratchEvalResult(
        isScratch: false,
        confidence: confidence,
        hitStrokeIndices: const [],
        hitShapes: const [],
        features: featFloat32,
      );
    }

    // 4. Guardrail físico 3: intersección geométrica real (tolerancia 14px, no solo bounding box)
    final scratchBox = Rect.fromLTRB(minX, minY, maxX, maxY);
    final scratchPadBox = scratchBox.inflate(_hitProximityRadius);

    final hitStrokeIndices = <int>[];
    final hitShapes = <EditableShape>[];
    int totalGeometricCrossings = 0;
    bool hitVeryShortStroke = false;

    for (int idx = 0; idx < existingStrokePolylines.length; idx++) {
      final b = existingStrokeBounds[idx];
      if (!scratchPadBox.overlaps(b)) continue;
      final pts = existingStrokePolylines[idx];
      if (pts.isEmpty) continue;

      int strokeCrossings = 0;
      int lastHitSeg = -10;

      if (pts.length == 1) {
        for (int i = 0; i < n - 1; i++) {
          final d = _distPointToSeg(pts[0], sampled[i], sampled[i + 1]);
          if (d <= _hitProximityRadius) {
            if (i - lastHitSeg >= 2) {
              strokeCrossings++;
              lastHitSeg = i;
            }
          }
        }
      } else {
        final step = pts.length > 64 ? (pts.length ~/ 48) : 1;
        for (int i = 0; i < n - 1; i++) {
          final a = sampled[i];
          final bPt = sampled[i + 1];
          bool segHit = false;
          for (int j = 0; j < pts.length - 1; j += step) {
            final nj = math.min(j + step, pts.length - 1);
            final c = pts[j];
            final dPt = pts[nj];
            if (_segsIntersect(a, bPt, c, dPt) ||
                _distSegToSeg(a, bPt, c, dPt) <= _hitProximityRadius) {
              segHit = true;
              break;
            }
          }
          if (segHit && i - lastHitSeg >= 2) {
            strokeCrossings++;
            lastHitSeg = i;
          }
        }
      }

      if (strokeCrossings > 0) {
        hitStrokeIndices.add(idx);
        totalGeometricCrossings += strokeCrossings;
        final strokeDiag = math.sqrt(b.width * b.width + b.height * b.height);
        if (strokeDiag <= _shortStrokeMaxDiag) {
          hitVeryShortStroke = true;
        }
      }
    }

    for (final shape in existingShapes) {
      final sb = shape.bounds;
      if (!scratchPadBox.overlaps(sb)) continue;
      final segs = shape.snapSegments;
      int shapeCrossings = 0;
      int lastHitSeg = -10;

      if (segs.isNotEmpty) {
        for (int i = 0; i < n - 1; i++) {
          final a = sampled[i];
          final bPt = sampled[i + 1];
          bool segHit = false;
          for (final (c, dPt) in segs) {
            if (_segsIntersect(a, bPt, c, dPt) ||
                _distSegToSeg(a, bPt, c, dPt) <= _hitProximityRadius) {
              segHit = true;
              break;
            }
          }
          if (segHit && i - lastHitSeg >= 2) {
            shapeCrossings++;
            lastHitSeg = i;
          }
        }
      } else {
        for (int i = 0; i < n - 1; i++) {
          if (shape.hitTestBody(sampled[i], _hitProximityRadius)) {
            if (i - lastHitSeg >= 2) {
              shapeCrossings++;
              lastHitSeg = i;
            }
          }
        }
      }

      if (shapeCrossings > 0) {
        hitShapes.add(shape);
        totalGeometricCrossings += shapeCrossings;
      }
    }

    final minRequiredCrossings = hitVeryShortStroke ? 1 : 2;
    if (totalGeometricCrossings < minRequiredCrossings ||
        (hitStrokeIndices.isEmpty && hitShapes.isEmpty)) {
      return ScratchEvalResult(
        isScratch: false,
        confidence: confidence,
        hitStrokeIndices: const [],
        hitShapes: const [],
        features: featFloat32,
      );
    }

    return ScratchEvalResult(
      isScratch: true,
      confidence: confidence,
      hitStrokeIndices: hitStrokeIndices,
      hitShapes: hitShapes,
      features: featFloat32,
    );
  }

  static double _forwardMlp(List<double> raw) {
    final x = List<double>.filled(numFeatures, 0.0);
    for (int i = 0; i < numFeatures; i++) {
      x[i] = (raw[i] - _mean[i]) / _std[i];
    }

    final h1 = List<double>.filled(_h1Size, 0.0);
    for (int j = 0; j < _h1Size; j++) {
      double s = _b1[j];
      final base = j * numFeatures;
      for (int i = 0; i < numFeatures; i++) {
        s += _w1[base + i] * x[i];
      }
      h1[j] = s > 0.0 ? s : 0.0;
    }

    final h2 = List<double>.filled(_h2Size, 0.0);
    for (int j = 0; j < _h2Size; j++) {
      double s = _b2[j];
      final base = j * _h1Size;
      for (int i = 0; i < _h1Size; i++) {
        s += _w2[base + i] * h1[i];
      }
      h2[j] = s > 0.0 ? s : 0.0;
    }

    double out = _b3;
    for (int i = 0; i < _h2Size; i++) {
      out += _w3[i] * h2[i];
    }
    return 1.0 / (1.0 + math.exp(-out.clamp(-20.0, 20.0)));
  }

  static int _countAxisReversals(List<double> vals, double thresh) {
    if (vals.length < 3) return 0;
    int dir = 0;
    int turns = 0;
    double extreme = vals[0];
    for (int i = 1; i < vals.length; i++) {
      final v = vals[i];
      if (dir == 0) {
        if (v - extreme >= thresh) {
          dir = 1;
          extreme = v;
        } else if (extreme - v >= thresh) {
          dir = -1;
          extreme = v;
        }
      } else if (dir == 1) {
        if (v > extreme) {
          extreme = v;
        } else if (extreme - v >= thresh) {
          turns++;
          dir = -1;
          extreme = v;
        }
      } else {
        if (v < extreme) {
          extreme = v;
        } else if (v - extreme >= thresh) {
          turns++;
          dir = 1;
          extreme = v;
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
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    final len2 = dx * dx + dy * dy;
    if (len2 == 0.0) return (p - a).distance;
    final t = (((p.dx - a.dx) * dx + (p.dy - a.dy) * dy) / len2).clamp(0.0, 1.0);
    return (p - Offset(a.dx + t * dx, a.dy + t * dy)).distance;
  }

  static double _distSegToSeg(Offset a, Offset b, Offset c, Offset d) {
    final d1 = _distPointToSeg(a, c, d);
    final d2 = _distPointToSeg(b, c, d);
    final d3 = _distPointToSeg(c, a, b);
    final d4 = _distPointToSeg(d, a, b);
    return math.min(math.min(d1, d2), math.min(d3, d4));
  }
}
