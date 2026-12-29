# Security and privacy review (issue #40)

Reviewed 2026-12-29 on `main` at `3edf76e`, before account deletion (#13) and restore (#32). Re-check those two changes when they merge.

All runtime checks ran against a local Supabase stack with the repository migrations and three throwaway accounts (A and B as partners, C as an outsider). No hosted project was called, so dashboard settings, the hosted Security Advisor and the TEST run are still open (see [Owner actions](#owner-actions)).

## Threat model

Assets: notes, photos, dates and titles of two people; the account sessions; the local database key; the release signing key.

| Threat | What protects the data | What does not |
|---|---|---|
| Lost or stolen phone | SQLCipher database, key in the Android Keystore, session in secure storage, `allowBackup="false"` | The app has no lock of its own (#58). An unlocked phone shows everything, also after sign-out. |
| Partner curious about private or sealed content | Row level security on entries, bodies, media rows and photos; the server, not the app, decides | The partner can tell that something exists on a date, and can move a capsule reveal by up to about a day (findings 3 and 4). |
| Outsider with the public anon key | Every public table has RLS; write functions are not executable by `anon`; the photo bucket is private | Anyone can register an account and use the free quota while sign-ups are open (finding 1). |
| Leaked invite code | 128-bit random code, only its hash stored, single use, 24 hours, replaced by the next one, useless once the space has two members | Whoever uses it first becomes the second member; in a space nobody has left, they read the shared content. |
| Public repository | No secrets in tracked files or history, signing secrets only in the protected `production` environment | GitHub secret scanning and dependency alerts are off (finding 5). |

## Findings

No critical or high findings.

| # | Severity | Finding | Status |
|---|---|---|---|
| 1 | Medium | Sign-ups are open to anyone holding the anon key, which ships in every release. A stranger cannot reach your space, but can create their own and fill the 1 GB Storage and 500 MB database quotas. | Open, owner setting |
| 2 | Medium | A failed local write logged the whole database error, including the SQL parameters, so note text and titles reached the device log in release builds. | Fixed (`app/test/log_privacy_test.dart`) |
| 3 | Low | Either partner may change the couple timezone, and secret capsules open by that calendar date. Moving it far east opens a capsule up to about a day early. Reproduced. | Accepted by the owner (`docs/DECISIONS.md`) |
| 4 | Low | A private or secret capsule entry creates a day page both partners can list, and touches the couple row. The partner can infer that something exists on that date, not what it is. APP_DESIGN §9 says existence is hidden. | Open |
| 5 | Low | The public repository has secret scanning, push protection and Dependabot alerts disabled. | Open, owner setting |
| 6 | Low | `create_invite` accepted any lifetime from the caller. | Fixed (migration `0021`, `supabase/tests/0021_security_review_test.sql`) |
| 7 | Low | After one partner leaves, the other can invite a new person, who then reads the shared entries and revealed perspectives, including those the former partner wrote. | Fixed (migration `0023`, `supabase/tests/0023_hide_history_from_new_members_test.sql`) |
| 8 | Low | On Windows the export is an unencrypted ZIP in Documents, which OneDrive may upload. | Open, owner habit: move exports to a safe place and delete them from Documents |
| 9 | Low | Android uses a custom URI scheme, which another installed app can also claim and so see an invite code. Sign-in links are protected by PKCE, links carrying tokens are refused, and joining needs a tap. | Accepted for direct APK distribution; verified App Links need a domain |
| 10 | Low | Some commits in the public history carry a personal email address as author. | Open, owner choice |
| 11 | Info | Release obfuscation is on for Android only; the Windows build is not obfuscated. The source is public, so this hides little. | Accepted |
| 12 | Info | `anon` may execute a few helper and trigger functions (`is_couple_member`, `can_read_entry_body`, `handle_new_user`, `enforce_two_members` and others). They return nothing about other users or cannot be called directly, but the Security Advisor may list them. | Accepted: policies and the keep-alive fallback rely on anonymous reads returning empty results |
| 13 | Info | The lost-phone section of `docs/RUNBOOK.md` predates accounts and sync: it says the app creates no sessions and a new phone starts empty. | Open, update the runbook |
| 14 | Info | OpenSSL for Windows comes from the CI runner's vcpkg, so its version is not pinned or covered by the dependency check. First-party `actions/*` are referenced by tag, third-party actions by commit. | Accepted |

Open findings are recorded here only; no GitHub issues were created for them.

## Direct API results

| Request | anon | C (outsider) | B (partner) |
|---|---|---|---|
| Read any public table | empty | only own profile | what visibility allows: shared body; sealed status without text; no private or unrevealed capsule entry |
| `create_couple`, `accept_invite`, purge and cleanup jobs | permission denied | | |
| `create_invite`, `push_entry`, membership insert on A and B's space | | refused | |
| List, download, sign or upload A's photos | refused | refused or empty | A's private photo: not found |
| Change A's body or reveal A's sealed entry | | | no rows changed |
| Realtime changes of A and B's space | nothing | nothing | the shared insert only, not the private one |
| Realtime on `entry_bodies` | refused, not published | refused | refused |

After B leaves the space: B reads no bodies, and `PATCH` and `DELETE` with broad filters change nothing. The API rejects a `DELETE` without a filter.

## Other checks

| Area | Result |
|---|---|
| RLS | Enabled on every table in `public`; asserted by a database test. |
| `security definer` | Every one has a fixed `search_path`. |
| Database lint | One unused-variable warning in `reveal_ready_perspective_pair`. |
| Storage | Private bucket, 10 MB limit, image types only, no update policy, signed URLs valid for 60 seconds. |
| Local encryption | Random 256-bit key, Keystore on Android and DPAPI on Windows, plaintext databases migrated and removed, the app refuses to run without SQLCipher. Android never resets the key store on error. The web build is unencrypted and is not released. |
| Photos | Uploaded copies are re-encoded from pixels, so location metadata does not leave the device. Originals stay in the encrypted database. |
| Logs and analytics | No analytics or crash reporting dependency. Apart from finding 2, log lines carry error types or fixed text. |
| Notifications | Fixed generic text; a local payload is a category and an ID. A remote (FCM) message carries only its type, and its device tokens are removed on sign-out, leaving, partner replacement and account deletion. |
| Screen privacy | Discreet mode blocks the Android recents preview and screenshots, and blurs the desktop window when unfocused. It is off by default. |
| Android manifest | Permissions in the release APK: internet, network state, notifications, exact alarm, boot, vibrate, wake lock, biometric and fingerprint, FCM receive (`c2dm`) and the app's own not-exported receiver permission. Exported: the launcher activity, Firebase's `FirebaseInstanceIdReceiver` (senders need `c2dm.permission.SEND`) and AndroidX's `ProfileInstallReceiver` (needs `DUMP`). Every other activity, service, receiver and provider, including the app's push service and receiver, is not exported. |
| Windows | Per-user install without elevation, unsigned (SmartScreen warns). The URL scheme is registered for the current user. |
| CI and releases | Read-only default token, pull requests from forks get no secrets, release tags protected by a ruleset, `production` needs a reviewer, signing files removed after the build, symbols uploaded encrypted. |
| Tracked files and history | Pattern search for keys, tokens, private keys, project URLs and connection strings found only test placeholders. |
| Dependencies | The 176 hosted packages in `app/pubspec.lock` had no known advisories in OSV on the review date. Native libraries are not covered. |

## Owner actions

Before go-live (#47):

1. After both accounts exist, turn off **Allow new users to sign up** in the production Auth settings (finding 1). Turn it on only to add an account again.
2. In the production Auth settings, check that email confirmation is on, the minimum password length is 10, **Secure password change** is on and the redirect list holds only the app's callback.
3. Apply migration `0021` to TEST, then production (`docs/MIGRATIONS.md`).
4. Repeat the direct API table above against TEST, and run the Security Advisor on TEST and production.
5. In the GitHub repository settings, enable secret scanning, push protection and Dependabot alerts (finding 5).
6. Keep a screen lock on both phones and Find My Device on; on Windows use a password-protected account.
7. Optionally enable **Keep my email addresses private** and **Block command line pushes that expose my email** in GitHub (finding 10).
8. Decide finding 4.
