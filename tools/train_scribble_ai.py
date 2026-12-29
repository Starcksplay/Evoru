#!/usr/bin/env python3
"""
Synthetic stroke dataset generator + pure-Python MLP trainer (16 -> 20 -> 12 -> 1)
for SaberCustom's MicroGestureAI scratch-to-erase detector.

No external dependencies required (uses Python 3 standard library only).
Outputs Dart const arrays for lib/components/canvas/micro_gesture_ai.dart
and verification test vectors for test/micro_gesture_ai_test.dart.
"""

import json
import math
import os
import random
import time
from operator import mul

N_RESAMPLE = 64
N_FEATURES = 16
H1 = 20
H2 = 12


# =============================================================================
# 1. EXACT FEATURE EXTRACTION (MUST MATCH DART 100%)
# =============================================================================

def resample_stroke(raw_pts, n_pts=N_RESAMPLE):
    n = len(raw_pts)
    if n == 0:
        return [(0.0, 0.0)] * n_pts
    if n == 1:
        return [raw_pts[0]] * n_pts

    cum = [0.0] * n
    for i in range(1, n):
        dx = raw_pts[i][0] - raw_pts[i - 1][0]
        dy = raw_pts[i][1] - raw_pts[i - 1][1]
        cum[i] = cum[i - 1] + math.hypot(dx, dy)

    total = cum[-1]
    if total < 1e-6:
        return [raw_pts[0]] * n_pts

    out = []
    j = 0
    inv_denom = 1.0 / (n_pts - 1)
    for k in range(n_pts):
        target = total * (k * inv_denom)
        while j < n - 2 and cum[j + 1] < target:
            j += 1
        seg = cum[j + 1] - cum[j]
        t = (target - cum[j]) / seg if seg > 1e-6 else 0.0
        x = raw_pts[j][0] + t * (raw_pts[j + 1][0] - raw_pts[j][0])
        y = raw_pts[j][1] + t * (raw_pts[j + 1][1] - raw_pts[j][1])
        out.append((x, y))
    return out


def _count_axis_reversals(vals, thresh):
    if len(vals) < 3:
        return 0
    direction = 0
    turns = 0
    extreme = vals[0]
    for i in range(1, len(vals)):
        v = vals[i]
        if direction == 0:
            if v - extreme >= thresh:
                direction = 1
                extreme = v
            elif extreme - v >= thresh:
                direction = -1
                extreme = v
        elif direction == 1:
            if v > extreme:
                extreme = v
            elif extreme - v >= thresh:
                turns += 1
                direction = -1
                extreme = v
        else:
            if v < extreme:
                extreme = v
            elif v - extreme >= thresh:
                turns += 1
                direction = 1
                extreme = v
    return turns


def _ccw(ax, ay, bx, by, cx, cy):
    return (cy - ay) * (bx - ax) > (by - ay) * (cx - ax)


def _segs_intersect(a, b, c, d):
    ax, ay = a
    bx, by = b
    cx, cy = c
    dx, dy = d
    return (_ccw(ax, ay, cx, cy, dx, dy) != _ccw(bx, by, cx, cy, dx, dy)) and (
        _ccw(ax, ay, bx, by, cx, cy) != _ccw(ax, ay, bx, by, dx, dy)
    )


def extract_features(raw_pts):
    pts = resample_stroke(raw_pts, N_RESAMPLE)
    n = N_RESAMPLE

    min_x = pts[0][0]
    max_x = pts[0][0]
    min_y = pts[0][1]
    max_y = pts[0][1]
    mx = 0.0
    my = 0.0
    path_len = 0.0

    for i in range(n):
        px, py = pts[i]
        if px < min_x:
            min_x = px
        if px > max_x:
            max_x = px
        if py < min_y:
            min_y = py
        if py > max_y:
            max_y = py
        mx += px
        my += py
        if i > 0:
            path_len += math.hypot(px - pts[i - 1][0], py - pts[i - 1][1])

    mx /= n
    my /= n
    w = max_x - min_x
    h = max_y - min_y
    diag = math.hypot(w, h)
    perim = 2.0 * (w + h)

    if diag < 1e-3 or path_len < 1e-3:
        return [0.0] * N_FEATURES

    # 1. Compactness
    f0 = min(12.0, path_len / diag)
    f1 = min(6.0, path_len / max(1e-6, perim))

    # 2 & 3. Sharp (>120 deg) and moderate (>90 deg) reversals + cross-product sign alternation
    stride = 2
    angles = [0.0] * n
    signs = [0] * n
    for i in range(stride, n - stride):
        v1x = pts[i][0] - pts[i - stride][0]
        v1y = pts[i][1] - pts[i - stride][1]
        v2x = pts[i + stride][0] - pts[i][0]
        v2y = pts[i + stride][1] - pts[i][1]
        l1 = math.hypot(v1x, v1y)
        l2 = math.hypot(v2x, v2y)
        if l1 > 1e-5 and l2 > 1e-5:
            cross = v1x * v2y - v1y * v2x
            dot = v1x * v2x + v1y * v2y
            ang = math.atan2(cross, dot)
            angles[i] = abs(ang)
            signs[i] = 1 if cross >= 0.0 else -1

    deg120 = 2.0 * math.pi / 3.0
    deg90 = 0.5 * math.pi

    sharp_rev = 0
    last_sharp = -10
    for i in range(stride, n - stride):
        a = angles[i]
        if a >= deg120 and a >= angles[i - 1] and a >= angles[i + 1]:
            if i - last_sharp >= 3:
                sharp_rev += 1
                last_sharp = i

    mod_signs = []
    last_mod = -10
    for i in range(stride, n - stride):
        a = angles[i]
        if a >= deg90 and a >= angles[i - 1] and a >= angles[i + 1]:
            if i - last_mod >= 3:
                mod_signs.append(signs[i])
                last_mod = i

    mod_rev = len(mod_signs)
    sign_flips = 0
    for i in range(1, mod_rev):
        if mod_signs[i] != mod_signs[i - 1]:
            sign_flips += 1

    f2 = min(16.0, float(sharp_rev))
    f3 = min(20.0, float(mod_rev))
    f4 = min(18.0, float(sign_flips))
    f5 = (sign_flips / (mod_rev - 1)) if mod_rev >= 2 else 0.0

    # 4. Net winding angle vs total absolute turning angle
    net_turn = 0.0
    abs_turn = 0.0
    for i in range(1, n - 1):
        v1x = pts[i][0] - pts[i - 1][0]
        v1y = pts[i][1] - pts[i - 1][1]
        v2x = pts[i + 1][0] - pts[i][0]
        v2y = pts[i + 1][1] - pts[i][1]
        l1 = math.hypot(v1x, v1y)
        l2 = math.hypot(v2x, v2y)
        if l1 > 1e-5 and l2 > 1e-5:
            ang = math.atan2(v1x * v2y - v1y * v2x, v1x * v2x + v1y * v2y)
            net_turn += ang
            abs_turn += abs(ang)

    two_pi = 2.0 * math.pi
    f6 = min(6.0, abs(net_turn) / two_pi)
    f7 = min(12.0, abs_turn / two_pi)
    f8 = abs(net_turn) / max(1e-6, abs_turn)

    # 5. Axis reversals in X and Y (max and min)
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    thresh_x = max(w * 0.18, diag * 0.05)
    thresh_y = max(h * 0.18, diag * 0.05)
    rev_x = _count_axis_reversals(xs, thresh_x) if w > diag * 0.06 else 0
    rev_y = _count_axis_reversals(ys, thresh_y) if h > diag * 0.06 else 0
    f9 = min(16.0, float(max(rev_x, rev_y)))
    f10 = min(16.0, float(min(rev_x, rev_y)))

    # 6. Normalized self-intersections
    self_cross = 0
    for i in range(n - 3):
        a = pts[i]
        b = pts[i + 1]
        for j in range(i + 2, n - 1):
            if _segs_intersect(a, b, pts[j], pts[j + 1]):
                self_cross += 1
                if self_cross >= 30:
                    break
        if self_cross >= 30:
            break
    f11 = self_cross / 10.0

    # 7. Start-to-end distance / path length
    direct = math.hypot(pts[-1][0] - pts[0][0], pts[-1][1] - pts[0][1])
    f12 = direct / path_len

    # 8. Aspect ratio
    f13 = min(w, h) / max(1e-6, max(w, h))

    # 9. PCA dispersion ratio sqrt(lambda2 / lambda1)
    cxx = 0.0
    cyy = 0.0
    cxy = 0.0
    for px, py in pts:
        dx = px - mx
        dy = py - my
        cxx += dx * dx
        cyy += dy * dy
        cxy += dx * dy
    tr = cxx + cyy
    disc = math.sqrt(max(0.0, (cxx - cyy) * (cxx - cyy) + 4.0 * cxy * cxy))
    lam1 = 0.5 * (tr + disc)
    lam2 = max(0.0, 0.5 * (tr - disc))
    f14 = math.sqrt(lam2 / max(1e-9, lam1))

    # 10. Repeated coverage on 5x5 grid
    grid = [0] * 25
    prev_cell = -1
    inv_w = 5.0 / max(1e-6, w)
    inv_h = 5.0 / max(1e-6, h)
    for px, py in pts:
        gx = int((px - min_x) * inv_w)
        gy = int((py - min_y) * inv_h)
        if gx < 0:
            gx = 0
        elif gx > 4:
            gx = 4
        if gy < 0:
            gy = 0
        elif gy > 4:
            gy = 4
        cell = gy * 5 + gx
        if cell != prev_cell:
            grid[cell] += 1
            prev_cell = cell
    revisited = sum(1 for c in grid if c >= 2)
    f15 = revisited / 25.0

    return [
        f0, f1, f2, f3, f4, f5, f6, f7,
        f8, f9, f10, f11, f12, f13, f14, f15,
    ]


