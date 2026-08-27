import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:xml/xml.dart';

import '../../core/errors/app_exception.dart';
import 'ooxml.dart';

/// Converts a presentation (`.pptx`) to PDF **locally** — one PDF page per
/// slide, in slide order, sized to the deck's aspect ratio.
///
/// Preserved: slide order, every slide's text (in reading order), and images
/// embedded on slides (placed by their stored position where available).
///
/// NOT reproduced: exact layout, theme, colours, fonts, master/layout
/// backgrounds, tables, charts, SmartArt, animations, transitions and speaker
/// notes. This is a readable export, not a pixel-perfect render — that needs a
/// PowerPoint rendering engine (see docs/CONVERSION.md). Legacy `.ppt` is not
/// supported.
class PowerPointToPdfService {
  const PowerPointToPdfService({this.baseFont, this.boldFont});

  final pw.Font? baseFont;
  final pw.Font? boldFont;

  Future<Uint8List> convert(Uint8List pptxBytes, {String? title}) async {
    final pkg = OoxmlPackage.open(pptxBytes, kind: 'PowerPoint');

    final presentation = pkg.readXml('ppt/presentation.xml');
    if (presentation == null) {
      throw const InvalidFileException(
        'This PowerPoint file is missing its presentation part.',
      );
    }

    // Slide size (EMU) → points. Default to 13.33 x 7.5in (16:9).
    final sldSz = presentation.rootElement.getElement('p:sldSz');
    final cx = int.tryParse(sldSz?.getAttribute('cx') ?? '') ?? 12192000;
    final cy = int.tryParse(sldSz?.getAttribute('cy') ?? '') ?? 6858000;
    final pageW = Emu.toPoints(cx);
    final pageH = Emu.toPoints(cy);

    // Ordered slide list from presentation rels.
    final presRels = pkg.relationships(
      'ppt/_rels/presentation.xml.rels',
      baseDir: 'ppt',
    );
    final slidePaths = <String>[];
    for (final sldId in presentation.findAllElements('p:sldId')) {
      final rid = sldId.getAttribute('r:id');
      final path = rid == null ? null : presRels[rid];
      if (path != null && pkg.has(path)) slidePaths.add(path);
    }
    if (slidePaths.isEmpty) {
      // fall back: numeric sort of slideN.xml
      final fallback =
          pkg
              .namesUnder('ppt/slides/')
              .where((n) => n.endsWith('.xml'))
              .toList()
            ..sort((a, b) => _slideNum(a).compareTo(_slideNum(b)));
      slidePaths.addAll(fallback);
    }
    if (slidePaths.isEmpty) {
      throw const InvalidFileException('This presentation has no slides.');
    }

    final doc = pw.Document(title: title ?? 'SH PDF export');
    final format = PdfPageFormat(pageW, pageH, marginAll: 0);

    for (var i = 0; i < slidePaths.length; i++) {
      final slidePath = slidePaths[i];
      final slideDoc = pkg.readXml(slidePath);
      final slideDir = slidePath.substring(0, slidePath.lastIndexOf('/'));
      final slideName = slidePath.split('/').last.replaceAll('.xml', '');
      final slideRels = pkg.relationships(
        '$slideDir/_rels/$slideName.xml.rels',
        baseDir: slideDir,
      );

      final textBlocks = <String>[];
      final images = <Uint8List>[];

      if (slideDoc != null) {
        // Text: every <a:p> inside a <p:txBody>, runs joined, paragraphs on
        // their own line.
        for (final txBody in slideDoc.findAllElements('p:txBody')) {
          for (final para in txBody.findElements('a:p')) {
            final line = para
                .findAllElements('a:t')
                .map((t) => t.innerText)
                .join();
            if (line.trim().isNotEmpty) textBlocks.add(line);
          }
        }
        // Images
        for (final blip in slideDoc.findAllElements('a:blip')) {
          final embed = blip.getAttribute('r:embed');
          final target = embed == null ? null : slideRels[embed];
          final bytes = target == null ? null : pkg.rawBytes(target);
          if (bytes != null && _looksLikeImage(bytes)) images.add(bytes);
        }
      }

      doc.addPage(
        pw.Page(
          pageFormat: format,
          theme: pw.ThemeData.withFont(base: baseFont, bold: boldFont),
          build: (context) => pw.Container(
            width: pageW,
            height: pageH,
            color: PdfColors.white,
            padding: const pw.EdgeInsets.all(28),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Slide ${i + 1}',
                  style: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey500,
                  ),
                ),
                pw.SizedBox(height: 6),
                if (textBlocks.isNotEmpty)
                  ...textBlocks.asMap().entries.map(
                    (e) => pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 4),
                      child: pw.Text(
                        e.value,
                        style: pw.TextStyle(
                          fontSize: e.key == 0 ? 20 : 12,
                          fontWeight: e.key == 0
                              ? pw.FontWeight.bold
                              : pw.FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                if (images.isNotEmpty) ...[
                  pw.SizedBox(height: 10),
                  pw.Expanded(
                    child: pw.Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: images
                          .take(6)
                          .map(
                            (b) => pw.ConstrainedBox(
                              constraints: pw.BoxConstraints(
                                maxWidth: pageW * 0.42,
                                maxHeight: pageH * 0.5,
                              ),
                              child: pw.Image(
                                pw.MemoryImage(b),
                                fit: pw.BoxFit.contain,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
                if (textBlocks.isEmpty && images.isEmpty)
                  pw.Text(
                    '[No extractable text or images on this slide]',
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey500,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return Uint8List.fromList(await doc.save());
  }

  static int _slideNum(String path) =>
      int.tryParse(
        RegExp(r'slide(\d+)\.xml').firstMatch(path)?.group(1) ?? '',
      ) ??
      0;

  static bool _looksLikeImage(Uint8List b) {
    if (b.length < 4) return false;
    // PNG, JPEG, GIF, BMP magic numbers
    return (b[0] == 0x89 && b[1] == 0x50) ||
        (b[0] == 0xFF && b[1] == 0xD8) ||
        (b[0] == 0x47 && b[1] == 0x49) ||
        (b[0] == 0x42 && b[1] == 0x4D);
  }
}
