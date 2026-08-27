# SH PDF — Setup

## Prerequisites

| Tool | Version used |
| --- | --- |
| Flutter | 3.35.3 (stable), Dart 3.9.2 |
| Android SDK | 36.x, build‑tools installed |
| JDK | 17 (Temurin) — required by the Android Gradle Plugin |
| Xcode | only needed for iOS, on macOS |
| Chrome | for `flutter run -d chrome` / web build |

Check your machine:

```bash
flutter doctor -v
```

## First run

```bash
git clone <repo> "SH PDF"
cd "SH PDF"
flutter pub get
flutter gen-l10n            # generates lib/l10n/app_localizations.dart
flutter run                 # choose Android / Chrome / …
```

`flutter gen-l10n` is also run automatically by `flutter run` / `flutter build`,
but running it once up front makes the IDE resolve `AppLocalizations` immediately.

## Project layout

See `ARCHITECTURE.md`. Key entry points:

* `lib/main.dart` — builds `AppServices`, wires providers, `runApp`.
* `lib/app/app.dart` — `MaterialApp.router`, theme, locale, startup update check.
* `lib/core/routing/app_router.dart` — all routes.
* `lib/models/tool_catalog.dart` — add / edit tools here.
* `lib/features/tools/tool_screen_registry.dart` — map a tool id to its screen.

## Configuration knobs

| What | Where | Default |
| --- | --- | --- |
| App name / version / URLs | `lib/core/constants/app_info.dart` + `pubspec.yaml` `version:` | `SH PDF`, `1.1.0+2` |
| App icon | `assets/images/sh_icon.png` (+ `sh_icon_foreground.png`) → `dart run flutter_launcher_icons` | generated for Android/iOS/web |
| Update config | `assets/app_update.json` | latest 1.1.0 / minimum 1.0.0 (no update) |
| Conversion backend | `lib/services/conversion/document_conversion_backend.dart` | `LocalConversionBackend` (on‑device, active) |
| Remote conversion (optional) | `--dart-define=CONVERT_ENDPOINT=…` + wire in `services_scope.dart` | not set → local only |
| Supabase | not integrated | see `SUPABASE_FUTURE.md` |

No secrets, API keys, or paid services are required to build, run, or deploy.

## Common commands

```bash
flutter analyze                       # static analysis (expect: No issues found)
flutter test                          # unit + widget tests
dart format .                         # formatting
dart run flutter_launcher_icons       # regenerate app icons from the source PNG
flutter build apk --release
flutter build appbundle --release
flutter build web --release           # → build/web (deployed to Vercel via vercel.json)
```

Web deployment: see `RELEASE.md` → "Web / Vercel" and the repo `vercel.json`.

## Troubleshooting

See `TROUBLESHOOTING.md`.
