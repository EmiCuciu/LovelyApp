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

- **Supabase inactivity pause:** a Free project can pause after 7 days of low activity. Keep local exports current, test restore, and accept that a paused project is not available until restored. Do not rely on the free tier as an SLA.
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

| Project | Purpose | Region | Project ID |
|---|---|---|---|
| `lovely` | production, stays empty until the schema passes tests | `eu-west-1` (West EU, Ireland) | `pndqmsyhufjlzrvooiq` |
| `TEST-LovelyApp` | schema and RLS testing with three accounts | `eu-central-1` (Central EU, Frankfurt) | `fbdylywkzbpfbosrppfz` |

The regions differ because the test project was created after the production one. It has no effect on correctness; the production project keeps `eu-west-1`, which is the region recorded as the owner decision. Credentials are stored in the owner's password manager and are not committed.

Production stays empty: no tables, no bucket, no photos. The hardened migration `supabase/migrations/0001_core.sql` is applied to the test project first, verified with `supabase/tests/README.md`, and only then applied to production.

## 2026-12-19 — Owner product decisions

Recorded from issue #1 (owner checkmarks) and from the zero-cost V1 stack decision above. Items without an owner answer remain in *Open decisions* below.

| Decision | Answer | Date and source |
|---|---|---|
| Auth method | Email + password with email confirmation. Magic link and OTP are deferred to a later version. | 2026-12-19, owner checkmark in issue #1 |
| Display name | **Varvara & Emi** is final. Technical names (`Lovely`, `lovely_app`) stay until the release/identity work (#42, #43). | 2026-12-19, owner checkmark in issue #1; product name first set 2026-12-15 |
| App icon | The prototype brand mark (the existing prototype asset; no separate icon file was supplied): white Lora **L** on a plum gradient rounded tile (`#A04562` → `#8A3450`; `prototype/index.html` `.mark`, `prototype/styles.css` lines 45–51). Platform adaptive/ICO/PNG exports belong to #42. | 2026-12-19, owner checkmark in issue #1 |
| Android distribution | GitHub Releases/direct APK for V1 (manual updates, checksum in release notes). Google Play is not chosen for V1: it costs US$25 once and new personal accounts need 12 testers for 14 consecutive days if it is ever adopted. | 2026-12-17 zero-cost V1 stack (GitHub Releases/direct downloads; stores optional); issue #1 item recorded 2026-12-19 |
| Windows distribution | Direct installer downloaded from GitHub Releases for V1. Microsoft Store/MSIX stays optional (no Individual/Company registration fee at 2026-12-17 and the Store signs packages; verify terms before release). An unsigned direct installer triggers SmartScreen warnings. | 2026-12-17 zero-cost V1 stack; issue #1 item recorded 2026-12-19 |
| Video | Stays out of V1 (1 GB Free Storage, 50 MB per file). Any V1.2/V2 video needs its own storage-cost decision first (#60). | 2026-12-17 zero-cost V1 stack; issue #1 item recorded 2026-12-19 |

Still open without an owner answer: Android application ID, domain and support email, and repository visibility.

## Open decisions (need owner choice later)

- **Android application ID** — final value not chosen. The current code uses `com.lovely.lovely_app` in `app/android/app/build.gradle.kts`. It must be final before the first APK leaves the owner's machine (#42): an installed app's ID can never change without reinstalling.
- **Domain and support email** — not chosen. Needed for the privacy/support page (#46), Auth emails through Resend with a verified sending domain (#14), and Auth redirect URLs.
- **Repository visibility** — the repository is currently **public**; the owner must choose public or private (#2).
