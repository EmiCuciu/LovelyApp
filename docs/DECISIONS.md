# Decisions

## 2026-12-15 — Autonomous kickoff decisions

1. **Product name:** Varvara & Emi.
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

## 2026-12-17 — Zero-cost V1 stack

**Decision:** V1 uses **Flutter + Drift/SQLite + Supabase Free**, with **Cloudflare Pages Free** only for the optional Flutter Web build. GitHub Actions and GitHub Releases provide CI and direct distribution. No paid backend or hosting plan is required for V1.

### Chosen components

| Layer | Choice | Free-tier caveat |
|---|---|---|
| App | Flutter, Android + Windows first, optional web | Flutter and the build toolchain are free. |
| Local data | Drift/SQLite, local source of truth, sync queue | No service cost; the prototype currently uses SharedPreferences until Drift is integrated. |
| Backend | Supabase Free: Auth, Postgres, Storage, Realtime | 500 MB database, 1 GB Storage, 50 MB per file, 50k MAU, 200 concurrent Realtime connections and 2M Realtime messages/month. Free projects pause after 7 days of low activity and can be restored for up to 1 year. No card prerequisite is documented for the Free plan. |
| Web hosting | Cloudflare Pages Free for the optional static Flutter Web build | 500 builds/month, 20-minute build limit, 100 projects/account, 20,000 files per deployment and 25 MiB per file. No static bandwidth cap is documented. Card-free signup is not explicitly confirmed. |
| CI and artifacts | GitHub Actions + GitHub Releases | Public-repository standard runners are free. Private GitHub Free includes $12/month of compute, roughly 2,000 Linux or 1,200 Windows minutes. Release assets are limited to 2 GiB per file; no total release bandwidth cap is documented. |
| Auth email | Resend Free as Supabase custom SMTP | 3,000 emails/month, 100/day and 3 domains. Supabase's built-in SMTP only sends 2 emails/hour to team addresses and is not production email. Brevo is an alternative, but its numeric free quota must be verified in the current account. |
| Notifications | Local notifications first; FCM for Android later | FCM is no-cost on Firebase Spark and needs no payment method; no numeric FCM quota is documented. FlutterFire FCM does not support Windows. Windows local toasts work, but repeating notifications are not supported and MSIX identity is recommended. |
| Distribution | GitHub Releases/direct downloads; stores optional | Direct APK/Windows downloads have no recurring cost. Google Play costs US$25 once and new personal accounts need 12 testers for 14 continuous days. The Microsoft Store currently has no Individual/Company registration fee and signs MSIX packages; verify the current program before release. |

### Why this choice

1. **Supabase fits the existing design.** It provides Auth, Postgres, private Storage and Realtime in one free project, and the draft schema is already Postgres/RLS-first. For exactly two users, this removes the need to build and secure custom authentication and authorization.
2. **Cloudflare is the web host, not the V1 backend.** Pages is a good free static host for the optional web build. A full Cloudflare stack would require Workers, D1, R2, custom Auth and application-level ownership checks. Workers Free allows 100k requests/day; D1 Free allows 5M reads/day, 100k writes/day and 5 GB total storage; R2 requires subscription/payment-method setup. That is more security work and a weaker fit than Supabase RLS for this app.
3. **Firebase is not the default.** Firebase Spark has no Storage and FlutterFire's Auth/Firestore/Storage Windows support is beta; Firebase warns that Windows is not production-ready. FCM remains a later option for Android remote notifications.
4. **The free path stays explicit.** Recurring infrastructure is $0 at expected V1 usage. Store fees, optional code-signing certificates, paid domain registration, SMS, video storage and paid support are outside the free stack and must be chosen deliberately.

### Free-tier risks and controls

- **Supabase inactivity pause:** a Free project can pause after 7 days of low activity. Keep local exports current, test restore, and accept that a paused project is not available until restored. Do not rely on the free tier as an SLA. The `supabase-keepalive` workflow calls the `keepalive` RPC on TEST and PRODUCTION every day, opens a GitHub issue when a call or the re-enable fails and re-enables its own schedule against the 60-day inactivity disable.
- **Storage and database quotas:** 1 GB Storage and 500 MB database can be exhausted by original photos. Compress before upload, enforce per-file limits, keep video out of V1 and monitor usage in the dashboard.
- **Email delivery:** free SMTP is best-effort and has daily/hourly limits. Verify the sending domain and test confirmation/recovery before release. Do not disable email confirmation just to avoid SMTP setup.
- **Build and CI limits:** Cloudflare Pages builds and private GitHub Actions minutes are finite. Build web artifacts once and reuse them; do not create a deployment per commit unless needed.
- **No production SLA:** free tiers do not guarantee availability, backups or support. V1 must keep the mandatory local export and must not claim E2EE or production-grade durability.
- **Security boundary:** RLS, private Storage and short-lived signed URLs are required before real data. UI filtering is not a security boundary. The original draft `supabase/schema.sql` was unsafe and has been replaced by `supabase/migrations/0001_core.sql`, which must pass the three-account tests before real data.

### Review triggers

Revisit the stack before silently paying for anything if any of these happen:

- database exceeds 400 MB or Storage exceeds 800 MB;
- egress, Realtime or MAU approaches 80% of the Free plan;
- the project pauses twice in 30 days, or availability becomes a hard requirement;
- email volume approaches 80 emails/day or deliverability becomes unreliable;
- Cloudflare Pages exceeds 400 builds/month or CI approaches 80% of included minutes;
- the app needs point-in-time recovery, guaranteed backups, an SLA or more than 200 concurrent Realtime connections.

If a trigger is reached, first reduce data/usage and verify export/restore. The fallback is a paid Supabase plan if the owner accepts the cost. An all-Cloudflare fallback is allowed only if the owner accepts a payment method for R2 and the additional custom Auth/authorization work. Firebase is not the preferred fallback because of its Storage and Windows limitations. Re-check provider pricing before release and at least every six months.

