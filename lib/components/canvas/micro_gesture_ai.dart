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
/// Entrenada por `tools/train_scribble_ai.py` sobre 21.600 trazos sintéticos con penalización 5x
/// a falsos positivos para distinguir tachones reales de letras con rulos (`o`, `g`, `8`, `ס`, `ם`, `∞`, `m`, `w`).
class MicroGestureAI {
  static const int _nResample = 64;
  static const int numFeatures = 16;
  static const int _h1Size = 20;
  static const int _h2Size = 12;

  /// Umbral estricto calibrado en validación (<0.15% FPR, >94% recall).
  static const double threshold = 0.85;

  /// Proximidad geométrica estrecha punto-segmento para considerar cruce real (no bounding box).
  static const double _hitProximityRadius = 6.0;

  /// Guardrails físicos mínimos antes de clasificar/borrar.
  static const double _minDiagonal = 18.0;
  static const double _minPathLength = 60.0;
  static const double _minCompactnessDiag = 1.8;
  static const int _minReversalsFor4Passes = 3;
  static const int _minGeometricCrossings = 2;

  static const List<double> _mean = <double>[
    3.609799, 1.323584, 2.645891, 3.163715, 1.684086, 0.339978, 0.794882, 3.052810,
    0.317137, 4.565394, 2.546528, 0.463819, 0.174753, 0.692695, 0.547175, 0.243301,
  ];

  static const List<double> _std = <double>[
    1.922549, 0.732938, 3.283184, 3.435819, 2.461961, 0.402994, 0.765319, 1.585286,
    0.300343, 3.070432, 2.590811, 0.759960, 0.149029, 0.203332, 0.228275, 0.201311,
  ];

