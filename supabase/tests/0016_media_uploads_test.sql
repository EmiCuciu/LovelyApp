create extension if not exists pgtap;

begin;

select plan(22);

insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
values
  ('11111111-1111-4111-8111-111111111111', 'a@example.test', 'authenticated', 'authenticated', '{"display_name":"A"}', '{}', now(), now()),
  ('22222222-2222-4222-8222-222222222222', 'b@example.test', 'authenticated', 'authenticated', '{"display_name":"B"}', '{}', now(), now());

insert into public.couples (id, name, timezone)
values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'Test couple', 'UTC');

insert into public.memberships (couple_id, user_id, status)
values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'active'),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '22222222-2222-4222-8222-222222222222', 'active');

insert into public.day_pages (id, couple_id, local_date)
values ('dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', current_date);

insert into public.memory_entries (id, day_id, couple_id, author_id, visibility)
values
  ('e1111111-1111-4111-8111-111111111111', 'dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'shared'),
  ('e2222222-2222-4222-8222-222222222222', 'dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'private');

create function pg_temp.act_as(p_user text) returns void language sql as $f$
  select set_config(
    'request.jwt.claims',
    json_build_object('sub', p_user, 'role', 'authenticated')::text,
    true
  );
$f$;

create function pg_temp.path(p_owner text, p_media text) returns text language sql as $f$
  select 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/' || p_owner || '/' || p_media || '/display.jpg';
$f$;

create function pg_temp.upload(p_path text) returns void language sql as $f$
  insert into storage.objects (bucket_id, name, owner_id)
  values ('memories', p_path, auth.uid()::text);
$f$;

create function pg_temp.attach(p_media uuid, p_entry uuid, p_path text) returns void language sql as $f$
  insert into public.media_attachments (id, couple_id, entry_id, owner_id, storage_path)
  values (p_media, 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', p_entry, auth.uid(), p_path);
$f$;

select pg_temp.act_as('11111111-1111-4111-8111-111111111111');
set local role authenticated;

select lives_ok(
  $$ select pg_temp.upload(pg_temp.path('11111111-1111-4111-8111-111111111111', 'f1111111-1111-4111-8111-111111111111')) $$,
  'A uploads into their own media folder'
);
select lives_ok(
  $$ select pg_temp.attach('f1111111-1111-4111-8111-111111111111', 'e1111111-1111-4111-8111-111111111111', pg_temp.path('11111111-1111-4111-8111-111111111111', 'f1111111-1111-4111-8111-111111111111')) $$,
  'A attaches the photo to a shared entry'
);
select pg_temp.upload(pg_temp.path('11111111-1111-4111-8111-111111111111', 'f2222222-2222-4222-8222-222222222222'));
select pg_temp.attach('f2222222-2222-4222-8222-222222222222', 'e2222222-2222-4222-8222-222222222222', pg_temp.path('11111111-1111-4111-8111-111111111111', 'f2222222-2222-4222-8222-222222222222'));

select pg_temp.act_as('22222222-2222-4222-8222-222222222222');

select is(
  (select count(*)::int from storage.objects where name = pg_temp.path('11111111-1111-4111-8111-111111111111', 'f1111111-1111-4111-8111-111111111111')),
  1,
  'B reads the shared photo'
);
select is(
  (select count(*)::int from storage.objects where name = pg_temp.path('11111111-1111-4111-8111-111111111111', 'f2222222-2222-4222-8222-222222222222')),
  0,
  'B cannot read the private photo'
);
select throws_ok(
  $$ select pg_temp.upload(pg_temp.path('11111111-1111-4111-8111-111111111111', 'f3333333-3333-4333-8333-333333333333')) $$,
  '42501',
  null::text,
  'B cannot upload into A''s folder'
);
select throws_ok(
  $$ select pg_temp.attach('f2222222-2222-4222-8222-222222222222'::uuid, 'e1111111-1111-4111-8111-111111111111', pg_temp.path('11111111-1111-4111-8111-111111111111', 'f2222222-2222-4222-8222-222222222222')) $$,
  '42501',
  null::text,
  'B cannot attach a row to A''s path'
);

insert into public.memory_entries (id, day_id, couple_id, author_id, visibility)
values ('11111111-1111-4111-8111-111111111111', 'dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', auth.uid(), 'shared');

select throws_ok(
  $$ select pg_temp.upload(pg_temp.path('11111111-1111-4111-8111-111111111111', 'f3333333-3333-4333-8333-333333333333')) $$,
  '42501',
  null::text,
  'an entry named after A does not open A''s folder for uploads'
);
select lives_ok(
  $$ select pg_temp.attach('f4444444-4444-4444-8444-444444444444', '11111111-1111-4111-8111-111111111111', pg_temp.path('11111111-1111-4111-8111-111111111111', 'f2222222-2222-4222-8222-222222222222')) $$,
  'B can write a row in the old convention for their own entry'
);
select is(
  (select count(*)::int from storage.objects where name = pg_temp.path('11111111-1111-4111-8111-111111111111', 'f2222222-2222-4222-8222-222222222222')),
  0,
  'that row does not reveal A''s private photo'
);

select pg_temp.act_as('11111111-1111-4111-8111-111111111111');

select throws_ok(
  $$ select pg_temp.attach('f5555555-5555-4555-8555-555555555555', 'e1111111-1111-4111-8111-111111111111', pg_temp.path('11111111-1111-4111-8111-111111111111', 'f1111111-1111-4111-8111-111111111111')) $$,
  '42501',
  null::text,
  'the media folder must carry the id of its own row'
);

reset role;
select set_config(
  'test.couple_row',
  (select ctid::text from public.couples where id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
  true
);
set local role authenticated;

update public.media_attachments set description = 'lake'
where id = 'f1111111-1111-4111-8111-111111111111';

reset role;
select isnt(
  (select ctid::text from public.couples where id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
  current_setting('test.couple_row', true),
  'a media change signals the couple'
);
set local role authenticated;

select public.purge_entry('e1111111-1111-4111-8111-111111111111');

select is(
  (select count(*)::int from public.media_attachments where entry_id = 'e1111111-1111-4111-8111-111111111111'),
  0,
  'purging an entry drops its media rows'
);

select pg_temp.act_as('22222222-2222-4222-8222-222222222222');

select is(
  (select count(*)::int from storage.objects where name = pg_temp.path('11111111-1111-4111-8111-111111111111', 'f1111111-1111-4111-8111-111111111111')),
  0,
  'B can no longer read a purged photo'
);

reset role;

create function pg_temp.dml_count(q text) returns int language plpgsql as $f$
declare n int;
begin
  perform set_config('storage.allow_delete_query', 'true', true);
  execute q;
  get diagnostics n = row_count;
  return n;
end $f$;
grant execute on function pg_temp.dml_count(text) to public;

create function pg_temp.thumb(p_owner text, p_media text) returns text language sql as $f$
  select 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/' || p_owner || '/' || p_media || '/thumb.jpg';
$f$;

create function pg_temp.seen(p_name text) returns int language sql as $f$
  select count(*)::int from storage.objects where name = p_name;
$f$;

insert into public.memory_entries (id, day_id, couple_id, author_id, visibility, sealed_state, reveal_date)
values
  ('e3333333-3333-4333-8333-333333333333', 'dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'sealed', 'draft', null),
  ('e4444444-4444-4444-8444-444444444444', 'dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'secret_capsule', null, current_date + 30),
  ('e5555555-5555-4555-8555-555555555555', 'dddddddd-dddd-4ddd-8ddd-dddddddddddd', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'shared', null, null);

select pg_temp.act_as('11111111-1111-4111-8111-111111111111');
set local role authenticated;

do $$
declare
  a constant text := '11111111-1111-4111-8111-111111111111';
  p record;
begin
  for p in
    select * from (values
      ('f6666666-6666-4666-8666-666666666666', 'e3333333-3333-4333-8333-333333333333'),
      ('f7777777-7777-4777-8777-777777777777', 'e4444444-4444-4444-8444-444444444444'),
      ('f8888888-8888-4888-8888-888888888888', 'e5555555-5555-4555-8555-555555555555')
    ) as v(media, entry)
  loop
    perform pg_temp.upload(pg_temp.path(a, p.media));
    perform pg_temp.upload(pg_temp.thumb(a, p.media));
    insert into public.media_attachments (id, couple_id, entry_id, owner_id, storage_path, thumb_path)
    values (p.media::uuid, 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', p.entry::uuid, auth.uid(), pg_temp.path(a, p.media), pg_temp.thumb(a, p.media));
  end loop;
end
$$;

select pg_temp.act_as('22222222-2222-4222-8222-222222222222');

select is(pg_temp.seen(pg_temp.path('11111111-1111-4111-8111-111111111111', 'f6666666-6666-4666-8666-666666666666')), 0, 'B cannot read a sealed photo');
select is(pg_temp.seen(pg_temp.thumb('11111111-1111-4111-8111-111111111111', 'f6666666-6666-4666-8666-666666666666')), 0, 'B cannot read a sealed thumbnail');
select is(pg_temp.seen(pg_temp.path('11111111-1111-4111-8111-111111111111', 'f7777777-7777-4777-8777-777777777777')), 0, 'B cannot read a secret capsule photo');
select is(pg_temp.seen(pg_temp.thumb('11111111-1111-4111-8111-111111111111', 'f7777777-7777-4777-8777-777777777777')), 0, 'B cannot read a secret capsule thumbnail');
select is(pg_temp.seen(pg_temp.thumb('11111111-1111-4111-8111-111111111111', 'f8888888-8888-4888-8888-888888888888')), 1, 'B reads a shared thumbnail');
select is(
  pg_temp.dml_count($q$ delete from storage.objects where name = pg_temp.thumb('11111111-1111-4111-8111-111111111111', 'f8888888-8888-4888-8888-888888888888') $q$),
  0,
  'B cannot delete A''s file'
);
select is(
  pg_temp.dml_count($q$ delete from public.media_attachments where id = 'f8888888-8888-4888-8888-888888888888' $q$),
  0,
  'B cannot delete A''s photo row'
);

select pg_temp.act_as('11111111-1111-4111-8111-111111111111');
update public.memory_entries set revealed_at = now() where id = 'e3333333-3333-4333-8333-333333333333';

select is(
  pg_temp.dml_count($q$ delete from storage.objects where name = pg_temp.thumb('11111111-1111-4111-8111-111111111111', 'f8888888-8888-4888-8888-888888888888') $q$),
  1,
  'A deletes their own file'
);

select pg_temp.act_as('22222222-2222-4222-8222-222222222222');

select is(pg_temp.seen(pg_temp.thumb('11111111-1111-4111-8111-111111111111', 'f6666666-6666-4666-8666-666666666666')), 1, 'B reads the sealed thumbnail after the reveal');

select * from finish();
rollback;
