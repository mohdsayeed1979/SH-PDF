# SH PDF — Architecture

## Goals

* Clean, modular, strongly‑typed, easy for another AI agent to continue.
* PDF work runs **locally** (Syncfusion's PDF library is pure Dart → identical on
  Android / iOS / Web).
* Everything backend‑dependent sits behind an interface so it can be enabled
  later without touching the UI.

## Layers

```
UI (features/*)         ── screens, widgets, per‑screen state (StatefulWidget + mixin)
  │  reads
State (state/*)         ── ChangeNotifiers: AppSettings, AuthNotifier,
  │                         FavoritesNotifier, RecentFilesNotifier, UpdateController
  │  calls
Services (services/*)   ── PdfService, PdfRasterService, PdfOverlayService,
  │                         CompressionService, ConversionService, AppUpdateService,
  │                         AuthService, PreferencesService, File{Picker,Output}Service
  │  uses
Repositories (repositories/*) ── Favorites, RecentFiles, Cv  (wrap PreferencesService)
  │
Models (models/*)       ── PickedFile, PdfDocumentInfo, ProcessingSnapshot/Result,
                            Tool + ToolCatalog, CvData, AppUpdateConfig/Status
```

### Dependency injection

`lib/app/services_scope.dart` defines `AppServices` (a plain container built once
in `main()`) exposed through an `InheritedWidget` (`ServicesScope`). Screens call
`ServicesScope.of(context)`. `ChangeNotifier`s are provided with `package:provider`
(`MultiProvider` in `main.dart`). No service locators, no globals.

### Routing

`package:go_router` (`lib/core/routing/app_router.dart`).
A single `ShellRoute` hosts the five primary destinations
(Home / Tools / Documents / CV / More) with an adaptive
`NavigationBar` (mobile) or `NavigationRail` (tablet/desktop) in
`features/shell/app_shell.dart`. Tool screens are deep‑linkable at
`/tool/:id`; `buildToolScreen(id)` in
`features/tools/tool_screen_registry.dart` is the single id → screen map.

### The tool catalog

`models/tool_catalog.dart` is the **single source of truth** for every tool:
title, description, icon, category, `ToolStatus`
(`implemented` / `partial` / `comingSoon`), search keywords, quick‑action flag.
Home, All Tools, Search, Favourites, Student Services and the router all read it.

### PDF engine

| Service | Responsibility | Backing |
| --- | --- | --- |
| `PdfService` | merge, split, extract/delete/reorder/rotate pages, watermark, page numbers, encrypt/decrypt, text extraction, structural compression | `syncfusion_flutter_pdf` (pure Dart) |
| `PdfRasterService` | PDF → PNG/JPG, page thumbnails, "smallest size" compression (rasterise + rebuild) | `printing` (`Printing.raster`) + `pdf` + `image` |
| `PdfOverlayService` | additive text/image/shape/highlight overlays for Edit PDF | `syncfusion_flutter_pdf` |
| `CompressionService` | picks structural vs. raster strategy per level, reports **real** before/after sizes | the two above |
| `ConversionService` | facade over every format conversion (all on‑device). Office↔PDF & PDF→PPT go through `DocumentConversionBackend` (`LocalConversionBackend` active; `RemoteConversionBackend` optional). Word/Excel/PowerPoint parsing via `OoxmlPackage` + per‑format `*ToPdfService`; `PdfToPptxService` for PDF→slides. | `archive` + `xml`, `pdf`, `printing`, `syncfusion_flutter_xlsio` |

### State of a running operation

`ToolRunnerMixin` (`features/tools/tool_runner.dart`) is mixed into every tool
screen's `State`. It owns a `ProcessingSnapshot` (idle → processing → success /
failed / cancelled), converts `AppException`s into safe messages, and records a
`RecentEntry` on success. `RunStateArea` renders the loading / error / result UI
from that snapshot. `ResultPanel` provides Open / Share / Save / Process‑another.

### Errors

`core/errors/app_exception.dart`. Services throw typed `AppException`s
(`InvalidFileException`, `UnsupportedFormatException`,
`IncorrectPasswordException`, `FeatureUnavailableException`, …). UI shows
`exception.message` — never a stack trace.

### Update system

`AppUpdateService.evaluate(config)` is pure logic: compares the installed
`AppVersion` against `latestVersion` / `minimumVersion` → `UpdateRequirement`
(`upToDate` / `optional` / `mandatory` / `unknown`). `UpdateConfigSource` is the
swappable input (default: `AssetUpdateConfigSource` reading
`assets/app_update.json`). `UpdateController` runs the check on startup and from
Settings, showing `showOptionalUpdateDialog` or `showMandatoryUpdateScreen`.
See `APP_UPDATE_SYSTEM.md`.

### Auth

`AuthService` interface with `GuestAuthService` (only implementation in this
build). Guest mode always works; every credentialed call throws
`FeatureUnavailableException` → the UI shows a "coming soon" dialog. A
`SupabaseAuthService` implementing the same interface is the planned drop‑in.
See `AUTHENTICATION.md`.

### Persistence

Local only, via `shared_preferences` wrapped by `PreferencesService`:
theme, locale, favourites, recent history (metadata only — never file bytes),
CV JSON, guest flag, last update‑prompt version. Nothing is uploaded.

### Responsiveness

`core/widgets/responsive.dart`: `Breakpoints` (mobile < 600 ≤ tablet < 1024 ≤
desktop < 1440 ≤ largeDesktop), `Responsive.value(...)`, `ContentBounds`
(max width + gutters), `AdaptiveGrid` (1 / 2 / 3 / 4 columns). Text scale is
clamped to 0.9–1.3 in `app.dart` so accessibility settings never overflow layout.

### Theming

`core/theme/*`: `AppColors`, `AppSpacing`, `AppRadius`, `AppShadows`,
`AppTypography` tokens → `AppTheme.light()/dark()`. No hard‑coded style values in
widgets.