  static const List<double> _w1 = <double>[
    0.163727, 0.167322, -0.517348, 0.457255, 0.335258, 0.521256, -0.149679, -0.320787,
    0.347546, 0.300232, 0.164701, -0.353000, -0.590638, -0.579106, -0.048247, 0.120005,
    -0.385249, -0.235578, 0.558472, -1.817588, -0.267636, 0.158173, 0.063994, -0.220008,
    0.000425, -0.675248, 0.096104, 0.252895, 0.271702, -0.294495, 0.277280, -0.652744,
    -0.434943, -0.156461, 0.529602, -0.567314, -0.825728, -0.011250, -0.005211, 0.577228,
    -0.579237, 0.010195, 0.490795, 0.085242, -0.026238, -0.428098, -0.203460, -0.452186,
    0.417611, -0.146931, -0.199445, 0.399180, -0.590391, -0.826984, 0.196929, 0.197825,
    0.248168, -0.283658, -0.447502, -0.658876, 0.643883, 0.575710, -0.368429, 0.222107,
    -0.222937, -0.309931, -0.333363, 0.508205, -0.194365, 0.048084, -0.037925, -0.405227,
    -0.141764, -0.317540, -0.598139, 0.561192, -0.744806, 0.413585, -0.868209, 0.295414,
    -0.222456, -0.340114, 0.034484, -0.313974, 0.118170, -0.310229, -0.235514, -0.883658,
    -0.535756, -0.307620, 0.701430, 0.059883, -0.112546, 0.348974, 0.668945, 0.896711,
    -0.420333, -0.273934, -0.067707, 0.600354, -0.529014, 0.267592, -0.204875, 0.785394,
    -0.497719, -0.909350, 0.258198, 1.389373, -0.488537, -0.236819, -0.130861, -0.009433,
    -0.149643, -0.184397, -0.215599, 0.370728, -0.037917, -0.075757, 1.158352, 0.319736,
    0.208241, 0.062695, 0.622642, -0.118481, 0.465631, -0.508409, -0.233779, 0.208518,
    -0.198750, 0.107920, -0.284128, 0.155977, -0.272924, -0.511642, -0.251360, 0.558557,
    0.063715, -0.157490, 0.356040, 1.343715, -0.851282, 0.426331, 0.172144, -0.819881,
    0.158420, 0.254271, -0.812733, 0.182255, -0.447435, -0.135626, -0.063195, 0.417460,
    -0.139891, -0.196962, -0.864571, 0.680585, -0.062712, -0.220226, 0.307462, -1.114289,
    -0.499716, -0.187739, -0.760298, -0.385115, -0.189845, 0.338579, 0.831570, 0.582620,
    0.533946, -0.528059, 0.081512, -0.300076, 0.005293, -0.007902, 0.859001, -0.346899,
    0.788232, 0.417434, -1.066511, -1.273150, -0.521923, -0.038416, -0.116186, 0.032563,
    0.192830, 0.738429, 0.339797, -0.552068, -0.043930, 0.290481, 0.212880, 0.054644,
    -0.137001, -0.312878, -0.184517, -0.260197, -0.886001, -0.116239, -0.662082, -0.506878,
    -0.038996, -0.373150, -0.260300, 0.250335, -0.426939, 0.129575, -0.045695, -0.085889,
    0.247702, 0.011192, -0.564600, -0.073980, -0.056787, -0.004836, 0.506426, -0.196639,
    0.467282, -0.174475, -0.241003, 0.357675, -1.584087, 0.272968, -0.710555, 0.606239,
    -0.023821, 0.606192, 1.000260, 0.002464, -0.384000, 0.341738, -0.188981, -0.047122,
    0.505476, -0.532205, 0.456706, -0.122085, 1.130618, -0.488495, -0.026808, -0.201131,
    0.086277, 0.232560, -1.259398, -1.489973, 0.176196, 0.229269, 0.683395, -0.360417,
    0.177960, -0.422765, -0.240980, -0.196878, 0.173336, 0.206335, 0.474668, 0.136030,
    0.623948, 0.233636, 0.360198, -0.249363, 0.188294, -0.285000, 0.005003, 0.527255,
    -0.770953, 0.032515, 0.214507, 0.929606, -0.466264, 0.138428, -0.653125, 0.459052,
    -0.092345, 0.203991, 0.611470, 0.135168, -0.078949, -0.085292, -0.521158, 1.253074,
    0.308325, 0.092064, 0.044585, 0.808771, 0.896160, -0.039836, 0.632371, -0.314482,
    0.387110, 0.176601, -0.070104, -0.071222, 0.339796, -0.528303, 0.259680, -0.645323,
    -0.033013, 0.596689, -0.866079, -0.613343, 0.476420, -0.111106, -0.469268, 0.465203,
    0.968484, 1.332265, 0.584608, -0.221986, -0.207490, 0.050475, -0.260186, -0.405582,
    0.131774, -0.105770, 0.263295, 0.556341, -0.910216, -0.035770, -0.284874, 0.156430,
  ];

  static const List<double> _b1 = <double>[
    -0.157746, -0.831409, 0.220109, 0.186173, -0.036590, 0.078022, 0.186069, 0.231261,
    0.192534, -0.219586, 0.162544, 0.252183, -0.101530, 0.747904, -0.011591, 0.065724,
    -0.129591, -0.169529, -0.218597, 0.126596,
  ];

