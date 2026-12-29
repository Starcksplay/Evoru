import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_quill/flutter_quill.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pool/pool.dart';
import 'package:saber/components/canvas/_canvas_background_painter.dart';
import 'package:saber/components/canvas/_circle_stroke.dart';
import 'package:saber/components/canvas/_rectangle_stroke.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/canvas_preview.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/inner_canvas.dart';
import 'package:saber/data/editor/editor_core_info.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/is_this_a_test.dart';
import 'package:screenshot/screenshot.dart';

abstract class EditorExporter {
  /// Most* strokes can be drawn to the PDF canvas as vector graphics.
  /// This function returns true if [stroke] is one of those strokes.
  ///
  /// Strokes that can't be drawn as vector graphics include:
  /// - Highlighter strokes, because PDFs don't support transparency
  /// - Pencil strokes, which need a special shader to look correct
  static bool shouldRasterizeStroke(Stroke stroke) {
    return stroke.toolId == .highlighter || stroke.toolId == .pencil;
  }

  static Future<pw.Document> generatePdf(
    EditorCoreInfo coreInfo,
    BuildContext context, {
    List<int>? selectedPageIndices,
  }) async {
    if (selectedPageIndices != null && selectedPageIndices.isNotEmpty) {
      final filtered = <dynamic>[];
      for (final idx in selectedPageIndices) {
        if (idx >= 0 && idx < coreInfo.pages.length) {
          filtered.add(coreInfo.pages[idx]);
        }
      }
      if (filtered.isNotEmpty) {
        coreInfo = coreInfo.copyWith(pages: filtered.cast());
      }
    } else if (coreInfo.pages.isNotEmpty && coreInfo.pages.last.isEmpty) {
      // don't export the empty last page
      coreInfo = coreInfo.copyWith(
        pages: coreInfo.pages.toList()..removeLast(),
      );
    }

    final pdf = pw.Document();

    bool pageNeedsRaster(EditorPage page) {
      return page.backgroundImage != null ||
          page.images.isNotEmpty ||
          !page.quill.controller.document.isEmpty() ||
          page.strokes.any(shouldRasterizeStroke);
    }

    // Only screenshot pages that actually have images, PDF backgrounds, text,
    // highlighter, or pencil strokes. Pure-pen pages render 100% as crisp vectors!
    // Pages that do need a screenshot use lossless 2.0x Skia PNG (fast & sharp).
    final pool = Pool((Platform.numberOfProcessors ~/ 2).clamp(1, 3));
    final pageScreenshots = await Future.wait<pw.MemoryImage?>(
      List.generate(
        coreInfo.pages.length,
        (pageIndex) => pool.withResource(() async {
          if (!pageNeedsRaster(coreInfo.pages[pageIndex])) return null;
          final uiImage = await screenshotPage(
            coreInfo: coreInfo,
            pageIndex: pageIndex,
            pixelRatio: 2.0,
          );
          final byteData = await uiImage.toByteData(
            format: ui.ImageByteFormat.png,
          );
          uiImage.dispose();
          if (byteData == null) return null;
          return pw.MemoryImage(byteData.buffer.asUint8List());
        }),
      ),
    );

    for (int pageIndex = 0; pageIndex < pageScreenshots.length; ++pageIndex) {
      final page = coreInfo.pages[pageIndex];
      final pageSize = page.size;
      final rasterBg = pageScreenshots[pageIndex];
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(pageSize.width, pageSize.height),
          build: (pw.Context context) {
            return pw.SizedBox(
              width: pageSize.width,
              height: pageSize.height,
              child: pw.CustomPaint(
                foregroundPainter: (PdfGraphics pdfGraphics, PdfPoint size) {
                  final backgroundColor = PdfColor.fromInt(
                    coreInfo.backgroundColor?.toARGB32() ??
                        InnerCanvas.defaultBackgroundColor.toARGB32(),
                  ).flatten();

                  // Pure vector background when no raster screenshot is needed
                  if (rasterBg == null) {
                    pdfGraphics.setFillColor(backgroundColor);
                    pdfGraphics.drawRect(0, 0, pageSize.width, pageSize.height);
                    pdfGraphics.fillPath();

                    final primaryLineColor = PdfColor.fromInt(
                      Colors.blue.withValues(alpha: 0.2).toARGB32(),
                    ).flatten(background: backgroundColor);
                    final secondaryLineColor = PdfColor.fromInt(
                      Colors.red.withValues(alpha: 0.2).toARGB32(),
                    ).flatten(background: backgroundColor);
                    final lineW = coreInfo.lineThickness.toDouble();

                    for (final element
                        in CanvasBackgroundPainter.getPatternElements(
                          pattern: coreInfo.backgroundPattern,
                          size: pageSize,
                          lineHeight: coreInfo.lineHeight,
                        )) {
                      final lineColor = element.secondaryColor
                          ? secondaryLineColor
                          : primaryLineColor;
                      if (element.isLine) {
                        pdfGraphics.setStrokeColor(lineColor);
                        pdfGraphics.setLineWidth(lineW);
                        pdfGraphics.drawLine(
                          element.start.dx,
                          pageSize.height - element.start.dy,
                          element.end.dx,
                          pageSize.height - element.end.dy,
                        );
                        pdfGraphics.strokePath();
                      } else {
                        pdfGraphics.setFillColor(lineColor);
                        pdfGraphics.drawEllipse(
                          element.start.dx,
                          pageSize.height - element.start.dy,
                          lineW * 4 / 3,
                          lineW * 4 / 3,
                          clockwise: false,
                        );
                        pdfGraphics.fillPath();
                      }
                    }
                  }

                  final strokes = page.strokes.where(
                    (stroke) => !shouldRasterizeStroke(stroke),
                  );
                  for (final stroke in strokes) {
                    final strokeColor = PdfColor.fromInt(
                      stroke.color.toARGB32(),
                    ).flatten(background: backgroundColor);

                    /// Whether we need to fill the shape, or draw its stroke
                    final bool shouldFillShape;
                    if (stroke is CircleStroke) {
                      shouldFillShape = false;
                      pdfGraphics.drawEllipse(
                        stroke.center.dx,
                        pageSize.height - stroke.center.dy,
                        stroke.radius,
                        stroke.radius,
                        clockwise: false,
                      );
                    } else if (stroke is RectangleStroke) {
                      shouldFillShape = false;
                      final strokeSize = stroke.options.size;
                      pdfGraphics.drawRRect(
                        stroke.rect.left,
                        pageSize.height - stroke.rect.bottom,
                        stroke.rect.width,
                        stroke.rect.height,
                        strokeSize / 4,
                        strokeSize / 4,
                      );
                    } else {
                      shouldFillShape = true;
                      pdfGraphics.drawShape(stroke.toSvgPath());
                    }

                    if (shouldFillShape) {
                      // fill
                      pdfGraphics.setFillColor(strokeColor);
                      pdfGraphics.fillPath();
                    } else {
                      // stroke
                      pdfGraphics.setStrokeColor(strokeColor);
                      pdfGraphics.setLineWidth(stroke.options.size);
                      pdfGraphics.strokePath();
                    }
                  }

                  // Draw editable shapes as crisp vectors too
                  for (final shape in page.editableShapesController.shapes) {
                    final shapeColor = PdfColor.fromInt(
                      shape.color.toARGB32(),
                    ).flatten(background: backgroundColor);
                    pdfGraphics.setStrokeColor(shapeColor);
                    pdfGraphics.setLineWidth(shape.strokeWidth);
                    if (shape is EditableLine) {
                      pdfGraphics.drawLine(
                        shape.start.dx,
                        pageSize.height - shape.start.dy,
                        shape.end.dx,
                        pageSize.height - shape.end.dy,
                      );
                      pdfGraphics.strokePath();
                    } else if (shape is EditableRect) {
                      pdfGraphics.drawRect(
                        shape.rect.left,
                        pageSize.height - shape.rect.bottom,
                        shape.rect.width,
                        shape.rect.height,
                      );
                      pdfGraphics.strokePath();
                    } else if (shape is EditableOval) {
                      pdfGraphics.drawEllipse(
                        shape.rect.center.dx,
                        pageSize.height - shape.rect.center.dy,
                        shape.rect.width * 0.5,
                        shape.rect.height * 0.5,
                        clockwise: false,
                      );
                      pdfGraphics.strokePath();
                    } else if (shape is EditablePolygon &&
                        shape.vertices.length >= 2) {
                      pdfGraphics.moveTo(
                        shape.vertices.first.dx,
                        pageSize.height - shape.vertices.first.dy,
                      );
                      for (int i = 1; i < shape.vertices.length; i++) {
                        pdfGraphics.lineTo(
                          shape.vertices[i].dx,
                          pageSize.height - shape.vertices[i].dy,
                        );
                      }
                      pdfGraphics.closePath();
                      pdfGraphics.strokePath();
                    }
                  }
                },
                child: rasterBg != null
                    ? pw.Image(
                        rasterBg,
                        width: pageSize.width,
                        height: pageSize.height,
                      )
                    : pw.SizedBox(
                        width: pageSize.width,
                        height: pageSize.height,
                      ),
              ),
            );
          },
        ),
      );
    }

    return pdf;
  }

  /// Returns a screenshot of the page at [pageIndex] in [coreInfo].
  ///
  /// Note that screenshots do not include most* strokes
  /// because they're added separately to the PDF as vector graphics.
  /// See [shouldRasterizeStroke] for more details, or set
  /// [rasterizeAllStrokes] to true to include all strokes in the screenshot.
  ///
  /// You must dispose this image when you're done.
  static Future<ui.Image> screenshotPage({
    required EditorCoreInfo coreInfo,
    required int pageIndex,
    bool rasterizeAllStrokes = false,
    Size? targetSize,
    double? cropHeight,
    double pixelRatio = 2,
  }) async {
    final page = coreInfo.pages[pageIndex].cloneForRasterization(
      rasterizeAllStrokes: rasterizeAllStrokes,
    );

    final imagesToLoad = [
      ?page.backgroundImage,
      ...page.images,
    ].where((image) => !image.loadedIn).toList(growable: false);
    await Future.wait(imagesToLoad.map((image) => image.loadIn()))
        .timeout(const Duration(seconds: 10), onTimeout: () => const []);

    try {
      targetSize ??= page.size;
      coreInfo = coreInfo.copyWith(
        pages: [for (var i = 0; i < coreInfo.pages.length; ++i) page],
      );
      return await ScreenshotController.widgetToUiImage(
        EditorExporterTheme(
          targetSize: targetSize,
          child: CanvasPreview(
            pageIndex: pageIndex,
            height: cropHeight,
            coreInfo: coreInfo,
          ),
        ),
        pixelRatio: pixelRatio,
        targetSize: targetSize,
        delay: isThisATest ? .zero : const Duration(milliseconds: 40),
      );
    } finally {
      for (final image in imagesToLoad) unawaited(image.loadOut());
      page.disposeClonedData();
    }
  }
}

/// Applies a consistent theme to its [child] so that exports
/// look the same regardless of the user's current theme or device.
class EditorExporterTheme extends StatelessWidget {
  const new({super.key, required this.targetSize, required this.child});

  final Size targetSize;
  final Widget child;

  static final theme = ThemeData(
    brightness: .light,
    colorScheme: const ColorScheme.light(
      primary: Colors.blue,
      secondary: Colors.red,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQueryData(size: targetSize),
      child: Localizations(
        // needed to avoid errors with Quill, but not actually used
        locale: const Locale('en', 'US'),
        delegates: const [
          ...GlobalMaterialLocalizations.delegates,
          FlutterQuillLocalizations.delegate,
        ],
        child: Theme(
          data: theme,
          child: DefaultTextStyle(
            style: theme.textTheme.bodyMedium!,
            child: SizedBox(
              width: targetSize.width,
              height: targetSize.height,
              child: FittedBox(
                fit: BoxFit.cover,
                alignment: Alignment.topLeft,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
