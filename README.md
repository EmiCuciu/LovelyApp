# Lovely

Private memory calendar for two people (Android + Windows).

## What this repo contains

- `APP_DESIGN.md` — full product design (features, UX, data model, security, roadmap).
- `docs/` — implementation decisions and backlog.
- `supabase/schema.sql` — draft database schema (Supabase/Postgres, RLS-first).
- `prototype/` — local visual prototype (open in browser).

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
- Flutter SDK: not installed in this environment; real app scaffold pending.
- Prototype: available in `prototype/index.html`.

## Next real build step

Install Flutter stable, then run:

```powershell
flutter create --platforms=android,windows --project-name lovely_app app
```

After scaffold, wire features in order from `docs/BACKLOG.md`.
