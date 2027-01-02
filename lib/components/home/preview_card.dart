import 'dart:async';
import 'dart:io';

import 'package:animations/animations.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/inner_canvas.dart';
import 'package:saber/components/canvas/invert_widget.dart';
import 'package:saber/data/constants.dart';
import 'package:saber/data/extensions/color_extensions.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/is_this_a_test.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/routes.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:saber/pages/editor/editor.dart';

class PreviewCard extends StatefulWidget {
  new({
    required this.filePath,
    required this.toggleSelection,
    required this.selected,
    required this.isAnythingSelected,
  }) : super(key: ValueKey('PreviewCard$filePath'));

  final String filePath;
  final bool selected;
  final bool isAnythingSelected;
  final void Function(String, bool) toggleSelection;

  @override
  State<PreviewCard> createState() => _PreviewCardState();
}

class _PreviewCardState extends State<PreviewCard> {
  final expanded = ValueNotifier(false);
  final thumbnail = _ThumbnailState();
  var _coverVersion = 0;

  File get _coverColorFile => FileManager.getFile('${widget.filePath}.cover.txt');
  File get _coverImageFile => FileManager.getFile('${widget.filePath}.cover.img');

  Color? _loadSavedCoverColor() {
    try {
      if (_coverColorFile.existsSync()) {
        final val = int.tryParse(_coverColorFile.readAsStringSync().trim());
        if (val != null) return Color(val);
      }
    } catch (_) {}
    return null;
  }

