create extension if not exists pgtap;

begin;

select plan(35);

insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
select id::uuid, id || '@example.test', 'authenticated', 'authenticated', '{}', '{}', now(), now()
from (values
  ('a0000000-0000-4000-8000-000000000025'),
  ('b0000000-0000-4000-8000-000000000025'),
  ('c0000000-0000-4000-8000-000000000025')
) as t(id);

create function pg_temp.act_as(p_user text, p_password_age interval default '0') returns void
language sql as $f$
  select set_config(
    'request.jwt.claims',
    json_build_object(
      'sub', p_user || '0000000-0000-4000-8000-000000000025',
      'role', 'authenticated',
      'amr', json_build_array(json_build_object(
        'method', 'password',
        'timestamp', extract(epoch from now() - p_password_age)::bigint
      ))
    )::text,
    true
  );
$f$;

create function pg_temp.couple() returns uuid language sql as $f$
  select current_setting('test.couple', true)::uuid;
$f$;

create function pg_temp.entry(p_id text, p_visibility public.entry_visibility default 'shared')
returns void language sql as $f$
  select public.push_entry(
    ('e0000000-0000-4000-8000-0000000000' || p_id)::uuid, pg_temp.couple(), '2026-01-01',
    'memory', p_visibility, null, clock_timestamp(), null, 'body ' || p_id,
    'title ' || p_id, 'none', false
  );
$f$;

create function pg_temp.bodies() returns text language sql as $f$
  select coalesce(string_agg(body, ',' order by body), '') from public.entry_bodies;
$f$;

create function pg_temp.details() returns text language sql as $f$
  select coalesce(name, '-') || '|' || coalesce(anniversary_date::text, '-')
  from public.couple_details(pg_temp.couple());
$f$;

create function pg_temp.invite() returns void language sql as $f$
  select set_config('test.code', public.create_invite(pg_temp.couple()), true);
$f$;

select pg_temp.act_as('a');
set local role authenticated;
select set_config('test.couple', public.create_couple('Ours')::text, true);
update public.couples set anniversary_date = '2020-02-02';
select throws_ok(
  $$ select public.request_partner_replacement(pg_temp.couple()) $$,
  'P0002', 'no_partner', 'nobody to replace while alone'
);
select pg_temp.invite();

reset role;
select pg_temp.act_as('b');
set local role authenticated;
select public.accept_invite(current_setting('test.code'));
select pg_temp.entry('01');
select pg_temp.entry('02', 'private');

reset role;
select pg_temp.act_as('c');
set local role authenticated;
select throws_ok(
  $$ select public.request_partner_replacement(pg_temp.couple()) $$,
  '42501', 'not_a_member', 'outsider cannot request'
);

reset role;
select pg_temp.act_as('a', '1 hour');
set local role authenticated;
select throws_ok(
  $$ select public.request_partner_replacement(pg_temp.couple()) $$,
  '42501', 'reauthentication_required', 'request needs a fresh password'
);

reset role;
select pg_temp.act_as('a');
set local role authenticated;
select lives_ok(
  $$ select public.request_partner_replacement(pg_temp.couple()) $$, 'member requests'
);
select throws_ok(
  $$ select public.request_partner_replacement(pg_temp.couple()) $$,
  '23505', 'replacement_pending', 'the waiting period cannot be restarted over an open request'
);
select throws_ok(
  $$ select public.confirm_partner_replacement(pg_temp.couple()) $$,
  '22023', 'replacement_not_ready', 'cannot confirm during the cooling-off period'
);
update public.partner_replacements set ready_at = now();
select is(
  (select ready_at - now() = interval '14 days' from public.partner_replacements),
  true, 'the wait is fourteen days and members cannot shorten it'
);

reset role;
select pg_temp.act_as('b', '1 day');
set local role authenticated;
select is(
  (select count(*)::int from public.partner_replacements), 1, 'the other partner sees the request'
);
select lives_ok(
  $$ select public.cancel_partner_replacement(pg_temp.couple()) $$,
  'the other partner vetoes without re-entering a password'
);

reset role;
update public.partner_replacements set ready_at = now();
select pg_temp.act_as('a');
set local role authenticated;
select throws_ok(
  $$ select public.confirm_partner_replacement(pg_temp.couple()) $$,
  'P0002', 'replacement_not_found', 'a vetoed request cannot be confirmed'
);

