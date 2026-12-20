-- Storage bucket, object path and media attachment policy checks.
-- Run with: supabase test db

create extension if not exists pgtap;

begin;

select plan(38);

create function pg_temp.dml_count(q text) returns int language plpgsql as $f$
declare n int;
begin
  perform set_config('storage.allow_delete_query', 'true', true);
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

select set_config('test.couple_id', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', true);

-- ---------------------------------------------------------------- bucket configuration

select is(
  (select count(*)::int from storage.buckets where id = 'memories'),
  1,
  'the memories bucket exists'
);
select ok(
  (select not public from storage.buckets where id = 'memories'),
  'the memories bucket is private'
);
select is(
  (select file_size_limit from storage.buckets where id = 'memories'),
  10485760::bigint,
  'the memories bucket enforces the 10 MB file limit'
);
select is(
  (select allowed_mime_types from storage.buckets where id = 'memories'),
  array['image/jpeg', 'image/png', 'image/webp', 'image/heic']::text[],
  'the memories bucket allows the four photo MIME types'
);

-- ---------------------------------------------------------------- A uploads media for every visibility level

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

do $$
declare
  v_couple uuid := current_setting('test.couple_id', true)::uuid;
  v_day uuid;
  v_entry uuid;
  v_obj uuid;
  v_path text;
  v_day_path text;
begin
  insert into public.day_pages (couple_id, local_date)
  values (v_couple, current_date)
  returning id into v_day;
  perform set_config('test.day_id', v_day::text, true);

  -- shared entry
  insert into public.memory_entries (day_id, couple_id, author_id, visibility)
  values (v_day, v_couple, auth.uid(), 'shared')
  returning id into v_entry;
  insert into public.entry_bodies (entry_id, body) values (v_entry, 'shared body');
  perform set_config('test.shared_id', v_entry::text, true);
  v_path := v_couple::text || '/' || v_entry::text || '/photo.jpg';
  insert into storage.objects (bucket_id, name, owner_id)
  values ('memories', v_path, auth.uid()::text)
  returning id into v_obj;
  perform set_config('test.object_shared_id', v_obj::text, true);
  insert into public.media_attachments (couple_id, day_id, entry_id, owner_id, storage_path)
  values (v_couple, v_day, v_entry, auth.uid(), v_path);

  -- thumbnail attached to the shared entry (its own media row points at it)
  v_path := v_couple::text || '/' || v_entry::text || '/thumb.jpg';
  insert into storage.objects (bucket_id, name, owner_id)
  values ('memories', v_path, auth.uid()::text)
  returning id into v_obj;
  perform set_config('test.object_thumb_id', v_obj::text, true);
  insert into public.media_attachments (
    couple_id, day_id, entry_id, owner_id, storage_path, thumb_path
  )
  values (
    v_couple,
    v_day,
    v_entry,
    auth.uid(),
    v_couple::text || '/' || v_entry::text || '/photo2.jpg',
    v_path
  );

  -- private entry
  insert into public.memory_entries (day_id, couple_id, author_id, visibility)
  values (v_day, v_couple, auth.uid(), 'private')
  returning id into v_entry;
  insert into public.entry_bodies (entry_id, body) values (v_entry, 'private body');
  perform set_config('test.private_id', v_entry::text, true);
  v_path := v_couple::text || '/' || v_entry::text || '/photo.jpg';
  insert into storage.objects (bucket_id, name, owner_id)
  values ('memories', v_path, auth.uid()::text)
  returning id into v_obj;
  perform set_config('test.object_private_id', v_obj::text, true);
  insert into public.media_attachments (couple_id, day_id, entry_id, owner_id, storage_path)
  values (v_couple, v_day, v_entry, auth.uid(), v_path);

  -- sealed entry
  insert into public.memory_entries (
    day_id, couple_id, author_id, visibility, sealed_state
  )
  values (v_day, v_couple, auth.uid(), 'sealed', 'draft')
  returning id into v_entry;
  insert into public.entry_bodies (entry_id, body) values (v_entry, 'sealed body');
  perform set_config('test.sealed_id', v_entry::text, true);
  v_path := v_couple::text || '/' || v_entry::text || '/photo.jpg';
  insert into storage.objects (bucket_id, name, owner_id)
  values ('memories', v_path, auth.uid()::text)
  returning id into v_obj;
  perform set_config('test.object_sealed_id', v_obj::text, true);
  insert into public.media_attachments (couple_id, day_id, entry_id, owner_id, storage_path)
  values (v_couple, v_day, v_entry, auth.uid(), v_path);

  -- future secret capsule
  insert into public.memory_entries (
    day_id, couple_id, author_id, visibility, reveal_date
  )
  values (v_day, v_couple, auth.uid(), 'secret_capsule', current_date + 1)
  returning id into v_entry;
  insert into public.entry_bodies (entry_id, body) values (v_entry, 'future capsule body');
  perform set_config('test.future_capsule_id', v_entry::text, true);
  v_path := v_couple::text || '/' || v_entry::text || '/photo.jpg';
  insert into storage.objects (bucket_id, name, owner_id)
  values ('memories', v_path, auth.uid()::text)
  returning id into v_obj;
  perform set_config('test.object_future_id', v_obj::text, true);
  insert into public.media_attachments (couple_id, day_id, entry_id, owner_id, storage_path)
  values (v_couple, v_day, v_entry, auth.uid(), v_path);

  -- secret capsule that reveals today
  insert into public.memory_entries (
    day_id, couple_id, author_id, visibility, reveal_date
  )
  values (v_day, v_couple, auth.uid(), 'secret_capsule', current_date)
  returning id into v_entry;
  insert into public.entry_bodies (entry_id, body) values (v_entry, 'today capsule body');
  perform set_config('test.today_capsule_id', v_entry::text, true);
  v_path := v_couple::text || '/' || v_entry::text || '/photo.jpg';
  insert into storage.objects (bucket_id, name, owner_id)
  values ('memories', v_path, auth.uid()::text)
  returning id into v_obj;
  perform set_config('test.object_today_id', v_obj::text, true);
  insert into public.media_attachments (couple_id, day_id, entry_id, owner_id, storage_path)
  values (v_couple, v_day, v_entry, auth.uid(), v_path);

  -- day-level media (no entry)
  v_day_path := v_couple::text || '/' || v_day::text || '/photo.jpg';
  insert into storage.objects (bucket_id, name, owner_id)
  values ('memories', v_day_path, auth.uid()::text)
  returning id into v_obj;
  perform set_config('test.object_day_id', v_obj::text, true);
  insert into public.media_attachments (couple_id, day_id, entry_id, owner_id, storage_path)
  values (v_couple, v_day, null, auth.uid(), v_day_path);

  -- unattached object at the couple root
  insert into storage.objects (bucket_id, name, owner_id)
  values ('memories', v_couple::text || '/root.jpg', auth.uid()::text)
  returning id into v_obj;
  perform set_config('test.object_root_a_id', v_obj::text, true);
end
$$;

-- ---------------------------------------------------------------- path helpers and A access

select is(
  public.object_couple_id('not-a-uuid/day/test.jpg'),
  null::uuid,
  'object_couple_id returns null for non-UUID paths'
);
select is(
  public.object_couple_id(current_setting('test.couple_id', true) || '/day/test.jpg'),
  current_setting('test.couple_id', true)::uuid,
  'object_couple_id returns the couple id for valid paths'
);
select is(
  public.object_ref_id('not-a-uuid/day/test.jpg'),
  null::uuid,
  'object_ref_id returns null for non-UUID paths'
);
select is(
  public.object_ref_id(
    current_setting('test.couple_id', true) || '/' || current_setting('test.shared_id', true) || '/photo.jpg'
  ),
  current_setting('test.shared_id', true)::uuid,
  'object_ref_id returns the entry id for entry paths'
);
select is(
  public.object_ref_id(current_setting('test.couple_id', true) || '/root.jpg'),
  null::uuid,
  'object_ref_id returns null for couple-root paths'
);
select is(
  (select count(*)::int from storage.objects where bucket_id = 'memories'),
  8,
  'A sees all eight of their own objects'
);
select throws_ok(
  $$insert into storage.objects (bucket_id, name, owner_id)
    values ('memories', 'not-a-uuid/day/test.jpg', auth.uid()::text)$$,
  '42501',
  null::text,
  'a non-UUID object path is rejected by RLS'
);
select throws_ok(
  format(
    $$insert into storage.objects (bucket_id, name, owner_id)
      values ('memories', %L, auth.uid()::text)$$,
    gen_random_uuid()::text || '/day/test.jpg'
  ),
  '42501',
  null::text,
  'an object path in a foreign couple is rejected by RLS'
);

-- ---------------------------------------------------------------- B access and writes

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

do $$
declare
  v_couple uuid := current_setting('test.couple_id', true)::uuid;
  v_obj uuid;
begin
  insert into storage.objects (bucket_id, name, owner_id)
  values ('memories', v_couple::text || '/b_root.jpg', auth.uid()::text)
  returning id into v_obj;
  perform set_config('test.object_b_root_id', v_obj::text, true);

  insert into storage.objects (bucket_id, name, owner_id)
  values (
    'memories',
    v_couple::text || '/' || current_setting('test.shared_id', true) || '/b_photo.jpg',
    auth.uid()::text
  );

  insert into storage.objects (bucket_id, name, owner_id)
  values (
    'memories',
    v_couple::text || '/' || current_setting('test.day_id', true) || '/b_photo.jpg',
    auth.uid()::text
  );
end
$$;

select ok(
  nullif(current_setting('test.object_b_root_id', true), '') is not null,
  'B can upload an object at the couple root'
);
select is(
  (select count(*)::int from storage.objects where bucket_id = 'memories'),
  7,
  'B sees readable media and their own uploads only'
);
select is(
  (select count(*)::int from storage.objects
   where id = current_setting('test.object_shared_id', true)::uuid),
  1,
  'B reads shared media'
);
select is(
  (select count(*)::int from storage.objects
   where id = current_setting('test.object_thumb_id', true)::uuid),
  1,
  'B reads a thumbnail attached to a shared entry'
);
select is(
  (select count(*)::int from storage.objects
   where id = current_setting('test.object_today_id', true)::uuid),
  1,
  'B reads media on a capsule that reveals today'
);
select is(
  (select count(*)::int from storage.objects
   where id = current_setting('test.object_day_id', true)::uuid),
  1,
  'B reads day-level media'
);
select is(
  (select count(*)::int from storage.objects
   where id = current_setting('test.object_private_id', true)::uuid),
  0,
  'B cannot read private media'
);
select is(
  (select count(*)::int from storage.objects
   where id = current_setting('test.object_sealed_id', true)::uuid),
  0,
  'B cannot read sealed media before reveal'
);
select is(
  (select count(*)::int from storage.objects
   where id = current_setting('test.object_future_id', true)::uuid),
  0,
  'B cannot read unrevealed capsule media'
);
select is(
  (select count(*)::int from storage.objects
   where id = current_setting('test.object_root_a_id', true)::uuid),
  0,
  'B cannot read A''s unattached upload'
);
select is(
  (select count(*)::int from public.media_attachments),
  4,
  'B sees only media attached to readable entries or days'
);
select throws_ok(
  format(
    $$insert into storage.objects (bucket_id, name, owner_id)
      values ('memories', %L, auth.uid()::text)$$,
    current_setting('test.couple_id', true) || '/' || current_setting('test.private_id', true) || '/new.jpg'
  ),
  '42501',
  null::text,
  'B cannot write into a private entry folder'
);
select throws_ok(
  format(
    $$insert into storage.objects (bucket_id, name, owner_id)
      values ('memories', %L, auth.uid()::text)$$,
    current_setting('test.couple_id', true) || '/' || current_setting('test.sealed_id', true) || '/new.jpg'
  ),
  '42501',
  null::text,
  'B cannot write into a sealed entry folder'
);
select throws_ok(
  format(
    $$insert into public.media_attachments (couple_id, day_id, owner_id, storage_path)
      values (%L::uuid, %L::uuid, auth.uid(), %L)$$,
    current_setting('test.couple_id', true),
    current_setting('test.day_id', true),
    current_setting('test.couple_id', true) || '/' || current_setting('test.private_id', true) || '/photo.jpg'
  ),
  '42501',
  null::text,
  'B cannot attach a media row to A''s private path as a day row'
);
select throws_ok(
  format(
    $$insert into public.media_attachments (couple_id, entry_id, owner_id, storage_path)
      values (%L::uuid, %L::uuid, auth.uid(), %L)$$,
    current_setting('test.couple_id', true),
    current_setting('test.shared_id', true),
    current_setting('test.couple_id', true) || '/' || current_setting('test.private_id', true) || '/photo.jpg'
  ),
  '42501',
  null::text,
  'B cannot attach a media row to A''s private path as a shared entry row'
);
select throws_ok(
  format(
    $$insert into public.media_attachments (couple_id, entry_id, owner_id, storage_path)
      values (%L::uuid, %L::uuid, auth.uid(), %L)$$,
    current_setting('test.couple_id', true),
    current_setting('test.shared_id', true),
    current_setting('test.couple_id', true) || '/' || current_setting('test.day_id', true) || '/mismatch.jpg'
  ),
  '42501',
  null::text,
  'B cannot attach a media row whose path is in another folder'
);
select is(
  pg_temp.dml_count($q$ delete from storage.objects
      where id = current_setting('test.object_shared_id', true)::uuid $q$),
  0,
  'B cannot delete A''s object'
);
select is(
  pg_temp.dml_count($q$ delete from storage.objects
      where id = current_setting('test.object_b_root_id', true)::uuid $q$),
  1,
  'B deletes their own object'
);

-- ---------------------------------------------------------------- A reveals sealed media and deletes own object

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  pg_temp.dml_count($q$ update public.memory_entries
      set revealed_at = now()
      where id = current_setting('test.sealed_id', true)::uuid $q$),
  1,
  'A reveals the sealed entry'
);
select is(
  pg_temp.dml_count($q$ delete from storage.objects
      where id = current_setting('test.object_shared_id', true)::uuid $q$),
  1,
  'A deletes their own object'
);

