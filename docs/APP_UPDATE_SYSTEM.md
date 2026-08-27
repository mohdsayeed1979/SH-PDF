# SH PDF — App update system

Implements spec §30–31. The **logic** is done and unit‑tested; the **source**
of the version info is deliberately swappable and defaults to a bundled asset.

## Pieces

| Type | File | Role |
| --- | --- | --- |
| `AppVersion` | `core/utils/app_version.dart` | semver value type + comparison. Unit‑tested. |
| `AppUpdateConfig` | `models/app_update_info.dart` | `latestVersion`, `minimumVersion`, `updateUrl`, `releaseNotes[]`. `fromJson` tolerates camelCase & snake_case. |
| `AppUpdateStatus` / `UpdateRequirement` | same file | result: `upToDate` / `optional` / `mandatory` / `unknown`. |
| `UpdateConfigSource` | `services/update/app_update_service.dart` | **the swappable input.** |
| `AssetUpdateConfigSource` | same | default — reads `assets/app_update.json`; returns `null` on missing/malformed. |
| `AppUpdateService` | same | `evaluate(config)` pure logic; `check()` = fetch + evaluate. |
| `UpdateController` | `features/update/update_controller.dart` | startup check + manual check; shows dialogs; opens `updateUrl` via `url_launcher`. Remembers the last prompted version in prefs so an optional prompt shows once per version. |
| dialogs | `features/update/update_dialogs.dart` | `showOptionalUpdateDialog` (Update now / Later), `showMandatoryUpdateScreen` (`PopScope(canPop:false)` blocking screen). |

## Decision table

```
config == null or latestVersion unparseable        → unknown  (fail safe, no prompt)
installed <  minimumVersion                          → mandatory (blocking screen)
installed <  latestVersion                           → optional (dialog, once per version)
installed >= latestVersion                           → upToDate
```

## Local testing

Edit `assets/app_update.json`:

```jsonc
// optional update prompt:
{ "latestVersion": "1.1.0", "minimumVersion": "1.0.0", "updateUrl": "https://…",
  "releaseNotes": ["Improved PDF processing", "Better performance", "Bug fixes"] }

// mandatory update screen:
{ "latestVersion": "2.0.0", "minimumVersion": "1.5.0", "updateUrl": "https://…" }
```

Installed version comes from `AppInfo.version` (`core/constants/app_info.dart`),
kept in sync with `pubspec.yaml` `version:`.

## Production wiring

Replace `AssetUpdateConfigSource` with one of:

### a) Remote JSON (simplest)

```dart
class HttpUpdateConfigSource implements UpdateConfigSource {
  const HttpUpdateConfigSource(this.url);
  final String url;
  @override
  Future<AppUpdateConfig?> fetch() async {
    try {
      final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 5));
      if (r.statusCode != 200) return null;
      return AppUpdateConfig.fromJson(jsonDecode(r.body));
    } catch (_) { return null; }
  }
}
```
Host `app_update.json` on your CDN. Inject in `AppServices`:
`update: AppUpdateService(source: HttpUpdateConfigSource(const String.fromEnvironment('UPDATE_URL')))`.

### b) Supabase — `SupabaseUpdateConfigSource` reading the `app_config` row
(see `SUPABASE_FUTURE.md`).

### c) Store‑native flows

* **Android**: add `in_app_update` (Play Core). Use it for the *download/install*
  step when `requirement != upToDate`; keep `AppUpdateService` for the
  *decision* and the `mandatory` gate (Play immediate update for mandatory,
  flexible for optional). `updateUrl` becomes the Play Store listing.
* **iOS**: no programmatic update. Query the iTunes lookup API
  (`https://itunes.apple.com/lookup?bundleId=…`) for `version`, feed it into
  `AppUpdateConfig`, and set `updateUrl` to the App Store page.
* **Web**: compare `AppInfo.version` to a `version.json` you emit at build time;
  on mismatch show the optional dialog and, on "Update now", call
  `web.window.location.reload()`.

Do **not** hard‑code a fake update popup — the whole point of
`UpdateConfigSource` is that the real source is configured, not faked.
