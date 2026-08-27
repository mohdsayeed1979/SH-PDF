import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart' as pw;
import 'package:pdf/widgets.dart' as pw;

import '../../core/errors/app_exception.dart';
import '../../models/picked_file.dart';

enum PageFit { fitWithMargin, fillPage }

enum PdfPageSizeOption { auto, a4, letter }

class ImagesToPdfOptions {
  const ImagesToPdfOptions({
    this.pageSize = PdfPageSizeOption.auto,
    this.fit = PageFit.fitWithMargin,
    this.marginPt = 24,
  });

  final PdfPageSizeOption pageSize;
  final PageFit fit;
  final double marginPt;
}

/// Builds a PDF from an ordered list of images. Pure Dart — works everywhere.
class ImageToPdfService {
  const ImageToPdfService();

  Future<Uint8List> build(
    List<PickedFile> images, {
    ImagesToPdfOptions options = const ImagesToPdfOptions(),
  }) async {
    final pictures = images.where((f) => f.isImage).toList();
    if (pictures.isEmpty) {
      throw const AppException(
        'Select at least one image (JPG or PNG).',
        code: 'no_images',
      );
    }

    final doc = pw.Document(compress: true);

    for (final file in pictures) {
      final decoded = img.decodeImage(file.bytes);
      if (decoded == null) {
        throw InvalidFileException('"${file.name}" is not a readable image.');
      }
      // Normalise to JPEG to keep the PDF small unless it has transparency.
      final hasAlpha = decoded.numChannels == 4;
      final Uint8List encoded = hasAlpha
          ? Uint8List.fromList(img.encodePng(decoded))
          : Uint8List.fromList(img.encodeJpg(decoded, quality: 85));
      final memImage = pw.MemoryImage(encoded);

      final pageFormat = switch (options.pageSize) {
        PdfPageSizeOption.a4 => pw.PdfPageFormat.a4,
        PdfPageSizeOption.letter => pw.PdfPageFormat.letter,
        PdfPageSizeOption.auto => pw.PdfPageFormat(
          decoded.width.toDouble(),
          decoded.height.toDouble(),
          marginAll: options.fit == PageFit.fillPage ? 0 : options.marginPt,
        ),
      };

      doc.addPage(
        pw.Page(
          pageFormat: options.pageSize == PdfPageSizeOption.auto
              ? pageFormat
              : pageFormat.copyWith(
                  marginTop: options.fit == PageFit.fillPage
                      ? 0
                      : options.marginPt,
                  marginBottom: options.fit == PageFit.fillPage
                      ? 0
                      : options.marginPt,
                  marginLeft: options.fit == PageFit.fillPage
                      ? 0
                      : options.marginPt,
                  marginRight: options.fit == PageFit.fillPage
                      ? 0
                      : options.marginPt,
                ),
          build: (context) => pw.Center(
            child: pw.Image(
              memImage,
              fit: options.fit == PageFit.fillPage
                  ? pw.BoxFit.cover
                  : pw.BoxFit.contain,
            ),
          ),
        ),
      );
    }

    return Uint8List.fromList(await doc.save());
  }
}
