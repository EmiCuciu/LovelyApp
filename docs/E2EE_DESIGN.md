# End-to-end encryption: design options and go/no-go (issue #61)

Written 2026-12-29 against `main` at `1a50e55`. Research only: no app code, schema or dependency changed. `DECISIONS.md` #7 still applies: the app must not claim end-to-end encryption (E2EE).

## 1. Recommendation

**No-go for now.** Do not start full E2EE.

- It changes the sync protocol, the schema, media upload, onboarding, recovery and partner replacement at once, and adds a new way to lose every memory for good.
- No library solves the hard part. The vetted ones protect primitives or live messaging. Key custody, recovery, device enrolment and a long-lived shared archive would be our own protocol, which APP_DESIGN.md §13 asks us not to improvise and which nobody is lined up to review.
- It needs a newer Flutter than the pinned 3.38.5 for the preferred library (section 6).

**One thing to decide first.** The person who runs the Supabase project is also one of the two partners. Row level security (RLS) does not bind the project owner, so the owner can read the other partner's private entries, sealed perspectives and secret capsules through the dashboard, the `service_role` key or a decrypted backup (`BACKUP.md`). E2EE is the only technical fix for that. If it matters to either partner, the answer becomes **go for option B** (author-only content), not option C.

Without new encryption:

