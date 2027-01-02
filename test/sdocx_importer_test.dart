import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bson/bson.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/data/editor/editor_core_info.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/data/editor/sdocx_importer.dart';
import 'package:saber/data/editor/sdocx_reader.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/tools/highlighter.dart';
import 'package:saber/i18n/evoru_extra_strings.dart';
import 'package:saber/i18n/strings.g.dart';
import 'package:sbn/tool_id.dart';

/// Minimal valid 1x1 transparent PNG.
final _kSamplePng = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

/// Little-endian binary builder for synthetic `.sdocx` fixtures (no personal files).
class _ByteSink {
  final _out = BytesBuilder(copy: false);

  int get length => _out.length;

  void u8(int v) => _out.addByte(v & 0xFF);

  void u16(int v) {
    final bd = ByteData(2)..setUint16(0, v & 0xFFFF, Endian.little);
    _out.add(bd.buffer.asUint8List());
  }

  void i16(int v) {
    final bd = ByteData(2)..setInt16(0, v, Endian.little);
    _out.add(bd.buffer.asUint8List());
  }

  void i32(int v) {
    final bd = ByteData(4)..setInt32(0, v, Endian.little);
    _out.add(bd.buffer.asUint8List());
  }

  void f32(double v) {
    final bd = ByteData(4)..setFloat32(0, v, Endian.little);
    _out.add(bd.buffer.asUint8List());
  }

  void f64(double v) {
    final bd = ByteData(8)..setFloat64(0, v, Endian.little);
    _out.add(bd.buffer.asUint8List());
  }

  void zeros(int count) => _out.add(Uint8List(count));

  void bytes(Uint8List data) => _out.add(data);

  void utf16(String s) {
    u16(s.length);
    for (final unit in s.codeUnits) {
      u16(unit);
    }
  }

  Uint8List toBytes() => _out.toBytes();
}

int _encodeSignedMagnitude(int value) {
  if (value < 0) {
    return 0x8000 | ((-value) & 0x7FFF);
  }
  return value & 0x7FFF;
}

Uint8List _buildType7TextFrame(String text) {
  final payload = _ByteSink()
    ..i32(4 + text.length * 2) // payload size
    ..i32(text.length);
  for (final unit in text.codeUnits) {
    payload.u16(unit);
  }
  final payloadBytes = payload.toBytes();

  // Frame header: size(4) + type(2) + flex(4) + propLen(1)+prop(1) + fieldLen(1)+field(1) = 14
  const flex = 14;
  final totalSize = flex + payloadBytes.length;
  final frame = _ByteSink()
    ..i32(totalSize)
    ..i16(7) // frameType == 7
    ..i32(flex)
    ..u8(1)
    ..u8(0)
    ..u8(1)
    ..u8(1) // bit 0 set -> has text
    ..bytes(payloadBytes);
  return frame.toBytes();
}

Uint8List _buildNoteFile({
  required String noteId,
  required String title,
  required Map<int, String> penNames,
}) {
  final titleFrame = title.isNotEmpty ? _buildType7TextFrame(title) : Uint8List(0);

  // Build fixed section after flexOffset(4)
  final body = _ByteSink()
    ..u8(1)
    ..u8(0) // propMask = 0
    ..u8(2)
    ..u8(0x00)
    ..u8(0x04) // fieldMask = 1 << 10 (0x0400 -> bit 10 string table)
    ..i32(4000) // version
    ..utf16(noteId)
    ..zeros(40) // fixed metadata fields
    ..i32(titleFrame.length)
    ..bytes(titleFrame);

  final bodyBytes = body.toBytes();
  final flexOffset = 4 + bodyBytes.length;

  final strTable = _ByteSink()
    ..i32(0) // header
    ..u16(penNames.length);
  for (final entry in penNames.entries) {
    strTable
      ..i32(entry.key)
      ..utf16(entry.value);
  }

  final out = _ByteSink()
    ..i32(flexOffset)
    ..bytes(bodyBytes)
    ..bytes(strTable.toBytes());
  return out.toBytes();
}

Uint8List _buildPageIdInfo(List<String> pageIds) {
  final s = _ByteSink()
    ..zeros(32)
    ..u16(pageIds.length);
  for (final id in pageIds) {
    s
      ..utf16(id)
      ..zeros(32);
  }
  return s.toBytes();
}

