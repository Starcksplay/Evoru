import 'dart:math' as math;
import 'dart:ui';
import 'shape_ai.dart';

sealed class DetectedShape {}

class DetectedLine extends DetectedShape {
  final Offset start;
  final Offset end;
  DetectedLine(this.start, this.end);
}

/// Sirve tanto para círculos perfectos (width == height) como para óvalos estirados.
class DetectedOval extends DetectedShape {
  final Rect rect;
  DetectedOval(this.rect);
}

class DetectedRect extends DetectedShape {
  final Rect rect;
  DetectedRect(this.rect);
}

class DetectedPolygon extends DetectedShape {
  final List<Offset> vertices;
  DetectedPolygon(this.vertices);
}

class ShapeRecognizer {
  static double _hypot(double x, double y) => math.sqrt(x * x + y * y);

  static const double minShapeSpanPx = 60.0;
  static const double strictLiftMinSpanPx = 95.0;
  static const double strictLiftMinClosedDimPx = 60.0;

  /// Strict shape recognition executed on pen-up ONLY when the user enabled
  /// the "Auto-shapes on lift" toolbar toggle (`evoruAutoShapeOnLift == true`).
  ///
  /// Returns `null` immediately without allocating or computing anything when
  /// [enabled] is `false`. Uses stricter size, closure, and deviation thresholds
  /// than Hold-to-Snap so regular handwriting (letters/numbers) is never altered.
  static DetectedShape? recognizeOnLift(
    List<Offset> rawPoints, {
    required bool enabled,
  }) {
    if (!enabled) return null;
    if (rawPoints.length < 6) return null;

    final bounds = _computeBounds(rawPoints);
    final diag = _hypot(bounds.width, bounds.height);
    if (diag < strictLiftMinSpanPx) return null;

    final pathLen = _pathLength(rawPoints);
    if (pathLen < strictLiftMinSpanPx) return null;

    final start = rawPoints.first;
    final end = rawPoints.last;
    final chord = (end - start).distance;

    // 1. Strict geometric straight line check (long, very low deviation)
    if (chord >= 100.0 && (chord / pathLen) >= 0.96) {
      final maxAllowedPerp = math.max(5.5, chord * 0.035);
      bool allClose = true;
      for (int i = 1; i < rawPoints.length - 1; i++) {
        if (distPointToSegment(rawPoints[i], start, end) > maxAllowedPerp) {
          allClose = false;
          break;
        }
      }
      if (allClose) {
        return DetectedLine(start, snapAngle(start, end));
      }
    }

    // Closed shapes only from here on (prevents open letters like C, U, S, 2, 3, 5)
    final isClosed = chord <= diag * 0.22;
    if (!isClosed) return null;
    if (bounds.width < strictLiftMinClosedDimPx ||
        bounds.height < strictLiftMinClosedDimPx) {
      return null;
    }

    // 2. Micro-AI classification with strict confidence
    final pred = ShapeAI.predict(rawPoints, minConfidence: 0.78);
    switch (pred.kind) {
      case ShapeKind.oval:
        return _tryFitOvalOrCircle(rawPoints, bounds);

      case ShapeKind.rect:
        final perim = 2.0 * (bounds.width + bounds.height);
        final ratio = pathLen / math.max(1.0, perim);
        if (ratio < 0.82 || ratio > 1.25) return null;
        if (!_fitsRectEdgesStrictly(rawPoints, bounds, diag)) return null;
        final w = bounds.width;
        final h = bounds.height;
        final aspect = w / math.max(1e-6, h);
        if (aspect >= 0.85 && aspect <= 1.18) {
          final side = (w + h) * 0.5;
          return DetectedRect(
            Rect.fromCenter(center: bounds.center, width: side, height: side),
          );
        }
        return DetectedRect(bounds);

      case ShapeKind.triangle:
        return _tryFitStrictTriangle(rawPoints, diag);

      case ShapeKind.line:
      case ShapeKind.arrow:
      case ShapeKind.none:
        // Geometric fallback for very crisp closed triangles/circles if AI was borderline
        final tri = _tryFitStrictTriangle(rawPoints, diag);
        if (tri != null) return tri;
        return _tryFitOvalOrCircle(rawPoints, bounds);
    }
  }

  static bool _fitsRectEdgesStrictly(
    List<Offset> pts,
    Rect bounds,
    double diag,
  ) {
    final maxAllowed = math.max(9.0, diag * 0.08);
    double sumDist = 0.0;
    for (final p in pts) {
      final dTop = distPointToSegment(p, bounds.topLeft, bounds.topRight);
      final dRight = distPointToSegment(p, bounds.topRight, bounds.bottomRight);
      final dBottom = distPointToSegment(
        p,
        bounds.bottomRight,
        bounds.bottomLeft,
      );
      final dLeft = distPointToSegment(p, bounds.bottomLeft, bounds.topLeft);
      final d = math.min(math.min(dTop, dRight), math.min(dBottom, dLeft));
      if (d > maxAllowed) return false;
      sumDist += d;
    }
    return (sumDist / pts.length) <= math.max(4.5, diag * 0.04);
  }

