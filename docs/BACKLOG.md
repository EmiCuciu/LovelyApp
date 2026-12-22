# Backlog (V1)

Status: `[ ]` todo, `[~]` in progress, `[x]` done.

## Phase 0 — Foundation
- [x] Install Flutter stable (Windows) — Flutter 3.38.5 in temp SDK.
- [x] Android toolchain — JDK 17, cmdline-tools, SDK 36, licenses, NDK; `flutter build apk --debug` passes.
- [x] Windows toolchain — Visual Studio 2022 C++ workload; `flutter build windows` passes and exe launches.
- [x] `flutter create --platforms=android,windows --project-name lovely_app app`
- [x] Add deps: riverpod, go_router, image_picker, intl, shared_preferences, path_provider.
- [x] Drift/SQLite — resolved on Flutter 3.38.5 / Dart 3.10.4 (drift/drift_dev 2.31.0, drift_flutter 0.2.8); JSON store replaced.
- [x] Zero-cost V1 stack decision — Flutter + Drift/SQLite + Supabase Free + Cloudflare Pages Free for optional web; GitHub Actions/Releases; Resend Free for Auth email (`docs/DECISIONS.md`).
- [ ] Supabase Flutter dependency — pending Supabase Free project credentials.
- [x] Set up app theme (tokens from APP_DESIGN.md).
- [x] Fonts — Manrope/Lora bundled with their SIL Open Font License files.
- [x] Set up localization (EN/RO ARB).
- [x] CI: format/analyze/test plus Web, debug APK and Windows builds.
- [x] Owner setup guide — GitHub, Supabase Free, security, notifications, signing and release (`docs/OWNER_SETUP.md`).
- [x] Migration workflow documented — `supabase/config.toml` + `docs/MIGRATIONS.md` (TEST → PRODUCTION, no manual SQL, no applied-migration edits).
- [ ] Free-tier guardrails — dashboard quota check, export/restore test and recovery plan for Supabase inactivity pause.

## Phase 1 — Trustworthy core
- [x] Supabase Free projects created — production (`eu-west-1`) and test (`eu-central-1`); schema not applied to production yet.
- [~] Schema migration hardened (`supabase/migrations/0001_core.sql`) — body split, two-member limit, invite RPCs, storage policies; pending test-project run.
- [x] RLS tests on the test project — pgTAP suite in CI + three-account manual guide (`supabase/tests/README.md`).
- [ ] Auth (sign up/in/out, recovery) with Resend Free custom SMTP.
- [ ] Couple space create/join by single-use invite.
- [x] Local Drift schema + repositories — schema v1, repositories, legacy import and in-memory tests in place.
- [x] Calendar month view (covers, markers, today).
- [~] Day page — notes/photos done; mood/location/cover editing pending.
- [~] Photo picker + local save — done; upload queue pending; compress before Supabase Storage upload.
- [ ] Sync engine (push/pull, retries, conflict copy).
- [~] Export — native/web ZIP with `data.json`, journal and local photos; cloud originals pending.
- [x] Trash — restore, confirmed permanent deletion and automatic 30-day expiry.
- [ ] Cloudflare Pages web deployment — optional static web build; keep Flutter build in GitHub Actions and publish the artifact.

## Phase 2 — Favorite 5
- [x] Two perspectives (local demo reveal).
- [~] Time capsules — create/open/secret done; discreet local notification pending.
- [x] Milestones/countdowns/recurring anniversaries.
- [x] On this day feed.
- [~] Discreet mode — text/photo previews hidden in-app, discreet notifications, Android recents thumbnail blanked (secure flag), Windows blur on focus loss. Manual Android recents screenshots pending. App lock is V1.1.

## Phase 3 — Polish
- [x] Local regression tests — editor preservation, recurrence, capsules, perspectives, trash and export.
- [ ] Accessibility pass (labels, focus, contrast, text scaling).
- [ ] Offline/conflict tests.
- [ ] Permission/RLS tests (2-account).
- [ ] Free-tier failure test — paused Supabase project, quota warning and export/restore without data loss.
- [ ] Performance pass (thumbnail grid, lazy loads).

## V1.1+ (later)
- [ ] Remote Android notifications with FCM; Windows stays on local toasts.
- [ ] Date ideas jar, comments/reactions, private journal, secret surprises, themes, widgets.
- [ ] Memory map, voice/video, monthly story PDF.
- [ ] E2EE (separate security project).