  static const List<double> _w2 = <double>[
    -0.004275, 0.668303, 0.405389, 0.347681, -0.218296, -0.190115, 0.160818, -0.217448,
    -0.434809, -0.500572, 0.377703, 0.548942, 0.273220, -0.596400, -0.127557, 0.329780,
    -0.384116, -0.097896, 0.215162, -0.031353, -0.350949, 0.653859, 0.248325, -0.811892,
    0.305901, -0.018832, -0.373440, -0.590197, -0.114605, -0.154076, 0.749018, 0.570537,
    -0.285225, 0.597220, -0.216099, 0.753540, -0.895423, -0.211457, -0.569043, -0.077458,
    0.350262, 0.663273, 0.224617, -0.366166, 0.236935, 0.291572, 0.383621, 0.237373,
    0.757790, -0.645763, -0.098025, 0.303988, -0.445469, 0.127737, 0.006523, 0.338182,
    -0.640961, 0.265359, -0.433075, -0.004739, -0.012314, -1.024428, -0.508802, 0.392783,
    0.849891, 0.915009, -0.786787, -0.048076, -0.417504, 0.466754, -0.107018, -0.930306,
    0.593378, 0.581519, 0.733130, -0.947744, 0.334783, 0.588529, -0.447044, 0.379668,
    0.138432, 0.089308, -0.024777, 0.110695, -0.052510, -0.067164, -0.026385, -0.176013,
    0.002039, 0.016854, 0.068002, 0.110429, -0.172191, 0.133609, 0.483065, -0.060335,
    0.178226, -0.422174, -0.146339, 0.308524, 0.325961, -0.043025, -0.038392, 0.271396,
    0.193535, -0.224015, -0.106175, -0.265870, 0.053660, 0.028859, -0.250822, -0.245896,
    0.001341, 0.223997, 0.391501, 0.004005, -0.006584, -0.308611, 0.060886, -0.233401,
    0.220257, 0.539935, 0.482764, 0.031405, -0.251098, -0.187662, 0.550490, 0.458387,
    0.275425, -0.162990, 0.273446, 0.311624, -0.121678, 0.091115, -0.767906, 0.443356,
    -0.480207, 0.058787, 0.616740, -0.078488, -0.276510, -0.425131, -0.684124, -0.120925,
    0.283371, 0.505049, -0.303294, -0.689993, -1.281100, -0.774433, -0.517983, -0.115940,
    0.400840, 1.039639, 1.032767, -1.064703, 0.469035, 0.098018, -1.070895, 1.033908,
    -0.471404, -0.376963, -0.105031, -0.043851, 0.270954, 0.267460, -0.901414, 0.087167,
    -0.110200, -0.307598, 0.131703, -0.031551, -0.023001, -0.180042, 0.007486, 0.174502,
    -0.043174, 0.833723, -0.194054, 0.022881, 0.228266, -0.415546, 0.340276, 0.936273,
    -0.704533, -0.198995, 1.119792, 0.442044, 0.144430, -0.943876, 0.062543, 0.218358,
    -0.325126, -0.902083, -0.690570, -0.097369, -0.001384, -0.435829, 0.351437, -0.250331,
    -0.054679, 0.341359, 0.603782, 0.604541, -0.693436, -0.223426, 0.562597, 0.577620,
    0.470582, -0.241534, 0.403736, 0.423134, -0.092953, -0.074816, -0.564807, 0.753245,
    -0.091648, 0.130603, 0.415699, -0.158085, -0.018404, 0.025440, 0.079560, 0.144724,
    0.158661, 0.054350, -0.115955, -0.119989, -0.252036, 0.143932, -0.419937, -0.184369,
    0.176896, 0.115247, 0.365777, -0.065496, 0.275580, -0.417070, -0.227883, 0.120579,
  ];

  static const List<double> _b2 = <double>[
    0.116276, -0.211689, 0.104630, 0.518534, -0.020043, -0.018726, 0.215901, 0.524428,
    -0.236499, 0.828929, 0.298851, 0.232184,
  ];

  static const List<double> _w3 = <double>[
    -0.868490, -1.498254, -1.067086, 1.419950, 0.294979, 0.422573, -0.797087, 2.376912,
    1.053608, -1.808500, -0.593838, 0.399360,
  ];

  static const double _b3 = -0.022080;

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

  /// Extrae las 16 features geométricas invariantes a escala.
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
    const stride = 2;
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

    // 5. Inversiones en X e Y (máximo y mínimo)
    final xs = List<double>.generate(n, (i) => pts[i].dx);
    final ys = List<double>.generate(n, (i) => pts[i].dy);
    final threshX = math.max(w * 0.18, diag * 0.05);
    final threshY = math.max(h * 0.18, diag * 0.05);
    final revX = w > diag * 0.06 ? _countAxisReversals(xs, threshX) : 0;
    final revY = h > diag * 0.06 ? _countAxisReversals(ys, threshY) : 0;
    final f9 = math.min(16.0, math.max(revX, revY).toDouble());
    final f10 = math.min(16.0, math.min(revX, revY).toDouble());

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

