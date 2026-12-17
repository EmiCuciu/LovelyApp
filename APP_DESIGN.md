# Lovely — App Design

> **Working title:** Lovely  
> **Tagline:** Our days, our story.  
> **Platforms:** Android and Windows PC  
> **Product type:** Private memory calendar for a couple

## 1. Product vision

Lovely gives two people one calm, beautiful place to record their life together. A calendar is the home screen, but each date opens a shared memory page containing photographs, notes, milestones, and small surprises.

The app should feel personal rather than social. There are no public profiles, followers, advertisements, engagement streaks, or pressure to post. Its main purpose is to help the couple create memories and enjoy rediscovering them.

### Design principles

1. **Private by default.** Nothing is public, and shared means shared with the other partner only.
2. **Fast to capture.** Adding a photograph or note should take less than 30 seconds.
3. **Safe to trust.** Offline work, clear save states, export, and recoverable deletion prevent lost memories.
4. **Warm, not sugary.** Use an elegant visual style without excessive pink, hearts, or childish decoration.
5. **Useful without daily effort.** The app remains valuable even when the couple only adds occasional memories.
6. **No guilt mechanics.** Notifications are gentle, optional, and never shame either partner for inactivity.

## 2. Product scope

### Core users

- Exactly two partners sharing one private couple space.
- Each partner has a personal account and can use multiple devices.
- Both partners can contribute to shared days while retaining ownership of their own writing.

### Non-goals

- A public social network or shared photo album for groups.
- A replacement for a full messaging application.
- A task manager or productivity calendar.
- AI analysis of photographs, messages, or relationship behavior.
- Advertising, public discovery, or engagement tracking.

## 3. Feature collection

The first five features form the heart of V1. The remaining ideas extend the same product without changing its purpose.

| # | Feature | Description | Target |
|---|---|---|---|
| 1 | Memory pages | Each date contains photographs, notes, an optional mood and location, and a cover photograph. | V1 |
| 2 | Two perspectives | Each partner can write a sealed account of the same day. Both accounts unlock when both are ready; the author can also reveal their own early. | V1 |
| 3 | Time capsules | A note or photograph can remain hidden until a chosen future date. | V1 |
| 4 | On this day | Memories from the same date in previous months or years appear in an optional daily recap. | V1 |
| 5 | Relationship highlights | Anniversaries, trips, date nights, recurring milestones, and countdowns receive special calendar treatment. | V1 |
| 6 | Date ideas jar | Save restaurants, films, trips, and activities, then choose one manually or at random. | V1.1 |
| 7 | Memory map | Explicitly location-tagged memories appear on a private map and can be grouped into trips. | V1.2 |
| 8 | Voice and video memories | Short recordings and clips can accompany photographs and written notes. | V1.2 |
| 9 | Comments and reactions | Partners can respond to memories with comments, hearts, and a small set of personal reactions. | V1.1 |
| 10 | Monthly story | Generate a monthly collage and an exportable PDF from selected memories. | V1.2 |
| 11 | Custom themes | Choose accent colors, calendar artwork, cover styles, and light or dark appearance. | V1.1 |
| 12 | Home-screen widgets | Android widgets can show a countdown, a recent memory, or an “on this day” photograph without exposing note text. | V1.1 |
| 13 | Private journal | A personal space holds entries that are never visible to the other partner unless explicitly shared later. | V1.1 |
| 14 | Secret surprises | One partner can prepare a future memory without revealing its existence until the surprise date. | V1.1 |
| 15 | Discreet mode | Hide photograph and note previews in notifications, widgets, and the app switcher; enable an app lock. | V1 for notification privacy, V1.1 for the full mode |

## 4. V1 release scope

V1 should be small enough to finish and polished enough to trust.

### Included

- Email-based sign-in and account recovery.
- Create or join a couple space with a single-use invitation.
- Month calendar with photograph thumbnails, milestone markers, and today navigation.
- Day pages with multiple photographs, notes, mood, cover selection, and optional manual location text.
- Personal and shared entries, including the two-perspectives flow.
- Time capsules with a future reveal date.
- Anniversaries, one-off milestones, recurring milestones, and countdowns.
- “On this day” memory rediscovery.
- Offline reading, creation, and editing with later synchronization.
- Android notifications and Windows in-app reminders.
- Light and dark themes using the default design system.
- Discreet notification text and hidden sensitive previews.
- Recoverable trash and complete data export.
- English and Romanian interface text.

### Deliberately excluded

- Voice and video recording.
- Map, monthly PDF generation, widgets, advanced themes, and the date ideas jar.
- Public sharing links.
- End-to-end encryption claims before a complete, tested encryption and recovery design exists.

