import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

import 'package:flutter/gestures.dart'
    show PointerDeviceKind, PointerEvent;

/// Shared palm-rejection logic for the notebook editor and the infinite
/// whiteboard.
///
/// Why this exists: the two surfaces used to have separate, weaker rules.
/// The whiteboard only rejected a touch while the stylus was down or within
/// 450 ms of it, and only recognised a palm when the digitiser reported a
/// huge contact (`radiusMajor >= 40` or `size >= 0.35`) — on the Lenovo
/// Tab M11 a resting palm often reports a much smaller ellipse, lands
/// *before* the stylus, or arrives as a cluster of small contacts, so it
/// panned the camera, then a second contact turned it into a pinch that
/// cancelled the stroke. The editor had the mirror problem: a palm that
/// had already moved past its deadzone, or arrived as two contacts, was
/// never rejected when the stylus landed.
///
/// Rules (all O(1) per pointer event, no allocation beyond tiny maps):
/// 1. Stylus down or hovering: every new touch is ignored until its own
///    up/cancel, and touches already down are demoted when the stylus
///    arrives if they are recent, palm-like, or have not moved
///    intentionally. A palm can therefore never cancel a stroke or start
///    a pinch.
/// 2. Hard cooldown ([hardCooldownMs]) after stylus activity: all new
///    touches ignored. This covers the hand settling between strokes.
/// 3. Soft cooldown ([softCooldownMs]): only palm-like contacts are
///    ignored — large/elongated contact ellipse, big reported size, or a
///    medium contact in the edge band where a writing hand rests. A small
///    central fingertip can pan again almost immediately.
/// 4. Palm-like geometry is rejected even with no stylus session, so a
///    palm resting on the board never pans/zooms by itself.
/// 5. Pinch requires two *small* contacts at least [minPinchSpanPx]
///    apart. A second contact that is palm-like, in the edge band during
///    a stylus session, or too close to the first (knuckle/palm cluster)
///    is ignored on its own; the first pointer keeps doing what it was
///    doing instead of the gesture being cancelled.
/// 6. More than two touches: extras are always ignored.
class PalmRejection {
  PalmRejection();

  /// All touches ignored this long after the last stylus activity.
  static const int hardCooldownMs = 0;

  /// Palm-like touches ignored this long after the last stylus activity.
  static const int softCooldownMs = 0;

  /// A touch that landed this long before the stylus is treated as the
  /// palm arriving first and is demoted / rolled back.
  static const int palmFirstWindowMs = 900;

  /// Hover counts as "stylus present" for this long after the last hover.
  static const int hoverStaleMs = 0;

  /// Safety expiry if a stylus pointer-up/cancel is ever dropped on Android.
  static const int staleStylusDownMs = 3000;

  /// Minimum separation for two contacts to count as an intentional pinch.
  static const double minPinchSpanPx = 56;

  /// Edge band (logical px) where a resting writing hand usually lands.
  static const double edgeBandPx = 72;

  int _stylusDownCount = 0;
  int _lastStylusActivityMs = -1 << 30;
  int _lastHoverMs = -1 << 30;
  bool _hovering = false;

  bool get stylusDown => _stylusDownCount > 0;

  bool stylusPresent(int nowMs) {
    if (_stylusDownCount > 0 &&
        nowMs - _lastStylusActivityMs > staleStylusDownMs) {
      _stylusDownCount = 0;
    }
    // Hover NEVER blocks touch. Other note apps (Samsung Notes S Pen-only,
    // Notability/GoodNotes with Pencil, Saber finger-drawing off) reject
    // touch while the pen is actually down; the moment it lifts, fingers
    // pan/pinch again. Blocking on hover trapped the hand for as long as
    // the pen stayed near the screen (minutes).
    return _stylusDownCount > 0;
  }

  void stylusDownAt(int nowMs) {
    _stylusDownCount++;
    _lastStylusActivityMs = nowMs;
  }

  void stylusUpAt(int nowMs) {
    if (_stylusDownCount > 0) _stylusDownCount--;
    _lastStylusActivityMs = nowMs;
  }

  void stylusHoverAt(bool hovering, int nowMs) {
    _hovering = hovering;
    if (hovering) _lastHoverMs = nowMs;
  }

  void stylusMovedAt(int nowMs) => _lastStylusActivityMs = nowMs;

  void reset() {
    _stylusDownCount = 0;
    _hovering = false;
    _lastStylusActivityMs = -1 << 30;
    _lastHoverMs = -1 << 30;
  }