  static DetectedPolygon? _tryFitStrictTriangle(
    List<Offset> rawPoints,
    double diag,
  ) {
    final sampled = _resample(rawPoints, 64);
    final simplified = _rdp(sampled, math.max(6.0, diag * 0.06));
    final verts = _extractCleanClosedVertices(simplified, diag);
    if (verts.length < 3 || verts.length > 4) return null;
    final triVerts = verts.length == 3 ? verts : _reduceToThreeVertices(verts);
    if (triVerts.length != 3) return null;

    // Every edge must be substantial (non-degenerate triangle)
    final e0 = (triVerts[1] - triVerts[0]).distance;
    final e1 = (triVerts[2] - triVerts[1]).distance;
    final e2 = (triVerts[0] - triVerts[2]).distance;
    final minEdge = diag * 0.30;
    if (e0 < minEdge || e1 < minEdge || e2 < minEdge) return null;

    final maxAllowed = math.max(10.0, diag * 0.08);
    double sumDist = 0.0;
    for (final p in rawPoints) {
      final d0 = distPointToSegment(p, triVerts[0], triVerts[1]);
      final d1 = distPointToSegment(p, triVerts[1], triVerts[2]);
      final d2 = distPointToSegment(p, triVerts[2], triVerts[0]);
      final d = math.min(d0, math.min(d1, d2));
      if (d > maxAllowed) return null;
      sumDist += d;
    }
    if ((sumDist / rawPoints.length) > math.max(5.0, diag * 0.04)) return null;
    return DetectedPolygon(triVerts);
  }

  static DetectedShape? recognize(List<Offset> rawPoints) {
    if (rawPoints.length < 5) return null;

    final bounds = _computeBounds(rawPoints);
    final diag = _hypot(bounds.width, bounds.height);
    if (diag < minShapeSpanPx) return null;

    final pathLen = _pathLength(rawPoints);
    if (pathLen < minShapeSpanPx) return null;

    final start = rawPoints.first;
    final end = rawPoints.last;

    // Micro-IA MLP (14 -> 24 -> 16 -> 6)
    final pred = ShapeAI.predict(rawPoints, minConfidence: 0.68);
    switch (pred.kind) {
      case ShapeKind.line:
        final chord = (end - start).distance;
        if (chord < minShapeSpanPx || (chord / pathLen) < 0.92) return null;
        final maxAllowedPerp = math.max(8.0, chord * 0.06);
        for (int i = 1; i < rawPoints.length - 1; i++) {
          if (distPointToSegment(rawPoints[i], start, end) > maxAllowedPerp) {
            return null;
          }
        }
        return DetectedLine(start, snapAngle(start, end));

      case ShapeKind.arrow:
        Offset tip = end;
        double maxDist = -1.0;
        for (final p in rawPoints) {
          final d = (p - start).distance;
          if (d > maxDist) {
            maxDist = d;
            tip = p;
          }
        }
        return DetectedLine(start, snapAngle(start, tip));

      case ShapeKind.oval:
        final w = bounds.width;
        final h = bounds.height;
        final ratio = w / math.max(1e-6, h);
        if (ratio >= 0.84 && ratio <= 1.19) {
          final r = (w + h) * 0.25;
          return DetectedOval(Rect.fromCircle(center: bounds.center, radius: r));
        }
        return DetectedOval(bounds);

      case ShapeKind.rect:
        final w = bounds.width;
        final h = bounds.height;
        final ratio = w / math.max(1e-6, h);
        if (ratio >= 0.85 && ratio <= 1.18) {
          final side = (w + h) * 0.5;
          return DetectedRect(
            Rect.fromCenter(center: bounds.center, width: side, height: side),
          );
        }
        return DetectedRect(bounds);

      case ShapeKind.triangle:
        final sampled = _resample(rawPoints, 64);
        final simplified = _rdp(sampled, math.max(6.0, diag * 0.06));
        final verts = _extractCleanClosedVertices(simplified, diag);
        if (verts.length < 3) return null;
        if (verts.length == 3) return DetectedPolygon(verts);
        // Si quedaron >3 vértices, nos quedamos con los 3 de mayor curvatura / separación
        return DetectedPolygon(_reduceToThreeVertices(verts));

      case ShapeKind.none:
        return null;
    }
  }

