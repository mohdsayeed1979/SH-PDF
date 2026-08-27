# SH PDF — Handoff (for Antigravity or any next agent)

Read this first. It assumes no prior context.

---

## 0. Latest implementation status (v1.1.0+2, 2026‑08‑27)

**What changed since 1.0.0**

* **Document conversion is now real and on‑device** — no backend added:
  * Word → PDF, Excel → PDF (`Implemented`); PowerPoint → PDF, PDF → PowerPoint
    (`Partial`, honestly labelled). Engines:
    `lib/services/conversion/{word,excel,powerpoint}_to_pdf_service.dart`,
    `pdf_to_pptx_service.dart`, shared `ooxml.dart`.
  * Conversion architecture restructured (spec §8):
    `ConversionService` → `DocumentConversionBackend`
    (`LocalConversionBackend` active, `RemoteConversionBackend` optional).
  * The old `office_conversion_backend.dart` / `ComingSoonToolScreen` were
    removed. New screens: `office_to_pdf_screen.dart`,
    `pdf_to_powerpoint_screen.dart`.
  * Catalog statuses + `FeatureAvailability` updated; **no conversion is Coming
    Soon any more**.
* **Branding**: app icon generated from `assets/images/sh_icon.png` via
  `flutter_launcher_icons` (Android legacy + adaptive, iOS, web favicon/manifest).
  Name is **SH PDF** in web title/manifest, Android label, iOS bundle names.
* **Deployment**: `vercel.json` (Flutter‑web static, SDK cloned at build,
  output `build/web`, SPA rewrite), `.github/workflows/ci.yml`, hardened
  `.gitignore`.
* Auth copy → *"Authentication is not enabled yet."* Guest mode unchanged.
* Version → **1.1.0+2**.

**What was tested**

* `flutter analyze` clean; `dart format` clean; **`flutter test` → 54 passing**
  (1 skipped: live PDF rasterisation needs a platform renderer — covered
  instead by an injected‑fake test that validates the full `.pptx` structure and
  that every XML part is well‑formed).
* Conversion round‑trips: Word/Excel/PowerPoint → PDF produce valid PDFs
  containing the source text; PDF → PPTX produces a structurally complete,
  well‑formed package.
* Release builds re‑verified: **Web ✅, APK ✅ (63.7 MB), AAB ✅ (47.2 MB)**.
* Web build served locally: title/manifest/icons correct, engine boots, all
  assets 200, `assets/app_update.json` fetched.

**Still Coming Soon (unchanged, backend‑gated)**

* Sign in / Sign up / Forgot password / Delete account — need Supabase
  (`AUTHENTICATION.md`). Not faked.

**Known limitations of the new converters** (documented in‑app)

* Office → PDF reproduces *content* (text, tables, images), not exact
  fonts/colours/layout. Non‑Latin scripts need a bundled Unicode font — pass
  `baseFont`/`boldFont` to the services (`CONVERSION.md`).
* PDF → PowerPoint slides are **images**, not editable text.
* Legacy binary `.doc` / `.xls` / `.ppt` are rejected with guidance to re‑save
  as the modern format.
