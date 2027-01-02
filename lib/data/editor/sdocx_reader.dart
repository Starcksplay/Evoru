// Pure-Dart Samsung Notes (.sdocx) binary parser.
//
// Ported from NoteKonverter (`SdocxReader.kt` and `Bytes.kt`) by Volkan Özdamar:
// https://github.com/volkanozdamar/NoteKonverter
//
// MIT License
//
// Copyright (c) 2026 Volkan Özdamar
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Categorized failure reasons when importing a Samsung Notes `.sdocx` file.
enum SdocxImportError {
  notSdocx,
  encryptedOrLocked,
  corrupted,
  empty,
}

/// Typed exception thrown by [SdocxReader] / `SdocxImporter` so UI layers can
/// display a clear localized message instead of crashing.
class SdocxImportException implements Exception {
  const new(this.error, [this.details]);

  final SdocxImportError error;
  final String? details;

  @override
  String toString() =>
      'SdocxImportException(${error.name}${details != null ? ': $details' : ''})';
}

/// A single decoded stroke point in Samsung Notes page coordinates.
class SdocxPoint {
  const new({
    required this.x,
    required this.y,
    required this.pressure,
    required this.timestamp,
  });

  final double x;
  final double y;
  final double pressure;
  final int timestamp;
}

/// A decoded ink stroke from a Samsung Notes `.page` file.
class SdocxStroke {
  const new({
    required this.points,
    required this.argb,
    required this.width,
    required this.penName,
    this.legacyPenType = 0,
  });

  final List<SdocxPoint> points;
  final int argb;
  final double width;
  final String penName;
  final int legacyPenType;
}

/// A decoded `type == 7` text block extracted from a Samsung Notes `.page`
/// object (structured so future releases can map it to movable text boxes).
class SdocxTextBlock {
  const new({
    required this.text,
    this.pageIndex = 0,
  });

  final String text;
  final int pageIndex;
}

/// A rescued embedded media asset (image or PDF) from `media/` inside `.sdocx`.
class SdocxMediaAsset {
  const new({
    required this.name,
    required this.extension,
    required this.bytes,
    required this.isPdf,
    this.mediaId,
    this.pageIndex = 0,
  });

  final String name;
  final String extension;
  final Uint8List bytes;
  final bool isPdf;
  final int? mediaId;
  final int pageIndex;
}