# =============================================================================
# 2. SYNTHETIC STROKE GENERATORS (CLASS 0 HARD NEGATIVES + CLASS 1 SCRIBBLES)
# =============================================================================

def _apply_human_augmentation(pts, rng, allow_full_rot=False):
    if len(pts) < 2:
        return pts

    # Aspect & slant/shear
    sx = rng.uniform(0.65, 1.45)
    sy = rng.uniform(0.65, 1.45)
    shear = rng.uniform(-0.22, 0.22)
    scale = rng.uniform(18.0, 260.0)
    if allow_full_rot:
        rot = rng.uniform(0.0, 2.0 * math.pi)
    else:
        rot = math.radians(rng.uniform(-25.0, 25.0))
    cr = math.cos(rot)
    sr = math.sin(rot)

    # Low-frequency hand wobble + high-frequency jitter
    wobble_ax = rng.uniform(0.0, 0.06)
    wobble_ay = rng.uniform(0.0, 0.06)
    wobble_f = rng.uniform(1.0, 3.0)
    wobble_ph = rng.uniform(0.0, 6.28)
    jitter = rng.uniform(0.004, 0.028)

    tx = rng.uniform(-500.0, 500.0)
    ty = rng.uniform(-500.0, 500.0)

    n = len(pts)
    out = []
    for i, (x, y) in enumerate(pts):
        t = i / max(1, n - 1)
        x = x * sx + y * shear
        y = y * sy
        x += wobble_ax * math.sin(wobble_f * t * 6.28 + wobble_ph) + rng.gauss(0.0, jitter)
        y += wobble_ay * math.cos(wobble_f * t * 6.28 + wobble_ph) + rng.gauss(0.0, jitter)
        rx = (x * cr - y * sr) * scale + tx
        ry = (x * sr + y * cr) * scale + ty
        out.append((rx, ry))

    # Variable pen speed / sampling density
    if len(out) > 16 and rng.random() < 0.45:
        target_n = rng.randint(14, min(140, len(out) * 2))
        out = _variable_speed_resample(out, target_n, rng)
    return out


def _variable_speed_resample(pts, target_n, rng):
    n = len(pts)
    power = rng.uniform(0.7, 1.4)
    res = []
    for k in range(target_n):
        u = (k / max(1, target_n - 1)) ** power
        idx = u * (n - 1)
        i0 = int(idx)
        i1 = min(n - 1, i0 + 1)
        f = idx - i0
        res.append((
            pts[i0][0] + f * (pts[i1][0] - pts[i0][0]),
            pts[i0][1] + f * (pts[i1][1] - pts[i0][1]),
        ))
    return res


def _interp_polyline(ctrl, pts_per_seg=8):
    out = []
    for i in range(len(ctrl) - 1):
        x0, y0 = ctrl[i]
        x1, y1 = ctrl[i + 1]
        for s in range(pts_per_seg):
            t = s / pts_per_seg
            out.append((x0 + t * (x1 - x0), y0 + t * (y1 - y0)))
    out.append(ctrl[-1])
    return out


def _bezier_chain(ctrl, pts_per_seg=10):
    # Catmull-Rom / quadratic-like smooth interpolation through control points
    out = []
    n = len(ctrl)
    if n < 2:
        return list(ctrl)
    for i in range(n - 1):
        p0 = ctrl[max(0, i - 1)]
        p1 = ctrl[i]
        p2 = ctrl[i + 1]
        p3 = ctrl[min(n - 1, i + 2)]
        for s in range(pts_per_seg):
            t = s / pts_per_seg
            t2 = t * t
            t3 = t2 * t
            x = 0.5 * (
                (2 * p1[0])
                + (-p0[0] + p2[0]) * t
                + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2
                + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3
            )
            y = 0.5 * (
                (2 * p1[1])
                + (-p0[1] + p2[1]) * t
                + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2
                + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3
            )
            out.append((x, y))
    out.append(ctrl[-1])
    return out


