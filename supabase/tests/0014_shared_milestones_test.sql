create extension if not exists pgtap;

begin;

select plan(21);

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

create function pg_temp.act_as(p_user text) returns void language sql as $f$
  select set_config(
    'request.jwt.claims',
    json_build_object('sub', p_user, 'role', 'authenticated')::text,
    true
  );
$f$;

create function pg_temp.author_push(p_id uuid, p_visibility public.entry_visibility)
returns void language sql as $f$
  select public.push_entry(
    p_id, 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '2026-12-02', 'memory', p_visibility,
    null, now(), null, 'note', 'Author title', 'yearly', true
  );
$f$;

create function pg_temp.edit(p_id uuid, p_title text, p_deleted timestamptz default null)
returns void language sql as $f$
  select public.push_milestone(
    p_id, 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', p_title, '2026-12-03', 'monthly',
    now(), p_deleted
  );
$f$;

select pg_temp.act_as('11111111-1111-4111-8111-111111111111');
set local role authenticated;

select pg_temp.author_push('b0000000-0000-4000-8000-000000000001', 'shared');
select pg_temp.author_push('b0000000-0000-4000-8000-000000000002', 'shared');
select pg_temp.author_push('b0000000-0000-4000-8000-000000000002', 'private');

select pg_temp.act_as('22222222-2222-4222-8222-222222222222');

select lives_ok(
  $$ select pg_temp.edit('b0000000-0000-4000-8000-000000000001', 'Partner title') $$,
  'partner edits a shared milestone'
);
select lives_ok(
  $$ select pg_temp.edit('b0000000-0000-4000-8000-000000000001', 'Partner title') $$,
  'the edit is repeatable'
);
select is(
  (select title || ' ' || local_date || ' ' || recurrence from public.milestones
   where id = 'b0000000-0000-4000-8000-000000000001'),
  'Partner title 2026-12-03 monthly',
  'the edit is stored'
);
select lives_ok(
  $$ select pg_temp.edit('b0000000-0000-4000-8000-000000000002', 'Stale title') $$,
  'a stale edit of a milestone turned private is accepted'
);
select is(
  (select count(*)::int from public.milestones
   where id = 'b0000000-0000-4000-8000-000000000002'
     and (deleted_at is null or title <> '')),
  0,
  'a stale edit cannot republish a private milestone'
);

select pg_temp.act_as('11111111-1111-4111-8111-111111111111');
select is(
  (select title from public.milestones where id = 'b0000000-0000-4000-8000-000000000001'),
  'Partner title',
  'the author sees the partner edit'
);

select pg_temp.act_as('33333333-3333-4333-8333-333333333333');
select throws_ok(
  $$ select pg_temp.edit('b0000000-0000-4000-8000-000000000001', 'Outsider') $$,
  '42501', null, 'an outsider cannot edit'
);
select lives_ok(
  $$ select public.purge_milestone('b0000000-0000-4000-8000-000000000001') $$,
  'an outsider purge matches nothing'
);
select is((select count(*)::int from public.milestones), 0, 'an outsider reads no milestone');

select pg_temp.act_as('22222222-2222-4222-8222-222222222222');
select is(
  (select title from public.milestones
   where id = 'b0000000-0000-4000-8000-000000000001' and deleted_at is null),
  'Partner title',
  'the outsider purge changed nothing'
);
select lives_ok(
  $$ select pg_temp.edit('b0000000-0000-4000-8000-000000000001', 'Partner title', now()) $$,
  'partner trashes a shared milestone'
);
select is(
  (select title from public.milestones
   where id = 'b0000000-0000-4000-8000-000000000001' and deleted_at is not null),
  '',
  'a trashed milestone has a blank title'
);
select lives_ok(
  $$ select pg_temp.edit('b0000000-0000-4000-8000-000000000001', 'Restored') $$,
  'partner restores it'
);
select lives_ok(
  $$ select public.purge_milestone('b0000000-0000-4000-8000-000000000001') $$,
  'partner deletes it forever'
);

select pg_temp.act_as('11111111-1111-4111-8111-111111111111');
select public.purge_entry('b0000000-0000-4000-8000-000000000001');
select pg_temp.act_as('22222222-2222-4222-8222-222222222222');
select pg_temp.edit('b0000000-0000-4000-8000-000000000001', 'Revived');
select is(
  (select count(*)::int from public.milestones
   where id = 'b0000000-0000-4000-8000-000000000001'
     and (deleted_at is null or title <> '')),
  0,
  'a milestone its author purged stays purged'
);

select lives_ok(
  $$ update public.couples set anniversary_date = '2024-02-29'
     where id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa' $$,
  'partner sets the anniversary'
);

select pg_temp.act_as('11111111-1111-4111-8111-111111111111');
select pg_temp.author_push('b0000000-0000-4000-8000-000000000003', 'shared');
select pg_temp.act_as('22222222-2222-4222-8222-222222222222');
select public.purge_milestone('b0000000-0000-4000-8000-000000000003');
select pg_temp.edit('b0000000-0000-4000-8000-000000000003', 'Stale partner edit');
select is(
  (select count(*)::int from public.milestones
   where id = 'b0000000-0000-4000-8000-000000000003'
     and (purged_at is null or deleted_at is null or title <> '')),
  0,
  'a stale push_milestone does not undo a partner purge'
);
select pg_temp.act_as('11111111-1111-4111-8111-111111111111');
select lives_ok(
  $$ select pg_temp.author_push('b0000000-0000-4000-8000-000000000003', 'shared') $$,
  'the author can still push the entry'
);
select is(
  (select count(*)::int from public.milestones
   where id = 'b0000000-0000-4000-8000-000000000003'
     and (purged_at is null or deleted_at is null or title <> '')),
  0,
  'the author push does not undo a partner purge'
);

select pg_temp.author_push('b0000000-0000-4000-8000-000000000004', 'sealed');
select pg_temp.author_push('b0000000-0000-4000-8000-000000000005', 'shared');
select public.push_entry(
  'b0000000-0000-4000-8000-000000000005', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
  '2026-12-02', 'memory', 'secret_capsule', current_date + 30, now(), null,
  'note', 'Author title', 'yearly', true
);
select pg_temp.act_as('22222222-2222-4222-8222-222222222222');
select pg_temp.edit('b0000000-0000-4000-8000-000000000004', 'Leaked sealed');
select pg_temp.edit('b0000000-0000-4000-8000-000000000005', 'Leaked secret');
select is(
  (select count(*)::int from public.milestones
   where id = 'b0000000-0000-4000-8000-000000000004' and title <> ''),
  0,
  'a sealed milestone cannot be published through push_milestone'
);
select is(
  (select count(*)::int from public.milestones
   where id = 'b0000000-0000-4000-8000-000000000005'
     and (deleted_at is null or title <> '')),
  0,
  'a milestone turned secret_capsule stays blank'
);

select * from finish();
rollback;