  static List<Offset> _reduceToThreeVertices(List<Offset> verts) {
    final out = List<Offset>.from(verts);
    while (out.length > 3) {
      int removeIdx = 0;
      double minScore = double.infinity;
      for (int i = 0; i < out.length; i++) {
        final prev = out[(i - 1 + out.length) % out.length];
        final curr = out[i];
        final next = out[(i + 1) % out.length];
        // Área del triángulo formado por prev-curr-next: menor = más colineal
        final area = ((curr.dx - prev.dx) * (next.dy - prev.dy) -
                (curr.dy - prev.dy) * (next.dx - prev.dx))
            .abs();
        if (area < minScore) {
          minScore = area;
          removeIdx = i;
        }
      }
      out.removeAt(removeIdx);
    }
    return out;
  }

  /// Imán solo a horizontal/vertical (0° / 90°, sin 45°), tolerancia ~10°
  static Offset snapAngle(Offset p1, Offset p2, {double toleranceRad = 0.175}) {
    final dx = p2.dx - p1.dx;
    final dy = p2.dy - p1.dy;
    final len = _hypot(dx, dy);
    if (len < 10.0) return p2;

    final ang = math.atan2(dy, dx);
    const step = math.pi / 2.0;
    final nearest = (ang / step).round() * step;
    if ((ang - nearest).abs() <= toleranceRad) {
      return Offset(p1.dx + math.cos(nearest) * len, p1.dy + math.sin(nearest) * len);
    }
    return p2;
  }

  /// Detecta círculos y óvalos comparando el ajuste contra elipse vs. rectángulo.
  /// Al normalizar por rx y ry funciona igual para círculos redondos y estirados.
  static DetectedOval? _tryFitOvalOrCircle(List<Offset> pts, Rect bounds) {
    final rx = bounds.width * 0.5;
    final ry = bounds.height * 0.5;
    if (rx < 10.0 || ry < 10.0) return null;

    // Evita confundir una línea ida y vuelta muy finita con un óvalo
    final minAxis = math.min(rx, ry);
    final maxAxis = math.max(rx, ry);
    if (minAxis / maxAxis < 0.18) return null;

    final cx = bounds.center.dx;
    final cy = bounds.center.dy;

    // Verificamos que el trazo dé casi toda la vuelta (al menos 7 de 8 octantes)
    int octantMask = 0;
    double sumEllipseErr = 0.0;
    double sumRectErr = 0.0;

    for (final p in pts) {
      final nx = (p.dx - cx) / rx;
      final ny = (p.dy - cy) / ry;

      final ang = math.atan2(ny, nx);
      final oct = (((ang + math.pi) / (2 * math.pi)) * 8).floor().clamp(0, 7);
      octantMask |= (1 << oct);

      // Error contra elipse ideal (en la elipse, hypot(nx, ny) == 1.0)
      final d = _hypot(nx, ny);
      sumEllipseErr += (d - 1.0).abs();

      // Error contra rectángulo ideal (en los bordes, |nx| == 1 o |ny| == 1)
      final distEdgeX = (1.0 - nx.abs()).abs();
      final distEdgeY = (1.0 - ny.abs()).abs();
      sumRectErr += math.min(distEdgeX, distEdgeY);
    }

    int octantsHit = 0;
    for (int b = 0; b < 8; b++) {
      if ((octantMask & (1 << b)) != 0) octantsHit++;
    }
    if (octantsHit < 7) return null;

    final ellipseErr = sumEllipseErr / pts.length;
    final rectErr = sumRectErr / pts.length;

    // Si ajusta mucho mejor a elipse que a rectángulo y el error es bajo -> círculo u óvalo
    if (ellipseErr < 0.16 && ellipseErr < rectErr * 0.95) {
      final ratio = rx / ry;
      // Si es casi redondo, lo endereza a círculo exacto
      if (ratio >= 0.84 && ratio <= 1.19) {
        final r = (rx + ry) * 0.5;
        return DetectedOval(Rect.fromCircle(center: bounds.center, radius: r));
      }
      // Si está estirado, mantiene el óvalo exacto
      return DetectedOval(bounds);
    }

    return null;
  }

  static DetectedShape _refineQuadrilateral(List<Offset> v, Rect bounds) {
    int rightAngles = 0;
    for (int i = 0; i < 4; i++) {
      final prev = v[(i + 3) % 4];
      final curr = v[i];
      final next = v[(i + 1) % 4];
      final u1 = _normalize(curr - prev);
      final u2 = _normalize(next - curr);
      final dot = u1.dx * u2.dx + u1.dy * u2.dy;
      if (dot.abs() < 0.36) rightAngles++;
    }

    if (rightAngles >= 3) {
      final edge = v[1] - v[0];
      final ang = math.atan2(edge.dy, edge.dx).abs() % (math.pi / 2);
      final isAxisAligned = ang < 0.26 || (math.pi / 2 - ang) < 0.26;

      if (isAxisAligned) {
        final w = bounds.width;
        final h = bounds.height;
        final ratio = w / math.max(1.0, h);
        if (ratio > 0.85 && ratio < 1.18) {
          final side = (w + h) * 0.5;
          return DetectedRect(Rect.fromCenter(center: bounds.center, width: side, height: side));
        }
        return DetectedRect(bounds);
      }
    }
    return DetectedPolygon(v);
  }