### Sources

Checked 2026-12-17:

- Supabase pricing: https://supabase.com/pricing
- Supabase platform limits: https://supabase.com/docs/guides/platform/limits
- Supabase project pausing: https://supabase.com/docs/guides/platform/pausing
- Supabase custom SMTP: https://supabase.com/docs/guides/auth/auth-smtp
- Cloudflare Pages limits: https://developers.cloudflare.com/pages/platform/limits/
- Cloudflare Workers pricing and limits: https://developers.cloudflare.com/workers/platform/pricing/
- Cloudflare D1 limits: https://developers.cloudflare.com/d1/platform/limits/
- Cloudflare R2 pricing and setup: https://developers.cloudflare.com/r2/pricing/ and https://developers.cloudflare.com/r2/get-started/
- Resend pricing: https://resend.com/pricing
- Brevo pricing: https://www.brevo.com/pricing/
- Firebase pricing: https://firebase.google.com/pricing
- FlutterFire overview: https://firebase.flutter.dev/docs/overview
- GitHub Actions billing: https://docs.github.com/en/billing/concepts/product-billing/github-actions
- GitHub Releases: https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases
- Microsoft Store developer accounts: https://learn.microsoft.com/en-us/windows/apps/publish/partner-center/open-a-developer-account
- Google Play registration fee: https://support.google.com/googleplay/android-developer/answer/6112435
- F-Droid inclusion policy: https://f-droid.org/docs/Inclusion_Policy

## 2026-12-19 — Supabase projects

**Decision:** two Supabase Free projects in the same organisation.

| Project | Purpose | Region |
|---|---|---|
| `lovely` | production, stays empty until the schema passes tests | `eu-west-1` (West EU, Ireland) |
| `TEST-LovelyApp` | schema and RLS testing with three accounts | `eu-central-1` (Central EU, Frankfurt) |

The regions differ because the test project was created after the production one. It has no effect on correctness; the production project keeps `eu-west-1`, which is the region recorded as the owner decision. Credentials and project references are stored in the owner's password manager and are not committed (see `docs/OWNER_SETUP.md` §3.5).

Production stays empty: no tables, no bucket, no photos. The hardened migration `supabase/migrations/0001_core.sql` is applied to the test project first, verified with `supabase/tests/README.md`, and only then applied to production.

## 2026-12-19 — Owner product decisions

Recorded from the owner's answers on 2026-12-19 (owner's reply during the issue #1 run), together with the matching issue #1 items and the zero-cost V1 stack decision above. Where the owner delegated the choice ("just to work", "what is free"), the free default is recorded and marked as delegated.

