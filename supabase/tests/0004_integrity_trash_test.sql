-- Cross-couple integrity, day-page deletion protection, couple-visible shared
-- trash and immutable entry identity checks for the 0003 migration.
-- Run with: supabase test db

create extension if not exists pgtap;

begin;

select plan(23);

create function pg_temp.dml_count(q text) returns int language plpgsql as $f$
declare n int;
begin
  execute q;
  get diagnostics n = row_count;
  return n;
end $f$;
grant execute on function pg_temp.dml_count(text) to public;

-- A and B share couple 1; C owns couple 2.
insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
values
  ('11111111-1111-4111-8111-111111111111', 'a@example.test', 'authenticated', 'authenticated', '{"display_name":"A"}', '{}', now(), now()),
  ('22222222-2222-4222-8222-222222222222', 'b@example.test', 'authenticated', 'authenticated', '{"display_name":"B"}', '{}', now(), now()),
  ('33333333-3333-4333-8333-333333333333', 'c@example.test', 'authenticated', 'authenticated', '{"display_name":"C"}', '{}', now(), now());

insert into public.couples (id, name, timezone)
values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'Couple 1', 'UTC'),
  ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb', 'Couple 2', 'UTC');

insert into public.memberships (couple_id, user_id, status)
values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'active'),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '22222222-2222-4222-8222-222222222222', 'active'),
  ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb', '33333333-3333-4333-8333-333333333333', 'active');

