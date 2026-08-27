# Changelog

All notable changes to SH PDF. Follows semantic versioning.

## [1.1.0+2] — 2026-08-27

### Added — document conversion (all on‑device, no backend)
* **Word → PDF** — `WordToPdfService`: parses `.docx` OOXML (paragraphs,
  headings, bold/italic/underline, alignment, lists, tables, inline images) and
  renders with the `pdf` package.
* **Excel → PDF** — `ExcelToPdfService`: parses `.xlsx` (shared strings, every
  sheet, cell values, grid) into paginated PDF tables; landscape when wide.
* **PowerPoint → PDF** — `PowerPointToPdfService`: one PDF page per slide, in
  order, with each slide’s text and images.
* **PDF → PowerPoint** — `PdfToPptxService`: renders each page to an image and
  builds a genuine, valid `.pptx` (one image per slide). Labelled clearly: the
  slide content is an image, not editable text.
* `ooxml.dart` — shared OOXML (Zip + XML + relationships + EMU) helpers.

### Changed
* Conversion architecture restructured per spec §8:
  `ConversionService` → `DocumentConversionBackend`
  (`LocalConversionBackend` wired now, `RemoteConversionBackend` optional).
  Replaces the previous `OfficeConversionBackend` /
  `UnconfiguredOfficeConversionBackend`.
* `word_to_pdf`, `excel_to_pdf` tools: **Coming Soon → Implemented**.
  `powerpoint_to_pdf`, `pdf_to_powerpoint`: **Coming Soon → Partial** (honest
  labels in‑app and in `docs/FEATURES.md`).
* `FeatureAvailability` no longer gates any conversion — only account features.
* Auth "coming soon" copy → *"Authentication is not enabled yet."* (spec §10).
  Guest mode unchanged and fully functional.
* App version → 1.1.0+2; `AppInfo` and `assets/app_update.json` updated.

### Added — branding & deployment
* App icon: `flutter_launcher_icons` wired to `assets/images/sh_icon.png`
  (+ padded `sh_icon_foreground.png` for the Android adaptive icon). Generated
  Android (legacy + adaptive), iOS AppIcon, and web favicon/manifest icons.
* Branding fixed everywhere: web `<title>` + `apple-mobile-web-app-title`,
  `web/manifest.json` name/short_name, Android `android:label`, iOS
  `CFBundleName` / `CFBundleDisplayName` → **SH PDF**.
* `vercel.json` — Flutter‑web static deployment (SDK cloned at build time,
  output `build/web`, SPA rewrite to `/index.html`, cache headers).
* `.github/workflows/ci.yml` — format + analyze + test + web build on push/PR.
* `.gitignore` hardened for secrets (`.env*`, `*.jks`, `*.keystore`,
  `key.properties`, service‑account JSON, `.vercel/`).

### Tests
* `test/unit/conversion_service_test.dart` rewritten: Word/Excel/PowerPoint → PDF
  round‑trips (valid PDF + source text present), PDF → PPTX package structure +
  every XML part well‑formed, backend configuration, legacy‑format rejection.
* Full suite: **54 passing**, `flutter analyze` clean, `dart format` clean.

## [1.0.0] — 2026-08-27

Initial production foundation.

### Added — architecture
* Feature‑first, layered structure (`core / models / services / repositories /
  state / features / app`).
* DI container `AppServices` + `ServicesScope`; `provider` for `ChangeNotifier`s.
* `go_router` with an adaptive shell (bottom nav ↔ navigation rail).
* Design tokens (`AppColors/Spacing/Radius/Shadows/Typography`) → light/dark
  `AppTheme`.
* Responsive primitives (`Breakpoints`, `ContentBounds`, `AdaptiveGrid`);
  clamped text scaling.
* Typed error model (`AppException` + subclasses); no stack traces in UI.
* Reusable UX: `FilePickArea`, `SelectedFileTile`, `LoadingView`, `ErrorView`,
  `EmptyState`, `ResultPanel`, `ToolScaffold`, `ComingSoonView/Badge/Dialog`,
  `ToolRunnerMixin` + `RunStateArea`.
* `l10n` scaffolding (`app_en.arb`, `app_ar.arb`), Arabic/RTL enabled.

### Added — PDF engine (local, all platforms)
* Merge, Split (ranges / every page / extract), Delete pages, Arrange
  (drag reorder + per‑page rotate + drop), Rotate, Number pages.
* Compress — 3 levels, structural vs. rasterise; **reports real before/after
  sizes, never a fake reduction**.
* Add watermark (text; colour/size/opacity/rotation/position).
* Remove watermark — annotation removal only, with clear limitation messaging.
* Edit PDF — additive text/image/shape/highlight overlays with undo/redo.
* Edit Text in PDF — overlay‑only, limitation documented.
* Protect (AES‑256) / Unlock (correct‑password‑only, no cracking).

### Added — conversion
* PDF → Word — real editable `.docx` (hand‑built OOXML, no native dep).
* PDF → Excel — real `.xlsx`, best‑effort table split (labelled Partial).
* PDF → Images (PNG/JPG, DPI selectable); Images → PDF (reorder, page size, fit).
* `OfficeConversionBackend` interface for Word/Excel/PPT → PDF and PDF → PPT —
  **Coming Soon**, no fake output.

### Added — CV
* Structured CV editor (local JSON persistence).
* Design CV — 3 PDF templates (Modern / Minimal / Classic) with live preview.

### Added — account & update
* Guest mode (fully functional). Sign in / Sign up / Forgot password / Delete
  account — complete validated UI, **Coming Soon** behaviour, never fakes auth.
* `AppUpdateService` — pure version‑compare logic (up‑to‑date / optional /
  mandatory / unknown); configurable `UpdateConfigSource`
  (`assets/app_update.json` default); optional dialog + mandatory blocking
  screen.

### Added — app
* Home dashboard, All Tools (categorised + search), dedicated tool Search,
  Documents (favourites + recent, local, metadata‑only, clearable), Student
  Services, Settings, About, Account.
* Favourites + recent history (local only).

### Tooling / quality
* `flutter analyze` → 0 issues. `flutter test` → 46 tests passing (unit +
  widget). Release builds: Web ✅, APK ✅, AAB ✅. iOS: code‑compatible, not
  built (no macOS).

### Not included (de‑scoped by product owner)
* Audio Transcription, Research & Project Reports, Letter Services.

### Known limitations
See `docs/FEATURES.md` and `docs/TESTING.md` → "Not verified".
