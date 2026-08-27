# SH PDF — Troubleshooting

## Build / tooling

| Symptom | Fix |
| --- | --- |
| `AppLocalizations` not found in the IDE | Run `flutter gen-l10n` (or any `flutter run`/`build`). Generated file: `lib/l10n/app_localizations.dart`. |
| `l10n.yaml: "synthetic-package" no longer has any effect` | Harmless on some Flutter versions; the key has been removed from `l10n.yaml`. |
| Android build: "Unable to find bundled Java version" (Android Studio 2025.1.3) | A second Android Studio (2026.1.2) with a valid JDK is detected and used. Or set `flutter config --jdk-dir <path-to-jdk-17>`. |
| Gradle first run is very slow / downloads a lot | Expected once; subsequent builds are cached. |
| `flutter build ios` fails | Needs macOS + Xcode. Not supported on Windows/Linux. See `RELEASE.md`. |
| Release APK won't install over a previous one | Debug‑signed builds with a different key — uninstall the old app first. Production signing (see `RELEASE.md`) fixes this. |

## Runtime

| Symptom | Cause / fix |
| --- | --- |
| File picker returns nothing on some Android devices | Certain content providers don't return bytes. `FilePickerService` requests `withData: true` and raises a clear `InvalidFileException` ("copy it to local storage first") instead of crashing. |
| "This file could not be processed. Please select a valid PDF file." | The file isn't a readable PDF (or is truncated). |
| "This PDF is password protected. Unlock it first." on a tool | Open it via the tool's picker — it will prompt for the password and inspect it. For a standalone unlock use the **Unlock PDF** tool. |
| Compress says "already well optimised — no reduction was possible" | The structural pass didn't shrink it. Try the **Smallest size** level (rasterises pages; text becomes an image). This is honest behaviour, not a bug (spec §14). |
| Watermark still visible after **Remove Watermark** | It's flattened into the page content and cannot be removed on‑device (spec §16). The result summary says so. |
| **Edit Text in PDF** can't change existing text | By design — it only adds overlays. No cross‑platform library can reliably edit embedded PDF text (spec §18). |
| PDF → Images / page thumbnails / "Smallest" compression fail in unit tests | `printing`'s rasteriser needs a real platform; it doesn't run in the headless test VM. It works in the app / release builds. |
| Web: large PDF (> ~60 MB) runs out of memory | Browser tab memory limit. `CompressionService.assertWithinMemoryBudget` guards compression; for other tools, use the mobile/desktop app for very large files (spec §67). |
| Update dialog never appears | `assets/app_update.json` has `latestVersion == installed`. Bump it to test (`APP_UPDATE_SYSTEM.md`). A missing/broken file → `unknown` → no prompt (fail safe). |
| Sign in / Sign up "does nothing" | Correct — they're **Coming Soon**. Submitting shows a dialog explaining that. Use **Continue as guest**. |
| `dart format --set-exit-if-changed` fails in CI | Run `dart format .` and commit. |

## Analyzer

`flutter analyze` should print **"No issues found!"**. If new `deprecated_member_use`
infos appear for `Radio*`, wrap the group in `RadioGroup<T>(groupValue:, onChanged:,
child: …)` and drop `groupValue`/`onChanged` from the individual tiles (already
done for existing groups).
