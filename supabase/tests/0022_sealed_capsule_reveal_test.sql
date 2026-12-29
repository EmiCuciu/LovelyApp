-- Sealed capsule reveal tests for 0022_sealed_capsule_reveal.sql.
-- Run with: supabase test db

create extension if not exists pgtap;

begin;

select plan(7);

insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
values
  ('11111111-1111-4111-8111-111111111111', 'a@example.test', 'authenticated', 'authenticated', '{"display_name":"A"}', '{}', now(), now()),
  ('22222222-2222-4222-8222-222222222222', 'b@example.test', 'authenticated', 'authenticated', '{"display_name":"B"}', '{}', now(), now());

insert into public.couples (id, name, timezone)
values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'Couple', 'Europe/Bucharest');

insert into public.memberships (couple_id, user_id, status)
values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'active'),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '22222222-2222-4222-8222-222222222222', 'active');

insert into public.day_pages (id, couple_id, local_date)
values ('dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', date '2026-01-01');

insert into public.memory_entries (
  id, day_id, couple_id, author_id, kind, visibility, sealed_state, reveal_date
)
values
  ('c1111111-1111-4111-8111-111111111111', 'dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'capsule', 'sealed', null, public.couple_today('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa')),
  ('c2222222-2222-4222-8222-222222222222', 'dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'capsule', 'sealed', null, public.couple_today('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa') + 1),
  ('c3333333-3333-4333-8333-333333333333', 'dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'perspective', 'sealed', 'draft', public.couple_today('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa')),
  ('c4444444-4444-4444-8444-444444444444', 'dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'capsule', 'sealed', null, null);

insert into public.entry_bodies (entry_id, body)
values
  ('c1111111-1111-4111-8111-111111111111', 'Sealed capsule today'),
  ('c2222222-2222-4222-8222-222222222222', 'Sealed capsule tomorrow'),
  ('c3333333-3333-4333-8333-333333333333', 'Sealed perspective'),
  ('c4444444-4444-4444-8444-444444444444', 'Sealed capsule without a date');

set local role authenticated;
set local request.jwt.claims = '{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}';

select is(
  (select count(*)::int from public.memory_entries),
  4,
  'B sees that all sealed entries exist'
);
select is(
  (select body from public.entry_bodies where entry_id = 'c1111111-1111-4111-8111-111111111111'),
  'Sealed capsule today',
  'B reads a sealed capsule on its reveal date'
);
select is_empty(
  $$select 1 from public.entry_bodies where entry_id = 'c2222222-2222-4222-8222-222222222222'$$,
  'B cannot read a sealed capsule before its date'
);
select is_empty(
  $$select 1 from public.entry_bodies where entry_id = 'c3333333-3333-4333-8333-333333333333'$$,
  'a reveal date does not open a sealed perspective'
);
select is_empty(
  $$select 1 from public.entry_bodies where entry_id = 'c4444444-4444-4444-8444-444444444444'$$,
  'a sealed capsule without a date stays locked'
);

set local request.jwt.claims = '{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}';

select is(
  (select count(*)::int from public.entry_bodies),
  4,
  'the author reads every own capsule'
);

reset role;
update public.memory_entries set deleted_at = now()
where id = 'c1111111-1111-4111-8111-111111111111';
set local role authenticated;
set local request.jwt.claims = '{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}';

select is_empty(
  $$select 1 from public.entry_bodies where entry_id = 'c1111111-1111-4111-8111-111111111111'$$,
  'a trashed sealed capsule stays closed to B'
);

select * from finish();
rollback;
