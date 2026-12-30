# Runbook

What to do when something goes wrong. No project refs, emails or keys in this file: take them from the password manager.

## What the app does today

Check this first; it changes most answers below.

- **Sign up, sign in, sign out and password recovery** work, and an account is optional. The first account that signs in on a device owns its memories; another account is refused.
- There is **no couple setup or invite screen** yet (#17). Without a couple **nothing is sent to the server** and items stay *Saved on this device*.
- Download (#20) and photo upload (#22) need a member of a couple.
- So the only copy of the memories is on each device, and it can be **stuck there**: without sync there is no way to move it to another device. The weekly backup (`docs/BACKUP.md`) covers only what is on the server.
- There is **no import**: an export ZIP cannot be loaded back into the app.
- **Export** (*Export ZIP* on the *Us* screen) is not encrypted. On Windows it is saved in Documents. On Android the system save dialog opens and you choose where the file goes (for example Downloads or Drive). It leaves out content hidden from you, such as your partner's unrevealed capsules.
- Pushing a `v*` tag makes the `release` workflow publish a GitHub Release with the APK, the Windows installer and `SHA256SUMS.txt` (`docs/OWNER_SETUP.md` §9.1). Running it by hand is only a dry run and gives no installable file. **No release exists yet and the signing secrets are not configured** (§8.2 is pending).

Never press *Reset local demo* (shown in non-production builds only) and never uninstall or clear app data while troubleshooting. **If a new APK will not install over the old app, stop. Never uninstall.**

## Supabase project paused

The app keeps working: it reads and writes its local database. Once sign-in exists, unsent changes stay queued and are retried (at most about 5 minutes apart, and on app resume), and a signed-in app that is online but cannot reach the server shows *Cloud sync paused; your memories are safe on this device*.

1. In the Supabase dashboard, open the paused project and choose **Restore**. A Free project can be restored for up to 1 year (`docs/DECISIONS.md`).
2. Wait until the project is healthy.
3. Until go-live the PROD check fails, because production has no tables yet (#47). Only TEST has to pass before then.
4. Run `gh workflow run supabase-keepalive.yml`, then `gh run list --workflow supabase-keepalive.yml`. After go-live both TEST and PROD must pass.
5. If the run fails, check the Actions secrets `SUPABASE_TEST_URL`, `SUPABASE_TEST_ANON_KEY`, `SUPABASE_PROD_URL`, `SUPABASE_PROD_ANON_KEY`, and that the schedule is enabled (`gh workflow list --all`).
6. Close the issue *Supabase keep-alive workflow is failing* if one was opened.
7. Two pauses in 30 days is a review trigger (`docs/DECISIONS.md`, *Review triggers*).

## Pause and restore drill (TEST)

**Needs a sign-in screen in the app**, which does not exist yet: without it nothing syncs and the banner never shows. Run it on TEST only, never on production.

1. Build the app against TEST, sign in, create an entry and wait for *Synced*.
2. In the Supabase dashboard, open `TEST-LovelyApp` → **Project Settings → General → Pause project**.
3. In the app (restart it once): open days, add and edit entries. Expected: everything works, the banner *Cloud sync paused* appears, new items stay *Saved on this device*.
4. Choose **Restore** in the dashboard and wait until the project is healthy.
5. Bring the app to the foreground. Expected: the banner disappears and every item becomes *Synced*.
6. In the TEST SQL editor, `select count(*) from public.memory_entries;` must include the entries of step 3.
7. Add a row below.

`app/test/cloud_paused_test.dart` covers the same sequence against a fake server. It does not replace this drill.

| Date | App build | Result |
|---|---|---|
| not performed yet | | |

## Monthly check

In the first week of each month (it runs daily from the 1st to the 7th, so a missed run is retried) the `maintenance` workflow opens a *Maintenance YYYY-MM* issue (#52) with the checklist from `ops/maintenance/`; January, April, July and October add the longer-interval items. Run `gh workflow run maintenance.yml` to open the current month by hand. Tick the boxes and close the issue. Any hit is a review trigger (`docs/DECISIONS.md`, *Review triggers*).

| Check | Where | Trigger |
|---|---|---|
| Database size | Supabase **Usage** | over 400 MB |
| Storage size | Supabase **Usage** | over 800 MB |
| Egress, Realtime, MAU | Supabase **Usage** | near 80% |
| Pauses | Supabase project emails, keep-alive issues | 2 in 30 days |
| Auth email volume and delivery | SMTP provider dashboard | about 80 a day, or unreliable |
| Cloudflare Pages builds | Cloudflare dashboard | over 400 a month |
| CI minutes | GitHub billing | near 80% of included |
| Availability, backup or connection needs | owner's judgement | point-in-time recovery, guaranteed backups, an SLA or over 200 Realtime connections |
| Weekly backup | `backup.log` (`docs/BACKUP.md`) | any `FAILED` or a missing week |

## Auth email not arriving

This applies to emails sent by the app and from the dashboard. The links open only on a device with the app installed; elsewhere, type the 8-digit code in the app.

1. Check the spam folder and the exact address under **Authentication → Users**.
2. Check the Supabase **Auth logs** for the send and its error.
3. Check which sender is configured (**Authentication → SMTP settings**):
   - Built-in sender: only 2 emails per hour, only to team addresses. Not for real users.
   - Custom SMTP: check host, port, user, password and sender address. Supabase allows up to 30 emails per hour.
4. If the SMTP provider is Resend, open its dashboard: look for the message (delivered, bounced, blocked), the domain verification (SPF/DKIM) and the quota. Free is 100 per day and 3,000 per month, and it reaches any recipient only from a verified domain. V1 has no paid domain, so the SMTP path is still to be chosen (#14).
5. Wait for the hourly limit to reset before trying again. Do not turn off email confirmation.
6. Review trigger: about 80 emails a day, or unreliable delivery.

## Lost or stolen phone

What protects the data:

- The local database is designed to be encrypted with SQLCipher, with its key in the Android Keystore, and Android backup of the app is off. **The SQLCipher behaviour has not been verified on a device yet** (`docs/DECISIONS.md`, 2026-12-23).
- This does **not** protect against someone who can unlock the phone: the app has no lock of its own. The phone's screen lock is the protection.
- Export ZIP files are not encrypted.

Steps:

1. **Lock** the phone with Google **Find My Device** (*Secure device*). Do not erase it yet: the memories on it may be the only copy.
2. Change the Google account password. Keep the phone on the account, or you cannot locate, lock or erase it.
3. Sign out the sessions. Today the app creates none. If the account has one, run in the production SQL editor:
   ```sql
   delete from auth.sessions
   where user_id = (select id from auth.users where email = '<partner email>');
   ```
   An access token already issued keeps working until it expires (1 hour by default).
4. Change that account's password (next section, *After sign-in exists*).
5. Only after you give up on getting the phone back, **erase** it. Everything that was only on it is then **permanently lost**.
6. Remove the phone from the Google account only after Find My Device confirms the erase.
7. A new phone starts **empty**: nothing is downloaded from the server yet.

If the app shows that its private key was lost (same phone, key store reset): the old database is kept as `lovely.sqlite.keylost-<timestamp>`, but it cannot be read without the old key. The warning says synced memories will download again; that is not true until #20.

## Partner locked out or forgot password

A forgotten account password: *Sign in → Forgot password?*, then open the link or type the code. The app itself opens without signing in. A forgotten **phone** PIN generally means a factory reset, which **deletes the data on the phone**: try every other way the phone maker or Google offers first. If the app does not start:

| What you see | Action |
|---|---|
| *Secure storage is unavailable* | Install a newer APK over the current one. |
| *Backend configuration is missing* | The build has no Supabase values. Install the APK from the latest GitHub Release over it (needs §8.2 done). |
| Anything else | Close the app and restart the phone. Do not clear its data. |

If the APK will not install over the old app, **stop. Never uninstall.**

If the reset email never arrives:

1. See *Auth email not arriving* first.
2. Check that you are talking to your partner (in person or by phone).
3. Set a temporary password with the Admin API, from your PC. Use ASCII characters only (Windows PowerShell can garble others). The key is the production `service_role` key; do not save it in a file or your shell history.
   ```powershell
   $key = Read-Host 'service_role key'
   Invoke-RestMethod -Method Put -Uri 'https://<project ref>.supabase.co/auth/v1/admin/users/<user id>' `
     -Headers @{ apikey = $key; Authorization = "Bearer $key" } `
     -ContentType 'application/json' -Body (@{ password = Read-Host 'temporary password' } | ConvertTo-Json)
   ```
4. Delete the old sessions (SQL above).
5. Then ask your partner to use *Forgot password?* once, so that only they know the password.

## Free quota near the limit

Review triggers (`docs/DECISIONS.md`): database over 400 MB or Storage over 800 MB (limits 500 MB and 1 GB); egress, Realtime or MAU near 80%; about 80 emails a day; Cloudflare Pages over 400 builds a month; CI near 80% of included minutes.

1. Check the dashboard **Usage** page. For the details:
   ```sql
   select pg_size_pretty(pg_database_size(current_database()));
   select pg_size_pretty(sum((metadata->>'size')::bigint)) from storage.objects where bucket_id = 'memories';
   ```
2. Run a backup first (`ops\backup\backup.ps1`) and confirm the `OK` line in `backup.log`.
3. Clean TEST first if the limit is there: remove restore-drill data and test files.
4. In production, delete in the app what you no longer want and use *Delete forever* in *Trash* (deleted items are otherwise removed after 30 days). This reaches the server only once sync works.
5. Delete Storage files only through the dashboard Storage page or the API, never with SQL, and only files that no `media_attachments` row uses: the backup fails on a missing file.
6. If files really dropped by more than `maxCountDropPercent`, delete `last-backup.json` in the backup folder before the next backup (`docs/BACKUP.md`).
7. Still near the limit: the owner decides about a paid plan and records it in `docs/DECISIONS.md`.

## Bad migration in production

Production stays empty until go-live (#47).

1. **Stop.** No more `supabase db push`, no manual SQL.
2. **Protect the good backup.** A newer backup from the same week replaces the older one. Copy the last good `.zip.age` to another folder and run `Disable-ScheduledTask -TaskName 'Lovely backup'`.
3. Find what happened: `supabase migration list` (linked to production) and the database logs.
4. **Link to TEST and check it**, before any command that changes a database:
   ```powershell
   supabase link --project-ref <TEST_PROJECT_REF>
   Get-Content supabase\.temp\project-ref
   ```
   The output must be the TEST ref. If it is not, stop.
5. **Restore into TEST** (`docs/BACKUP.md`, *Restore drill*). TEST must have the schema the backup was taken from. If TEST already has the bad migration, move that file and any later ones out of `supabase/migrations/`, run `supabase db reset --linked` (it erases TEST; only right after step 4), then restore.
6. **Take the good rows out of TEST now**, before TEST gets any migration again. One `--table` per damaged table; the file holds personal data, so keep it outside the repository:
   ```powershell
   pg_dump -h <TEST pooler host> -U postgres.<TEST_PROJECT_REF> -d postgres --data-only --column-inserts --table=public.<table> -f $HOME\lovely-good-rows.sql
   ```
7. **Fix forward.** Put the moved files back. Never edit or delete an applied migration. Write a new numbered migration, add a pgTAP test, and follow `docs/MIGRATIONS.md`: `supabase test db`, TEST, check, production.
8. Copy the lost rows into production from the file of step 6 with reviewed SQL, then delete the file. `restore.ps1` cannot write into the existing production project.
9. Run `Enable-ScheduledTask -TaskName 'Lovely backup'` and one backup by hand; confirm the `OK` line in `backup.log`.

### Production is unusable: recover into a new project

1. Create the project and add it to `ops/backup/backup.config.json` as `recovery`; keep the lost project as `source` for now.
2. Move the migrations newer than the backup's schema (including the bad one) out of `supabase/migrations/`. Link to the new project, check the ref as in step 4 above, and run `supabase db push`.
3. Restore with `-RecoverProduction` (`docs/BACKUP.md`).
4. Put the files back and apply the fix with `supabase db push`, only after the same order (restore, then these migrations) kept the rows on TEST. If the bad migration still damages them there, do not run it: mark it applied with `supabase migration repair --status applied <version>`, then push the fix.
5. In `backup.config.json`, make `source` the new project (`projectRef`, `apiUrl`, `dbUrl`, `serviceKey`) and remove `recovery`.
6. Run one backup by hand and confirm the `OK` line in `backup.log`, then re-enable the scheduled task.
7. Update the `SUPABASE_PROD_*` secrets and build the app again.

The backup is weekly, so up to a week of server changes can be missing. No restore drill has been recorded yet (`docs/BACKUP.md`, *Drill log*): do one before go-live.

## Android keystore or its password lost

No upload key is configured for releases yet (`docs/OWNER_SETUP.md` §8.2 is pending); this applies once it is.

Consequences: a new APK signed with another key **cannot update** the installed app. Android requires uninstalling first, which **deletes the local data**, and today that is the only copy. An export (see *What the app does today*) is a readable copy, but it cannot be loaded back. The Windows app is not affected.

Recovery, in this order:

1. Restore the keystore and passwords from the two backup places (`docs/OWNER_SETUP.md` §8.2) or the password manager.
2. Look for `lovely-upload.jks` on PCs you built on. Check the fingerprint with `keytool -list -v` against the `ANDROID_SIGNER_SHA256` repository variable.
3. The `ANDROID_KEYSTORE_BASE64` Actions secret cannot be read in the GitHub UI. A reviewed one-off workflow could export it, encrypted **with your `age` public key**, as an artifact. It must run in the `production` environment, which accepts only `v*` tags: give it `on: push: branches: [<temporary branch>]`, add that branch under Settings → Environments → `production` → *Deployment branches and tags*, push it and approve the run. Do not use a `v*` tag for this. Afterwards download the artifact, then remove that rule, the branch and the workflow run. Never print it or upload it unencrypted (the repository is public).
4. If it is gone for good: **keep the installed app**. It keeps working, it just cannot be updated. Do not uninstall until there is a way to move the data (sync with download, or a readable export plus import).
5. Then create a new key (§8.2), update the four keystore secrets and `ANDROID_SIGNER_SHA256`, and release.

If the key was **stolen** rather than lost: replace it the same way, delete the GitHub Releases and `release` runs with APKs signed with it, and tell your partner to install only APKs from releases published after the change.
