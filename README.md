# Lovely

Private memory calendar for two people (Android + Windows).

## What this repo contains

- `APP_DESIGN.md` — full product design (features, UX, data model, security, roadmap).
- `docs/` — implementation decisions and backlog.
- `supabase/schema.sql` — draft database schema (Supabase/Postgres, RLS-first).
- `prototype/` — local visual prototype (open in browser).
- `app/` — Flutter app (Android/Windows/web), local-first demo.

## V1 scope (decided)

1. Memory pages (photos, notes, mood, cover photo per day).
2. Two perspectives (sealed notes, unlock when both ready).
3. Time capsules (reveal on future date).
4. On this day (memories from same date in past).
5. Relationship highlights (anniversaries, milestones, countdowns).

## Tech decision

- **App:** Flutter (single codebase: Android + Windows).
- **Backend:** Supabase (Auth, Postgres, Storage, Realtime).
- **Local/offline:** Drift (SQLite) + sync queue.
- **State:** Riverpod. **Routing:** go_router.

## Current status

- Design: done (`APP_DESIGN.md`).
- Prototype: finished at `prototype/index.html` (EN/RO, themes, visibility, trash, capsules).
- Flutter app: scaffolded at `app/` with calendar, day page, add flows, perspectives, capsules, milestones, On this day, trash, EN/RO, themes, export.
- Checks: `flutter analyze` clean, `flutter test` passing, `flutter build web` passing, headless Chrome render with no JS errors.
- Toolchain: Android SDK present but cmdline-tools/licenses pending; Visual Studio needed for Windows desktop build.
- Backend: Supabase schema drafted, not connected. Local demo uses SharedPreferences.

## Build commands

```powershell
cd app
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter build web --release
flutter build apk --debug        # after Android licenses
flutter build windows            # after Visual Studio C++ workload
```

Remaining V1 work is tracked in `docs/BACKLOG.md`.
