import 'dart:math';

import 'package:defer_pointer/defer_pointer.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/canvas_image_dialog.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/components/theming/adaptive_alert_dialog.dart';
import 'package:saber/data/extensions/change_notifier_extensions.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/i18n/evoru_extra_strings.dart';
import 'package:saber/i18n/strings.g.dart';

class CanvasImage extends StatefulHookWidget {
  new({
    required this.filePath,
    required this.image,
    this.overrideBoxFit,
    required this.pageSize,
    required this.setAsBackground,
    this.isBackground = false,
    this.readOnly = false,
    this.allowAlwaysShowLockBadge = false,
    this.selected = false,
    this.manageLifecycle = true,
  }) : super(key: Key('CanvasImage$filePath/${image.id}'));

  /// The path to the note that this image is in.
  final String filePath;
  final EditorImage image;
  final BoxFit? overrideBoxFit;
  final Size pageSize;
  final void Function(EditorImage image)? setAsBackground;
  final bool isBackground;
  final bool readOnly;

  /// When true (writable note) and [stows.alwaysShowImageLock] is enabled,
  /// locked images keep their small unlock badge visible even when [readOnly]
  /// is true (e.g. Pen/Eraser tool active).
  final bool allowAlwaysShowLockBadge;
  final bool selected;

  /// Whether this widget owns calling [EditorImage.loadIn]/[EditorImage.loadOut].
  /// Preview cards pass `false` so closing a preview never evicts the live
  /// page's background image from [ImageCache].
  final bool manageLifecycle;

  /// When notified, all [CanvasImages] will have their [active] property set to false.
  static var activeListener = ChangeNotifier();

  /// Tracks the currently active (selected for move/resize) image, if any.
  static EditorImage? activeImage;

  /// True while the user is actively dragging or resizing any [CanvasImage].
  /// [CanvasGestureDetector] listens to this so page panning/scrolling is
  /// suppressed while moving or resizing a photo.
  static final isInteractingNotifier = ValueNotifier<bool>(false);

  static void setInteracting(bool interacting) {
    if (isInteractingNotifier.value != interacting) {
      isInteractingNotifier.value = interacting;
    }
  }

  /// Requests that the [CanvasImage] displaying the given [EditorImage] become active.
  static final activateImageNotifier = ValueNotifier<EditorImage?>(null);

  static void activateImage(EditorImage image) {
    if (image.locked) return;
    activeImage = image;
    if (identical(activateImageNotifier.value, image)) {
      activateImageNotifier.value = null;
    }
    activateImageNotifier.value = image;
  }

  /// Returns the page-coordinate rect of the unlock badge shown on a locked
  /// image when the Select tool is active (clamped inside [pageSize] so it is
  /// always visible and tappable even for oversized images).
  static Rect lockBadgeRect(EditorImage image, Size pageSize) {
    const double badgeSize = 36;
    const double margin = 8;
    final rawLeft = image.dstRect.right - badgeSize - margin;
    final rawTop = image.dstRect.top + margin;
    final maxLeft = max(margin, pageSize.width - badgeSize - margin);
    final maxTop = max(margin, pageSize.height - badgeSize - margin);
    final left = rawLeft.clamp(margin, maxLeft).toDouble();
    final top = rawTop.clamp(margin, maxTop).toDouble();
    return Rect.fromLTWH(left, top, badgeSize, badgeSize);
  }

  /// Returns whether [localPos] (in page coordinates) hits the unlock badge of
  /// a locked [image].
  static bool hitTestLockBadge(
    EditorImage image,
    Offset localPos,
    Size pageSize,
  ) {
    if (!image.locked) return false;
    return lockBadgeRect(image, pageSize).inflate(10).contains(localPos);
  }

