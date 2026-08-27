# SH PDF — Release

## Versioning (spec §61)

* Single source: `pubspec.yaml` `version: MAJOR.MINOR.PATCH+BUILD`.
* Mirror it in `lib/core/constants/app_info.dart` (`version`, `buildNumber`).
* Semantic versioning. Bump `BUILD` every store upload.
* Record every change in `docs/CHANGELOG.md`.

## Pre‑release checklist (spec §65)

```bash
flutter pub get
flutter gen-l10n
dart format --set-exit-if-changed .
flutter analyze                 # expect: No issues found!
flutter test                    # expect: all pass
flutter build web --release
flutter build apk --release
flutter build appbundle --release
```

Manual: run on a real Android device + Chrome; walk the checklist in
`ANTIGRAVITY_HANDOFF.md` ("Manual test pass needed").

## Android

### Current state

Release APK/AAB build successfully **signed with the debug key** — fine for
sideload testing, **not** acceptable for the Play Store.

```
build/app/outputs/flutter-apk/app-release.apk
build/app/outputs/bundle/release/app-release.aab
```

### Add production signing

1. Create a keystore (once):
   ```bash
   keytool -genkey -v -keystore ~/sh-pdf-upload.jks -keyalg RSA -keysize 2048 \
     -validity 10000 -alias upload
   ```
2. `android/key.properties` (git‑ignored — do **not** commit):
   ```
   storePassword=…
   keyPassword=…
   keyAlias=upload
   storeFile=/absolute/path/sh-pdf-upload.jks
   ```
3. In `android/app/build.gradle.kts` load `key.properties` and add a
   `signingConfigs.release` using it; point `buildTypes.release.signingConfig`
   at it (replace the current `signingConfigs.getByName("debug")`).
4. Rebuild the AAB and upload to the Play Console. Enable Play App Signing.

We do **not** invent signing credentials (spec §62). Until a keystore is
provided, only debug‑signed artifacts exist.

### Play in‑app updates

See `APP_UPDATE_SYSTEM.md` → "Store‑native flows".

## iOS

Not built here — needs macOS + Xcode. The Dart code is iOS‑compatible (no
Android‑only APIs; all PDF work is pure Dart or `printing`, which supports iOS).

On a Mac:

```bash
flutter pub get
cd ios && pod install && cd ..
open ios/Runner.xcworkspace          # set the Bundle ID + signing team
flutter build ipa --release          # → build/ios/archive + build/ios/ipa
```

Then upload with Transporter / `xcrun altool` / Xcode Organizer. App Store
update flow is passive (users update from the store); optional in‑app nudge via
the iTunes lookup API (`APP_UPDATE_SYSTEM.md`).

## Web

```bash
flutter build web --release          # → build/web
```

Serve `build/web` on any static host. Set the correct `--base-href` if not at
domain root. Flutter emits `build/web/version.json` automatically for the web
update check.

### Web / Vercel

The repo ships `vercel.json`. Vercel has no Flutter SDK, so it clones a pinned
Flutter at build time:

```jsonc
{
  "framework": null,
  "installCommand": "echo \"Flutter project - no npm install\"",
  "buildCommand": "if [ ! -d \"$HOME/flutter\" ]; then git clone https://github.com/flutter/flutter.git --depth 1 --branch 3.35.3 \"$HOME/flutter\"; fi && export PATH=\"$HOME/flutter/bin:$PATH\" && flutter --version && flutter pub get && flutter gen-l10n && flutter build web --release",
  "outputDirectory": "build/web",
  "rewrites": [{ "source": "/(.*)", "destination": "/index.html" }],
  "headers": [ /* immutable for hashed assets; no-cache for index.html + service worker + version.json */ ]
}
```

Dashboard setup (once): **New Project → import `mohdsayeed1979/SH-PDF` →
Framework Preset: Other → keep the `vercel.json` build/output/install → Deploy.**
No environment variables. First build ~2–4 min (SDK download), then cached.

* SPA rewrite means `/tools`, `/tool/merge_pdf`, … resolve to `index.html`
  instead of 404. Real files (`main.dart.js`, `assets/…`, `canvaskit/…`,
  `flutter_service_worker.js`) still win over the rewrite.
* Pin the Flutter version in `buildCommand` to match `pubspec.yaml`'s
  `environment: sdk:` — bump both together.
* Alternative (Option C): build in `.github/workflows/ci.yml` and deploy the
  artifact with the Vercel CLI + a `VERCEL_TOKEN` GitHub secret. Not used —
  the `vercel.json` approach needs no secrets.

## Store metadata TODO

* App icon — **done** (`flutter_launcher_icons`, source
  `assets/images/sh_icon.png`). Splash screen still the Flutter default —
  add via `flutter_native_splash`.
* Screenshots (README has a placeholder section).
* Privacy policy + terms at the URLs in `AppInfo` (currently placeholders).
* Data‑safety form: declare "no data collected / files processed on device"
  (true today — document conversion is on‑device; revisit only if a remote
  conversion or auth backend is added).