## 5. Navigation and main screens

### Mobile navigation

Use four bottom navigation destinations:

1. **Calendar** — the default home screen.
2. **Memories** — a searchable feed and “on this day” collection.
3. **Dates** — milestones, countdowns, and later the date ideas jar.
4. **Us** — couple details, appearance, privacy, notifications, export, and account settings.

A floating **Add** button appears on Calendar and day pages. It opens a compact action sheet: **Photographs**, **Note**, **Milestone**, and **Time capsule**.

### Desktop navigation

Use a left navigation rail with the same four destinations. The main area supports a two-pane layout: calendar or memory list on the left, selected day or memory on the right. The editor can use a centered dialog for quick notes and a full page for longer entries.

### Screen inventory

| Screen | Purpose |
|---|---|
| Welcome | Explains the private two-person product and offers sign-in or account creation. |
| Couple setup | Creates a couple space or accepts an invitation; sets an optional anniversary and display names. |
| Calendar | Shows the current month, memory covers, milestones, and the next countdown. |
| Day page | Collects all shared and personal content for one date. |
| Memory editor | Adds photographs and text, sets visibility, saves drafts, and shows synchronization state. |
| Memories | Provides chronological browsing, search, filters, and “on this day.” |
| Dates | Displays upcoming and past milestones and countdowns. |
| Time capsule composer | Creates hidden content and selects its reveal date. |
| Us / Settings | Manages the couple space, appearance, privacy, storage, export, and sign-out. |
| Trash | Restores deleted content for 30 days or permanently deletes it with confirmation. |

## 6. Key user flows

### First launch

1. One partner creates an account and a couple space.
2. The app generates a single-use invitation valid for 24 hours.
3. The second partner creates an account and accepts the invitation.
4. Both partners confirm the connection before any content is shared.
5. The couple optionally sets names, an anniversary, and a cover photograph.

A couple space has exactly two active memberships. A third account cannot join without replacing a partner through a deliberate, confirmed recovery flow.

### Add a memory

1. Tap a calendar date or open an existing day.
2. Tap **Add**, then choose photographs or a note.
3. Select **Shared**, **Only me**, or **Sealed for both perspectives** where applicable.
4. Save immediately; the app stores the content locally before uploading.
5. Show a clear state: **Saved on this device**, **Syncing**, or **Synced**.

The default visibility for a normal day entry is **Shared**. The editor must always display the current visibility beside the save action.

### Two perspectives

1. One partner starts **Our perspectives** on a day.
2. Each partner writes privately and marks their entry **Ready**.
3. Neither partner can read the other’s sealed entry while writing.
4. When both are ready, both entries become visible.
5. An author may reveal their own entry early, but cannot reveal the other person’s entry.

### Time capsule

1. Add a note or photographs through **Time capsule**.
2. Choose a reveal date and whether the other partner can see that a capsule exists.
3. The content remains hidden from the recipient until the local calendar reaches that date.
4. Send a discreet notification such as “Something is waiting for you in Lovely.”
5. Keep the revealed capsule on its original memory date and link it to the reveal date.

### Delete and recover

- Deleting content moves it to a couple-visible trash when it was shared, or private trash when it was personal.
- Items remain recoverable for 30 days.
- Permanent deletion requires explicit confirmation.
- The other partner receives no alarming notification for routine edits or deletion.

## 7. Wireframes

### Mobile calendar

```text
┌────────────────────────────────┐
│ December 2026        Search  Us │
│ ‹                         Today ›│
│                                │
│ Mon  Tue  Wed  Thu  Fri  Sat  Sun│
│       1    2    3    4    5    6 │
│  7    8    9   10   11  [12]  13 │
│                         photo    │
│ 14   15   16   17   18  [19]  20 │
│                           photo  │
│ 21  [22]  23   24   25   26   27 │
│     photo                        │
│ 28   29   30   31                │
│                                │
│ Our anniversary · 18 days       │
│                                │
│                           + Add  │
│ Calendar Memories Dates      Us  │
└────────────────────────────────┘
```

### Mobile day page

```text
┌────────────────────────────────┐
│ ‹ Back          Saturday, 12 Dec │
│                                │
│          [ Cover photograph ]   │
│                                │
│ A slow day together        Calm │
│ Shared note by Alex              │
│                                │
│ Photographs                      │
│ [ photo ] [ photo ] [ photo ]    │
│                                │
│ Our perspectives                 │
│ Yours: Ready · Theirs: Sealed    │
│                                │
│ Comments and reactions           │
│                                │
│ + Add to this day                │
└────────────────────────────────┘
```