1. Say in the privacy text (#46) who can read what: the two partners as the app allows, the project owner everything, Supabase as the host.
2. Keep two-factor sign-in on the owner's Supabase and GitHub accounts.

Revisit when any of these happens:

- the other partner wants content the owner cannot read;
- someone other than the two partners hosts, administers or uses the app;
- a reviewer for the protocol is available, and keeping a recovery secret is acceptable to both partners.

## 2. What the server can read today

On the device the database is SQLCipher (`DECISIONS.md`, #35). In transit it is TLS. On the server it is readable.

| Data | Where | Could E2EE hide it? |
|---|---|---|
| Note and perspective text, entry titles | `entry_bodies.body`, `.title` | Yes |
| Milestone titles | `milestones.title` (a second copy) | Yes |
| Comment text | `comments.body` (the app does not use it yet) | Yes |
| Photos | `memories` bucket, display and thumbnail JPEG | Yes |
| Photo descriptions, capture time | `media_attachments.description`, `.taken_at` | Yes |
| Photo checksum | `media_attachments.checksum`: SHA-256 of the original file | It lets the server confirm a guessed file. Needs a keyed hash |
| Avatar | `profiles.avatar_path`: the thumbnail itself, as base64 | Yes |
| Display name, space name, anniversary | `profiles`, `couples` | Yes, with UI changes |
| Mood, place | `day_pages.mood`, `.location_label` | Yes |
| Dates, visibility, kind, recurrence, reveal date, timezone, authors, timestamps, file sizes and dimensions, who is paired with whom | most tables | **No, or only by giving up server rules.** RLS, reveals, trash expiry, quota and history rules read them |

So even the best option hides content, not the shape of the relationship: which days have entries, who wrote them, how many photos, which capsules open when.

## 3. Threats E2EE would and would not address

| Threat | Today | With E2EE |
|---|---|---|
| Project owner reading the partner's hidden content | Not protected | Protected only if that content has a key the owner never gets (options B, C) |
| Supabase staff, leaked database, leaked `service_role` key | Not protected | Content protected, metadata not |
| Server swapping a partner's public key | Not applicable | Protected only if partners compare a safety number |
| Malicious app update. The owner builds and releases the app | Not protected | **Still not protected** |
| Unlocked or compromised phone or PC | Not protected once unlocked | Unchanged |
| Partner reading a sealed perspective or capsule early | RLS | Still RLS. Encryption cannot enforce a date |
| Removed partner reading later content | RLS, history rules | RLS, plus key rotation |

The fourth row limits the value of every option against the owner: it stops casual reading, not a determined developer who ships a build that uploads keys.

## 4. Options

| Option | What it is | Cost | Gain |
|---|---|---|---|
| **A. Stay as is** (recommended) | TLS, RLS, encrypted local database, honest privacy text | None | None new |
| **B. Author-only content** | Private entries, and secret capsules before their date, are encrypted with a key only the author holds | Medium-large: keys, recovery, ciphertext sync, photo encryption. No partner verification | Fixes the owner-reads-my-private-things case |
| **C. Couple-space E2EE** | All content encrypted; content keys wrapped for both partners | Very large: B plus partner verification, wrapping, rotation, migration | Server and host cannot read content |
| **D. MLS (RFC 9420) group** | Devices as members of an MLS group | Larger than C | Standard protocol, but aimed at live messaging |
| **E. Messaging ratchets** (Signal, Olm/Megolm) | As above, ratchet style | Larger than C | Poor fit |
| **F. One shared passphrase** | Both type the same secret, derive one key | Small | Weak: no rotation, no per-person privacy, not recommended |

**D and E do not fit a memory archive.** Their forward secrecy exists so that old traffic cannot be read later; this app exists to read old content later, on a new phone. RFC 9750 (MLS architecture) says a newly added device does not get the history, and that restoring it is the application's job and may weaken those guarantees. So MLS would still need the archive key layer of option C underneath, plus a delivery service for ordered commits.

**B has its own limits.** Changing private to shared means uploading the plaintext again. A secret capsule must open for the partner even if the author's device is off, so the author's device would have to publish the key on the date, or the capsule stays readable by the server. That is a product change to settle before choosing B; private entries alone are simple.

## 5. Sketch of option C (B is a subset)

Envelope encryption, using only library constructions. It still needs an independent review before any claim.

### Keys

| Key | Scope | Kept in |
|---|---|---|
| Account key pair (encrypt) and signing key pair | one per person | each of their devices, via `flutter_secure_storage`; a wrapped copy on the server |
| Space key, numbered epoch | one per pairing | wrapped to each partner's public key |
| Content key | one per entry, perspective, milestone and photo | wrapped by the space key, or by the author's account key if only the author may read |

Each ciphertext is authenticated together with its row id, column, author, couple, epoch and format version, and signed by the author, so the server cannot move or forge content. A sealed box alone does not identify the sender.

Private content must never be wrapped with the space key. RLS hides the row from the partner, not from the owner who is also the partner.

### Device enrolment

A new device creates its own key pair and shows a code; an existing device of the same person confirms it and hands over the account key, wrapped. With no existing device, only the recovery secret works. Comparing a typed or read-aloud code needs no new dependency; QR scanning would need one (camera support on Windows not checked).

### Partner verification

Both devices show a safety number derived from both people's public keys, compared in person or on a call. Until then the app shows *not verified*. The invite code cannot do this job: it is sent to the server in `accept_invite`. A changed partner key must warn, which fits the existing rule that a new pairing is confirmed again before anything syncs.

### Recovery and the lost-key warning

- A random recovery secret, shown once as a code or word list, wraps a copy of the account key stored on the server.
- It must **not** be derived from the sign-in password. Supabase Auth receives that password, and the app sends it again for account deletion and partner replacement. A password reset by email must not restore keys.
- The partner can restore **shared** content for someone who lost everything, by wrapping the space key to their new key after verifying again. Nobody can restore **author-only** content.
- Required text at set-up, in English and Romanian, with a typed confirmation: *If you lose all your devices and the recovery code, your private memories cannot be read by anyone, including us.*
- The current `keylost` handling (`DECISIONS.md`, #35) relies on "everything synced is rebuilt from the server". That would no longer be true without the account key.

### Partner replacement and leaving (#53)

Each new pairing gets a new space epoch; the newcomer receives only that one. This matches the `history_from` rule. The member who stays keeps the old epochs. A member who left keeps the keys and copies they already had, as they keep device copies today. The space name, anniversary, day mood and place need the newest epoch when set again.

## 6. Libraries

Versions and dates from the pub.dev API on 2026-12-29.

| Package | Gives | Notes |
|---|---|---|
| `sodium` 4.1.5 (libsodium) | XChaCha20-Poly1305, `secretstream`, sealed boxes, signatures, Argon2id; Android, Windows, web | **Preferred.** 4.1.5 needs Dart 3.14; 4.0.0 already needs 3.11. The pinned Flutter 3.38.5 has Dart 3.10.4. The last line that fits, 3.4.x, uses `sodium_libs`, which is marked discontinued |
| `cryptography` 2.9.0 | AES-GCM, XChaCha20, X25519, Ed25519, Argon2id | Works on the current SDK. Its Flutter plugin accelerates Android and Apple only; Windows is pure Dart, so X25519 and Ed25519 there are not native. No audit found |
| `webcrypto` 0.6.4 (Google, "not officially supported") | BoringSSL AES-GCM, ECDH, HKDF, ECDSA | Fits Dart 3.10. No Ed25519, X25519, XChaCha or Argon2 listed |
| `openmls` 5.0.0 | MLS through a third-party Dart wrapper | MIT. OpenMLS itself was audited by SRLabs (8 issues, one High, remediated per the OpenMLS blog); no audit of the wrapper found. See section 4 |
| `vodozemac` 0.10.0 | Olm/Megolm (Matrix) | Rust library had one Least Authority audit; the Dart binding is **AGPL-3.0**, a licence change for this MIT app |
| `libsignal_protocol_dart` 0.8.2 | Pure Dart Signal protocol | **GPL-3.0**; not Signal's own library |

libsodium 1.0.12 and 1.0.13 were audited in 2017 with no critical flaws found. That says nothing about later versions, the Dart binding or our protocol. `secretstream` detects truncated, reordered and modified chunks, which suits photo files.

## 7. What it touches in this codebase

### Sync and conflicts (the largest trap)

Encrypting the same text twice gives different bytes. The server compares plaintext:

- `push_entry_checked`, `push_perspective_checked`, `push_milestone_checked` (`0018`) raise `revision_conflict` only when the content differs, so every safe retry would look like a conflict;
- the `bump_body_revision` and `bump_milestone_revision` triggers would bump on every push;
- `push_perspective` (`0008`) skips an unchanged body with `is distinct from`. Without that skip, a safe retry of a ready perspective would hit the `perspective_body_locked` rule (`0005`);
- `''` means *blank* for tombstoned and purged milestone titles, and `bump_milestone_revision` and the checks depend on it.

Fix: send a keyed tag of the plaintext beside the ciphertext and compare that, and keep an empty title as `''`. The tag reveals only that a value did not change. The alternative, storing the ciphertext in the outbox and replaying it, still breaks "same text, new edit".

### Schema and server

New migrations only: ciphertext, epoch, format and tag columns; tables for public keys, wrapped keys and recovery blobs, under RLS; new RPCs. The bucket allows image MIME types only (`0001_core.sql`), so encrypted files need that list changed. Old app builds still call the old RPCs (`DECISIONS.md`, #21), so the server must refuse plaintext once a space is encrypted. Deleting an account must also delete its keys, without breaking the shared entries that stay for the partner.

### Migrating existing content

A device re-encrypts and replaces rows and photo objects, resumably, with both partners on the new build. Plaintext already in backups stays there for up to 12 months of retention unless those archives are deleted.

### Search, export, restore, web, backups

| Area | Effect |
|---|---|
| Search | None. It already runs over decrypted in-memory entries (`DECISIONS.md`, #33). A server-side search would become impossible |
| Export | Still works on the device and stays a **plaintext** ZIP. It is then the only recovery that needs no key, so prompt for it |
| Restore | Unchanged format; restored content is encrypted when pushed |
| Thumbnails | Already generated on the device; no server processing to lose |
| Web | **Exclude.** Not released, local store unencrypted, `flutter_secure_storage` calls its web implementation experimental, and whoever serves the page can change the code that holds the keys |
| Owner backups | Contain ciphertext. The restore drill can no longer prove content is readable without a member's keys |
| Notifications | None: local, with generic text |
| Capsules and perspectives | Visibility timing stays an RLS rule; in C the partner can already decrypt what RLS releases |
| Database quota | Slightly larger rows (nonce, tag, encoding, wrapped keys); not measured |

## 8. If the decision becomes go

1. Upgrade Flutter and Dart, then confirm `sodium` builds for Android and a Windows release, including CI.
2. Write the protocol and the server changes as a specification and get it reviewed.
3. Ship in stages: keys and recovery; private entries (B); then partner verification, shared content and photos (C).
4. Test with three accounts against the API, as in `SECURITY_REVIEW.md`: no plaintext in any table or object, a swapped key is detected, recovery works on a clean device, a replaced partner cannot decrypt new content.
5. Only then change the wording in the app and docs, and name what stays visible (section 2).

## 9. Verification

Checked on 2026-12-29:

- Package versions, SDK constraints, licences: `https://pub.dev/api/packages/<name>`
- `sodium`: https://github.com/Skycoder42/libsodium_dart_bindings
- `cryptography`, `cryptography_flutter`: https://github.com/dint-dev/cryptography
- `webcrypto`: https://github.com/google/webcrypto.dart
- `openmls` wrapper: https://github.com/djx-y-z/openmls_dart ; audit: https://blog.openmls.tech/
- `vodozemac`: https://github.com/matrix-org/vodozemac and https://github.com/famedly/dart-vodozemac
- libsodium audit: https://www.privateinternetaccess.com/blog/libsodium-audit-results/
- `secretstream`, sealed boxes: https://doc.libsodium.org/
- MLS: https://www.rfc-editor.org/rfc/rfc9750.html
- `flutter_secure_storage`: https://github.com/mogol/flutter_secure_storage

**Not verified:**

- Nothing was built or run. No library was tried on Android or Windows.
- Which stable Flutter release ships Dart 3.14, and what else that upgrade breaks (`drift_dev` is tied to the SDK, `DECISIONS.md`, #4).
- Whether the audits cover the exact versions that would be linked.
- Speed of pure Dart encryption on Windows, and size and build cost of any native library.
- Availability of an independent protocol reviewer and its cost.
- The statement about what the project owner can read follows from how RLS, `service_role` and `ops/backup` work; no hosted project was queried.
