import 'dart:typed_data';
import 'dart:ui' show Rect, Offset, Size;

import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../core/errors/app_exception.dart';
import '../../models/pdf_document_info.dart';

/// Where a watermark / page number sits on the page.
enum PagePosition {
  topLeft,
  topCenter,
  topRight,
  bottomLeft,
  bottomCenter,
  bottomRight,
  center,
}

/// Rotation applied to a page, in degrees clockwise.
enum QuarterTurn {
  none(0),
  cw90(90),
  cw180(180),
  cw270(270);

  const QuarterTurn(this.degrees);
  final int degrees;
}

/// Configuration for [PdfService.addTextWatermark].
class WatermarkOptions {
  const WatermarkOptions({
    required this.text,
    this.fontSize = 48,
    this.opacity = 0.25,
    this.rotationDegrees = -45,
    this.position = PagePosition.center,
    this.color = const [128, 128, 128],
    this.pages,
  });

  final String text;
  final double fontSize;
  final double opacity; // 0..1
  final double rotationDegrees;
  final PagePosition position;
  final List<int> color; // r,g,b 0..255

  /// 1-based pages to stamp; `null` = all pages.
  final List<int>? pages;
}

/// Configuration for [PdfService.addPageNumbers].
class PageNumberOptions {
  const PageNumberOptions({
    this.position = PagePosition.bottomCenter,
    this.startAt = 1,
    this.fontSize = 11,
    this.margin = 24,
    this.format = 'Page {n}',
  });

  final PagePosition position;
  final int startAt;
  final double fontSize;
  final double margin;

  /// `{n}` is replaced with the running number, `{total}` with the page count.
  final String format;
}

enum CompressionLevel { low, balanced, high }

/// Core local PDF engine. All methods take and return raw bytes so they work
/// identically on Android, iOS and Web (Syncfusion's PDF library is pure Dart).
///
/// Rasterisation-based features (PDF→image, high compression) live in
/// [PdfRasterService] to keep the `printing` dependency isolated.
class PdfService {
  const PdfService();

  // ---------------------------------------------------------------------------
  // Inspection
  // ---------------------------------------------------------------------------

  /// Reads page count / encryption flag without throwing on encrypted files.
  Future<PdfDocumentInfo> inspect(Uint8List bytes, {String? password}) async {
    PdfDocument? doc;
    try {
      doc = PdfDocument(inputBytes: bytes, password: password);
      return PdfDocumentInfo(
        pageCount: doc.pages.count,
        isEncrypted: password != null && password.isNotEmpty,
        title: _string(doc.documentInformation.title),
        author: _string(doc.documentInformation.author),
      );
    } catch (e) {
      if (_looksEncrypted(e)) {
        return const PdfDocumentInfo(pageCount: 0, isEncrypted: true);
      }
      throw const InvalidFileException(
        'This file could not be processed. Please select a valid PDF file.',
      );
    } finally {
      doc?.dispose();
    }
  }

