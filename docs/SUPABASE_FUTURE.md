# SH PDF — Future Supabase integration

Supabase is **not** integrated in this build (spec §40). The codebase is
structured so it can be added without rewriting the UI. This document is the
plan.

## Why it's deferred

Nothing in the core value proposition (local PDF tools) needs a server. Auth,
sync and account management are additive.

## Candidate surfaces

| Capability | Where it plugs in | Notes |
| --- | --- | --- |
| Authentication | `SupabaseAuthService implements AuthService` | See `AUTHENTICATION.md`. |
| User profile | new `ProfileRepository` | name, avatar, preferences mirror. |
| Cloud document history | replace/augment `RecentFilesRepository` | **metadata only** unless the user opts into storage. |
| Usage tracking | new `AnalyticsService` interface | opt‑in; respect privacy settings. |
| Storage | new `RemoteStorageService` | for users who explicitly choose cloud processing/backup. |
| Subscription / entitlements | new `EntitlementService` | gate premium tools if desired. |
| Account deletion | `AuthService.deleteAccount` + Edge Function | already stubbed. |
| Update configuration | `UpdateConfigSource` → `SupabaseUpdateConfigSource` | read a `app_config` row instead of the bundled asset. |
| Conversion backend config | `OfficeConversionBackend` endpoint from a config row | see `CONVERSION.md`. |

## Steps

1. **Add dependency** `supabase_flutter`.
2. **Initialise** in `main()` before `AppServices`, with `--dart-define`d
   `SUPABASE_URL` / `SUPABASE_ANON_KEY`. No secrets in git (spec §39, §70).
3. **Create interfaces/repositories** listed above. Keep them behind interfaces
   so tests can fake them and so a different backend stays possible.
4. **Wire into `AppServices`** (`lib/app/services_scope.dart`) — construct the
   Supabase‑backed implementations when configured, else keep the current
   local‑only ones.
5. **Schema** (suggested):
   * `profiles (id uuid pk references auth.users, name text, prefs jsonb)`
   * `history (id uuid pk, user_id uuid, tool text, input_name text,
     output_name text, output_size bigint, created_at timestamptz)`
   * `app_config (id int pk default 1, latest_version text, minimum_version
     text, update_url text, release_notes jsonb, convert_endpoint text)`
   * RLS: users can only see their own `profiles` / `history` rows;
     `app_config` is world‑readable.
   * `delete_account()` Edge Function (service‑role) to remove storage + rows +
     auth user.
6. **Migrations** live in `supabase/migrations/` (create the folder when you
   start).
7. **Flip the `FeatureAvailability` flags** and catalog statuses as each surface
   goes live.

## Non‑negotiables

* Guest mode keeps working.
* Local PDF processing stays the default; cloud is opt‑in and clearly labelled
  (spec §41, §68).
* No document contents are uploaded implicitly.
