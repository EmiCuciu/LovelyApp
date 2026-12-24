# Encrypted backups and restore drill

`ops/backup/backup.ps1` runs on the owner's PC (Windows PowerShell 5.1 or newer). Each run writes one self-contained `lovely-backup-<UTC>Z.zip.age` with:

- `schema.sql`: schema of `public`, `auth` and `storage`, for reference and disaster recovery;
- `data.sql`: data of `public` and `auth` (users included), without `auth.schema_migrations`;
- `objects.json` and `files/`: every object in the `memories` bucket with its owner and content type.

A run fails, writes no backup and expires nothing when the bucket does not exist, a file referenced by `media_attachments` is missing, a download has the wrong size, or the user or file count fell by more than `maxCountDropPercent` since the last good run (`last-backup.json` in the output folder). If you really deleted that much, delete `last-backup.json` and run again. Retention only runs when that file is there to compare against.

The archive is encrypted with [age](https://github.com/FiloSottile/age) to your **public** key. Unencrypted files exist only in a temporary folder under `%TEMP%`, deleted when the run ends. A killed process or power cut can leave a `lovely-backup-*` folder there: the next run removes it. Keep disk encryption (BitLocker) on.

Retention, applied to the output folder and the copy folder: the newest backup of each of the last 8 weeks and of each of the last 12 months that have one. Every backup holds all photos, so plan for up to about 20 times the bucket size in each folder.

Backups never run in GitHub Actions, and no backup file, config or key belongs in this repository.

## One-time setup

1. Install the tools:
   ```powershell
   winget install FiloSottile.age
   winget install PostgreSQL.PostgreSQL.17
   ```
   Only the PostgreSQL "Command Line Tools" component is needed. `pg_dump` must not be older than the project's Postgres major version.
2. Create the key pair **outside the repository**:
   ```powershell
   age-keygen -o $HOME\lovely.agekey
   ```
   Put the printed `age1...` public key in the config. Store `lovely.agekey` in your password manager and on an offline medium, then remove it from the PC. Without it, no backup can be read.
3. Copy `ops/backup/backup.config.example.json` to `ops/backup/backup.config.json` (git-ignored) and fill it in:
   - `source` is production, `test` is `TEST-LovelyApp`.
   - `dbUrl`: the **Session pooler** connection string from the dashboard (Connect). The direct host is IPv6 only. Percent-encode special characters in the password.
   - `serviceKey`: the secret (`service_role`) key, from the dashboard API settings.
   - `caCertificate`: path to the database CA certificate (dashboard, Database settings, SSL configuration). Connections use `verify-full`.
   - `copyDirectory`: a second location (external disk or cloud-synced folder), or `""`. If it is set but unavailable, the run fails after writing the local backup.

   The file holds production credentials. Keep it readable by your Windows account only.
4. Run once by hand:
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File ops\backup\backup.ps1
   ```

## Weekly schedule

From the repository root, in a checkout that stays on `main`:

```powershell
$script = (Resolve-Path ops\backup\backup.ps1).Path
Register-ScheduledTask -TaskName 'Lovely backup' `
  -Action (New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$script`"") `
  -Trigger (New-ScheduledTaskTrigger -Weekly -DaysOfWeek Sunday -At 12:00) `
  -Settings (New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries)
```

The task runs while you are signed in; `-StartWhenAvailable` catches up after a missed time. Each run adds `OK` or `FAILED` to `backup.log` in the output folder. Check it monthly: nothing else alerts you.

## Restore drill (first backup, then every 6 months)

The restore **replaces** all rows in `public` and `auth` of the TEST project and uploads the photos. It does not delete other files already in the TEST bucket. It refuses to run unless `test.projectRef`, `test.apiUrl` and `test.dbUrl` all name the same project and that project differs from `source`. TEST then holds real personal data, including password hashes: restrict who can access it.

1. Make sure TEST has the same migrations as production (`docs/MIGRATIONS.md`, `supabase migration list`).
2. Bring `lovely.agekey` back temporarily.
3. Run:
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File ops\backup\restore.ps1 `
     -BackupFile <path to .zip.age> -IdentityFile $HOME\lovely.agekey
   ```
   Type the TEST project ref when asked.
4. Verify: point the app at TEST, sign in as each partner, open several days and their photos. In the TEST SQL editor, compare with production:
   ```sql
   select (select count(*) from auth.users) as users,
          (select count(*) from public.memory_entries) as entries,
          (select count(*) from storage.objects where bucket_id = 'memories') as files;
   ```
5. Remove the key file from the PC, clear the TEST data if you do not want it to stay there, and add a row below.

If production itself is lost: create a new project, apply the migrations with `supabase db push`, add it to the config as a `recovery` block (same fields as `test`), keep the lost project as `source`, and run the restore with `-RecoverProduction`.

## Drill log

| Date | Backup file | Result |
|---|---|---|
| not performed yet | | |