-- ---------------------------------------------------------------- B reads sealed media after reveal

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from storage.objects
   where id = current_setting('test.object_sealed_id', true)::uuid),
  1,
  'B reads sealed media after reveal'
);

-- ---------------------------------------------------------------- C sees and writes nothing

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '33333333-3333-4333-8333-333333333333', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from storage.objects),
  0,
  'C sees no storage objects'
);
select is(
  (select count(*)::int from public.media_attachments),
  0,
  'C sees no media rows'
);
select throws_ok(
  format(
    $$insert into storage.objects (bucket_id, name, owner_id)
      values ('memories', %L, auth.uid()::text)$$,
    current_setting('test.couple_id', true) || '/c_test.jpg'
  ),
  '42501',
  null::text,
  'C cannot upload into the couple folder'
);
select is(
  pg_temp.dml_count($q$ delete from storage.objects
      where id = current_setting('test.object_private_id', true)::uuid $q$),
  0,
  'C cannot delete a couple object'
);
select throws_ok(
  format(
    $$insert into public.media_attachments (couple_id, day_id, owner_id, storage_path)
      values (%L::uuid, %L::uuid, auth.uid(), %L)$$,
    current_setting('test.couple_id', true),
    current_setting('test.day_id', true),
    current_setting('test.couple_id', true) || '/' || current_setting('test.day_id', true) || '/c.jpg'
  ),
  '42501',
  null::text,
  'C cannot insert a media row into the couple'
);

select * from finish();
rollback;
