import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_quill/flutter_quill.dart';
import 'package:image/image.dart' as im;
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:saber/components/canvas/_canvas_background_painter.dart';
import 'package:saber/components/canvas/_circle_stroke.dart';
import 'package:saber/components/canvas/_rectangle_stroke.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/canvas_preview.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/components/canvas/inner_canvas.dart';
import 'package:saber/data/editor/editor_core_info.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/is_this_a_test.dart';
import 'package:screenshot/screenshot.dart';

abstract class EditorExporter {
  /// Strokes that must be rasterized instead of drawn as PDF vectors.
  /// Only Pencil needs a rasterized shader; Highlighter is exported as
  /// translucent vector paths (opacity 0.3) underneath opaque pen strokes.
  static bool shouldRasterizeStroke(Stroke stroke) {
    return stroke.toolId == .pencil;
  }

  static Future<pw.Document> generatePdf(
    EditorCoreInfo coreInfo,
    BuildContext context, {
    List<int>? selectedPageIndices,
  }) async {
    if (selectedPageIndices != null && selectedPageIndices.isNotEmpty) {
      final filtered = <EditorPage>[];
      for (final idx in selectedPageIndices) {
        if (idx >= 0 && idx < coreInfo.pages.length) {
          filtered.add(coreInfo.pages[idx]);
        }
      }
      if (filtered.isNotEmpty) {
        coreInfo = coreInfo.copyWith(pages: filtered);
      }
    } else if (coreInfo.pages.length > 1 && coreInfo.pages.last.isEmpty) {
      // don't export the empty last page (keep at least 1 page for blank notes)
      coreInfo = coreInfo.copyWith(
        pages: coreInfo.pages.toList()..removeLast(),
      );
    }

    final pdf = pw.Document();

    bool isPdfSafeRaster(PngEditorImage img) {
      final ext = img.extension.toLowerCase();
      final supportedExt = ext == '.png' || ext == '.jpg' || ext == '.jpeg';
      final isCropped =
          img.naturalSize.width > 0 &&
          img.naturalSize.height > 0 &&
          img.srcRect.width > 0 &&
          img.srcRect.height > 0 &&
          (img.srcRect.left.abs() > 1 ||
              img.srcRect.top.abs() > 1 ||
              (img.srcRect.width - img.naturalSize.width).abs() > 1 ||
              (img.srcRect.height - img.naturalSize.height).abs() > 1);
      return supportedExt && !isCropped && img.rotation == 0;
    }

    bool pageNeedsRaster(EditorPage page) {
      return page.backgroundImage != null ||
          !page.quill.controller.document.isEmpty() ||
          page.strokes.any(shouldRasterizeStroke) ||
          page.images.any(
            (img) => img is! PngEditorImage || !isPdfSafeRaster(img),
          );
    }

    Future<Uint8List?> readPngImageBytes(PngEditorImage img) async {
      try {
        final provider = img.imageProvider;
        if (provider is MemoryImage) return provider.bytes;
        if (provider is FileImage && provider.file.existsSync()) {
          return await provider.file.readAsBytes();
        }
      } catch (_) {}
      return null;
    }

    // Sequential page-by-page processing to avoid RAM spikes on 4 GB devices.
    // - Pure vector pages (including Highlighter + EditableShapes): 0 screenshots!
    // - Pages with PngEditorImage photos (no Quill/Pencil): embed each photo
    //   separately with vector background underneath and vector ink on top.
    // - Fallback (Quill text, Pencil shader, or PDF/SVG background): rasterize
    //   only that page at 1.5x JPEG 88% and dispose ui.Image immediately.
    for (int pageIndex = 0; pageIndex < coreInfo.pages.length; ++pageIndex) {
      final page = coreInfo.pages[pageIndex];
      final pageSize = page.size;
      pw.MemoryImage? rasterBg;
      final embeddedImages = <(Rect, pw.MemoryImage)>[];

      if (pageNeedsRaster(page)) {
        final uiImage = await screenshotPage(
          coreInfo: coreInfo,
          pageIndex: pageIndex,
          pixelRatio: 1.5,
        );
        try {
          final byteData = await uiImage.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          if (byteData != null) {
            final imImage = im.Image.fromBytes(
              width: uiImage.width,
              height: uiImage.height,
              bytes: byteData.buffer,
              bytesOffset: byteData.offsetInBytes,
              order: im.ChannelOrder.rgba,
            );
            rasterBg = pw.MemoryImage(im.encodeJpg(imImage, quality: 88));
          }
        } finally {
          uiImage.dispose();
        }
      } else if (page.images.isNotEmpty) {
        for (final img in page.images) {
          if (img is PngEditorImage) {
            final bytes = await readPngImageBytes(img);
            if (bytes != null && bytes.isNotEmpty) {
              embeddedImages.add((img.dstRect, pw.MemoryImage(bytes)));
            }
          }
        }
      }

      void drawVectorBackground(PdfGraphics pdfGraphics) {
        final backgroundColor = PdfColor.fromInt(
          coreInfo.backgroundColor?.toARGB32() ??
              InnerCanvas.defaultBackgroundColor.toARGB32(),
        ).flatten();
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

        for (final element in CanvasBackgroundPainter.getPatternElements(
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

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(pageSize.width, pageSize.height),
          build: (pw.Context context) {
            final pw.Widget baseChild;
            if (rasterBg != null) {
              baseChild = pw.Image(
                rasterBg,
                width: pageSize.width,
                height: pageSize.height,
              );
            } else if (embeddedImages.isNotEmpty) {
              baseChild = pw.Stack(
                children: [
                  pw.SizedBox(
                    width: pageSize.width,
                    height: pageSize.height,
                  ),
                  for (final (rect, memImg) in embeddedImages)
                    pw.Positioned(
                      left: rect.left,
                      top: rect.top,
                      child: pw.Image(
                        memImg,
                        width: rect.width,
                        height: rect.height,
                        fit: pw.BoxFit.fill,
                      ),
                    ),
                ],
              );
            } else {
              baseChild = pw.SizedBox(
                width: pageSize.width,
                height: pageSize.height,
              );
            }

            return pw.SizedBox(
              width: pageSize.width,
              height: pageSize.height,
              child: pw.CustomPaint(
                painter: rasterBg == null
                    ? (PdfGraphics pdfGraphics, PdfPoint size) =>
                        drawVectorBackground(pdfGraphics)
                    : null,
                foregroundPainter: (PdfGraphics pdfGraphics, PdfPoint size) {
                  final backgroundColor = PdfColor.fromInt(
                    coreInfo.backgroundColor?.toARGB32() ??
                        InnerCanvas.defaultBackgroundColor.toARGB32(),
                  ).flatten();

                  // 1. Vector Highlighter strokes first (underneath opaque ink, opacity 0.3)
                  final highlighters = page.strokes.where(
                    (s) => s.toolId == .highlighter,
                  );
                  if (highlighters.isNotEmpty) {
                    pdfGraphics.saveContext();
                    pdfGraphics.setGraphicState(
                      const PdfGraphicState(fillOpacity: 0.3),
                    );
                    for (final stroke in highlighters) {
                      final hlColor = PdfColor.fromInt(
                        stroke.color.withValues(alpha: 1.0).toARGB32(),
                      );
                      final svgPath = stroke.toSvgPath();
                      if (svgPath.isEmpty) continue;
                      pdfGraphics.drawShape(svgPath);
                      pdfGraphics.setFillColor(hlColor);
                      pdfGraphics.fillPath();
                    }
                    pdfGraphics.restoreContext();
                  }

                  // 2. Opaque vector strokes (fountain pen, ballpoint, shape pen)
                  final strokes = page.strokes.where(
                    (stroke) =>
                        stroke.toolId != .highlighter &&
                        !shouldRasterizeStroke(stroke),
                  );
                  for (final stroke in strokes) {
                    final strokeColor = PdfColor.fromInt(
                      stroke.color.toARGB32(),
                    ).flatten(background: backgroundColor);

                    /// Whether we need to fill the shape, or draw its stroke
                    final bool shouldFillShape;
                    if (stroke is CircleStroke) {
                      shouldFillShape = false;
                      pdfGraphics.setLineCap(PdfLineCap.round);
                      pdfGraphics.setLineJoin(PdfLineJoin.round);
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
                      if (stroke.hasSquareCaps) {
                        pdfGraphics.setLineCap(PdfLineCap.square);
                        pdfGraphics.setLineJoin(PdfLineJoin.miter);
                        pdfGraphics.drawRect(
                          stroke.rect.left,
                          pageSize.height - stroke.rect.bottom,
                          stroke.rect.width,
                          stroke.rect.height,
                        );
                      } else {
                        pdfGraphics.setLineCap(PdfLineCap.round);
                        pdfGraphics.setLineJoin(PdfLineJoin.round);
                        pdfGraphics.drawRRect(
                          stroke.rect.left,
                          pageSize.height - stroke.rect.bottom,
                          stroke.rect.width,
                          stroke.rect.height,
                          strokeSize / 4,
                          strokeSize / 4,
                        );
                      }
                    } else if (stroke.isVectorShapeStroke) {
                      shouldFillShape = false;
                      pdfGraphics.setMiterLimit(EditableShape.defaultMiterLimit);
                      pdfGraphics.setLineCap(
                        stroke.hasSquareCaps
                            ? PdfLineCap.square
                            : PdfLineCap.round,
                      );
                      final join = stroke.vectorPolylineJoin;
                      pdfGraphics.setLineJoin(
                        join == StrokeJoin.bevel
                            ? PdfLineJoin.bevel
                            : (join == StrokeJoin.miter
                                  ? PdfLineJoin.miter
                                  : PdfLineJoin.round),
                      );
                      final arrow = stroke.vectorArrowGeometry;
                      if (arrow != null) {
                        final head = Stroke.computeCanonicalArrowWings(
                          arrow.start,
                          arrow.tip,
                          strokeWidth: stroke.options.size,
                        );
                        pdfGraphics.setStrokeColor(strokeColor);
                        pdfGraphics.setLineWidth(stroke.options.size);
                        pdfGraphics.setLineCap(PdfLineCap.butt);
                        pdfGraphics.drawLine(
                          arrow.start.dx,
                          pageSize.height - arrow.start.dy,
                          arrow.tip.dx,
                          pageSize.height - arrow.tip.dy,
                        );
                        pdfGraphics.strokePath();
                        pdfGraphics.setLineCap(PdfLineCap.round);
                        pdfGraphics.setLineJoin(PdfLineJoin.miter);
                        pdfGraphics.setMiterLimit(4.0);
                        pdfGraphics.moveTo(
                          head.wing1.dx,
                          pageSize.height - head.wing1.dy,
                        );
                        pdfGraphics.lineTo(
                          arrow.tip.dx,
                          pageSize.height - arrow.tip.dy,
                        );
                        pdfGraphics.lineTo(
                          head.wing2.dx,
                          pageSize.height - head.wing2.dy,
                        );
                      } else {
                        final pts = stroke.rawCenterPoints;
                        if (pts.length < 2) continue;
                        pdfGraphics.moveTo(
                          pts.first.dx,
                          pageSize.height - pts.first.dy,
                        );
                        for (int i = 1; i < pts.length; i++) {
                          pdfGraphics.lineTo(
                            pts[i].dx,
                            pageSize.height - pts[i].dy,
                          );
                        }
                      }
                    } else {
                      shouldFillShape = true;
                      final svgPath = stroke.toSvgPath();
                      if (svgPath.isEmpty) continue;
                      pdfGraphics.drawShape(svgPath);
                    }

                    if (shouldFillShape) {
                      pdfGraphics.setFillColor(strokeColor);
                      pdfGraphics.fillPath();
                    } else {
                      pdfGraphics.setStrokeColor(strokeColor);
                      pdfGraphics.setLineWidth(stroke.options.size);
                      pdfGraphics.strokePath();
                    }
                  }

                  // 3. Editable shapes as crisp vectors on top
                  for (final shape in page.editableShapesController.shapes) {
                    final shapeColor = PdfColor.fromInt(
                      shape.color.toARGB32(),
                    ).flatten(background: backgroundColor);
                    pdfGraphics.setStrokeColor(shapeColor);
                    pdfGraphics.setLineWidth(shape.strokeWidth);
                    pdfGraphics.setMiterLimit(EditableShape.defaultMiterLimit);
                    pdfGraphics.setLineCap(
                      shape.squareCaps ? PdfLineCap.square : PdfLineCap.round,
                    );
                    pdfGraphics.setLineJoin(
                      shape.squareCaps ? PdfLineJoin.miter : PdfLineJoin.round,
                    );
                    if (shape is EditableLine) {
                      if (shape.isArrow) {
                        // Same unified geometry as on screen: full-width shaft
                        // with butt join (squareCaps only at tail) welded into
                        // a mitered V-head, one piece.
                        final g = shape.arrowGeometry!;
                        final shaftStart = shape.squareCaps
                            ? g.tail - g.unit * g.halfWidth
                            : g.tail;
                        pdfGraphics.setLineCap(PdfLineCap.butt);
                        pdfGraphics.setLineJoin(PdfLineJoin.miter);
                        pdfGraphics.setMiterLimit(4.0);
                        if (!shape.squareCaps) {
                          pdfGraphics.setFillColor(shapeColor);
                          pdfGraphics.drawEllipse(
                            g.tail.dx,
                            pageSize.height - g.tail.dy,
                            g.halfWidth,
                            g.halfWidth,
                          );
                          pdfGraphics.fillPath();
                        }
                        pdfGraphics.drawLine(
                          shaftStart.dx,
                          pageSize.height - shaftStart.dy,
                          g.join.dx,
                          pageSize.height - g.join.dy,
                        );
                        pdfGraphics.strokePath();
                        final taper = g.taperPolygon;
                        pdfGraphics.moveTo(
                            taper[0].dx, pageSize.height - taper[0].dy);
                        pdfGraphics.lineTo(
                            g.tip.dx, pageSize.height - g.tip.dy);
                        pdfGraphics.lineTo(
                            taper[2].dx, pageSize.height - taper[2].dy);
                        pdfGraphics.closePath();
                        pdfGraphics.setFillColor(shapeColor);
                        pdfGraphics.fillPath();
                        pdfGraphics.setLineCap(shape.squareCaps
                            ? PdfLineCap.square
                            : PdfLineCap.round);
                        pdfGraphics.moveTo(
                            g.wing1.dx, pageSize.height - g.wing1.dy);
                        pdfGraphics.lineTo(
                            g.tip.dx, pageSize.height - g.tip.dy);
                        pdfGraphics.lineTo(
                            g.wing2.dx, pageSize.height - g.wing2.dy);
                        pdfGraphics.strokePath();
                      } else {
                        var lineEnd = shape.end;
                        if (shape.linkId != null &&
                            !shape.linkId!.startsWith('table_') &&
                            shape.squareCaps) {
                          final d = shape.end - shape.start;
                          final len = d.distance;
                          if (len > 1e-6) {
                            final u = d / len;
                            final retract =
                                math.min(shape.strokeWidth * 0.55, len * 0.4);
                            lineEnd = shape.end - u * retract;
                          }
                        }
                        pdfGraphics.drawLine(
                          shape.start.dx,
                          pageSize.height - shape.start.dy,
                          lineEnd.dx,
                          pageSize.height - lineEnd.dy,
                        );
                        pdfGraphics.strokePath();
                      }
                    } else if (shape is EditableRect) {
                      final corners = shape.handles;
                      pdfGraphics.moveTo(
                          corners.first.dx, pageSize.height - corners.first.dy);
                      for (final c in corners.skip(1)) {
                        pdfGraphics.lineTo(c.dx, pageSize.height - c.dy);
                      }
                      pdfGraphics.closePath();
                      pdfGraphics.strokePath();
                    } else if (shape is EditableOval) {
                      if (shape.rotation == 0) {
                        pdfGraphics.drawEllipse(
                          shape.rect.center.dx,
                          pageSize.height - shape.rect.center.dy,
                          shape.rect.width * 0.5,
                          shape.rect.height * 0.5,
                          clockwise: false,
                        );
                        pdfGraphics.strokePath();
                      } else {
                        final pts = shape.samplePerimeterPoints(segments: 48);
                        pdfGraphics.moveTo(
                            pts.first.dx, pageSize.height - pts.first.dy);
                        for (final q in pts.skip(1)) {
                          pdfGraphics.lineTo(q.dx, pageSize.height - q.dy);
                        }
                        pdfGraphics.closePath();
                        pdfGraphics.strokePath();
                      }
                    } else if (shape is EditableChevron) {
                      final join = EditableShape.resolveVertexJoin(
                        shape.arm1,
                        shape.tip,
                        shape.arm2,
                        shape.squareCaps,
                      );
                      pdfGraphics.setLineJoin(
                        join == StrokeJoin.bevel
                            ? PdfLineJoin.bevel
                            : (join == StrokeJoin.miter
                                  ? PdfLineJoin.miter
                                  : PdfLineJoin.round),
                      );
                      pdfGraphics.moveTo(
                        shape.arm1.dx,
                        pageSize.height - shape.arm1.dy,
                      );
                      pdfGraphics.lineTo(
                        shape.tip.dx,
                        pageSize.height - shape.tip.dy,
                      );
                      pdfGraphics.lineTo(
                        shape.arm2.dx,
                        pageSize.height - shape.arm2.dy,
                      );
                      pdfGraphics.strokePath();
                    } else if (shape is EditableCurveShape) {
                      final pts = shape.samplePoints();
                      if (pts.length >= 2) {
                        pdfGraphics.moveTo(
                          pts.first.dx,
                          pageSize.height - pts.first.dy,
                        );
                        for (int i = 1; i < pts.length; i++) {
                          pdfGraphics.lineTo(
                            pts[i].dx,
                            pageSize.height - pts[i].dy,
                          );
                        }
                        pdfGraphics.strokePath();
                      }
                    } else if (shape is EditableDelimiter) {
                      // Same sampled polyline as on screen: bracket
                      // corners stay exact 90 degrees (miter), brace
                      // peak and paren belly stay smooth (round).
                      pdfGraphics.setLineJoin(shape.hasSharpCorners
                          ? PdfLineJoin.miter
                          : PdfLineJoin.round);
                      final pts = shape.samplePoints();
                      if (pts.length >= 2) {
                        pdfGraphics.moveTo(
                          pts.first.dx,
                          pageSize.height - pts.first.dy,
                        );
                        for (int i = 1; i < pts.length; i++) {
                          pdfGraphics.lineTo(
                            pts[i].dx,
                            pageSize.height - pts[i].dy,
                          );
                        }
                        pdfGraphics.strokePath();
                      }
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
                child: baseChild,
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

    try {
      await Future.wait(imagesToLoad.map((image) => image.loadIn()))
          .timeout(const Duration(seconds: 10), onTimeout: () => const []);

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

  /// Renders [pageIndex] (including strokes, editable shapes, images and text)
  /// to PNG-encoded bytes (`image/png`) and disposes the intermediate image.
  static Future<Uint8List?> exportPageAsPngBytes({
    required EditorCoreInfo coreInfo,
    required int pageIndex,
    double maxRasterizableSize = 3000.0,
  }) async {
    if (pageIndex < 0 || pageIndex >= coreInfo.pages.length) return null;
    final page = coreInfo.pages[pageIndex];
    final targetPixelRatio = (maxRasterizableSize / page.size.longestSide)
        .clamp(1.0, 2.5);
    final image = await screenshotPage(
      coreInfo: coreInfo,
      pageIndex: pageIndex,
      rasterizeAllStrokes: true,
      pixelRatio: targetPixelRatio,
    );
    try {
      final pngBytes = await image.toByteData(format: ui.ImageByteFormat.png);
      return pngBytes?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  /// Computes safe output pixel dimensions and unified scale for vertically
  /// stitching [pageSizes] into a single PNG without exceeding [maxWidth] or
  /// [maxTotalHeight] (protecting 4 GB RAM devices on long notebooks).
  @visibleForTesting
  static ({int width, int height, double scale}) computeStitchedDimensions(
    List<Size> pageSizes, {
    double maxWidth = 2000.0,
    double maxTotalHeight = 8192.0,
    double pageGap = 0.0,
  }) {
    if (pageSizes.isEmpty) return (width: 0, height: 0, scale: 1.0);
    var rawMaxWidth = 0.0;
    var rawTotalHeight = 0.0;
    for (final s in pageSizes) {
      if (s.width > rawMaxWidth) rawMaxWidth = s.width;
      rawTotalHeight += s.height;
    }
    if (pageSizes.length > 1 && pageGap > 0) {
      rawTotalHeight += pageGap * (pageSizes.length - 1);
    }
    if (rawMaxWidth <= 0 || rawTotalHeight <= 0) {
      return (width: 0, height: 0, scale: 1.0);
    }
    final scale = math
        .min(maxWidth / rawMaxWidth, maxTotalHeight / rawTotalHeight)
        .clamp(0.25, 2.0);
    final width = math.max(1, (rawMaxWidth * scale).round());
    final height = math.max(1, (rawTotalHeight * scale).round());
    return (width: width, height: height, scale: scale);
  }

  /// Renders [pageIndices] one page at a time onto a single vertical canvas,
  /// immediately disposing each page's [ui.Image] after drawing so peak RAM
  /// stays bounded, and encodes the combined result as PNG bytes.
  static Future<Uint8List?> exportPagesAsStitchedPngBytes({
    required EditorCoreInfo coreInfo,
    required List<int> pageIndices,
    double maxWidth = 2000.0,
    double maxTotalHeight = 8192.0,
    double pageGap = 0.0,
  }) async {
    final validIndices = <int>[
      for (final idx in pageIndices)
        if (idx >= 0 && idx < coreInfo.pages.length) idx,
    ];
    if (validIndices.isEmpty) return null;
    if (validIndices.length == 1) {
      return await exportPageAsPngBytes(
        coreInfo: coreInfo,
        pageIndex: validIndices.first,
        maxRasterizableSize: maxWidth,
      );
    }

    final pageSizes = [
      for (final idx in validIndices) coreInfo.pages[idx].size,
    ];
    final dims = computeStitchedDimensions(
      pageSizes,
      maxWidth: maxWidth,
      maxTotalHeight: maxTotalHeight,
      pageGap: pageGap,
    );
    if (dims.width <= 0 || dims.height <= 0) return null;

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, dims.width.toDouble(), dims.height.toDouble()),
      ui.Paint()..color = const Color(0xFFFFFFFF),
    );

    final drawPaint = ui.Paint()
      ..filterQuality = FilterQuality.medium
      ..isAntiAlias = true;
    var yOffset = 0.0;
    for (final idx in validIndices) {
      final page = coreInfo.pages[idx];
      final drawW = page.size.width * dims.scale;
      final drawH = page.size.height * dims.scale;
      final dx = (dims.width - drawW) * 0.5;
      final pageImg = await screenshotPage(
        coreInfo: coreInfo,
        pageIndex: idx,
        rasterizeAllStrokes: true,
        pixelRatio: dims.scale,
      );
      try {
        canvas.drawImageRect(
          pageImg,
          Rect.fromLTWH(
            0,
            0,
            pageImg.width.toDouble(),
            pageImg.height.toDouble(),
          ),
          Rect.fromLTWH(dx, yOffset, drawW, drawH),
          drawPaint,
        );
      } finally {
        pageImg.dispose();
      }
      yOffset += drawH + pageGap * dims.scale;
    }

    final picture = recorder.endRecording();
    ui.Image? stitched;
    try {
      stitched = await picture.toImage(dims.width, dims.height);
      final byteData = await stitched.toByteData(
        format: ui.ImageByteFormat.png,
      );
      return byteData?.buffer.asUint8List();
    } finally {
      stitched?.dispose();
      picture.dispose();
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
