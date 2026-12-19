# Lovely Prototype (local)

Open in browser:

- `D:\GithubRepositories\LovelyApp\prototype\index.html`

## What works (demo)

1. **Calendar** — click days, switch month (Dec 2026 / Jan 2027), Today button.
2. **Add memory** — save note + optional photo, choose visibility (Shared / Only me / Sealed), delete to trash, restore or empty trash.
3. **V1 moments** — Two perspectives reveal (day 12), Time capsule create/open/secret mode (day 24), On this day story modal.
4. **Memories** — search + list, click to open day.
5. **Dates** — milestones/countdowns, including saved local milestones.
6. **Us** — EN/RO language switch, Light/Dark theme, Export demo JSON, Reset local demo.
7. **Mobile** — bottom nav + responsive layout; photo tap opens lightbox.
8. **Privacy** — Discreet mode blurs photos and hides note text.

## Checks

- `node --check app.js`
- `node check-dom.js`

## Notes

- Visual/interaction prototype only (no real backend/auth/sync).
- Real app target: Flutter (Android + Windows) + Supabase, per `../APP_DESIGN.md`.
