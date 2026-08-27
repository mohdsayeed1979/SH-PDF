import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:sh_pdf/core/errors/app_exception.dart';
import 'package:sh_pdf/models/picked_file.dart';
import 'package:sh_pdf/services/conversion/conversion_service.dart';
import 'package:sh_pdf/services/conversion/docx_writer_service.dart';
import 'package:sh_pdf/services/conversion/document_conversion_backend.dart';
import 'package:sh_pdf/services/conversion/excel_to_pdf_service.dart';
import 'package:sh_pdf/services/conversion/pdf_to_pptx_service.dart';
import 'package:sh_pdf/services/conversion/powerpoint_to_pdf_service.dart';
import 'package:sh_pdf/services/conversion/word_to_pdf_service.dart';
import 'package:sh_pdf/services/conversion/xlsx_writer_service.dart';
import 'package:sh_pdf/services/pdf/pdf_raster_service.dart';
import 'package:sh_pdf/services/pdf/pdf_service.dart';
import 'package:xml/xml.dart';

import '../support/pdf_fixtures.dart';

/// A [PdfRasterService] that returns [count] solid-colour PNG pages without
/// touching the platform rasteriser (which is unavailable in the test VM).
class FakeRasterService extends PdfRasterService {
  const FakeRasterService(this.count);
  final int count;

  @override
  Future<List<RasterPage>> rasterizeAll(
    Uint8List pdfBytes, {
    List<int>? pageNumbers,
    double dpi = 150,
  }) async {
    final png = Uint8List.fromList(
      img.encodePng(img.Image(width: 8, height: 6)),
    );
    return [
      for (var i = 1; i <= count; i++)
        RasterPage(pageNumber: i, pngBytes: png, width: 8, height: 6),
    ];
  }
}

/// True if [bytes] is a Zip (OOXML) package: starts with 'PK'.
bool isZip(Uint8List bytes) =>
    bytes.length > 2 && bytes[0] == 0x50 && bytes[1] == 0x4B;

/// True if [bytes] is a PDF: starts with '%PDF'.
bool isPdf(Uint8List bytes) =>
    bytes.length > 4 &&
    bytes[0] == 0x25 &&
    bytes[1] == 0x50 &&
    bytes[2] == 0x44 &&
    bytes[3] == 0x46;

