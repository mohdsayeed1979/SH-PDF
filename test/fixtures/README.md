# Test fixtures

SH PDF's tests do **not** commit binary PDF files. Instead, valid PDFs are
generated in memory at test time by `test/support/pdf_fixtures.dart`
(`PdfFixtures.multiPage`, `.singlePage`, `.encrypt`, `.invalid`).

This keeps the repository clean (spec §53, §70) and guarantees the fixtures
match the engine version in use. If you need a real-world sample PDF for manual
testing, drop it in this folder locally — everything here except this file is
git-ignored.