  /// Returns whether [localPos] (in page coordinates) falls inside [image]'s
  /// interactive bounds (including rotation and [minInteractiveSize]), or
  /// within an active resize handle when [includeHandles] is true.
  /// Locked images return `false` unless [includeLocked] is true.
  static bool hitTestImage(
    EditorImage image,
    Offset localPos, {
    bool includeHandles = false,
    bool includeLocked = false,
  }) {
    if (image.locked && !includeLocked) return false;
    final w = max(image.dstRect.width, minInteractiveSize);
    final h = max(image.dstRect.height, minInteractiveSize);
    final rect = Rect.fromLTWH(image.dstRect.left, image.dstRect.top, w, h);
    var p = localPos;
    if (image.rotation != 0) {
      final c = rect.center;
      final cosA = cos(-image.rotation);
      final sinA = sin(-image.rotation);
      final d = localPos - c;
      p = Offset(c.dx + d.dx * cosA - d.dy * sinA, c.dy + d.dx * sinA + d.dy * cosA);
    }
    if (rect.contains(p)) return true;
    if (includeHandles) {
      return rect.inflate(24).contains(p);
    }
    return false;
  }

  /// Computes a bounded destination rect during an interactive resize drag.
  ///
  /// - Caps interactive upscaling to [pageSize] (preventing photos from
  ///   expanding indefinitely past the page bounds) while always allowing an
  ///   already-oversized image to be shrunk back down.
  /// - Preserves aspect ratio for diagonal handles even when hitting a bound.
  @visibleForTesting
  static Rect computeResizedRect({
    required Rect startRect,
    required Offset cumulativeDelta,
    required Offset handlePosition,
    required Size pageSize,
  }) {
    double newWidth;
    if (handlePosition.dx < 0) {
      newWidth = startRect.width - cumulativeDelta.dx;
    } else if (handlePosition.dx > 0) {
      newWidth = startRect.width + cumulativeDelta.dx;
    } else {
      newWidth = startRect.width;
    }

    double newHeight;
    if (handlePosition.dy < 0) {
      newHeight = startRect.height - cumulativeDelta.dy;
    } else if (handlePosition.dy > 0) {
      newHeight = startRect.height + cumulativeDelta.dy;
    } else {
      newHeight = startRect.height;
    }

    newWidth = max(newWidth, minImageSize);
    newHeight = max(newHeight, minImageSize);

    final isDiagonal =
        handlePosition.dx != 0 &&
        handlePosition.dy != 0 &&
        startRect.height > 0 &&
        startRect.width > 0;
    if (isDiagonal) {
      final aspectRatio = startRect.width / startRect.height;
      if (newWidth / newHeight > aspectRatio) {
        newHeight = newWidth / aspectRatio;
      } else {
        newWidth = newHeight * aspectRatio;
      }
    }

    final hasFinitePage =
        pageSize.width.isFinite &&
        pageSize.height.isFinite &&
        pageSize.width > 0 &&
        pageSize.height > 0;
    if (hasFinitePage) {
      final maxW = max(pageSize.width, startRect.width);
      final maxH = max(pageSize.height, startRect.height);

      double availW;
      if (handlePosition.dx > 0) {
        availW = max(pageSize.width, startRect.right) - startRect.left;
      } else if (handlePosition.dx < 0) {
        availW = startRect.right - min(0.0, startRect.left);
      } else {
        availW = maxW;
      }
      double availH;
      if (handlePosition.dy > 0) {
        availH = max(pageSize.height, startRect.bottom) - startRect.top;
      } else if (handlePosition.dy < 0) {
        availH = startRect.bottom - min(0.0, startRect.top);
      } else {
        availH = maxH;
      }

      availW = max(min(availW, maxW), minImageSize);
      availH = max(min(availH, maxH), minImageSize);

      if (isDiagonal) {
        if (newWidth > availW || newHeight > availH) {
          final scale = min(availW / newWidth, availH / newHeight);
          newWidth *= scale;
          newHeight *= scale;
        }
      } else {
        newWidth = newWidth.clamp(minImageSize, availW).toDouble();
        newHeight = newHeight.clamp(minImageSize, availH).toDouble();
      }
    }

    double left = startRect.left;
    double top = startRect.top;
    if (handlePosition.dx < 0) {
      left = startRect.right - newWidth;
    }
    if (handlePosition.dy < 0) {
      top = startRect.bottom - newHeight;
    }

    return Rect.fromLTWH(left, top, newWidth, newHeight);
  }

