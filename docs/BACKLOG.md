# Backlog (V1)

Status: `[ ]` todo, `[~]` in progress, `[x]` done.

## Phase 0 — Foundation
- [ ] Install Flutter stable (Windows) + Android toolchain.
- [ ] `flutter create --platforms=android,windows --project-name lovely_app app`
- [ ] Add deps: riverpod, go_router, drift, sqlite3_flutter_libs, supabase_flutter, image_picker, intl.
- [ ] Set up app theme (tokens from APP_DESIGN.md), fonts (Manrope, Lora).
- [ ] Set up localization (EN/RO ARB).
- [ ] CI: format/analyze/test.

## Phase 1 — Trustworthy core
- [ ] Supabase project + schema migration (`supabase/schema.sql`).
- [ ] Auth (sign up/in/out, recovery).
- [ ] Couple space create/join by single-use invite.
- [ ] Local Drift schema + repositories.
- [ ] Calendar month view (covers, markers, today).
- [ ] Day page (notes/photos/mood/location/cover).
- [ ] Photo picker + local save + upload queue.
- [ ] Sync engine (push/pull, retries, conflict copy).
- [ ] Export (ZIP: media + HTML/MD journal + data.json).
- [ ] Trash (30-day restore).

## Phase 2 — Favorite 5
- [ ] Two perspectives (sealed/ready/reveal rules).
- [ ] Time capsules (hidden until date, discreet notification).
- [ ] Milestones/countdowns/recurring anniversaries.
- [ ] On this day feed.
- [ ] Discreet notifications (Android local/push, Windows in-app).

## Phase 3 — Polish
- [ ] Accessibility pass (labels, focus, contrast, text scaling).
- [ ] Offline/conflict tests.
- [ ] Permission/RLS tests (2-account).
- [ ] Performance pass (thumbnail grid, lazy loads).

## V1.1+ (later)
- [ ] Date ideas jar, comments/reactions, private journal, secret surprises, themes, widgets.
- [ ] Memory map, voice/video, monthly story PDF.
- [ ] E2EE (separate security project).
