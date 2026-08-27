# SH PDF — Feature status

Status vocabulary (spec §73): **Implemented** (real, working), **Partial**
(works with documented limits), **Coming Soon** (UI + service interface only,
needs a backend). "Tested" = covered by automated tests and/or a successful
release build. No feature is marked Implemented on the strength of UI alone.

Platforms: Android build ✅, Web build ✅, iOS = code‑compatible, build needs
macOS/Xcode (not run here).

---

## Core PDF tools

| Feature | Status | Android | iOS | Web | Notes |
| --- | --- | --- | --- | --- | --- |
| Merge PDF | Implemented | Build + unit tests | Code only | Build | Order + reorder + remove; page counts shown. |
| Split PDF (ranges / every page / extract) | Implemented | Build + unit tests | Code only | Build | Ranges validated by `PageRangeParser` before processing. |
| Delete pages | Implemented | Build + unit tests | Code only | Build | Thumbnail selection, select/deselect all, confirm dialog, can't delete every page. |
| Arrange pages (reorder / rotate / drop) | Implemented | Build | Code only | Build | Drag‑reorder list with thumbnails; per‑page rotate + remove. |
| Rotate pages | Implemented | Build + unit tests | Code only | Build | CW / CCW / 180°, all or selected. |
| Number pages | Implemented | Build + unit tests | Code only | Build | 6 positions, start number, format, font size, margin. |
| Compress PDF | Implemented | Build | Code only | Build | 3 levels. Low/Balanced = structural (text kept). Smallest = rasterise to JPEG (text becomes image — warned). **Reports real before/after; returns original unchanged if no reduction.** |
| Add watermark | Implemented | Build + unit tests | Code only | Build | Text, colour, size, opacity, rotation, position; all pages. |
| Remove watermark | Partial | Build | Code only | Build | Removes watermark **annotations** only. Flattened/painted watermarks cannot be removed on‑device — clearly explained in‑app. |
| Edit PDF (annotate) | Partial | Build | Code only | Build | Additive overlays: text, image, rectangle, line, highlight; undo/redo. Cannot edit existing text objects. |
| Edit Text in PDF | Partial | Build | Code only | Build | Text overlay only. Editing existing PDF text is not supported by the cross‑platform engine — stated in‑app + here. |
| Protect PDF (password) | Implemented | Build + unit tests | Code only | Build | AES‑256. Password validated (length + match), never stored/logged. |
| Unlock PDF | Implemented | Build + unit tests | Code only | Build | Requires the correct password; wrong password → "Incorrect password". No cracking. |

## Conversion

| Feature | Status | Notes |
| --- | --- | --- |
| PDF → Word (.docx) | Implemented | Real editable `.docx` built as OOXML (no native dep). Text per page; page breaks between pages. Original visual layout is **not** reproduced (documented). Unit‑tested (valid zip + text round‑trip). |
| PDF → Excel (.xlsx) | Partial | Real `.xlsx` via `syncfusion_flutter_xlsio`. One sheet per page; columns split on 2+ spaces / tabs — best‑effort, review before use. (Distinct from **Excel → PDF**, which is Implemented.) |
| PDF → Images (PNG/JPG) | Implemented | Per‑page raster via `printing`. DPI + format selectable. One file per page. |
| Images → PDF | Implemented | Multiple images, reorder, page size (match / A4 / Letter), fit. Unit‑tested (empty selection rejected). |
| Word → PDF | Implemented | On‑device OOXML parsing (`WordToPdfService`). Preserves text, headings, bold/italic/underline, alignment, lists, tables and inline images. Not reproduced: exact fonts/colours/theme, headers/footers, text boxes, columns; non‑Latin scripts need a bundled font. Legacy `.doc` rejected with guidance. Unit‑tested (valid PDF + text round‑trip). Android/Web: tested via tests + build. |
| Excel → PDF | Implemented | On‑device OOXML parsing (`ExcelToPdfService`). Every sheet, all cell values, the grid; multiple sheets auto‑paginated. Not reproduced: styling, column widths, merged cells, charts, images; formula cells show their last saved value. Legacy `.xls` rejected. Unit‑tested (valid PDF + values present). |
| PowerPoint → PDF | Partial | On‑device OOXML parsing (`PowerPointToPdfService`). One page per slide, slide order, each slide’s text + images. Not reproduced: exact layout, theme, tables, charts, animations, notes — readable export, not pixel‑perfect. Legacy `.ppt` not supported. Unit‑tested (valid PDF + slide text present). |
| PDF → PowerPoint | Partial | On‑device (`PdfToPptxService`). Each page rendered to an image on its own slide; produces a genuine, valid `.pptx`. **Slide content is an image, not editable text** (labelled in‑app). Unit‑tested: full package structure + every XML part well‑formed (with an injected rasteriser). Live rasterisation runs in the app/build, not the headless test VM. |

## CV & Documents

| Feature | Status | Notes |
| --- | --- | --- |
| Edit CV | Implemented | Structured editor (personal, summary, experience, education, projects, skills, languages, certifications, references). Saved locally as JSON. |
| Design CV | Implemented | 3 templates (Modern / Minimal / Classic) → PDF via `pdf` package, with live `PdfPreview` + share/save. |
| Student Services | Implemented | Curated list of existing tools (spec §22). |

## Account & update

| Feature | Status | Notes |
| --- | --- | --- |
| Guest mode | Implemented | Every tool works with no account. |
| Sign in / Sign up / Forgot password | Coming Soon | Full validated forms; submitting shows "coming soon" — never fakes auth. |
| Delete account | Coming Soon | Shown in Account + Settings with explanation. Architecture (`AuthService.deleteAccount`) in place. |
| App update system | Implemented | Version compare logic unit‑tested (up‑to‑date / optional / mandatory / unknown / malformed). Optional dialog + mandatory blocking screen. Update **source** is configurable (`assets/app_update.json` by default). |

## Settings & platform

| Feature | Status | Notes |
| --- | --- | --- |
| Light / Dark / System theme | Implemented | Persisted. |
| Language (English / Arabic, RTL) | Partial | `l10n` files present (`app_en.arb`, `app_ar.arb`), locale switch persisted, RTL handled by Flutter. UI strings are not yet fully routed through `AppLocalizations` — English literals remain in many widgets. |
| Tool search | Implemented | Keyword match over title / description / category / keywords. |
| Favourites | Implemented | Local, no account. |
| Recent history | Implemented | Local, metadata only, "Clear history". |
| Responsive layout | Implemented | 1/2/3/4‑column grids, rail vs. bottom nav, clamped text scale. |

## Still Coming Soon (and why)

| Feature | Why it stays gated |
| --- | --- |
| Sign in / Sign up / Forgot password | Needs an authentication backend (Supabase). Forms are complete and validated; submitting shows *"Authentication is not enabled yet"* — never fakes a session. Guest mode gives full app access. See `AUTHENTICATION.md`. |
| Delete account | There is no cloud account to delete until auth is connected. UI + `AuthService.deleteAccount` are in place; shows *"Account deletion will be available when account services are enabled."* See `AUTHENTICATION.md` §"Delete account". |
| Higher‑fidelity Office → PDF | The on‑device converter is text/table/image accurate but simplifies styling. A `RemoteConversionBackend` interface exists for an optional LibreOffice/API service if pixel fidelity is ever required — **not** needed for the feature to work. See `CONVERSION.md`. |

## Explicitly out of scope for this build

Audio Transcription (§23), Research & Project Reports (§24), Letter Services
(§25) — removed at the product owner's request. No stub screens, no catalog
entries, no navigation for these.
