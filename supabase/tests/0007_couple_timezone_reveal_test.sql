-- Couple-local capsule reveal tests for 0006_couple_timezone_reveal.sql.
-- Run with: supabase test db

create extension if not exists pgtap;

begin;

select plan(37);

-- Users A (author), B (partner), C (outsider) and D (second couple creator).
insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
values
  ('11111111-1111-4111-8111-111111111111', 'a@example.test', 'authenticated', 'authenticated', '{"display_name":"A"}', '{}', now(), now()),
  ('22222222-2222-4222-8222-222222222222', 'b@example.test', 'authenticated', 'authenticated', '{"display_name":"B"}', '{}', now(), now()),
  ('33333333-3333-4333-8333-333333333333', 'c@example.test', 'authenticated', 'authenticated', '{"display_name":"C"}', '{}', now(), now()),
  ('44444444-4444-4444-8444-444444444444', 'd@example.test', 'authenticated', 'authenticated', '{"display_name":"D"}', '{}', now(), now());

insert into public.couples (id, name, timezone)
values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'Bucharest couple', 'Europe/Bucharest'),
  ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb', 'New York couple', 'America/New_York');

insert into public.memberships (couple_id, user_id, status)
values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'active'),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '22222222-2222-4222-8222-222222222222', 'active');

insert into public.day_pages (id, couple_id, local_date)
values (
  'dddddddd-dddd-4ddd-8ddd-dddddddddddd',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
  public.couple_today('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa')
);

-- Capsule today (visible to B), capsule tomorrow (hidden from B) and a sealed
-- perspective with a reveal_date today (metadata visible, body still hidden).
insert into public.memory_entries (
  id, day_id, couple_id, author_id, kind, visibility, sealed_state, reveal_date
)
values
  ('c1111111-1111-4111-8111-111111111111', 'dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'capsule', 'secret_capsule', null, public.couple_today('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa')),
  ('c2222222-2222-4222-8222-222222222222', 'dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'capsule', 'secret_capsule', null, public.couple_today('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa') + 1),
  ('c3333333-3333-4333-8333-333333333333', 'dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'perspective', 'sealed', 'draft', public.couple_today('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'));

insert into public.entry_bodies (entry_id, body)
values
  ('c1111111-1111-4111-8111-111111111111', 'Capsule revealed today'),
  ('c2222222-2222-4222-8222-222222222222', 'Capsule revealed tomorrow'),
  ('c3333333-3333-4333-8333-333333333333', 'Sealed perspective');

-- ---------------------------------------------------------------- couple_today boundaries

select is(
  public.couple_today('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', timestamptz '2026-02-13 22:30:00+00'),
  date '2026-02-14',
  'Bucharest winter 00:30 local is 14 Feb'
);
select is(
  public.couple_today('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', timestamptz '2026-02-13 21:30:00+00'),
  date '2026-02-13',
  'Bucharest winter 23:30 local is still 13 Feb'
);
select is(
  public.couple_today('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', timestamptz '2026-07-13 21:30:00+00'),
  date '2026-07-14',
  'Bucharest summer DST 00:30 local is 14 Jul'
);
select is(
  public.couple_today('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', timestamptz '2026-07-13 20:30:00+00'),
  date '2026-07-13',
  'Bucharest summer DST 23:30 local is still 13 Jul'
);
select is(
  public.couple_today('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb', timestamptz '2026-02-14 05:30:00+00'),
  date '2026-02-14',
  'New York winter 00:30 local is 14 Feb'
);
select is(
  public.couple_today('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb', timestamptz '2026-02-14 04:30:00+00'),
  date '2026-02-13',
  'New York winter 23:30 local is still 13 Feb'
);
select is(
  public.couple_today('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb', timestamptz '2026-07-14 04:30:00+00'),
  date '2026-07-14',
  'New York summer DST 00:30 local is 14 Jul'
);
select is(
  public.couple_today('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb', timestamptz '2026-07-14 03:30:00+00'),
  date '2026-07-13',
  'New York summer DST 23:30 local is still 13 Jul'
);
select is(
  public.couple_today('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
  (now() at time zone 'Europe/Bucharest')::date,
  'couple_today defaults p_at to now()'
);

-- ---------------------------------------------------------------- timezone validation

select throws_ok(
  $$insert into public.couples (name, timezone)
    values ('Bad timezone couple', 'Mars/Olympus')$$,
  '23514',
  'invalid_timezone',
  'unknown timezone is rejected on insert'
);
select throws_ok(
  $$update public.couples
    set timezone = 'Not/AZone'
    where id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'$$,
  '23514',
  'invalid_timezone',
  'unknown timezone is rejected on update'
);

-- ---------------------------------------------------------------- create_couple timezone

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '33333333-3333-4333-8333-333333333333', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select throws_ok(
  $$select public.create_couple('Bad tz', 'Mars/Olympus')$$,
  '23514',
  'invalid_timezone',
  'create_couple rejects an invalid timezone'
);
select lives_ok(
  $$select public.create_couple('Default tz')$$,
  'create_couple with one argument still works'
);

reset role;
select is(
  (select timezone from public.couples where name = 'Default tz'),
  'Europe/Bucharest',
  'create_couple defaults timezone to Europe/Bucharest'
);

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '44444444-4444-4444-8444-444444444444', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select lives_ok(
  $$select public.create_couple('Explicit NY', 'America/New_York')$$,
  'create_couple accepts an explicit timezone'
);

reset role;
select is(
  (select timezone from public.couples where name = 'Explicit NY'),
  'America/New_York',
  'create_couple stores the explicit timezone'
);

-- ---------------------------------------------------------------- partner visibility

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from public.memory_entries
   where id = 'c1111111-1111-4111-8111-111111111111'),
  1,
  'partner sees the capsule row revealed on the couple local date'
);
select is(
  (select count(*)::int from public.entry_bodies
   where entry_id = 'c1111111-1111-4111-8111-111111111111'),
  1,
  'partner reads the capsule body revealed on the couple local date'
);
select is(
  (select count(*)::int from public.memory_entries
   where id = 'c2222222-2222-4222-8222-222222222222'),
  0,
  'partner does not see a capsule revealed on a future local date'
);
select is(
  (select count(*)::int from public.entry_bodies
   where entry_id = 'c2222222-2222-4222-8222-222222222222'),
  0,
  'partner does not read a capsule body revealed on a future local date'
);
select is(
  (select count(*)::int from public.memory_entries
   where id = 'c3333333-3333-4333-8333-333333333333'),
  1,
  'partner still sees sealed perspective metadata'
);
select is(
  (select count(*)::int from public.entry_bodies
   where entry_id = 'c3333333-3333-4333-8333-333333333333'),
  0,
  'reveal_date does not expose a sealed perspective body'
);

-- ---------------------------------------------------------------- author and outsider

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from public.memory_entries
   where id = 'c2222222-2222-4222-8222-222222222222'),
  1,
  'author still sees their own future capsule row'
);
select is(
  (select count(*)::int from public.entry_bodies
   where entry_id = 'c2222222-2222-4222-8222-222222222222'),
  1,
  'author still reads their own future capsule body'
);

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '33333333-3333-4333-8333-333333333333', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from public.memory_entries
   where couple_id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
  0,
  'outsider sees no couple capsule rows'
);
select is(
  (select count(*)::int from public.entry_bodies
   where entry_id in (
     'c1111111-1111-4111-8111-111111111111',
     'c2222222-2222-4222-8222-222222222222',
     'c3333333-3333-4333-8333-333333333333'
   )),
  0,
  'outsider reads no couple capsule bodies'
);

