# SH PDF — Conversion

All conversions run **on the device / in the browser**. Pure Dart, no backend,
no network, no API keys. Nothing is uploaded.

## Matrix

| Conversion | Status | Engine | Editable output? |
| --- | --- | --- | --- |
| PDF → Word (`.docx`) | Implemented | `DocxWriterService` (OOXML from extracted text) | Yes — text is editable; layout not reproduced |
| PDF → Excel (`.xlsx`) | Partial | `XlsxWriterService` (`syncfusion_flutter_xlsio`) | Yes — cell values; column split is best‑effort |
| PDF → Images (PNG/JPG) | Implemented | `PdfRasterService` (`printing`) | N/A |
| PDF → PowerPoint (`.pptx`) | Partial | `PdfToPptxService` (raster + hand‑built OOXML) | **No — each slide is an image** |
| Images → PDF | Implemented | `ImageToPdfService` (`pdf`) | N/A |
| Word → PDF | Implemented | `WordToPdfService` (OOXML parse → `pdf`) | N/A |
| Excel → PDF | Implemented | `ExcelToPdfService` (OOXML parse → `pdf`) | N/A |
| PowerPoint → PDF | Partial | `PowerPointToPdfService` (OOXML parse → `pdf`) | N/A |

## Architecture (spec §8)

```text
ConversionService                         (facade the UI talks to)
    ├── DocxWriterService     PDF → Word
    ├── XlsxWriterService     PDF → Excel
    ├── PdfToPptxService      PDF → PowerPoint
    ├── ImageToPdfService     Images → PDF
    ├── PdfRasterService      PDF → Images
    └── DocumentConversionBackend          (Office → PDF, PDF → PPT)
            ├── LocalConversionBackend     ← wired now (on-device)
            │       ├── WordToPdfService
            │       ├── ExcelToPdfService
            │       └── PowerPointToPdfService
            └── RemoteConversionBackend    ← optional, not active
```

The UI never knows whether a conversion is local or remote — it calls
`ConversionService.officeToPdf(file)` / `.pdfToPowerpoint(file)` and renders the
`ProcessingResult`.

## How Office → PDF works locally

`.docx` / `.xlsx` / `.pptx` are Zip packages of XML. `OoxmlPackage`
(`lib/services/conversion/ooxml.dart`) unzips and parses the parts:

* **Word** — walks `word/document.xml`: `<w:p>` paragraphs (style → heading size,
  `<w:jc>` → alignment, `<w:numPr>` → bullet), `<w:r>` runs (`<w:b>`/`<w:i>`/`<w:u>`,
  `<w:sz>`), `<w:tbl>` tables, and `<w:drawing>` → `word/_rels` → `media/*` images.
  Rendered with the `pdf` package as a `MultiPage`.
* **Excel** — reads `xl/sharedStrings.xml` + each `xl/worksheets/sheetN.xml`
  (`<c>` cells: shared‑string / inline / boolean / number; column letter → index).
  One `pw.Table` per sheet; landscape when wide.
* **PowerPoint** — slide order from `ppt/_rels/presentation.xml.rels`; per slide,
  every `<a:t>` inside a `<p:txBody>` (text) and every `<a:blip>` (image via
  `ppt/slides/_rels`). One PDF page per slide, sized from `<p:sldSz>`.

### Limitations (told to the user in‑app and honest here)

* Exact fonts, colours, theme styling, precise positions and spacing are **not**
  reproduced. This is a faithful *content* export, not a renderer.
* **Non‑Latin scripts** (Arabic, CJK, …) will not render with the built‑in PDF
  fonts. Every `*ToPdfService` takes an optional `baseFont` / `boldFont`
  (`pw.Font`) — bundle a Unicode TTF (e.g. Noto Sans, ~400 KB regular) as an
  asset and pass it in `LocalConversionBackend`'s constructor to enable this.
  Left out by default to keep the web bundle small.
* Formula cells (Excel) show the value last saved in the file.
* Legacy binary `.doc` / `.xls` / `.ppt` are **rejected** with a message asking
  the user to re‑save in the modern format — parsing the old OLE formats
  on‑device is out of scope.

## How PDF → PowerPoint works

`PdfToPptxService` rasterises each page (`PdfRasterService`), JPEG‑compresses it,
and hand‑builds a minimal valid `.pptx` package (content types, presentation +
rels, one slide master + layout + theme, one slide per page with a full‑bleed
`<p:pic>`, media). Slide size is derived from the first page.

**The slide content is an image.** Turning a PDF into editable slide objects
(text boxes, shapes) needs server‑side layout analysis and is not attempted. The
tool card, the screen and the result summary all say this.

Validated by `test/unit/conversion_service_test.dart`: every required part is
present and every XML part parses. Live rasterisation only runs in the app /
release build (the `printing` rasteriser needs a platform renderer / pdf.js).

## Optional: a remote conversion service

If you ever need pixel‑perfect Office → PDF:

1. Stand up a service (LibreOffice headless `soffice --headless --convert-to pdf`,
   or a commercial API).
2. Implement `DocumentConversionBackend` (e.g. `HttpConversionBackend`) — or fill
   in `RemoteConversionBackend` in
   `lib/services/conversion/document_conversion_backend.dart`.
3. Inject it in `lib/app/services_scope.dart`:
   ```dart
   const endpoint = String.fromEnvironment('CONVERT_ENDPOINT');
   conversion: ConversionService(
     backend: endpoint.isEmpty
         ? const LocalConversionBackend()
         : RemoteConversionBackend(endpoint: endpoint),
   ),
   ```
   ```bash
   flutter run --dart-define=CONVERT_ENDPOINT=https://convert.example.com
   ```
4. No secret or endpoint is hard‑coded. If the backend is unset, the app falls
   back to the local converter — it never fakes a result.

### Privacy note

The local path keeps files on the device. A remote backend means the file
leaves the device — add a notice on those screens and to the Privacy Policy
before shipping it (spec §41, §68).
