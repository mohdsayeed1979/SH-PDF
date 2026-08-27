import 'package:flutter_test/flutter_test.dart';
import 'package:sh_pdf/core/errors/app_exception.dart';
import 'package:sh_pdf/services/pdf/pdf_service.dart';

import '../support/pdf_fixtures.dart';

void main() {
  const pdf = PdfService();

  test('inspect reports the page count of a normal PDF', () async {
    final bytes = await PdfFixtures.multiPage(4);
    final info = await pdf.inspect(bytes);
    expect(info.pageCount, 4);
    expect(info.isEncrypted, isFalse);
  });

  test('inspect flags an invalid file', () async {
    expect(
      () => pdf.inspect(PdfFixtures.invalid()),
      throwsA(isA<InvalidFileException>()),
    );
  });

  test('merge concatenates page counts', () async {
    final a = await PdfFixtures.multiPage(2);
    final b = await PdfFixtures.multiPage(3);
    final merged = await pdf.merge([a, b]);
    expect((await pdf.inspect(merged)).pageCount, 5);
  });

  test('merge rejects a single input', () async {
    final a = await PdfFixtures.multiPage(2);
    expect(() => pdf.merge([a]), throwsA(isA<AppException>()));
  });

  test('extractPages keeps only the requested pages in order', () async {
    final src = await PdfFixtures.multiPage(6);
    final out = await pdf.extractPages(src, [5, 1, 2]);
    expect((await pdf.inspect(out)).pageCount, 3);
  });

  test('deletePages removes the requested pages', () async {
    final src = await PdfFixtures.multiPage(5);
    final out = await pdf.deletePages(src, {2, 4});
    expect((await pdf.inspect(out)).pageCount, 3);
  });

  test('deletePages refuses to remove every page', () async {
    final src = await PdfFixtures.multiPage(2);
    expect(() => pdf.deletePages(src, {1, 2}), throwsA(isA<AppException>()));
  });

  test('splitEveryPage yields one document per page', () async {
    final src = await PdfFixtures.multiPage(3);
    final parts = await pdf.splitEveryPage(src);
    expect(parts.length, 3);
    for (final p in parts) {
      expect((await pdf.inspect(p)).pageCount, 1);
    }
  });

  test('rotatePages returns a valid document', () async {
    final src = await PdfFixtures.multiPage(2);
    final out = await pdf.rotatePages(src, turn: QuarterTurn.cw90);
    expect((await pdf.inspect(out)).pageCount, 2);
  });

  test('addTextWatermark keeps the page count and produces output', () async {
    final src = await PdfFixtures.multiPage(2);
    final out = await pdf.addTextWatermark(
      src,
      const WatermarkOptions(text: 'DRAFT'),
    );
    expect(out.length, greaterThan(0));
    expect((await pdf.inspect(out)).pageCount, 2);
  });

  test('addPageNumbers keeps the page count', () async {
    final src = await PdfFixtures.multiPage(3);
    final out = await pdf.addPageNumbers(src, const PageNumberOptions());
    expect((await pdf.inspect(out)).pageCount, 3);
  });

  test('protect then unlock round-trips with the correct password', () async {
    final src = await PdfFixtures.multiPage(2);
    final locked = await pdf.protect(src, userPassword: 'secret12');
    expect(await pdf.isPasswordProtected(locked), isTrue);

    final unlocked = await pdf.unlock(locked, password: 'secret12');
    expect(await pdf.isPasswordProtected(unlocked), isFalse);
  });

  test(
    'unlock with the wrong password throws IncorrectPasswordException',
    () async {
      final src = await PdfFixtures.multiPage(1);
      final locked = await pdf.protect(src, userPassword: 'secret12');
      expect(
        () => pdf.unlock(locked, password: 'wrong'),
        throwsA(isA<IncorrectPasswordException>()),
      );
    },
  );

  test('protect rejects a too-short password', () async {
    final src = await PdfFixtures.multiPage(1);
    expect(
      () => pdf.protect(src, userPassword: 'ab'),
      throwsA(isA<AppException>()),
    );
  });

  test('extractTextPerPage returns text for each page', () async {
    final src = await PdfFixtures.multiPage(2, prefix: 'Heading');
    final pages = await pdf.extractTextPerPage(src);
    expect(pages.length, 2);
    expect(pages.first.contains('Heading 1'), isTrue);
  });
}
