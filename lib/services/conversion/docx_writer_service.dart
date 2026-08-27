import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Generates a real, valid `.docx` (Office Open XML) file from plain text,
/// without any native dependency. Used by "PDF to Word": PDF text is extracted
/// (see [PdfService.extractTextPerPage]) and written here as paragraphs, one
/// page per section/page-break.
///
/// This produces an *editable* Word document. It does not attempt to reproduce
/// the original PDF's visual layout — that is documented as a limitation.
class DocxWriterService {
  const DocxWriterService();

  /// [pageTexts] is the text of each PDF page in order. A page break is inserted
  /// between pages.
  Uint8List fromPageTexts(List<String> pageTexts, {String? title}) {
    final body = StringBuffer();

    if (title != null && title.trim().isNotEmpty) {
      body.write(_paragraph(title.trim(), heading: true));
    }

    for (var i = 0; i < pageTexts.length; i++) {
      final lines = const LineSplitter().convert(pageTexts[i]);
      var wroteAny = false;
      for (final line in lines) {
        final trimmed = line.trimRight();
        if (trimmed.isEmpty) continue;
        body.write(_paragraph(trimmed));
        wroteAny = true;
      }
      if (!wroteAny) {
        body.write(_paragraph('[Page ${i + 1} contained no extractable text]'));
      }
      if (i != pageTexts.length - 1) {
        body.write(_pageBreak());
      }
    }

    final documentXml = _documentShell(body.toString());
    return _zip({
      '[Content_Types].xml': _contentTypesXml,
      '_rels/.rels': _rootRelsXml,
      'word/_rels/document.xml.rels': _documentRelsXml,
      'word/document.xml': documentXml,
      'word/styles.xml': _stylesXml,
      'docProps/core.xml': _coreXml(title ?? 'SH PDF Export'),
      'docProps/app.xml': _appXml,
    });
  }

  // --- XML fragments -------------------------------------------------------

  String _escape(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  String _paragraph(String text, {bool heading = false}) {
    final style = heading ? '<w:pStyle w:val="Heading1"/>' : '';
    return '<w:p><w:pPr>$style</w:pPr>'
        '<w:r><w:t xml:space="preserve">${_escape(text)}</w:t></w:r></w:p>';
  }

  String _pageBreak() => '<w:p><w:r><w:br w:type="page"/></w:r></w:p>';

  String _documentShell(String body) =>
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
      '<w:body>$body'
      '<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>'
      '<w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440"/>'
      '</w:sectPr></w:body></w:document>';

  static const _contentTypesXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
      '<Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>'
      '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>'
      '<Override PartName="/docProps/app.xml" ContentType="application/vnd.openxmlformats-officedocument.extended-properties+xml"/>'
      '</Types>';

  static const _rootRelsXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
      '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>'
      '<Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/extended-properties" Target="docProps/app.xml"/>'
      '</Relationships>';

  static const _documentRelsXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
      '</Relationships>';

  static const _stylesXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
      '<w:docDefaults><w:rPrDefault><w:rPr>'
      '<w:rFonts w:ascii="Calibri" w:hAnsi="Calibri"/><w:sz w:val="22"/>'
      '</w:rPr></w:rPrDefault></w:docDefaults>'
      '<w:style w:type="paragraph" w:default="1" w:styleId="Normal">'
      '<w:name w:val="Normal"/></w:style>'
      '<w:style w:type="paragraph" w:styleId="Heading1"><w:name w:val="heading 1"/>'
      '<w:basedOn w:val="Normal"/><w:pPr><w:spacing w:before="240" w:after="120"/>'
      '<w:outlineLvl w:val="0"/></w:pPr>'
      '<w:rPr><w:b/><w:sz w:val="32"/></w:rPr></w:style>'
      '</w:styles>';

  static const _appXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Properties xmlns="http://schemas.openxmlformats.org/officeDocument/2006/extended-properties">'
      '<Application>SH PDF</Application></Properties>';

  String _coreXml(String title) {
    final now = DateTime.now().toUtc().toIso8601String();
    return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<cp:coreProperties '
        'xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" '
        'xmlns:dc="http://purl.org/dc/elements/1.1/" '
        'xmlns:dcterms="http://purl.org/dc/terms/" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">'
        '<dc:title>${_escape(title)}</dc:title>'
        '<dc:creator>SH PDF</dc:creator>'
        '<cp:lastModifiedBy>SH PDF</cp:lastModifiedBy>'
        '<dcterms:created xsi:type="dcterms:W3CDTF">$now</dcterms:created>'
        '<dcterms:modified xsi:type="dcterms:W3CDTF">$now</dcterms:modified>'
        '</cp:coreProperties>';
  }

  Uint8List _zip(Map<String, String> files) {
    final archive = Archive();
    files.forEach((name, content) {
      final data = utf8.encode(content);
      archive.addFile(ArchiveFile(name, data.length, data));
    });
    final encoded = ZipEncoder().encode(archive) ?? const <int>[];
    return Uint8List.fromList(encoded);
  }
}
