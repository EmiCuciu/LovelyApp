create extension if not exists pgtap;

begin;

select plan(46);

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

select pg_temp.entry('03');
select public.push_entry(
  pg_temp.id('04'), pg_temp.couple(), '2026-01-01', 'capsule', 'secret_capsule',
  current_date + 30, clock_timestamp(), null, 'surprise', '', 'none', false
);
select public.push_comment(pg_temp.id('24'), pg_temp.id('04'), 'for later', now());
select public.set_reaction(pg_temp.id('04'), true);

reset role;
select pg_temp.act_as('c');
set local role authenticated;
select is(pg_temp.comments(), '', 'unrevealed capsule: the partner sees no comments');
select is((select count(*)::int from public.reactions), 0, 'unrevealed capsule: no hearts');
select throws_ok(
  $$ select public.push_comment(pg_temp.id('25'), pg_temp.id('04'), 'early', now()) $$,
  '42501', null, 'unrevealed capsule: the partner cannot comment'
);
select throws_ok(
  $$ select public.set_reaction(pg_temp.id('04'), true) $$,
  '42501', null, 'unrevealed capsule: the partner cannot heart it'
);

select public.push_comment(pg_temp.id('26'), pg_temp.id('03'), 'mine', now());
select public.set_reaction(pg_temp.id('03'), true);
reset role;
select pg_temp.act_as('a');
set local role authenticated;
select public.push_entry(
  pg_temp.id('03'), pg_temp.couple(), '2026-01-01', 'memory', 'shared',
  null, clock_timestamp(), clock_timestamp(), 'body', '', 'none', false
);

reset role;
select pg_temp.act_as('c');
set local role authenticated;
select is(pg_temp.comments(), 'mine', 'trashed shared memory: comments stay readable');
select throws_ok(
  $$ select public.push_comment(pg_temp.id('27'), pg_temp.id('03'), 'on trash', now()) $$,
  '42501', null, 'trashed shared memory: no new comment'
);
select throws_ok(
  $$ select public.set_reaction(pg_temp.id('03'), true) $$,
  '42501', null, 'trashed shared memory: no new heart'
);
update public.comments set body = 'changed on trash';
select is(pg_temp.comments(), 'mine', 'trashed shared memory: no edit');
select throws_ok(
  $$ select public.edit_comment(pg_temp.id('26'), 'changed on trash') $$,
  '42501', null, 'trashed shared memory: the edit is refused'
);

reset role;
select pg_temp.act_as('a');
set local role authenticated;
select pg_temp.entry('03', 'private');

reset role;
select pg_temp.act_as('c');
set local role authenticated;
select throws_ok(
  $$ select public.edit_comment(pg_temp.id('26'), 'changed while hidden') $$,
  '42501', null, 'an edit on a hidden memory is refused'
);
select lives_ok($$ select public.delete_comment(pg_temp.id('26')) $$, 'an author deletes from a hidden memory');
select lives_ok($$ select public.set_reaction(pg_temp.id('03'), false) $$, 'and removes a heart there');
reset role;
select is((select count(*)::int from public.comments where id = pg_temp.id('26')), 0, 'the hidden comment is gone');
select is((select count(*)::int from public.reactions where entry_id = pg_temp.id('03')), 0, 'the hidden heart is gone');

select pg_temp.act_as('a');
set local role authenticated;
select pg_temp.entry('03');
reset role;
select pg_temp.act_as('c');
set local role authenticated;
select public.push_comment(pg_temp.id('28'), pg_temp.id('03'), 'before leaving', now());
select public.set_reaction(pg_temp.id('03'), true);
select lives_ok(
  $$ select public.edit_comment(pg_temp.id('28'), 'edited before leaving') $$,
  'an author edits through edit_comment'
);
select lives_ok(
  $$ select public.edit_comment(pg_temp.id('26'), 'too late') $$,
  'editing a deleted comment is quiet'
);
select is(
  (select count(*)::int from public.comments where id = pg_temp.id('26')),
  0, 'and does not bring it back'
);
reset role;
select pg_temp.act_as('a');
set local role authenticated;
select public.delete_comment(pg_temp.id('28'));
reset role;
select is((select count(*)::int from public.comments where id = pg_temp.id('28')), 1, 'nobody else deletes it');
select pg_temp.act_as('c');
set local role authenticated;
select public.leave_couple(pg_temp.couple());

reset role;
select pg_temp.act_as('a');
set local role authenticated;
select set_config('test.code', public.create_invite(pg_temp.couple()), true);
reset role;
select pg_temp.act_as('c');
set local role authenticated;
select public.accept_invite(current_setting('test.code'));

select is(pg_temp.comments(), '', 'returning partner: sees no earlier comments, their own included');
select is((select count(*)::int from public.reactions), 0, 'returning partner: sees no earlier hearts');
select throws_ok(
  $$ select public.push_comment(pg_temp.id('29'), pg_temp.id('03'), 'back', now()) $$,
  '42501', null, 'returning partner: cannot comment on an earlier memory'
);
select public.delete_comment(pg_temp.id('28'));
select public.remove_reaction(pg_temp.id('03'));
reset role;
select is((select count(*)::int from public.comments where id = pg_temp.id('28')), 1, 'returning partner: cannot delete an earlier comment');
select is((select count(*)::int from public.reactions where entry_id = pg_temp.id('03')), 1, 'returning partner: cannot remove an earlier heart');

select pg_temp.act_as('a');
set local role authenticated;
select public.purge_entry(pg_temp.id('01'));
select public.purge_entry(pg_temp.id('03'));
select public.purge_entry(pg_temp.id('04'));
reset role;
select is((select count(*)::int from public.comments), 0, 'delete forever removes comments');
select is((select count(*)::int from public.reactions), 0, 'delete forever removes hearts');

select * from finish();

rollback;