# --- Class 0 generators ---

def gen_letter_o(rng):
    """o, O, 0 including double-pass loops and closing tails."""
    n = rng.randint(28, 60)
    start_ang = rng.uniform(0.0, 2.0 * math.pi)
    cw = 1.0 if rng.random() < 0.5 else -1.0
    # Sometimes 0.85..1.35 turns, sometimes double pass up to 2.15 turns
    turns = rng.uniform(1.4, 2.15) if rng.random() < 0.25 else rng.uniform(0.85, 1.35)
    rx = rng.uniform(0.42, 0.65)
    ry = rng.uniform(0.55, 0.95)
    pts = []
    for i in range(n):
        t = i / (n - 1)
        a = start_ang + cw * turns * 2.0 * math.pi * t
        r_var = 1.0 + 0.08 * math.sin(a * 2.0) * t
        pts.append((rx * r_var * math.cos(a), ry * r_var * math.sin(a)))
    # Optional cursive exit tail
    if rng.random() < 0.35:
        lx, ly = pts[-1]
        tail_dx = rng.uniform(0.25, 0.6)
        tail_dy = rng.uniform(-0.35, 0.35)
        for s in range(1, 7):
            u = s / 6.0
            pts.append((lx + tail_dx * u, ly + tail_dy * u))
    return _apply_human_augmentation(pts, rng)


def gen_letter_g_q_a_d_p(rng):
    """g, q, a, d, p — closed bowl + stem + optional descender loop."""
    variant = rng.choice(["g_loop", "g_hook", "a", "q", "d", "p"])
    pts = []
    n_bowl = rng.randint(22, 36)
    cw = -1.0 if rng.random() < 0.7 else 1.0
    start = rng.uniform(-0.6, 0.4)
    for i in range(n_bowl):
        t = i / (n_bowl - 1)
        a = start + cw * rng.uniform(0.92, 1.2) * 2.0 * math.pi * t
        pts.append((0.45 * math.cos(a), -0.35 + 0.42 * math.sin(a)))
    lx, ly = pts[-1]
    if variant == "g_loop":
        # Downward stem + bottom loop crossing back up
        stem_x = 0.45
        ctrl = [
            (lx, ly),
            (stem_x, -0.1),
            (stem_x, 0.75),
            (0.15, 1.05),
            (-0.25, 0.85),
            (-0.15, 0.45),
            (0.55, 0.15),
        ]
        pts.extend(_bezier_chain(ctrl, 6)[1:])
    elif variant == "g_hook":
        ctrl = [(lx, ly), (0.45, 0.0), (0.42, 0.85), (0.05, 1.05), (-0.35, 0.85)]
        pts.extend(_bezier_chain(ctrl, 6)[1:])
    elif variant == "a":
        ctrl = [(lx, ly), (0.48, -0.6), (0.48, 0.05), (0.72, 0.12)]
        pts.extend(_bezier_chain(ctrl, 5)[1:])
    elif variant == "q":
        ctrl = [(lx, ly), (0.45, 0.0), (0.45, 0.95), (0.78, 0.65)]
        pts.extend(_bezier_chain(ctrl, 5)[1:])
    elif variant == "d":
        ctrl = [(lx, ly), (0.45, -1.25), (0.45, 0.1), (0.68, 0.12)]
        pts.extend(_bezier_chain(ctrl, 5)[1:])
    else:  # p
        ctrl = [(-0.45, 0.95), (-0.45, -0.75), (0.35, -0.65), (0.45, -0.2), (-0.4, 0.05)]
        pts = _bezier_chain(ctrl, 8)
    return _apply_human_augmentation(pts, rng)


def gen_letter_e_B_S(rng):
    variant = rng.choice(["e", "B", "S"])
    if variant == "e":
        ctrl = [
            (-0.35, 0.0), (0.38, -0.08), (0.42, -0.45), (0.0, -0.6),
            (-0.45, -0.2), (-0.35, 0.35), (0.15, 0.52), (0.55, 0.32),
        ]
        pts = _bezier_chain(ctrl, 7)
    elif variant == "B":
        ctrl = [
            (-0.4, -0.9), (-0.4, 0.9), (-0.4, -0.9), (0.3, -0.85), (0.42, -0.45),
            (-0.25, -0.05), (0.48, 0.35), (0.35, 0.88), (-0.4, 0.9),
        ]
        pts = _bezier_chain(ctrl, 6)
    else:  # S
        ctrl = [
            (0.45, -0.75), (0.0, -0.95), (-0.45, -0.6), (-0.1, -0.1),
            (0.45, 0.35), (0.1, 0.92), (-0.48, 0.72),
        ]
        pts = _bezier_chain(ctrl, 7)
    return _apply_human_augmentation(pts, rng)


def gen_letter_8(rng):
    """Vertical figure-8 (and slightly tilted/double-closed 8)."""
    n = rng.randint(40, 68)
    phase = rng.uniform(0.0, 2.0 * math.pi)
    turns = rng.uniform(0.95, 1.25)
    pts = []
    for i in range(n):
        t = phase + turns * 2.0 * math.pi * (i / (n - 1))
        x = 0.52 * math.sin(2.0 * t)
        y = 0.95 * math.sin(t)
        pts.append((x, y))
    return _apply_human_augmentation(pts, rng)


def gen_infinity(rng):
    """Horizontal infinity symbol ∞ (lemniscate)."""
    n = rng.randint(40, 72)
    phase = rng.uniform(0.0, 2.0 * math.pi)
    turns = rng.uniform(0.92, 1.30)
    pts = []
    for i in range(n):
        t = phase + turns * 2.0 * math.pi * (i / (n - 1))
        x = 1.0 * math.sin(t)
        y = 0.48 * math.sin(2.0 * t)
        pts.append((x, y))
    return _apply_human_augmentation(pts, rng)


