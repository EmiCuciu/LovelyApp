-- Server-side two-perspectives reveal tests for
-- 0005_two_perspectives_reveal.sql.
-- Run with: supabase test db

create extension if not exists pgtap;

begin;

select plan(38);

create function pg_temp.dml_count(q text) returns int language plpgsql as $f$
declare n int;
begin
  execute q;
  get diagnostics n = row_count;
  return n;
end $f$;
grant execute on function pg_temp.dml_count(text) to public;

-- Users A (author), B (partner) and C (outsider).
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

insert into public.day_pages (id, couple_id, local_date)
values
  ('cccccccc-cccc-4ccc-8ccc-cccccccccccc', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', current_date),
  ('dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', current_date - 1),
  ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', current_date - 2);

-- Day 1 pair (A1, B1), an extra A draft perspective with a reveal_date today
-- (must not bypass the ready rule), and a normal shared entry (not a
-- perspective). Day 2 pair (A2, B2) is used for the early-reveal flow.
insert into public.memory_entries (
  id, day_id, couple_id, author_id, kind, visibility, sealed_state, reveal_date
)
values
  ('a1111111-1111-4111-8111-111111111111', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'perspective', 'sealed', 'draft', null),
  ('b1111111-1111-4111-8111-111111111111', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '22222222-2222-4222-8222-222222222222', 'perspective', 'sealed', 'draft', null),
  ('a3333333-3333-4333-8333-333333333333', 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'perspective', 'sealed', 'draft', current_date),
  ('55555555-5555-4555-8555-555555555555', 'dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'memory', 'shared', null, null),
  ('a2222222-2222-4222-8222-222222222222', 'dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'perspective', 'sealed', 'draft', null),
  ('b2222222-2222-4222-8222-222222222222', 'dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '22222222-2222-4222-8222-222222222222', 'perspective', 'sealed', 'draft', null),
  ('a4444444-4444-4444-8444-444444444444', 'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'perspective', 'sealed', 'draft', null),
  ('b4444444-4444-4444-8444-444444444444', 'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '22222222-2222-4222-8222-222222222222', 'perspective', 'sealed', 'draft', null);

insert into public.entry_bodies (entry_id, body)
values
  ('a1111111-1111-4111-8111-111111111111', 'A perspective day 1'),
  ('b1111111-1111-4111-8111-111111111111', 'B perspective day 1'),
  ('a3333333-3333-4333-8333-333333333333', 'A draft with reveal_date today'),
  ('55555555-5555-4555-8555-555555555555', 'Shared memory'),
  ('a2222222-2222-4222-8222-222222222222', 'A perspective day 2'),
  ('b2222222-2222-4222-8222-222222222222', 'B perspective day 2'),
  ('a4444444-4444-4444-8444-444444444444', 'A perspective day 3'),
  ('b4444444-4444-4444-8444-444444444444', 'B perspective day 3');

-- ---------------------------------------------------------------- B while A is draft

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from public.memory_entries
   where id = 'a1111111-1111-4111-8111-111111111111'),
  1,
  'B sees A perspective metadata while A is draft'
);
select is(
  (select count(*)::int from public.entry_bodies
   where entry_id = 'a1111111-1111-4111-8111-111111111111'),
  0,
  'B cannot read A body while A is draft'
);
select is(
  (select count(*)::int from public.entry_bodies
   where entry_id = 'a3333333-3333-4333-8333-333333333333'),
  0,
  'reveal_date does not expose a sealed perspective body before reveal'
);
select throws_ok(
  $$select public.mark_perspective_ready('a1111111-1111-4111-8111-111111111111')$$,
  '42501',
  'not_entry_author',
  'B cannot mark A perspective ready'
);
select throws_ok(
  $$select public.reveal_my_perspective('a1111111-1111-4111-8111-111111111111')$$,
  '42501',
  'not_entry_author',
  'B cannot reveal A perspective early'
);
select throws_ok(
  $$select public.reveal_ready_perspective_pair(
    'a1111111-1111-4111-8111-111111111111'::uuid,
    '11111111-1111-4111-8111-111111111111'::uuid,
    'cccccccc-cccc-4ccc-8ccc-cccccccccccc'::uuid,
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'::uuid
  )$$,
  '42501',
  null::text,
  'authenticated cannot call the internal perspective unlock helper'
);

-- B marks their own perspective ready while A is still draft.
select lives_ok(
  $$select public.mark_perspective_ready('b1111111-1111-4111-8111-111111111111')$$,
  'B marks their own perspective ready'
);
select is(
  (select count(*)::int from public.entry_bodies
   where entry_id = 'a1111111-1111-4111-8111-111111111111'),
  0,
  'B still cannot read A body while A is draft and B is ready'
);
select throws_ok(
  $$update public.entry_bodies
    set body = 'edited while only ready'
    where entry_id = 'b1111111-1111-4111-8111-111111111111'$$,
  '23514',
  'perspective_body_locked',
  'B cannot edit their body while only ready'
);
select throws_ok(
  $$delete from public.entry_bodies
    where entry_id = 'b1111111-1111-4111-8111-111111111111'$$,
  '23514',
  'perspective_body_locked',
  'B cannot delete their body while only ready'
);

-- ---------------------------------------------------------------- A becomes ready: mutual unlock

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select lives_ok(
  $$select public.mark_perspective_ready('a1111111-1111-4111-8111-111111111111')$$,
  'A marks their own perspective ready'
);

reset role;
select is(
  (select count(*)::int from public.memory_entries
   where id in (
     'a1111111-1111-4111-8111-111111111111',
     'b1111111-1111-4111-8111-111111111111'
   )
   and sealed_state = 'revealed'
   and revealed_at is not null),
  2,
  'both ready perspectives are revealed with revealed_at set'
);
select is(
  (select count(*)::int from public.memory_entries
   where id = 'a3333333-3333-4333-8333-333333333333'
     and revealed_at is null
     and sealed_state = 'draft'),
  1,
  'the extra draft perspective is not revealed with the pair'
);

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from public.entry_bodies
   where entry_id = 'a1111111-1111-4111-8111-111111111111'),
  1,
  'B can read A body after both are ready'
);

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from public.entry_bodies
   where entry_id = 'b1111111-1111-4111-8111-111111111111'),
  1,
  'A can read B body after both are ready'
);

