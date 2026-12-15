# Lovely — Flutter app

Local-first Flutter app for Android and Windows (plus a web target used for smoke tests).

## Run

```powershell
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter run -d windows   # needs Visual Studio "Desktop development with C++"
flutter run -d chrome    # visual smoke target
```

## What works now (local demo)

- Month calendar (Dec 2026 / Jan 2027) with photo, milestone and capsule markers; Today button.
- Day detail: cover, shared note, photos, two perspectives with reveal, time capsule, add sheet.
- Add note / photo / milestone / time capsule with Shared / Only me / Sealed visibility.
- Trash with restore, delete forever, empty.
- Memories with search, On this day card; Dates with countdowns.
- EN/RO interface (ARB in `lib/l10n`), light/dark themes, discreet mode.
- JSON export to documents folder on native platforms.
- Responsive shell: navigation rail on desktop, bottom nav on mobile.

## Architecture

- `lib/data/models.dart` — entries, perspectives, app state (JSON serializable).
- `lib/data/app_state.dart` — Riverpod notifier + SharedPreferences persistence.
- `lib/core/router.dart` — go_router routes behind a responsive shell.
- `lib/core/theme.dart` — design tokens from `../APP_DESIGN.md`.
- `lib/l10n` — ARB sources and generated localizations.
- `lib/ui` — screens and reusable widgets.

## Not wired yet

- Supabase auth, couple space, sync queue, RLS.
- Drift/SQLite (prototype uses a JSON repository behind `AppDataNotifier`).
- Push notifications, gallery upload, E2EE.

See `../docs/BACKLOG.md` for the remaining V1 work.