def gen_letter_m_w_n_u_z(rng):
    """m, w, M, W, n, u, z, Z, s."""
    variant = rng.choice(["m", "w", "M", "W", "n", "u", "z", "Z"])
    if variant == "m":
        ctrl = [
            (-0.9, 0.4), (-0.85, -0.45), (-0.55, -0.5), (-0.3, 0.35),
            (-0.25, -0.45), (0.15, -0.5), (0.35, 0.35), (0.4, -0.45),
            (0.8, -0.45), (0.95, 0.42),
        ]
        pts = _bezier_chain(ctrl, 6)
    elif variant == "w":
        ctrl = [
            (-0.95, -0.45), (-0.65, 0.5), (-0.25, 0.45), (0.0, -0.35),
            (0.25, 0.48), (0.65, 0.48), (0.95, -0.45),
        ]
        pts = _bezier_chain(ctrl, 7)
    elif variant == "M":
        ctrl = [(-0.85, 0.8), (-0.75, -0.8), (0.0, 0.25), (0.75, -0.8), (0.85, 0.8)]
        pts = _interp_polyline(ctrl, 12)
    elif variant == "W":
        ctrl = [(-0.9, -0.8), (-0.45, 0.8), (0.0, -0.2), (0.45, 0.8), (0.9, -0.8)]
        pts = _interp_polyline(ctrl, 12)
    elif variant == "n":
        ctrl = [(-0.55, 0.45), (-0.5, -0.45), (0.05, -0.52), (0.5, 0.42), (0.72, 0.35)]
        pts = _bezier_chain(ctrl, 8)
    elif variant == "u":
        ctrl = [(-0.55, -0.45), (-0.45, 0.45), (0.1, 0.5), (0.5, -0.42), (0.55, 0.45)]
        pts = _bezier_chain(ctrl, 8)
    else:  # z / Z
        ctrl = [(-0.65, -0.6), (0.65, -0.6), (-0.65, 0.6), (0.65, 0.6)]
        if variant == "z" and rng.random() < 0.4:
            pts = _bezier_chain(ctrl, 12)
        else:
            pts = _interp_polyline(ctrl, 14)
    return _apply_human_augmentation(pts, rng)


def gen_cursive_linked(rng):
    """Linked cursives: oo, gg, ele, mmm, www, short cursive word."""
    variant = rng.choice(["oo", "gg", "ele", "mmm", "www", "word"])
    pts = []
    if variant == "oo":
        # Two linked 'o's
        for k in range(2):
            cx = -0.65 + k * 1.25
            for i in range(24):
                a = -0.3 - 2.0 * math.pi * (i / 23.0)
                pts.append((cx + 0.42 * math.cos(a), 0.42 * math.sin(a)))
    elif variant == "gg":
        for k in range(2):
            cx = -0.7 + k * 1.35
            for i in range(18):
                a = -0.2 - 2.0 * math.pi * (i / 17.0)
                pts.append((cx + 0.38 * math.cos(a), -0.3 + 0.38 * math.sin(a)))
            ctrl = [
                (cx + 0.38, -0.3), (cx + 0.35, 0.75), (cx + 0.0, 0.95),
                (cx - 0.25, 0.65), (cx + 0.55, -0.1),
            ]
            pts.extend(_bezier_chain(ctrl, 5)[1:])
    elif variant == "ele":
        # e - l - e cursive loops moving left to right
        x = -1.2
        for h_loop in [0.5, 1.15, 0.5]:
            ctrl = [
                (x, 0.3), (x + 0.45, 0.0), (x + 0.35, -h_loop),
                (x + 0.1, -h_loop), (x + 0.12, 0.32), (x + 0.65, 0.28),
            ]
            pts.extend(_bezier_chain(ctrl, 5))
            x += 0.75
    elif variant == "mmm":
        # 5-7 connected humps moving monotonically left-to-right
        n_humps = rng.randint(4, 6)
        ctrl = []
        for k in range(n_humps):
            x0 = -1.4 + k * 0.55
            ctrl.extend([(x0, 0.35), (x0 + 0.15, -0.38), (x0 + 0.38, -0.35), (x0 + 0.52, 0.35)])
        pts = _bezier_chain(ctrl, 4)
    elif variant == "www":
        n_cups = rng.randint(4, 6)
        ctrl = []
        for k in range(n_cups):
            x0 = -1.4 + k * 0.55
            ctrl.extend([(x0, -0.38), (x0 + 0.22, 0.38), (x0 + 0.45, 0.32), (x0 + 0.55, -0.35)])
        pts = _bezier_chain(ctrl, 4)
    else:  # cursive word moving left-to-right with mixed loops & waves
        n_pts = rng.randint(48, 84)
        freq = rng.uniform(3.0, 6.0)
        for i in range(n_pts):
            t = i / (n_pts - 1)
            x = -1.5 + 3.0 * t + 0.14 * math.cos(freq * 2.0 * math.pi * t)
            y = 0.42 * math.sin(freq * 2.0 * math.pi * t)
            pts.append((x, y))
    return _apply_human_augmentation(pts, rng)


def gen_hebrew_letters(rng, force_letter=None):
    """Conflicting Hebrew letters: ס, ם, ט, ש, ע, פ, צ."""
    letter = force_letter or rng.choice(["ס", "ם", "ט", "ש", "ע", "פ", "צ"])
    if letter == "ס":  # Samekh: round/teardrop closed loop
        n = rng.randint(28, 52)
        cw = 1.0 if rng.random() < 0.5 else -1.0
        turns = rng.uniform(0.92, 1.35)
        pts = []
        for i in range(n):
            t = i / (n - 1)
            a = -0.5 * math.pi + cw * turns * 2.0 * math.pi * t
            # Slightly flatter top like Hebrew Samekh
            rx = 0.58
            ry = 0.55 if math.sin(a) < 0 else 0.72
            pts.append((rx * math.cos(a), ry * math.sin(a)))
    elif letter == "ם":  # Mem sofit: closed square/rounded-rect loop
        ctrl = [
            (-0.55, -0.6), (0.55, -0.6), (0.55, 0.6), (-0.55, 0.6), (-0.55, -0.58),
        ]
        if rng.random() < 0.5:
            pts = _bezier_chain(ctrl, 9)
        else:
            pts = _interp_polyline(ctrl, 10)
    elif letter == "ט":  # Tet: open-top curled loop
        ctrl = [
            (-0.45, -0.65), (-0.55, 0.45), (0.0, 0.72), (0.58, 0.38),
            (0.55, -0.45), (0.15, -0.62), (0.05, -0.15),
        ]
        pts = _bezier_chain(ctrl, 7)
    elif letter == "ש":  # Shin: 3-prong W/cursive shin
        if rng.random() < 0.5:
            # Cursive shin (like rounded E/3-lobe)
            ctrl = [
                (-0.65, -0.55), (-0.55, 0.6), (0.1, 0.65), (0.6, 0.35),
                (0.55, -0.55), (0.05, -0.2), (0.0, 0.45),
            ]
            pts = _bezier_chain(ctrl, 7)
        else:
            # Print-like single-stroke shin
            ctrl = [
                (-0.7, -0.6), (-0.55, 0.65), (0.65, 0.65), (0.7, -0.6),
                (0.05, 0.45), (0.0, -0.55),
            ]
            pts = _bezier_chain(ctrl, 7)
    elif letter == "ע":  # Ayin
        ctrl = [
            (-0.55, -0.6), (-0.35, 0.25), (0.45, -0.55), (0.35, 0.55), (-0.45, 0.75),
        ]
        pts = _bezier_chain(ctrl, 8)
    elif letter == "פ":  # Pe: inward spiral/curl
        n = rng.randint(32, 54)
        pts = []
        for i in range(n):
            t = i / (n - 1)
            a = -0.7 * math.pi + 1.55 * 2.0 * math.pi * t
            r = 0.75 * (1.0 - 0.52 * t)
            pts.append((r * math.cos(a), r * math.sin(a)))
    else:  # צ Tsadi
        ctrl = [
            (-0.55, -0.6), (0.25, 0.4), (0.65, -0.55), (0.25, 0.55), (-0.6, 0.65),
        ]
        pts = _bezier_chain(ctrl, 8)
    return _apply_human_augmentation(pts, rng)


