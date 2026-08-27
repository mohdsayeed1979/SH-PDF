import 'dart:typed_data';

import '../../core/errors/app_exception.dart';
import '../../models/picked_file.dart';
import '../pdf/pdf_raster_service.dart';
import 'excel_to_pdf_service.dart';
import 'pdf_to_pptx_service.dart';
import 'powerpoint_to_pdf_service.dart';
import 'word_to_pdf_service.dart';

/// Where a document conversion is executed. The UI never needs to know whether
/// this is local or remote (spec §8, §9).
///
/// ```text
/// DocumentConversionBackend
///     +-- LocalConversionBackend    (on-device, pure Dart — the default)
///     +-- RemoteConversionBackend   (HTTP service — optional, configurable)
/// ```
abstract interface class DocumentConversionBackend {
  bool get isConfigured;

  /// Word / Excel / PowerPoint → PDF. [extension] is the lower-case source
  /// extension without the dot (`docx`, `xlsx`, `pptx`, `doc`, `xls`, `ppt`).
  Future<Uint8List> officeToPdf(PickedFile input, String extension);

  /// PDF → PowerPoint (`.pptx`).
  Future<Uint8List> pdfToPowerpoint(PickedFile input, {double dpi});
}

/// Runs conversions **on the device**, no network, all platforms.
///
/// * `.docx`/`.xlsx`/`.pptx` → PDF: real OOXML parsing (text, tables, images).
/// * `.doc`/`.xls`/`.ppt` (legacy binary): not supported locally → throws a
///   clear message asking the user to re-save in the modern format.
/// * PDF → `.pptx`: each page rendered to an image on its own slide.
class LocalConversionBackend implements DocumentConversionBackend {
  const LocalConversionBackend({
    WordToPdfService? word,
    ExcelToPdfService? excel,
    PowerPointToPdfService? powerpoint,
    PdfToPptxService? pdfToPptx,
    PdfRasterService? raster,
  }) : _word = word ?? const WordToPdfService(),
       _excel = excel ?? const ExcelToPdfService(),
       _powerpoint = powerpoint ?? const PowerPointToPdfService(),
       _pdfToPptx = pdfToPptx ?? const PdfToPptxService();

  final WordToPdfService _word;
  final ExcelToPdfService _excel;
  final PowerPointToPdfService _powerpoint;
  final PdfToPptxService _pdfToPptx;

  @override
  bool get isConfigured => true;

  @override
  Future<Uint8List> officeToPdf(PickedFile input, String extension) {
    switch (extension) {
      case 'docx':
        return _word.convert(input.bytes, title: input.baseName);
      case 'xlsx':
        return _excel.convert(input.bytes, title: input.baseName);
      case 'pptx':
        return _powerpoint.convert(input.bytes, title: input.baseName);
      case 'doc':
      case 'xls':
      case 'ppt':
        throw UnsupportedFormatException(
          'Legacy .$extension files are not supported on-device. Open the file '
          'in Office / Google and re-save it as .${extension}x, then try again.',
        );
      default:
        throw const UnsupportedFormatException(
          'Choose a Word (.docx), Excel (.xlsx) or PowerPoint (.pptx) file.',
        );
    }
  }

  @override
  Future<Uint8List> pdfToPowerpoint(PickedFile input, {double dpi = 150}) =>
      _pdfToPptx.convert(input.bytes, dpi: dpi);
}

/// Optional HTTP backend for higher-fidelity conversion (e.g. a LibreOffice
/// service). **Not active** unless an endpoint is provided via
/// `--dart-define=CONVERT_ENDPOINT=...` and wired in `services_scope.dart`.
/// See docs/CONVERSION.md. No endpoint or key is hard-coded.
class RemoteConversionBackend implements DocumentConversionBackend {
  const RemoteConversionBackend({this.endpoint});

  final String? endpoint;

  @override
  bool get isConfigured => endpoint != null && endpoint!.isNotEmpty;

  @override
  Future<Uint8List> officeToPdf(PickedFile input, String extension) =>
      throw const FeatureUnavailableException(
        'A remote conversion service is not configured for this build.',
      );

  @override
  Future<Uint8List> pdfToPowerpoint(PickedFile input, {double dpi = 150}) =>
      throw const FeatureUnavailableException(
        'A remote conversion service is not configured for this build.',
      );
}