select throws_ok(
  $$update public.entry_bodies
    set body = 'edited after ready'
    where entry_id = 'a1111111-1111-4111-8111-111111111111'$$,
  '23514',
  'perspective_body_locked',
  'A cannot edit their perspective body after it is ready'
);
select throws_ok(
  $$delete from public.entry_bodies
    where entry_id = 'a1111111-1111-4111-8111-111111111111'$$,
  '23514',
  'perspective_body_locked',
  'A cannot delete their perspective body after it is ready'
);
select throws_ok(
  $$update public.memory_entries
    set sealed_state = 'draft'
    where id = 'a1111111-1111-4111-8111-111111111111'$$,
  '23514',
  'perspective_state_locked',
  'A cannot move a ready perspective back to draft'
);
select throws_ok(
  $$update public.memory_entries
    set sealed_state = 'ready'
    where id = 'a1111111-1111-4111-8111-111111111111'$$,
  '23514',
  'perspective_state_locked',
  'A cannot move a revealed perspective back to ready'
);
select throws_ok(
  $$update public.memory_entries
    set revealed_at = null
    where id = 'a1111111-1111-4111-8111-111111111111'$$,
  '23514',
  'perspective_state_locked',
  'A cannot clear revealed_at on a revealed perspective'
);
select throws_ok(
  $$update public.memory_entries
    set visibility = 'secret_capsule', reveal_date = current_date
    where id = 'a1111111-1111-4111-8111-111111111111'$$,
  '23514',
  'perspective_state_locked',
  'A cannot switch a revealed perspective to another visibility'
);
select throws_ok(
  $$update public.memory_entries
    set reveal_date = current_date
    where id = 'a1111111-1111-4111-8111-111111111111'$$,
  '23514',
  'perspective_state_locked',
  'A cannot add a reveal_date to a revealed perspective'
);
select throws_ok(
  $$update public.entry_bodies
    set entry_id = '55555555-5555-4555-8555-555555555555'
    where entry_id = 'a1111111-1111-4111-8111-111111111111'$$,
  '23514',
  'perspective_body_locked',
  'A cannot move a locked perspective body to another entry'
);