def gen_math_and_shapes(rng):
    """α, β, θ, ∫, ∑, √, { }, sine waves, springs/spirals, circles, ovals, polygons."""
    kind = rng.choice([
        "alpha", "beta", "theta", "integral", "sigma", "sqrt",
        "brace", "sine", "spring", "spiral", "polygon", "arc",
    ])
    if kind == "alpha":
        ctrl = [
            (0.65, -0.45), (0.15, 0.35), (-0.45, 0.48), (-0.62, 0.0),
            (-0.35, -0.48), (0.2, -0.25), (0.65, 0.48),
        ]
        pts = _bezier_chain(ctrl, 7)
    elif kind == "beta":
        ctrl = [
            (-0.45, 0.95), (-0.35, -0.85), (0.35, -0.85), (0.4, -0.35),
            (-0.15, -0.05), (0.52, 0.25), (0.35, 0.75), (-0.3, 0.65),
        ]
        pts = _bezier_chain(ctrl, 7)
    elif kind == "theta":
        pts = []
        for i in range(28):
            a = 2.0 * math.pi * (i / 27.0)
            pts.append((0.45 * math.cos(a), 0.78 * math.sin(a)))
        pts.extend(_interp_polyline([(0.45, 0.0), (-0.45, 0.0)], 8)[1:])
    elif kind == "integral":
        ctrl = [(0.38, -0.95), (0.05, -0.85), (-0.05, 0.0), (-0.15, 0.85), (-0.45, 0.95)]
        pts = _bezier_chain(ctrl, 9)
    elif kind == "sigma":
        ctrl = [(0.6, -0.75), (-0.6, -0.75), (0.1, 0.0), (-0.6, 0.75), (0.6, 0.75)]
        pts = _interp_polyline(ctrl, 11)
    elif kind == "sqrt":
        ctrl = [(-0.85, 0.1), (-0.55, 0.75), (-0.1, -0.75), (0.9, -0.75)]
        pts = _interp_polyline(ctrl, 11)
    elif kind == "brace":
        sgn = 1.0 if rng.random() < 0.5 else -1.0
        ctrl = [
            (sgn * 0.3, -0.95), (sgn * 0.0, -0.75), (sgn * 0.05, -0.2),
            (sgn * -0.35, 0.0), (sgn * 0.05, 0.2), (sgn * 0.0, 0.75), (sgn * 0.3, 0.95),
        ]
        pts = _bezier_chain(ctrl, 7)
    elif kind == "sine":
        # Monotonic wave advancing in X (1.5 to 4 cycles)
        cycles = rng.uniform(1.5, 4.0)
        n = rng.randint(44, 72)
        amp = rng.uniform(0.25, 0.75)
        pts = []
        for i in range(n):
            t = i / (n - 1)
            pts.append((-1.4 + 2.8 * t, amp * math.sin(cycles * 2.0 * math.pi * t)))
    elif kind == "spring":
        # Coiled spring advancing monotonically in X (3-6 coils, same winding direction)
        coils = rng.uniform(2.5, 5.5)
        n = rng.randint(52, 88)
        r = rng.uniform(0.25, 0.45)
        cw = 1.0 if rng.random() < 0.5 else -1.0
        pts = []
        for i in range(n):
            t = i / (n - 1)
            a = cw * coils * 2.0 * math.pi * t
            pts.append((-1.4 + 2.8 * t + r * math.cos(a), r * math.sin(a)))
    elif kind == "spiral":
        # Archimedean spiral (2 to 4 turns, constant winding sign!)
        turns = rng.uniform(1.6, 3.8)
        n = rng.randint(48, 80)
        cw = 1.0 if rng.random() < 0.5 else -1.0
        pts = []
        for i in range(n):
            t = i / (n - 1)
            a = cw * turns * 2.0 * math.pi * t
            r = 0.12 + 0.85 * t
            pts.append((r * math.cos(a), r * math.sin(a)))
    elif kind == "polygon":
        sides = rng.choice([3, 4, 5, 6])
        ctrl = []
        for k in range(sides + 1):
            a = 2.0 * math.pi * k / sides
            ctrl.append((0.7 * math.cos(a), 0.7 * math.sin(a)))
        pts = _interp_polyline(ctrl, 10)
    else:  # arc / single curve
        n = rng.randint(20, 44)
        span = rng.uniform(0.4, 1.5) * math.pi
        pts = [(0.7 * math.cos(span * i / (n - 1)), 0.7 * math.sin(span * i / (n - 1))) for i in range(n)]
    return _apply_human_augmentation(pts, rng)


# --- Class 1 generators (Real scratch-out scribbles) ---

def gen_scribble_zigzag(rng):
    """Sharp or slightly rounded zig-zag scratch-out: 4 to 12 passes (horizontal/diagonal/vertical)."""
    passes = rng.randint(4, 12)
    orientation = rng.choice(["horiz", "diag", "vert"])
    # Back-and-forth along primary axis (say X), slight drift along secondary axis (Y)
    drift_total = rng.uniform(-0.45, 0.45)
    amp_x = rng.uniform(0.75, 1.25)
    pts = []
    # Build vertices of zig-zag
    verts = []
    y_cur = -drift_total * 0.5
    dy_step = drift_total / passes if abs(drift_total) > 0.05 else rng.uniform(-0.04, 0.04)
    for p in range(passes + 1):
        side = 1.0 if (p % 2 == 0) else -1.0
        x = side * amp_x * rng.uniform(0.72, 1.18)
        y = y_cur + rng.uniform(-0.18, 0.18)
        verts.append((x, y))
        y_cur += dy_step

    if rng.random() < 0.55:
        pts = _interp_polyline(verts, rng.randint(5, 9))
    else:
        pts = _bezier_chain(verts, rng.randint(5, 9))

    # Apply orientation
    if orientation == "horiz":
        rot = math.radians(rng.uniform(-22.0, 22.0))
    elif orientation == "vert":
        rot = math.radians(rng.uniform(68.0, 112.0))
    else:
        rot = math.radians(rng.choice([45.0, -45.0]) + rng.uniform(-20.0, 20.0))
    cr, sr = math.cos(rot), math.sin(rot)
    pts = [(x * cr - y * sr, x * sr + y * cr) for x, y in pts]
    return _apply_human_augmentation(pts, rng, allow_full_rot=False)


