create extension if not exists pgtap;

begin;

select plan(18);

insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
values
  ('11111111-1111-4111-8111-111111111111', 'a@example.test', 'authenticated', 'authenticated', '{"display_name":"A"}', '{}', now(), now()),
  ('22222222-2222-4222-8222-222222222222', 'b@example.test', 'authenticated', 'authenticated', '{"display_name":"B"}', '{}', now(), now()),
  ('33333333-3333-4333-8333-333333333333', 'c@example.test', 'authenticated', 'authenticated', '{"display_name":"C"}', '{}', now(), now());

insert into public.couples (id, name, timezone)
values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'Test couple', 'UTC');

insert into public.memberships (couple_id, user_id, status)
values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'active'),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '22222222-2222-4222-8222-222222222222', 'active');

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

create function pg_temp.act_as_author() returns void language sql as $f$
  select set_config(
    'request.jwt.claims',
    json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
    true
  );
  select set_config('role', 'authenticated', true);
$f$;

create function pg_temp.push(p_id uuid, p_visibility public.entry_visibility, p_deleted timestamptz default null)
returns void language sql as $f$
  select public.push_entry(
    p_id, 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '2026-12-01', 'memory', p_visibility,
    null, now(), p_deleted, 'text', 'Title', 'none', true
  );
$f$;

select pg_temp.push('a1111111-1111-4111-8111-111111111111', 'shared');
select pg_temp.push('a2222222-2222-4222-8222-222222222222', 'private');

select ok(
  (select is_milestone from public.entry_bodies where entry_id = 'a2222222-2222-4222-8222-222222222222'),
  'a private milestone keeps its flag'
);

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);

select is(
  (select count(*)::int from public.memory_entries where id = 'a2222222-2222-4222-8222-222222222222'),
  0,
  'the partner cannot pull a private entry'
);
select is(
  (select count(*)::int from public.entry_bodies),
  1,
  'the partner pulls only the shared body'
);

reset role;
alter table public.couples disable trigger couples_touch;
update public.couples set updated_at = '2000-01-01' where id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
alter table public.couples enable trigger couples_touch;
set local role authenticated;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);

select pg_temp.push('a1111111-1111-4111-8111-111111111111', 'private');
select ok(
  (select updated_at > '2001-01-01' from public.couples where id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
  'hiding an entry signals the couple'
);
select pg_temp.push('a1111111-1111-4111-8111-111111111111', 'shared');

select lives_ok($$ select public.purge_entry('a1111111-1111-4111-8111-111111111111') $$, 'purge succeeds');
select lives_ok($$ select public.purge_entry('a1111111-1111-4111-8111-111111111111') $$, 'purge is repeatable');
select ok(
  (select purged_at is not null from public.memory_entries where id = 'a1111111-1111-4111-8111-111111111111'),
  'purge leaves a purge marker'
);
select throws_ok(
  $$ select pg_temp.push('a1111111-1111-4111-8111-111111111111', 'shared') $$,
  '23514', 'entry_purged', 'a stale push cannot restore a purged entry'
);
select throws_ok(
  $$ select pg_temp.push('a1111111-1111-4111-8111-111111111111', 'shared', now()) $$,
  '23514', 'entry_purged', 'a stale trashed push is refused too'
);
select throws_ok(
  $$ update public.memory_entries set deleted_at = null, purged_at = null where id = 'a1111111-1111-4111-8111-111111111111' $$,
  '23514', 'entry_purged', 'the purge marker cannot be cleared'
);
select is(
  (select count(*)::int from public.entry_bodies where entry_id = 'a1111111-1111-4111-8111-111111111111'),
  0,
  'no body comes back'
);

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);

select ok(
  (select purged_at is not null from public.memory_entries where id = 'a1111111-1111-4111-8111-111111111111'),
  'the partner sees the purge marker of a shared entry'
);

reset role;

select set_eq(
  $$ select tablename::text from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' $$,
  array['memory_entries', 'day_pages', 'milestones', 'couples', 'memberships'],
  'realtime publishes the couple tables'
);
select is(
  (select count(*)::int from pg_publication_tables where pubname = 'supabase_realtime' and tablename = 'entry_bodies'),
  0,
  'bodies are never published'
);

select pg_temp.act_as_author();
select pg_temp.push('a3333333-3333-4333-8333-333333333333', 'shared', now() - interval '1 day');
select public.purge_expired_entry('a3333333-3333-4333-8333-333333333333');
select public.purge_expired_milestone('a3333333-3333-4333-8333-333333333333');
select ok(
  (select purged_at is null from public.memory_entries where id = 'a3333333-3333-4333-8333-333333333333'),
  'recent trash survives an expiry purge'
);
select ok(
  (select purged_at is null from public.milestones where id = 'a3333333-3333-4333-8333-333333333333'),
  'its milestone survives too'
);
select pg_temp.push('a3333333-3333-4333-8333-333333333333', 'shared', now() - interval '31 days');
select public.purge_expired_milestone('a3333333-3333-4333-8333-333333333333');
select public.purge_expired_entry('a3333333-3333-4333-8333-333333333333');
select ok(
  (select purged_at is not null from public.memory_entries where id = 'a3333333-3333-4333-8333-333333333333'),
  'old trash is purged'
);
select ok(
  (select purged_at is not null from public.milestones where id = 'a3333333-3333-4333-8333-333333333333'),
  'and so is its milestone'
);

reset role;

select * from finish();

rollback;
