# Supabase migrations

Production receives only migrations that passed on `TEST-LovelyApp`. Project refs and credentials stay out of the repo (password manager / CI secrets / local env).

## Projects

| Project | Role | Ref |
|---|---|---|
| `lovely` | PRODUCTION (empty until go-live) | keep in password manager / `SUPABASE_PROJECT_REF_PROD` secret |
| `TEST-LovelyApp` | test first, always | keep in password manager / `SUPABASE_PROJECT_REF_TEST` secret |

Never commit project refs in tracked files. `supabase link` writes `.temp/` (gitignored).

## One-time local setup

```powershell
# install CLI (pinned in CI to 3.7.0; use same major locally)
# Windows: scoop install supabase  OR  npm i -g supabase

supabase login
supabase link --project-ref <TEST_PROJECT_REF>   # writes supabase/.temp (gitignored)
```

Relink when switching target:

```powershell
supabase link --project-ref <TEST_PROJECT_REF>
# or
supabase link --project-ref <PROD_PROJECT_REF>
```

## Flow for every schema change

1. **New file, never edit applied migrations.** Add `supabase/migrations/<next_number>_<name>.sql` (next after the last applied file). Fixes to applied migrations go in a new numbered file.
2. **Prove it locally/CI.** `supabase start` then `supabase test db` (pgTAP tests in `supabase/tests/`). CI runs this on every `supabase/**` change.
3. **Push to TEST.**
   ```powershell
   supabase link --project-ref <TEST_PROJECT_REF>
   supabase migration list          # remote must match repo before push
   supabase db push                 # applies only pending migrations
   supabase migration list          # confirm all applied
   ```
4. **Manual verify on TEST.** Run the relevant scenarios from `supabase/tests/README.md` (three accounts A/B/C) and check Supabase Security/Performance Advisors.
5. **Backup before PRODUCTION push.** Take a schema + data dump before every production push (see [`BACKUP.md`](BACKUP.md)). Production stays empty until go-live (#47).
6. **Push to PRODUCTION.**
   ```powershell
   supabase link --project-ref <PROD_PROJECT_REF>
   supabase migration list          # must match what passed on TEST
   supabase db push
   supabase migration list          # confirm match
   ```
7. **Record it.** Note the migration/version in the issue or `docs/DECISIONS.md` when it affects a production decision.

## Edge Functions

`supabase db push` does not deploy functions. After the migrations of a project are pushed, deploy to the same linked project:

```powershell
supabase functions deploy delete-account
supabase functions deploy notify-partner
```

Supabase provides `SUPABASE_URL`, `SUPABASE_ANON_KEY` and `SUPABASE_SERVICE_ROLE_KEY`. `notify-partner` also needs the `FCM_SERVICE_ACCOUNT_B64` secret (`docs/OWNER_SETUP.md` section 7); without it, it sends nothing.

## Rules

- No manual SQL in dashboard for schema changes (except the documented first-time bootstrap on an empty TEST project during #6; after that use migrations).
- No secrets, project refs, or dump files in git. Dumps are encrypted and stored offline (see #49).
- If `migration list` shows drift, stop and reconcile before pushing.
