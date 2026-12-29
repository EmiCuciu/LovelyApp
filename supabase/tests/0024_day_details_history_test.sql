create extension if not exists pgtap;

begin;

select plan(14);

insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
select id::uuid, id || '@example.test', 'authenticated', 'authenticated', '{}', '{}', now(), now()
from (values
  ('a0000000-0000-4000-8000-000000000024'),
  ('b0000000-0000-4000-8000-000000000024'),
  ('c0000000-0000-4000-8000-000000000024')
) as t(id);

create function pg_temp.act_as(p_user text) returns void language sql as $f$
  select set_config(
    'request.jwt.claims',
    json_build_object('sub', p_user || '0000000-0000-4000-8000-000000000024', 'role', 'authenticated')::text,
    true
  );
$f$;

create function pg_temp.couple() returns uuid language sql as $f$
  select current_setting('test.couple', true)::uuid;
$f$;

create function pg_temp.put(p_field text, p_value text, p_at timestamptz default clock_timestamp())
returns void language sql as $f$
  select public.set_day_detail(pg_temp.couple(), '2026-01-01', p_field, p_value, p_at);
$f$;

create function pg_temp.seen() returns text language sql as $f$
  select coalesce(string_agg(coalesce(mood, '-') || '/' || coalesce(location_label, '-'), ','), '')
  from public.day_details(pg_temp.couple(), null, 10);
$f$;

select pg_temp.act_as('a');
set local role authenticated;
select set_config('test.couple', public.create_couple('Ours')::text, true);
select set_config('test.code', public.create_invite(pg_temp.couple()), true);
select pg_temp.put('mood', 'happy');

reset role;
select pg_temp.act_as('b');
set local role authenticated;
select public.accept_invite(current_setting('test.code'));

select is(pg_temp.seen(), 'happy/-', 'first pairing: earlier details are visible');
select pg_temp.put('location', 'Sinaia');
select is(pg_temp.seen(), 'happy/Sinaia', 'either partner sets a field without touching the other');
select throws_ok('select mood from public.day_pages', '42501', null, 'mood is not read from the table');
select throws_ok(
  'update public.day_pages set mood_at = now()', '42501', null, 'the detail time cannot be rewritten'
);
select throws_ok($$ select pg_temp.put('cover', 'x') $$, '22023', null, 'unknown fields are refused');
select public.leave_couple(pg_temp.couple());

reset role;
select pg_temp.act_as('a');
set local role authenticated;
select set_config('test.code', public.create_invite(pg_temp.couple()), true);
select set_config('test.before', clock_timestamp()::text, true);

reset role;
select pg_temp.act_as('c');
set local role authenticated;
select public.accept_invite(current_setting('test.code'));

select is(pg_temp.seen(), '', 'newcomer: earlier details are hidden');
select lives_ok(
  $$ select public.push_entry(
    'e0000000-0000-4000-8000-000000000024', pg_temp.couple(), '2026-01-01', 'memory',
    'shared', null, clock_timestamp(), null, 'b', 't', 'none', false
  ) $$,
  'newcomer: writes on the old date'
);
select is(pg_temp.seen(), '', 'newcomer: adding content reveals no earlier details');
update public.day_pages set mood = 'happy';
select is(pg_temp.seen(), '', 'newcomer: repeating a hidden value reveals nothing');
select pg_temp.put('mood', 'calm', current_setting('test.before')::timestamptz);
select is(pg_temp.seen(), 'calm/-', 'newcomer: sees what they set, also with a slow clock');
select pg_temp.put('location', null);
select is(pg_temp.seen(), 'calm/-', 'newcomer: clearing keeps the other field hidden-safe');

reset role;
select pg_temp.act_as('a');
set local role authenticated;
select is(pg_temp.seen(), 'calm/-', 'the stayer sees the newcomer values');
select pg_temp.put('location', 'Old town', current_setting('test.before')::timestamptz);
select is(pg_temp.seen(), 'calm/Old town', 'the stayer sees an offline edit');

reset role;
select pg_temp.act_as('c');
set local role authenticated;
select is(pg_temp.seen(), 'calm/-', 'newcomer: an edit made before joining stays hidden');

select * from finish();
rollback;
