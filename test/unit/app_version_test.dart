import 'package:flutter_test/flutter_test.dart';
import 'package:sh_pdf/core/utils/app_version.dart';

void main() {
  group('AppVersion.tryParse', () {
    test('parses plain, v-prefixed and build-suffixed strings', () {
      expect(AppVersion.tryParse('1.2.3').toString(), '1.2.3');
      expect(AppVersion.tryParse('v2.0.0').toString(), '2.0.0');
      expect(AppVersion.tryParse('1.0.0+42').toString(), '1.0.0');
      expect(AppVersion.tryParse('1.4').toString(), '1.4.0');
    });

    test('returns null for nonsense', () {
      expect(AppVersion.tryParse('abc'), isNull);
      expect(AppVersion.tryParse(''), isNull);
      expect(AppVersion.tryParse(null), isNull);
      expect(AppVersion.tryParse('1.2.3.4'), isNull);
    });
  });

  group('ordering', () {
    test('compares by major, then minor, then patch', () {
      expect(AppVersion.parse('1.0.0') < AppVersion.parse('1.0.1'), isTrue);
      expect(AppVersion.parse('1.2.0') > AppVersion.parse('1.1.9'), isTrue);
      expect(AppVersion.parse('2.0.0') > AppVersion.parse('1.9.9'), isTrue);
      expect(AppVersion.parse('1.0.0') == AppVersion.parse('1.0.0'), isTrue);
      expect(AppVersion.parse('1.0.0') <= AppVersion.parse('1.0.0'), isTrue);
    });
  });
}