select set_config('test.couple_1', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', true);
select set_config('test.couple_2', 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb', true);

-- Superuser fixture: one day per couple, entries, bodies, media, cover.
insert into public.day_pages (id, couple_id, local_date)
values
  ('cccccccc-cccc-4ccc-8ccc-cccccccccccc', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', current_date),
  ('dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb', current_date);

insert into public.memory_entries (id, day_id, couple_id, author_id, visibility, kind)
values
  ('11111111-aaaa-4111-8111-111111111111', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'private', 'memory'),
  ('22222222-aaaa-4222-8222-222222222222', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '22222222-2222-4222-8222-222222222222', 'private', 'memory'),
  ('33333333-aaaa-4333-8333-333333333333', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'shared', 'memory'),
  ('44444444-aaaa-4444-8444-444444444444', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'shared', 'memory'),
  ('55555555-bbbb-4555-8555-555555555555', 'dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb', '33333333-3333-4333-8333-333333333333', 'shared', 'memory');

insert into public.entry_bodies (entry_id, body)
values
  ('11111111-aaaa-4111-8111-111111111111', 'A private'),
  ('22222222-aaaa-4222-8222-222222222222', 'B private'),
  ('33333333-aaaa-4333-8333-333333333333', 'shared live'),
  ('44444444-aaaa-4444-8444-444444444444', 'shared trash'),
  ('55555555-bbbb-4555-8555-555555555555', 'couple 2 body');

insert into public.media_attachments (id, couple_id, day_id, entry_id, owner_id, storage_path)
values
  ('aaaa1111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', '11111111-aaaa-4111-8111-111111111111', '11111111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/11111111-aaaa-4111-8111-111111111111/a-private.jpg'),
  ('aaaa2222-2222-4222-8222-222222222222', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', '22222222-aaaa-4222-8222-222222222222', '22222222-2222-4222-8222-222222222222', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/22222222-aaaa-4222-8222-222222222222/b-private.jpg'),
  ('aaaa3333-3333-4333-8333-333333333333', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', '33333333-aaaa-4333-8333-333333333333', '11111111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/33333333-aaaa-4333-8333-333333333333/shared.jpg'),
  ('aaaa4444-4444-4444-8444-444444444444', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', '44444444-aaaa-4444-8444-444444444444', '11111111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/44444444-aaaa-4444-8444-444444444444/trash.jpg'),
  ('bbbb5555-5555-4555-8555-555555555555', 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb', 'dddddddd-dddd-4ddd-8ddd-dddddddddddd', '55555555-bbbb-4555-8555-555555555555', '33333333-3333-4333-8333-333333333333', 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb/55555555-bbbb-4555-8555-555555555555/other.jpg');

-- ---------------------------------------------------------------- 1. day-page delete cannot wipe partner entries

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  pg_temp.dml_count($q$ delete from public.day_pages
      where id = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc'::uuid $q$),
  0,
  'B cannot delete a day page through RLS'
);

reset role;
select throws_ok(
  $q$ delete from public.day_pages
      where id = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc'::uuid $q$,
  '23503',
  null::text,
  'a day-page delete is blocked by the FK restrict while entries exist'
);
select is(
  (select count(*)::int from public.memory_entries
   where day_id = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc'),
  4,
  'A and B entries remain on the day page'
);

-- ---------------------------------------------------------------- 2. cross-couple integrity

select throws_ok(
  $q$ insert into public.memory_entries (day_id, couple_id, author_id, visibility)
      values (
        'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
        'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
        '33333333-3333-4333-8333-333333333333',
        'shared'
      ) $q$,
  '23514',
  'cross_couple_mismatch',
  'an entry cannot point at a day page from another couple'
);
select throws_ok(
  $q$ insert into public.media_attachments (couple_id, day_id, owner_id, storage_path)
      values (
        'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
        'dddddddd-dddd-4ddd-8ddd-dddddddddddd',
        '11111111-1111-4111-8111-111111111111',
        'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/wrong-day.jpg'
      ) $q$,
  '23514',
  'cross_couple_mismatch',
  'media cannot point at a day page from another couple'
);
select throws_ok(
  $q$ insert into public.media_attachments (couple_id, day_id, entry_id, owner_id, storage_path)
      values (
        'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
        'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
        '55555555-bbbb-4555-8555-555555555555',
        '11111111-1111-4111-8111-111111111111',
        'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/wrong-entry.jpg'
      ) $q$,
  '23514',
  'cross_couple_mismatch',
  'media cannot point at an entry from another couple'
);
select throws_ok(
  $q$ insert into public.comments (entry_id, couple_id, author_id, body)
      values (
        '55555555-bbbb-4555-8555-555555555555',
        'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
        '11111111-1111-4111-8111-111111111111',
        'wrong couple'
      ) $q$,
  '23514',
  'cross_couple_mismatch',
  'a comment cannot point at an entry from another couple'
);
select throws_ok(
  $q$ insert into public.reactions (entry_id, couple_id, author_id, reaction_type)
      values (
        '55555555-bbbb-4555-8555-555555555555',
        'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
        '11111111-1111-4111-8111-111111111111',
        'heart'
      ) $q$,
  '23514',
  'cross_couple_mismatch',
  'a reaction cannot point at an entry from another couple'
);
select throws_ok(
  $q$ update public.day_pages
      set cover_media_id = 'bbbb5555-5555-4555-8555-555555555555'
      where id = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc' $q$,
  '23514',
  'cross_couple_mismatch',
  'a day-page cover cannot point at media from another couple'
);

-- ---------------------------------------------------------------- 3. couple-visible shared trash

update public.memory_entries
set deleted_at = now()
where id in (
  '11111111-aaaa-4111-8111-111111111111',
  '44444444-aaaa-4444-8444-444444444444'
);
update public.media_attachments
set deleted_at = now()
where entry_id in (
  '11111111-aaaa-4111-8111-111111111111',
  '44444444-aaaa-4444-8444-444444444444'
);

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from public.memory_entries
   where id = '44444444-aaaa-4444-8444-444444444444'),
  1,
  'B sees A''s deleted shared entry in couple-visible trash'
);
select is(
  (select count(*)::int from public.entry_bodies
   where entry_id = '44444444-aaaa-4444-8444-444444444444'),
  1,
  'B sees the body of a deleted shared entry'
);
select is(
  (select count(*)::int from public.media_attachments
   where id = 'aaaa4444-4444-4444-8444-444444444444'),
  1,
  'B sees media of a deleted shared entry'
);
select is(
  (select count(*)::int from public.memory_entries
   where id = '11111111-aaaa-4111-8111-111111111111'),
  0,
  'B does not see A''s deleted private entry'
);
select is(
  (select count(*)::int from public.entry_bodies
   where entry_id = '11111111-aaaa-4111-8111-111111111111'),
  0,
  'B does not see the body of A''s deleted private entry'
);
select is(
  (select count(*)::int from public.media_attachments
   where id = 'aaaa1111-1111-4111-8111-111111111111'),
  0,
  'B does not see media of A''s deleted private entry'
);
select is(
  (select count(*)::int from public.memory_entries
   where id = '22222222-aaaa-4222-8222-222222222222'),
  1,
  'B still sees their own deleted private entry'
);

-- ---------------------------------------------------------------- 4. immutable entry identity and server revision

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select throws_ok(
  $q$ update public.memory_entries
      set day_id = 'dddddddd-dddd-4ddd-8ddd-dddddddddddd'
      where id = '33333333-aaaa-4333-8333-333333333333' $q$,
  '23514',
  'memory_entry_identity_immutable',
  'an author cannot move an entry to another day'
);
select throws_ok(
  $q$ update public.memory_entries
      set kind = 'capsule'
      where id = '33333333-aaaa-4333-8333-333333333333' $q$,
  '23514',
  'memory_entry_identity_immutable',
  'an author cannot rewrite entry kind'
);
select throws_ok(
  $q$ update public.memory_entries
      set created_at = now() - interval '1 day'
      where id = '33333333-aaaa-4333-8333-333333333333' $q$,
  '23514',
  'memory_entry_identity_immutable',
  'an author cannot rewrite created_at'
);
select throws_ok(
  $q$ update public.memory_entries
      set couple_id = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'
      where id = '33333333-aaaa-4333-8333-333333333333' $q$,
  '23514',
  'memory_entry_identity_immutable',
  'an author cannot move an entry to another couple'
);
select throws_ok(
  $q$ update public.memory_entries
      set author_id = '22222222-2222-4222-8222-222222222222'
      where id = '33333333-aaaa-4333-8333-333333333333' $q$,
  '23514',
  'memory_entry_identity_immutable',
  'an author cannot rewrite author_id'
);
select is(
  pg_temp.dml_count($q$ update public.memory_entries
      set deleted_at = now()
      where id = '33333333-aaaa-4333-8333-333333333333' $q$),
  1,
  'a legitimate author update succeeds'
);
select is(
  (select revision from public.memory_entries
   where id = '33333333-aaaa-4333-8333-333333333333'),
  2,
  'revision is incremented server-side on update'
);

select * from finish();
rollback;
