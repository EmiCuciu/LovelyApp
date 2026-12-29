create extension if not exists pgtap;

begin;

select plan(23);

insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
select id::uuid, id || '@example.test', 'authenticated', 'authenticated', '{}', '{}', now(), now()
from (values
  ('a0000000-0000-4000-8000-000000000026'),
  ('b0000000-0000-4000-8000-000000000026'),
  ('c0000000-0000-4000-8000-000000000026')
) as t(id);

create function pg_temp.act_as(p_user text) returns void language sql as $f$
  select set_config(
    'request.jwt.claims',
    json_build_object('sub', p_user || '0000000-0000-4000-8000-000000000026', 'role', 'authenticated')::text,
    true
  );
$f$;

create function pg_temp.couple() returns uuid language sql as $f$
  select current_setting('test.couple', true)::uuid;
$f$;

create function pg_temp.id(p_suffix text) returns uuid language sql as $f$
  select ('e0000000-0000-4000-8000-0000000026' || p_suffix)::uuid;
$f$;

create function pg_temp.entry(p_id text, p_visibility public.entry_visibility default 'shared')
returns void language sql as $f$
  select public.push_entry(
    pg_temp.id(p_id), pg_temp.couple(), '2026-01-01', 'memory', p_visibility,
    null, clock_timestamp(), null, 'body', '', 'none', false
  );
$f$;

create function pg_temp.comments() returns text language sql as $f$
  select coalesce(string_agg(body, ',' order by body), '') from public.comments;
$f$;

select pg_temp.act_as('a');
set local role authenticated;
select set_config('test.couple', public.create_couple('Ours')::text, true);
select set_config('test.code', public.create_invite(pg_temp.couple()), true);
select pg_temp.entry('01');
select pg_temp.entry('02', 'private');

reset role;
select pg_temp.act_as('b');
set local role authenticated;
select public.accept_invite(current_setting('test.code'));

select lives_ok(
  $$ select public.push_comment(pg_temp.id('11'), pg_temp.id('01'), 'first', now()) $$,
  'partner comments on a shared memory'
);
select lives_ok(
  $$ select public.push_comment(pg_temp.id('11'), pg_temp.id('01'), 'edited', now()) $$,
  'sending a comment again edits it'
);
select is(pg_temp.comments(), 'edited', 'one comment with the newest text');
select lives_ok($$ select public.set_reaction(pg_temp.id('01'), true) $$, 'partner hearts it');
select lives_ok($$ select public.set_reaction(pg_temp.id('01'), true) $$, 'hearting again is safe');
select is((select count(*)::int from public.reactions), 1, 'one heart');
select throws_ok(
  $$ select public.push_comment(pg_temp.id('12'), pg_temp.id('02'), 'peek', now()) $$,
  '42501', null, 'no comment on a private memory'
);
select throws_ok(
  $$ select public.set_reaction(pg_temp.id('02'), true) $$,
  '42501', null, 'no heart on a private memory'
);
select throws_ok(
  $$ select public.push_comment(pg_temp.id('13'), pg_temp.id('01'), '  ', now()) $$,
  '23514', null, 'a blank comment is refused'
);
select throws_ok(
  $$ update public.comments set entry_id = pg_temp.id('02') $$,
  '42501', null, 'a comment cannot be moved'
);

reset role;
select pg_temp.act_as('a');
set local role authenticated;
update public.comments set body = 'hijacked';
select is(pg_temp.comments(), 'edited', 'only the author edits a comment');
select public.set_reaction(pg_temp.id('01'), false);
delete from public.comments;
delete from public.reactions;
select is(
  (select count(*)::int from public.comments) + (select count(*)::int from public.reactions),
  2, 'only the author removes a comment or heart'
);

select pg_temp.entry('01', 'private');
reset role;
select pg_temp.act_as('b');
set local role authenticated;
select is(pg_temp.comments(), '', 'comments follow the memory into private');
select is((select count(*)::int from public.reactions), 0, 'hearts follow the memory into private');
select throws_ok(
  $$ select public.push_comment(pg_temp.id('11'), pg_temp.id('01'), 'again', now()) $$,
  '42501', null, 'no edit once the memory is hidden'
);

reset role;
select pg_temp.act_as('a');
set local role authenticated;
select pg_temp.entry('01');

reset role;
select pg_temp.act_as('b');
set local role authenticated;
select lives_ok($$ select public.set_reaction(pg_temp.id('01'), false) $$, 'author removes own heart');
select is((select count(*)::int from public.reactions), 0, 'the heart is gone');
select public.set_reaction(pg_temp.id('01'), true);
select public.leave_couple(pg_temp.couple());

reset role;
select pg_temp.act_as('a');
set local role authenticated;
select public.push_comment(pg_temp.id('14'), pg_temp.id('01'), 'alone', now());
select set_config('test.code', public.create_invite(pg_temp.couple()), true);

reset role;
select pg_temp.act_as('c');
set local role authenticated;
select public.accept_invite(current_setting('test.code'));
select is(pg_temp.comments(), '', 'a newcomer sees no earlier comments');
select is((select count(*)::int from public.reactions), 0, 'a newcomer sees no earlier hearts');
select throws_ok(
  $$ select public.push_comment(pg_temp.id('15'), pg_temp.id('01'), 'late', now()) $$,
  '42501', null, 'a newcomer cannot comment on an earlier memory'
);

reset role;
select pg_temp.act_as('a');
set local role authenticated;
select is(pg_temp.comments(), 'alone,edited', 'the member who stayed keeps every comment');

select public.purge_entry(pg_temp.id('01'));
reset role;
select is((select count(*)::int from public.comments), 0, 'delete forever removes comments');
select is((select count(*)::int from public.reactions), 0, 'delete forever removes hearts');

select * from finish();

rollback;
