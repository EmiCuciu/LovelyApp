create extension if not exists pgtap;

begin;

select plan(14);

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

create function pg_temp.push(p_body text) returns void language sql as $f$
  select public.push_entry(
    'a1111111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    '2026-12-01', 'memory', 'shared', null, now(), null, p_body, 'Title', 'none', true
  );
$f$;

select lives_ok($$ select pg_temp.push('first') $$, 'first push succeeds');
select lives_ok($$ select pg_temp.push('second') $$, 'retry succeeds');
select is((select count(*)::int from public.memory_entries), 1, 'one entry after retry');
select is((select count(*)::int from public.day_pages), 1, 'one day page after retry');
select is((select count(*)::int from public.milestones), 1, 'one milestone after retry');
select is((select body from public.entry_bodies), 'second', 'latest body wins');

select lives_ok(
  $$ select public.push_perspective('a2222222-2222-4222-8222-222222222222', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '2026-12-01', now(), 'mine', true, false) $$,
  'ready perspective is pushed'
);
select lives_ok(
  $$ select public.push_perspective('a2222222-2222-4222-8222-222222222222', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '2026-12-01', now(), 'mine', true, false) $$,
  'retrying a ready perspective is accepted'
);
select throws_ok(
  $$ select public.push_perspective('a2222222-2222-4222-8222-222222222222', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '2026-12-01', now(), 'changed', true, false) $$,
  '23514',
  'perspective_body_locked',
  'a locked perspective cannot be rewritten'
);

select lives_ok($$ select public.purge_entry('a1111111-1111-4111-8111-111111111111') $$, 'purge succeeds');
select lives_ok($$ select public.purge_entry('a1111111-1111-4111-8111-111111111111') $$, 'purge is repeatable');
select ok(
  (select deleted_at is not null from public.memory_entries where id = 'a1111111-1111-4111-8111-111111111111'),
  'purge leaves a tombstone'
);
select is(
  (select count(*)::int from public.entry_bodies where entry_id = 'a1111111-1111-4111-8111-111111111111'),
  0,
  'purge removes the body'
);

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '33333333-3333-4333-8333-333333333333', 'role', 'authenticated')::text,
  true
);

select throws_ok($$ select pg_temp.push('outsider') $$, '42501', null, 'an outsider is denied');

select * from finish();
rollback;