  /// Computes a bounded destination rect during an interactive drag/move.
  ///
  /// - Clamps images that fit inside [pageSize] strictly within
  ///   `[0, pageSize.width - width]` and `[0, pageSize.height - height]`.
  /// - For a legacy image already larger than [pageSize] along either axis,
  ///   clamps the fitting axis normally and bounds the oversized axis within
  ///   `[pageSize - size, 0]` so the image can still be nudged/centered
  ///   without sliding completely off-screen.
  @visibleForTesting
  static Rect computeDraggedRect({
    required Rect currentRect,
    required Offset delta,
    required Size pageSize,
  }) {
    final hasFinitePage =
        pageSize.width.isFinite &&
        pageSize.height.isFinite &&
        pageSize.width > 0 &&
        pageSize.height > 0;
    var left = currentRect.left + delta.dx;
    var top = currentRect.top + delta.dy;
    if (hasFinitePage) {
      if (currentRect.width <= pageSize.width) {
        left = left.clamp(0.0, pageSize.width - currentRect.width).toDouble();
      } else {
        left = left.clamp(pageSize.width - currentRect.width, 0.0).toDouble();
      }
      if (currentRect.height <= pageSize.height) {
        top = top.clamp(0.0, pageSize.height - currentRect.height).toDouble();
      } else {
        top = top.clamp(pageSize.height - currentRect.height, 0.0).toDouble();
      }
    }
    return Rect.fromLTWH(left, top, currentRect.width, currentRect.height);
  }

  /// The minimum size of the interactive area for the image.
  static double minInteractiveSize = 50;

  /// The minimum size of the image itself, inside of the interactive area.
  static double minImageSize = 10;

  @override
  State<CanvasImage> createState() => _CanvasImageState();
}

class _CanvasImageState extends State<CanvasImage> {
  var _active = false;

  /// Whether this image can be dragged
  bool get active => _active;
  set active(bool value) {
    if (active == value) return;

    if (value) {
      CanvasImage.activeListener
          .notifyListenersPlease(); // de-activate all other images
      CanvasImage.activeImage = widget.image;
    } else if (identical(CanvasImage.activeImage, widget.image)) {
      CanvasImage.activeImage = null;
    }

    _active = value;

    if (mounted) {
      try {
        setState(() {});
      } catch (e) {
        // setState throws error if widget is currently building
      }
    }
  }

  Brightness imageBrightness = .light;

  Rect panStartRect = .zero;
  Offset panCumulativeDelta = .zero;
  var _isDraggingThis = false;

  void _setDragging(bool dragging) {
    if (_isDraggingThis == dragging) return;
    _isDraggingThis = dragging;
    CanvasImage.setInteracting(dragging);
  }

  void _toggleLock() {
    widget.image.locked = !widget.image.locked;
    if (widget.image.locked) {
      _setDragging(false);
      active = false;
    } else if (!widget.readOnly) {
      active = true;
    }
    widget.image.onMiscChange?.call();
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    if (widget.manageLifecycle) {
      widget.image.loadIn();
    }

    if (widget.image.newImage && !widget.image.locked) {
      // if the image is new, make it [active]
      _active = true;
      widget.image.newImage = false;
      CanvasImage.activeListener.notifyListenersPlease();
      CanvasImage.activeImage = widget.image;
    } else if (!widget.readOnly &&
        !widget.image.locked &&
        identical(CanvasImage.activateImageNotifier.value, widget.image)) {
      _active = true;
      CanvasImage.activeImage = widget.image;
    }

    CanvasImage.activeListener.addListener(disableActive);
    CanvasImage.activateImageNotifier.addListener(_onActivateImageRequested);
  }