-- ---------------------------------------------------------------- early reveal of own perspective

select lives_ok(
  $$select public.reveal_my_perspective('a2222222-2222-4222-8222-222222222222')$$,
  'A can reveal their own perspective early'
);

reset role;
select is(
  (select count(*)::int from public.memory_entries
   where id = 'a2222222-2222-4222-8222-222222222222'
     and sealed_state = 'revealed'
     and revealed_at is not null),
  1,
  'early reveal sets revealed_at on the author entry'
);
select is(
  (select count(*)::int from public.memory_entries
   where id = 'b2222222-2222-4222-8222-222222222222'
     and sealed_state = 'draft'
     and revealed_at is null),
  1,
  'early reveal leaves the partner perspective untouched'
);

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from public.entry_bodies
   where entry_id = 'a2222222-2222-4222-8222-222222222222'),
  1,
  'B can read A early-revealed perspective body'
);

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from public.entry_bodies
   where entry_id = 'b2222222-2222-4222-8222-222222222222'),
  0,
  'A cannot read B perspective body before B is ready'
);
select throws_ok(
  $$select public.reveal_my_perspective('b2222222-2222-4222-8222-222222222222')$$,
  '42501',
  'not_entry_author',
  'A cannot reveal B perspective early'
);
select throws_ok(
  $$select public.mark_perspective_ready('55555555-5555-4555-8555-555555555555')$$,
  '22023',
  'not_a_perspective',
  'mark_perspective_ready rejects a non-perspective entry'
);

-- B marks ready after A already revealed early: B's entry unlocks too.
reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select lives_ok(
  $$select public.mark_perspective_ready('b2222222-2222-4222-8222-222222222222')$$,
  'B marks ready after A revealed early'
);

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from public.entry_bodies
   where entry_id = 'b2222222-2222-4222-8222-222222222222'),
  1,
  'A can read B body once B is ready after A early reveal'
);

-- ---------------------------------------------------------------- partner already ready, then early reveal

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select lives_ok(
  $$select public.mark_perspective_ready('a4444444-4444-4444-8444-444444444444')$$,
  'A marks their day 3 perspective ready while B is draft'
);

reset role;
select is(
  (select count(*)::int from public.memory_entries
   where id = 'a4444444-4444-4444-8444-444444444444'
     and sealed_state = 'ready'
     and revealed_at is null),
  1,
  'A day 3 perspective stays unrevealed while B is draft'
);

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select lives_ok(
  $$select public.reveal_my_perspective('b4444444-4444-4444-8444-444444444444')$$,
  'B reveals their perspective early while A is already ready'
);

reset role;
select is(
  (select count(*)::int from public.memory_entries
   where id in (
     'a4444444-4444-4444-8444-444444444444',
     'b4444444-4444-4444-8444-444444444444'
   )
   and sealed_state = 'revealed'
   and revealed_at is not null),
  2,
  'early reveal unlocks an already-ready partner perspective too'
);

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from public.entry_bodies
   where entry_id = 'b4444444-4444-4444-8444-444444444444'),
  1,
  'A can read B body after B early-reveals while A is ready'
);

-- ---------------------------------------------------------------- outsider C cannot reveal

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '33333333-3333-4333-8333-333333333333', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select throws_ok(
  $$select public.reveal_my_perspective('a1111111-1111-4111-8111-111111111111')$$,
  '42501',
  'not_entry_author',
  'outsider cannot reveal a couple perspective'
);

select * from finish();
rollback;