Uint8List _buildStrokePayload({
  required List<({double x, double y, double pressure, int t})> points,
  required int argb,
  required double width,
  required int penId,
  bool compressed = true,
}) {
  final pts = _ByteSink();
  if (compressed) {
    pts
      ..f64(points.first.x)
      ..f64(points.first.y);
    for (var i = 1; i < points.length; i++) {
      final dx = ((points[i].x - points[i - 1].x) * 32.0).round();
      final dy = ((points[i].y - points[i - 1].y) * 32.0).round();
      pts
        ..u16(_encodeSignedMagnitude(dx))
        ..u16(_encodeSignedMagnitude(dy));
    }
    pts.f32(points.first.pressure);
    for (var i = 1; i < points.length; i++) {
      final dp = ((points[i].pressure - points[i - 1].pressure) * 4096.0).round();
      pts.u16(_encodeSignedMagnitude(dp));
    }
    pts.i32(points.first.t);
    for (var i = 1; i < points.length; i++) {
      pts.u16((points[i].t - points[i - 1].t).clamp(0, 65535));
    }
  } else {
    for (final p in points) {
      pts
        ..f64(p.x)
        ..f64(p.y);
    }
    for (final p in points) {
      pts.f32(p.pressure);
    }
    for (final p in points) {
      pts.i32(p.t);
    }
  }

  final ptsBytes = pts.toBytes();
  // Frame header: frameSize(4) + type(2)=1 + flexOffset(4) + props(1+1) + fields(1+1) + n(2) = 16
  const headerLen = 16;
  final flexOffset = headerLen + ptsBytes.length;

  // fields: bit 2 (color) | bit 3 (size) | bit 7 (penId) => 0x8C
  final style = _ByteSink()
    ..i32(argb)
    ..f32(width)
    ..i32(penId);
  final styleBytes = style.toBytes();

  final frameSize = flexOffset + styleBytes.length;
  final frame = _ByteSink()
    ..i32(frameSize)
    ..i16(1)
    ..i32(flexOffset)
    ..u8(1)
    ..u8(compressed ? 1 : 0)
    ..u8(1)
    ..u8(0x8C)
    ..u16(points.length)
    ..bytes(ptsBytes)
    ..bytes(styleBytes);

  // Object payload: baseSize(4) + frame + trailing 32-byte hash
  final out = _ByteSink()
    ..i32(4) // baseSize
    ..bytes(frame.toBytes())
    ..zeros(32);
  return out.toBytes();
}

Uint8List _buildPageFile({
  required int width,
  required int height,
  List<Uint8List> strokePayloads = const [],
  List<String> textBlocks = const [],
}) {
  // Header: layerOffset(4) + flexOffset(4) + propLen(1) + fieldLen(1) + orient(4) + w(4) + h(4) = 22
  const layerOffset = 22;
  final out = _ByteSink()
    ..i32(layerOffset)
    ..i32(0)
    ..u8(0)
    ..u8(0)
    ..i32(0)
    ..i32(width)
    ..i32(height);

  // Layers section at layerOffset
  out
    ..u16(1) // layerCount
    ..u16(0); // currentLayerIdx

  // Single layer: relOffset(4) = 4, objectCount(4), objects..., layerHash(32)
  final totalObjects = strokePayloads.length + textBlocks.length;
  out
    ..i32(4)
    ..i32(totalObjects);

  for (final payload in strokePayloads) {
    out
      ..u8(1) // stroke object
      ..u16(0) // children
      ..i32(payload.length)
      ..bytes(payload);
  }

  for (final text in textBlocks) {
    final frame = _buildType7TextFrame(text);
    final payload = _ByteSink()
      ..bytes(frame)
      ..zeros(32);
    final bytes = payload.toBytes();
    out
      ..u8(7) // type 7 text object
      ..u16(0)
      ..i32(bytes.length)
      ..bytes(bytes);
  }

  out.zeros(32); // layer hash
  return out.toBytes();
}