| Decision | Answer | Date and source |
|---|---|---|
| Auth method | Email + password with email confirmation, plus **Google sign-in** through Supabase Auth (Google OAuth provider). Magic link and OTP are deferred to a later version. | 2026-12-19, owner; email + password also checked in issue #1 |
| Display name | **Varvara & Emi** is final. Technical names (`Lovely`, `lovely_app`) stay until the release/identity work (#42, #43). | 2026-12-19, owner; product name first set 2026-12-15 |
| App icon | A **heart** mark with a pink gradient. Replaces the prototype plum `L` monogram (`prototype/index.html` `.mark`). The pink-gradient heart asset and its exports belong to the identity/release work: Android icons in #43 and web icons in #48. | 2026-12-19, owner |
| Android application ID | Final for V1: keep the current `com.lovely.lovely_app` (`app/android/app/build.gradle.kts`). No package move is needed. An installed app's ID can never change without reinstalling. | 2026-12-19, owner delegated ("just to work"); developer keeps the existing value |
| Android distribution | GitHub Releases/direct APK for V1 (manual updates, checksum in release notes). Google Play is not chosen for V1: it costs US$25 once and new personal accounts need 12 testers for 14 consecutive days if it is ever adopted. | 2026-12-19, owner; 2026-12-17 zero-cost V1 stack |
| Windows distribution | Direct installer downloaded from GitHub Releases for V1. Microsoft Store/MSIX stays optional (no Individual/Company registration fee at 2026-12-17 and the Store signs packages; verify terms before release). An unsigned direct installer triggers SmartScreen warnings. | 2026-12-19, owner; 2026-12-17 zero-cost V1 stack |
| Video | Stays out of V1 (1 GB Free Storage, 50 MB per file). Any V1.2/V2 video needs its own storage-cost decision first (#60). | 2026-12-19, owner delegated ("just to work"); 2026-12-17 zero-cost V1 stack |
| Domain and support email | No paid domain for V1: the privacy/support page is served from the free web-host URL and support uses a free mailbox. The exact free hostname and mailbox address are chosen and entered at setup time (#14, #46, #48) and are not committed. Email delivery caveat: free Resend only sends to arbitrary users from a verified sending domain, so #14 must pick a free SMTP path (or the owner later accepts a domain cost). | 2026-12-19, owner delegated ("what is free") |
| Repository visibility | Stays **public**, for free standard GitHub Actions runners and GitHub Releases. Never commit secrets or put them in the web build. | 2026-12-19, owner |

## 2026-12-20 — Drift local store replaces the JSON blob (issue #4)

**Decision:** local app state lives in Drift/SQLite instead of the `lovely_app_state_v1` SharedPreferences JSON blob.

### Pins and the `drift_dev` conflict

On Flutter 3.38.5 / Dart 3.10.4 the packages resolve together as:

- `drift: ^2.31.0`
- `drift_dev: ^2.31.0` (dev)
- `drift_flutter: ^0.2.8`
- `sqlite3_flutter_libs: ^0.5.42`
- `build_runner: ^2.15.1` (dev)

The earlier `drift_dev` SDK pin conflict is gone: `pubspec.lock` resolves `analyzer 8.4.1` on Dart 3.10.4 with no dependency overrides. Bump Flutter and Drift together; newer `drift_dev` releases require an analyzer newer than the pinned Flutter SDK supports.

### Local schema

- Schema version 1 mirrors `supabase/migrations/0001_core.sql` (`profiles`, `couples`, `day_pages`, `memory_entries`, `entry_bodies`, `media_attachments`, `milestones`) and adds local-only `perspectives`, `opened_capsules`, `local_settings` and the `sync_operations` queue (APP_DESIGN.md §12).
- Synced entity tables carry device UUID ids, timestamps, `revision`, `deleted_at` and `sync_state`; writes bump the revision and queue a `sync_operations` row in the same transaction.
- Schema snapshots live in `app/drift_schemas/`. Generate the next snapshot with `dart run drift_dev schema dump lib/data/local/database.dart drift_schemas/drift_schema_vN.json` and add a migration step plus a test for each version bump.

### Legacy import and web assets

- `importLegacyState` copies `lovely_app_state_v1` into Drift in one transaction and removes the key afterwards, only when the database is still empty, so a leftover key can never overwrite newer data. An unparseable blob is left in place so no data is lost; a failed key removal is logged.
- Web builds use Drift's wasm/IndexedDB backend. `app/web/sqlite3.wasm` (from the pinned Drift release) and `app/web/drift_worker.js` (compiled from `WasmDatabase.workerMainForOpen()` against the pinned Drift package) are committed because the web build does not download them at runtime.

## 2026-12-22 — Server-side two-perspectives reveal (issue #9)

**Decision:** the two perspectives of a day are paired by the same `day_id` with `kind = 'perspective'` and `visibility = 'sealed'`, one authored by each partner; no separate `perspective_group` column is added.

- `mark_perspective_ready(entry_id)` is author-only. It sets the entry to `ready`; when the partner's perspective for the same day is also ready or already revealed, both entries get `revealed_at = now()` and `sealed_state = 'revealed'` in the same transaction. The day's perspective rows are locked in id order so simultaneous ready calls cannot miss each other.
- `reveal_my_perspective(entry_id)` is author-only. It reveals the caller's own entry early; if the partner's perspective is already ready or revealed, both entries unlock through the same mutual-unlock rule. A partner or outsider calling either RPC for someone else's entry is rejected with `42501`.
- Sealed perspectives unlock only through `revealed_at`; a `reveal_date` on a sealed perspective does not expose the body. Secret capsules keep the `reveal_date` rule.
- **Body editing:** a perspective body is locked once its entry is `ready` or `revealed` (updates and deletes raise `perspective_body_locked`), and a ready/revealed entry cannot move back to `draft` or lose `revealed_at`. Draft perspectives remain editable.

## 2026-12-23 — Local data encrypted at rest (issue #35)

**Decision:** the native Drift database is a SQLCipher database keyed by a random 256-bit key held in the platform key store.

- **Key:** `DatabaseKey.generate()` (secure random, 64 hex characters) used as a raw SQLCipher key (`PRAGMA key = "x'...'"`), so no password derivation runs at startup. It is stored through `flutter_secure_storage` behind the mockable `DatabaseKeyStore` interface: Android Keystore on Android, DPAPI (`CryptProtectData`) on Windows.
- **Packages:** `sqlcipher_flutter_libs` `^0.6.8` replaces `sqlite3_flutter_libs` (the two ship the same native library and cannot coexist on Android); `0.7.0+eol` is an empty stub and is not used. `drift_flutter` is removed because it pulls in `sqlite3_flutter_libs`; `open_local_store_io.dart` and `open_local_store_web.dart` replace it with `NativeDatabase.createInBackground` and `WasmDatabase.open`. `flutter_secure_storage` and a direct `sqlite3` dependency are added. Drift is no longer shared across isolates (nothing used that).
- **Web:** not encrypted. The web target is a smoke-test and export surface and the browser sandbox is its boundary.
- **Windows runtime:** `sqlcipher_flutter_libs` 0.6.8 does have a Windows plugin (the earlier note that it had none was wrong). Its CMake builds a `sqlite3.dll` containing SQLCipher 4.10.0 (amalgamation hash-pinned with SHA-512 in the plugin) linked statically against OpenSSL, and `package:sqlite3` loads that DLL by its default name, so no committed binary and no override are needed. The build needs a static OpenSSL: `app/windows/setup-openssl.ps1` installs `openssl:x64-windows-static-md` with vcpkg and sets `OPENSSL_ROOT_DIR`; `release.yml`, `checks.yml` and `windows-encryption-check.yml` run it before `flutter build windows`. Locally, install the same vcpkg package and set `OPENSSL_ROOT_DIR` before building. An official-source vcpkg build of SQLCipher 4.6.1 was also verified to behave correctly (`cipher_version` 4.6.1, wrong or missing key gives SQLITE_NOTADB, `sqlcipher_export` works), but it is not shipped. If the loaded library is not SQLCipher, `ensureAvailable()` throws and the app shows the encryption-unavailable screen instead of starting. `windows-encryption-check.yml` builds the release, starts the exe and fails if `Documents\lovely.sqlite` starts with the plaintext SQLite header.
- **Migration from the unencrypted database:** a file that starts with the `SQLite format 3` header is plaintext. `EncryptedStoreOpener` stores the new key first, exports the database into `lovely.sqlite.encrypting` with `sqlcipher_export` (preserving `user_version`), verifies that the copy opens with the key, then renames the original to `.plaintext-backup`, moves the copy into place and deletes the backup. Any failure before the swap leaves the plaintext database untouched and the migration retries on the next start. Deleting the backup is a normal file delete, not a forensic wipe: SSD wear levelling and journalling file systems can keep old blocks.
- **Key loss:** if the encrypted file exists but the key is missing or does not open it, only a SQLite `NOTADB` (26) answer counts as a wrong key: the file is renamed to `lovely.sqlite.keylost-<timestamp>` (never deleted), a new key is created, and `LocalStore.keyLost` is set. Any other error (busy, I/O, full disk) or a key store read error propagates and touches nothing; Android's `resetOnError` is off so a Keystore failure cannot wipe the key. An interrupted migration is recovered at the next start (backup restored when the database is missing, leftovers deleted when it is valid). Everything synced is rebuilt from the server; only unsent outbox items (`sync_operations`) are lost, and the app shows a dismissible warning on the main screen (`keyLossWarning`).
- **Media cache:** photos are stored as strings inside database rows today, so they are encrypted with the database; there is no separate media file cache yet. When one is added (signed-URL downloads, thumbnails) it must live under `getApplicationSupportDirectory()` (app-private, not user-visible) and be encrypted with a key derived from the same stored key, or the risk of plaintext derivatives must be recorded here first. Exports written to the documents folder by the user's request stay plaintext ZIPs by design. Since #22 photo files are blobs inside the encrypted database (see *Photo pipeline*).
- **Startup time:** the opener logs `Encrypted store ready in N ms` with `debugPrint`. Raw hex keys avoid the 256k-iteration PBKDF2 of passphrase keys, so only page encryption (roughly 5-15% I/O overhead per SQLCipher's documentation) and one key-store read are added; the one-time migration is proportional to database size. This is an expectation, not a measurement: no device or SQLCipher build was available when this was written, so measure on a release build and record the number here.
- **Verification gap:** the opener logic is unit-tested with a fake `CipherEngine`, key store and a temp directory. The native `SqlCipherEngine`, the Keystore/DPAPI storage and "a copied file is unreadable" were not exercised in `flutter test` because the test host has no SQLCipher library; check them on a device with `sqlite3 lovely.sqlite` (it must report "file is not a database") before release.

## 2026-12-24 — Memory search runs over the in-memory state (issue #33)

**Decision:** the Memories search folds and filters the entries already loaded from the encrypted store instead of adding a Drift FTS5 table. No schema change.

- An FTS5 table would hold a second copy of every body and would need its own rules to follow capsule reveals, sealed perspectives and the write-behind queue. The app already keeps every entry in memory, and 5,000 entries are indexed and searched in under 200 ms on the test host (`app/test/memory_search_test.dart`). A mid-range Android device still has to be measured.
- Romanian diacritics (comma, cedilla and decomposed forms) are folded on both the text and the query.
- The index only holds text the signed-in member may read. Nothing is sent to the server.
- Revisit FTS5 if entries stop being loaded as a whole.

## Open decisions (need owner choice later)

None. Every V1 owner decision is recorded above; setup-time values (support mailbox, free hostname, SMTP path) are implementation details for #14, #46 and #48.

## 2026-12-24 — Outbox push (issue #19)

- The push worker (`app/lib/data/sync/`) reads the current row for each queued entity, so several edits are sent once and the newest content wins. Rows are removed only after the server answers; every call is safe to repeat.
- Writes go through `push_entry`, `push_perspective` and `purge_entry` (migrations `0008_sync_push.sql` and `0009_milestone_recurrence_monthly.sql`, the latter adding `monthly` to the server recurrence enum). Titles and recurrence live in `entry_bodies`, behind the same RLS boundary as the text; only shared milestones get a `milestones` row, and a tombstoned row has a blank title. "Delete forever" leaves a server tombstone and removes the body.
- SQLSTATE 42501, 22xxx and 23xxx park the operation as *Needs attention* (schema v4 columns `failure`, `next_attempt_at`); other errors retry with exponential backoff and jitter.
- A seeded or keyed demo row is sent only once it holds a user-written body, title or photo, and demo body text is never sent; once sent, later edits are always pushed (`was_pushed`). A local id that is not a UUID is sent as `serverEntityId(localId, session)` (unique per couple and author), which pull (#20) has to apply too.
- The queue is ordered by insertion (`rowid`). Resetting the app keeps pending purges.
- Pull (#20) must skip rows for which `SyncQueueRepository.hasPending` is true.
- Photo uploads are described in *Photo pipeline (#22)* below; an entry is labelled *Synced* only once its photos are uploaded.

## 2026-12-24 — Backups (#49)

- Weekly backup runs from Windows Task Scheduler on the owner's PC (`ops/backup/`), not from GitHub Actions: no production credentials or backup files leave the owner's machine through CI.
- Archives are encrypted with `age` to the owner's public key; the private key is needed only for restore.
- Procedure, retention and the restore drill: `docs/BACKUP.md`.

## 2026-12-24 — Synced milestones (issue #26)

- **29 February:** a yearly milestone dated 29 February falls on 28 February in non-leap years, so it stays in February. Monthly recurrences clamp to the last day of shorter months the same way. A recurrence never happens before its first date.
- **Source of truth:** the `milestones` row holds title, date, recurrence and deletion. A `memory_entries` row with the same id adds the author's note, photos and visibility; a partner's milestone may arrive without one.
- **Either partner edits** title, recurrence and trash state of a shared milestone through `push_milestone` / `purge_milestone` (`0014_shared_milestones.sql`, outbox type `milestone`). Note, photos and visibility stay with the author. `purge_milestone` sets `milestones.purged_at`, which no later push can clear; pull has to drop such rows. A server trigger keeps the row blank and tombstoned while its entry is not shared or was purged by its author. Concurrent edits are last write wins.
- **Anniversary:** `couples.anniversary_date`, edited under *Us* by either partner (outbox type `couple`), is shown as a yearly milestone that has no row of its own.
- **Reminders:** off by default; 1, 2, 3, 7 or 14 days before, with the same discreet text. A choice already saved on a device is kept.
- **Pull (#20)** has to apply server `milestones` rows to the local `milestones` table and `couples.anniversary_date` to the local couple row (`localCoupleId`), and to skip a milestone while `hasPending` is true for either `milestone` or `memory_entry`.

## 2026-12-24 — Incremental pull (issue #20)

- **Order:** push, then pull. A row with a queued outbox operation is never overwritten.
- **Purge:** `memory_entries.purged_at` (`0015_sync_pull.sql`) is permanent; later pushes are refused with `entry_purged` and the unsent text stays on that device.
- **Your own milestone:** a tombstone or `purged_at` on a server `milestones` row never trashes or deletes the author's entry, note or photos. Making a milestone private and a partner's purge both blank that row. A purged row is dropped locally; the entry stays as a note. A partner trashing your shared milestone therefore does not reach your device; your own trash state comes from the entry.
- **Blank titles:** a trashed `milestones` row arrives without a title, so the local title is kept.
- **Who is "me":** until sign-in exists, pulled own rows are stored under the local profile id.
- **Expiry:** trash that ran out is purged on the server only if its `deleted_at` is still older than 30 days, and rows the server knows expire locally only after a pull.
- **One account per database:** the first account that syncs owns it; any other account neither pushes nor pulls. A pull never removes an entry with media that was not uploaded.
- **Not pulled yet:** comments and reactions.

## 2026-12-24 — Photo pipeline (#22)

- **Export layout (#31):** `data.json` (schema in `docs/export-data.schema.json`), `journal.md`, `media/<day>/`, `unattached/` and `manifest.json`. Cloud-only photos are downloaded as the display derivative (the cached thumbnail when offline). A cancelled or failed export leaves no file; downloads already made stay in the 200 MB cache, so a retry reuses them.
- **Originals stay on the device and in the export.** Only two JPEG derivatives are uploaded: display (long edge 1600 px) and thumbnail (320 px), together under 600 KB. On the 1 GB Free quota that is at least 1,700 photos instead of a few hundred originals. A reinstall or a second device gets the display version; the original has to be kept in an export or the phone gallery. This narrows APP_DESIGN.md §14 ("keep original photographs") to the local device.
- **Measured size:** a synthetic 2400×1800 photo with gradients and grain stays under the 600 KB budget (`app/test/media_pipeline_test.dart`); quality steps down from 82 towards 50 until it fits. Real camera photos still have to be measured on a device.
- **Location:** derivatives are encoded from raw pixels, so no EXIF (GPS included) is uploaded. `taken_at` is read on the device and sent as a column. Originals keep their EXIF locally and in the export.
- **No resumable (TUS) upload:** nothing large is uploaded. An interrupted upload is sent again to the same path, an existing object counts as done, and the size of each object is checked before the media row is written.
- **Storage on the device:** originals and derivatives are blobs in the SQLCipher database (table `media_blobs`, schema v6), so the #35 rule holds without a second key or plaintext files. Originals are never evicted. Derivatives of uploaded photos are a 200 MB LRU cache, cleared when the sync session has no signed-in user. Web stays unencrypted, as before.
- **Paths:** `<couple_id>/<owner_id>/<media_id>/{display,thumb}.jpg` (`0016_media_uploads.sql`). The older `<couple_id>/<entry_or_day>/<file>` policies remain. Downloads use signed URLs valid for 10 minutes.
- **Quota:** each upload is checked against `StorageQuota` using the uploaded byte size stored per attachment (`byte_size`). A full quota parks the upload as *Needs attention* (`storage_full`) until it is retried.
- **Wi-Fi only:** off by default, per device; holds file uploads on anything that is not Wi-Fi or Ethernet.
- **Deleting:** removing a photo or deleting an entry forever removes its files and row. Purging on the server drops the media rows; files of an entry that only another device purged can remain, readable by their owner only. A pull that no longer lists a photo detaches it from its entry but keeps the original on the device that took it.
- **Dependencies:** `image` (JPEG encoding and EXIF reading; `dart:ui` only encodes PNG), and `crypto` and `http`, already in the tree, as direct dependencies.

- **Not pulled yet:** photos and other media, comments and reactions.

## 2026-12-24 — On this day (issue #27)

- A memory returns on the same day of any later month or year. Shorter months clamp: a memory from the 29th, 30th or 31st shows on the last day of a month without that date.
- "Today" is the date in the couple's timezone (local `couples.timezone`). The local default `UTC` means no timezone was received yet, so the device date is used.
- The recap is off by default. Its time is a device setting in device local time and respects quiet hours; only memories readable on that day schedule it.

## 2026-12-25 — Accounts and deep links (issue #16)

- **URI scheme:** `com.lovely.lovelyapp`, the application id without the underscore, which a URI scheme cannot contain (RFC 3986). Every email link (confirm, recovery, email change) returns to `com.lovely.lovelyapp://auth-callback`. That URL is what the Supabase dashboard needs under **Authentication → URL Configuration** (Site URL and Redirect URLs), on TEST and PRODUCTION.
- **Registration:** Android has an intent filter (Flutter's own deep linking is off, the activity is `singleTask`). Windows writes `HKCU\Software\Classes\com.lovely.lovelyapp` at every start and the installer writes the same key; a second launch with a link hands it to the running window.
- **Links:** only PKCE `code` or error links are accepted. A link carrying tokens is ignored, so a crafted link cannot sign the device into someone else's account. A link opened on another device cannot complete; the email's 8-digit code can be typed instead.
- **The account is optional.** The app works without one. A member who signs in without a couple sees a placeholder until #17; it is not forced again on later launches.
- **One account per device database:** the first account that signs in owns the local memories. Another account is signed out again with a message; nothing is moved, uploaded or deleted. Handing a device to another account needs a new, explicit feature.
- **Outbox binding:** queued operations carry `account_id` and `couple_id` (Drift schema v7). Operations made before sign-in or before a couple are adopted by the first ones; a mismatch parks them as *Needs attention*.
- **Sign-out (agreed by the owner)** removes the session and the cached photo derivatives. Text, original photos and unsent changes stay in the encrypted database and remain visible on the device, because the app is usable without an account; the user is asked first when something is unsent. Keeping text and original photos on the device is to be revisited once two-person sync works.
- **Environments:** only production builds use `lovely.sqlite`, the legacy import and the unsuffixed session keys. Other builds use `lovely-test.sqlite` with `-test` session and database keys, so a TEST account can never own real data. Debug Windows builds do not register the URI scheme.
- **Google sign-in** is decided (2026-12-19) but not built in #16.

## 2026-12-25 — Couple space and invites (issue #17)

- **One live invite:** `create_invite` expires the couple's earlier unused codes (`0017_single_active_invite.sql`), so a replaced code reports *expired*.
- **Confirmation is per device:** after create or join, nothing is pushed or pulled until the member sees the partner's name and confirms. It is enforced by the app, not by the server.
- **Memories from before pairing:** the confirmation asks whether to upload them. If not, their queued operations are marked `kept_on_device` and never sent, also after later edits.
- **Invite link:** `com.lovely.lovelyapp://invite?code=...` only fills in the code; joining always needs a tap. `app_links` (already used by Supabase) is a direct dependency for it.
- **System share** is Android only; Windows offers copy.

## 2026-12-25 — Sync conflicts (issue #21)

- **Revision check:** `0018_text_revisions.sql` adds a server-incremented `revision` to `entry_bodies` and `milestones`, and `*_checked` RPCs that refuse a push or "delete forever" based on an older revision (`revision_conflict`). The old RPCs stay, so older app builds still sync but are not protected.
- **Conflict:** the server version wins, the local text is kept on the device as a conflict copy, and *Us > Text versions* offers keep mine, keep theirs or keep both. Other unsent changes to the same item (date, recurrence) are dropped, but a visibility that hides more than the server's is kept and sent again. Changes queued before the upgrade are sent without a revision check.
- **Edit and deletion:** the edit wins. A refused trash or delete leaves the item restored with a notice; resolving a conflict also restores it.
- **History:** the last 10 earlier texts per entry, perspective or milestone are kept on each device (not on the server, not in the export). "Delete forever" removes them; content written by the partner loses its history and notices when it is hidden or purged. Your own conflict copies stay.
- **Per field:** body, entry and milestone titles and perspectives are checked. Visibility, dates, recurrence, deletion state, anniversary, day cover and profile name are last write wins (no free text is lost beyond the short profile name). Photo descriptions are last write wins and are not protected yet. Day mood and place are synced per field, last write wins.

## 2026-12-25 — Us screen (issue #18)

- **Avatar:** the 320 px thumbnail from the photo pipeline is stored as base64 in `profiles.avatar_path` (locally `profiles.avatar_media_id`). The partner can read it through the existing profile policy, so it needs no storage path, policy or migration.
- **Couple details:** name, anniversary and timezone are last write wins. An unset name or timezone is not sent, so it cannot overwrite the server value.
- **Leaving:** `leave_couple`, then the device forgets the space's name, timezone and anniversary. All content on the device is marked `kept_on_device`: it is never sent and pulls leave it alone, also after rejoining the same space. The former partner's profile is kept, soft-deleted, only for author names. A queued profile change follows the user to the next space.

## Account deletion (issue #13)

- **Shared entries:** live shared entries and their photos stay for an active partner, under an anonymised profile (`profiles.deleted_at`, empty name, no photo). This is the reversible default until the owner chooses otherwise; deleting them too is a change to `delete_account_data`. With no active partner they are removed.
- **Removed:** private, sealed (also revealed), capsule and trashed entries, the account's comments, reactions, invites and other photos. Shared milestones and couple details belong to the couple and stay. A space with no other account left is deleted.
- **Function:** `supabase/functions/delete-account` checks the password again, then deletes the data, the files and the auth user, in that order, so a failed run can be repeated. The SQL functions behind it are executable by `service_role` only.
- **This device:** memories stay and are marked kept on device, and the account binding is cleared so another account can sign in.
- **Web instructions:** `docs/ACCOUNT_DELETION.md`, to be published on the privacy page (#46).

## 2026-12-29 — Restore from an export (issue #32)

- **Add only:** restore never changes or deletes an existing entry, perspective, cover, anniversary, timezone or name. A demo entry or perspective that still matches the seed exactly is the one exception. Ids are kept, so a second import adds nothing.
- **Whose content:** the person importing says whether they made the export. If so, the exporter's content (`exportedBy` in `data.json`, or the local profile) becomes theirs and is queued for sync. Content carrying the signed-in user's own id is theirs either way.
- **Partner content:** kept on this device only, under the partner placeholder id. It is read-only, never queued, and pulls do not remove it. The server does not let one member write as the other.
- **Older exports** have no `exportedBy`: content the exporter wrote under an account id that differs from the importer's is restored as the partner's.
- **Untrusted input:** the ZIP is read in memory only, with limits on archive, file and total unpacked size, checked paths, stored or deflate entries with CRC, strict JSON fields, image signatures, and no foreign photo links. A newer `schemaVersion` is refused.
- **Signed in:** once an account has used the device, restore needs a confirmed pull and stops otherwise, so rows the server has are skipped. In the same space (a current member appears in the export) partner entries and ownerless milestones are left to the server. A device that never signed in restores without a pull; connecting it to a space later uploads under the normal first-connect choice.
- **Who is me:** the account bound to the device; own content is stored under the local profile id, like pulled rows.
- **Dependency:** `file_selector` (flutter.dev) to pick the ZIP on web and Windows. Android copies it to the cache through the app's own channel, size-capped, because the plugin loads the whole file into the Java heap.

## 2026-12-29 — History is hidden from new and returning members

- **Rule (owner):** someone who joins a space after anybody has left it, including a returning member, counts as a new account and sees none of the earlier content, their own included. The member who stayed keeps seeing everything. The first pairing is unchanged.
- **Server boundary:** `0023_hide_history_from_new_members.sql` stores `memberships.history_from` and a server-kept `history_at` on entries, milestones and photos, enforced by RLS, Storage policies and the reveal functions. Editing or uploading an old row later does not expose it. What the stayer wrote while alone is hidden too.
- **Day pages:** a new member sees a date only once it holds something they can see.
- **Not hidden:** the space's timezone. Name and anniversary were added by `0025` (see *Partner recovery*). Day `mood` and `location_label` carry their own times (`0024_day_details_history.sql`): a new member reads a value only if it was set after they joined, through the `day_details` function; the columns are not selectable. Writing over a hidden value replaces it for both.
- **Deleted accounts:** the anonymised profile is visible to members who were there when it was deleted, not to people who join later.
- **Backfill limit:** for spaces that had a departure before `0023`, only an active member who joined after another active member is restricted. A newcomer who is already alone stays unrestricted. Accepted: production is empty, so no hosted space has had a departure.
- **Device clock:** `history_at` is the earlier of the device's creation time and the server time, so a phone with a slow clock can hide what it writes right after someone joins.

## 2026-12-29 — Capsule reveal follows the couple timezone

- **Accepted (owner):** a secret capsule opens by the calendar date of the couple timezone, which either partner may change. Between two partners this opens it at most about a day early. No change.

## 2026-12-29 — Partner recovery (issue #53)

Defaults picked without the owner, the most secure option each time. Change the three intervals with a new migration.

- **Replacing a partner** (`0025_partner_replacement.sql`): the remaining partner enters their password and starts a request, waits **14 days**, then enters the password again and confirms within **7 days**, after which the request expires. The server refuses both steps unless the password was used in the last **10 minutes**.
- **Veto:** either partner can cancel at any time before confirmation, without a password. The other partner sees a warning on every main screen. There is no email or push notice, so someone who does not open the app for 14 days can be removed.
- **Space name and anniversary** follow the history rule too (`couple_details`): someone who joins after a departure sees them only once they are set again, meaning changed to another value by the member who stayed, or entered by the newcomer. A newcomer cannot erase a value they cannot see. The timezone stays visible.
- **Confirming the partner** is tied to the partner's account and join time, on every device. A new pairing has to be confirmed again before anything syncs. A device with no record of which partner it confirmed asks once more. While a signed-in member is waiting on this, every main screen shows that sync is paused, with a button to the confirmation screen.
- **Request ends** when either partner leaves or deletes their account. An open request cannot be restarted to hide its date.
- **After removal or leaving:** the remaining partner chooses **Invite a new partner** under *Us*, gets a new code and confirms the new name before anything syncs again.

What happens to content:

| Case | Member who stays | Member who goes | Whoever joins next, or returns |
|---|---|---|---|
| Leaves | Keeps everything already readable | No server access; device copies stay, marked kept on device | Sees nothing from before joining, their own included |
| Is replaced | Same as above | Same as above, applied when their app next checks the space | Same as above |
| Deletes the account | See *Account deletion* | Removed from the server | Sees nothing from before joining |

The private memories of a replaced partner are never shown to anyone else and stay on the server under their account, which is not deleted. What they had shared, including a perspective they marked ready and time capsules with a reveal date, follows the same rules as after leaving.

## 2026-12-29 — Comments and reactions (issue #54)

- **Scope:** notes and capsules the member can read, except private ones. Perspectives and milestones have no comments yet.
- **Reactions:** one heart per member per memory. Comments hold up to 500 code points; the author can edit or delete their own, also after the memory is hidden from them (delete only).
- **Visibility and history:** they follow the memory (`0026_comments_reactions.sql`). Someone who cannot read it, including a new or returning partner, sees none. "Delete forever" removes them on the server.
- **Sync:** `push_comment` and `set_reaction` from the outbox, sent after their memory. Each pull lists all of them, so removals need no tombstone; revisit if the list grows large. An edit of an already sent comment only updates it, so a deletion wins over an older edit. Concurrent edits are last write wins.
- **Memories that never upload** (demo, kept on device, restored for this device only): their comments and hearts stay on the device too, and are not sent later if the memory is.
- **Export:** `data.json` and `journal.md` include them, and restore adds them back under the same add-only rules.

## 2026-12-29 — Date ideas jar (issue #55)

- **Fields:** as in APP_DESIGN.md §12: title (up to 120 code points), details (up to 1000), status `idea` or `done`, and an optional planned date. No category.
- **Ownership:** shared like milestones: either partner edits, plans and deletes. No author is stored, so ideas stay with the partner after account deletion.
- **History and visibility:** `0027_date_ideas.sql` hides earlier ideas from a new or returning partner, also after the stayer edits them.
- **Calendar:** a planned idea shows on its day and as a calendar marker. No reminder.
- **Random pick:** only ideas that are neither done nor planned.
- **Deleting:** permanent, without trash. An edit of an already sent idea only updates it, so a deletion wins over an older edit. Concurrent edits are last write wins for the whole idea.
- **Restore:** into the same live space, ideas are left to the server, so one that exists only in the backup is skipped, as authorless milestones are.
- **Ideas that never upload** (kept on device, restored for this device only) stay there; deleting one the server already holds is still sent.

## 2026-12-29 — Private journal and secret surprises (issue #56)

- **Journal:** *Us > Private journal* lists the member's own private entries. No new entry kind, table or migration: a journal entry is a `private` entry, already author-only under RLS.
- **Day editor:** it no longer loads a private note, so writing the day's note cannot overwrite or share a journal entry. Journal entries are edited from the journal.
- **Sharing later:** always asks for confirmation, both from the journal and when the editor changes a private item. Nothing is saved if the item changed or went away meanwhile. A private capsule is shared as a capsule (`sealed` or `secret_capsule`), so it still opens on its date. A shared entry keeps its original date; someone who joined after a departure still does not see entries created before that.
- **Surprises:** a time capsule with "Partner can see that a capsule exists" unchecked (`secret_capsule`). Unchecking moves a reveal date of today or earlier to tomorrow, and the picker then offers only later dates. "Today" is the later of the device date and the couple date, and saving checks it again.
- **Known limit:** the partner's account can list the dates that have a day page through the API, including a day that only holds a private or secret entry. It reveals no content, type, author or reveal date.

## 2026-12-29 — App lock (issue #58)

- **Verification:** `local_auth` (flutter.dev), pinned to the last line that supports Flutter 3.38.5. Biometrics with the device PIN, pattern or password as fallback on Android; Windows Hello (with its PIN) on Windows. Not offered on web. Android needs `FlutterFragmentActivity`, `USE_BIOMETRIC` and AppCompat themes (hence `androidx.appcompat`).
- **Setting:** *Us > App lock*: off (default), immediately, or after 1, 5 or 15 minutes away. Per device, in `SharedPreferences`, never synced or exported. Every change needs a successful verification.
- **When it locks:** on every start, and on return after the chosen time. Leaving means the app is hidden or, on Windows, loses focus. The lock covers the whole navigator, so deep links and dialogs stay behind it, and keeps their state. System back is ignored while locked. The app is first built after the first unlock. If focus does not return within 2 seconds after a prompt, the away timer starts. With *immediately*, returning from a system picker also asks again.
- **Previews:** while the lock is on, Android gets the secure flag, so recents and screenshots are blank. On Windows the window stays readable until the timeout; discreet mode blurs it.
- **No permanent lockout:** if the device has no way left to verify (screen lock or Windows Hello removed), the lock screen offers to turn the lock off; it verifies once more and only turns it off if that is still impossible. A cancelled prompt or a biometric lockout never does. Last resort: clearing the app data (on Windows, `shared_preferences.json` in the app's support folder) removes the setting.
- **Not a new encryption layer:** the database key is unchanged. The lock guards the screen, not the files.

## 2026-12-29 — Accent colours and Android countdown widget (issue #57)

- **Accents:** rose (default), ocean, forest and violet, each in light and dark, checked in tests for 4.5:1 text contrast. Per device, in `SharedPreferences`, never synced or exported. Calendar art and cover styles are not built.
- **Widget:** native `AppWidgetProvider`, no plugin. It shows the days to the next shared milestone or the anniversary. No photograph, note or typed title leaves the encrypted database: built-in milestones are named, all others read "A special date". Private, sealed and secret items and capsules are ignored.
- **Discreet mode and app lock:** with either on, the stored snapshot holds no dates and the widget says it is hidden.
- **Staleness:** the app stores the texts for the next 60 days and the widget picks today's, about hourly. Partner changes appear after the app is next opened; after 60 days unopened the widget asks to open the app.
- **Not built:** the "on this day" photograph.

## 2026-12-30 — Remote Android notifications (issue #59)

- **Scope:** one event, the partner's perspective becoming ready. The message holds only its type; the phone supplies the text, language, quiet hours, lock-screen visibility and the *Perspectives ready* switch.
- **Client:** native `firebase-messaging` behind a method channel, not `firebase_core`/`firebase_messaging`: those would link the Firebase C++ SDK into the Windows build. No analytics; FCM auto-init is off until the switch and membership allow a token.
- **Trigger:** the author's app calls `notify-partner` with its own session after pushing a ready perspective. The server picks the recipient and announces each author and day once. No database trigger, `pg_net` or Vault secret. If that call fails, no push is sent for it until the app next makes the call; the partner still gets the local reminder after syncing. If every FCM send fails, the claim is released so the next call retries.
- **Token rotation limit:** `onNewToken` is not handled. If FCM rotates a token while the app is closed, that phone gets no push until the app is next opened and registers the new one; the old row is deleted when FCM reports it unregistered.

## 2026-12-30 — Android photo widget

- **What:** a second native widget showing a photo and its date; tapping opens that day (`com.lovely.lovelyapp://day/<date>`). No new dependency.
- **Outside the encrypted database:** the app writes copies of at most 12 photos (one per day, the 1600 px JPEG without metadata) as plain files in `noBackupFilesDir/photo_widget`: app-private, excluded from backup and device transfer, protected by Android's file-based encryption only.
- **Eligible:** shared, non-deleted, readable entries. No private, sealed, secret or partner-hidden capsule entries, nothing written by a former partner, no text or titles. A member keeps seeing their own earlier photos, as in the app.
- **Deleted:** the copies are replaced on every change of the selection and removed with discreet mode or the app lock on, and, when accounts are configured, unless signed in as a confirmed member (sign-out, leaving, removal).
- **Rotation:** Android redraws about hourly, also with the app closed, and the widget picks a random copy other than the last one. The set of days is picked anew on each day the app is opened.
- **Limit:** a partner's deletion, visibility change or removal reaches the widget only when the app next runs and syncs.


## 2026-12-30 — Go-live without the database backup job

- **Live:** production went live on 2026-12-30 with version 1.0.1.
- **Backup:** the owner does not run the backup job of `docs/BACKUP.md`. Supabase Free offers no downloadable backup, so if the production data is lost, only what is still on the devices and in ZIP exports can be recovered. Each partner should export a ZIP regularly and keep it off the device.
