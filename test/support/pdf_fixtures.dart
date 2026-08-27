import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

/// Builds small, valid PDFs in memory for tests. Nothing is committed to disk.
///
/// Fixtures are generated with Syncfusion + a standard PDF font so that
/// [sf.PdfTextExtractor] can read the text back — this mirrors real-world PDFs
/// produced by Word / browsers, which carry proper text encoding.
class PdfFixtures {
  static Future<Uint8List> multiPage(
    int pageCount, {
    String prefix = 'Page',
  }) async {
    final doc = sf.PdfDocument();
    final title = sf.PdfStandardFont(
      sf.PdfFontFamily.helvetica,
      20,
      style: sf.PdfFontStyle.bold,
    );
    final body = sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 12);
    for (var i = 1; i <= pageCount; i++) {
      final page = doc.pages.add();
      final g = page.graphics;
      g.drawString(
        '$prefix $i',
        title,
        bounds: const Rect.fromLTWH(40, 40, 400, 40),
      );
      g.drawString(
        'Body text for page $i of $pageCount.  Column A    Column B    Column C',
        body,
        bounds: const Rect.fromLTWH(40, 100, 500, 60),
      );
    }
    final bytes = Uint8List.fromList(doc.saveSync());
    doc.dispose();
    return bytes;
  }

  static Future<Uint8List> singlePage() => multiPage(1);

  /// An encrypted copy of [source] protected with [password].
  static Uint8List encrypt(Uint8List source, String password) {
    final doc = sf.PdfDocument(inputBytes: source);
    doc.security.algorithm = sf.PdfEncryptionAlgorithm.aesx256Bit;
    doc.security.userPassword = password;
    doc.security.ownerPassword = password;
    final bytes = Uint8List.fromList(doc.saveSync());
    doc.dispose();
    return bytes;
  }

  /// Deliberately not a PDF.
  static Uint8List invalid() =>
      Uint8List.fromList('this is not a pdf'.codeUnits);
}