### Windows calendar and day preview

```text
┌───────────┬─────────────────────────────┬────────────────────────┐
│ Calendar  │ December 2026       Today  +│ Saturday, 12 December  │
│           │                             │                        │
│ Memories  │       Month calendar        │ [ Cover photograph ]   │
│           │  with memory covers and     │                        │
│ Dates     │  milestone markers          │ Shared note             │
│           │                             │ Photographs             │
│ Us        │                             │ Our perspectives        │
│           │                             │ Comments                │
└───────────┴─────────────────────────────┴────────────────────────┘
```

## 8. Visual design

### Personality

The interface should resemble a modern printed memory journal: warm paper tones, generous spacing, restrained decoration, and photographs as the main source of color. The couple’s content supplies the emotion; the interface stays quiet.

### Color tokens

| Token | Light theme | Use |
|---|---|---|
| Background | `#FFF9F5` | Main warm background |
| Surface | `#FFFFFF` | Cards, sheets, and editor surfaces |
| Primary | `#8A3450` | Actions, selected dates, and important icons |
| Primary soft | `#F4D8DD` | Selected backgrounds and subtle highlights |
| Accent | `#B47720` | Anniversaries and time capsules; not body text |
| Text primary | `#2D2528` | Headings and body text |
| Text secondary | `#685A60` | Metadata and supporting text |
| Success | `#32705B` | Synced and restored states |
| Error | `#A43232` | Errors and destructive actions |

Dark mode uses a deep plum-charcoal background rather than pure black. Accent colors become lighter to preserve contrast. No information may rely on color alone.

### Typography

- **Interface and body:** Manrope, with the operating system sans-serif as fallback.
- **Memory titles and special dates:** Lora, used sparingly.
- Support dynamic text sizing without clipping or hiding actions.
- Bundle font files so the interface does not depend on a font download at runtime.

### Shape, spacing, and imagery

- Use an 8-pixel spacing grid.
- Use 16-pixel card padding and 20–24-pixel screen margins where space allows.
- Use 16-pixel card corners and fully rounded small chips.
- Keep touch targets at least 48 by 48 density-independent pixels.
- Use simple line icons with text labels for unfamiliar actions.
- Avoid putting text over photographs unless a contrast scrim guarantees readability.

### Motion

- Use short fades and shared-element photograph transitions.
- Show a subtle reveal animation for time capsules and completed two-perspective entries.
- Respect reduced-motion settings and never delay an action for animation.

### Empty states

Empty states should invite rather than pressure:

- Empty day: “Nothing here yet. Add a photograph, a sentence, or leave this day quiet.”
- Empty calendar: “Your story starts wherever you want. You can add memories from past dates too.”
- No “on this day” memories: “No memories on this date yet. Today could be the first.”

## 9. Content and privacy model

### Visibility levels

| Level | Author | Partner | Typical use |
|---|---|---|---|
| Shared | Read/write own entry | Read; comment and react | Normal memories |
| Private | Read/write | No access | Personal journal and drafts |
| Sealed | Read/write own entry | Sees status only, not content | Two perspectives |
| Secret capsule | Read/write | Cannot see content or existence | Secret surprises |

Changing private content to shared requires an explicit action and a clear confirmation. Shared content can be made private only if doing so does not silently remove another person’s comments or attachments; create a private copy instead when necessary.

### Permissions

- Authors edit and delete their own entries.
- Either partner can edit shared day metadata, milestones, and the couple profile.
- Either partner can add photographs to a shared day, but each attachment remains owned by its uploader.
- Server rules enforce visibility and permissions; hiding content in the interface is not sufficient.
- Precise location is optional, manually enabled, and never inferred from photograph metadata without consent.

## 10. Technical direction

### Recommended stack

| Layer | Choice | Reason |
|---|---|---|
| Application | Flutter with current stable Dart | One codebase for Android and Windows with adaptive layouts |
| State management | Riverpod | Explicit, testable state and dependency injection |
| Navigation | go_router | Shared routes, deep links, and responsive navigation shells |
| Local storage | Drift on SQLite | Typed offline data, queries, migrations, and synchronization state |
| Backend | Supabase Free | Authentication, PostgreSQL, file storage, and realtime updates |
| Web hosting | Cloudflare Pages Free | Optional static Flutter Web build, not the backend |
| Android notifications | Local notifications first; Firebase Cloud Messaging later | Scheduled local reminders in V1 and remote prompts after Android-only FCM integration |
| Server jobs | Supabase scheduled functions where needed | Invitation cleanup and non-sensitive notification dispatch |

