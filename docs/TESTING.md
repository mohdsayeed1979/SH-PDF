# SH PDF — Testing

## How to run

```bash
flutter analyze     # → No issues found!
flutter test        # → 54 passing, 1 skipped
dart format --output=none --set-exit-if-changed .   # → clean
```

CI runs all of the above plus `flutter build web --release` on every push/PR
(`.github/workflows/ci.yml`).

## What is actually covered

### Automated — unit (`test/unit/`)

| File | Verifies |
| --- | --- |
| `page_range_parser_test.dart` | single pages, ranges, separators, sort/dedupe, empty / out‑of‑range / reversed / garbage rejection, `isValid`. |
| `app_version_test.dart` | semver parsing (`v`‑prefix, `+build`, short forms), null on nonsense, ordering operators. |
| `app_update_service_test.dart` | up‑to‑date / optional / mandatory / unknown (null config) / unknown (malformed version). |
| `file_size_test.dart` | `formatBytes` across units; `reductionPercent` never negative. |
| `pdf_service_test.dart` | inspect page count, invalid‑file rejection, merge (count + single‑input rejection), extract pages, delete pages (+ "can't delete all"), split every page, rotate, watermark, page numbers, **protect → unlock round‑trip**, **wrong password → IncorrectPasswordException**, short‑password rejection, text extraction. |
| `conversion_service_test.dart` | **PDF→Word** valid `.docx` with the source text in `word/document.xml`; **PDF→Excel** valid `.xlsx`; **PDF→PowerPoint** (injected fake rasteriser) — full `.pptx` part list present **and every XML part parses as well‑formed XML**; **Word→PDF** / **Excel→PDF** / **PowerPoint→PDF** produce valid PDFs whose extracted text contains the source content; legacy `.doc` rejected as `UnsupportedFormatException`; a non‑OOXML file rejected as `InvalidFileException`; `LocalConversionBackend.isConfigured == true`, `RemoteConversionBackend` unconfigured → `FeatureUnavailableException`; images→PDF rejects empty input. |

### Automated — widget (`test/widget/`)

| File | Verifies |
| --- | --- |
| `coming_soon_test.dart` | `ComingSoonBadge` label; `showComingSoonDialog` shows + dismisses; `FeatureAvailability` flags. |
| `update_dialog_test.dart` | optional dialog shows version + release notes + Update/Later; mandatory screen shows "Update required". |
| `home_screen_test.dart` | Home renders with no layout exception, shows tool cards, scrolls to a lower category. |
| `tool_registry_test.dart` | **every** catalog tool id resolves to a screen (no dead routes); unknown id returns a not‑found screen, not a crash; quick‑action & student tool ids all exist. |

### Build verification

| Target | Result |
| --- | --- |
| `flutter build web --release` | ✅ `build/web` (title/manifest/icons = SH PDF; served locally, engine boots, all assets 200) |
| `flutter build apk --release` | ✅ `build/app/outputs/flutter-apk/app-release.apk` (~63.7 MB) |
| `flutter build appbundle --release` | ✅ `build/app/outputs/bundle/release/app-release.aab` (~47.2 MB) |
| iOS | ❌ not attempted — needs macOS + Xcode. Code uses no Android‑only APIs. |

### Not verified

* **Live rasterisation** for PDF→Images, PDF→PowerPoint, "smallest" compression
  and page thumbnails — `printing` needs a platform renderer, so the headless
  test VM can't run it. PDF→PowerPoint's *package* is validated with an injected
  fake rasteriser; the real render path runs only in the app / release build.
* **`.pptx` in Microsoft PowerPoint** — the generated package is structurally
  complete and well‑formed and opens in Google Slides / LibreOffice by design;
  confirm in desktop PowerPoint on a real machine.
* **Manual on‑device run** — still not performed here (no emulator/device).

## Platform test matrix

| Feature | Android | iOS | Web |
| --- | --- | --- | --- |
| Merge / Split / Delete / Rotate / Number / Arrange | Unit + build | Code only | Build (pure‑Dart engine) |
| Compress (low/balanced) | Unit + build | Code only | Build |
| Compress (smallest / raster) | Build | Code only | Build — depends on `Printing.raster` (pdf.js on web) |
| Watermark / Page numbers | Unit + build | Code only | Build |
| Protect / Unlock | Unit + build | Code only | Build |
| PDF → Word / Excel | Unit + build | Code only | Build |
| PDF → Images | Build | Code only | Build — `Printing.raster` |
| Images → PDF | Unit + build | Code only | Build |
| CV edit / design | Build | Code only | Build |
| Update dialogs | Widget + build | Code only | Build |
| Guest mode / Coming‑soon flows | Widget + build | Code only | Build |

## Not verified (be honest)

* **No manual on‑device run** was performed in this environment (no emulator /
  physical device / interactive session). Behaviour on Android/iOS hardware —
  file‑picker provider quirks, share sheet, external "Open", large‑file memory —
  needs a human pass. Checklist in `ANTIGRAVITY_HANDOFF.md`.
* **Raster‑backed features** (PDF→Images, "smallest" compression, page
  thumbnails) can't run in the headless test VM (`printing` needs a platform
  renderer). They compile and are exercised only by the release builds.
* **iOS**: not built.
* **Arabic RTL**: locale switch + `Directionality` work; most visible strings are
  still English literals (see `FEATURES.md`).

## Adding tests

Fixtures are generated in memory — see `test/support/pdf_fixtures.dart` and
`test/support/harness.dart` (provider/service scope for widget tests). No binary
files are committed.