  static List<Offset> _resample(List<Offset> pts, int targetCount) {
    final totalLen = _pathLength(pts);
    if (totalLen <= 0.0 || pts.length < 2) return List<Offset>.from(pts);

    final step = totalLen / (targetCount - 1);
    final out = <Offset>[pts.first];
    double acc = 0.0;
    Offset prev = pts.first;

    for (int i = 1; i < pts.length; i++) {
      Offset curr = pts[i];
      double segLen = (curr - prev).distance;
      while (acc + segLen >= step && out.length < targetCount) {
        final t = (step - acc) / segLen;
        final nx = prev.dx + t * (curr.dx - prev.dx);
        final ny = prev.dy + t * (curr.dy - prev.dy);
        final nextPt = Offset(nx, ny);
        out.add(nextPt);
        prev = nextPt;
        segLen = (curr - prev).distance;
        acc = 0.0;
      }
      acc += segLen;
      prev = curr;
    }

    while (out.length < targetCount) {
      out.add(pts.last);
    }
    return out;
  }

  static List<Offset> _extractCleanClosedVertices(List<Offset> pts, double diag) {
    if (pts.length <= 2) return pts;
    final verts = List<Offset>.from(pts);

    if ((verts.first - verts.last).distance < diag * 0.16) {
      verts[0] = Offset(
        (verts.first.dx + verts.last.dx) * 0.5,
        (verts.first.dy + verts.last.dy) * 0.5,
      );
      verts.removeLast();
    }

    bool changed = true;
    while (changed && verts.length > 3) {
      changed = false;
      for (int i = 0; i < verts.length; i++) {
        final nextIdx = (i + 1) % verts.length;
        if ((verts[i] - verts[nextIdx]).distance < diag * 0.10) {
          verts[i] = Offset(
            (verts[i].dx + verts[nextIdx].dx) * 0.5,
            (verts[i].dy + verts[nextIdx].dy) * 0.5,
          );
          verts.removeAt(nextIdx);
          changed = true;
          break;
        }
      }
    }

    changed = true;
    while (changed && verts.length > 3) {
      changed = false;
      for (int i = 0; i < verts.length; i++) {
        final prev = verts[(i - 1 + verts.length) % verts.length];
        final curr = verts[i];
        final next = verts[(i + 1) % verts.length];
        final u1 = _normalize(curr - prev);
        final u2 = _normalize(next - curr);
        if (u1.dx * u2.dx + u1.dy * u2.dy > 0.88) {
          verts.removeAt(i);
          changed = true;
          break;
        }
      }
    }

    return verts;
  }

  static List<Offset> _rdp(List<Offset> pts, double eps) {
    if (pts.length <= 2) return pts;
    double maxDist = 0;
    int index = 0;
    final end = pts.length - 1;

    for (int i = 1; i < end; i++) {
      final d = distPointToSegment(pts[i], pts[0], pts[end]);
      if (d > maxDist) {
        maxDist = d;
        index = i;
      }
    }

    if (maxDist > eps) {
      final left = _rdp(pts.sublist(0, index + 1), eps);
      final right = _rdp(pts.sublist(index), eps);
      return [...left.sublist(0, left.length - 1), ...right];
    }
    return [pts.first, pts.last];
  }

  static double distPointToSegment(Offset p, Offset a, Offset b) {
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    final len2 = dx * dx + dy * dy;
    if (len2 == 0) return (p - a).distance;
    final t = (((p.dx - a.dx) * dx + (p.dy - a.dy) * dy) / len2).clamp(0.0, 1.0);
    return (p - Offset(a.dx + t * dx, a.dy + t * dy)).distance;
  }

  static double _maxDistanceToSegment(List<Offset> pts, Offset a, Offset b) {
    double maxD = 0;
    for (final p in pts) {
      final d = distPointToSegment(p, a, b);
      if (d > maxD) maxD = d;
    }
    return maxD;
  }

  static double _pathLength(List<Offset> pts) {
    double len = 0;
    for (int i = 1; i < pts.length; i++) {
      len += (pts[i] - pts[i - 1]).distance;
    }
    return len;
  }

  static Rect _computeBounds(List<Offset> pts) {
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

  static Offset _normalize(Offset v) {
    final d = v.distance;
    return d == 0 ? Offset.zero : Offset(v.dx / d, v.dy / d);
  }
}