select public.request_partner_replacement(pg_temp.couple());
reset role;
update public.partner_replacements set ready_at = now() - interval '8 days', expires_at = now();
select pg_temp.act_as('a');
set local role authenticated;
select throws_ok(
  $$ select public.confirm_partner_replacement(pg_temp.couple()) $$,
  'P0002', 'replacement_not_found', 'an expired request cannot be confirmed'
);
select lives_ok(
  $$ select public.request_partner_replacement(pg_temp.couple()) $$,
  'an expired request can be replaced'
);

reset role;
update public.partner_replacements set ready_at = now();
select pg_temp.act_as('b');
set local role authenticated;
select throws_ok(
  $$ select public.confirm_partner_replacement(pg_temp.couple()) $$,
  'P0002', 'replacement_not_found', 'only the requester can confirm'
);

reset role;
select pg_temp.act_as('a', '1 hour');
set local role authenticated;
select throws_ok(
  $$ select public.confirm_partner_replacement(pg_temp.couple()) $$,
  '42501', 'reauthentication_required', 'confirm needs a fresh password'
);

reset role;
select pg_temp.act_as('a');
set local role authenticated;
select lives_ok(
  $$ select public.confirm_partner_replacement(pg_temp.couple()) $$, 'requester confirms'
);
select is((select count(*)::int from public.partner_replacements), 0, 'request is gone');
select is(pg_temp.bodies(), 'body 01', 'stayer keeps shared text and never gets private text');
select pg_temp.invite();

reset role;
select pg_temp.act_as('b');
set local role authenticated;
select is(pg_temp.bodies(), '', 'replaced partner has no access');
select throws_ok(
  $$ select public.cancel_partner_replacement(pg_temp.couple()) $$,
  '42501', 'not_a_member', 'replaced partner cannot act on the space'
);

reset role;
select is(
  (select count(*)::int from public.entry_bodies
   where body = 'body 02'), 1, 'private text stays with its author'
);
select pg_temp.act_as('c');
set local role authenticated;
select public.accept_invite(current_setting('test.code'));
select is(pg_temp.bodies(), '', 'new partner sees nothing from before joining');
select is(
  (select count(*)::int from public.memory_entries), 0, 'not even entry metadata'
);
select is(pg_temp.details(), '-|-', 'new partner sees no earlier name or anniversary');
select throws_ok(
  $$ select name from public.couples $$, '42501', null, 'the columns are not selectable'
);
update public.couples set name = null, anniversary_date = null, timezone = 'Europe/Paris';
reset role;
select is(
  (select name || '|' || anniversary_date from public.couples where id = pg_temp.couple()),
  'Ours|2020-02-02', 'a newcomer cannot erase details they cannot see'
);
select pg_temp.act_as('a');
set local role authenticated;
select is(pg_temp.details(), 'Ours|2020-02-02', 'the member who stayed keeps them');
reset role;
select pg_temp.act_as('c');
set local role authenticated;
update public.couples set timezone = 'Europe/Bucharest';
select is(pg_temp.details(), '-|-', 'writing another field reveals nothing');
select throws_ok(
  $$ update public.couples set name_at = now() $$,
  '42501', null, 'the visibility times cannot be written'
);
update public.couples set name = 'Ours';
select is(pg_temp.details(), 'Ours|-', 'a detail is visible once set again');

select public.request_partner_replacement(pg_temp.couple());
reset role;
update public.couples set updated_at = updated_at where id = pg_temp.couple();
select pg_temp.act_as('c');
set local role authenticated;
select public.leave_couple(pg_temp.couple());

reset role;
select isnt(
  (select xmax::text from public.couples where id = pg_temp.couple()),
  '0', 'leaving locks the space'
);
select is(
  (select count(*)::int from public.partner_replacements), 0, 'leaving drops the open request'
);
select pg_temp.act_as('a');
set local role authenticated;
select pg_temp.invite();

reset role;
select pg_temp.act_as('b');
set local role authenticated;
select lives_ok(
  $$ select public.accept_invite(current_setting('test.code')) $$,
  'a replaced partner can come back with a new invite'
);
select is(pg_temp.bodies(), '', 'and sees nothing from before, their own included');
select is(pg_temp.details(), '-|-', 'nor the earlier name and anniversary');
select is(
  (select count(*)::int from public.partner_replacements), 0, 'no request follows them back'
);

select * from finish();

rollback;