  @override
  void didUpdateWidget(CanvasImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image != widget.image) {
      if (oldWidget.manageLifecycle) {
        oldWidget.image.loadOut();
      }
      if (widget.manageLifecycle) {
        widget.image.loadIn();
      }
    }
    if (!widget.readOnly &&
        !widget.image.locked &&
        identical(CanvasImage.activateImageNotifier.value, widget.image) &&
        !_active) {
      _active = true;
      CanvasImage.activeImage = widget.image;
    }
  }

  void _onActivateImageRequested() {
    final requested = CanvasImage.activateImageNotifier.value;
    if (requested == null || widget.readOnly) return;
    if (identical(requested, widget.image) && !widget.image.locked) {
      active = true;
    } else if (_active) {
      active = false;
    }
  }

  void disableActive() {
    active = false;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);

    useListenable(widget.image);
    final alwaysShowLock = useListenable(stows.alwaysShowImageLock).value;
    final isLocked = widget.image.locked && !widget.isBackground;
    final showLockBadge =
        isLocked &&
        (!widget.readOnly ||
            (widget.allowAlwaysShowLockBadge && alwaysShowLock));
    if (widget.readOnly || isLocked) {
      _setDragging(false);
      if (_active && identical(CanvasImage.activeImage, widget.image)) {
        CanvasImage.activeImage = null;
      }
      _active = false;
    }

    final currentBrightness =
        widget.image.invertible && stows.editorAutoInvert.value
        ? Theme.brightnessOf(context)
        : Brightness.light;
    imageBrightness = currentBrightness;

    final Widget imageBody = IgnorePointer(
      ignoring: widget.readOnly || isLocked,
      child: MouseRegion(
        cursor: active ? SystemMouseCursors.grab : MouseCursor.defer,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: isLocked
              ? null
              : () {
                  active = !active;
                },
          onLongPress: active ? showModal : null,
          onSecondaryTap: active ? showModal : null,
          onPanStart: active
              ? (details) {
                  panStartRect = widget.image.dstRect;
                  _setDragging(true);
                }
              : null,
          onPanUpdate: active
              ? (details) {
                  setState(() {
                    final angle = widget.image.rotation;
                    final dx = angle == 0
                        ? details.delta.dx
                        : details.delta.dx * cos(angle) -
                              details.delta.dy * sin(angle);
                    final dy = angle == 0
                        ? details.delta.dy
                        : details.delta.dx * sin(angle) +
                              details.delta.dy * cos(angle);
                    widget.image.dstRect = CanvasImage.computeDraggedRect(
                      currentRect: widget.image.dstRect,
                      delta: Offset(dx, dy),
                      pageSize: widget.pageSize,
                    );
                  });
                }
              : null,
          onPanEnd: active
              ? (details) {
                  _setDragging(false);
                  if (panStartRect != widget.image.dstRect) {
                    widget.image.onMoveImage?.call(
                      widget.image,
                      .fromLTRB(
                        widget.image.dstRect.left - panStartRect.left,
                        widget.image.dstRect.top - panStartRect.top,
                        widget.image.dstRect.right - panStartRect.right,
                        widget.image.dstRect.bottom - panStartRect.bottom,
                      ),
                    );
                  }
                  panStartRect = .zero;
                }
              : null,
          onPanCancel: active
              ? () {
                  _setDragging(false);
                  if (panStartRect != .zero &&
                      panStartRect != widget.image.dstRect) {
                    widget.image.onMoveImage?.call(
                      widget.image,
                      .fromLTRB(
                        widget.image.dstRect.left - panStartRect.left,
                        widget.image.dstRect.top - panStartRect.top,
                        widget.image.dstRect.right - panStartRect.right,
                        widget.image.dstRect.bottom - panStartRect.bottom,
                      ),
                    );
                  }
                  panStartRect = .zero;
                }
              : null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(
                color: active ? colorScheme.onSurface : Colors.transparent,
                width: 2,
              ),
            ),
            child: Center(
              child: SizedBox(
                width: widget.isBackground
                    ? widget.pageSize.width
                    : max(
                        widget.image.dstRect.width,
                        CanvasImage.minImageSize,
                      ),
                height: widget.isBackground
                    ? widget.pageSize.height
                    : max(
                        widget.image.dstRect.height,
                        CanvasImage.minImageSize,
                      ),
                child: SizedOverflowBox(
                  size: widget.image.srcRect.size,
                  child: Transform.translate(
                    offset: -widget.image.srcRect.topLeft,
                    child: widget.image.buildImageWidget(
                      context: context,
                      overrideBoxFit: widget.overrideBoxFit,
                      isBackground: widget.isBackground,
                      invert: imageBrightness == .dark,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.isBackground) {
      return AnimatedPositioned(
        duration: const Duration(milliseconds: 300),
        curve: Curves.fastLinearToSlowEaseIn,
        left: 0,
        top: 0,
        right: 0,
        bottom: 0,
        child: ClipRect(child: imageBody),
      );
    }

    final boxWidth = max(
      widget.image.dstRect.width,
      CanvasImage.minInteractiveSize,
    );
    final boxHeight = max(
      widget.image.dstRect.height,
      CanvasImage.minInteractiveSize,
    );
    final pageClipInLocal = Rect.fromLTWH(
      -widget.image.dstRect.left,
      -widget.image.dstRect.top,
      widget.pageSize.width,
      widget.pageSize.height,
    );
    final lockBadgePageRect = CanvasImage.lockBadgeRect(
      widget.image,
      widget.pageSize,
    );

    return AnimatedPositioned(
      // no animation if the image is being dragged or it's selected
      duration: (panStartRect != .zero || widget.selected)
          ? Duration.zero
          : const Duration(milliseconds: 300),
      curve: Curves.fastLinearToSlowEaseIn,

      left: widget.image.dstRect.left,
      top: widget.image.dstRect.top,
      width: boxWidth,
      height: boxHeight,

      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          // Clip the rendered photo body strictly to the page rect so an
          // oversized or protruding photo never paints over neighbouring pages
          // or the toolbar. IgnorePointer on the entire clipped body guarantees
          // locked/readOnly images pass swipes/scrolls straight through to
          // InteractiveCanvasViewer.
          IgnorePointer(
            ignoring: widget.readOnly || isLocked,
            child: ClipRect(
              clipper: _PageRectClipper(pageClipInLocal),
              child: Transform.rotate(
                angle: widget.image.rotation,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    imageBody,
                    if (widget.selected)
                      ColoredBox(
                        color: colorScheme.primary.withValues(alpha: 0.5),
                      ),
                  ],
                ),
              ),
            ),
          ),
          // Unclipped active controls (resize handles + lock button) stay
          // visible and grabbable via DeferPointer even if an already-oversized
          // image protrudes past the page boundary.
          if (!widget.readOnly && !isLocked)
            Transform.rotate(
              angle: widget.image.rotation,
              child: Stack(
                fit: StackFit.expand,
                clipBehavior: Clip.none,
                children: [
                  for (double x = -20; x <= 20; x += 20)
                    for (double y = -20; y <= 20; y += 20)
                      if (x != 0 || y != 0)
                        _CanvasImageResizeHandle(
                          active: active,
                          position: Offset(x, y),
                          image: widget.image,
                          parent: this,
                          afterDrag: () => setState(() {}),
                        ),
                  if (active)
                    Positioned(
                      top: -46,
                      left: (boxWidth - 36) / 2,
                      child: DeferPointer(
                        paintOnTop: false,
                        child: Tooltip(
                          message: EvoruExtraStrings.imageLock,
                          child: Material(
                            color: colorScheme.surfaceContainerHigh,
                            shape: const CircleBorder(),
                            elevation: 2,
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _toggleLock,
                              child: SizedBox(
                                width: 36,
                                height: 36,
                                child: Icon(
                                  Icons.lock_open_rounded,
                                  size: 20,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          // Locked image: show a subtle unlock chip in Select mode, or in any
          // tool when the user enabled "Always show image lock icon".
          if (showLockBadge)
            Positioned(
              left: lockBadgePageRect.left - widget.image.dstRect.left,
              top: lockBadgePageRect.top - widget.image.dstRect.top,
              width: lockBadgePageRect.width,
              height: lockBadgePageRect.height,
              child: DeferPointer(
                paintOnTop: false,
                child: Tooltip(
                  message: EvoruExtraStrings.imageUnlock,
                  child: Material(
                    color: colorScheme.surfaceContainerHigh.withValues(
                      alpha: 0.88,
                    ),
                    shape: CircleBorder(
                      side: BorderSide(
                        color: colorScheme.outlineVariant,
                        width: 1,
                      ),
                    ),
                    elevation: 2,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _toggleLock,
                      child: Icon(
                        Icons.lock_rounded,
                        size: 18,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _setDragging(false);
    if (identical(CanvasImage.activeImage, widget.image)) {
      CanvasImage.activeImage = null;
    }
    if (widget.manageLifecycle) {
      widget.image.loadOut();
    }
    CanvasImage.activeListener.removeListener(disableActive);
    CanvasImage.activateImageNotifier.removeListener(_onActivateImageRequested);
    super.dispose();
  }

  void showModal() {
    showDialog(
      context: context,
      builder: (context) {
        return AdaptiveAlertDialog(
          title: Text(t.editor.imageOptions.title),
          content: CanvasImageDialog(
            filePath: widget.filePath,
            image: widget.image,
            redrawImage: () {
              if (mounted) setState(() {});
            },
            isBackground: false,
            toggleAsBackground: () {
              widget.setAsBackground?.call(widget.image);
            },
          ),
          actions: const [],
        );
      },
    );
  }
}

class _CanvasImageResizeHandle extends StatelessWidget {
  const new({
    required this.active,
    required this.position,
    required this.image,
    required this.parent,
    required this.afterDrag,
  });

  final bool active;
  final Offset position;
  final EditorImage image;
  final _CanvasImageState parent;
  final void Function() afterDrag;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final handleBody = IgnorePointer(
      ignoring: !active,
      child: MouseRegion(
        cursor: () {
          if (!active) return MouseCursor.defer;

          if (position.dx == 0 && position.dy < 0)
            return SystemMouseCursors.resizeUp;
          if (position.dx == 0 && position.dy > 0)
            return SystemMouseCursors.resizeDown;
          if (position.dx < 0 && position.dy == 0)
            return SystemMouseCursors.resizeLeft;
          if (position.dx > 0 && position.dy == 0)
            return SystemMouseCursors.resizeRight;

          if (position.dx < 0 && position.dy < 0)
            return SystemMouseCursors.resizeUpLeft;
          if (position.dx < 0 && position.dy > 0)
            return SystemMouseCursors.resizeDownLeft;
          if (position.dx > 0 && position.dy < 0)
            return SystemMouseCursors.resizeUpRight;
          if (position.dx > 0 && position.dy > 0)
            return SystemMouseCursors.resizeDownRight;

          return MouseCursor.defer;
        }(),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: active
              ? (details) {
                  parent.panStartRect = parent.widget.image.dstRect;
                  parent.panCumulativeDelta = .zero;
                  parent._setDragging(true);
                }
              : null,
          onPanUpdate: active
              ? (details) {
                  parent.panCumulativeDelta += details.delta;
                  image.dstRect = CanvasImage.computeResizedRect(
                    startRect: parent.panStartRect,
                    cumulativeDelta: parent.panCumulativeDelta,
                    handlePosition: position,
                    pageSize: parent.widget.pageSize,
                  );
                  afterDrag();
                }
              : null,
          onPanEnd: active
              ? (details) {
                  parent._setDragging(false);
                  if (parent.panStartRect != image.dstRect) {
                    image.onMoveImage?.call(
                      image,
                      .fromLTRB(
                        image.dstRect.left - parent.panStartRect.left,
                        image.dstRect.top - parent.panStartRect.top,
                        image.dstRect.right - parent.panStartRect.right,
                        image.dstRect.bottom - parent.panStartRect.bottom,
                      ),
                    );
                  }
                  parent.panStartRect = .zero;
                  parent.panCumulativeDelta = .zero;
                }
              : null,
          onPanCancel: active
              ? () {
                  parent._setDragging(false);
                  if (parent.panStartRect != .zero &&
                      parent.panStartRect != image.dstRect) {
                    image.onMoveImage?.call(
                      image,
                      .fromLTRB(
                        image.dstRect.left - parent.panStartRect.left,
                        image.dstRect.top - parent.panStartRect.top,
                        image.dstRect.right - parent.panStartRect.right,
                        image.dstRect.bottom - parent.panStartRect.bottom,
                      ),
                    );
                  }
                  parent.panStartRect = .zero;
                  parent.panCumulativeDelta = .zero;
                }
              : null,
          child: AnimatedOpacity(
            opacity: active ? 1 : 0,
            duration: const Duration(milliseconds: 100),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colorScheme.onSurface,
                shape: .circle,
                border: Border.all(color: colorScheme.surface, width: 2),
              ),
            ),
          ),
        ),
      ),
    );
    return Positioned(
      left: (position.dx.sign + 1) / 2 * image.dstRect.width - 20,
      top: (position.dy.sign + 1) / 2 * image.dstRect.height - 20,
      child: active ? DeferPointer(paintOnTop: false, child: handleBody) : handleBody,
    );
  }
}

class _PageRectClipper extends CustomClipper<Rect> {
  const new(this.clipRect);

  final Rect clipRect;

  @override
  Rect getClip(Size size) => clipRect;

  @override
  bool shouldReclip(_PageRectClipper oldClipper) =>
      oldClipper.clipRect != clipRect;
}
