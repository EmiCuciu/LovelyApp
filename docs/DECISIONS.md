# Decisions

## 2026-12-15 — Autonomous kickoff decisions

1. **Product name:** Lovely (working title).
2. **Users:** exactly 2 partners per couple space. No groups/public.
3. **Platforms:** Android + Windows first (same codebase).
4. **Stack:** Flutter + Supabase + Drift/SQLite. Chosen for one codebase + offline + realtime.
5. **V1 features (locked):** memory pages, two perspectives, time capsules, on this day, relationship highlights.
6. **Privacy default:** shared-with-partner only; private/sealed/secret-capsule visibility levels.
7. **No fake E2EE claim in V1.** Use TLS, RLS, signed URLs, encrypted local cache; plan real E2EE as later milestone.
8. **Offline-first:** local DB is source of truth; sync queue with conflict handling.
9. **No guilt mechanics:** no streaks, no activity comparisons, gentle optional notifications.
10. **Languages:** English + Romanian from start.
11. **Export is mandatory:** ZIP with originals + readable journal + `data.json`.

## Open decisions (need owner choice later)

- Backend project name/region and Supabase billing tier.
- Auth method: email+password only vs also magic link / OTP.
- Whether to allow video in V1.2 or V2 (storage cost).
- Exact app icon/name before release.