void main() {
  final conversion = ConversionService();
  const pdf = PdfService();

  group('PDF -> Office', () {
    test(
      'pdfToWord produces a valid .docx containing the source text',
      () async {
        final bytes = await PdfFixtures.multiPage(2, prefix: 'Heading');
        final file = PickedFile(name: 'sample.pdf', bytes: bytes);

        final result = await conversion.pdfToWord(file);
        expect(result.fileName, 'sample.docx');
        expect(isZip(result.bytes), isTrue);

        final archive = ZipDecoder().decodeBytes(result.bytes);
        final names = archive.files.map((f) => f.name).toList();
        expect(names, contains('word/document.xml'));
        expect(names, contains('[Content_Types].xml'));
        final docXml = utf8.decode(
          archive.files.firstWhere((f) => f.name == 'word/document.xml').content
              as List<int>,
        );
        expect(docXml.contains('Heading 1'), isTrue);
      },
    );

    test('pdfToExcel produces a valid .xlsx', () async {
      final file = PickedFile(
        name: 'grid.pdf',
        bytes: await PdfFixtures.multiPage(1),
      );
      final result = await conversion.pdfToExcel(file);
      expect(result.fileName, 'grid.xlsx');
      expect(isZip(result.bytes), isTrue);
    });

    test(
      'PDF -> PowerPoint builds a well-formed .pptx (one slide per page)',
      () async {
        // Inject a fake rasteriser so this runs without the platform renderer.
        final service = PdfToPptxService(raster: const FakeRasterService(3));
        final bytes = await service.convert(Uint8List(4), dpi: 96);
        expect(isZip(bytes), isTrue);

        final archive = ZipDecoder().decodeBytes(bytes);
        final names = archive.files.map((f) => f.name).toSet();
        for (final required in [
          '[Content_Types].xml',
          '_rels/.rels',
          'ppt/presentation.xml',
          'ppt/_rels/presentation.xml.rels',
          'ppt/theme/theme1.xml',
          'ppt/slideMasters/slideMaster1.xml',
          'ppt/slideMasters/_rels/slideMaster1.xml.rels',
          'ppt/slideLayouts/slideLayout1.xml',
          'ppt/slides/slide1.xml',
          'ppt/slides/slide3.xml',
          'ppt/slides/_rels/slide3.xml.rels',
          'ppt/media/image1.jpg',
          'ppt/media/image3.jpg',
        ]) {
          expect(names, contains(required), reason: 'missing $required');
        }

        // Every XML part must be well-formed.
        for (final f in archive.files.where(
          (f) => f.name.endsWith('.xml') || f.name.endsWith('.rels'),
        )) {
          expect(
            () => XmlDocument.parse(utf8.decode(f.content as List<int>)),
            returnsNormally,
            reason: '${f.name} is not well-formed XML',
          );
        }

        final ct = utf8.decode(
          archive.files
                  .firstWhere((f) => f.name == '[Content_Types].xml')
                  .content
              as List<int>,
        );
        expect(ct.contains('/ppt/slides/slide3.xml'), isTrue);
      },
    );
  });

  group('Office -> PDF (local backend)', () {
    test('Word (.docx) -> PDF keeps the text', () async {
      // Build a real .docx from text, then convert it.
      final docx = const DocxWriterService().fromPageTexts([
        'SH PDF Test Document\nThis is a test.',
      ], title: 'Test');
      final pdfBytes = await const WordToPdfService().convert(
        docx,
        title: 'Test',
      );
      expect(isPdf(pdfBytes), isTrue);

      // Collapse whitespace: extractors may put each run on its own line.
      final joined = (await pdf.extractTextPerPage(
        pdfBytes,
      )).join(' ').replaceAll(RegExp(r'\s+'), ' ');
      expect(joined.contains('SH PDF Test Document'), isTrue);
      expect(joined.contains('This is a test'), isTrue);
    });

    test('Excel (.xlsx) -> PDF keeps the table values', () async {
      final xlsx = const XlsxWriterService().fromPageTexts([
        'Product   Quantity   Price\nApple   10   5\nOrange   20   7',
      ]);
      final pdfBytes = await const ExcelToPdfService().convert(
        xlsx,
        title: 'Sheet',
      );
      expect(isPdf(pdfBytes), isTrue);

      final text = (await pdf.extractTextPerPage(
        pdfBytes,
      )).join(' ').replaceAll(RegExp(r'\s+'), ' ');
      expect(text.contains('Product'), isTrue);
      expect(text.contains('Apple'), isTrue);
      expect(text.contains('Orange'), isTrue);
    });

    test('PowerPoint (.pptx) -> PDF extracts slide text', () async {
      // Build a minimal pptx by hand (text-only slide).
      final pptx = _minimalPptx(['First slide', 'Second slide']);
      final pdfBytes = await const PowerPointToPdfService().convert(
        pptx,
        title: 'Deck',
      );
      expect(isPdf(pdfBytes), isTrue);

      final text = (await pdf.extractTextPerPage(
        pdfBytes,
      )).join(' ').replaceAll(RegExp(r'\s+'), ' ');
      expect(text.contains('First slide'), isTrue);
      expect(text.contains('Second slide'), isTrue);
    });

    test('legacy .doc is rejected with a clear message', () async {
      const backend = LocalConversionBackend();
      final file = PickedFile(name: 'old.doc', bytes: Uint8List(8));
      expect(
        () => backend.officeToPdf(file, 'doc'),
        throwsA(isA<UnsupportedFormatException>()),
      );
    });

    test('a file that is not a real Word document is rejected', () {
      expect(
        () => const WordToPdfService().convert(
          Uint8List.fromList('not a docx'.codeUnits),
        ),
        throwsA(isA<InvalidFileException>()),
      );
    });
  });

  group('backends', () {
    test('LocalConversionBackend is configured', () {
      expect(const LocalConversionBackend().isConfigured, isTrue);
    });

    test('RemoteConversionBackend is not configured without an endpoint', () {
      expect(const RemoteConversionBackend().isConfigured, isFalse);
      expect(
        const RemoteConversionBackend(endpoint: 'https://x').isConfigured,
        isTrue,
      );
    });

    test('RemoteConversionBackend fails clearly when unconfigured', () {
      final file = PickedFile(name: 'a.docx', bytes: Uint8List(0));
      expect(
        () => const RemoteConversionBackend().officeToPdf(file, 'docx'),
        throwsA(isA<FeatureUnavailableException>()),
      );
    });
  });

  test('imagesToPdf rejects an empty selection', () {
    expect(
      () => conversion.imagesToPdf(const []),
      throwsA(isA<AppException>()),
    );
  });
}

/// Builds a tiny but valid `.pptx` with [slideTexts] — one text slide each.
Uint8List _minimalPptx(List<String> slideTexts) {
  String slideXml(String text) =>
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<p:sld xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
      'xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main">'
      '<p:cSld><p:spTree>'
      '<p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr>'
      '<p:grpSpPr/>'
      '<p:sp><p:nvSpPr><p:cNvPr id="2" name="Title"/><p:cNvSpPr/><p:nvPr/></p:nvSpPr>'
      '<p:spPr/><p:txBody><a:bodyPr/><a:p><a:r><a:t>$text</a:t></a:r></a:p></p:txBody>'
      '</p:sp>'
      '</p:spTree></p:cSld></p:sld>';

  final files = <String, String>{
    '[Content_Types].xml':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/ppt/presentation.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.presentation.main+xml"/>'
        '${[for (var i = 1; i <= slideTexts.length; i++) '<Override PartName="/ppt/slides/slide$i.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slide+xml"/>'].join()}'
        '</Types>',
    '_rels/.rels':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="ppt/presentation.xml"/>'
        '</Relationships>',
    'ppt/presentation.xml':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<p:presentation xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
        'xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main">'
        '<p:sldIdLst>'
        '${[for (var i = 1; i <= slideTexts.length; i++) '<p:sldId id="${255 + i}" r:id="rId$i"/>'].join()}'
        '</p:sldIdLst>'
        '<p:sldSz cx="12192000" cy="6858000"/>'
        '</p:presentation>',
    'ppt/_rels/presentation.xml.rels':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '${[for (var i = 1; i <= slideTexts.length; i++) '<Relationship Id="rId$i" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slide" Target="slides/slide$i.xml"/>'].join()}'
        '</Relationships>',
    for (var i = 1; i <= slideTexts.length; i++)
      'ppt/slides/slide$i.xml': slideXml(slideTexts[i - 1]),
  };

  final archive = Archive();
  files.forEach((name, content) {
    final data = utf8.encode(content);
    archive.addFile(ArchiveFile(name, data.length, data));
  });
  return Uint8List.fromList(ZipEncoder().encode(archive) ?? const <int>[]);
}
