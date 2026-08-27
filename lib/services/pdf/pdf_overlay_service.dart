import 'dart:typed_data';
import 'dart:ui' show Rect, Offset, Size;

import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../core/errors/app_exception.dart';

enum OverlayKind { text, image, rectangle, line, highlight }

/// A single element to stamp onto a PDF page. Coordinates are fractions of the
/// page (0..1) from the top-left, so they're resolution independent.
class OverlayItem {
  const OverlayItem({
    required this.kind,
    required this.pageNumber,
    required this.xFraction,
    required this.yFraction,
    this.text = '',
    this.fontSize = 14,
    this.color = const [26, 29, 36],
    this.widthFraction = 0.2,
    this.heightFraction = 0.06,
    this.imageBytes,
    this.opacity = 1.0,
  });

  final OverlayKind kind;
  final int pageNumber; // 1-based
  final double xFraction;
  final double yFraction;
  final String text;
  final double fontSize;
  final List<int> color;
  final double widthFraction;
  final double heightFraction;
  final Uint8List? imageBytes;
  final double opacity;
}

/// Applies [OverlayItem]s to a PDF. This is *additive* editing — it draws new
/// content on top of pages. It does not (and cannot, with this cross-platform
/// engine) modify existing text objects already in the PDF. The UI documents
/// this distinction (spec §17, §18).
class PdfOverlayService {
  const PdfOverlayService();

  Future<Uint8List> apply(
    Uint8List pdfBytes,
    List<OverlayItem> items, {
    String? password,
  }) async {
    if (items.isEmpty) {
      throw const AppException(
        'Add at least one element first.',
        code: 'no_items',
      );
    }
    PdfDocument doc;
    try {
      doc = PdfDocument(inputBytes: pdfBytes, password: password);
    } catch (e) {
      final s = e.toString().toLowerCase();
      if (s.contains('password') || s.contains('encrypt')) {
        throw const IncorrectPasswordException(
          'This PDF is password protected. Unlock it first.',
        );
      }
      throw const InvalidFileException();
    }
    try {
      for (final item in items) {
        final index = item.pageNumber - 1;
        if (index < 0 || index >= doc.pages.count) continue;
        final page = doc.pages[index];
        final size = page.getClientSize();
        _draw(page, size, item);
      }
      return Uint8List.fromList(doc.saveSync());
    } finally {
      doc.dispose();
    }
  }

  void _draw(PdfPage page, Size size, OverlayItem item) {
    final g = page.graphics;
    final x = item.xFraction * size.width;
    final y = item.yFraction * size.height;
    final w = item.widthFraction * size.width;
    final h = item.heightFraction * size.height;
    final color = PdfColor(item.color[0], item.color[1], item.color[2]);
    final brush = PdfSolidBrush(color);
    final pen = PdfPen(color, width: 1.4);

    g.save();
    if (item.opacity < 1) g.setTransparency(item.opacity.clamp(0.05, 1));

    switch (item.kind) {
      case OverlayKind.text:
        final font = PdfStandardFont(PdfFontFamily.helvetica, item.fontSize);
        g.drawString(
          item.text,
          font,
          brush: brush,
          bounds: Rect.fromLTWH(
            x,
            y,
            w <= 0 ? size.width - x : w,
            h <= 0 ? 40 : h,
          ),
        );
      case OverlayKind.image:
        final bytes = item.imageBytes;
        if (bytes != null) {
          g.drawImage(PdfBitmap(bytes), Rect.fromLTWH(x, y, w, h));
        }
      case OverlayKind.rectangle:
        g.drawRectangle(pen: pen, bounds: Rect.fromLTWH(x, y, w, h));
      case OverlayKind.line:
        g.drawLine(pen, Offset(x, y), Offset(x + w, y));
      case OverlayKind.highlight:
        g.drawRectangle(
          brush: PdfSolidBrush(PdfColor(255, 235, 59)),
          bounds: Rect.fromLTWH(x, y, w, h),
        );
    }
    g.restore();
  }
}
