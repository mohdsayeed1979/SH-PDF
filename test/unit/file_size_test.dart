import 'package:flutter_test/flutter_test.dart';
import 'package:sh_pdf/core/utils/file_size.dart';

void main() {
  group('formatBytes', () {
    test('formats across units', () {
      expect(formatBytes(0), '0 B');
      expect(formatBytes(512), '512 B');
      expect(formatBytes(1024), '1.0 KB');
      expect(formatBytes(1536), '1.5 KB');
      expect(formatBytes(18 * 1024 * 1024), '18.0 MB');
    });
  });

  group('reductionPercent', () {
    test('returns positive percentage on real reduction', () {
      expect(reductionPercent(1000, 400), closeTo(60, 0.001));
    });

    test('never reports a negative saving', () {
      expect(reductionPercent(400, 1000), 0);
      expect(reductionPercent(1000, 1000), 0);
      expect(reductionPercent(0, 0), 0);
    });
  });
}
