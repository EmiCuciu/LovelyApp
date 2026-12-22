# Lovely

Private memory calendar for two people (Android + Windows).

## What this repo contains

- `APP_DESIGN.md` — full product design (features, UX, data model, security, roadmap).
- `docs/` — implementation decisions and backlog.
- `supabase/migrations/` — versioned database migrations (Supabase/Postgres, RLS-first); `supabase/tests/` — RLS test guide.
- `prototype/` — local visual prototype (open in browser).
- `app/` — Flutter app (Android/Windows/web), local-first demo.

## V1 scope (decided)

1. Memory pages (photos, notes, mood, cover photo per day).
2. Two perspectives (sealed notes, unlock when both ready).
3. Time capsules (reveal on future date).
4. On this day (memories from same date in past).
5. Relationship highlights (anniversaries, milestones, countdowns).

## Tech decision

- **App:** Flutter (single codebase: Android + Windows, optional web).
- **Backend:** Supabase Free (Auth, Postgres, Storage, Realtime).
- **Local/offline:** Drift (SQLite) + sync queue; local data is the source of truth.
- **Web hosting:** Cloudflare Pages Free for the optional static Flutter Web build.
- **CI/distribution:** GitHub Actions + GitHub Releases; direct APK/Windows downloads.
- **Auth email:** Resend Free as custom SMTP.
- **Notifications:** local first; FCM for Android later. No Windows FCM.
- **State:** Riverpod. **Routing:** go_router.

V1 has no mandatory recurring infrastructure cost. Supabase Free includes 500 MB database, 1 GB Storage and 50 MB/file, and pauses after 7 days of low activity; it is not an SLA. Google Play's US$25 one-time fee and optional code-signing certificates are outside the free stack. No E2EE is claimed. See `docs/DECISIONS.md` for limits, risks and review triggers.

## Current status

- Design: done (`APP_DESIGN.md`).
- Prototype: finished at `prototype/index.html` (EN/RO, themes, visibility, trash, capsules).
- Flutter app: scaffolded at `app/` with calendar, day page, add flows, perspectives, capsules, milestones, On this day, trash, EN/RO, themes, bundled fonts, and ZIP export with journal and local photos.
- Checks: `flutter analyze` clean, `flutter test` passing, web/APK/Windows builds passing, headless Chrome render with no JS errors.
- Toolchain: Flutter 3.38.5, JDK 17, Android SDK 36 + licenses, Visual Studio 2022 C++ workload — all installed and green in `flutter doctor`.
- Backend: Supabase Free is the chosen V1 backend, but it is not connected yet. Migrations live in `supabase/migrations/` (0001–0005) and the migration flow is documented in `docs/MIGRATIONS.md` (TEST → PRODUCTION, no manual SQL). RLS is covered by pgTAP tests in `supabase/tests/` (run in CI). Local demo uses Drift/SQLite.
- Free-tier guardrails: Supabase Free can pause after 7 days of low activity; exports and restore tests are mandatory. Cloudflare Pages is only for the optional web build.
- Windows build note: on this machine Dart 3.10.4 cannot create symlinks on the D: drive. Workaround: plugin folders in `app/windows/flutter/ephemeral/.plugin_symlinks` are copied, and the local Flutter tool was patched to accept real directories there. No repo files depend on this patch.

## Build commands

```powershell
cd app
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter build web --release
flutter build apk --debug        # -> build/app/outputs/flutter-apk/app-debug.apk
flutter build windows            # -> build/windows/x64/runner/Release/lovely_app.exe
```

Remaining V1 work is tracked in `docs/BACKLOG.md`. Owner-only account, secret, signing and release steps are in `docs/OWNER_SETUP.md`.
