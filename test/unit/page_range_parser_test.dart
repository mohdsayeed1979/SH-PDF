import 'package:flutter_test/flutter_test.dart';
import 'package:sh_pdf/core/errors/app_exception.dart';
import 'package:sh_pdf/core/utils/page_range_parser.dart';

void main() {
  group('PageRangeParser', () {
    test('parses single pages and ranges, sorted and de-duplicated', () {
      final result = PageRangeParser.parse('3, 1-2, 2, 5', pageCount: 10);
      expect(result, [1, 2, 3, 5]);
    });

    test('accepts newlines and multiple spaces as separators', () {
      final result = PageRangeParser.parse('1-2\n\n4    5', pageCount: 10);
      expect(result, [1, 2, 4, 5]);
    });

    test('rejects an empty expression', () {
      expect(
        () => PageRangeParser.parse('   ', pageCount: 5),
        throwsA(isA<AppException>()),
      );
    });

    test('rejects out-of-range pages', () {
      expect(
        () => PageRangeParser.parse('12', pageCount: 10),
        throwsA(isA<AppException>()),
      );
      expect(
        () => PageRangeParser.parse('0', pageCount: 10),
        throwsA(isA<AppException>()),
      );
    });

    test('rejects reversed ranges', () {
      expect(
        () => PageRangeParser.parse('8-3', pageCount: 10),
        throwsA(isA<AppException>()),
      );
    });

    test('rejects garbage tokens', () {
      expect(
        () => PageRangeParser.parse('1-2-3', pageCount: 10),
        throwsA(isA<AppException>()),
      );
      expect(
        () => PageRangeParser.parse('abc', pageCount: 10),
        throwsA(isA<AppException>()),
      );
    });

    test('isValid mirrors parse', () {
      expect(PageRangeParser.isValid('1-5', pageCount: 5), isTrue);
      expect(PageRangeParser.isValid('1-9', pageCount: 5), isFalse);
    });
  });
}