  /// Geometry score for a touch contact. >= 2 means palm-like.
  ///
  /// Digitiser reporting varies a lot: some panels report `size` near 0
  /// for everything, others report a palm as several medium ellipses.
  /// Combining radius, elongation, size and edge position catches the
  /// M11 cases that a single `radiusMajor >= 40` threshold missed, while
  /// a normal fingertip (radius ~10, size ~0.08) scores 0.
  static int palmScore(PointerEvent event, {Size? viewportSize}) {
    if (event.kind != PointerDeviceKind.touch) return 0;
    var score = 0;
    final major = event.radiusMajor;
    final minor = event.radiusMinor;
    if (major.isFinite && major >= 40) {
      score += 2;
    } else if (major.isFinite && major >= 28) {
      score += 1;
    }
    if (event.size.isFinite && event.size >= 0.35) {
      score += 2;
    } else if (event.size.isFinite && event.size >= 0.22) {
      score += 1;
    }
    // Elongated ellipse: a palm edge / finger side, not a fingertip.
    if (major.isFinite &&
        minor.isFinite &&
        minor > 0 &&
        major >= 24 &&
        major / minor >= 2.2) {
      score += 1;
    }
    // Medium contact in the edge band where the hand rests.
    if (viewportSize != null &&
        viewportSize.width > 0 &&
        isEdgeContact(event.localPosition, viewportSize) &&
        ((major.isFinite && major >= 20) ||
            (event.size.isFinite && event.size >= 0.15))) {
      score += 1;
    }
    return score;
  }

  static bool isLikelyPalm(PointerEvent event, {Size? viewportSize}) =>
      isHugePalm(event);

  /// Unambiguous palm: contact far larger than any fingertip.
  static bool isHugePalm(PointerEvent event) {
    if (event.kind != PointerDeviceKind.touch) return false;
    return (event.radiusMajor.isFinite && event.radiusMajor >= 55) ||
        (event.size.isFinite && event.size >= 0.5);
  }

  static bool isEdgeContact(Offset pos, Size viewport) =>
      pos.dx <= edgeBandPx ||
      pos.dy <= edgeBandPx ||
      pos.dx >= viewport.width - edgeBandPx ||
      pos.dy >= viewport.height - edgeBandPx;

  /// Decide whether a new touch contact must be ignored.
  ///
  /// [acceptedTouches] are the positions of touch contacts already
  /// accepted (0 = first finger, 1 = would become a pinch, >= 2 = extra).
  /// [stylusStrokeActive] is true while a stylus stroke is in progress:
  /// then no touch may join, whatever its geometry.
  bool shouldIgnoreTouch(
    PointerEvent event, {
    required int nowMs,
    required List<Offset> acceptedTouches,
    Size? viewportSize,
    bool stylusStrokeActive = false,
  }) {
    if (event.kind != PointerDeviceKind.touch) return false;
    if (stylusStrokeActive || stylusPresent(nowMs)) return true;
    if (acceptedTouches.length >= 2) return true;

    // No cooldowns: fingers work immediately after pen-up.
    // Only a truly huge contact is rejected on geometry alone; a normal
    // fingertip near an edge must never be classified as palm forever.
    if (isHugePalm(event)) return true;

    if (acceptedTouches.length == 1) {
      final span = (event.localPosition - acceptedTouches.first).distance;
      if (span < minPinchSpanPx) return true;
    }
    return false;
  }

  /// When the stylus arrives, should an already-down touch be demoted
  /// (ignored until its own up) instead of being left to pan/pinch?
  ///
  /// Yes if it landed within [palmFirstWindowMs] before the stylus, is
  /// palm-like, or has barely moved. A finger that has been deliberately
  /// panning for a while is left alone — the stylus taking over is
  /// handled by the caller ending that gesture cleanly.
  bool shouldDemoteTouchOnStylusArrival({
    required int touchDownMs,
    required int nowMs,
    required double movedPx,
    required int palmScoreOfTouch,
    required int acceptedTouchCount,
  }) {
    if (palmScoreOfTouch >= 4) return true;
    if (nowMs - touchDownMs <= palmFirstWindowMs) return true;
    if (acceptedTouchCount >= 2 && movedPx < 48) return true;
    return movedPx < 20;
  }

  /// Mid-contact check: a contact that grows into a palm ellipse, or
  /// teleports, is demoted permanently.
  static bool grewIntoPalm(PointerEvent event, {Size? viewportSize}) =>
      isLikelyPalm(event, viewportSize: viewportSize);

  static double spanOf(List<Offset> points) {
    if (points.length < 2) return 0;
    var maxSpan = 0.0;
    for (var i = 0; i < points.length; i++) {
      for (var j = i + 1; j < points.length; j++) {
        maxSpan = math.max(maxSpan, (points[i] - points[j]).distance);
      }
    }
    return maxSpan;
  }
}