def gen_scribble_tight_wave(rng):
    """Aggressive back-and-forth zig-zag across a word (small drift along word, rapid oscillation)."""
    passes = rng.randint(5, 12)
    # Rapid vertical/slanted strokes moving across a word (tight aspect ratio, sharp reversals)
    n_per_pass = rng.randint(6, 10)
    pts = []
    word_len = rng.uniform(0.8, 2.0)
    amp_y = rng.uniform(0.35, 0.85)
    # Occasionally retrace back over the word (double pass!)
    retrace = rng.random() < 0.45
    total_passes = passes
    verts = []
    for p in range(total_passes + 1):
        u = p / total_passes
        if retrace:
            # go right then back left
            x = (-0.5 + 2.0 * u) * word_len if u <= 0.5 else (0.5 - 2.0 * (u - 0.5)) * word_len
        else:
            x = (-0.5 + u) * word_len
        x += rng.uniform(-0.08, 0.08)
        y = (amp_y if p % 2 == 0 else -amp_y) * rng.uniform(0.7, 1.2)
        verts.append((x, y))

    if rng.random() < 0.65:
        pts = _interp_polyline(verts, n_per_pass)
    else:
        pts = _bezier_chain(verts, n_per_pass)
    return _apply_human_augmentation(pts, rng, allow_full_rot=True)


def gen_scribble_messy_loops(rng):
    """Aggressive back-and-forth irregular loops / figure-8 scribbling over the same zone."""
    passes = rng.randint(4, 10)
    n = passes * rng.randint(8, 12)
    pts = []
    drift_x = rng.uniform(-0.35, 0.35)
    drift_y = rng.uniform(-0.35, 0.35)
    freq_y = rng.uniform(1.6, 2.4)  # creates alternating figure-8 / crossing loops
    phase_y = rng.uniform(0.0, 3.14)
    for i in range(n):
        t = i / (n - 1)
        ang = passes * math.pi * t
        ax = 1.0 + 0.25 * math.sin(3.7 * t)
        ay = 0.42 + 0.18 * math.cos(2.9 * t)
        x = ax * math.cos(ang) + drift_x * (t - 0.5)
        y = ay * math.sin(freq_y * ang + phase_y) + drift_y * (t - 0.5)
        pts.append((x, y))
    return _apply_human_augmentation(pts, rng, allow_full_rot=True)


def build_dataset(seed=42):
    rng = random.Random(seed)
    samples = []  # list of (features, label, tag)

    # Class 0 (~14,400 samples, heavy on hard negatives)
    neg_plan = [
        ("o", 2200, lambda: gen_letter_o(rng)),
        ("g_q_a_d_p", 2200, lambda: gen_letter_g_q_a_d_p(rng)),
        ("e_B_S", 1200, lambda: gen_letter_e_B_S(rng)),
        ("8", 1100, lambda: gen_letter_8(rng)),
        ("inf", 1000, lambda: gen_infinity(rng)),
        ("m_w", 1800, lambda: gen_letter_m_w_n_u_z(rng)),
        ("cursive", 1500, lambda: gen_cursive_linked(rng)),
        ("hebrew_samekh", 700, lambda: gen_hebrew_letters(rng, "ס")),
        ("hebrew_mem", 600, lambda: gen_hebrew_letters(rng, "ם")),
        ("hebrew_shin", 500, lambda: gen_hebrew_letters(rng, "ש")),
        ("hebrew_other", 700, lambda: gen_hebrew_letters(rng, rng.choice(["ט", "ע", "פ", "צ"]))),
        ("math_shapes", 1500, lambda: gen_math_and_shapes(rng)),
    ]

    for tag, count, fn in neg_plan:
        for _ in range(count):
            pts = fn()
            samples.append((extract_features(pts), 0, tag))

    # Class 1 (~6,600 samples)
    pos_plan = [
        ("zigzag", 2800, lambda: gen_scribble_zigzag(rng)),
        ("tight_wave", 2200, lambda: gen_scribble_tight_wave(rng)),
        ("messy_loops", 1600, lambda: gen_scribble_messy_loops(rng)),
    ]
    for tag, count, fn in pos_plan:
        for _ in range(count):
            pts = fn()
            samples.append((extract_features(pts), 1, tag))

    rng.shuffle(samples)
    return samples


# =============================================================================
# 3. PURE-PYTHON MLP (16 -> 20 ReLU -> 12 ReLU -> 1 Sigmoid) WITH ADAM
# =============================================================================