    // 8. Relación de aspecto del bounding box
    final f13 = math.min(w, h) / math.max(1e-6, math.max(w, h));

    // 9. Relación de autovalores / dispersión PCA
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
    final tr = cxx + cyy;
    final disc = math.sqrt(math.max(0.0, (cxx - cyy) * (cxx - cyy) + 4.0 * cxy * cxy));
    final lam1 = 0.5 * (tr + disc);
    final lam2 = math.max(0.0, 0.5 * (tr - disc));
    final f14 = math.sqrt(lam2 / math.max(1e-9, lam1));

    // 10. Cobertura repetida en grilla 5x5
    final grid = List<int>.filled(25, 0);
    int prevCell = -1;
    final invW = 5.0 / math.max(1e-6, w);
    final invH = 5.0 / math.max(1e-6, h);
    for (int i = 0; i < n; i++) {
      int gx = ((pts[i].dx - minX) * invW).floor();
      int gy = ((pts[i].dy - minY) * invH).floor();
      if (gx < 0) {
        gx = 0;
      } else if (gx > 4) {
        gx = 4;
      }
      if (gy < 0) {
        gy = 0;
      } else if (gy > 4) {
        gy = 4;
      }
      final cell = gy * 5 + gx;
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
  /// 1) Guardrails físicos (tamaño, longitud mínima y >= 4 pasadas reales),
  /// 2) Clasificación MLP estricta (>= 0.85),
  /// 3) Intersección geométrica real (>= 2 cruces reales sobre trazos/formas previas).
  static ScratchEvalResult evaluateScratch({
    required List<Offset> scratchRawPoints,
    required List<List<Offset>> existingStrokePolylines,
    required List<Rect> existingStrokeBounds,
    required List<EditableShape> existingShapes,
  }) {
    if (scratchRawPoints.length < 6) return ScratchEvalResult.empty;
    if (existingStrokePolylines.isEmpty && existingShapes.isEmpty) {
      return ScratchEvalResult.empty;
    }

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

    // Guardrail físico 1: descartar trazos demasiado chicos o cortos
    if (diag < _minDiagonal ||
        pathLen < _minPathLength ||
        pathLen < diag * _minCompactnessDiag) {
      return ScratchEvalResult.empty;
    }

    // 2. Extracción de features (exactamente igual a Python)
    final feats = _extractFeaturesFromResampled(sampled);
    final featFloat32 = Float32List.fromList(feats);

    // Guardrail físico 2: exigir al menos 4 pasadas reales (>= 3 inversiones en el eje principal)
    final maxAxisReversals = feats[9].round();
    if (maxAxisReversals < _minReversalsFor4Passes) {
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
    if (confidence < threshold) {
      return ScratchEvalResult(
        isScratch: false,
        confidence: confidence,
        hitStrokeIndices: const [],
        hitShapes: const [],
        features: featFloat32,
      );
    }

    // 4. Guardrail físico 3: intersección geométrica real (no solo bounding box)
    //    >= 2 cruces geométricos reales sobre trazos/formas previas; solo borrar trazos cruzados.
    final scratchBox = Rect.fromLTRB(minX, minY, maxX, maxY);
    final scratchPadBox = scratchBox.inflate(_hitProximityRadius);

    final hitStrokeIndices = <int>[];
    final hitShapes = <EditableShape>[];
    int totalGeometricCrossings = 0;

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
            if (i - lastHitSeg >= 3) {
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
          if (segHit && i - lastHitSeg >= 3) {
            strokeCrossings++;
            lastHitSeg = i;
          }
        }
      }

      if (strokeCrossings > 0) {
        hitStrokeIndices.add(idx);
        totalGeometricCrossings += strokeCrossings;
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

    if (totalGeometricCrossings < _minGeometricCrossings ||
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