Keep backend access behind repository interfaces. The interface should depend on application models, not Supabase response objects, so synchronization and security behavior can be tested independently.

### Architecture

```text
Flutter widgets
      │
Application controllers / Riverpod
      │
Feature repositories
      │
      ├── Local Drift database and encrypted cache
      │         │
      │         └── Offline mutation queue
      │
      └── Supabase gateway
                ├── Auth
                ├── PostgreSQL
                ├── Storage
                └── Realtime
```

Use feature-first modules: `auth`, `couple`, `calendar`, `memories`, `milestones`, `settings`, `sync`, and `shared`. Add later features as separate modules instead of expanding the calendar module indefinitely.

## 11. Offline behavior and synchronization

The local database is the application’s immediate source of truth. Every user edit saves locally before any network request begins.

### Synchronization rules

1. Assign every entity a UUID on the device.
2. Store `created_at`, `updated_at`, a revision number, and a deletion tombstone.
3. Queue mutations while offline and retry with exponential backoff.
4. Upload media in resumable chunks and identify files with a content hash to avoid duplicates.
5. Download display thumbnails first and original files on demand.
6. Synchronize immediately when connectivity returns and the platform permits it.
7. Never label an item **Synced** until the server acknowledges the complete mutation and required media.

### Conflict handling

- Separate entries from the two partners merge naturally.
- Concurrent edits to shared metadata use revision checks.
- If two partners edit the same text field concurrently, preserve both versions and ask which to keep; do not silently discard either version.
- Deletions use tombstones so an offline device cannot accidentally restore deleted content during normal synchronization.
- Keep a small revision history for shared notes and milestones.

### Date handling

- Store a memory day as a calendar date, not only as a UTC timestamp.
- Store the couple’s timezone separately for notifications and “on this day.”
- Retain original media capture timestamps when available.
- Changing device timezone must not move a memory to another date.

## 12. Core data model

| Entity | Important fields |
|---|---|
| `UserProfile` | `id`, `display_name`, `avatar_media_id`, `locale`, `created_at` |
| `Couple` | `id`, `name`, `anniversary_date`, `timezone`, `theme_id`, `created_at` |
| `Membership` | `couple_id`, `user_id`, `status`, `joined_at` |
| `DayPage` | `id`, `couple_id`, `local_date`, `cover_media_id`, `mood`, `location_label` |
| `MemoryEntry` | `id`, `day_id`, `author_id`, `body`, `visibility`, `sealed_state`, `reveal_date`, `revision`, timestamps, `deleted_at` |
| `MediaAttachment` | `id`, `entry_id` or `day_id`, `owner_id`, `storage_path`, `media_type`, `taken_at`, dimensions, `checksum`, `deleted_at` |
| `Milestone` | `id`, `couple_id`, `title`, `local_date`, `recurrence`, `icon`, `color`, timestamps |
| `Comment` | `id`, `entry_id`, `author_id`, `body`, timestamps, `deleted_at` |
| `Reaction` | `id`, `entry_id`, `author_id`, `reaction_type`, timestamps |
| `DateIdea` | `id`, `couple_id`, `title`, `details`, `status`, `planned_date`, timestamps |
| `SyncOperation` | `id`, `entity_type`, `entity_id`, `operation`, `payload`, `attempt_count`, timestamps |

Enforce one `DayPage` per couple and local date. Multiple entries and attachments can belong to that page. Location coordinates can be added later without changing the day-page model.

## 13. Security and privacy requirements

### V1 requirements

- Use TLS for all network traffic and provider-managed encryption at rest.
- Apply row-level security to every couple-scoped table and storage object.
- Test private and sealed content with two separate accounts, including direct API attempts.
- Use short-lived signed media URLs; never create public storage buckets.
- Protect local encryption keys with Android Keystore and Windows DPAPI, and encrypt sensitive local caches before release.
- Hide sensitive notification and app-switcher previews when discreet mode is enabled.
- Support optional biometric or Windows Hello locking where reliable platform support exists, with a secure fallback.
- Do not include memory content, precise locations, or invitation secrets in analytics or logs.
- Disable third-party analytics by default. Crash reporting must be opt-in and scrubbed.
- Provide full export and account deletion without requiring support intervention.

### End-to-end encryption

V1 is not described as end-to-end encrypted. End-to-end encryption is a later security milestone, not a feature to improvise with custom cryptography. It must use a vetted library and include device enrollment, partner verification, secure key storage, account recovery, and a clear warning that unrecoverable keys can make memories unreadable.

## 14. Media, storage, and export

