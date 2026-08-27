import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart' as pw;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/errors/app_exception.dart';

/// A single rasterised PDF page.
class RasterPage {
  const RasterPage({
    required this.pageNumber,
    required this.pngBytes,
    required this.width,
    required this.height,
  });

  final int pageNumber; // 1-based
  final Uint8List pngBytes;
  final int width;
  final int height;
}

/// Rasterisation-backed features, isolated so the `printing` dependency (which
/// uses a platform PDF renderer / pdf.js on web) is only touched here.
class PdfRasterService {
  const PdfRasterService();

  /// Render [pageNumbers] (1-based, or all when `null`) to PNG images at [dpi].
  /// Streams results so the UI can show progress for large documents.
  Stream<RasterPage> rasterize(
    Uint8List pdfBytes, {
    List<int>? pageNumbers,
    double dpi = 150,
  }) async* {
    try {
      final stream = Printing.raster(
        pdfBytes,
        pages: pageNumbers?.map((p) => p - 1).toList(),
        dpi: dpi,
      );
      var i = 0;
      await for (final page in stream) {
        final png = await page.toPng();
        final pageNumber = pageNumbers != null ? pageNumbers[i] : i + 1;
        yield RasterPage(
          pageNumber: pageNumber,
          pngBytes: png,
          width: page.width,
          height: page.height,
        );
        i++;
      }
    } catch (e) {
      throw AppException(
        'Could not render this PDF. It may be corrupt or unsupported.',
        code: 'raster_failed',
        cause: e,
      );
    }
  }

  /// Convenience: collect all pages into a list.
  Future<List<RasterPage>> rasterizeAll(
    Uint8List pdfBytes, {
    List<int>? pageNumbers,
    double dpi = 150,
  }) async {
    final out = <RasterPage>[];
    await for (final p in rasterize(
      pdfBytes,
      pageNumbers: pageNumbers,
      dpi: dpi,
    )) {
      out.add(p);
    }
    if (out.isEmpty) {
      throw const AppException('No pages were rendered.', code: 'empty');
    }
    return out;
  }

  /// Low-resolution thumbnails for page-selection UIs (delete / arrange).
  Stream<RasterPage> thumbnails(Uint8List pdfBytes, {double dpi = 40}) =>
      rasterize(pdfBytes, dpi: dpi);

  /// "High" compression: rasterise every page to JPEG and rebuild a new PDF.
  /// This genuinely shrinks image-heavy / scanned PDFs. Text becomes an image,
  /// which the UI must warn about.
  Future<Uint8List> compressByRasterizing(
    Uint8List pdfBytes, {
    double dpi = 110,
    int jpegQuality = 55,
  }) async {
    final pages = await rasterizeAll(pdfBytes, dpi: dpi);
    final doc = pw.Document(compress: true);
    for (final page in pages) {
      final decoded = img.decodePng(page.pngBytes);
      final jpeg = decoded == null
          ? page.pngBytes
          : Uint8List.fromList(img.encodeJpg(decoded, quality: jpegQuality));
      final image = pw.MemoryImage(jpeg);
      doc.addPage(
        pw.Page(
          pageFormat: pw.PdfPageFormat(
            page.width * 72 / dpi,
            page.height * 72 / dpi,
            marginAll: 0,
          ),
          build: (_) => pw.Image(image, fit: pw.BoxFit.fill),
        ),
      );
    }
    return Uint8List.fromList(await doc.save());
  }
}
