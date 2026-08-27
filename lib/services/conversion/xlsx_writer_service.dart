import 'dart:convert';
import 'dart:typed_data';

import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;

/// Generates a real `.xlsx` workbook from tabular-ish PDF text.
///
/// True table reconstruction from arbitrary PDFs is not reliably possible on
/// device. This is a **best-effort** extraction: each page becomes a worksheet,
/// each text line becomes a row, and the line is split into columns on runs of
/// 2+ spaces or tab characters (a common visual column separator in extracted
/// PDF text). The UI labels this tool "Partially Supported".
class XlsxWriterService {
  const XlsxWriterService();

  Uint8List fromPageTexts(List<String> pageTexts) {
    final workbook = xlsio.Workbook(0);
    try {
      if (pageTexts.isEmpty) {
        workbook.worksheets.addWithName('Sheet1');
      }
      for (var pageIndex = 0; pageIndex < pageTexts.length; pageIndex++) {
        final sheet = workbook.worksheets.addWithName('Page ${pageIndex + 1}');
        final lines = const LineSplitter()
            .convert(pageTexts[pageIndex])
            .where((l) => l.trim().isNotEmpty)
            .toList();

        for (var r = 0; r < lines.length; r++) {
          final cells = lines[r]
              .trim()
              .split(RegExp(r'(\t+| {2,})'))
              .where((c) => c.isNotEmpty)
              .toList();
          for (var c = 0; c < cells.length; c++) {
            final range = sheet.getRangeByIndex(r + 1, c + 1);
            final numeric = num.tryParse(cells[c].replaceAll(',', ''));
            if (numeric != null) {
              range.setNumber(numeric.toDouble());
            } else {
              range.setText(cells[c]);
            }
          }
        }
        sheet.getRangeByIndex(1, 1).autoFitColumns();
      }
      final bytes = workbook.saveAsStream();
      return Uint8List.fromList(bytes);
    } finally {
      workbook.dispose();
    }
  }
}