-- ---------------------------------------------------------------- couple date beats session current_date

-- Session time zone Pago Pago (UTC-11) is behind the couple's Kiritimati
-- (UTC+14) local date, so reveal_date > current_date but <= couple_today.
reset role;
set local time zone 'Pacific/Pago_Pago';
update public.couples
set timezone = 'Pacific/Kiritimati'
where id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';

select ok(
  public.couple_today('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa') > current_date,
  'couple local date is ahead of session current_date'
);

insert into public.memory_entries (
  id, day_id, couple_id, author_id, kind, visibility, sealed_state, reveal_date
)
values (
  'c4444444-4444-4444-8444-444444444444',
  'dddddddd-dddd-4ddd-8ddd-dddddddddddd',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
  '11111111-1111-4111-8111-111111111111',
  'capsule', 'secret_capsule', null,
  public.couple_today('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa')
);
insert into public.entry_bodies (entry_id, body)
values ('c4444444-4444-4444-8444-444444444444', 'Capsule revealed by couple date');

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from public.memory_entries
   where id = 'c4444444-4444-4444-8444-444444444444'),
  1,
  'capsule row opens on the couple local date, not UTC current_date'
);
select is(
  (select count(*)::int from public.entry_bodies
   where entry_id = 'c4444444-4444-4444-8444-444444444444'),
  1,
  'capsule body opens on the couple local date, not UTC current_date'
);

-- Session time zone Kiritimati (UTC+14) is ahead of the couple's Pago Pago
-- (UTC-11) local date, so reveal_date <= current_date but > couple_today.
reset role;
set local time zone 'Pacific/Kiritimati';
update public.couples
set timezone = 'Pacific/Pago_Pago'
where id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';

select ok(
  public.couple_today('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa') < current_date,
  'couple local date is behind session current_date'
);

insert into public.memory_entries (
  id, day_id, couple_id, author_id, kind, visibility, sealed_state, reveal_date
)
values (
  'c5555555-5555-4555-8555-555555555555',
  'dddddddd-dddd-4ddd-8ddd-dddddddddddd',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
  '11111111-1111-4111-8111-111111111111',
  'capsule', 'secret_capsule', null,
  public.couple_today('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa') + 1
);
insert into public.entry_bodies (entry_id, body)
values ('c5555555-5555-4555-8555-555555555555', 'Future capsule relative to couple date');

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from public.memory_entries
   where id = 'c5555555-5555-4555-8555-555555555555'),
  0,
  'capsule row stays hidden before the couple local date despite UTC current_date'
);
select is(
  (select count(*)::int from public.entry_bodies
   where entry_id = 'c5555555-5555-4555-8555-555555555555'),
  0,
  'capsule body stays hidden before the couple local date despite UTC current_date'
);

-- ---------------------------------------------------------------- anon reads return no rows

reset role;
set local time zone 'UTC';
select set_config('request.jwt.claims', json_build_object('role', 'anon')::text, true);
set local role anon;

select is(
  (select count(*)::int from public.memory_entries),
  0,
  'anon reads no memory entries without permission error'
);
select is(
  (select count(*)::int from public.entry_bodies),
  0,
  'anon reads no entry bodies without permission error'
);
select is(
  (select count(*)::int from public.media_attachments),
  0,
  'anon reads no media attachments without permission error'
);
select is(
  (select count(*)::int from public.comments),
  0,
  'anon reads no comments without permission error'
);
select is(
  (select count(*)::int from public.reactions),
  0,
  'anon reads no reactions without permission error'
);

select * from finish();
rollback;
