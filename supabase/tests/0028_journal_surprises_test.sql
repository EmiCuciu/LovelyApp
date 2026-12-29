-- Private journal and secret surprises (issue #56): the partner reaches neither
-- the entry, its text nor its photo through the API until it is shared or due.
-- Run with: supabase test db

create extension if not exists pgtap;

begin;

select plan(10);

insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
values
  ('11111111-1111-4111-8111-111111111111', 'a@example.test', 'authenticated', 'authenticated', '{"display_name":"A"}', '{}', now(), now()),
  ('22222222-2222-4222-8222-222222222222', 'b@example.test', 'authenticated', 'authenticated', '{"display_name":"B"}', '{}', now(), now());

insert into public.couples (id, name, timezone)
values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'Couple', 'Europe/Bucharest');

insert into public.memberships (couple_id, user_id, status)
values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'active'),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '22222222-2222-4222-8222-222222222222', 'active');

create function pg_temp.act_as(p_user text) returns void language sql as $f$
  select set_config(
    'request.jwt.claims',
    json_build_object('sub', p_user, 'role', 'authenticated')::text,
    true
  );
$f$;

create function pg_temp.push(p_id uuid, p_visibility public.entry_visibility, p_kind public.entry_kind, p_reveal date)
returns void language sql as $f$
  select public.push_entry(
    p_id, 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', date '2026-01-01', p_kind,
    p_visibility, p_reveal, now(), null, 'Secret words', '', 'none', false
  );
$f$;

create function pg_temp.visible(p_id uuid) returns int language sql as $f$
  select (select count(*)::int from public.memory_entries where id = p_id)
    + (select count(*)::int from public.entry_bodies where entry_id = p_id)
    + (select count(*)::int from public.media_attachments where entry_id = p_id)
    + (select count(*)::int from storage.objects where name like '%/' || p_id::text || '/%');
$f$;

create function pg_temp.photo(p_entry uuid) returns void language sql as $f$
  insert into storage.objects (bucket_id, name, owner_id)
  values ('memories', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/' || auth.uid()::text || '/' || p_entry::text || '/display.jpg', auth.uid()::text);
  insert into public.media_attachments (id, couple_id, entry_id, owner_id, storage_path)
  values (p_entry, 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', p_entry, auth.uid(),
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/' || auth.uid()::text || '/' || p_entry::text || '/display.jpg');
$f$;

select pg_temp.act_as('11111111-1111-4111-8111-111111111111');
set local role authenticated;

select pg_temp.push('e1111111-1111-4111-8111-111111111111', 'private', 'memory', null);
select pg_temp.photo('e1111111-1111-4111-8111-111111111111');
select pg_temp.push('e2222222-2222-4222-8222-222222222222', 'secret_capsule', 'capsule',
  public.couple_today('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa') + 1);
select pg_temp.photo('e2222222-2222-4222-8222-222222222222');

select is(pg_temp.visible('e1111111-1111-4111-8111-111111111111'), 4, 'the author reads the journal entry and photo');
select is(pg_temp.visible('e2222222-2222-4222-8222-222222222222'), 4, 'the author reads the surprise and photo');

select pg_temp.act_as('22222222-2222-4222-8222-222222222222');

select is(pg_temp.visible('e1111111-1111-4111-8111-111111111111'), 0, 'the partner sees nothing of a journal entry');
select is(pg_temp.visible('e2222222-2222-4222-8222-222222222222'), 0, 'the partner cannot tell that a surprise exists');
select throws_ok(
  $$ select public.push_comment(gen_random_uuid(), 'e2222222-2222-4222-8222-222222222222', 'Guess', now()) $$,
  '42501',
  'entry_not_found',
  'the partner cannot comment on a surprise'
);
select throws_ok(
  $$ select public.set_reaction('e1111111-1111-4111-8111-111111111111', true) $$,
  '42501',
  'entry_not_found',
  'the partner cannot react to a journal entry'
);

select pg_temp.act_as('11111111-1111-4111-8111-111111111111');
select pg_temp.push('e1111111-1111-4111-8111-111111111111', 'shared', 'memory', null);
select pg_temp.act_as('22222222-2222-4222-8222-222222222222');

select is(pg_temp.visible('e1111111-1111-4111-8111-111111111111'), 4, 'sharing opens the entry and photo to the partner');

select pg_temp.act_as('11111111-1111-4111-8111-111111111111');
select pg_temp.push('e1111111-1111-4111-8111-111111111111', 'private', 'memory', null);
select pg_temp.act_as('22222222-2222-4222-8222-222222222222');

select is(pg_temp.visible('e1111111-1111-4111-8111-111111111111'), 0, 'making it private closes it again');

select pg_temp.act_as('11111111-1111-4111-8111-111111111111');
select pg_temp.push('e2222222-2222-4222-8222-222222222222', 'secret_capsule', 'capsule',
  public.couple_today('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'));
select pg_temp.act_as('22222222-2222-4222-8222-222222222222');

select is(pg_temp.visible('e2222222-2222-4222-8222-222222222222'), 4, 'the surprise opens on its date');

select pg_temp.act_as('11111111-1111-4111-8111-111111111111');
select public.purge_entry('e2222222-2222-4222-8222-222222222222');
select pg_temp.act_as('22222222-2222-4222-8222-222222222222');

select is(
  (select count(*)::int from public.entry_bodies where entry_id = 'e2222222-2222-4222-8222-222222222222'),
  0,
  'a surprise deleted forever leaves no text'
);

select * from finish();
rollback;
