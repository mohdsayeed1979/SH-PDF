import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../models/picked_file.dart';
import '../../models/processing_status.dart';
import '../pdf/image_to_pdf_service.dart';
import '../pdf/pdf_raster_service.dart';
import '../pdf/pdf_service.dart';
import 'docx_writer_service.dart';
import 'document_conversion_backend.dart';
import 'pdf_to_pptx_service.dart';
import 'xlsx_writer_service.dart';

enum RasterImageFormat { png, jpg }

/// Facade over every format conversion (spec §8). Local conversions run through
/// [DocumentConversionBackend] (default: [LocalConversionBackend], on-device);
/// a [RemoteConversionBackend] can be injected later without any UI change.
class ConversionService {
  ConversionService({
    PdfService? pdf,
    PdfRasterService? raster,
    ImageToPdfService? imageToPdf,
    DocxWriterService? docx,
    XlsxWriterService? xlsx,
    DocumentConversionBackend? backend,
  }) : _pdf = pdf ?? const PdfService(),
       _raster = raster ?? const PdfRasterService(),
       _imageToPdf = imageToPdf ?? const ImageToPdfService(),
       _docx = docx ?? const DocxWriterService(),
       _xlsx = xlsx ?? const XlsxWriterService(),
       _backend = backend ?? const LocalConversionBackend();

  final PdfService _pdf;
  final PdfRasterService _raster;
  final ImageToPdfService _imageToPdf;
  final DocxWriterService _docx;
  final XlsxWriterService _xlsx;
  final DocumentConversionBackend _backend;

  DocumentConversionBackend get backend => _backend;

  static const _pdfMime = 'application/pdf';
  static const _docxMime =
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
  static const _xlsxMime =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
  static const _pptxMime =
      'application/vnd.openxmlformats-officedocument.presentationml.presentation';

  // ---- PDF -> Office ----------------------------------------------------

  Future<ProcessingResult> pdfToWord(
    PickedFile input, {
    String? password,
  }) async {
    final pages = await _pdf.extractTextPerPage(
      input.bytes,
      password: password,
    );
    final bytes = _docx.fromPageTexts(pages, title: input.baseName);
    return ProcessingResult(
      fileName: '${input.baseName}.docx',
      bytes: bytes,
      mimeType: _docxMime,
      summaryLines: [
        'Pages processed: ${pages.length}',
        'Editable text document (original layout not reproduced)',
      ],
    );
  }

  Future<ProcessingResult> pdfToExcel(
    PickedFile input, {
    String? password,
  }) async {
    final pages = await _pdf.extractTextPerPage(
      input.bytes,
      password: password,
    );
    final bytes = _xlsx.fromPageTexts(pages);
    return ProcessingResult(
      fileName: '${input.baseName}.xlsx',
      bytes: bytes,
      mimeType: _xlsxMime,
      summaryLines: [
        'Sheets created: ${pages.isEmpty ? 1 : pages.length}',
        'Best-effort column detection — review before use',
      ],
    );
  }

  Future<ProcessingResult> pdfToPowerpoint(
    PickedFile input, {
    double dpi = 150,
    void Function(int done, int total)? onProgress,
  }) async {
    final bytes = await const PdfToPptxService().convert(
      input.bytes,
      dpi: dpi,
      onProgress: onProgress,
    );
    return ProcessingResult(
      fileName: '${input.baseName}.pptx',
      bytes: bytes,
      mimeType: _pptxMime,
      summaryLines: [
        'Each PDF page is placed as an image on a slide',
        'Slide content is an image, not editable text',
      ],
    );
  }

  // ---- Office -> PDF (via backend) ------------------------------------

  Future<ProcessingResult> officeToPdf(PickedFile input) async {
    final ext = input.extension;
    final bytes = await _backend.officeToPdf(input, ext);
    final kind = switch (ext) {
      'docx' || 'doc' => 'Word',
      'xlsx' || 'xls' => 'Excel',
      'pptx' || 'ppt' => 'PowerPoint',
      _ => 'Document',
    };
    return ProcessingResult(
      fileName: '${input.baseName}.pdf',
      bytes: bytes,
      mimeType: _pdfMime,
      summaryLines: [
        'Converted from $kind (${ext.toUpperCase()})',
        if (_backend is LocalConversionBackend)
          'Processed on your device — text, tables and images preserved; '
              'exact styling is simplified',
      ],
    );
  }

  // ---- PDF <-> images -------------------------------------------------

  Stream<ProcessingResult> pdfToImages(
    PickedFile input, {
    RasterImageFormat format = RasterImageFormat.png,
    double dpi = 150,
    int jpgQuality = 90,
    List<int>? pages,
  }) async* {
    await for (final page in _raster.rasterize(
      input.bytes,
      pageNumbers: pages,
      dpi: dpi,
    )) {
      Uint8List out = page.pngBytes;
      String ext = 'png';
      String mime = 'image/png';
      if (format == RasterImageFormat.jpg) {
        final decoded = img.decodePng(page.pngBytes);
        out = decoded == null
            ? page.pngBytes
            : Uint8List.fromList(img.encodeJpg(decoded, quality: jpgQuality));
        ext = 'jpg';
        mime = 'image/jpeg';
      }
      yield ProcessingResult(
        fileName: '${input.baseName}_page_${page.pageNumber}.$ext',
        bytes: out,
        mimeType: mime,
      );
    }
  }

  Future<ProcessingResult> imagesToPdf(
    List<PickedFile> images, {
    ImagesToPdfOptions options = const ImagesToPdfOptions(),
    String outputName = 'images',
  }) async {
    final bytes = await _imageToPdf.build(images, options: options);
    return ProcessingResult(
      fileName: '$outputName.pdf',
      bytes: bytes,
      mimeType: _pdfMime,
      summaryLines: ['Images combined: ${images.length}'],
    );
  }
}
