-- Review fixes for 0004_write_gates_cover_cleanup.sql: live-entry write
-- gates for couple-visible trash, storage read/upload rules for deleted
-- entries, server-side empty day-page cleanup and day-page cover integrity.
-- Run with: supabase test db

create extension if not exists pgtap;

begin;

select plan(26);

create function pg_temp.dml_count(q text) returns int language plpgsql as $f$
declare n int;
begin
  execute q;
  get diagnostics n = row_count;
  return n;
end $f$;
grant execute on function pg_temp.dml_count(text) to public;

-- Users A (author), B (partner) and C (couple 2 member).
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

insert into public.day_pages (id, couple_id, local_date, mood)
values
  ('cccccccc-cccc-4ccc-8ccc-cccccccccccc', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', current_date, null),
  ('dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', current_date - 1, null),
  ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee', 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb', current_date - 1, null),
  ('ffffffff-ffff-4fff-8fff-ffffffffffff', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', current_date - 2, 'happy'),
  ('a0a0a0a0-a0a0-4a0a-8a0a-a0a0a0a0a0a0', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', current_date + 1, null);

insert into public.memory_entries (id, day_id, couple_id, author_id, visibility, sealed_state)
values
  ('11111111-aaaa-4111-8111-111111111111', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'shared', null),
  ('22222222-aaaa-4222-8222-222222222222', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'private', null),
  ('33333333-aaaa-4333-8333-333333333333', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'sealed', 'draft'),
  ('44444444-aaaa-4444-8444-444444444444', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'shared', null),
  ('55555555-aaaa-4555-8555-555555555555', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'private', null),
  ('66666666-aaaa-4666-8666-666666666666', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'sealed', 'ready');

insert into public.entry_bodies (entry_id, body)
values
  ('11111111-aaaa-4111-8111-111111111111', 'shared live body'),
  ('22222222-aaaa-4222-8222-222222222222', 'private live body'),
  ('33333333-aaaa-4333-8333-333333333333', 'sealed live body'),
  ('44444444-aaaa-4444-8444-444444444444', 'shared trashed body'),
  ('55555555-aaaa-4555-8555-555555555555', 'private trashed body'),
  ('66666666-aaaa-4666-8666-666666666666', 'sealed trashed body');

insert into public.media_attachments (
  id, couple_id, day_id, entry_id, owner_id, storage_path
)
values
  ('aaaa1111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', '11111111-aaaa-4111-8111-111111111111', '11111111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/11111111-aaaa-4111-8111-111111111111/shared.jpg'),
  ('aaaa2222-2222-4222-8222-222222222222', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', '22222222-aaaa-4222-8222-222222222222', '11111111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/22222222-aaaa-4222-8222-222222222222/private.jpg'),
  ('aaaa3333-3333-4333-8333-333333333333', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', '33333333-aaaa-4333-8333-333333333333', '11111111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/33333333-aaaa-4333-8333-333333333333/sealed.jpg'),
  ('aaaa4444-4444-4444-8444-444444444444', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', '44444444-aaaa-4444-8444-444444444444', '11111111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/44444444-aaaa-4444-8444-444444444444/deleted-shared.jpg'),
  ('aaaa8888-8888-4888-8888-888888888888', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', '44444444-aaaa-4444-8444-444444444444', '22222222-2222-4222-8222-222222222222', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/44444444-aaaa-4444-8444-444444444444/b-media.jpg'),
  ('aaaa5555-5555-4555-8555-555555555555', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', '55555555-aaaa-4555-8555-555555555555', '11111111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/55555555-aaaa-4555-8555-555555555555/deleted-private.jpg'),
  ('aaaa6666-6666-4666-8666-666666666666', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', '66666666-aaaa-4666-8666-666666666666', '11111111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/66666666-aaaa-4666-8666-666666666666/deleted-sealed.jpg'),
  ('aaaa9999-9999-4999-8999-999999999999', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'a0a0a0a0-a0a0-4a0a-8a0a-a0a0a0a0a0a0', null, '11111111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/a0a0a0a0-a0a0-4a0a-8a0a-a0a0a0a0a0a0/soft.jpg'),
  ('aaaa7777-7777-4777-8777-777777777777', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'a0a0a0a0-a0a0-4a0a-8a0a-a0a0a0a0a0a0', null, '11111111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/a0a0a0a0-a0a0-4a0a-8a0a-a0a0a0a0a0a0/hard.jpg');

update public.memory_entries
set deleted_at = now()
where id in (
  '44444444-aaaa-4444-8444-444444444444',
  '55555555-aaaa-4555-8555-555555555555',
  '66666666-aaaa-4666-8666-666666666666'
);

update public.media_attachments
set deleted_at = now()
where id in (
  'aaaa4444-4444-4444-8444-444444444444',
  'aaaa5555-5555-4555-8555-555555555555',
  'aaaa6666-6666-4666-8666-666666666666'
);

insert into storage.objects (bucket_id, name, owner_id)
values
  ('memories', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/44444444-aaaa-4444-8444-444444444444/deleted-shared.jpg', '11111111-1111-4111-8111-111111111111'),
  ('memories', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/55555555-aaaa-4555-8555-555555555555/deleted-private.jpg', '11111111-1111-4111-8111-111111111111'),
  ('memories', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/66666666-aaaa-4666-8666-666666666666/deleted-sealed.jpg', '11111111-1111-4111-8111-111111111111');

-- ---------------------------------------------------------------- partner reads trash, writes blocked

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from storage.objects
   where name = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/44444444-aaaa-4444-8444-444444444444/deleted-shared.jpg'),
  1,
  'B reads a deleted shared storage object in couple-visible trash'
);
select is(
  (select count(*)::int from storage.objects
   where name = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/55555555-aaaa-4555-8555-555555555555/deleted-private.jpg'),
  0,
  'B does not read a deleted private storage object'
);
select is(
  (select count(*)::int from storage.objects
   where name = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/66666666-aaaa-4666-8666-666666666666/deleted-sealed.jpg'),
  0,
  'B does not read a deleted sealed storage object'
);
select throws_ok(
  $q$ insert into public.comments (entry_id, couple_id, author_id, body)
      values (
        '44444444-aaaa-4444-8444-444444444444',
        'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
        '22222222-2222-4222-8222-222222222222',
        'comment on trash'
      ) $q$,
  '42501',
  null::text,
  'B cannot comment on a deleted shared entry'
);
select throws_ok(
  $q$ insert into public.reactions (entry_id, couple_id, author_id, reaction_type)
      values (
        '44444444-aaaa-4444-8444-444444444444',
        'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
        '22222222-2222-4222-8222-222222222222',
        'heart'
      ) $q$,
  '42501',
  null::text,
  'B cannot react to a deleted shared entry'
);
select throws_ok(
  $q$ insert into public.media_attachments (couple_id, day_id, entry_id, owner_id, storage_path)
      values (
        'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
        'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
        '44444444-aaaa-4444-8444-444444444444',
        '22222222-2222-4222-8222-222222222222',
        'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/44444444-aaaa-4444-8444-444444444444/new.jpg'
      ) $q$,
  '42501',
  null::text,
  'B cannot attach new media to a deleted shared entry'
);
select is(
  pg_temp.dml_count($q$ update public.media_attachments
      set deleted_at = now()
      where id = 'aaaa8888-8888-4888-8888-888888888888' $q$),
  0,
  'B cannot update their media attached to a deleted shared entry'
);
select throws_ok(
  $q$ insert into storage.objects (bucket_id, name, owner_id)
      values (
        'memories',
        'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/44444444-aaaa-4444-8444-444444444444/new-object.jpg',
        '22222222-2222-4222-8222-222222222222'
      ) $q$,
  '42501',
  null::text,
  'B cannot upload into a deleted shared entry folder'
);
select lives_ok(
  $q$ insert into public.comments (entry_id, couple_id, author_id, body)
      values (
        '11111111-aaaa-4111-8111-111111111111',
        'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
        '22222222-2222-4222-8222-222222222222',
        'comment on live entry'
      ) $q$,
  'B can still comment on a live shared entry'
);
select lives_ok(
  $q$ insert into public.reactions (entry_id, couple_id, author_id, reaction_type)
      values (
        '11111111-aaaa-4111-8111-111111111111',
        'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
        '22222222-2222-4222-8222-222222222222',
        'heart'
      ) $q$,
  'B can still react to a live shared entry'
);

-- ---------------------------------------------------------------- empty day-page cleanup

select is(
  pg_temp.dml_count($q$ delete from public.day_pages
      where id = 'dddddddd-dddd-4ddd-8ddd-dddddddddddd'::uuid $q$),
  0,
  'B still cannot delete a day page through RLS'
);
select is(
  public.cleanup_empty_day_pages(),
  1,
  'cleanup removes one empty day page in B''s couple'
);
select is(
  (select count(*)::int from public.day_pages
   where id = 'dddddddd-dddd-4ddd-8ddd-dddddddddddd'),
  0,
  'the empty day page is gone after cleanup'
);
reset role;

select is(
  (select count(*)::int from public.day_pages
   where id = 'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee'),
  1,
  'cleanup does not touch another couple''s empty day page'
);

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from public.day_pages
   where id = 'ffffffff-ffff-4fff-8fff-ffffffffffff'),
  1,
  'cleanup keeps a day page with metadata'
);
select is(
  (select count(*)::int from public.day_pages
   where id = 'a0a0a0a0-a0a0-4a0a-8a0a-a0a0a0a0a0a0'),
  1,
  'cleanup keeps a day page that still has media'
);

reset role;

insert into public.day_pages (id, couple_id, local_date)
values ('90909090-9090-4909-8909-909090909090', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', current_date - 3);

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '33333333-3333-4333-8333-333333333333', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  public.cleanup_empty_day_pages(),
  1,
  'C cleans only the empty day page in their own couple'
);

reset role;

select is(
  (select count(*)::int from public.day_pages
   where id = '90909090-9090-4909-8909-909090909090'),
  1,
  'C cannot clean an empty day page outside their own couple'
);
select is(
  (select count(*)::int from public.day_pages
   where id = 'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee'),
  0,
  'C cleans their own couple''s empty day page'
);

-- ---------------------------------------------------------------- day-page cover integrity

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  pg_temp.dml_count($q$ update public.day_pages
      set cover_media_id = 'aaaa9999-9999-4999-8999-999999999999'
      where id = 'a0a0a0a0-a0a0-4a0a-8a0a-a0a0a0a0a0a0' $q$),
  1,
  'A sets a same-day media item as the day cover'
);
select is(
  pg_temp.dml_count($q$ update public.media_attachments
      set deleted_at = now()
      where id = 'aaaa9999-9999-4999-8999-999999999999' $q$),
  1,
  'A soft-deletes the media used as the cover'
);
select is(
  (select cover_media_id from public.day_pages
   where id = 'a0a0a0a0-a0a0-4a0a-8a0a-a0a0a0a0a0a0'),
  null::uuid,
  'soft-deleting media clears the day-page cover'
);
select is(
  pg_temp.dml_count($q$ update public.day_pages
      set cover_media_id = 'aaaa7777-7777-4777-8777-777777777777'
      where id = 'a0a0a0a0-a0a0-4a0a-8a0a-a0a0a0a0a0a0' $q$),
  1,
  'A sets the second media item as the day cover'
);
select is(
  pg_temp.dml_count($q$ delete from public.media_attachments
      where id = 'aaaa7777-7777-4777-8777-777777777777' $q$),
  1,
  'A hard-deletes the media used as the cover'
);
select is(
  (select cover_media_id from public.day_pages
   where id = 'a0a0a0a0-a0a0-4a0a-8a0a-a0a0a0a0a0a0'),
  null::uuid,
  'hard-deleting media clears the day-page cover through the foreign key'
);

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select throws_ok(
  $q$ update public.day_pages
      set cover_media_id = 'aaaa2222-2222-4222-8222-222222222222'
      where id = 'a0a0a0a0-a0a0-4a0a-8a0a-a0a0a0a0a0a0' $q$,
  '23514',
  'cross_couple_mismatch',
  'B cannot use an unreadable other-day media item as the day cover'
);

select * from finish();
rollback;
