# RLS and Storage tests for the Lovely schema

These are **pgTAP** tests. Run them locally or in CI against the Supabase local stack:

```sh
supabase start
supabase test db
supabase stop
```

`supabase test db` globs `supabase/tests/*.sql`, so every file in `supabase/tests/` must be a pgTAP test. Tests run in a rolled-back transaction, so nothing survives (`rollback` at the end of each file).

## CI

The `supabase` job in `.github/workflows/checks.yml` runs on every change to `supabase/**` (and on `workflow_dispatch`). It installs the Supabase CLI, runs `supabase start`, `supabase test db`, then `supabase stop` (`if: always()`). A broken RLS or storage policy makes the suite red.

## Files

- `supabase/tests/0001_membership_test.sql` — couples, invites, two-member limit, invite single-use and expiry, outsider isolation.
- `supabase/tests/0002_visibility_test.sql` — private/sealed/secret_capsule visibility, `entry_bodies`/`media_attachments` follow `can_read_entry_body`, reveal path, trash visibility, perspectives, timezone reveal, ownership rewrite blocked.
- `supabase/tests/0003_storage_test.sql` — read/write/delete policies on `storage.objects` (`memories` bucket), path helpers (`object_couple_id`, `object_ref_id`, `media_attachment_target_ok`), invalid/foreign paths rejected.
- `supabase/tests/0004_integrity_trash_test.sql` — day-page delete protection, cross-couple integrity triggers, couple-visible shared trash, immutable entry identity and server-side `revision`.
- `supabase/tests/0005_write_gates_cleanup_cover_test.sql` — trashed shared entries stay read-only for partner comments/reactions/media/uploads, storage reads for deleted shared/private/sealed objects, server-side empty day-page cleanup and day-page cover integrity/clearing.
- `supabase/tests/0006_two_perspectives_reveal_test.sql` — server-side perspective ready state, mutual unlock when both are ready, author-only early reveal, non-perspective rejection and locked bodies/state after ready.
- `supabase/tests/0007_couple_timezone_reveal_test.sql` — couple-local capsule reveal date helper around midnight and DST boundaries (`Europe/Bucharest`, `America/New_York`), timezone validation and `create_couple` timezone defaults.
- `supabase/tests/0008_keepalive_test.sql` — the `keepalive` RPC used by the scheduled keep-alive workflow is callable by `anon` without definer rights.
- `supabase/tests/0015_sync_pull_test.sql` — conditional expiry purges, purge marker that later pushes cannot undo, milestone flag on private entries, the realtime publication (never `entry_bodies`), pull visibility for the partner and the couple signal when an entry is hidden.
- `supabase/tests/0016_media_uploads_test.sql` — the `<couple_id>/<owner_id>/<media_id>/` photo folders: own-folder uploads only, partner reads follow entry visibility, no access through look-alike paths, purge drops media rows, media changes signal the couple.
- `supabase/tests/0014_shared_milestones_test.sql` — either partner edits, trashes and purges a shared milestone, outsiders cannot, a private or purged milestone cannot be republished.
- `supabase/tests/0019_trash_purge_job_test.sql` — the scheduled 30-day trash purge and the orphan photo cleanup: only expired trash is removed, referenced, avatar and fresh objects stay, members cannot run either job.
- `supabase/tests/0020_account_deletion_test.sql` — account deletion: what is removed and what stays for the partner, anonymised profile, emptied spaces, `service_role`-only functions. The Edge Function has its own tests: `node --test "supabase/functions/**/*.test.ts"` (Node 22.18 or newer).
- `supabase/tests/0022_sealed_capsule_reveal_test.sql` — a sealed time capsule opens to the partner on its reveal date; sealed perspectives, undated and trashed capsules stay closed.
- `supabase/tests/0023_hide_history_from_new_members_test.sql` — first pairing keeps earlier content visible; someone joining or rejoining after a departure sees and changes none of it, also after the stayer edits or uploads old rows.
- `supabase/tests/0024_day_details_history_test.sql` — day mood and place are set per field; values set before a newcomer joined stay hidden from them.
- `supabase/tests/0025_partner_replacement_test.sql` — replacing a partner: fresh password, 14-day wait, veto, expiry, private text stays with its author, the newcomer and a returning partner see no history, space name or anniversary.
- `supabase/tests/0027_date_ideas_test.sql` — date ideas: shared editing, code-point limits, a newcomer or returning partner sees none, account deletion.
- `supabase/tests/0028_push_notifications_test.sql` — push tokens and announcements: no member access, one announcement per perspective, only to the current partner and within their history, tokens dropped on leaving, replacement and account deletion.
- `supabase/tests/0028_journal_surprises_test.sql` — the partner reaches no row, text or photo of a journal entry or unopened surprise.
- `supabase/tests/0026_comments_reactions_test.sql` — comments and hearts: author-only edit and removal, they follow the memory into private, a newcomer sees none, "delete forever" removes them.

## Manual checks (TEST project only, optional)

The local stack cannot cover everything. Verify in the **TEST** Supabase project dashboard (`TEST-LovelyApp`) only:

1. Paste `supabase/migrations/0001_core.sql` into the dashboard SQL editor and run it. Expected: no errors, tables plus the `memories` bucket exist.
2. Create three accounts (A = first partner, B = second partner, C = outsider) with email confirmation disabled.
3. Confirm the same scenarios the pgTAP files assert: invite single-use/expiry, two-member limit, visibility matrix, storage read/write/delete, and that nothing is written to production until these pass.

Production starts empty: no schema is applied there until the tests pass on TEST.
