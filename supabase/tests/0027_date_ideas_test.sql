create extension if not exists pgtap;

begin;

select plan(21);

insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
select id::uuid, id || '@example.test', 'authenticated', 'authenticated', '{}', '{}', now(), now()
from (values
  ('a0000000-0000-4000-8000-000000000027'),
  ('b0000000-0000-4000-8000-000000000027'),
  ('c0000000-0000-4000-8000-000000000027')
) as t(id);

create function pg_temp.act_as(p_user text) returns void language sql as $f$
  select set_config(
    'request.jwt.claims',
    json_build_object('sub', p_user || '0000000-0000-4000-8000-000000000027', 'role', 'authenticated')::text,
    true
  );
$f$;

create function pg_temp.couple() returns uuid language sql as $f$
  select current_setting('test.couple', true)::uuid;
$f$;

create function pg_temp.id(p_suffix text) returns uuid language sql as $f$
  select ('e0000000-0000-4000-8000-0000000027' || p_suffix)::uuid;
$f$;

create function pg_temp.idea(p_id text, p_title text, p_details text default '')
returns void language sql as $f$
  select public.push_date_idea(
    pg_temp.id(p_id), pg_temp.couple(), p_title, p_details, 'idea', null,
    clock_timestamp()
  );
$f$;

create function pg_temp.ideas() returns text language sql as $f$
  select coalesce(string_agg(title, ',' order by title), '') from public.date_ideas;
$f$;

select pg_temp.act_as('a');
set local role authenticated;
select set_config('test.couple', public.create_couple('Ours')::text, true);
select set_config('test.code', public.create_invite(pg_temp.couple()), true);
select pg_temp.idea('01', 'cinema');

reset role;
select pg_temp.act_as('c');
set local role authenticated;
select is(pg_temp.ideas(), '', 'an outsider sees no ideas');
select throws_ok(
  $$ select pg_temp.idea('02', 'intrusion') $$,
  '42501', null, 'an outsider cannot add an idea'
);

reset role;
select pg_temp.act_as('b');
set local role authenticated;
select public.accept_invite(current_setting('test.code'));

select is(pg_temp.ideas(), 'cinema', 'first pairing keeps earlier ideas visible');
select lives_ok(
  $$ select public.edit_date_idea(pg_temp.id('01'), 'opera', 'row 3', 'done', '2026-12-31') $$,
  'the partner edits and plans a shared idea'
);
select is(
  (select title || '|' || details || '|' || status || '|' || planned_date from public.date_ideas),
  'opera|row 3|done|2026-12-31', 'every field is saved'
);
select lives_ok(
  $$ select pg_temp.idea('02', repeat(U&'\+01F600', 120), repeat(U&'\+01F600', 1000)) $$,
  'limits count code points'
);
select throws_ok(
  $$ select pg_temp.idea('03', repeat(U&'\+01F600', 121)) $$,
  '23514', null, 'a longer title is refused'
);
select throws_ok(
  $$ select pg_temp.idea('03', 'long', repeat('x', 1001)) $$,
  '23514', null, 'longer details are refused'
);
select throws_ok(
  $$ select pg_temp.idea('03', '  ') $$,
  '23514', null, 'a blank title is refused'
);
select throws_ok(
  $$ update public.date_ideas set couple_id = gen_random_uuid() $$,
  '42501', null, 'an idea cannot be moved'
);
select public.delete_date_idea(pg_temp.id('02'));
select is(pg_temp.ideas(), 'opera', 'the partner deletes a shared idea');
select lives_ok(
  $$ select public.edit_date_idea(pg_temp.id('02'), 'back', '', 'idea', null) $$,
  'editing a deleted idea is quiet'
);
select is(pg_temp.ideas(), 'opera', 'and does not bring it back');

select public.leave_couple(pg_temp.couple());

reset role;
select pg_temp.act_as('a');
set local role authenticated;
select set_config('test.code', public.create_invite(pg_temp.couple()), true);

reset role;
select pg_temp.act_as('c');
set local role authenticated;
select public.accept_invite(current_setting('test.code'));
select is(pg_temp.ideas(), '', 'a newcomer sees no earlier ideas');
select public.edit_date_idea(pg_temp.id('01'), 'hijacked', '', 'idea', null);
select public.delete_date_idea(pg_temp.id('01'));
select throws_ok(
  $$ select pg_temp.idea('01', 'overwritten') $$,
  '42501', null, 'a newcomer cannot overwrite an earlier idea'
);
select pg_temp.idea('04', 'picnic');

reset role;
select pg_temp.act_as('a');
set local role authenticated;
select is(pg_temp.ideas(), 'opera,picnic', 'the member who stayed keeps both, untouched');
select public.edit_date_idea(pg_temp.id('01'), 'opera again', '', 'idea', null);
select public.push_date_idea(
  pg_temp.id('05'), pg_temp.couple(), 'old offline idea', '', 'idea', null,
  now() - interval '1 day'
);

reset role;
select pg_temp.act_as('c');
set local role authenticated;
select is(
  pg_temp.ideas(), 'picnic',
  'later edits and uploads of older ideas stay hidden'
);

reset role;
select pg_temp.act_as('b');
set local role authenticated;
select is(pg_temp.ideas(), '', 'the member who left sees none');

reset role;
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
select is(pg_temp.ideas(), '', 'a returning partner sees no earlier ideas');

reset role;
select public.delete_account_data('a0000000-0000-4000-8000-000000000027');
select is(
  (select count(*)::int from public.date_ideas where couple_id = pg_temp.couple()),
  3, 'shared ideas stay for the partner after account deletion'
);
select public.delete_account_data('c0000000-0000-4000-8000-000000000027');
select public.delete_account_data('b0000000-0000-4000-8000-000000000027');
select is(
  (select count(*)::int from public.date_ideas where couple_id = pg_temp.couple()),
  0, 'ideas go with an emptied space'
);

select * from finish();

rollback;
