import '../errors/app_exception.dart';

/// Parses page-range expressions like:
///
/// ```text
/// 1-5
/// 8-10
/// 15
/// 20-25
/// ```
///
/// Accepts commas, whitespace and newlines as separators. Page numbers are
/// 1-based in the input; the returned list is a sorted, de-duplicated list of
/// 1-based page numbers. Throws [AppException] with a clear message on any
/// invalid token or out-of-bounds value.
class PageRangeParser {
  const PageRangeParser._();

  /// [pageCount] is the number of pages in the document, used for validation.
  static List<int> parse(String input, {required int pageCount}) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      throw const AppException(
        'Enter at least one page or range.',
        code: 'empty_range',
      );
    }
    if (pageCount <= 0) {
      throw const AppException('The document has no pages.', code: 'no_pages');
    }

    final tokens = trimmed
        .split(RegExp(r'[,\s]+'))
        .where((t) => t.isNotEmpty)
        .toList();

    final pages = <int>{};
    for (final token in tokens) {
      final rangeMatch = RegExp(r'^(\d+)\s*-\s*(\d+)$').firstMatch(token);
      final singleMatch = RegExp(r'^(\d+)$').firstMatch(token);

      if (singleMatch != null) {
        final p = int.parse(singleMatch.group(1)!);
        _checkBounds(p, pageCount);
        pages.add(p);
      } else if (rangeMatch != null) {
        final start = int.parse(rangeMatch.group(1)!);
        final end = int.parse(rangeMatch.group(2)!);
        _checkBounds(start, pageCount);
        _checkBounds(end, pageCount);
        if (start > end) {
          throw AppException(
            'Range "$token" is invalid — the first page is greater than the last.',
            code: 'reversed_range',
          );
        }
        for (var p = start; p <= end; p++) {
          pages.add(p);
        }
      } else {
        throw AppException(
          '"$token" is not a valid page or range.',
          code: 'bad_token',
        );
      }
    }

    final result = pages.toList()..sort();
    return result;
  }

  /// Returns `true` when [input] parses cleanly for the given [pageCount].
  static bool isValid(String input, {required int pageCount}) {
    try {
      parse(input, pageCount: pageCount);
      return true;
    } on AppException {
      return false;
    }
  }

  static void _checkBounds(int page, int pageCount) {
    if (page < 1) {
      throw const AppException('Page numbers start at 1.', code: 'below_min');
    }
    if (page > pageCount) {
      throw AppException(
        'Page $page is out of range — the document has $pageCount page'
        '${pageCount == 1 ? '' : 's'}.',
        code: 'above_max',
      );
    }
  }
}