* `PdfToPptxService` output opens in Google Slides / LibreOffice; **verify once
  in Microsoft PowerPoint on a real machine** (couldn't be checked here).

**GitHub & Vercel** — see §GitHub / Vercel deployment near the end.

---

## 1. Project status

**Working, buildable foundation with real functionality.** Not a mockup.

* `flutter analyze` → **No issues found**.
* `flutter test` → **46 tests passing** (unit + widget).
* Release builds succeed: **Web**, **Android APK**, **Android AAB**.
* **iOS not built** — needs macOS + Xcode. Code is iOS‑compatible.
* **No manual on‑device run happened** in the build environment (no
  emulator/device/interactive session). A human pass is still required — see §11.

## 2. What is completed

* Full app shell, navigation, theming (light/dark/system), responsive layout.
* Local PDF engine: merge, split, delete pages, arrange (reorder/rotate/drop),
  rotate, number pages, compress (honest sizes), watermark (add + annotation
  removal), edit/annotate (overlays + undo/redo), protect, unlock.
* Conversions: PDF→Word (`.docx`), PDF→Excel (`.xlsx`), PDF→Images, Images→PDF.
* CV: structured editor + 3 PDF templates with live preview.
* Account: guest mode works; sign in/up/forgot/delete are complete UI with
  honest Coming‑Soon behaviour.
* Update system: version‑compare logic + optional/mandatory UI + configurable
  source.
* Tool search, favourites, recent history (local, metadata only).
* Docs (this folder) + tests + fixtures generator.

## 3. What remains

| Priority | Work | Pointer |
| --- | --- | --- |
| High | **Manual test pass on real Android + web** (§11 checklist). | — |
| High | Production Android signing (keystore). | `RELEASE.md` |
| High | App icon + splash (currently Flutter defaults). | `flutter_launcher_icons`, `flutter_native_splash` |
| Med | Route remaining UI strings through `AppLocalizations` (many English literals remain); verify Arabic RTL screen‑by‑screen. | `FEATURES.md` → Language row |
| Med | iOS build + release on a Mac. | `RELEASE.md` → iOS |
| Med | Conversion backend for Word/Excel/PPT→PDF and PDF→PPT. | `CONVERSION.md` |
| Med | Supabase: auth, cloud history, account deletion, remote update config. | `AUTHENTICATION.md`, `SUPABASE_FUTURE.md` |
| Low | Real update source (remote JSON / store APIs). | `APP_UPDATE_SYSTEM.md` |
| Low | Replace placeholder privacy/terms URLs in `AppInfo`. | `lib/core/constants/app_info.dart` |
| Low | Migrate `PdfPreview` deprecation if `printing` is upgraded. | — |

## 4. Known limitations (by design, documented in‑app)

* Cannot edit **existing** text in a PDF (overlay only).
* Cannot remove **flattened** watermarks (only annotations).
* "Smallest size" compression rasterises pages → text becomes an image.
* Structural compression often yields little on image‑heavy PDFs.
* PDF→Word reproduces **text**, not the original visual layout.
* PDF→Excel column detection is spacing‑based best‑effort.
* Office↔PDF / PDF→PPT need a backend (Coming Soon).

## 5. Known bugs / rough edges

* None blocking known. Watch items for the manual pass:
  * Android file providers that don't return bytes → handled with a clear error,
    but confirm on a few devices.
  * Very large PDFs on web (memory) — guarded for compress, not for every tool.
  * `merge` / `reorder` use template copy → interactive form fields / some
    annotations get flattened on output. Acceptable for scope; note if reported.
  * Raster features are unexercised by unit tests (VM can't rasterise) — verify
    PDF→Images and thumbnails visually.

## 6. Run the project

```bash
flutter pub get
flutter gen-l10n
flutter run                 # -d chrome  |  -d <android-id>
```

## 7. Build

```bash
flutter build apk --release        # build/app/outputs/flutter-apk/app-release.apk
flutter build appbundle --release  # build/app/outputs/bundle/release/app-release.aab
flutter build web --release        # build/web
```

Both Android artifacts are **debug‑signed** until a keystore is added
(`RELEASE.md`). We did not invent signing credentials.

## 8. Build iOS (on a Mac only)

```bash
flutter pub get
cd ios && pod install && cd ..
open ios/Runner.xcworkspace     # set Bundle ID + signing team
flutter build ipa --release
```

## 9. Important files

| Path | Why it matters |
| --- | --- |
| `lib/main.dart` | Builds `AppServices`, wires providers, `runApp`. |
| `lib/app/services_scope.dart` | **DI container** — swap implementations here (auth, conversion backend, update source). |
| `lib/app/app.dart` | `MaterialApp.router`, theme/locale, startup update check. |
| `lib/core/routing/app_router.dart` | All routes. |
| `lib/models/tool_catalog.dart` | **Single source of truth for every tool** (title, icon, category, status, keywords). |
| `lib/features/tools/tool_screen_registry.dart` | `buildToolScreen(id)` — id → screen. Add new tools here. |
| `lib/features/tools/tool_runner.dart` | `ToolRunnerMixin` — processing lifecycle every tool screen uses. |
| `lib/services/pdf/pdf_service.dart` | Core PDF operations. |
| `lib/services/conversion/*` | Conversions + `OfficeConversionBackend` interface. |
| `lib/services/update/app_update_service.dart` | Update decision logic + `UpdateConfigSource`. |
| `lib/services/auth/auth_service.dart` | `AuthService` interface + `GuestAuthService`. |
| `lib/core/widgets/coming_soon.dart` | `FeatureAvailability` flag set + Coming‑Soon UI. |
| `assets/app_update.json` | Update config (edit to test dialogs). |

## 10. Architecture decisions

* **Bytes everywhere.** `PickedFile` holds `Uint8List`; services take/return
  bytes → identical on mobile/desktop/web (no filesystem assumptions).
* **Syncfusion PDF** for the engine because it's pure Dart (works on web).
  Isolated behind `PdfService` so it can be replaced. *Check Syncfusion
  Community License eligibility before commercial release.*
* **Rasterisation isolated** in `PdfRasterService` (`printing`), since it needs a
  platform renderer.
* **Everything backend‑dependent is an interface** with an "unconfigured"
  implementation that fails honestly (`FeatureUnavailableException`) → reusable
  Coming‑Soon UI. No fake success anywhere.
* **`ToolRunnerMixin`** standardises the idle→processing→success/failed flow and
  recent‑history recording, so new tool screens are small.
* **Local‑first / privacy.** Nothing is uploaded. History is metadata only.
* **Deprecations:** `Radio*` groups use the new `RadioGroup` API.

## 11. Manual test pass needed (do this before shipping)

For each, on Android device + Chrome:

* [ ] Pick 1 PDF, multiple PDFs, a large PDF, a non‑PDF (expect friendly error),
      filenames with spaces / special chars, duplicate names.
* [ ] Merge (reorder, remove, merge, open/share/save result).
* [ ] Split — ranges, every page, extract; bad range shows validation error.
* [ ] Delete pages — select/deselect all, confirm dialog, can't delete all.
* [ ] Arrange — drag reorder, rotate a page, drop a page, save.
* [ ] Rotate — all vs selected, each direction.
* [ ] Number pages — each position, format, start number.
* [ ] Compress — all 3 levels; verify the reported sizes match the saved file;
      verify "no reduction" message when it can't shrink.
* [ ] Watermark — text/opacity/rotation/position on a multi‑page PDF.
* [ ] Remove watermark — annotation case + flattened case (see the message).
* [ ] Edit PDF — add text/image/shape/highlight, undo/redo, apply, open result.
* [ ] Protect — length + mismatch validation; open result in another viewer with
      the password.
* [ ] Unlock — correct password works; wrong password → "Incorrect password".
* [ ] PDF→Word — open the `.docx` in Word/Docs; text present.
* [ ] PDF→Excel — open the `.xlsx`; sheets per page.
* [ ] PDF→Images — page count matches; images look right; save/share.
* [ ] Images→PDF — reorder, page size options, output opens.
* [ ] **Word→PDF** — pick a `.docx` with headings + a table + an image; output
      opens; content present. Try a `.doc` → friendly "re‑save as .docx" error.
* [ ] **Excel→PDF** — multi‑sheet `.xlsx`; every sheet + values present.
* [ ] **PowerPoint→PDF** — multi‑slide `.pptx`; one page per slide; text+images.
* [ ] **PDF→PowerPoint** — 1‑page and multi‑page PDF; open the `.pptx` in
      Microsoft PowerPoint, Google Slides and LibreOffice; slide count matches.
* [ ] CV — fill, save, reopen (persisted); Design CV → export each template.
* [ ] Coming‑Soon: Sign in/up, Forgot, Delete account — all show
      "Authentication is not enabled yet", none fake success.
* [ ] Update: set `assets/app_update.json` to optional → dialog once; to
      mandatory → blocking screen; malformed → no prompt.
* [ ] Layout: every screen on phone / tablet / desktop widths — no overflow, no
      clipped text, no stretched images, tap targets OK, light + dark.
* [ ] Navigation: bottom nav (mobile) / rail (wide); back behaviour; deep link
      `/tool/<id>`.

## 12. Recommended next steps (in order)

1. Do §11. Fix anything it surfaces (smallest safe changes — spec §71).
2. Add a splash screen + production Android signing (icon is done); ship an
   internal test‑track AAB.
3. Deploy web to Vercel (§15) and do a visual pass on the live URL.
4. Localisation pass: route strings through `AppLocalizations`, verify RTL;
   optionally bundle a Unicode font for non‑Latin document conversion.
5. iOS build on a Mac; TestFlight.
6. Supabase (`SUPABASE_FUTURE.md`) — auth + history + account deletion.
7. Real update source (`APP_UPDATE_SYSTEM.md`).
8. *(Optional)* Remote conversion backend for pixel‑perfect Office → PDF —
   `RemoteConversionBackend` interface already exists (`CONVERSION.md`).

## 13. Dependencies

See `pubspec.yaml`. Notables: `syncfusion_flutter_pdf` / `_pdfviewer` / `_xlsio`
(PDF/xlsx, pure Dart — **licence check**), `pdf` + `printing` (build/raster),
`file_picker`, `file_saver`, `share_plus`, `provider`, `go_router`,
`shared_preferences`, `image`, `archive` + `xml` (docx), `url_launcher`,
`package_info_plus`, `intl`.

## 14. Environment variables

None required today — the guest/local build needs no secrets, including for
Vercel. Planned (all via `--dart-define`, never committed):
`SUPABASE_URL`, `SUPABASE_ANON_KEY`, `CONVERT_ENDPOINT`, `UPDATE_URL`.

## 15. GitHub / Vercel deployment

* **Repository**: https://github.com/mohdsayeed1979/SH-PDF (branch `main`).
* **Icon source**: `assets/images/sh_icon.png` (square master) +
  `assets/images/sh_icon_foreground.png` (padded, for the Android adaptive
  icon). Regenerate: `dart run flutter_launcher_icons`.
* **CI**: `.github/workflows/ci.yml` — format + `flutter analyze` +
  `flutter test` + `flutter build web --release` on every push/PR; uploads the
  web build as an artifact.
* **Web deploy (Vercel)**: `vercel.json` drives it — Vercel has no Flutter SDK,
  so the `buildCommand` clones Flutter `3.35.3` at build time, runs
  `flutter build web --release`, and serves `outputDirectory: build/web`.
  * SPA routing: `rewrites` send unmatched paths to `/index.html` so
    `/tools`, `/tool/merge_pdf`, etc. don't 404.
  * Cache headers: hashed assets immutable; `index.html` /
    `flutter_service_worker.js` / `version.json` no‑cache.
  * Dashboard: New Project → import the repo → Framework Preset **Other** →
    accept the `vercel.json` build/output/install → deploy. **No env vars.**
  * `build/` is git‑ignored; Vercel builds fresh each push.
* **Web build process locally**: `flutter build web --release` → `build/web`.
  Serve any static server; on a plain server deep links 404 (expected — Vercel
  handles the rewrite). First Vercel build ~2–4 min (SDK download).
* **Web limitations to expect**: browser download prompt for saved files
  (`file_saver`); very large PDFs (>~60 MB) can exhaust tab memory;
  `printing`/rasterisation uses pdf.js on web; no OS share sheet (falls back to
  download). Document any new ones found on the live URL.