class PurePythonMLP:
    def __init__(self, seed=1337):
        rng = random.Random(seed)
        # He initialization for ReLU layers, Xavier for output
        s1 = math.sqrt(2.0 / N_FEATURES)
        s2 = math.sqrt(2.0 / H1)
        s3 = math.sqrt(1.0 / H2)

        self.w1 = [[rng.gauss(0.0, s1) for _ in range(N_FEATURES)] for _ in range(H1)]
        self.b1 = [0.0] * H1
        self.w2 = [[rng.gauss(0.0, s2) for _ in range(H1)] for _ in range(H2)]
        self.b2 = [0.0] * H2
        self.w3 = [rng.gauss(0.0, s3) for _ in range(H2)]
        self.b3 = 0.0

    def predict_one(self, x):
        h1 = [0.0] * H1
        for j in range(H1):
            s = self.b1[j] + sum(map(mul, self.w1[j], x))
            h1[j] = s if s > 0.0 else 0.0

        h2 = [0.0] * H2
        for j in range(H2):
            s = self.b2[j] + sum(map(mul, self.w2[j], h1))
            h2[j] = s if s > 0.0 else 0.0

        out = self.b3 + sum(map(mul, self.w3, h2))
        if out > 20.0:
            out = 20.0
        elif out < -20.0:
            out = -20.0
        return 1.0 / (1.0 + math.exp(-out))

    def train(self, x_train, y_train, epochs=45, batch_size=64, lr=0.004, fp_weight=5.0, l2=1e-4, seed=7):
        rng = random.Random(seed)
        n = len(x_train)
        indices = list(range(n))

        # Adam state
        mw1 = [[0.0] * N_FEATURES for _ in range(H1)]
        vw1 = [[0.0] * N_FEATURES for _ in range(H1)]
        mb1 = [0.0] * H1
        vb1 = [0.0] * H1

        mw2 = [[0.0] * H1 for _ in range(H2)]
        vw2 = [[0.0] * H1 for _ in range(H2)]
        mb2 = [0.0] * H2
        vb2 = [0.0] * H2

        mw3 = [0.0] * H2
        vw3 = [0.0] * H2
        mb3 = 0.0
        vb3 = 0.0

        beta1 = 0.9
        beta2 = 0.999
        eps = 1e-8
        step = 0

        w1 = self.w1
        b1 = self.b1
        w2 = self.w2
        b2 = self.b2
        w3 = self.w3

        for epoch in range(1, epochs + 1):
            rng.shuffle(indices)
            epoch_lr = lr * (0.5 * (1.0 + math.cos(math.pi * (epoch - 1) / epochs)))
            total_loss = 0.0

            for start in range(0, n, batch_size):
                batch_idx = indices[start:start + batch_size]
                bs = len(batch_idx)
                inv_bs = 1.0 / bs

                gw1 = [[0.0] * N_FEATURES for _ in range(H1)]
                gb1 = [0.0] * H1
                gw2 = [[0.0] * H1 for _ in range(H2)]
                gb2 = [0.0] * H2
                gw3 = [0.0] * H2
                gb3 = 0.0

                for idx in batch_idx:
                    x = x_train[idx]
                    y = y_train[idx]

                    # Forward
                    h1 = [0.0] * H1
                    for j in range(H1):
                        s = b1[j] + sum(map(mul, w1[j], x))
                        if s > 0.0:
                            h1[j] = s

                    h2 = [0.0] * H2
                    for j in range(H2):
                        s = b2[j] + sum(map(mul, w2[j], h1))
                        if s > 0.0:
                            h2[j] = s

                    z = self.b3 + sum(map(mul, w3, h2))
                    if z > 20.0:
                        z = 20.0
                    elif z < -20.0:
                        z = -20.0
                    p = 1.0 / (1.0 + math.exp(-z))

                    # Weighted BCE: penalize FP (y==0) 5x more than FN (y==1)
                    wt = fp_weight if y == 0 else 1.0
                    if y == 1:
                        total_loss -= wt * math.log(max(1e-12, p))
                    else:
                        total_loss -= wt * math.log(max(1e-12, 1.0 - p))

                    dz = wt * (p - y)
                    gb3 += dz

                    # Backprop layer 3 -> 2
                    dh1 = [0.0] * H1
                    for k in range(H2):
                        hk = h2[k]
                        if hk > 0.0:
                            gw3[k] += dz * hk
                            dh2k = dz * w3[k]
                            gb2[k] += dh2k
                            gw2k = gw2[k]
                            w2k = w2[k]
                            for j in range(H1):
                                if h1[j] > 0.0:
                                    gw2k[j] += dh2k * h1[j]
                                    dh1[j] += dh2k * w2k[j]

                    # Backprop layer 2 -> 1
                    for j in range(H1):
                        if h1[j] > 0.0:
                            dj = dh1[j]
                            gb1[j] += dj
                            gw1j = gw1[j]
                            for i in range(N_FEATURES):
                                gw1j[i] += dj * x[i]

                # Adam update
                step += 1
                bc1 = 1.0 - beta1 ** step
                bc2 = 1.0 - beta2 ** step
                lr_t = epoch_lr * math.sqrt(bc2) / bc1

                for j in range(H1):
                    g = gb1[j] * inv_bs
                    mb1[j] = beta1 * mb1[j] + (1.0 - beta1) * g
                    vb1[j] = beta2 * vb1[j] + (1.0 - beta2) * g * g
                    b1[j] -= lr_t * mb1[j] / (math.sqrt(vb1[j]) + eps)

                    w1j = w1[j]
                    gw1j = gw1[j]
                    mw1j = mw1[j]
                    vw1j = vw1[j]
                    for i in range(N_FEATURES):
                        g = gw1j[i] * inv_bs + l2 * w1j[i]
                        mw1j[i] = beta1 * mw1j[i] + (1.0 - beta1) * g
                        vw1j[i] = beta2 * vw1j[i] + (1.0 - beta2) * g * g
                        w1j[i] -= lr_t * mw1j[i] / (math.sqrt(vw1j[i]) + eps)

                for k in range(H2):
                    g = gb2[k] * inv_bs
                    mb2[k] = beta1 * mb2[k] + (1.0 - beta1) * g
                    vb2[k] = beta2 * vb2[k] + (1.0 - beta2) * g * g
                    b2[k] -= lr_t * mb2[k] / (math.sqrt(vb2[k]) + eps)

                    w2k = w2[k]
                    gw2k = gw2[k]
                    mw2k = mw2[k]
                    vw2k = vw2[k]
                    for j in range(H1):
                        g = gw2k[j] * inv_bs + l2 * w2k[j]
                        mw2k[j] = beta1 * mw2k[j] + (1.0 - beta1) * g
                        vw2k[j] = beta2 * vw2k[j] + (1.0 - beta2) * g * g
                        w2k[j] -= lr_t * mw2k[j] / (math.sqrt(vw2k[j]) + eps)

                g = gb3 * inv_bs
                mb3 = beta1 * mb3 + (1.0 - beta1) * g
                vb3 = beta2 * vb3 + (1.0 - beta2) * g * g
                self.b3 -= lr_t * mb3 / (math.sqrt(vb3) + eps)

                for k in range(H2):
                    g = gw3[k] * inv_bs + l2 * w3[k]
                    mw3[k] = beta1 * mw3[k] + (1.0 - beta1) * g
                    vw3[k] = beta2 * vw3[k] + (1.0 - beta2) * g * g
                    w3[k] -= lr_t * mw3[k] / (math.sqrt(vw3[k]) + eps)

            if epoch in (1, 10, 20, 30, 40, epochs):
                print(f"  Epoch {epoch:2d}/{epochs} | weighted_loss={total_loss / n:.4f}")


def format_dart_list(name, values, per_line=8):
    lines = [f"  static const List<double> {name} = <double>["]
    for i in range(0, len(values), per_line):
        chunk = ", ".join(f"{v:.6f}" for v in values[i:i + per_line])
        lines.append(f"    {chunk},")
    lines.append("  ];")
    return "\n".join(lines)


