# SH PDF — PDF engine

## Libraries

| Package | Role | Platforms |
| --- | --- | --- |
| `syncfusion_flutter_pdf` | Read/modify/write PDFs — **pure Dart** | Android / iOS / Web / Desktop |
| `pdf` (`dart_pdf`) | Build **new** PDFs (images→PDF, CV export, raster rebuild) | all |
| `printing` | `Printing.raster()` (PDF→bitmap), `layoutPdf` (open/print), `PdfPreview` | all (web via pdf.js) |
| `image` | Decode/encode PNG/JPEG for raster + images→PDF | all |
| `syncfusion_flutter_xlsio` | Build `.xlsx` (PDF→Excel) — pure Dart | all |
| `archive` + hand‑written OOXML | Build `.docx` (PDF→Word) | all |

> Syncfusion Flutter packages are free under the Syncfusion Community License for
> qualifying users/companies. Confirm eligibility before commercial release, or
> replace with an alternative PDF library behind `PdfService`.

## `PdfService` (`lib/services/pdf/pdf_service.dart`)

All methods take and return `Uint8List`. Encrypted inputs take an optional
`password:`.

| Method | Approach |
| --- | --- |
| `inspect` / `isPasswordProtected` | Open with Syncfusion; catch the "password/encrypt" error to detect encryption without throwing. |
| `merge` | New doc; for each source page `page.createTemplate()` → `graphics.drawPdfTemplate` onto a same‑size new page. Preserves vector + text. |
| `extractPages` / `deletePages` / `reorderPages` | Same template‑copy technique, choosing/ordering source pages. `deletePages` refuses to remove every page. `reorderPages` also applies per‑page `QuarterTurn` via graphics transforms and swaps page dimensions for 90/270°. |
| `split` / `splitEveryPage` | Repeated `extractPages`. |
| `rotatePages` | Sets `PdfPage.rotation` in place (adds to any existing rotation). |
| `addTextWatermark` | Per page: `graphics.save()` → `setTransparency` → translate to the anchor → `rotateTransform` → `drawString` with a bold Helvetica standard font → `restore()`. |
| `removeWatermarkAnnotations` | Removes page **annotations**. Returns `flattenedWatermarkLikely = (removed == 0)` so the UI can explain the limitation. |
| `addPageNumbers` | `drawString` at a computed anchor; `{n}` / `{total}` tokens; configurable start, font size, margin, position. |
| `protect` | `security.algorithm = aesx256Bit`; sets user + owner password (owner defaults to user). Rejects < 4 chars. |
| `unlock` | Re‑opens with the supplied password (wrong → `IncorrectPasswordException`), clears both passwords, saves. |
| `extractTextPerPage` | `PdfTextExtractor.extractText(startPageIndex:i, endPageIndex:i)` per page. |
| `compressStructural` | `compressionLevel = best`, disable incremental update, cross‑reference stream. **No image re‑encoding** — text stays selectable. |

### Known limitations

* **Editing existing text** in a PDF is not supported (no cross‑platform library
  can reliably do it). "Edit Text in PDF" is overlay‑only and says so.
* **Flattened watermarks** (painted into page content) can't be removed.
* **Structural compression** rarely shrinks image‑heavy PDFs much — that's what
  the "Smallest size" (raster) level is for.
* `createTemplate()` copy flattens interactive form fields / some annotations on
  merged/reordered output. Acceptable for this tool's scope; document if a user
  reports it.

## `PdfRasterService`

* `rasterize(pdfBytes, pageNumbers?, dpi)` → stream of `RasterPage` (PNG + size).
* `thumbnails(pdfBytes, dpi: 42)` for page‑selection UIs.
* `compressByRasterizing(dpi, jpegQuality)` — render every page, re‑encode JPEG
  via `image`, rebuild with `pdf`. Genuine size win on scans; **text becomes an
  image** (the UI warns).

## `CompressionService`

Chooses strategy per `CompressionLevel`, then **compares output length to input
and never claims a reduction that didn't happen** — if bigger/equal it returns
the original bytes and the summary says "already well optimised".

## `PdfOverlayService`

`apply(pdfBytes, List<OverlayItem>)` — each item positioned by page fraction
(0–1) so it's resolution‑independent. Kinds: text, image (`PdfBitmap`),
rectangle, line, highlight. Additive only.

## Conversion

* **PDF→Word** — `DocxWriterService` writes a minimal but valid OOXML package
  (`[Content_Types].xml`, `_rels`, `word/document.xml`, `styles.xml`, docProps)
  zipped with `archive`. One paragraph per non‑empty text line, page break
  between pages.
* **PDF→Excel** — `XlsxWriterService`: one worksheet per page, one row per line,
  columns split on `\t+` or 2+ spaces; numeric‑looking cells written as numbers.
* **Office→PDF / PDF→PPT** — `OfficeConversionBackend` interface;
  `UnconfiguredOfficeConversionBackend` throws `FeatureUnavailableException`.
  See `CONVERSION.md`.
