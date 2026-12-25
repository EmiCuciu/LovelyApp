create extension if not exists pgtap;

begin;

select plan(11);

delete from vault.secrets where name in ('storage_api_url', 'storage_service_key');

insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
values ('11111111-1111-4111-8111-111111111119', 'a19@example.test', 'authenticated', 'authenticated', '{"display_name":"A"}', '{}', now(), now());

insert into public.couples (id, name, timezone)
values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa19', 'Test couple', 'UTC');

insert into public.memberships (couple_id, user_id, status)
values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa19', '11111111-1111-4111-8111-111111111119', 'active');

insert into public.day_pages (id, couple_id, local_date)
values ('dddddddd-dddd-4ddd-8ddd-dddddddddd19', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa19', current_date);

insert into public.memory_entries (id, day_id, couple_id, author_id, visibility, deleted_at)
select id::uuid, 'dddddddd-dddd-4ddd-8ddd-dddddddddd19', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa19',
  '11111111-1111-4111-8111-111111111119', visibility::public.entry_visibility, deleted_at
from (values
  ('e1111111-1111-4111-8111-111111111119', 'private', now() - interval '31 days'),
  ('e2222222-2222-4222-8222-222222222219', 'shared', now() - interval '29 days'),
  ('e3333333-3333-4333-8333-333333333319', 'shared', null)
) as t(id, visibility, deleted_at);

insert into public.entry_bodies (entry_id, body, title)
select id, 'body', 'title' from public.memory_entries
where couple_id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa19';

insert into public.milestones (id, couple_id, title, local_date, deleted_at)
values
  ('f1111111-1111-4111-8111-111111111119', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa19', 'old', current_date, now() - interval '31 days'),
  ('f2222222-2222-4222-8222-222222222219', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa19', 'recent', current_date, now() - interval '29 days'),
  ('e3333333-3333-4333-8333-333333333319', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa19', 'unmarked', current_date, now() - interval '31 days');

insert into storage.objects (bucket_id, name, created_at)
values
  ('memories', 'test19/purged', now() - interval '40 days'),
  ('memories', 'test19/kept', now() - interval '40 days'),
  ('memories', 'test19/avatar', now() - interval '40 days'),
  ('memories', 'test19/fresh', now());

update public.profiles set avatar_path = 'test19/avatar'
where id = '11111111-1111-4111-8111-111111111119';

insert into public.media_attachments (couple_id, entry_id, owner_id, storage_path)
values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa19', 'e1111111-1111-4111-8111-111111111119', '11111111-1111-4111-8111-111111111119', 'test19/purged'),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa19', 'e2222222-2222-4222-8222-222222222219', '11111111-1111-4111-8111-111111111119', 'test19/kept');

select public.purge_expired_trash();

select results_eq(
  $$ select id::text from public.memory_entries
     where couple_id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa19' and purged_at is not null $$,
  array['e1111111-1111-4111-8111-111111111119'],
  'only the entry trashed over 30 days ago is purged'
);
select results_eq(
  $$ select entry_id::text from public.entry_bodies
     where entry_id in (select id from public.memory_entries where couple_id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa19')
     order by 1 $$,
  array['e2222222-2222-4222-8222-222222222219', 'e3333333-3333-4333-8333-333333333319'],
  'recently trashed and live entries keep their text'
);
select results_eq(
  $$ select id::text from public.milestones
     where couple_id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa19' and purged_at is not null $$,
  array['f1111111-1111-4111-8111-111111111119'],
  'only the expired standalone milestone is purged, not one hidden without being trashed'
);
select is(
  (select count(*)::int from public.media_attachments where storage_path like 'test19/%'),
  1,
  'purging drops only the purged media rows'
);

select public.remove_orphan_media_objects();
select is(
  (select count(*)::int from net.http_request_queue where url like 'http://storage.test%'),
  0,
  'nothing is requested without configuration'
);

select vault.create_secret('http://storage.test/', 'storage_api_url');
select vault.create_secret('test-key', 'storage_service_key');
select public.remove_orphan_media_objects();

select is(
  (select url from net.http_request_queue where url like 'http://storage.test%'),
  'http://storage.test/storage/v1/object/memories',
  'the Storage API is called'
);
select is(
  (select convert_from(body, 'UTF8')::jsonb -> 'prefixes' from net.http_request_queue where url like 'http://storage.test%'),
  '["test19/purged"]'::jsonb,
  'referenced, avatar and fresh objects are never removed'
);

select ok(
  not has_function_privilege('authenticated', 'public.purge_expired_trash()', 'execute'),
  'members cannot run the purge job'
);
select ok(
  not has_function_privilege('authenticated', 'public.remove_orphan_media_objects(interval, integer)', 'execute'),
  'members cannot run the cleanup job'
);
select is(
  (select count(*)::int from cron.job where jobname = 'purge-expired-trash' and command like '%purge_expired_trash%'),
  1,
  'the purge is scheduled'
);
select is(
  (select count(*)::int from cron.job where jobname = 'remove-orphan-media' and command like '%remove_orphan_media_objects%'),
  1,
  'the cleanup is scheduled'
);

select * from finish();
rollback;
