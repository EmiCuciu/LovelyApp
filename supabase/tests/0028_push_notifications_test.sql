create extension if not exists pgtap;

begin;

select plan(20);

insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
select id::uuid, id || '@example.test', 'authenticated', 'authenticated', '{}', '{}', now(), now()
from (values
  ('a0000000-0000-4000-8000-000000000028'),
  ('b0000000-0000-4000-8000-000000000028'),
  ('c0000000-0000-4000-8000-000000000028')
) as t(id);

create function pg_temp.uid(p_user text) returns uuid language sql as $f$
  select (p_user || '0000000-0000-4000-8000-000000000028')::uuid;
$f$;

create function pg_temp.act_as(p_user text) returns void language sql as $f$
  select set_config(
    'request.jwt.claims',
    json_build_object('sub', pg_temp.uid(p_user), 'role', 'authenticated')::text,
    true
  );
$f$;

create function pg_temp.couple() returns uuid language sql as $f$
  select current_setting('test.couple', true)::uuid;
$f$;

create function pg_temp.perspective(p_id text, p_date date, p_visibility text, p_ready boolean)
returns void language plpgsql as $f$
declare
  v_id uuid := ('e0000000-0000-4000-8000-0000000028' || p_id)::uuid;
begin
  insert into public.memory_entries (id, day_id, couple_id, author_id, kind, visibility, sealed_state)
  values (
    v_id, public.ensure_day_page(pg_temp.couple(), p_date), pg_temp.couple(), auth.uid(),
    'perspective', p_visibility::public.entry_visibility,
    case when p_visibility = 'sealed' then 'draft'::public.sealed_state end
  );
  if p_ready then
    perform public.mark_perspective_ready(v_id);
  end if;
end;
$f$;

create function pg_temp.claim(p_user text) returns text language sql as $f$
  select coalesce(string_agg(c.token, ',' order by c.token), '')
  from public.claim_perspective_push(pg_temp.uid(p_user)) c;
$f$;

select pg_temp.act_as('a');
set local role authenticated;
select set_config('test.couple', public.create_couple('Ours')::text, true);
select set_config('test.code', public.create_invite(pg_temp.couple()), true);
select public.register_push_token('token-a');

select pg_temp.act_as('b');
select public.accept_invite(current_setting('test.code'));
select public.register_push_token('token-b');

select throws_ok(
  $$ select * from public.push_tokens $$, '42501', null, 'members cannot read tokens'
);
select throws_ok(
  $$ select public.claim_perspective_push(auth.uid()) $$, '42501', null, 'members cannot claim pushes'
);
select throws_ok(
  $$ select * from public.perspective_announcements $$, '42501', null, 'members cannot read announcements'
);

select pg_temp.act_as('a');
select public.register_push_token('token-old');
select pg_temp.act_as('b');
select public.remove_push_token('token-old');
select pg_temp.act_as('a');
select pg_temp.perspective('01', '2026-03-01', 'sealed', false);
select pg_temp.perspective('02', '2026-03-02', 'private', false);

reset role;
select is(
  (select count(*)::int from public.push_tokens where token = 'token-old'), 0,
  'whoever holds a device token can remove it'
);
set local role service_role;
select is(pg_temp.claim('a'), '', 'drafts and private perspectives announce nothing');

reset role;
set local role authenticated;
select public.mark_perspective_ready('e0000000-0000-4000-8000-000000002801');
reset role;
set local role service_role;
select is(pg_temp.claim('a'), 'token-b', 'a ready perspective reaches only the partner');
select is(pg_temp.claim('a'), '', 'and is announced once');
delete from public.perspective_announcements where author_id = pg_temp.uid('a');
select is(pg_temp.claim('a'), 'token-b', 'a released claim is sent again');
select is(pg_temp.claim('b'), '', 'the partner has nothing to announce');

reset role;
select pg_temp.act_as('b');
set local role authenticated;
select pg_temp.perspective('03', '2026-03-01', 'sealed', true);
reset role;
set local role service_role;
select is(pg_temp.claim('b'), 'token-a', 'the second side reaches the one who was waiting');

reset role;
select pg_temp.act_as('a');
set local role authenticated;
select pg_temp.perspective('04', '2026-03-03', 'sealed', true);
reset role;
update public.memory_entries set deleted_at = now() where id = 'e0000000-0000-4000-8000-000000002804';
set local role service_role;
select is(pg_temp.claim('a'), '', 'a trashed perspective announces nothing');

reset role;
set local role authenticated;
select pg_temp.perspective('05', '2026-03-04', 'sealed', true);
reset role;
update public.memberships set history_from = now() + interval '1 hour' where user_id = pg_temp.uid('b');
set local role service_role;
select is(pg_temp.claim('a'), '', 'nothing older than the partner''s history is announced');

reset role;
update public.memberships set history_from = null where user_id = pg_temp.uid('b');
select pg_temp.act_as('c');
set local role authenticated;
select public.register_push_token('token-b');
reset role;
select is(
  (select user_id from public.push_tokens where token = 'token-b'), pg_temp.uid('c'),
  'a token follows the account signed in on the device'
);
select pg_temp.act_as('b');
set local role authenticated;
select public.register_push_token('token-b');
select public.register_push_token('spare-' || n) from generate_series(1, 12) n;
reset role;
select is(
  (select count(*)::int from public.push_tokens where user_id = pg_temp.uid('b')), 10,
  'a member keeps a bounded number of tokens'
);

select pg_temp.act_as('b');
set local role authenticated;
select public.remove_push_token('spare-12');
reset role;
select is(
  (select count(*)::int from public.push_tokens where token = 'spare-12'), 0,
  'a member removes their own token'
);

select pg_temp.act_as('b');
set local role authenticated;
select public.leave_couple(pg_temp.couple());
reset role;
select is(
  (select count(*)::int from public.push_tokens where user_id = pg_temp.uid('b')), 0,
  'leaving or being replaced removes the tokens'
);
select is(
  (select count(*)::int from public.push_tokens where user_id = pg_temp.uid('a')), 1,
  'the member who stays keeps theirs'
);

select public.delete_account_data(pg_temp.uid('a'));
select is(
  (select count(*)::int from public.push_tokens where user_id = pg_temp.uid('a')), 0,
  'account deletion removes the tokens'
);

select is(
  has_function_privilege('anon', 'public.register_push_token(text)', 'execute'), false,
  'signed-out callers cannot register'
);
select is(
  has_function_privilege('service_role', 'public.claim_perspective_push(uuid)', 'execute'), true,
  'the sender can claim'
);

select * from finish();
rollback;
