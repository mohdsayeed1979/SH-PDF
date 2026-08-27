# SH PDF

**Professional cross-platform PDF and document utility application.**

SH PDF is a Flutter app for Android, iOS and Web that lets people convert,
organise, edit, compress and protect PDF and document files. PDF operations run
**locally on the device / in the browser** wherever technically possible — files
are never uploaded.

---

## Features

| Area | Tools |
| --- | --- |
| **Convert** | PDF ↔ Word, PDF ↔ Excel, PDF → Images, Images → PDF, **Word/Excel/PowerPoint → PDF**, **PDF → PowerPoint** — all processed **on the device**, no backend. PowerPoint conversions are content‑accurate, not pixel‑perfect (see [`docs/CONVERSION.md`](docs/CONVERSION.md)). |
| **Organise** | Merge, Split (ranges / every page / extract), Delete pages, Arrange (drag reorder + rotate + drop), Rotate, Number pages, Compress (3 levels, real before/after sizes). |
| **Edit** | Add text / image / shape / highlight overlays, Add watermark, Remove watermark annotations (documented limitations for flattened watermarks), Edit-text (overlay only). |
| **Security** | Password protect (AES‑256), Unlock a PDF you can already open. |
| **CV & Documents** | Structured CV editor (local), Design CV → PDF with 3 templates. |
| **Student Services** | Curated shortcuts to the tools students use most. |
| **App** | Tool search, favourites, recent history (local, metadata only), light/dark/system theme, English + Arabic (RTL) scaffolding, in‑app update system. |

Full status of every feature: [`docs/FEATURES.md`](docs/FEATURES.md).
Not included in this build (explicitly de‑scoped): Audio Transcription,
Research & Project Reports, Letter Services.

---

## Supported platforms

| Platform | Status |
| --- | --- |
| Android | Builds (`app-release.apk`, `app-release.aab`). Runtime tested via automated tests + build. |
| Web | Builds (`build/web`). |
| iOS | Code is iOS‑compatible; **building requires macOS + Xcode** (not available in the current environment). Commands documented in [`docs/RELEASE.md`](docs/RELEASE.md). |

---

## Setup

```bash
flutter pub get
flutter gen-l10n          # generates lib/l10n/app_localizations.dart
flutter run               # pick a device
```

Requires Flutter 3.35.x (Dart 3.9). See [`docs/SETUP.md`](docs/SETUP.md).

---

## Build

```bash
flutter build apk --release          # build/app/outputs/flutter-apk/app-release.apk
flutter build appbundle --release    # build/app/outputs/bundle/release/app-release.aab
flutter build web --release          # build/web
```

Signing is **not** configured — release artifacts are signed with the debug key.
See [`docs/RELEASE.md`](docs/RELEASE.md) to add a production keystore.

### App icon

Source: `assets/images/sh_icon.png` (+ `sh_icon_foreground.png` for the Android
adaptive icon). Regenerate all platform icons with:

```bash
dart run flutter_launcher_icons
```

---

## Deploy the web app to Vercel

The repo is Vercel‑ready. Vercel has no Flutter SDK, so `vercel.json` clones a
pinned Flutter (3.35.3) at build time and serves the static `build/web` output.

**One‑time setup in the Vercel dashboard** (New Project → import
`mohdsayeed1979/SH-PDF`):

| Setting | Value |
| --- | --- |
| Framework Preset | **Other** |
| Build Command | *(from `vercel.json`)* — leave blank / "Override" off |
| Output Directory | `build/web` *(from `vercel.json`)* |
| Install Command | *(from `vercel.json`)* |
| Environment Variables | **none required** for the current guest/local build |

`vercel.json` also adds the SPA rewrite (`/(.*) → /index.html`) so deep links
like `/tools` don't 404, and cache headers (immutable for hashed assets,
no‑cache for `index.html` / `flutter_service_worker.js`).

First build takes ~2–4 min (SDK download); later builds are faster. See
[`docs/RELEASE.md`](docs/RELEASE.md) → "Web / Vercel".

`.github/workflows/ci.yml` runs format + analyze + test + web build on every
push and PR.

---

## Architecture

Layered, feature‑first structure. See [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

```
lib/
  core/        constants, theme tokens, routing, utils, errors, shared widgets
  models/      plain data types + the tool catalog
  services/    PDF engine, conversion, files, auth, update, preferences
  repositories/ favourites, recent files, CV (local persistence)
  state/       ChangeNotifiers (settings, auth, favourites, recent)
  features/    one folder per screen area (home, tools, cv, settings, …)
  app/         DI container + root widget
  l10n/        app_en.arb, app_ar.arb
```

---

## Testing

```bash
flutter analyze      # 0 issues
flutter test         # 46 tests
```

See [`docs/TESTING.md`](docs/TESTING.md) for the test matrix and what was / was
not verified.

---

## Future roadmap

1. Connect Supabase for auth, cloud history, account deletion — see
   [`docs/SUPABASE_FUTURE.md`](docs/SUPABASE_FUTURE.md).
2. Route all UI strings through `AppLocalizations`; verify Arabic RTL; optionally
   bundle a Unicode font to enable non‑Latin document conversion.
3. Wire a real update source (remote JSON / store APIs) —
   [`docs/APP_UPDATE_SYSTEM.md`](docs/APP_UPDATE_SYSTEM.md).
4. iOS build + release on a Mac.
5. *(Optional)* A remote conversion backend for pixel‑perfect Office → PDF —
   the interface (`RemoteConversionBackend`) already exists.

**Continuing this project?** Start with
[`docs/ANTIGRAVITY_HANDOFF.md`](docs/ANTIGRAVITY_HANDOFF.md).
