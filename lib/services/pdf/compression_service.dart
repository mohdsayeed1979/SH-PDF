import 'dart:typed_data';

import '../../core/errors/app_exception.dart';
import '../../core/utils/file_size.dart';
import '../../models/processing_status.dart';
import 'pdf_raster_service.dart';
import 'pdf_service.dart';

/// Orchestrates PDF compression across the three levels the UI offers.
///
/// * [CompressionLevel.low] / [CompressionLevel.balanced] — structural only
///   (object streams, flate, drop incremental updates). Text stays selectable.
/// * [CompressionLevel.high] — rasterises pages to JPEG and rebuilds. Big wins
///   on scanned / image-heavy PDFs, but text becomes non-selectable. The UI
///   warns about this.
///
/// The result always reports the *actual* sizes. If a level fails to reduce the
/// file, the original bytes are returned and the summary says so — never a fake
/// "60% smaller".
class CompressionService {
  const CompressionService({PdfService? pdf, PdfRasterService? raster})
    : _pdf = pdf ?? const PdfService(),
      _raster = raster ?? const PdfRasterService();

  final PdfService _pdf;
  final PdfRasterService _raster;

  Future<ProcessingResult> compress(
    Uint8List input, {
    required CompressionLevel level,
    required String outputName,
    String? password,
  }) async {
    final originalSize = input.length;
    Uint8List candidate;

    switch (level) {
      case CompressionLevel.low:
      case CompressionLevel.balanced:
        candidate = await _pdf.compressStructural(input, password: password);
      case CompressionLevel.high:
        final dpi = 110.0;
        final quality = 50;
        candidate = await _raster.compressByRasterizing(
          input,
          dpi: dpi,
          jpegQuality: quality,
        );
        // If rasterising somehow grew the file, fall back to structural.
        if (candidate.length >= originalSize) {
          final structural = await _pdf.compressStructural(
            input,
            password: password,
          );
          if (structural.length < candidate.length) candidate = structural;
        }
    }

    final reduced = candidate.length < originalSize;
    final output = reduced ? candidate : input;
    final saved = originalSize - output.length;
    final percent = reductionPercent(originalSize, output.length);

    return ProcessingResult(
      fileName: '$outputName.pdf',
      bytes: output,
      mimeType: 'application/pdf',
      summaryLines: [
        'Original: ${formatBytes(originalSize)}',
        'Compressed: ${formatBytes(output.length)}',
        reduced
            ? 'Saved: ${formatBytes(saved)} (${percent.toStringAsFixed(1)}%)'
            : 'This PDF is already well optimised — no reduction was possible.',
        if (level == CompressionLevel.high)
          'High compression rasterises pages; text is no longer selectable.',
      ],
    );
  }

  /// Guard used by the UI before offering compression on a huge file on web.
  void assertWithinMemoryBudget(int bytes, {int maxBytes = 60 * 1024 * 1024}) {
    if (bytes > maxBytes) {
      throw AppException(
        'This file is ${formatBytes(bytes)}. Files above ${formatBytes(maxBytes)} '
        'may run out of memory in the browser — try the app on mobile or desktop.',
        code: 'too_large',
      );
    }
  }
}
