-- A new invite invalidates the previous one (0017_single_active_invite.sql).

create extension if not exists pgtap;

begin;

select plan(3);

insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
values
  ('17171717-1111-4111-8111-111111111111', 'a17@example.test', 'authenticated', 'authenticated', '{"display_name":"A"}', '{}', now(), now()),
  ('17171717-2222-4222-8222-222222222222', 'b17@example.test', 'authenticated', 'authenticated', '{"display_name":"B"}', '{}', now(), now());

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '17171717-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

do $$
declare
  v_couple uuid;
begin
  v_couple := public.create_couple('Pair');
  perform set_config('test.first', public.create_invite(v_couple), true);
  perform set_config('test.second', public.create_invite(v_couple), true);
end
$$;

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '17171717-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);

select throws_ok(
  format('select public.accept_invite(%L)', current_setting('test.first')),
  '22023',
  'invite_expired',
  'the replaced code no longer works'
);
select lives_ok(
  format('select public.accept_invite(%L)', current_setting('test.second')),
  'the newest code works'
);
select throws_ok(
  format('select public.accept_invite(%L)', current_setting('test.second')),
  '23505',
  'invite_used',
  'a code works once'
);

select * from finish();

rollback;