- Keep original photographs unless the user explicitly chooses storage-saving compression.
- Generate small calendar thumbnails and larger display derivatives.
- Strip unnecessary EXIF metadata from generated derivatives.
- Offer Wi-Fi-only uploads and a storage overview.
- Avoid loading full-resolution photographs into calendar cells.
- Cache responsibly and remove cached media when its owner signs out.

### Export format

A complete export is a ZIP archive containing:

- Original media files in a readable folder structure.
- A human-readable HTML or Markdown journal.
- A `data.json` file containing entries, dates, milestones, comments, and relationships.
- An export manifest with application version and creation time.

Monthly PDF stories are a separate presentation feature and do not replace the complete export.

## 15. Notifications and widgets

### Notification types

- An upcoming anniversary or milestone.
- A time capsule is ready.
- Both perspectives are ready to read.
- An optional “on this day” memory.
- A synchronization problem that needs user action.

### Rules

- Quiet hours and each notification category are configurable.
- Do not notify for every routine edit or photograph upload.
- Default text contains no photograph, note body, or precise event details.
- Never send guilt-based reminders or activity comparisons between partners.

Android widgets arrive after V1 and use the same discreet-content rules. Windows reminders appear in-app while Lovely is running; native toast support can be added after reliable testing.

## 16. Accessibility and localization

- Meet WCAG AA contrast targets for text and interactive states.
- Support screen readers with meaningful labels and ordered focus.
- Support keyboard navigation and visible focus indicators on Windows.
- Provide text alternatives for icon-only actions.
- Allow users to add descriptions to photographs.
- Respect reduced motion and system text scaling.
- Localize all interface strings with Flutter ARB files from the beginning.
- Ship English and Romanian, including plural rules and localized date formats.
- Keep user-written content unchanged during translation or localization.

## 17. Quality targets and acceptance criteria

### Quality targets

- A memory can be created in fewer than 30 seconds after opening the app.
- The saved-on-device state appears immediately after an edit.
- Normal online changes appear on the other device within a few seconds.
- Calendar scrolling remains smooth with years of thumbnail data.
- All core create, read, edit, and delete flows work offline.
- No synchronization conflict silently destroys user content.

### V1 acceptance checklist

- [ ] Two accounts can create and join the same couple space; a third cannot access it.
- [ ] Both Android and Windows show the same days, memories, and milestones after synchronization.
- [ ] A memory created entirely offline survives an app restart and uploads later.
- [ ] Photographs have thumbnails, retain their originals, and recover from interrupted uploads.
- [ ] Private and sealed entries cannot be retrieved by the other account through the client or direct API calls.
- [ ] Two-perspective entries reveal only under the defined conditions.
- [ ] Time capsules reveal on the correct local calendar date.
- [ ] “On this day” handles timezones and recurring anniversaries correctly.
- [ ] Concurrent edits preserve both conflicting versions.
- [ ] Deleted items can be restored during the 30-day retention period.
- [ ] Export produces readable content and all original media.
- [ ] English and Romanian layouts work with larger text and long strings.
- [ ] Keyboard navigation and screen-reader labels cover all core flows.
- [ ] Notifications and app-switcher previews respect discreet mode.

## 18. Delivery plan

### Phase 0 — Foundation

- Create the Flutter project, CI checks, environment configuration, and feature structure.
- Add the design tokens, typography, reusable components, localization, and responsive navigation.
- Define the local schema and backend security rules together.

### Phase 1 — Trustworthy core

- Implement authentication, invitations, and couple membership.
- Build the calendar, day pages, photograph picker, and note editor.
- Add local-first saving, media upload, synchronization, and export.
- Test offline behavior and permissions before adding decorative features.

### Phase 2 — The five favorite features

- Complete two perspectives and time capsules.
- Add milestones, countdowns, and “on this day.”
- Add discreet notifications and recoverable trash.
- Polish empty states, accessibility, and cross-platform behavior.

### Phase 3 — Personalization and play

- Add the date ideas jar, comments, reactions, private journal, secret surprises, themes, and Android widgets.

### Phase 4 — Richer memories

- Add the memory map, voice and video, and monthly stories.
- Reassess storage limits and performance with large media libraries.
- Consider end-to-end encryption only as a separately planned security project.

## 19. Final product decision

Build **V1 as a private, offline-first memory calendar with the original five favorite features**. Use Flutter for Android and Windows, Supabase Free for the private backend, Cloudflare Pages Free only for the optional web build, and a warm journal-inspired interface. Spend the first implementation effort on saving, synchronization, permissions, and export; those details make the app trustworthy, while the calendar and memory pages make it lovely to use.