def main():
    t0 = time.time()
    print("[1/4] Generating synthetic dataset (21,000 strokes)...")
    samples = build_dataset(seed=42)
    n_total = len(samples)
    n_neg = sum(1 for _, y, _ in samples if y == 0)
    n_pos = n_total - n_neg
    print(f"      Total={n_total} (Class 0={n_neg}, Class 1={n_pos}) in {time.time() - t0:.1f}s")

    # Train/Val split (80/20)
    split = int(n_total * 0.8)
    train_s = samples[:split]
    val_s = samples[split:]

    # Compute mean & std on training set
    mean = [0.0] * N_FEATURES
    for f, _, _ in train_s:
        for i in range(N_FEATURES):
            mean[i] += f[i]
    mean = [m / len(train_s) for m in mean]

    std = [0.0] * N_FEATURES
    for f, _, _ in train_s:
        for i in range(N_FEATURES):
            d = f[i] - mean[i]
            std[i] += d * d
    std = [max(1e-6, math.sqrt(s / len(train_s))) for s in std]

    def norm(f):
        return [(f[i] - mean[i]) / std[i] for i in range(N_FEATURES)]

    x_train = [norm(f) for f, _, _ in train_s]
    y_train = [y for _, y, _ in train_s]
    x_val = [norm(f) for f, _, _ in val_s]
    y_val = [y for _, y, _ in val_s]
    tags_val = [tag for _, _, tag in val_s]

    print("[2/4] Training MLP (16 -> 20 ReLU -> 12 ReLU -> 1 Sigmoid, FP weight=5.0)...")
    t1 = time.time()
    mlp = PurePythonMLP(seed=1337)
    mlp.train(x_train, y_train, epochs=40, batch_size=64, lr=0.005, fp_weight=5.0, l2=1e-4)
    print(f"      Training finished in {time.time() - t1:.1f}s")

    print("[3/4] Searching strict threshold on validation set...")
    val_probs = [mlp.predict_one(x) for x in x_val]
    best_th = 0.85
    best_rec = -1.0
    for th_i in range(50, 99):
        th = th_i / 100.0
        fp = sum(1 for p, y in zip(val_probs, y_val) if y == 0 and p >= th)
        tn = sum(1 for p, y in zip(val_probs, y_val) if y == 0 and p < th)
        tp = sum(1 for p, y in zip(val_probs, y_val) if y == 1 and p >= th)
        fn = sum(1 for p, y in zip(val_probs, y_val) if y == 1 and p < th)
        fpr = fp / max(1, fp + tn)
        rec = tp / max(1, tp + fn)
        if fpr < 0.003 and th >= 0.85 and rec > best_rec:
            best_rec = rec
            best_th = th
    # Fallback if 0.85 didn't satisfy <0.003
    if best_rec < 0:
        for th_i in range(85, 99):
            th = th_i / 100.0
            fp = sum(1 for p, y in zip(val_probs, y_val) if y == 0 and p >= th)
            tn = sum(1 for p, y in zip(val_probs, y_val) if y == 0 and p < th)
            tp = sum(1 for p, y in zip(val_probs, y_val) if y == 1 and p >= th)
            fn = sum(1 for p, y in zip(val_probs, y_val) if y == 1 and p < th)
            fpr = fp / max(1, fp + tn)
            rec = tp / max(1, tp + fn)
            if fpr < 0.003:
                best_th = th
                best_rec = rec
                break

    fp = sum(1 for p, y in zip(val_probs, y_val) if y == 0 and p >= best_th)
    tn = sum(1 for p, y in zip(val_probs, y_val) if y == 0 and p < best_th)
    tp = sum(1 for p, y in zip(val_probs, y_val) if y == 1 and p >= best_th)
    fn = sum(1 for p, y in zip(val_probs, y_val) if y == 1 and p < best_th)
    print(f"      Chosen threshold = {best_th:.2f}")
    print(f"      Validation FPR   = {fp}/{fp+tn} ({100.0*fp/(fp+tn):.3f}%)")
    print(f"      Validation Recall= {tp}/{tp+fn} ({100.0*tp/(tp+fn):.2f}%)")

    # Per-category validation breakdown
    print("\n      Validation breakdown by category:")
    by_tag = {}
    for p, y, tag in zip(val_probs, y_val, tags_val):
        by_tag.setdefault(tag, []).append((p, y))
    for tag in sorted(by_tag.keys()):
        items = by_tag[tag]
        y0 = items[0][1]
        if y0 == 0:
            bad = sum(1 for p, _ in items if p >= best_th)
            print(f"        [NEG] {tag:14s}: FP = {bad:3d}/{len(items):4d} ({100.0*bad/len(items):.3f}%)")
        else:
            good = sum(1 for p, _ in items if p >= best_th)
            print(f"        [POS] {tag:14s}: TP = {good:3d}/{len(items):4d} ({100.0*good/len(items):.2f}%)")

    # [4/4] Explicit stress-test battery on fresh unseen strokes
    print("\n[4/4] Explicit stress-test battery (unseen seed=9999, 500 per category):")
    rng_t = random.Random(9999)
    battery = [
        ("o / O / 0", lambda: gen_letter_o(rng_t)),
        ("g / q / a / d / p", lambda: gen_letter_g_q_a_d_p(rng_t)),
        ("8", lambda: gen_letter_8(rng_t)),
        ("m / w / M / W", lambda: gen_letter_m_w_n_u_z(rng_t)),
        ("ס (samekh)", lambda: gen_hebrew_letters(rng_t, "ס")),
        ("ם (mem sofit)", lambda: gen_hebrew_letters(rng_t, "ם")),
        ("ש (shin)", lambda: gen_hebrew_letters(rng_t, "ש")),
        ("∞ (infinity)", lambda: gen_infinity(rng_t)),
    ]
    round_fp = 0
    for name, fn in battery:
        n_test = 500
        bad = 0
        for _ in range(n_test):
            p = mlp.predict_one(norm(extract_features(fn())))
            if p >= best_th:
                bad += 1
        print(f"      {name:18s}: FP = {bad:2d}/{n_test} ({100.0*bad/n_test:.2f}%)")
        if name in ("o / O / 0", "g / q / a / d / p", "ס (samekh)", "ם (mem sofit)"):
            round_fp += bad

    # Export model JSON + Dart weights snippet
    w1_flat = [v for row in mlp.w1 for v in row]
    w2_flat = [v for row in mlp.w2 for v in row]
    out_dir = os.path.dirname(os.path.abspath(__file__))
    export_path = os.path.join(out_dir, "scribble_ai_weights.dart.txt")
    dart_snippet = "\n\n".join([
        f"  static const double threshold = {best_th:.2f};",
        format_dart_list("_mean", mean),
        format_dart_list("_std", std),
        format_dart_list("_w1", w1_flat),
        format_dart_list("_b1", mlp.b1),
        format_dart_list("_w2", w2_flat),
        format_dart_list("_b2", mlp.b2),
        format_dart_list("_w3", mlp.w3),
        f"  static const double _b3 = {mlp.b3:.6f};",
    ])
    with open(export_path, "w", encoding="utf-8") as fh:
        fh.write(dart_snippet + "\n")

    # Save 3 deterministic parity check vectors (o, g, zigzag) for Dart unit test
    rng_v = random.Random(2026)
    parity = {}
    for label_name, pts in [
        ("o", gen_letter_o(rng_v)),
        ("g", gen_letter_g_q_a_d_p(rng_v)),
        ("zigzag", gen_scribble_zigzag(rng_v)),
    ]:
        feats = extract_features(pts)
        prob = mlp.predict_one(norm(feats))
        parity[label_name] = {
            "points": [[round(x, 3), round(y, 3)] for x, y in pts],
            "features": [round(v, 6) for v in feats],
            "prob": round(prob, 6),
        }
    parity_path = os.path.join(out_dir, "scribble_ai_parity.json")
    with open(parity_path, "w", encoding="utf-8") as fh:
        json.dump(parity, fh, indent=2)

    print(f"\nExported Dart weights to: {export_path}")
    print(f"Exported parity vectors to: {parity_path}")
    print(f"Total round-letter FPs (o, g, ס, ם across 2000 tests): {round_fp}/2000 ({100.0*round_fp/2000:.3f}%)")


if __name__ == "__main__":
    main()
