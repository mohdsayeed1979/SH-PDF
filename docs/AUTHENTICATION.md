# SH PDF — Authentication

## Current state (this build)

* **Guest mode only**, and it is fully functional — every tool works with no
  account.
* `AuthService` is an interface. The only implementation wired is
  `GuestAuthService`:
  * `continueAsGuest()` → works.
  * `signIn` / `signUp` / `sendPasswordReset` / `deleteAccount` → throw
    `FeatureUnavailableException`.
* The UI is complete: Account screen, Sign in / Sign up / Forgot password forms
  (validated), Delete account entry (Account + Settings). Submitting a
  credentialed form shows a dialog reading **"Authentication is not enabled
  yet."** (from the exception message; spec §10). Delete account reads
  **"Account deletion will be available when account services are enabled."**
  **No fake authentication, no fake tokens, no fake success.**

```
AuthService (interface)
   ├── GuestAuthService        ← wired now
   └── SupabaseAuthService     ← planned drop‑in (same interface)
```

`AuthNotifier` (provider) exposes `user` / `isGuest` / `isSignedIn` to the tree
and never needs to change when the implementation is swapped.

## Enabling real auth (Supabase)

1. Add `supabase_flutter` to `pubspec.yaml`.
2. `Supabase.initialize(url: ..., anonKey: ...)` in `main()` **before**
   building `AppServices`. Read `url` / `anonKey` from `--dart-define` — never
   hard‑code (spec §39).
3. Implement `SupabaseAuthService implements AuthService`:
   * `signIn` → `auth.signInWithPassword`
   * `signUp` → `auth.signUp`
   * `sendPasswordReset` → `auth.resetPasswordForEmail`
   * `signOut` → `auth.signOut`
   * `deleteAccount` → call an Edge Function / RPC that deletes the user +
     their rows, then `signOut` (see `DELETE ACCOUNT` below).
   * `currentUser` → map `auth.currentUser` to `AppUser`; keep
     `AppUser.guest` when signed out.
4. In `lib/app/services_scope.dart`, construct `SupabaseAuthService` instead of
   `GuestAuthService` when Supabase is configured:
   ```dart
   auth: hasSupabase ? SupabaseAuthService(...) : GuestAuthService(preferences),
   ```
5. Remove `'auth.signIn'`, `'auth.signUp'`, `'auth.forgotPassword'`,
   `'auth.deleteAccount'` from `FeatureAvailability._comingSoon`
   (`lib/core/widgets/coming_soon.dart`). The forms already call the service;
   once it succeeds instead of throwing, they'll work.
6. Add an auth state listener that calls `AuthNotifier.notifyListeners()` (or
   convert `AuthNotifier` to subscribe to `onAuthStateChange`).

Guest mode must **remain** available after this (spec §26).

## Delete account (spec §28)

The Account + Settings screens already show "Delete account" with a Coming Soon
badge and an explanation. When Supabase is connected, the flow should be:

1. Confirmation dialog (irreversible warning).
2. Re‑authenticate if the session is old (Supabase may require a recent login).
3. Delete user data (Storage objects, DB rows) then the auth user — do this in a
   privileged Edge Function so RLS can't be bypassed from the client.
4. `signOut`, clear local data (`PreferencesService` keys), route to Home as
   guest.

## What is stored locally about auth today

Only a boolean "guest" flag in `shared_preferences`. No passwords, no tokens, no
PII. Passwords typed into the (non‑functional) forms are never persisted or
logged.