Uint8List _buildSyntheticSdocx({
  String noteId = 'note-uuid-1',
  String title = 'Biology Notes',
  required Map<int, String> penNames,
  required List<({String id, Uint8List bytes})> pages,
  Map<String, Uint8List> extraEntries = const {},
}) {
  final archive = Archive();
  final noteBytes = _buildNoteFile(
    noteId: noteId,
    title: title,
    penNames: penNames,
  );
  archive.addFile(ArchiveFile('note.note', noteBytes.length, noteBytes));

  final orderBytes = _buildPageIdInfo([for (final p in pages) p.id]);
  archive.addFile(
    ArchiveFile('pageIdInfo.dat', orderBytes.length, orderBytes),
  );

  for (final p in pages) {
    archive.addFile(ArchiveFile('${p.id}.page', p.bytes.length, p.bytes));
  }
  for (final entry in extraEntries.entries) {
    archive.addFile(
      ArchiveFile(entry.key, entry.value.length, entry.value),
    );
  }

  return Uint8List.fromList(ZipEncoder().encode(archive));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  FlavorConfig.setup();

  late Directory tempDocsDir;
  setUpAll(() async {
    tempDocsDir = await Directory.systemTemp.createTemp('evoru_sdocx_test_');
    FileManager.documentsDirectory = tempDocsDir.path;
  });
  tearDownAll(() async {
    if (tempDocsDir.existsSync()) {
      await tempDocsDir.delete(recursive: true);
    }
  });

  group('SdocxReader & SdocxImporter', () {
    test('parses multi-page strokes, 1440->1000 scaling, pens, highlighter alpha, text & media', () {
      final penNames = <int, String>{
        0: 'com.samsung.android.sdk.pen.pen.preload.FountainPen',
        1: 'com.samsung.android.sdk.pen.pen.preload.Marker',
        2: 'com.samsung.android.sdk.pen.pen.preload.Pencil',
        3: 'com.samsung.android.sdk.pen.pen.preload.BallpointPen',
      };

      // Page 0: compressed FountainPen with negative deltas + Marker highlighter + type 7 text
      final fountainPayload = _buildStrokePayload(
        points: const [
          (x: 144.0, y: 288.0, pressure: 0.5, t: 1000),
          (x: 288.0, y: 144.0, pressure: 0.75, t: 1016),
          (x: 72.0, y: 432.0, pressure: 0.25, t: 1032),
        ],
        argb: 0xFF1447FF,
        width: 14.4,
        penId: 0,
        compressed: true,
      );
      final highlighterPayload = _buildStrokePayload(
        points: const [
          (x: 144.0, y: 500.0, pressure: 1.0, t: 2000),
          (x: 720.0, y: 500.0, pressure: 1.0, t: 2020),
        ],
        // Opaque yellow in Samsung Notes should become translucent in Evoru
        argb: 0xFFFFEB3B,
        width: 43.2,
        penId: 1,
        compressed: true,
      );

      // Page 1: uncompressed Pencil + BallpointPen
      final pencilPayload = _buildStrokePayload(
        points: const [
          (x: 360.0, y: 360.0, pressure: 0.4, t: 3000),
          (x: 720.0, y: 720.0, pressure: 0.8, t: 3020),
        ],
        argb: 0xFF333333,
        width: 7.2,
        penId: 2,
        compressed: false,
      );
      final ballpointPayload = _buildStrokePayload(
        points: const [
          (x: 100.0, y: 100.0, pressure: 0.6, t: 4000),
          (x: 500.0, y: 100.0, pressure: 0.6, t: 4020),
        ],
        argb: 0xFFD32F2F,
        width: 5.76,
        penId: 3,
        compressed: false,
      );

      final sdocxBytes = _buildSyntheticSdocx(
        title: 'Quantum Mechanics',
        penNames: penNames,
        pages: [
          (
            id: 'page-a',
            bytes: _buildPageFile(
              width: 1440,
              height: 2016,
              strokePayloads: [fountainPayload, highlighterPayload],
              textBlocks: const ['Chapter 1: Wave Functions'],
            ),
          ),
          (
            id: 'page-b',
            bytes: _buildPageFile(
              width: 1440,
              height: 2016,
              strokePayloads: [pencilPayload, ballpointPayload],
            ),
          ),
        ],
        extraEntries: {
          'media/mediaInfo.dat': Uint8List.fromList([1, 2, 3, 4]),
          'media/0@page_0000001.spi': Uint8List.fromList([9, 8, 7, 6, 5, 4, 3, 2]),
          'media/diagram_page_1.png': _kSamplePng,
        },
      );

      final doc = SdocxReader.parse(sdocxBytes);
      expect(doc.title, 'Quantum Mechanics');
      expect(doc.pages.length, 2);
      expect(doc.totalStrokes, 4);
      expect(doc.totalTextBlocks, 1);
      // Only the valid PNG is rescued; .spi and mediaInfo.dat are skipped cleanly.
      expect(doc.mediaAssets.length, 1);
      expect(doc.mediaAssets.first.extension, '.png');

      // Verify signed-magnitude negative deltas decoded accurately on page 0 stroke 0
      final rawFountain = doc.pages[0].strokes[0];
      expect(rawFountain.points[0].x, closeTo(144.0, 0.05));
      expect(rawFountain.points[1].y, closeTo(144.0, 0.05)); // negative dy
      expect(rawFountain.points[2].x, closeTo(72.0, 0.05)); // negative dx
      expect(rawFountain.points[2].pressure, closeTo(0.25, 0.005));

      // Convert to native Evoru EditorCoreInfo
      final core = SdocxImporter.toEditorCoreInfo(
        doc,
        filePath: '/quantum_mechanics',
      );
      addTearDown(core.dispose);

      expect(core.pages.length, 2);
      expect(core.pages[0].size.width, closeTo(EditorPage.defaultWidth, 0.01));
      expect(core.pages[0].size.height, closeTo(1400.0, 0.5));

      // Page 0 strokes: highlighter sorted below fountainPen
      final p0Strokes = core.pages[0].strokes;
      expect(p0Strokes.length, 2);
      final hl = p0Strokes.firstWhere((s) => s.toolId == ToolId.highlighter);
      final fp = p0Strokes.firstWhere((s) => s.toolId == ToolId.fountainPen);

      // Highlighter translucency + scaling 1440 -> 1000
      expect((hl.color.a * 255).round(), Highlighter.alpha);
      expect(hl.pressureEnabled, isFalse);
      expect(hl.options.size, closeTo(30.0, 0.1)); // 43.2 * (1000/1440) = 30.0
      expect(hl.points[0].x, closeTo(100.0, 0.1)); // 144 * (1000/1440) = 100.0
      expect(hl.points[1].x, closeTo(500.0, 0.1)); // 720 * (1000/1440) = 500.0

      // Fountain pen color, width & coordinates
      expect(fp.color.toARGB32(), 0xFF1447FF);
      expect(fp.options.size, closeTo(10.0, 0.1)); // 14.4 * (1000/1440) = 10.0
      expect(fp.points[0].x, closeTo(100.0, 0.1));
      expect(fp.points[0].y, closeTo(200.0, 0.1));
      expect(fp.points[2].x, closeTo(50.0, 0.1));

      // Type 7 text fallback lands in Quill layer
      expect(
        core.pages[0].quill.controller.document.toPlainText().trim(),
        'Chapter 1: Wave Functions',
      );

      // Rescued PNG attached to page 0
      expect(core.pages[0].images.length, 1);
      expect(core.pages[0].images.first, isA<PngEditorImage>());

      // Page 1 pen types: pencil + ballpointPen
      final p1ToolIds = core.pages[1].strokes.map((s) => s.toolId).toSet();
      expect(p1ToolIds, containsAll([ToolId.pencil, ToolId.ballpointPen]));

      // Verify .sbn2 (sbnVersion == 19) binary roundtrip
      final (bsonBytes, assets) = core.saveToBinary(currentPageIndex: 0);
      expect(assets.length, 1);
      final decodedMap = BsonCodec.deserialize(BsonBinary.from(bsonBytes));
      expect(decodedMap['v'], EditorCoreInfo.sbnVersion);
      expect(EditorCoreInfo.sbnVersion, 19);
      expect((decodedMap['z'] as List).length, 2);

      final reloaded = EditorCoreInfo.fromJson(
        decodedMap,
        filePath: '/quantum_mechanics',
        onlyFirstPage: false,
      );
      addTearDown(reloaded.dispose);
      // EditorCoreInfo.fromJson appends 1 trailing blank page when the last page is non-empty.
      expect(reloaded.pages.length, 3);
      expect(reloaded.pages[0].strokes.length, 2);
      expect(reloaded.pages[1].strokes.length, 2);
      expect(reloaded.pages[2].isEmpty, isTrue);
      expect(
        reloaded.pages[0].quill.controller.document.toPlainText().trim(),
        'Chapter 1: Wave Functions',
      );
    });

    test('places PDF pages as backgroundImage and OBJ type=3 images on their exact pages', () {
      Uint8List buildPageWithPdfAndImage({
        required int width,
        required int height,
        required int? pdfMediaId,
        required int? pdfPageIndex,
        List<({int mediaId, double l, double t, double r, double b})> images =
            const [],
      }) {
        final flex = _ByteSink()
          ..zeros(32) // bit 0: content bbox
          ..i32(0xFFFCFCFC) // bit 5: bg color
          ..i32(width); // bit 6: page width
        var fieldMask = 0x61; // bits 0, 5, 6
        if (pdfMediaId != null && pdfPageIndex != null) {
          fieldMask |= 0x100; // bit 8: PDF background ref
          flex
            ..i32(1)
            ..u16(pdfMediaId)
            ..i32(pdfPageIndex)
            ..zeros(16);
        }
        final flexBytes = flex.toBytes();

        final header = _ByteSink();
        const headerFixedLen = 4 + 4 + 1 + 1 + 1 + 2 + 4 + 4 + 4; // 25 bytes
        const flexOffset = headerFixedLen;
        final layerOffset = flexOffset + flexBytes.length;

        header
          ..i32(layerOffset)
          ..i32(flexOffset)
          ..u8(1)
          ..u8(0)
          ..u8(2)
          ..u8(fieldMask & 0xFF)
          ..u8((fieldMask >> 8) & 0xFF)
          ..i32(0)
          ..i32(width)
          ..i32(height)
          ..bytes(flexBytes);

        // Layers
        header
          ..u16(1)
          ..u16(0)
          ..i32(4)
          ..i32(images.length);

        for (final img in images) {
          // Base section: baseSize(4) + 64 bytes header/uuid/ts + 32 bytes rect(l,t,r,b) + 22 bytes tail = 122
          const baseSize = 122;
          final base = _ByteSink()
            ..i32(baseSize)
            ..zeros(64)
            ..f64(img.l)
            ..f64(img.t)
            ..f64(img.r)
            ..f64(img.b)
            ..zeros(22);

          // frameType == 7 with mediaId at flex + 6
          final frame = _ByteSink()
            ..i32(28) // fSize
            ..i16(7) // fType
            ..i32(12) // fFlex
            ..u8(1)
            ..u8(0)
            ..i32(12) // flex payload header
            ..u16(2)
            ..u16(img.mediaId)
            ..zeros(8);

          final payload = _ByteSink()
            ..bytes(base.toBytes())
            ..bytes(frame.toBytes())
            ..zeros(32); // trailing hash
          final payloadBytes = payload.toBytes();

          header
            ..u8(3) // OBJ type=3 (image)
            ..u16(0)
            ..i32(payloadBytes.length)
            ..bytes(payloadBytes);
        }

        header.zeros(32); // layer hash
        return header.toBytes();
      }

      final fakePdf = Uint8List.fromList('%PDF-1.4\n%%EOF\n'.codeUnits);
      final sdocxBytes = _buildSyntheticSdocx(
        title: 'PDF + Images',
        penNames: const {},
        pages: [
          (
            id: 'p0',
            bytes: buildPageWithPdfAndImage(
              width: 1000,
              height: 1400,
              pdfMediaId: 0,
              pdfPageIndex: 0,
              images: const [(mediaId: 1, l: 100, t: 200, r: 400, b: 500)],
            ),
          ),
          (
            id: 'p1',
            bytes: buildPageWithPdfAndImage(
              width: 1000,
              height: 1400,
              pdfMediaId: 0,
              pdfPageIndex: 1,
            ),
          ),
          (
            id: 'p2',
            bytes: buildPageWithPdfAndImage(
              width: 1000,
              height: 1400,
              pdfMediaId: null,
              pdfPageIndex: null,
              // Reuse mediaId 1 on page 2 as well.
              images: const [(mediaId: 1, l: 500, t: 50, r: 900, b: 350)],
            ),
          ),
        ],
        extraEntries: {
          'media/0@pdf_123.pdf': fakePdf,
          'media/1@paste_456.png': _kSamplePng,
        },
      );

      final doc = SdocxReader.parse(sdocxBytes);
      expect(doc.pages.length, 3);
      expect(doc.pages[0].pdfMediaId, 0);
      expect(doc.pages[0].pdfPageIndex, 0);
      expect(doc.pages[1].pdfMediaId, 0);
      expect(doc.pages[1].pdfPageIndex, 1);
      expect(doc.pages[2].pdfMediaId, isNull);

      final core = SdocxImporter.toEditorCoreInfo(
        doc,
        filePath: '/pdf_plus_images',
      );
      addTearDown(core.dispose);

      // PDFs must be backgroundImage (never blocking foreground images).
      expect(core.pages[0].backgroundImage, isA<PdfEditorImage>());
      expect((core.pages[0].backgroundImage! as PdfEditorImage).pdfPage, 0);
      expect(core.pages[1].backgroundImage, isA<PdfEditorImage>());
      expect((core.pages[1].backgroundImage! as PdfEditorImage).pdfPage, 1);
      expect(core.pages[2].backgroundImage, isNull);

      // Images must sit on their own exact pages & rects (not piled onto page 0).
      expect(core.pages[0].images.length, 1);
      expect(core.pages[0].images.first.dstRect.left, closeTo(100, 0.5));
      expect(core.pages[0].images.first.dstRect.top, closeTo(200, 0.5));
      expect(core.pages[0].images.first.dstRect.width, closeTo(300, 0.5));
      expect(core.pages[0].images.first.dstRect.height, closeTo(300, 0.5));

      expect(core.pages[1].images, isEmpty);

      expect(core.pages[2].images.length, 1);
      expect(core.pages[2].images.first.dstRect.left, closeTo(500, 0.5));
      expect(core.pages[2].images.first.dstRect.top, closeTo(50, 0.5));
      expect(core.pages[2].images.first.dstRect.width, closeTo(400, 0.5));
      expect(core.pages[2].images.first.dstRect.height, closeTo(300, 0.5));
    });

    test('handles encrypted, non-ZIP, corrupted, and empty inputs gracefully', () {
      // Non-ZIP garbage
      expect(
        () => SdocxReader.parse(Uint8List.fromList([0x00, 0x01, 0x02, 0x03])),
        throwsA(
          isA<SdocxImportException>().having(
            (e) => e.error,
            'error',
            SdocxImportError.notSdocx,
          ),
        ),
      );

      // Non-ZIP encrypted container header
      expect(
        () => SdocxReader.parse(Uint8List.fromList('ENC_SNOTE_LOCKED'.codeUnits)),
        throwsA(
          isA<SdocxImportException>().having(
            (e) => e.error,
            'error',
            SdocxImportError.encryptedOrLocked,
          ),
        ),
      );

      // Encrypted ZIP header (general purpose bit 0 = 1)
      final encryptedZip = Uint8List.fromList([
        0x50, 0x4B, 0x03, 0x04, // PK\x03\x04
        0x14, 0x00, // version
        0x01, 0x00, // encrypted bit set!
        0x00, 0x00,
      ]);
      expect(
        () => SdocxReader.parse(encryptedZip),
        throwsA(
          isA<SdocxImportException>().having(
            (e) => e.error,
            'error',
            SdocxImportError.encryptedOrLocked,
          ),
        ),
      );

      // Corrupted ZIP (valid magic, truncated body)
      expect(
        () => SdocxReader.parse(
          Uint8List.fromList([0x50, 0x4B, 0x03, 0x04, 0x14, 0x00, 0x00, 0x00, 0xFF]),
        ),
        throwsA(
          isA<SdocxImportException>().having(
            (e) => e.error,
            'error',
            SdocxImportError.corrupted,
          ),
        ),
      );

      // Valid ZIP missing note.note
      final noNoteArchive = Archive()
        ..addFile(ArchiveFile('readme.txt', 2, [0x4F, 0x4B]));
      final noNoteBytes = Uint8List.fromList(ZipEncoder().encode(noNoteArchive));
      expect(
        () => SdocxReader.parse(noNoteBytes),
        throwsA(
          isA<SdocxImportException>().having(
            (e) => e.error,
            'error',
            SdocxImportError.notSdocx,
          ),
        ),
      );

      // Valid .sdocx with 0 pages, empty title, 0 media -> empty error
      final emptySdocx = _buildSyntheticSdocx(
        title: '',
        penNames: const {},
        pages: const [],
      );
      expect(
        () => SdocxReader.parse(emptySdocx),
        throwsA(
          isA<SdocxImportException>().having(
            (e) => e.error,
            'error',
            SdocxImportError.empty,
          ),
        ),
      );
    });

    test('EvoruExtraStrings covers every AppLocale.values for all .sdocx messages', () {
      final original = LocaleSettings.currentLocale;
      addTearDown(() => LocaleSettings.setLocaleRaw(original.languageTag));

      for (final locale in AppLocale.values) {
        LocaleSettings.setLocaleRaw(locale.languageTag);
        expect(EvoruExtraStrings.sdocxEncryptedError.trim(), isNotEmpty);
        expect(EvoruExtraStrings.sdocxNotValidError.trim(), isNotEmpty);
        expect(EvoruExtraStrings.sdocxCorruptedError.trim(), isNotEmpty);
        expect(EvoruExtraStrings.sdocxEmptyError.trim(), isNotEmpty);
        for (final err in SdocxImportError.values) {
          expect(SdocxImporter.localizedErrorMessage(err).trim(), isNotEmpty);
        }
      }
    });
  });
}
