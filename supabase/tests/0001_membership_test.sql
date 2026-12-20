-- Membership, invite and outsider isolation checks for 0001_core.sql.
-- Run with: supabase test db

create extension if not exists pgtap;

begin;

select plan(32);

-- Users A (first partner), B (second partner), C (outsider) and D (expired
-- invite owner). Profiles are created by the auth.users trigger.
insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
values
  ('11111111-1111-4111-8111-111111111111', 'a@example.test', 'authenticated', 'authenticated', '{"display_name":"A"}', '{}', now(), now()),
  ('22222222-2222-4222-8222-222222222222', 'b@example.test', 'authenticated', 'authenticated', '{"display_name":"B"}', '{}', now(), now()),
  ('33333333-3333-4333-8333-333333333333', 'c@example.test', 'authenticated', 'authenticated', '{"display_name":"C"}', '{}', now(), now()),
  ('44444444-4444-4444-8444-444444444444', 'd@example.test', 'authenticated', 'authenticated', '{"display_name":"D"}', '{}', now(), now());

-- A couple with no members, used to check that direct membership inserts are
-- rejected by RLS for outsiders.
insert into public.couples (id, name)
values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'Empty couple');

-- ---------------------------------------------------------------- A creates a couple and invite

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

do $$
declare
  v_couple uuid;
  v_code text;
begin
  v_couple := public.create_couple('Varvara & Emi');
  perform set_config('test.couple_id', v_couple::text, true);
  v_code := public.create_invite(v_couple);
  perform set_config('test.invite_code', v_code, true);
end
$$;

select ok(
  nullif(current_setting('test.couple_id', true), '') is not null,
  'A creates a couple'
);
select is(
  length(current_setting('test.invite_code', true)),
  32,
  'A creates a 32-character invite code'
);
select is(
  (select count(*)::int from public.invites),
  1,
  'A sees their one invite'
);
select throws_ok(
  $$select public.create_couple('Second couple')$$,
  '23505',
  'already_in_couple',
  'A cannot create a second couple'
);

-- ---------------------------------------------------------------- B joins with the invite

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

do $$
begin
  perform set_config(
    'test.joined_id',
    public.accept_invite(current_setting('test.invite_code', true))::text,
    true
  );
end
$$;

select is(
  current_setting('test.joined_id', true)::uuid,
  current_setting('test.couple_id', true)::uuid,
  'B joins the same couple'
);
select throws_ok(
  format($$select public.accept_invite(%L)$$, current_setting('test.invite_code', true)),
  '23505',
  'invite_used',
  'B cannot reuse an invite'
);
select throws_ok(
  format($$select public.create_invite(%L::uuid)$$, current_setting('test.couple_id', true)),
  '23514',
  'couple_full',
  'a couple with two members cannot create another invite'
);
select is(
  (select count(*)::int from public.couples),
  1,
  'B sees the couple'
);
select is(
  (select count(*)::int from public.memberships),
  2,
  'B sees both members'
);
select is(
  (select count(*)::int from public.profiles),
  2,
  'B sees both partner profiles'
);
select is(
  (select count(*)::int from public.invites),
  0,
  'B cannot see an invite created by A'
);
select throws_ok(
  $$select public.create_couple('Another couple')$$,
  '23505',
  'already_in_couple',
  'B cannot create a second couple'
);

-- ---------------------------------------------------------------- database-level limits

reset role;

select throws_ok(
  format(
    $$insert into public.memberships (couple_id, user_id, status)
      values (%L::uuid, '33333333-3333-4333-8333-333333333333', 'active')$$,
    current_setting('test.couple_id', true)
  ),
  '23514',
  'couple_full',
  'database rejects a third active member'
);

insert into public.couples (id, name)
values ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb', 'Second couple');

select throws_ok(
  $$insert into public.memberships (couple_id, user_id, status)
    values ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
            '22222222-2222-4222-8222-222222222222', 'active')$$,
  '23505',
  null::text,
  'database allows only one active couple per user'
);

-- ---------------------------------------------------------------- expired invite

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '44444444-4444-4444-8444-444444444444', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

do $$
declare
  v_couple uuid;
begin
  v_couple := public.create_couple('Expired invite couple');
  perform set_config(
    'test.expired_code',
    public.create_invite(v_couple, interval '-1 hour'),
    true
  );
end
$$;

select ok(
  length(current_setting('test.expired_code', true)) = 32,
  'D creates an invite that is already expired'
);

-- ---------------------------------------------------------------- C sees and changes nothing

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '33333333-3333-4333-8333-333333333333', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select throws_ok(
  format($$select public.accept_invite(%L)$$, current_setting('test.expired_code', true)),
  '22023',
  'invite_expired',
  'expired invite is rejected'
);
select throws_ok(
  $$select public.accept_invite('not-a-real-code')$$,
  'P0002',
  'invite_invalid',
  'unknown invite code is rejected'
);
select throws_ok(
  format($$select public.accept_invite(%L)$$, current_setting('test.invite_code', true)),
  '23505',
  'invite_used',
  'a used invite cannot be accepted by another user'
);
select is(
  (select count(*)::int from public.couples),
  0,
  'C sees no couples'
);
select is(
  (select count(*)::int from public.memberships),
  0,
  'C sees no memberships'
);
select is(
  (select count(*)::int from public.invites),
  0,
  'C sees no invites'
);
select is(
  (select count(*)::int from public.day_pages),
  0,
  'C sees no day pages'
);
select is(
  (select count(*)::int from public.memory_entries),
  0,
  'C sees no entries'
);
select is(
  (select count(*)::int from public.entry_bodies),
  0,
  'C sees no entry bodies'
);
select is(
  (select count(*)::int from public.milestones),
  0,
  'C sees no milestones'
);
select is(
  (select count(*)::int from public.media_attachments),
  0,
  'C sees no media'
);
select is(
  (select count(*)::int from public.comments),
  0,
  'C sees no comments'
);
select is(
  (select count(*)::int from public.reactions),
  0,
  'C sees no reactions'
);
select is(
  (select count(*)::int from storage.objects),
  0,
  'C sees no storage objects'
);
select throws_ok(
  format(
    $$insert into public.memberships (couple_id, user_id, status)
      values (%L::uuid, '33333333-3333-4333-8333-333333333333', 'active')$$,
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'
  ),
  '42501',
  null::text,
  'C cannot insert a membership directly'
);
select throws_ok(
  format($$select public.create_invite(%L::uuid)$$, current_setting('test.couple_id', true)),
  '42501',
  'not_a_member',
  'an outsider cannot create invites for a couple'
);
select throws_ok(
  format($$select public.leave_couple(%L::uuid)$$, current_setting('test.couple_id', true)),
  '42501',
  'not_a_member',
  'an outsider cannot leave a couple'
);

select * from finish();
rollback;