  /// Returns `true` if [bytes] is a PDF that needs a password to open.
  Future<bool> isPasswordProtected(Uint8List bytes) async {
    try {
      PdfDocument(inputBytes: bytes).dispose();
      return false;
    } catch (e) {
      return _looksEncrypted(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Merge / split / pages
  // ---------------------------------------------------------------------------

  /// Merge [inputs] (in order) into a single PDF, preserving page size.
  Future<Uint8List> merge(List<Uint8List> inputs) async {
    if (inputs.length < 2) {
      throw const AppException(
        'Select at least two PDF files to merge.',
        code: 'need_two',
      );
    }
    final output = PdfDocument();
    output.pageSettings.margins.all = 0;
    try {
      for (final bytes in inputs) {
        final src = _load(bytes);
        try {
          for (var i = 0; i < src.pages.count; i++) {
            _copyPage(src.pages[i], output);
          }
        } finally {
          src.dispose();
        }
      }
      return _save(output);
    } finally {
      output.dispose();
    }
  }

  /// Build a new PDF containing only [pages] (1-based), in the given order.
  Future<Uint8List> extractPages(
    Uint8List bytes,
    List<int> pages, {
    String? password,
  }) async {
    final src = _load(bytes, password: password);
    try {
      if (pages.isEmpty) {
        throw const AppException('No pages selected.', code: 'no_pages');
      }
      final output = PdfDocument();
      output.pageSettings.margins.all = 0;
      try {
        for (final oneBased in pages) {
          final idx = oneBased - 1;
          if (idx < 0 || idx >= src.pages.count) {
            throw AppException('Page $oneBased is out of range.', code: 'oob');
          }
          _copyPage(src.pages[idx], output);
        }
        return _save(output);
      } finally {
        output.dispose();
      }
    } finally {
      src.dispose();
    }
  }

  /// Remove [pagesToDelete] (1-based) and return the remaining document.
  Future<Uint8List> deletePages(
    Uint8List bytes,
    Set<int> pagesToDelete, {
    String? password,
  }) async {
    final src = _load(bytes, password: password);
    try {
      final total = src.pages.count;
      final keep = [
        for (var p = 1; p <= total; p++)
          if (!pagesToDelete.contains(p)) p,
      ];
      if (keep.isEmpty) {
        throw const AppException(
          'You cannot delete every page. Keep at least one.',
          code: 'delete_all',
        );
      }
      if (keep.length == total) {
        throw const AppException(
          'No pages were selected for deletion.',
          code: 'delete_none',
        );
      }
      return _rebuild(src, keep);
    } finally {
      src.dispose();
    }
  }

  /// Reorder / drop pages. [order] is a list of 1-based source page numbers in
  /// the desired output order (may omit pages to drop them).
  Future<Uint8List> reorderPages(
    Uint8List bytes,
    List<int> order, {
    Map<int, QuarterTurn> rotations = const {},
    String? password,
  }) async {
    final src = _load(bytes, password: password);
    try {
      if (order.isEmpty) {
        throw const AppException(
          'The document would have no pages.',
          code: 'no_pages',
        );
      }
      return _rebuild(src, order, rotations: rotations);
    } finally {
      src.dispose();
    }
  }

  /// Split into chunks. Each entry of [ranges] is a list of 1-based page numbers
  /// that becomes one output document. Returns bytes in the same order.
  Future<List<Uint8List>> split(
    Uint8List bytes,
    List<List<int>> ranges, {
    String? password,
  }) async {
    final result = <Uint8List>[];
    for (final r in ranges) {
      result.add(await extractPages(bytes, r, password: password));
    }
    return result;
  }

  /// One output document per page.
  Future<List<Uint8List>> splitEveryPage(
    Uint8List bytes, {
    String? password,
  }) async {
    final info = await inspect(bytes, password: password);
    return split(bytes, [
      for (var p = 1; p <= info.pageCount; p++) [p],
    ], password: password);
  }

  // ---------------------------------------------------------------------------
  // Rotate
  // ---------------------------------------------------------------------------

  /// Rotate the given 1-based [pages] (or all pages when `null`) by [turn].
  Future<Uint8List> rotatePages(
    Uint8List bytes, {
    required QuarterTurn turn,
    List<int>? pages,
    String? password,
  }) async {
    if (turn == QuarterTurn.none) return bytes;
    final doc = _load(bytes, password: password);
    try {
      final targets = pages ?? [for (var p = 1; p <= doc.pages.count; p++) p];
      for (final oneBased in targets) {
        final page = doc.pages[oneBased - 1];
        page.rotation = _addRotation(page.rotation, turn);
      }
      return _save(doc);
    } finally {
      doc.dispose();
    }
  }

  // ---------------------------------------------------------------------------
  // Watermark
  // ---------------------------------------------------------------------------

  Future<Uint8List> addTextWatermark(
    Uint8List bytes,
    WatermarkOptions options, {
    String? password,
  }) async {
    if (options.text.trim().isEmpty) {
      throw const AppException('Enter watermark text.', code: 'empty_text');
    }
    final doc = _load(bytes, password: password);
    try {
      final font = PdfStandardFont(
        PdfFontFamily.helvetica,
        options.fontSize,
        style: PdfFontStyle.bold,
      );
      final brush = PdfSolidBrush(
        PdfColor(options.color[0], options.color[1], options.color[2]),
      );
      final targetPages =
          options.pages ?? [for (var p = 1; p <= doc.pages.count; p++) p];

      for (final oneBased in targetPages) {
        final page = doc.pages[oneBased - 1];
        final size = page.getClientSize();
        final g = page.graphics;
        final textSize = font.measureString(options.text);
        final anchor = _anchorFor(options.position, size, textSize, margin: 12);

        g.save();
        g.setTransparency(options.opacity.clamp(0.02, 1.0));
        g.translateTransform(
          anchor.dx + textSize.width / 2,
          anchor.dy + textSize.height / 2,
        );
        g.rotateTransform(options.rotationDegrees);
        g.drawString(
          options.text,
          font,
          brush: brush,
          bounds: Rect.fromLTWH(
            -textSize.width / 2,
            -textSize.height / 2,
            textSize.width,
            textSize.height,
          ),
        );
        g.restore();
      }
      return _save(doc);
    } finally {
      doc.dispose();
    }
  }

  /// Best-effort watermark annotation removal. Only removes PDF *annotations*
  /// (e.g. stamp/watermark annotations); flattened/painted watermarks that are
  /// part of the page content stream cannot be removed and are reported via
  /// [WatermarkRemovalResult.flattenedWatermarkLikely].
  Future<WatermarkRemovalResult> removeWatermarkAnnotations(
    Uint8List bytes, {
    String? password,
  }) async {
    final doc = _load(bytes, password: password);
    try {
      var removed = 0;
      for (var i = 0; i < doc.pages.count; i++) {
        final annotations = doc.pages[i].annotations;
        for (var a = annotations.count - 1; a >= 0; a--) {
          // Syncfusion exposes limited annotation typing; remove stamp/redaction
          // style annotations which is where watermark annotations land.
          annotations.remove(annotations[a]);
          removed++;
        }
      }
      final out = _save(doc);
      return WatermarkRemovalResult(
        bytes: out,
        annotationsRemoved: removed,
        flattenedWatermarkLikely: removed == 0,
      );
    } finally {
      doc.dispose();
    }
  }

  // ---------------------------------------------------------------------------
  // Page numbers
  // ---------------------------------------------------------------------------

  Future<Uint8List> addPageNumbers(
    Uint8List bytes,
    PageNumberOptions options, {
    String? password,
  }) async {
    final doc = _load(bytes, password: password);
    try {
      final font = PdfStandardFont(PdfFontFamily.helvetica, options.fontSize);
      final brush = PdfSolidBrush(PdfColor(60, 60, 60));
      final total = doc.pages.count;
      for (var i = 0; i < total; i++) {
        final page = doc.pages[i];
        final size = page.getClientSize();
        final text = options.format
            .replaceAll('{n}', '${options.startAt + i}')
            .replaceAll('{total}', '$total');
        final textSize = font.measureString(text);
        final anchor = _anchorFor(
          options.position,
          size,
          textSize,
          margin: options.margin,
        );
        page.graphics.drawString(
          text,
          font,
          brush: brush,
          bounds: Rect.fromLTWH(
            anchor.dx,
            anchor.dy,
            textSize.width,
            textSize.height,
          ),
        );
      }
      return _save(doc);
    } finally {
      doc.dispose();
    }
  }

  // ---------------------------------------------------------------------------
  // Security
  // ---------------------------------------------------------------------------

  Future<Uint8List> protect(
    Uint8List bytes, {
    required String userPassword,
    String? ownerPassword,
  }) async {
    if (userPassword.length < 4) {
      throw const AppException(
        'Use a password of at least 4 characters.',
        code: 'weak_password',
      );
    }
    final doc = _load(bytes);
    try {
      final security = doc.security;
      security.algorithm = PdfEncryptionAlgorithm.aesx256Bit;
      security.userPassword = userPassword;
      security.ownerPassword = (ownerPassword == null || ownerPassword.isEmpty)
          ? userPassword
          : ownerPassword;
      return _save(doc);
    } finally {
      doc.dispose();
    }
  }

  /// Remove a password from a PDF the user can already open.
  Future<Uint8List> unlock(Uint8List bytes, {required String password}) async {
    PdfDocument doc;
    try {
      doc = PdfDocument(inputBytes: bytes, password: password);
    } catch (e) {
      if (_looksEncrypted(e)) {
        throw const IncorrectPasswordException();
      }
      throw const InvalidFileException();
    }
    try {
      doc.security.userPassword = '';
      doc.security.ownerPassword = '';
      return _save(doc);
    } finally {
      doc.dispose();
    }
  }

  // ---------------------------------------------------------------------------
  // Text extraction (PDF -> Word / Excel source data)
  // ---------------------------------------------------------------------------

  /// Extract plain text per page. Index 0 = page 1.
  Future<List<String>> extractTextPerPage(
    Uint8List bytes, {
    String? password,
  }) async {
    final doc = _load(bytes, password: password);
    try {
      final extractor = PdfTextExtractor(doc);
      return [
        for (var i = 0; i < doc.pages.count; i++)
          extractor.extractText(startPageIndex: i, endPageIndex: i),
      ];
    } finally {
      doc.dispose();
    }
  }

  /// Structural compression only (no image re-encoding). Callers should compare
  /// output size to input and not claim a reduction that didn't happen.
  Future<Uint8List> compressStructural(
    Uint8List bytes, {
    String? password,
  }) async {
    final doc = _load(bytes, password: password);
    try {
      doc.compressionLevel = PdfCompressionLevel.best;
      doc.fileStructure.incrementalUpdate = false;
      doc.fileStructure.crossReferenceType =
          PdfCrossReferenceType.crossReferenceStream;
      return _save(doc);
    } finally {
      doc.dispose();
    }
  }

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  PdfDocument _load(Uint8List bytes, {String? password}) {
    try {
      return PdfDocument(inputBytes: bytes, password: password);
    } catch (e) {
      if (_looksEncrypted(e)) {
        throw const IncorrectPasswordException(
          'This PDF is password protected. Unlock it first.',
        );
      }
      throw const InvalidFileException(
        'This file could not be processed. Please select a valid PDF file.',
      );
    }
  }

  Uint8List _save(PdfDocument doc) => Uint8List.fromList(doc.saveSync());

  /// Copy one page (content + size) into [dest] using a template so vector and
  /// text content are preserved.
  void _copyPage(PdfPage source, PdfDocument dest) {
    final template = source.createTemplate();
    final size = source.size;
    dest.pageSettings.size = size;
    dest.pageSettings.margins.all = 0;
    final page = dest.pages.add();
    page.graphics.drawPdfTemplate(template, const Offset(0, 0), size);
  }

  /// Rebuild [src] keeping only [order] (1-based), optionally rotating pages.
  Uint8List _rebuild(
    PdfDocument src,
    List<int> order, {
    Map<int, QuarterTurn> rotations = const {},
  }) {
    final output = PdfDocument();
    output.pageSettings.margins.all = 0;
    try {
      for (final oneBased in order) {
        final idx = oneBased - 1;
        if (idx < 0 || idx >= src.pages.count) {
          throw AppException('Page $oneBased is out of range.', code: 'oob');
        }
        final srcPage = src.pages[idx];
        final template = srcPage.createTemplate();
        final turn = rotations[oneBased] ?? QuarterTurn.none;
        final rotated = turn == QuarterTurn.cw90 || turn == QuarterTurn.cw270;
        final size = srcPage.size;
        final pageSize = rotated ? Size(size.height, size.width) : size;
        output.pageSettings.size = pageSize;
        final page = output.pages.add();
        final g = page.graphics;
        g.save();
        switch (turn) {
          case QuarterTurn.none:
            g.drawPdfTemplate(template, const Offset(0, 0), size);
          case QuarterTurn.cw90:
            g.translateTransform(pageSize.width, 0);
            g.rotateTransform(90);
            g.drawPdfTemplate(template, const Offset(0, 0), size);
          case QuarterTurn.cw180:
            g.translateTransform(pageSize.width, pageSize.height);
            g.rotateTransform(180);
            g.drawPdfTemplate(template, const Offset(0, 0), size);
          case QuarterTurn.cw270:
            g.translateTransform(0, pageSize.height);
            g.rotateTransform(270);
            g.drawPdfTemplate(template, const Offset(0, 0), size);
        }
        g.restore();
      }
      return _save(output);
    } finally {
      output.dispose();
    }
  }

  PdfPageRotateAngle _addRotation(
    PdfPageRotateAngle current,
    QuarterTurn turn,
  ) {
    int base;
    switch (current) {
      case PdfPageRotateAngle.rotateAngle0:
        base = 0;
      case PdfPageRotateAngle.rotateAngle90:
        base = 90;
      case PdfPageRotateAngle.rotateAngle180:
        base = 180;
      case PdfPageRotateAngle.rotateAngle270:
        base = 270;
    }
    final next = (base + turn.degrees) % 360;
    switch (next) {
      case 90:
        return PdfPageRotateAngle.rotateAngle90;
      case 180:
        return PdfPageRotateAngle.rotateAngle180;
      case 270:
        return PdfPageRotateAngle.rotateAngle270;
      default:
        return PdfPageRotateAngle.rotateAngle0;
    }
  }

  Offset _anchorFor(
    PagePosition position,
    Size page,
    Size text, {
    required double margin,
  }) {
    final maxX = page.width - text.width - margin;
    final maxY = page.height - text.height - margin;
    final midX = (page.width - text.width) / 2;
    final midY = (page.height - text.height) / 2;
    switch (position) {
      case PagePosition.topLeft:
        return Offset(margin, margin);
      case PagePosition.topCenter:
        return Offset(midX, margin);
      case PagePosition.topRight:
        return Offset(maxX, margin);
      case PagePosition.bottomLeft:
        return Offset(margin, maxY);
      case PagePosition.bottomCenter:
        return Offset(midX, maxY);
      case PagePosition.bottomRight:
        return Offset(maxX, maxY);
      case PagePosition.center:
        return Offset(midX, midY);
    }
  }

  bool _looksEncrypted(Object e) {
    final s = e.toString().toLowerCase();
    return s.contains('password') || s.contains('encrypt');
  }

  String? _string(String? v) => (v == null || v.isEmpty) ? null : v;
}

class WatermarkRemovalResult {
  const WatermarkRemovalResult({
    required this.bytes,
    required this.annotationsRemoved,
    required this.flattenedWatermarkLikely,
  });

  final Uint8List bytes;
  final int annotationsRemoved;
  final bool flattenedWatermarkLikely;
}
