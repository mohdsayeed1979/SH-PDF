import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:xml/xml.dart';

import '../../core/errors/app_exception.dart';
import 'ooxml.dart';

/// Converts a Word document (`.docx`) to PDF **locally** — pure Dart, works on
/// Android / iOS / Web.
///
/// What is preserved: paragraph text, headings, bold / italic / underline runs,
/// paragraph alignment, bullet/numbered list indentation (as a `•` prefix),
/// tables (text only), and inline images embedded in the document.
///
/// What is NOT reproduced: exact fonts, colours, theme styling, headers/footers,
/// footnotes, text boxes, shapes, columns, and precise spacing. Non-Latin
/// scripts (e.g. Arabic) need a bundled Unicode font — pass [baseFont] /
/// [boldFont] to supply one (see docs/CONVERSION.md).
///
/// Legacy `.doc` (binary Word 97-2003) is **not** supported — the user is asked
/// to re-save as `.docx`.
class WordToPdfService {
  const WordToPdfService({this.baseFont, this.boldFont, this.italicFont});

  final pw.Font? baseFont;
  final pw.Font? boldFont;
  final pw.Font? italicFont;

  Future<Uint8List> convert(Uint8List docxBytes, {String? title}) async {
    final pkg = OoxmlPackage.open(docxBytes, kind: 'Word');
    final document = pkg.readXml('word/document.xml');
    if (document == null) {
      throw const InvalidFileException(
        'This Word file is missing its document body (is it a legacy .doc? '
        'Re-save it as .docx).',
      );
    }

    final rels = pkg.relationships(
      'word/_rels/document.xml.rels',
      baseDir: 'word',
    );

    final body = document.rootElement.getElement('w:body');
    if (body == null) {
      throw const InvalidFileException('This Word file has no content.');
    }

    final theme = pw.ThemeData.withFont(
      base: baseFont,
      bold: boldFont,
      italic: italicFont,
    );

    final doc = pw.Document(title: title ?? 'SH PDF export');
    final content = <pw.Widget>[];

    for (final node in body.childElements) {
      switch (node.localName) {
        case 'p':
          final w = _paragraph(node, pkg, rels);
          if (w != null) content.add(w);
        case 'tbl':
          content.add(_table(node, pkg, rels));
          content.add(pw.SizedBox(height: 8));
        default:
          break;
      }
    }

    if (content.isEmpty) {
      content.add(pw.Text('[This document contained no extractable content]'));
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(48),
        theme: theme,
        build: (context) => content,
      ),
    );

    return Uint8List.fromList(await doc.save());
  }

  // --- paragraphs -----------------------------------------------------------

  pw.Widget? _paragraph(
    XmlElement p,
    OoxmlPackage pkg,
    Map<String, String> rels,
  ) {
    final pPr = p.getElement('w:pPr');
    final styleVal =
        pPr?.getElement('w:pStyle')?.getAttribute('w:val')?.toLowerCase() ?? '';
    final isHeading =
        styleVal.contains('heading') || styleVal.contains('title');
    final headingLevel =
        int.tryParse(RegExp(r'(\d)').firstMatch(styleVal)?.group(1) ?? '') ??
        (styleVal.contains('title') ? 0 : 2);

    final jc = pPr?.getElement('w:jc')?.getAttribute('w:val');
    final align = switch (jc) {
      'center' => pw.TextAlign.center,
      'right' => pw.TextAlign.right,
      'both' => pw.TextAlign.justify,
      _ => pw.TextAlign.left,
    };
    final isList = pPr?.getElement('w:numPr') != null;

    // Collect images first (drawings) so they render as blocks.
    final images = <pw.Widget>[];
    for (final drawing in p.findAllElements('w:drawing')) {
      final blip = drawing.findAllElements('a:blip').firstOrNull;
      final embed = blip?.getAttribute('r:embed');
      final target = embed == null ? null : rels[embed];
      final bytes = target == null ? null : pkg.rawBytes(target);
      if (bytes != null) {
        images.add(
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 6),
            child: pw.Image(pw.MemoryImage(bytes), fit: pw.BoxFit.contain),
          ),
        );
      }
    }

    final spans = <pw.InlineSpan>[];
    for (final r in p.findElements('w:r')) {
      spans.addAll(_runSpans(r));
    }

    final hasText = spans.any(
      (s) => s is pw.TextSpan && (s.text?.trim().isNotEmpty ?? false),
    );

    if (!hasText && images.isEmpty) {
      return pw.SizedBox(height: 6); // blank paragraph → small gap
    }

    final children = <pw.Widget>[];
    if (hasText) {
      final baseSize = isHeading
          ? (headingLevel <= 0
                ? 22.0
                : headingLevel == 1
                ? 18.0
                : headingLevel == 2
                ? 15.0
                : 13.0)
          : 11.0;
      children.add(
        pw.RichText(
          textAlign: align,
          text: pw.TextSpan(
            style: pw.TextStyle(
              fontSize: baseSize,
              fontWeight: isHeading ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
            children: isList
                ? [const pw.TextSpan(text: '•  '), ...spans]
                : spans,
          ),
        ),
      );
    }
    children.addAll(images);

    return pw.Padding(
      padding: pw.EdgeInsets.only(
        top: isHeading ? 10 : 3,
        bottom: isHeading ? 4 : 3,
        left: isList ? 14 : 0,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  List<pw.InlineSpan> _runSpans(XmlElement r) {
    final rPr = r.getElement('w:rPr');
    final bold = rPr?.getElement('w:b') != null;
    final italic = rPr?.getElement('w:i') != null;
    final underline = rPr?.getElement('w:u') != null;
    final szHalfPt = int.tryParse(
      rPr?.getElement('w:sz')?.getAttribute('w:val') ?? '',
    );

    final style = pw.TextStyle(
      fontWeight: bold ? pw.FontWeight.bold : null,
      fontStyle: italic ? pw.FontStyle.italic : null,
      decoration: underline ? pw.TextDecoration.underline : null,
      fontSize: szHalfPt != null ? szHalfPt / 2 : null,
    );

    final out = <pw.InlineSpan>[];
    for (final child in r.childElements) {
      switch (child.localName) {
        case 't':
          out.add(pw.TextSpan(text: child.innerText, style: style));
        case 'tab':
          out.add(pw.TextSpan(text: '    ', style: style));
        case 'br':
        case 'cr':
          out.add(const pw.TextSpan(text: '\n'));
        default:
          break;
      }
    }
    return out;
  }

  // --- tables -------------------------------------------------------------

  pw.Widget _table(XmlElement tbl, OoxmlPackage pkg, Map<String, String> rels) {
    final rows = <List<String>>[];
    for (final tr in tbl.findElements('w:tr')) {
      final cells = <String>[];
      for (final tc in tr.findElements('w:tc')) {
        final buf = StringBuffer();
        for (final t in tc.findAllElements('w:t')) {
          buf.write(t.innerText);
        }
        cells.add(buf.toString().trim());
      }
      if (cells.isNotEmpty) rows.add(cells);
    }
    if (rows.isEmpty) return pw.SizedBox();

    return pw.TableHelper.fromTextArray(
      data: rows,
      border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.5),
      cellStyle: const pw.TextStyle(fontSize: 10),
      headerStyle: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 3),
    );
  }
}

extension _FirstOrNull<E> on Iterable<E> {
  E? get firstOrNull {
    final it = iterator;
    return it.moveNext() ? it.current : null;
  }
}
