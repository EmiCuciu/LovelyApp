create extension if not exists pgtap;

begin;

select plan(30);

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

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);

create function pg_temp.milestone(p_id uuid, p_day date, p_visibility public.entry_visibility, p_recurrence text)
returns void language sql as $f$
  select public.push_entry(
    p_id, 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', p_day, 'memory', p_visibility,
    case when p_visibility = 'secret_capsule' then current_date + 30 end,
    now(), null, 'secret body', 'secret title', p_recurrence, true
  );
$f$;

select lives_ok($$ select pg_temp.milestone('b0000000-0000-4000-8000-000000000001', '2026-12-02', 'private', 'none') $$, 'private milestone is pushed');
select lives_ok($$ select pg_temp.milestone('b0000000-0000-4000-8000-000000000002', '2026-12-03', 'sealed', 'none') $$, 'sealed milestone is pushed');
select lives_ok($$ select pg_temp.milestone('b0000000-0000-4000-8000-000000000003', '2026-12-04', 'secret_capsule', 'none') $$, 'unrevealed capsule milestone is pushed');
select lives_ok($$ select pg_temp.milestone('b0000000-0000-4000-8000-000000000004', '2026-12-05', 'shared', 'monthly') $$, 'monthly shared milestone is pushed');
select lives_ok($$ select pg_temp.milestone('b0000000-0000-4000-8000-000000000005', '2026-12-06', 'shared', 'none') $$, 'another shared milestone is pushed');
select lives_ok($$ select pg_temp.milestone('b0000000-0000-4000-8000-000000000004', '2026-12-05', 'private', 'monthly') $$, 'shared milestone turns private');

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);

select is(
  (select count(*)::int from public.entry_bodies where entry_id in (
    'b0000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000002',
    'b0000000-0000-4000-8000-000000000003', 'b0000000-0000-4000-8000-000000000004'
  )),
  0,
  'partner reads no hidden body or title'
);
select is(
  (select count(*)::int from public.milestones where id in (
    'b0000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000002',
    'b0000000-0000-4000-8000-000000000003'
  )),
  0,
  'hidden milestones have no milestone row'
);
select is(
  (select count(*)::int from public.milestones
   where id = 'b0000000-0000-4000-8000-000000000004'
     and (deleted_at is null or title <> '')),
  0,
  'a milestone turned private is a blank tombstone'
);
select throws_ok(
  $$ select pg_temp.milestone('b0000000-0000-4000-8000-000000000005', '2026-12-06', 'shared', 'none') $$,
  '42501', null, 'partner cannot overwrite a shared entry'
);
select throws_ok(
  $$ select pg_temp.milestone('b0000000-0000-4000-8000-000000000001', '2026-12-02', 'shared', 'none') $$,
  '42501', null, 'partner cannot overwrite a private entry'
);
select lives_ok($$ select public.purge_entry('b0000000-0000-4000-8000-000000000005') $$, 'partner purge is ignored');
select is(
  (select title from public.milestones where id = 'b0000000-0000-4000-8000-000000000005' and deleted_at is null),
  'secret title',
  'partner purge leaves the milestone'
);
select is(
  (select body from public.entry_bodies where entry_id = 'b0000000-0000-4000-8000-000000000005'),
  'secret body',
  'partner purge leaves the body'
);

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);

select lives_ok($$ select public.purge_entry('b0000000-0000-4000-8000-000000000005') $$, 'author purges a shared milestone');
select is(
  (select title from public.milestones where id = 'b0000000-0000-4000-8000-000000000005'),
  '',
  'purge blanks the milestone title'
);

select * from finish();
rollback;
