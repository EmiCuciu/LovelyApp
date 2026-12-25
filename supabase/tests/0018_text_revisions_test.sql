create extension if not exists pgtap;

begin;

select plan(13);

insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
values
  ('11111111-1111-4111-8111-111111111111', 'a@example.test', 'authenticated', 'authenticated', '{"display_name":"A"}', '{}', now(), now());

insert into public.couples (id, name, timezone)
values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'Test couple', 'UTC');

insert into public.memberships (couple_id, user_id, status)
values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'active');

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

create function pg_temp.push(p_base int, p_title_base int, p_body text, p_title text)
returns jsonb language sql as $f$
  select public.push_entry_checked(
    p_base, p_title_base, 'a1111111-1111-4111-8111-111111111111',
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '2026-12-01', 'memory', 'shared',
    null, now(), null, p_body, p_title, 'none', true
  );
$f$;

create function pg_temp.milestone(p_base int, p_title text)
returns integer language sql as $f$
  select public.push_milestone_checked(
    p_base, 'a1111111-1111-4111-8111-111111111111',
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', p_title, '2026-12-01', 'none',
    now(), null
  );
$f$;

create function pg_temp.view(p_base int, p_body text)
returns integer language sql as $f$
  select public.push_perspective_checked(
    p_base, 'b1111111-1111-4111-8111-111111111111',
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '2026-12-01', now(), p_body,
    false, false
  );
$f$;

select is(pg_temp.push(0, 0, 'one', 'Title'), '{"text":1,"title":1}'::jsonb, 'a new entry starts at revision 1');
select is(pg_temp.push(0, 0, 'one', 'Title'), '{"text":1,"title":1}'::jsonb, 'a repeated push is not a conflict');
select is(pg_temp.push(1, 1, 'two', 'Title'), '{"text":2,"title":1}'::jsonb, 'a current base updates the text');
select throws_ok($$select pg_temp.push(1, 1, 'stale', 'Title')$$, '23514', 'revision_conflict', 'a stale body is refused');
select is(pg_temp.milestone(1, 'Renamed'), 2, 'renaming bumps the milestone revision');
select throws_ok($$select pg_temp.milestone(1, 'Stale')$$, '23514', 'revision_conflict', 'a stale milestone title is refused');
select throws_ok($$select pg_temp.push(2, 1, 'two', 'Title')$$, '23514', 'revision_conflict', 'a push cannot overwrite a renamed milestone');
select is(pg_temp.view(0, 'mine'), 1, 'a new perspective starts at revision 1');
select throws_ok($$select pg_temp.view(0, 'other')$$, '23514', 'revision_conflict', 'a stale perspective is refused');
select throws_ok(
  $$select public.purge_entry_checked(1, 'a1111111-1111-4111-8111-111111111111')$$,
  '23514', 'revision_conflict', 'a stale delete forever is refused'
);
select throws_ok(
  $$select public.purge_milestone_checked(1, 'a1111111-1111-4111-8111-111111111111')$$,
  '23514', 'revision_conflict', 'a stale milestone purge is refused'
);
select lives_ok(
  $$select public.purge_entry_checked(2, 'a1111111-1111-4111-8111-111111111111')$$,
  'a current delete forever goes through'
);

select lives_ok(
  $$select public.push_perspective_checked(
      null, 'b1111111-1111-4111-8111-111111111111',
      'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '2026-12-01', now(), 'unknown base',
      false, false
    )$$,
  'an unknown base is not compared'
);

select * from finish();

rollback;
