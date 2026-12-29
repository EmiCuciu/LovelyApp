create extension if not exists pgtap;

begin;

select plan(29);

insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
select id::uuid, email, 'authenticated', 'authenticated',
  jsonb_build_object('display_name', email, 'locale', 'ro'), '{}', now(), now()
from (values
  ('a0000000-0000-4000-8000-000000000020', 'a20@example.test'),
  ('b0000000-0000-4000-8000-000000000020', 'b20@example.test'),
  ('c0000000-0000-4000-8000-000000000020', 'c20@example.test'),
  ('d0000000-0000-4000-8000-000000000020', 'd20@example.test')
) as t(id, email);

insert into public.couples (id, name, timezone)
values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20', 'Two', 'UTC'),
  ('cccccccc-cccc-4ccc-8ccc-cccccccccc20', 'Solo', 'UTC');

insert into public.memberships (couple_id, user_id, status)
values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20', 'a0000000-0000-4000-8000-000000000020', 'active'),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20', 'b0000000-0000-4000-8000-000000000020', 'active'),
  ('cccccccc-cccc-4ccc-8ccc-cccccccccc20', 'c0000000-0000-4000-8000-000000000020', 'active');

insert into public.day_pages (id, couple_id, local_date)
values
  ('dddddddd-dddd-4ddd-8ddd-dddddddddd20', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20', current_date),
  ('dddddddd-dddd-4ddd-8ddd-dddddddddd21', 'cccccccc-cccc-4ccc-8ccc-cccccccccc20', current_date);

insert into public.memory_entries (id, day_id, couple_id, author_id, kind, visibility, sealed_state, revealed_at, reveal_date, deleted_at)
select ('e0000000-0000-4000-8000-0000000020' || suffix)::uuid,
  'dddddddd-dddd-4ddd-8ddd-dddddddddd20', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20', (author || '0000000-0000-4000-8000-000000000020')::uuid,
  kind::public.entry_kind, visibility::public.entry_visibility,
  sealed::public.sealed_state, revealed, reveal, deleted
from (values
  ('01', 'a', 'memory', 'shared', null, null::timestamptz, null::date, null::timestamptz),
  ('02', 'a', 'memory', 'private', null, null, null, null),
  ('03', 'a', 'perspective', 'sealed', 'revealed', now(), null, null),
  ('04', 'a', 'capsule', 'secret_capsule', null, null, current_date + 30, null),
  ('05', 'a', 'memory', 'shared', null, null, null, now()),
  ('06', 'b', 'memory', 'private', null, null, null, null),
  ('07', 'b', 'memory', 'shared', null, null, null, null)
) as t(suffix, author, kind, visibility, sealed, revealed, reveal, deleted);

insert into public.memory_entries (id, day_id, couple_id, author_id)
values ('e0000000-0000-4000-8000-000000002008', 'dddddddd-dddd-4ddd-8ddd-dddddddddd21', 'cccccccc-cccc-4ccc-8ccc-cccccccccc20', 'c0000000-0000-4000-8000-000000000020');

insert into public.entry_bodies (entry_id, body)
select id, 'body' from public.memory_entries
where couple_id in ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20', 'cccccccc-cccc-4ccc-8ccc-cccccccccc20');

insert into public.milestones (id, couple_id, title, local_date)
values ('f0000000-0000-4000-8000-000000000020', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20', 'Ours', current_date);

insert into public.comments (entry_id, couple_id, author_id, body)
values
  ('e0000000-0000-4000-8000-000000002007', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20', 'a0000000-0000-4000-8000-000000000020', 'from a'),
  ('e0000000-0000-4000-8000-000000002001', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20', 'b0000000-0000-4000-8000-000000000020', 'from b');

insert into public.reactions (entry_id, couple_id, author_id, reaction_type)
values ('e0000000-0000-4000-8000-000000002007', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20', 'a0000000-0000-4000-8000-000000000020', 'heart');

insert into storage.objects (bucket_id, name, owner_id)
select 'memories', name, (owner || '0000000-0000-4000-8000-000000000020')
from (values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20/a0000000-0000-4000-8000-000000000020/shared', 'a'),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20/a0000000-0000-4000-8000-000000000020/private', 'a'),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20/a0000000-0000-4000-8000-000000000020/on-partner', 'a'),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20/a0000000-0000-4000-8000-000000000020/no-row', 'a'),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20/b0000000-0000-4000-8000-000000000020/partner', 'b'),
  ('cccccccc-cccc-4ccc-8ccc-cccccccccc20/c0000000-0000-4000-8000-000000000020/solo', 'c')
) as t(name, owner);

insert into public.media_attachments (couple_id, entry_id, owner_id, storage_path)
select couple::uuid, ('e0000000-0000-4000-8000-0000000020' || entry)::uuid,
  (owner || '0000000-0000-4000-8000-000000000020')::uuid,
  couple || '/' || owner || '0000000-0000-4000-8000-000000000020/' || name
from (values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20', '01', 'a', 'shared'),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20', '02', 'a', 'private'),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20', '07', 'a', 'on-partner'),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20', '03', 'b', 'partner'),
  ('cccccccc-cccc-4ccc-8ccc-cccccccccc20', '08', 'c', 'solo')
) as t(couple, entry, owner, name);

select ok(
  not has_function_privilege(r, 'public.delete_account_data(uuid)', 'execute')
  and not has_function_privilege(r, 'public.account_deletion_objects(uuid)', 'execute'),
  r || ' cannot run account deletion'
) from unnest(array['anon', 'authenticated']) r;

select ok(
  has_function_privilege('service_role', 'public.delete_account_data(uuid)', 'execute')
  and has_function_privilege('service_role', 'public.account_deletion_objects(uuid)', 'execute'),
  'service_role can run account deletion'
);

select set_config('request.jwt.claims', '{"sub":"a0000000-0000-4000-8000-000000000020","role":"authenticated"}', true);
set local role authenticated;

select throws_ok(
  $$ select public.delete_account_data('b0000000-0000-4000-8000-000000000020') $$,
  '42501', null, 'a member cannot delete anyone'
);

select throws_ok(
  $$ update public.profiles set deleted_at = now() where id = 'a0000000-0000-4000-8000-000000000020' $$,
  '42501', null, 'a member cannot mark a profile as deleted'
);

reset role;
set local role service_role;

select throws_ok(
  $$ select public.delete_account_data(null) $$,
  '22023', null, 'a missing user is refused'
);

select lives_ok(
  $$ select public.delete_account_data('a0000000-0000-4000-8000-000000000020') $$,
  'account data is deleted, including a revealed perspective'
);

select is(
  public.account_deletion_objects('a0000000-0000-4000-8000-000000000020'),
  array[
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20/a0000000-0000-4000-8000-000000000020/no-row',
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20/a0000000-0000-4000-8000-000000000020/on-partner',
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20/a0000000-0000-4000-8000-000000000020/private'
  ],
  'only the own files that no kept shared entry uses are listed'
);

select lives_ok(
  $$ select public.delete_account_data('a0000000-0000-4000-8000-000000000020') $$,
  'deleting again is safe'
);

reset role;

select results_eq(
  $$ select id::text from public.memory_entries where couple_id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20' order by id $$,
  array[
    'e0000000-0000-4000-8000-000000002001',
    'e0000000-0000-4000-8000-000000002006',
    'e0000000-0000-4000-8000-000000002007'
  ],
  'the live shared entry and every partner entry stay'
);

select is(
  (select count(*)::int from public.entry_bodies where entry_id::text like 'e0000000-0000-4000-8000-0000000020%' and entry_id <> 'e0000000-0000-4000-8000-000000002008'),
  3, 'only the bodies of kept entries stay'
);

select results_eq(
  $$ select split_part(storage_path, '/', 3) from public.media_attachments where couple_id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20' order by 1 $$,
  array['partner', 'shared'],
  'the shared photo and the partner photo stay'
);

select ok(
  (select entry_id is null and day_id = 'dddddddd-dddd-4ddd-8ddd-dddddddddd20'
   from public.media_attachments where owner_id = 'b0000000-0000-4000-8000-000000000020'),
  'the partner photo on a removed entry moves to the day'
);

select results_eq(
  $$ select body from public.comments where couple_id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20' $$,
  array['from b'], 'only the partner comment stays'
);

select is(
  (select count(*)::int from public.reactions where author_id = 'a0000000-0000-4000-8000-000000000020'),
  0, 'own reactions are removed'
);

select is(
  (select status::text from public.memberships where user_id = 'a0000000-0000-4000-8000-000000000020'),
  'left', 'the membership is marked left'
);

select ok(
  (select display_name = '' and avatar_path is null and locale = 'en' and deleted_at is not null
   from public.profiles where id = 'a0000000-0000-4000-8000-000000000020'),
  'the profile is anonymised'
);

select is(
  (select count(*)::int from public.milestones where id = 'f0000000-0000-4000-8000-000000000020'),
  1, 'the shared milestone stays'
);

delete from auth.users where id = 'a0000000-0000-4000-8000-000000000020';

select is(
  (select count(*)::int from public.profiles where id = 'a0000000-0000-4000-8000-000000000020'),
  1, 'the anonymised profile survives the auth deletion'
);

select is(
  (select count(*)::int from public.memory_entries where id = 'e0000000-0000-4000-8000-000000002001'),
  1, 'the kept shared entry survives the auth deletion'
);

select set_config('request.jwt.claims', '{"sub":"b0000000-0000-4000-8000-000000000020","role":"authenticated"}', true);
set local role authenticated;

select results_eq(
  $$ select display_name from public.profiles where id = 'a0000000-0000-4000-8000-000000000020' $$,
  array[''], 'the partner sees the anonymised profile'
);

select is(
  (select body from public.entry_bodies where entry_id = 'e0000000-0000-4000-8000-000000002001'),
  'body', 'the partner still reads the kept shared entry'
);

reset role;
select set_config('request.jwt.claims', '{"sub":"c0000000-0000-4000-8000-000000000020","role":"authenticated"}', true);
set local role authenticated;

select is_empty(
  $$ select 1 from public.profiles where id = 'a0000000-0000-4000-8000-000000000020' $$,
  'an outsider does not see the anonymised profile'
);

reset role;
set local role service_role;
select public.delete_account_data('c0000000-0000-4000-8000-000000000020');

select is(
  public.account_deletion_objects('c0000000-0000-4000-8000-000000000020'),
  array['cccccccc-cccc-4ccc-8ccc-cccccccccc20/c0000000-0000-4000-8000-000000000020/solo'],
  'a solo account loses every file'
);

reset role;

select is_empty(
  $$ select 1 from public.couples where id = 'cccccccc-cccc-4ccc-8ccc-cccccccccc20'
     union all select 1 from public.profiles where id = 'c0000000-0000-4000-8000-000000000020'
     union all select 1 from public.memory_entries where author_id = 'c0000000-0000-4000-8000-000000000020' $$,
  'a solo space leaves no rows behind'
);

delete from auth.users where id = 'd0000000-0000-4000-8000-000000000020';

select is_empty(
  $$ select 1 from public.profiles where id = 'd0000000-0000-4000-8000-000000000020' $$,
  'removing an auth user directly still removes the profile'
);

set local role service_role;
select public.delete_account_data('b0000000-0000-4000-8000-000000000020');
reset role;

select is_empty(
  $$ select 1 from public.couples where id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20' $$,
  'the space goes when its last account is deleted'
);

select is_empty(
  $$ select 1 from public.profiles
     where id in ('a0000000-0000-4000-8000-000000000020', 'b0000000-0000-4000-8000-000000000020') $$,
  'no profile is left behind'
);

select is_empty(
  $$ select 1 from public.media_attachments where couple_id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa20' $$,
  'no photo row is left behind'
);

select * from finish();

rollback;
