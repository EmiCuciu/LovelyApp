# RLS tests for the Lovely schema

Run these against the **TEST** Supabase project (`TEST-LovelyApp`) only.

## 1. Apply the migration

Paste `supabase/migrations/0001_core.sql` into the dashboard SQL editor and run it.
Expected result: no errors, and the tables plus the `memories` bucket exist.

## 2. Create three accounts

Use **Authentication → Users → Add user** with email confirmation disabled for
this test project, or sign up in the app. You need:

| Role | Purpose |
|---|---|
| A | first partner |
| B | second partner |
| C | outsider who must see nothing |

Copy the three user UUIDs from the Users table.

## 3. Run the checks

Each block is self-contained. Replace the UUIDs, then run one block at a time.
`set local role authenticated` plus `request.jwt.claims` makes Postgres evaluate
the policies as that user, which is what the app would do through the API.

```sql
-- Helpers ------------------------------------------------------------------
-- Run once per block before the assertions.
begin;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '<USER_A_UUID>', 'role', 'authenticated')::text,
  true
);
set local role authenticated;
```

### A creates the couple space and an invite

```sql
select public.create_couple('Varvara & Emi');          -- returns a couple id
select public.create_invite('<COUPLE_ID>');            -- returns a plain code
```

Expect: two ids, no errors. Run `create_couple` twice as the same user: the
second call must fail with `already_in_couple`.

### B joins with the invite

Re-run the helper block with `<USER_B_UUID>`, then:

```sql
select public.accept_invite('<CODE>');   -- returns the same couple id
```

Then, still as B, call it again with the same code. Expect `invite_used`.

### Two member limit

Still as B, call `public.create_invite('<COUPLE_ID>')`. Expect `couple_full`.

### C sees nothing

Re-run the helper block with `<USER_C_UUID>`, then:

```sql
select count(*) from public.couples;            -- 0
select count(*) from public.day_pages;          -- 0
select count(*) from public.memory_entries;     -- 0
select count(*) from public.entry_bodies;       -- 0
select count(*) from public.milestones;         -- 0
select count(*) from public.media_attachments;  -- 0
```

Every count must be 0. Attempting `insert into public.memberships ...` must be
rejected: there is no insert policy, memberships are written by RPCs only.

### A writes the four visibility levels

As A, create one day page and four entries, then read them as B.

```sql
insert into public.day_pages (couple_id, local_date)
values ('<COUPLE_ID>', current_date)
returning id;
```

For each entry insert the row, then its body:

```sql
insert into public.memory_entries (day_id, couple_id, author_id, visibility, reveal_date)
values ('<DAY_ID>', '<COUPLE_ID>', auth.uid(), 'sealed', null)
returning id;

insert into public.entry_bodies (entry_id, body) values ('<ENTRY_ID>', 'secret text');
```

As B:

| Entry | `memory_entries` visible | `entry_bodies` visible |
|---|---|---|
| `shared` | yes | yes |
| `private` | no | no |
| `sealed` | yes | no |
| `secret_capsule` with `reveal_date` in the future | no | no |
| `secret_capsule` with `reveal_date` today or past | yes | yes |

To check the reveal path as A:

```sql
update public.memory_entries set revealed_at = now() where id = '<ENTRY_ID>';
```

After that, B must see the body of the sealed entry.

### Ownership cannot be rewritten

As B, try:

```sql
update public.memory_entries set author_id = auth.uid() where id = '<ENTRY_ID>';  -- 0 rows
update public.memory_entries set couple_id = '<OTHER_COUPLE>';                    -- 0 rows
```

Both must affect 0 rows.

### Storage

As B, upload to `memories/<COUPLE_ID>/test.jpg` through the app or the Storage
UI: allowed. Upload to `memories/<OTHER_UUID>/test.jpg`: rejected. As C, reading
`memories/<COUPLE_ID>/test.jpg`: rejected. Media objects live under
`memories/<COUPLE_ID>/<ENTRY_OR_DAY_ID>/<file>`; B may upload there for shared
entries and days, but not into A's private entry folder, and a `media_attachments`
row must point at a path in its own couple and entry/day folder. A thumbnail
stored under the same entry folder is readable by both partners.

Finish every block with `rollback;` so the test project stays clean.

## Local automated regression test (optional)

`supabase/tests/0001_core_test.sql` stubs the Supabase schemas and runs these
scenarios in one rolled-back transaction against a fresh disposable local
Postgres database. It does not connect to Supabase; do not run it on TEST or
production.

```sh
psql -v ON_ERROR_STOP=1 -f supabase/tests/0001_core_test.sql
```

## 4. Only then

When all checks pass, the same migration is applied to the production project.
Production starts empty: no schema is applied there until this file passes.