  Future<void> _showEditCoverDialog(List<Color> palette, Color currentColor) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.evoru.cover.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.evoru.cover.colorLabel,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final c in palette)
                  GestureDetector(
                    onTap: () {
                      try {
                        _coverColorFile.parent.createSync(recursive: true);
                        _coverColorFile.writeAsStringSync(c.toARGB32().toString());
                        if (_coverImageFile.existsSync()) _coverImageFile.deleteSync();
                      } catch (_) {}
                      if (mounted) setState(() => _coverVersion++);
                      Navigator.of(ctx).pop();
                    },
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: c == currentColor ? Colors.black : Colors.black26,
                          width: c == currentColor ? 3 : 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () async {
                      try {
                        final picked = await FilePicker.pickFile(type: FileType.image);
                        final pickedPath = picked?.path;
                        if (pickedPath != null) {
                          _coverImageFile.parent.createSync(recursive: true);
                          await File(pickedPath).copy(_coverImageFile.path);
                          await FileImage(_coverImageFile).evict();
                          await ResizeImage(FileImage(_coverImageFile), width: 1024).evict();
                          if (mounted) setState(() => _coverVersion++);
                        }
                      } catch (_) {}
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    icon: const Icon(Icons.photo),
                    label: Text(t.evoru.cover.pickPhoto),
                  ),
                ),
                if (_coverImageFile.existsSync()) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () async {
                      try {
                        if (_coverImageFile.existsSync()) _coverImageFile.deleteSync();
                        await FileImage(_coverImageFile).evict();
                        await ResizeImage(FileImage(_coverImageFile), width: 1024).evict();
                      } catch (_) {}
                      if (mounted) setState(() => _coverVersion++);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: Text(t.evoru.cover.removePhoto),
                  ),
                ],
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(t.evoru.cover.closeButton),
          ),
        ],
      ),
    );
  }

  String? _loadedThumbnailPath;

  @override
  void initState() {
    fileWriteSubscription = FileManager.fileWriteStream.stream.listen(
      fileWriteListener,
    );

    expanded.value = widget.selected;
    super.initState();
  }

  @override
  void didUpdateWidget(PreviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected &&
        expanded.value != widget.selected) {
      expanded.value = widget.selected;
    }
    if (oldWidget.filePath != widget.filePath) {
      unawaited(thumbnail.image?.evict());
      _loadedThumbnailPath = null;
      _loadThumbnailImage();
    }
  }

  void _loadThumbnailImage() {
    if (_loadedThumbnailPath == widget.filePath) return;
    _loadedThumbnailPath = widget.filePath;
    final imageFile = FileManager.getFile(
      '${widget.filePath}${Editor.extension}.p',
    );
    if (isThisATest) {
      // Avoid FileImages in tests
      thumbnail.image = imageFile.existsSync()
          ? MemoryImage(imageFile.readAsBytesSync())
          : null;
    } else {
      // Decode at thumbnail size instead of full page resolution:
      // the home grid shows many cards at once, and full-size
      // decodes are the main RAM cost there.
      thumbnail.image = ResizeImage(FileImage(imageFile), width: 512);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadThumbnailImage();
  }

  StreamSubscription? fileWriteSubscription;
  void fileWriteListener(FileOperation event) {
    if (event.filePath != widget.filePath) return;
    if (event.type == .delete) {
      thumbnail.image = null;
    } else if (event.type == .write) {
      thumbnail.image?.evict();
      thumbnail.markAsChanged();
    } else {
      throw Exception('Unknown file operation type: ${event.type}');
    }
  }

  void _toggleCardSelection() {
    expanded.value = !expanded.value;
    widget.toggleSelection(widget.filePath, expanded.value);
  }

  Timer? _refreshThumbnailTimer;
  void _refreshThumbnailAfterDelay() {
    _refreshThumbnailTimer?.cancel();
    _refreshThumbnailTimer = Timer(const Duration(milliseconds: 500), () {
      thumbnail.image?.evict();
      thumbnail.markAsChanged();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final transitionDuration = Duration(
      milliseconds: disableAnimations ? 0 : 300,
    );
    final invert = theme.brightness == .dark && stows.editorAutoInvert.value;

    final borderWidth = MediaQuery.highContrastOf(context)
        ? kSaberBorderWidthAccessible
        : kSaberBorderWidthInaccessible;

    final rawName = widget.filePath.substring(
      widget.filePath.lastIndexOf('/') + 1,
    );
    final isNotebook = rawName.startsWith('📓 ');
    final displayName = isNotebook ? rawName.substring('📓 '.length) : rawName;

    const notebookPalette = [
      Color(0xFF1A56DB), // Cobalt Blue
      Color(0xFF0F766E), // Deep Teal
      Color(0xFFB91C1C), // Crimson
      Color(0xFF6D28D9), // Royal Purple
      Color(0xFFB45309), // Amber Brown
      Color(0xFF1D4ED8), // Indigo
      Color(0xFF047857), // Emerald
      Color(0xFF27272A), // Charcoal Black
    ];
    final nbColor = _loadSavedCoverColor() ??
        notebookPalette[displayName.hashCode.abs() % notebookPalette.length];
    final nbSpineColor = Color.lerp(nbColor, Colors.black, 0.30)!;
    final hasCoverPhoto = isNotebook && _coverImageFile.existsSync();

    final Widget card = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.isAnythingSelected ? _toggleCardSelection : null,
        onSecondaryTap: _toggleCardSelection,
        onLongPress: _toggleCardSelection,
        child: isNotebook
            ? AspectRatio(
                aspectRatio: 0.72,
                child: DecoratedBox(
                  key: ValueKey('nb_cover_${widget.filePath}_$_coverVersion'),
                  decoration: BoxDecoration(
                    color: nbColor,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(6),
                      bottomLeft: Radius.circular(6),
                      topRight: Radius.circular(14),
                      bottomRight: Radius.circular(14),
                    ),
                  ),
                  child: Row(
                    children: [
                      // Physical Notebook Spine
                      Container(
                        width: 22,
                        decoration: BoxDecoration(
                          color: nbSpineColor,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(6),
                            bottomLeft: Radius.circular(6),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: List.generate(
                            7,
                            (_) => Container(
                              width: 11,
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Hardcover Face (color or custom photo)
                      Expanded(
                        child: ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topRight: Radius.circular(14),
                            bottomRight: Radius.circular(14),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (hasCoverPhoto)
                                Image.file(
                                  _coverImageFile,
                                  key: ValueKey('img_$_coverVersion'),
                                  fit: BoxFit.cover,
                                  // Cover photos can be multi-megapixel;
                                  // decode near card size to save RAM.
                                  cacheWidth: 1024,
                                ),
                              Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(alpha: 0.35),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            t.evoru.cover.notebookBadge,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 1.0,
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        GestureDetector(
                                          onTap: () => _showEditCoverDialog(
                                            notebookPalette,
                                            nbColor,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: Colors.black.withValues(alpha: 0.35),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.edit,
                                              size: 16,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Spacer(),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.94),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        displayName,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFF1A1D21),
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : Column(
          mainAxisSize: stows.homeLayout.value.fillVertical ? .max : .min,
          children: [
            Flexible(
              fit: stows.homeLayout.value.fillVertical ? .tight : .loose,
              child: Stack(
                children: [
                  Positioned.fill(
                    top: kSaberCardRadius,
                    left: borderWidth,
                    right: borderWidth,
                    child: ColoredBox(
                      color: InnerCanvas.defaultBackgroundColor.withInversion(
                        invert,
                      ),
                    ),
                  ),
                  ListenableBuilder(
                    listenable: thumbnail,
                    builder: (context, _) => AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: ConstrainedBox(
                        key: ValueKey(thumbnail.updateCount),
                        constraints: const BoxConstraints(
                          minWidth: double.infinity,
                          minHeight: 100,
                        ),
                        child: Padding(
                          padding: EdgeInsets.only(
                            top: borderWidth,
                            left: borderWidth,
                            right: borderWidth,
                          ),
                          child: ClipRRect(
                            borderRadius: .only(
                              topLeft: .circular(
                                kSaberCardRadius - borderWidth,
                              ),
                              topRight: .circular(
                                kSaberCardRadius - borderWidth,
                              ),
                            ),
                            child: InvertWidget(
                              invert: invert,
                              child: thumbnail.doesImageExist
                                  ? Image(
                                      image: thumbnail.image!,
                                      alignment: .topCenter,
                                      fit: .cover,
                                    )
                                  : const _FallbackThumbnail(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    left: -1,
                    top: -1,
                    right: -1,
                    bottom: -1,
                    child: ValueListenableBuilder(
                      valueListenable: expanded,
                      builder: (context, expanded, child) => AnimatedOpacity(
                        opacity: expanded ? 1 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: IgnorePointer(
                          ignoring: !expanded,
                          child: child!,
                        ),
                      ),
                      child: GestureDetector(
                        onTap: _toggleCardSelection,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: .topCenter,
                              end: .bottomCenter,
                              colors: [
                                colorScheme.surface.withValues(alpha: 0.2),
                                colorScheme.surface.withValues(alpha: 0.8),
                                colorScheme.surface.withValues(alpha: 1),
                              ],
                            ),
                          ),
                          child: ColoredBox(
                            color: colorScheme.primary.withValues(alpha: 0.05),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const .all(8),
              child: Text(
                widget.filePath.substring(widget.filePath.lastIndexOf('/') + 1),
                maxLines: 2,
                overflow: .ellipsis,
              ),
            ),
          ],
        ),
      ),
    );

    return ValueListenableBuilder(
      valueListenable: expanded,
      builder: (context, expanded, _) {
        return OpenContainer(
          clipBehavior: Clip.none,
          closedColor: colorScheme.surface,
          closedShape: RoundedRectangleBorder(
            side: BorderSide(
              color: expanded
                  ? colorScheme.primary
                  : colorScheme.onSurface.withValues(alpha: 0.12),
              width: borderWidth,
            ),
            borderRadius: const .all(.circular(kSaberCardRadius)),
          ),
          closedElevation: 0,
          closedBuilder: (context, action) => card,
          openColor: colorScheme.surface,
          openBuilder: (context, action) => Editor(path: widget.filePath),
          transitionDuration: transitionDuration,
          routeSettings: RouteSettings(
            name: RoutePaths.editFilePath(widget.filePath),
          ),
          onClosed: (_) => _refreshThumbnailAfterDelay(),
        );
      },
    );
  }

  @override
  void dispose() {
    _refreshThumbnailTimer?.cancel();
    fileWriteSubscription?.cancel();
    unawaited(thumbnail.image?.evict());
    expanded.dispose();
    thumbnail.dispose();
    super.dispose();
  }
}

class const _FallbackThumbnail() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: InnerCanvas.defaultBackgroundColor,
      child: Center(
        child: Text(
          t.home.noPreviewAvailable,
          style: TextTheme.of(context).bodyMedium?.copyWith(
            color: Stroke.defaultColor.withValues(alpha: 0.7),
            fontStyle: FontStyle.italic,
          ),
          textAlign: .center,
        ),
      ),
    );
  }
}

class _ThumbnailState extends ChangeNotifier {
  var updateCount = 0;
  ImageProvider? _image;

  void markAsChanged() {
    ++updateCount;
    notifyListeners();
  }

  ImageProvider? get image => _image;
  set image(ImageProvider? image) {
    _image = image;
    markAsChanged();
  }

  bool get doesImageExist => switch (image) {
    (final FileImage fileImage) => fileImage.file.existsSync(),
    (final ResizeImage resizeImage) => switch (resizeImage.imageProvider) {
      (final FileImage fileImage) => fileImage.file.existsSync(),
      _ => true,
    },
    null => false,
    _ => true,
  };
}
