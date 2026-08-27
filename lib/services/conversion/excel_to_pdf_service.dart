import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:xml/xml.dart';

import '../../core/errors/app_exception.dart';
import 'ooxml.dart';

class _Sheet {
  _Sheet(this.name);
  final String name;
  final List<List<String>> rows = [];
}

/// Converts a spreadsheet (`.xlsx`) to PDF **locally** — pure Dart, all
/// platforms.
///
/// Preserved: every worksheet, cell values (text, numbers, booleans), the row /
/// column grid, and multiple sheets (one section per sheet, auto-paginated).
///
/// NOT reproduced: cell formatting / colours / fonts, column widths, merged
/// cells (shown in their top-left cell), charts, images, and **formulas** —
/// a formula cell shows its last-calculated value stored in the file (blank if
/// the file was never opened in a spreadsheet app). Non-Latin scripts need a
/// bundled Unicode font (see docs/CONVERSION.md).
///
/// Legacy `.xls` (binary) is not supported — re-save as `.xlsx`.
class ExcelToPdfService {
  const ExcelToPdfService({this.baseFont, this.boldFont});

  final pw.Font? baseFont;
  final pw.Font? boldFont;

  Future<Uint8List> convert(Uint8List xlsxBytes, {String? title}) async {
    final pkg = OoxmlPackage.open(xlsxBytes, kind: 'Excel');

    final sharedStrings = _sharedStrings(pkg);
    final sheets = _sheets(pkg, sharedStrings);

    if (sheets.every((s) => s.rows.isEmpty)) {
      throw const InvalidFileException(
        'This spreadsheet has no readable cells.',
      );
    }

    final wide = sheets.any((s) => s.rows.any((r) => r.length > 6));
    final doc = pw.Document(title: title ?? 'SH PDF export');
    doc.addPage(
      pw.MultiPage(
        pageFormat: wide ? PdfPageFormat.a4.landscape : PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        theme: pw.ThemeData.withFont(base: baseFont, bold: boldFont),
        build: (context) {
          final widgets = <pw.Widget>[];
          for (final sheet in sheets) {
            widgets.add(
              pw.Header(
                level: 0,
                text: sheet.name,
                textStyle: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            );
            if (sheet.rows.isEmpty) {
              widgets.add(
                pw.Text(
                  '(empty sheet)',
                  style: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey600,
                  ),
                ),
              );
            } else {
              final colCount = sheet.rows.fold<int>(
                0,
                (m, r) => r.length > m ? r.length : m,
              );
              final normalised = sheet.rows
                  .map((r) => [...r, ...List.filled(colCount - r.length, '')])
                  .toList();
              widgets.add(
                pw.TableHelper.fromTextArray(
                  data: normalised,
                  border: pw.TableBorder.all(
                    color: PdfColors.grey500,
                    width: 0.4,
                  ),
                  cellStyle: const pw.TextStyle(fontSize: 8),
                  headerStyle: pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  headerDecoration: const pw.BoxDecoration(
                    color: PdfColors.grey200,
                  ),
                  cellPadding: const pw.EdgeInsets.symmetric(
                    horizontal: 3,
                    vertical: 2,
                  ),
                  cellAlignment: pw.Alignment.centerLeft,
                ),
              );
            }
            widgets.add(pw.SizedBox(height: 18));
          }
          return widgets;
        },
      ),
    );

    return Uint8List.fromList(await doc.save());
  }

  List<String> _sharedStrings(OoxmlPackage pkg) {
    final doc = pkg.readXml('xl/sharedStrings.xml');
    if (doc == null) return const [];
    final out = <String>[];
    for (final si in doc.rootElement.findElements('si')) {
      // <si> may hold a single <t> or several <r><t> runs.
      final buf = StringBuffer();
      for (final t in si.findAllElements('t')) {
        buf.write(t.innerText);
      }
      out.add(buf.toString());
    }
    return out;
  }

  List<_Sheet> _sheets(OoxmlPackage pkg, List<String> sharedStrings) {
    final workbook = pkg.readXml('xl/workbook.xml');
    final rels = pkg.relationships('xl/_rels/workbook.xml.rels', baseDir: 'xl');

    final entries = <MapEntry<String, String>>[]; // name -> sheet path
    if (workbook != null) {
      for (final s in workbook.findAllElements('sheet')) {
        final name = s.getAttribute('name') ?? 'Sheet';
        final rid = s.getAttribute('r:id');
        final path = rid == null ? null : rels[rid];
        if (path != null && pkg.has(path)) {
          entries.add(MapEntry(name, path));
        }
      }
    }
    if (entries.isEmpty) {
      // Fall back to any worksheet parts we can find.
      for (final path in pkg.namesUnder('xl/worksheets/')) {
        if (path.endsWith('.xml')) {
          entries.add(MapEntry(path.split('/').last, path));
        }
      }
    }

    final sheets = <_Sheet>[];
    for (final entry in entries) {
      final sheet = _Sheet(entry.key);
      final doc = pkg.readXml(entry.value);
      if (doc == null) {
        sheets.add(sheet);
        continue;
      }
      for (final row in doc.findAllElements('row')) {
        final cells = <int, String>{};
        var maxCol = -1;
        for (final c in row.findElements('c')) {
          final ref = c.getAttribute('r') ?? '';
          final col = _colIndex(ref);
          final type = c.getAttribute('t');
          String value;
          if (type == 's') {
            final idx = int.tryParse(c.getElement('v')?.innerText ?? '');
            value = (idx != null && idx >= 0 && idx < sharedStrings.length)
                ? sharedStrings[idx]
                : '';
          } else if (type == 'inlineStr') {
            value =
                c
                    .getElement('is')
                    ?.findAllElements('t')
                    .map((t) => t.innerText)
                    .join() ??
                '';
          } else if (type == 'b') {
            value = (c.getElement('v')?.innerText == '1') ? 'TRUE' : 'FALSE';
          } else {
            // number, date serial, or formula result in <v>
            value = c.getElement('v')?.innerText ?? '';
          }
          cells[col] = value;
          if (col > maxCol) maxCol = col;
        }
        if (maxCol < 0) {
          sheet.rows.add(const []);
          continue;
        }
        sheet.rows.add([for (var i = 0; i <= maxCol; i++) cells[i] ?? '']);
      }
      // Trim trailing fully-empty rows.
      while (sheet.rows.isNotEmpty &&
          sheet.rows.last.every((c) => c.trim().isEmpty)) {
        sheet.rows.removeLast();
      }
      sheets.add(sheet);
    }
    return sheets;
  }

  /// "B12" -> 1, "AA3" -> 26.
  int _colIndex(String cellRef) {
    var result = 0;
    for (final code in cellRef.codeUnits) {
      if (code >= 65 && code <= 90) {
        result = result * 26 + (code - 64);
      } else if (code >= 97 && code <= 122) {
        result = result * 26 + (code - 96);
      } else {
        break;
      }
    }
    return result - 1 < 0 ? 0 : result - 1;
  }
}
