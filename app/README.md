# Lovely — Flutter app

Local-first Flutter app for Android and Windows, plus a web target used for smoke tests and browser export.

## Run

```powershell
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter run -d windows   # needs Visual Studio "Desktop development with C++"
flutter run -d chrome    # visual smoke target
```

## Environment

The Supabase URL and anon key are injected at build time; nothing is hard-coded.

1. Create `env/test.json` with the `TEST-LovelyApp` project values. The whole
   `env/` directory is git-ignored, so no real values are ever committed:

```json
{
  "SUPABASE_URL": "https://<project-ref>.supabase.co",
  "SUPABASE_ANON_KEY": "<anon-key>",
  "APP_ENV": "test"
}
```

2. Run against TEST with:

```powershell
flutter run -d windows --dart-define-from-file=env/test.json
```

Release builds get `SUPABASE_URL` and `SUPABASE_ANON_KEY` from the `SUPABASE_PROD_URL`
and `SUPABASE_PROD_ANON_KEY` GitHub Actions secrets, with `APP_ENV=production` (`.github/workflows/release.yml`). PR builds
pass no backend configuration and run against fakes.

Only `APP_ENV=production` builds use the real local data (`lovely.sqlite`). Every other build keeps its own
database (`lovely-test.sqlite`) and session, so signing in to TEST cannot bind real memories to a TEST account.
Data written by test builds made before this change stays in `lovely.sqlite` and shows up in the production build.

When the configuration is missing the app shows a startup screen explaining how
to inject it instead of crashing. Settings → About shows the environment the
build uses, with TEST clearly marked. Only the public anon key is read; the
private service key never ships in `app/`.

## Android release

`flutter build apk --release` signs with the key described in `android/key.properties`
(`../docs/OWNER_SETUP.md` §8.2). Without that file the APK is unsigned and cannot be
installed; to try a release build on a device, create the file first. The `release`
workflow derives the Android version code from the tag. It publishes a GitHub Release
for a `v*` tag (`../docs/OWNER_SETUP.md` §9.1); a manual run is a dry run.

## Windows release

After `flutter build windows --release`, `./windows/installer/build-installer.ps1` (Inno Setup 6)
writes the unsigned installer and its SHA-256 to `build/installer/`. See
`../docs/OWNER_SETUP.md` §9.

## Integration test

With the local stack running (`supabase start`), pass the values of `supabase status -o env`:

```
flutter test --tags integration --dart-define=LOCAL_SUPABASE_URL=<API_URL> --dart-define=LOCAL_SUPABASE_ANON_KEY=<ANON_KEY> --dart-define=LOCAL_SUPABASE_SERVICE_KEY=<SERVICE_ROLE_KEY>
```

Without them, or with a host other than this machine, they are skipped. The `supabase` CI job runs them on Linux. Before each release also run the [manual two-device script](../docs/MANUAL_SYNC_TEST.md).

## Performance benchmark

Times the data layer and calendar against a generated three-year history (1,500 entries, 4,000 thumbnails).
It reports numbers from a debug build on this machine, not device frame rates.

```
flutter test --run-skipped --tags benchmark
```

## What works now (local demo)

- Month calendar without fixed year limits, real Today behavior, and photo/milestone/capsule markers.
- Day detail with a cover from available photos, shared notes, photos, two perspectives, and time capsules.
- Editors for notes, photos, milestones, and capsules that preserve existing entry metadata and per-kind state.
- Trash with restore, permanent-deletion confirmation, and automatic expiry after 30 days.
- Memories search, live On this day results, and Dates with one-off/monthly/yearly countdowns.
- EN/RO interface (ARB in `lib/l10n`), light/dark themes, and discreet text/photo previews.
- ZIP export with `data.json`, a readable journal, and local photos on native platforms and in the browser.
- Responsive shell with navigation rail on desktop and bottom navigation on mobile.

## Architecture

- `lib/data/models.dart` — entries, perspectives, and app state with JSON serialization.
- `lib/data/app_state.dart` — Riverpod notifier, SharedPreferences persistence, and trash retention.
- `lib/core/date_logic.dart` — tested recurrence, On this day, and capsule reveal rules.
- `lib/core/export_content.dart` — shared ZIP content for native and web exports.
- `lib/core/router.dart` — go_router routes behind a responsive shell.
- `lib/core/theme.dart` — design tokens from `../APP_DESIGN.md`.
- `lib/l10n` — ARB sources and generated localizations.
- `lib/ui` — screens and reusable widgets.

## Not wired yet

- Drift/SQLite; the local demo uses JSON persistence behind `AppDataNotifier`.
- Uploading originals (only derivatives are uploaded), push notifications, and E2EE.
- Real partner privacy enforcement: current visibility filtering is local demo behavior, not a server security boundary.

See `../docs/BACKLOG.md` for remaining V1 work and `../docs/OWNER_SETUP.md` for owner-only configuration.