/// Exact placement of an embedded image (`OBJ type=3`) on a Samsung Notes page.
class SdocxImagePlacement {
  const new({
    required this.mediaId,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final int mediaId;
  final double left;
  final double top;
  final double right;
  final double bottom;
}

/// A single parsed Samsung Notes page.
class SdocxPage {
  const new({
    required this.pageId,
    required this.width,
    required this.height,
    required this.strokes,
    required this.textBlocks,
    this.imagePlacements = const [],
    this.pdfMediaId,
    this.pdfPageIndex,
  });

  final String pageId;
  final int width;
  final int height;
  final List<SdocxStroke> strokes;
  final List<SdocxTextBlock> textBlocks;
  final List<SdocxImagePlacement> imagePlacements;
  final int? pdfMediaId;
  final int? pdfPageIndex;
}

/// Complete decoded Samsung Notes `.sdocx` document.
class SdocxDocument {
  const new({
    required this.noteId,
    required this.title,
    required this.penNames,
    required this.pages,
    required this.mediaAssets,
  });

  final String noteId;
  final String title;
  final Map<int, String> penNames;
  final List<SdocxPage> pages;
  final List<SdocxMediaAsset> mediaAssets;

  int get totalStrokes =>
      pages.fold<int>(0, (sum, p) => sum + p.strokes.length);

  int get totalTextBlocks =>
      pages.fold<int>(0, (sum, p) => sum + p.textBlocks.length);
}

/// Pure-Dart reader for Samsung Notes `.sdocx` ZIP archives.
abstract final class SdocxReader {
  /// Default Samsung Notes reference page width when a page header omits width.
  static const defaultPageWidth = 1440;
  static const defaultPageHeight = 2016;

  /// Guard limits to keep memory safe on 4 GB RAM Android tablets.
  static const maxSingleMediaBytes = 20 * 1024 * 1024; // 20 MB
  static const maxTotalMediaBytes = 48 * 1024 * 1024; // 48 MB

  static const _supportedImageExtensions = <String>{
    '.png',
    '.jpg',
    '.jpeg',
    '.webp',
    '.gif',
    '.bmp',
  };

  /// Quick magic-byte check for ZIP-based `.sdocx` containers.
  static bool looksLikeZip(Uint8List bytes) {
    if (bytes.length < 4) return false;
    return bytes[0] == 0x50 &&
        bytes[1] == 0x4B &&
        ((bytes[2] == 0x03 && bytes[3] == 0x04) ||
            (bytes[2] == 0x05 && bytes[3] == 0x06));
  }

  /// Checks whether any ZIP local header (`PK\x03\x04`) or central directory
  /// header (`PK\x01\x02`) has the encrypted general-purpose bit (bit 0) set.
  static bool hasEncryptedZipHeader(Uint8List bytes) {
    if (bytes.length < 10) return false;
    // Check first local file header immediately.
    if (bytes[0] == 0x50 &&
        bytes[1] == 0x4B &&
        bytes[2] == 0x03 &&
        bytes[3] == 0x04) {
      final flags = bytes[6] | (bytes[7] << 8);
      if ((flags & 0x0001) != 0) return true;
    }
    // Check central directory entries (PK\x01\x02) near the end of the archive.
    for (var i = 0; i <= bytes.length - 10; i++) {
      if (bytes[i] == 0x50 &&
          bytes[i + 1] == 0x4B &&
          bytes[i + 2] == 0x01 &&
          bytes[i + 3] == 0x02) {
        final flags = bytes[i + 8] | (bytes[i + 9] << 8);
        if ((flags & 0x0001) != 0) return true;
      }
    }
    return false;
  }

  /// Parses raw `.sdocx` bytes into an [SdocxDocument].
  ///
  /// Throws [SdocxImportException] on non-ZIP, encrypted/locked, corrupted,
  /// or unsupported files without crashing.
  static SdocxDocument parse(Uint8List bytes) {
    if (bytes.isEmpty || !looksLikeZip(bytes)) {
      // Samsung Notes password-locked exports can also be wrapped with a
      // non-ZIP encrypted header ("ENC" / "SNOTE" / AES container).
      if (_looksLikeLockedContainer(bytes)) {
        throw const SdocxImportException(
          SdocxImportError.encryptedOrLocked,
          'Encrypted Samsung Notes container',
        );
      }
      throw const SdocxImportException(
        SdocxImportError.notSdocx,
        'File is not a valid ZIP/.sdocx archive',
      );
    }

    if (hasEncryptedZipHeader(bytes)) {
      throw const SdocxImportException(
        SdocxImportError.encryptedOrLocked,
        'ZIP entry is password-protected',
      );
    }

    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (e) {
      final msg = e.toString().toLowerCase();
      if (msg.contains('password') || msg.contains('encrypt')) {
        throw SdocxImportException(
          SdocxImportError.encryptedOrLocked,
          e.toString(),
        );
      }
      throw SdocxImportException(SdocxImportError.corrupted, e.toString());
    }

    // `package:archive` returns an empty Archive on truncated/corrupted ZIPs
    // whose local header (`PK\x03\x04`) promises entries but lacks a valid
    // central directory.
    if (archive.files.isEmpty && bytes[2] == 0x03 && bytes[3] == 0x04) {
      throw const SdocxImportException(
        SdocxImportError.corrupted,
        'Truncated or corrupted ZIP archive',
      );
    }

    final entries = <String, Uint8List>{};
    var sawEncryptedOrLockMarker = false;

    for (final file in archive.files) {
      if (!file.isFile) continue;
      final normalizedName = file.name.replaceAll('\\', '/');
      final lower = normalizedName.toLowerCase();
      if (lower.contains('lockinfo') ||
          lower.endsWith('.enc') ||
          lower.endsWith('.locked')) {
        sawEncryptedOrLockMarker = true;
      }
      try {
        entries[normalizedName] = file.readBytes() ?? Uint8List(0);
      } catch (e) {
        final msg = e.toString().toLowerCase();
        if (msg.contains('password') || msg.contains('encrypt')) {
          throw SdocxImportException(
            SdocxImportError.encryptedOrLocked,
            e.toString(),
          );
        }
        // Ignore unreadable non-critical media entries; note.note check below
        // catches missing/corrupt core note files.
        if (normalizedName == 'note.note' || lower.endsWith('.page')) {
          throw SdocxImportException(SdocxImportError.corrupted, e.toString());
        }
      }
    }

    final noteBytes = entries['note.note'];
    if (noteBytes == null || noteBytes.isEmpty) {
      if (sawEncryptedOrLockMarker) {
        throw const SdocxImportException(
          SdocxImportError.encryptedOrLocked,
          'Password-protected Samsung Notes archive',
        );
      }
      throw const SdocxImportException(
        SdocxImportError.notSdocx,
        'Missing note.note inside archive',
      );
    }

    if (_looksLikeLockedNoteHeader(noteBytes)) {
      throw const SdocxImportException(
        SdocxImportError.encryptedOrLocked,
        'Locked note.note header',
      );
    }

    final ({String noteId, String title, Map<int, String> penNames}) noteMeta;
    try {
      noteMeta = _readNote(noteBytes);
    } catch (e) {
      if (sawEncryptedOrLockMarker) {
        throw SdocxImportException(
          SdocxImportError.encryptedOrLocked,
          e.toString(),
        );
      }
      throw SdocxImportException(SdocxImportError.corrupted, e.toString());
    }

    final pageIds = _readPageOrder(entries['pageIdInfo.dat'], entries);
    final pages = <SdocxPage>[];
    final pageIdToIndex = <String, int>{};

    for (var i = 0; i < pageIds.length; i++) {
      final pageId = pageIds[i];
      pageIdToIndex[pageId.toLowerCase()] = i;
      final pageBytes = entries['$pageId.page'];
      if (pageBytes == null || pageBytes.isEmpty) continue;
      try {
        pages.add(_readPage(pageId, i, pageBytes, noteMeta.penNames));
      } catch (_) {
        // Keep other valid pages if a single page chunk is malformed.
        pages.add(
          SdocxPage(
            pageId: pageId,
            width: defaultPageWidth,
            height: defaultPageHeight,
            strokes: const [],
            textBlocks: const [],
          ),
        );
      }
    }

    final mediaAssets = _rescueMedia(entries, pageIdToIndex, pages.length);

    if (pages.isEmpty && mediaAssets.isEmpty && noteMeta.title.trim().isEmpty) {
      throw const SdocxImportException(
        SdocxImportError.empty,
        'No pages or content found in .sdocx',
      );
    }

    return SdocxDocument(
      noteId: noteMeta.noteId,
      title: noteMeta.title,
      penNames: noteMeta.penNames,
      pages: pages,
      mediaAssets: mediaAssets,
    );
  }

  /// Decodes Samsung Notes' 16-bit signed-magnitude delta encoding.
  ///
  /// Bit 15 is the sign bit (`1` = negative); bits 0..14 hold magnitude.
  static int signedMagnitude(int word) {
    final m = word & 0x7FFF;
    return (word & 0x8000) != 0 ? -m : m;
  }

  /// Decodes a variable-length little-endian bitmask.
  static int maskValue(Uint8List bytes) {
    var v = 0;
    for (var i = bytes.length - 1; i >= 0; i--) {
      v = (v << 8) | bytes[i];
    }
    return v;
  }

  static bool _looksLikeLockedContainer(Uint8List bytes) {
    if (bytes.length < 8) return false;
    // Samsung locked notes may begin with ASCII "ENC" or "LOCK" or "SNOTEENC".
    final prefix = String.fromCharCodes(
      bytes.sublist(0, bytes.length < 16 ? bytes.length : 16),
    ).toUpperCase();
    return prefix.startsWith('ENC') ||
        prefix.startsWith('LOCK') ||
        prefix.contains('ENCRYPT') ||
        prefix.contains('AES');
  }

  static bool _looksLikeLockedNoteHeader(Uint8List noteBytes) {
    if (noteBytes.length < 16) return false;
    final s = _ByteSource(noteBytes);
    final flexOffset = s.i32();
    // Valid note.note starts with flexOffset pointing inside the file.
    if (flexOffset < 16 || flexOffset > noteBytes.length) {
      return _looksLikeLockedContainer(noteBytes);
    }
    return false;
  }

  static ({String noteId, String title, Map<int, String> penNames}) _readNote(
    Uint8List data,
  ) {
    final s = _ByteSource(data);
    final flexOffset = s.i32();
    if (flexOffset < 0 || flexOffset > data.length) {
      throw const FormatException('Invalid note.note flexOffset');
    }

    s.skip(s.u8()); // property mask
    final fieldMask = maskValue(s.bytes(s.u8()));
    s.skip(4); // version
    final noteId = s.utf16();

    var title = '';
    if (s.remaining >= 44) {
      // Fixed header fields: 4 + 8 + 8 + 4 + 4 + 4 + 4 + 4 = 40 bytes
      s.skip(40);
      final titleSize = s.i32();
      if (titleSize > 0 && titleSize <= s.remaining) {
        final titleBytes = s.bytes(titleSize);
        final titleParts = _extractFrameType7Texts(titleBytes);
        if (titleParts.isNotEmpty) {
          title = titleParts.first;
        }
      }
    }

    final penNames = _readStringTable(data, flexOffset, fieldMask);
    return (noteId: noteId, title: title, penNames: penNames);
  }

  static Map<int, String> _readStringTable(
    Uint8List data,
    int flexOffset,
    int fieldMask,
  ) {
    // Unknown variable-size fields before bit 10: bail safely as in NoteKonverter.
    const unsupportedBits = [2, 4, 5, 8];
    for (final bit in unsupportedBits) {
      if ((fieldMask & (1 << bit)) != 0) return const {};
    }
    if ((fieldMask & (1 << 10)) == 0) return const {};
    if (flexOffset < 0 || flexOffset >= data.length) return const {};

    final s = _ByteSource(data)..pos = flexOffset;
    try {
      if ((fieldMask & (1 << 0)) != 0) s.utf16();
      if ((fieldMask & (1 << 1)) != 0) {
        s.skip(8);
        s.utf16();
      }
      if ((fieldMask & (1 << 3)) != 0) s.skip(16);
      if ((fieldMask & (1 << 6)) != 0) s.utf16();
      if ((fieldMask & (1 << 7)) != 0) s.skip(4);
      if ((fieldMask & (1 << 9)) != 0) s.skip(12);

      s.skip(4); // table header / byte size
      final count = s.u16();
      final result = <int, String>{};
      for (var i = 0; i < count; i++) {
        if (s.remaining < 6) break;
        final id = s.i32();
        final name = s.utf16();
        result[id] = name;
      }
      return result;
    } catch (_) {
      return const {};
    }
  }

  static List<String> _readPageOrder(
    Uint8List? pageIdInfo,
    Map<String, Uint8List> entries,
  ) {
    final ids = <String>[];
    if (pageIdInfo != null && pageIdInfo.length >= 34) {
      try {
        final s = _ByteSource(pageIdInfo);
        s.skip(32);
        final count = s.u16();
        for (var i = 0; i < count; i++) {
          if (s.remaining < 2) break;
          final id = s.utf16();
          if (s.remaining >= 32) {
            s.skip(32);
          }
          if (id.isNotEmpty && entries.containsKey('$id.page')) {
            ids.add(id);
          }
        }
      } catch (_) {
        ids.clear();
      }
    }

    if (ids.isNotEmpty) return ids;

    // Fallback: top-level `*.page` entries sorted deterministically.
    final fallback =
        entries.keys
            .where((k) => !k.contains('/') && k.toLowerCase().endsWith('.page'))
            .map((k) => k.substring(0, k.length - '.page'.length))
            .toList()
          ..sort();
    return fallback;
  }

  static SdocxPage _readPage(
    String pageId,
    int pageIndex,
    Uint8List data,
    Map<int, String> penNames,
  ) {
    final s = _ByteSource(data);
    final layerOffset = s.i32();
    final flexOffset = s.i32();
    s.skip(s.u8()); // prop mask
    final fieldMask = maskValue(s.bytes(s.u8()));
    s.skip(4); // orientation
    final rawWidth = s.i32();
    final rawHeight = s.i32();

    final width = rawWidth > 0 ? rawWidth : defaultPageWidth;
    final height = rawHeight > 0 ? rawHeight : (width * 1.4).round();

    int? pdfMediaId;
    int? pdfPageIndex;
    if ((fieldMask & (1 << 8)) != 0 &&
        flexOffset > 0 &&
        flexOffset < data.length &&
        (layerOffset <= 0 || flexOffset < layerOffset)) {
      final flexEnd = (layerOffset > flexOffset && layerOffset <= data.length)
          ? layerOffset
          : data.length;
      final parsedBg = _readPagePdfBackground(
        data,
        flexOffset,
        flexEnd,
        fieldMask,
      );
      if (parsedBg != null) {
        pdfMediaId = parsedBg.mediaId;
        pdfPageIndex = parsedBg.pdfPageIndex;
      }
    }

    final strokes = <SdocxStroke>[];
    final textBlocks = <SdocxTextBlock>[];
    final imagePlacements = <SdocxImagePlacement>[];

    if (layerOffset > 0 && layerOffset + 4 <= data.length) {
      s.pos = layerOffset;
      final layerCount = s.u16();
      s.skip(2); // current layer index

      for (var layer = 0; layer < layerCount; layer++) {
        if (s.remaining < 4) break;
        final layerStart = s.pos;
        final layerDataRel = s.i32();
        final nextPos = layerStart + layerDataRel;
        if (layerDataRel <= 0 || nextPos + 4 > data.length) break;
        s.pos = nextPos;
        final objectCount = s.i32();
        for (var obj = 0; obj < objectCount; obj++) {
          if (s.remaining < 7) break;
          _readObject(
            s,
            pageIndex,
            penNames,
            strokes,
            textBlocks,
            imagePlacements,
          );
        }
        if (s.remaining >= 32) {
          s.skip(32); // layer hash
        }
      }
    }

    return SdocxPage(
      pageId: pageId,
      width: width,
      height: height,
      strokes: strokes,
      textBlocks: textBlocks,
      imagePlacements: imagePlacements,
      pdfMediaId: pdfMediaId,
      pdfPageIndex: pdfPageIndex,
    );
  }

  /// Reads the PDF background reference from a page header's flex section.
  ///
  /// Layout verified against real Samsung Notes `.page` files:
  /// - bit 0 (`0x01`): 4 × float64 content bounds (32 bytes)
  /// - bit 4 (`0x10`): u32 page flags (4 bytes)
  /// - bit 5 (`0x20`): u32 background color ARGB (4 bytes)
  /// - bit 6 (`0x40`): u32 page width (4 bytes)
  /// - bit 8 (`0x100`): PDF background ref (26 bytes: u32 type, u16 mediaId,
  ///   u32 pdfPageIndex, u32, u32, u32 width, u32 height)
  static ({int mediaId, int pdfPageIndex})? _readPagePdfBackground(
    Uint8List data,
    int flexOffset,
    int flexEnd,
    int fieldMask,
  ) {
    try {
      final s = _ByteSource(data)..pos = flexOffset;
      if ((fieldMask & (1 << 0)) != 0) s.skip(32);
      if ((fieldMask & (1 << 1)) != 0) return null;
      if ((fieldMask & (1 << 2)) != 0) return null;
      if ((fieldMask & (1 << 3)) != 0) return null;
      if ((fieldMask & (1 << 4)) != 0) s.skip(4);
      if ((fieldMask & (1 << 5)) != 0) s.skip(4);
      if ((fieldMask & (1 << 6)) != 0) s.skip(4);
      if ((fieldMask & (1 << 7)) != 0) return null;

      if (s.pos + 10 > flexEnd) return null;
      final bgKind = s.i32();
      final mediaId = s.u16();
      final pdfPageIdx = s.i32();
      if (bgKind != 1 || pdfPageIdx < 0 || pdfPageIdx > 10000) return null;
      return (mediaId: mediaId, pdfPageIndex: pdfPageIdx);
    } catch (_) {
      return null;
    }
  }

  static void _readObject(
    _ByteSource s,
    int pageIndex,
    Map<int, String> penNames,
    List<SdocxStroke> strokes,
    List<SdocxTextBlock> textBlocks,
    List<SdocxImagePlacement> imagePlacements,
  ) {
    if (s.remaining < 7) return;
    final type = s.u8();
    final children = s.u16();
    final declared = s.i32();
    final payloadStart = s.pos;
    if (declared < 0 || payloadStart + declared > s.data.length) {
      s.pos = s.data.length;
      return;
    }

    if ((type == 1 || type == 15) && declared > 32) {
      try {
        final stroke = _decodeStroke(
          s.data,
          payloadStart,
          declared - 32,
          penNames,
        );
        if (stroke != null && stroke.points.isNotEmpty) {
          strokes.add(stroke);
        }
      } catch (_) {
        // Skip malformed stroke without aborting page import.
      }
    } else if (type == 3 && declared > 32) {
      try {
        final placement = _decodeImageObject(
          s.data,
          payloadStart,
          declared - 32,
        );
        if (placement != null) {
          imagePlacements.add(placement);
        }
      } catch (_) {
        // Skip malformed image placement without aborting page import.
      }
    } else if (type == 2 || type == 7) {
      // Samsung Notes stores text objects as type 2 (text box) or type 7
      // (text data) containing frames with frameType == 7.
      try {
        final sliceLen = declared > 32 ? declared - 32 : declared;
        var extracted = _extractFrameType7Texts(
          Uint8List.sublistView(s.data, payloadStart, payloadStart + sliceLen),
        );
        if (extracted.isEmpty && sliceLen != declared) {
          extracted = _extractFrameType7Texts(
            Uint8List.sublistView(s.data, payloadStart, payloadStart + declared),
          );
        }
        for (final text in extracted) {
          final cleaned = text.trim();
          if (cleaned.isNotEmpty) {
            textBlocks.add(SdocxTextBlock(text: cleaned, pageIndex: pageIndex));
          }
        }
      } catch (_) {
        // Ignore malformed text object.
      }
    }

    s.pos = payloadStart + declared;

    for (var i = 0; i < children; i++) {
      if (s.remaining < 7) break;
      _readObject(
        s,
        pageIndex,
        penNames,
        strokes,
        textBlocks,
        imagePlacements,
      );
    }
  }

  /// Decodes an embedded image object (`OBJ type=3`) into its `mediaId` and
  /// exact `(left, top, right, bottom)` page rectangle.
  static SdocxImagePlacement? _decodeImageObject(
    Uint8List data,
    int start,
    int length,
  ) {
    final end = start + length;
    if (length < 104 || end > data.length) return null;

    final s = _ByteSource(data)..pos = start;
    final baseSize = s.i32();
    if (baseSize < 100 || start + baseSize > end) return null;

    // Exact object bounding rect sits at offset +68 in the base section
    // right after the 36-byte UUID and 8-byte metadata timestamp.
    s.pos = start + 68;
    final left = s.f64();
    final top = s.f64();
    final right = s.f64();
    final bottom = s.f64();
    if (!left.isFinite ||
        !top.isFinite ||
        !right.isFinite ||
        !bottom.isFinite ||
        right <= left ||
        bottom <= top) {
      return null;
    }

    // Walk trailing frames to locate frameType == 7 which carries mediaId at flex + 6.
    int? mediaId;
    var fp = start + baseSize;
    while (fp + 12 <= end) {
      s.pos = fp;
      final fSize = s.i32();
      final fType = s.i16();
      final fFlex = s.i32();
      if (fSize < 12 || fp + fSize > end) break;
      if (fType == 7 && fFlex > 0 && fp + fFlex + 8 <= fp + fSize) {
        s.pos = fp + fFlex + 6;
        mediaId = s.u16();
        break;
      }
      fp += fSize;
    }
    if (mediaId == null) return null;

    return SdocxImagePlacement(
      mediaId: mediaId,
      left: left,
      top: top,
      right: right,
      bottom: bottom,
    );
  }

  static SdocxStroke? _decodeStroke(
    Uint8List data,
    int start,
    int length,
    Map<int, String> penNames,
  ) {
    final end = start + length;
    if (length < 16 || end > data.length) return null;

    final s = _ByteSource(data)..pos = start;
    final baseSize = s.i32();
    final frame = start + baseSize;
    if (baseSize < 4 || frame + 12 > end) return null;

    s.pos = frame;
    s.skip(4); // frame size
    if (s.i16() != 1) return null;
    final flexOffset = s.i32();
    final propsLen = s.u8();
    if (s.pos + propsLen + 1 > end) return null;
    final props = maskValue(s.bytes(propsLen));
    final fieldsLen = s.u8();
    if (s.pos + fieldsLen + 2 > end) return null;
    final fields = maskValue(s.bytes(fieldsLen));
    final n = s.u16();
    if (n == 0) return null;

    final compressed = (props & 1) != 0;
    final xs = List<double>.filled(n, 0.0);
    final ys = List<double>.filled(n, 0.0);
    final ps = List<double>.filled(n, 0.5);
    final ts = List<int>.filled(n, 0);

    if (compressed) {
      if (s.pos + 16 > end) return null;
      xs[0] = s.f64();
      ys[0] = s.f64();
      for (var i = 1; i < n; i++) {
        if (s.pos + 4 > end) return null;
        xs[i] = xs[i - 1] + signedMagnitude(s.u16()) / 32.0;
        ys[i] = ys[i - 1] + signedMagnitude(s.u16()) / 32.0;
      }
      if (s.pos + 4 > end) return null;
      ps[0] = s.f32();
      for (var i = 1; i < n; i++) {
        if (s.pos + 2 > end) return null;
        ps[i] = ps[i - 1] + signedMagnitude(s.u16()) / 4096.0;
      }
      if (s.pos + 4 > end) return null;
      ts[0] = s.i32();
      for (var i = 1; i < n; i++) {
        if (s.pos + 2 > end) return null;
        ts[i] = ts[i - 1] + s.u16();
      }
    } else {
      for (var i = 0; i < n; i++) {
        if (s.pos + 16 > end) return null;
        xs[i] = s.f64();
        ys[i] = s.f64();
      }
      for (var i = 0; i < n; i++) {
        if (s.pos + 4 > end) return null;
        ps[i] = s.f32();
      }
      for (var i = 0; i < n; i++) {
        if (s.pos + 4 > end) return null;
        ts[i] = s.i32();
      }
    }

    var legacyPen = 0;
    var color = 0xFF000000;
    var width = 4.0;
    var penId = -1;

    if (flexOffset > 0 && frame + flexOffset < end) {
      s.pos = frame + flexOffset;
      if ((fields & (1 << 0)) != 0 && s.pos + 4 <= end) {
        legacyPen = s.i32();
      }
      if ((fields & (1 << 1)) != 0 && s.pos + 4 <= end) {
        s.skip(4);
      }
      if ((fields & (1 << 2)) != 0 && s.pos + 4 <= end) {
        color = s.i32() & 0xFFFFFFFF;
      }
      if ((fields & (1 << 3)) != 0 && s.pos + 4 <= end) {
        final rawWidth = s.f32();
        if (rawWidth.isFinite && rawWidth > 0) {
          width = rawWidth;
        }
      }
      final hasUnknownMidFields =
          ((fields & (1 << 5)) != 0) || ((fields & (1 << 6)) != 0);
      if (!hasUnknownMidFields) {
        if ((fields & (1 << 4)) != 0 && s.pos + 1 <= end) {
          s.skip(1);
        }
        if ((fields & (1 << 7)) != 0 && s.pos + 4 <= end) {
          penId = s.i32();
        }
      }
    }

    final points = <SdocxPoint>[];
    for (var i = 0; i < n; i++) {
      final x = xs[i];
      final y = ys[i];
      if (!x.isFinite || !y.isFinite) continue;
      final p = ps[i].isFinite ? ps[i].clamp(0.0, 1.0) : 0.5;
      points.add(SdocxPoint(x: x, y: y, pressure: p, timestamp: ts[i]));
    }
    if (points.isEmpty) return null;

    return SdocxStroke(
      points: points,
      argb: color,
      width: width,
      penName: penNames[penId] ?? '',
      legacyPenType: legacyPen,
    );
  }

  /// Extracts UTF-16LE strings from Samsung Notes `frameType == 7` frames.
  static List<String> _extractFrameType7Texts(Uint8List payload) {
    final results = <String>[];
    final s = _ByteSource(payload);
    var p = 0;

    while (p + 12 <= payload.length) {
      final size = s.i32At(p);
      if (size < 12 || p + size > payload.length) break;
      final frameEnd = p + size;
      s.pos = p + 4;
      final frameType = s.i16();
      final flex = s.i32();
      if (s.pos >= frameEnd) break;
      final propLen = s.u8();
      if (s.pos + propLen >= frameEnd) break;
      s.skip(propLen);
      final fieldLen = s.u8();
      if (s.pos + fieldLen > frameEnd) break;
      final fieldMask = maskValue(s.bytes(fieldLen));

      if (frameType == 7 && (fieldMask & 1) != 0 && flex > 0) {
        final textPos = p + flex;
        if (textPos + 8 <= frameEnd) {
          s.pos = textPos;
          s.skip(4); // payload size
          final len = s.i32();
          if (len > 0 && len <= 200000 && s.pos + len * 2 <= frameEnd) {
            final units = List<int>.generate(len, (_) => s.u16());
            final text = String.fromCharCodes(units).replaceAll('\u0000', '');
            if (text.isNotEmpty) {
              results.add(text);
            }
          }
        }
      }

      p += size;
    }

    return results;
  }

  /// Safely rescues embedded image and PDF files from `media/` inside `.sdocx`.
  ///
  /// Proprietary preview files (`*.spi`, `mediaInfo.dat`, unknown binary blobs)
  /// are skipped cleanly without crashing.
  static List<SdocxMediaAsset> _rescueMedia(
    Map<String, Uint8List> entries,
    Map<String, int> pageIdToIndex,
    int pageCount,
  ) {
    final assets = <SdocxMediaAsset>[];
    var totalBytes = 0;

    final sortedMediaKeys =
        entries.keys
            .where((k) => k.toLowerCase().startsWith('media/'))
            .toList()
          ..sort();

    for (final key in sortedMediaKeys) {
      final data = entries[key];
      if (data == null || data.isEmpty) continue;
      if (data.length > maxSingleMediaBytes) continue;
      if (totalBytes + data.length > maxTotalMediaBytes) continue;

      final fileName = key.substring('media/'.length);
      final lower = fileName.toLowerCase();
      if (lower == 'mediainfo.dat' ||
          lower.endsWith('.spi') ||
          lower.endsWith('.dat') ||
          lower.endsWith('.bin')) {
        continue;
      }

      final detectedExt = _detectMediaExtension(lower, data);
      if (detectedExt == null) continue;

      final pageIndex = _inferMediaPageIndex(
        lower,
        pageIdToIndex,
        pageCount,
      );
      final mediaIdMatch = RegExp(r'^(\d+)@').firstMatch(fileName);
      final mediaId = mediaIdMatch != null
          ? int.tryParse(mediaIdMatch.group(1) ?? '')
          : null;
      totalBytes += data.length;
      assets.add(
        SdocxMediaAsset(
          name: fileName,
          extension: detectedExt,
          bytes: Uint8List.fromList(data),
          isPdf: detectedExt == '.pdf',
          mediaId: mediaId,
          pageIndex: pageIndex,
        ),
      );
    }

    return assets;
  }

  static String? _detectMediaExtension(String lowerName, Uint8List data) {
    if (data.length < 8) return null;

    // Magic-byte verification prevents corrupted/proprietary media chunks from
    // being fed to Flutter's image/PDF decoders.
    if (data[0] == 0x89 &&
        data[1] == 0x50 &&
        data[2] == 0x4E &&
        data[3] == 0x47) {
      return '.png';
    }
    if (data[0] == 0xFF && data[1] == 0xD8 && data[2] == 0xFF) {
      return '.jpg';
    }
    if (data.length >= 12 &&
        data[0] == 0x52 &&
        data[1] == 0x49 &&
        data[2] == 0x46 &&
        data[3] == 0x46 &&
        data[8] == 0x57 &&
        data[9] == 0x45 &&
        data[10] == 0x42 &&
        data[11] == 0x50) {
      return '.webp';
    }
    if (data[0] == 0x47 &&
        data[1] == 0x49 &&
        data[2] == 0x46 &&
        data[3] == 0x38) {
      return '.gif';
    }
    if (data[0] == 0x42 && data[1] == 0x4D && lowerName.endsWith('.bmp')) {
      return '.bmp';
    }
    if (data[0] == 0x25 &&
        data[1] == 0x50 &&
        data[2] == 0x44 &&
        data[3] == 0x46 &&
        data[4] == 0x2D) {
      return '.pdf';
    }

    // Fallback check only if extension is known AND magic matched above;
    // unknown binary payloads are intentionally ignored.
    final dot = lowerName.lastIndexOf('.');
    if (dot >= 0) {
      final ext = lowerName.substring(dot);
      if (!_supportedImageExtensions.contains(ext) && ext != '.pdf') {
        return null;
      }
    }
    return null;
  }

  static int _inferMediaPageIndex(
    String lowerName,
    Map<String, int> pageIdToIndex,
    int pageCount,
  ) {
    if (pageCount <= 1) return 0;
    for (final entry in pageIdToIndex.entries) {
      if (lowerName.contains(entry.key)) {
        return entry.value.clamp(0, pageCount - 1);
      }
    }
    final match = RegExp(r'page[_-]?(\d+)').firstMatch(lowerName);
    if (match != null) {
      final raw = int.tryParse(match.group(1) ?? '');
      if (raw != null) {
        // Samsung page_0000001 is typically 1-based.
        final idx = raw > 0 ? raw - 1 : 0;
        return idx.clamp(0, pageCount - 1);
      }
    }
    return 0;
  }
}

/// Little-endian bounds-checked cursor over a [Uint8List].
class _ByteSource {
  new(this.data) : _bd = ByteData.sublistView(data);

  final Uint8List data;
  final ByteData _bd;
  var pos = 0;

  int get remaining => data.length - pos;

  void _require(int count) {
    if (count < 0 || pos + count > data.length) {
      throw RangeError('Unexpected EOF at $pos (needed $count, len ${data.length})');
    }
  }

  int u8() {
    _require(1);
    final v = _bd.getUint8(pos);
    pos += 1;
    return v;
  }

  int u16() {
    _require(2);
    final v = _bd.getUint16(pos, Endian.little);
    pos += 2;
    return v;
  }

  int i16() {
    _require(2);
    final v = _bd.getInt16(pos, Endian.little);
    pos += 2;
    return v;
  }

  int i32() {
    _require(4);
    final v = _bd.getInt32(pos, Endian.little);
    pos += 4;
    return v;
  }

  double f32() {
    _require(4);
    final v = _bd.getFloat32(pos, Endian.little);
    pos += 4;
    return v;
  }

  double f64() {
    _require(8);
    final v = _bd.getFloat64(pos, Endian.little);
    pos += 8;
    return v;
  }

  Uint8List bytes(int n) {
    _require(n);
    final out = Uint8List.sublistView(data, pos, pos + n);
    pos += n;
    return out;
  }

  void skip(int n) {
    _require(n);
    pos += n;
  }

  String utf16() {
    final n = u16();
    if (n == 0xFFFF || n == 0) return '';
    _require(n * 2);
    final units = List<int>.generate(n, (_) => u16());
    return String.fromCharCodes(units);
  }

  int i32At(int at) {
    if (at < 0 || at + 4 > data.length) {
      throw RangeError('i32At out of bounds: $at');
    }
    return _bd.getInt32(at, Endian.little);
  }
}
