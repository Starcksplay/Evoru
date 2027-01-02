import 'dart:math';

import 'package:defer_pointer/defer_pointer.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/canvas_image_dialog.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/components/theming/adaptive_alert_dialog.dart';
import 'package:saber/data/extensions/change_notifier_extensions.dart';
import 'package:saber/data/prefs.dart';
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
  final bool selected;

  /// Whether this widget owns calling [EditorImage.loadIn]/[EditorImage.loadOut].
  /// Preview cards pass `false` so closing a preview never evicts the live
  /// page's background image from [ImageCache].
  final bool manageLifecycle;

  /// When notified, all [CanvasImages] will have their [active] property set to false.
  static var activeListener = ChangeNotifier();

  /// Tracks the currently active (selected for move/resize) image, if any.
  static EditorImage? activeImage;

  /// Requests that the [CanvasImage] displaying the given [EditorImage] become active.
  static final activateImageNotifier = ValueNotifier<EditorImage?>(null);

  static void activateImage(EditorImage image) {
    activeImage = image;
    if (identical(activateImageNotifier.value, image)) {
      activateImageNotifier.value = null;
    }
    activateImageNotifier.value = image;
  }

  /// Returns whether [localPos] (in page coordinates) falls inside [image]'s
  /// interactive bounds (including rotation and [minInteractiveSize]), or
  /// within an active resize handle when [includeHandles] is true.
  static bool hitTestImage(
    EditorImage image,
    Offset localPos, {
    bool includeHandles = false,
  }) {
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
  Offset panStartPosition = .zero;

  @override
  void initState() {
    super.initState();
    if (widget.manageLifecycle) {
      widget.image.loadIn();
    }

    if (widget.image.newImage) {
      // if the image is new, make it [active]
      _active = true;
      widget.image.newImage = false;
      CanvasImage.activeListener.notifyListenersPlease();
      CanvasImage.activeImage = widget.image;
    } else if (!widget.readOnly &&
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
        identical(CanvasImage.activateImageNotifier.value, widget.image) &&
        !_active) {
      _active = true;
      CanvasImage.activeImage = widget.image;
    }
  }

  void _onActivateImageRequested() {
    final requested = CanvasImage.activateImageNotifier.value;
    if (requested == null || widget.readOnly) return;
    if (identical(requested, widget.image)) {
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
    if (widget.readOnly) {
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

    final Widget unpositioned = IgnorePointer(
      ignoring: widget.readOnly,
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          MouseRegion(
            cursor: active ? SystemMouseCursors.grab : MouseCursor.defer,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                active = !active;
              },
              onLongPress: active ? showModal : null,
              onSecondaryTap: active ? showModal : null,
              onPanStart: active
                  ? (details) {
                      panStartRect = widget.image.dstRect;
                    }
                  : null,
              onPanUpdate: active
                  ? (details) {
                      setState(() {
                        final fivePercent = min(
                          widget.pageSize.width * 0.05,
                          widget.pageSize.height * 0.05,
                        );
                        final angle = widget.image.rotation;
                        final dx = angle == 0
                            ? details.delta.dx
                            : details.delta.dx * cos(angle) -
                                  details.delta.dy * sin(angle);
                        final dy = angle == 0
                            ? details.delta.dy
                            : details.delta.dx * sin(angle) +
                                  details.delta.dy * cos(angle);
                        widget.image.dstRect = .fromLTWH(
                          (widget.image.dstRect.left + dx)
                              .clamp(
                                fivePercent - widget.image.dstRect.width,
                                widget.pageSize.width - fivePercent,
                              )
                              .toDouble(),
                          (widget.image.dstRect.top + dy)
                              .clamp(
                                fivePercent - widget.image.dstRect.height,
                                widget.pageSize.height - fivePercent,
                              )
                              .toDouble(),
                          widget.image.dstRect.width,
                          widget.image.dstRect.height,
                        );
                      });
                    }
                  : null,
              onPanEnd: active
                  ? (details) {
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
          if (widget.selected) // tint image if selected
            ColoredBox(color: colorScheme.primary.withValues(alpha: 0.5)),
          if (!widget.readOnly)
            for (double x = -20; x <= 20; x += 20)
              for (double y = -20; y <= 20; y += 20)
                if (x != 0 || y != 0) // ignore (0,0)
                  _CanvasImageResizeHandle(
                    active: active,
                    position: Offset(x, y),
                    image: widget.image,
                    parent: this,
                    afterDrag: () => setState(() {}),
                  ),
        ],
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
        child: unpositioned,
      );
    }
    return AnimatedPositioned(
      // no animation if the image is being dragged or it's selected
      duration: (panStartRect != .zero || widget.selected)
          ? Duration.zero
          : const Duration(milliseconds: 300),
      curve: Curves.fastLinearToSlowEaseIn,

      left: widget.image.dstRect.left,
      top: widget.image.dstRect.top,
      width: max(widget.image.dstRect.width, CanvasImage.minInteractiveSize),
      height: max(widget.image.dstRect.height, CanvasImage.minInteractiveSize),

      child: Transform.rotate(angle: widget.image.rotation, child: unpositioned),
    );
  }

  @override
  void dispose() {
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
                  parent.panStartPosition = details.localPosition;
                }
              : null,
          onPanUpdate: active
              ? (details) {
                  final Offset delta =
                      details.localPosition - parent.panStartPosition;

                  double newWidth;
                  if (position.dx < 0) {
                    newWidth = parent.panStartRect.width - delta.dx;
                  } else if (position.dx > 0) {
                    newWidth = parent.panStartRect.width + delta.dx;
                  } else {
                    newWidth = parent.panStartRect.width;
                  }

                  double newHeight;
                  if (position.dy < 0) {
                    newHeight = parent.panStartRect.height - delta.dy;
                  } else if (position.dy > 0) {
                    newHeight = parent.panStartRect.height + delta.dy;
                  } else {
                    newHeight = parent.panStartRect.height;
                  }

                  if (newWidth <= 0 || newHeight <= 0) return;

                  // preserve aspect ratio if diagonal
                  if (position.dx != 0 &&
                      position.dy != 0 &&
                      parent.panStartRect.height > 0) {
                    // if diagonal
                    final aspectRatio =
                        parent.panStartRect.width / parent.panStartRect.height;
                    if (newWidth / newHeight > aspectRatio) {
                      newHeight = newWidth / aspectRatio;
                    } else {
                      newWidth = newHeight * aspectRatio;
                    }
                  }

                  // resize from the correct corner
                  double left = image.dstRect.left, top = image.dstRect.top;
                  if (position.dx < 0) {
                    left = image.dstRect.right - newWidth;
                  }
                  if (position.dy < 0) {
                    top = image.dstRect.bottom - newHeight;
                  }

                  image.dstRect = .fromLTWH(left, top, newWidth, newHeight);
                  afterDrag();
                }
              : null,
          onPanEnd: active
              ? (details) {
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
                }
              : null,
          onPanCancel: active
              ? () {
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
