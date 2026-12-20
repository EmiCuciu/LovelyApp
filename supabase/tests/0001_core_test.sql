-- Local-only regression test for 0001_core.sql.
-- Run against a fresh disposable Postgres database with:
--   psql -v ON_ERROR_STOP=1 -f supabase/tests/0001_core_test.sql
--
-- This file stubs the Supabase schemas (auth, storage, extensions, roles) so
-- the migration can be applied and exercised locally. It never touches a
-- real Supabase project. Everything after setup runs in one transaction that
-- is rolled back at the end.

\set ON_ERROR_STOP on

-- ---------------------------------------------------------------- Supabase stubs

create schema if not exists extensions;

do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'anon') then
    create role anon nologin;
  end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then
    create role authenticated nologin;
  end if;
end
$$;

create schema if not exists auth;
grant usage on schema auth to authenticated, anon;

create table auth.users (
  id uuid primary key,
  raw_user_meta_data jsonb not null default '{}'::jsonb
);

create or replace function auth.uid()
returns uuid
language sql
stable
as $$
  select coalesce(
    nullif(current_setting('request.jwt.claim.sub', true), ''),
    nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub'
  )::uuid;
$$;
grant execute on function auth.uid() to authenticated, anon;

create schema if not exists storage;
grant usage on schema storage to authenticated, anon;

create table storage.buckets (
  id text primary key,
  name text not null,
  public boolean default false,
  file_size_limit bigint,
  allowed_mime_types text[]
);

-- Supabase storage.objects.owner_id is text in the TEST project.
create table storage.objects (
  id uuid primary key default gen_random_uuid(),
  bucket_id text references storage.buckets (id),
  name text,
  owner_id text,
  owner uuid,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);
alter table storage.objects enable row level security;
grant select, insert, update, delete on storage.buckets to authenticated, anon;
grant select, insert, update, delete on storage.objects to authenticated, anon;

create or replace function storage.foldername(name text)
returns text[]
language sql
immutable
as $$
  select (string_to_array(name, '/'))[1:array_length(string_to_array(name, '/'), 1) - 1];
$$;
grant execute on function storage.foldername(text) to authenticated, anon;

grant usage on schema public to authenticated, anon;

-- Pre-create a misconfigured bucket to verify the migration corrects all
-- bucket settings on conflict.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('memories', 'memories', true, 1, array['image/gif']);

-- ---------------------------------------------------------------- migration

\ir ../migrations/0001_core.sql

-- Supabase grants table privileges by default in public; RLS is the boundary.
grant select, insert, update, delete on all tables in schema public to authenticated, anon;

-- ---------------------------------------------------------------- test helpers

create schema tests;
grant usage on schema tests to authenticated;

create function tests.assert_true(p_ok boolean, p_msg text)
returns void
language plpgsql
as $$
begin
  if p_ok is distinct from true then
    raise exception 'ASSERT FAILED: %', p_msg;
  end if;
end
$$;

create function tests.assert_count(p_actual bigint, p_expected bigint, p_msg text)
returns void
language plpgsql
as $$
begin
  if p_actual is distinct from p_expected then
    raise exception 'ASSERT FAILED: % (expected %, got %)', p_msg, p_expected, p_actual;
  end if;
end
$$;

create function tests.expect_error(p_sql text, p_state text)
returns void
language plpgsql
as $$
begin
  begin
    execute p_sql;
  exception when others then
    if sqlstate = p_state then
      return;
    end if;
    raise exception 'ASSERT FAILED: expected SQLSTATE % but got % (%) for: %',
      p_state, sqlstate, sqlerrm, p_sql;
  end;
  raise exception 'ASSERT FAILED: expected SQLSTATE % but statement succeeded: %',
    p_state, p_sql;
end
$$;

grant execute on all functions in schema tests to authenticated;

-- ---------------------------------------------------------------- fixtures

\set user_a 11111111-1111-4111-8111-111111111111
\set user_b 22222222-2222-4222-8222-222222222222
\set user_c 33333333-3333-4333-8333-333333333333

insert into auth.users (id, raw_user_meta_data) values
  (:'user_a', '{"display_name":"A"}'),
  (:'user_b', '{"display_name":"B"}'),
  (:'user_c', '{"display_name":"C"}');

begin;

select set_config('test.user_b', :'user_b', true);

-- A couple with no members, used to verify the missing insert policy on
-- memberships without hitting the two-member-limit trigger first.
insert into public.couples (name) values ('Empty couple');
select set_config(
  'test.empty_couple_id',
  (select id::text from public.couples where name = 'Empty couple'),
  true
);

-- Bucket is private and accepts only the four photo MIME types.
do $$
begin
  perform tests.assert_count(
    (select count(*) from storage.buckets where id = 'memories'),
    1,
    'memories bucket exists'
  );
  perform tests.assert_true(
    (select not public from storage.buckets where id = 'memories'),
    'memories bucket is private'
  );
  perform tests.assert_true(
    (select file_size_limit = 10485760 from storage.buckets where id = 'memories'),
    'memories bucket enforces the 10 MB file limit'
  );
  perform tests.assert_true(
    (select allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp', 'image/heic']
       from storage.buckets where id = 'memories'),
    'memories bucket allowed_mime_types has all four photo types'
  );
end
$$;

-- ---------------------------------------------------------------- A creates a couple and invite

select set_config('request.jwt.claims', json_build_object('sub', :'user_a', 'role', 'authenticated')::text, true);
set local role authenticated;

do $$
declare
  v_couple uuid;
  v_code text;
begin
  v_couple := public.create_couple('Varvara & Emi');
  perform tests.assert_true(v_couple is not null, 'A creates a couple');
  perform set_config('test.couple_id', v_couple::text, true);

  v_code := public.create_invite(v_couple);
  perform tests.assert_true(v_code is not null and length(v_code) > 0, 'A creates an invite code');
  perform set_config('test.invite_code', v_code, true);

  perform tests.expect_error(
    format('select public.create_couple(%L)', 'Second couple'),
    '23505'
  );
  perform tests.assert_count((select count(*) from public.invites), 1, 'A sees their one invite');
end
$$;

-- ---------------------------------------------------------------- B joins with the invite

reset role;
select set_config('request.jwt.claims', json_build_object('sub', :'user_b', 'role', 'authenticated')::text, true);
set local role authenticated;

do $$
declare
  v_couple uuid := current_setting('test.couple_id')::uuid;
  v_code text := current_setting('test.invite_code');
  v_joined uuid;
begin
  v_joined := public.accept_invite(v_code);
  perform tests.assert_true(v_joined = v_couple, 'B joins the same couple');

  perform tests.expect_error(
    format('select public.accept_invite(%L)', v_code),
    '23505'
  );
  perform tests.expect_error(
    format('select public.create_invite(%L::uuid)', v_couple),
    '23514'
  );
  perform tests.assert_count((select count(*) from public.couples), 1, 'B sees the couple');
  perform tests.assert_count((select count(*) from public.memberships), 2, 'B sees both members');
end
$$;

-- ---------------------------------------------------------------- A writes all visibility levels

reset role;
select set_config('request.jwt.claims', json_build_object('sub', :'user_a', 'role', 'authenticated')::text, true);
set local role authenticated;

do $$
declare
  v_couple uuid := current_setting('test.couple_id')::uuid;
  v_day uuid;
  v_entry uuid;
  v_entries uuid[];
  v_keys text[];
  v_i integer;
  v_path text;
  v_storage_id uuid;
begin
  insert into public.day_pages (couple_id, local_date)
  values (v_couple, current_date)
  returning id into v_day;
  perform set_config('test.day_id', v_day::text, true);

  insert into public.memory_entries (day_id, couple_id, author_id, visibility)
  values (v_day, v_couple, auth.uid(), 'shared')
  returning id into v_entry;
  insert into public.entry_bodies (entry_id, body) values (v_entry, 'shared body');
  perform set_config('test.shared_id', v_entry::text, true);

  insert into public.memory_entries (day_id, couple_id, author_id, visibility)
  values (v_day, v_couple, auth.uid(), 'private')
  returning id into v_entry;
  insert into public.entry_bodies (entry_id, body) values (v_entry, 'private body');
  perform set_config('test.private_id', v_entry::text, true);

  insert into public.memory_entries (day_id, couple_id, author_id, visibility, sealed_state)
  values (v_day, v_couple, auth.uid(), 'sealed', 'draft')
  returning id into v_entry;
  insert into public.entry_bodies (entry_id, body) values (v_entry, 'sealed body');
  perform set_config('test.sealed_id', v_entry::text, true);

  insert into public.memory_entries (day_id, couple_id, author_id, visibility, reveal_date)
  values (v_day, v_couple, auth.uid(), 'secret_capsule', current_date + 1)
  returning id into v_entry;
  insert into public.entry_bodies (entry_id, body) values (v_entry, 'future capsule body');
  perform set_config('test.future_capsule_id', v_entry::text, true);

  insert into public.memory_entries (day_id, couple_id, author_id, visibility, reveal_date)
  values (v_day, v_couple, auth.uid(), 'secret_capsule', current_date)
  returning id into v_entry;
  insert into public.entry_bodies (entry_id, body) values (v_entry, 'today capsule body');
  perform set_config('test.today_capsule_id', v_entry::text, true);

  -- Attach one storage object and media row to each entry visibility level.
  v_entries := array[
    current_setting('test.shared_id')::uuid,
    current_setting('test.private_id')::uuid,
    current_setting('test.sealed_id')::uuid,
    current_setting('test.future_capsule_id')::uuid,
    current_setting('test.today_capsule_id')::uuid
  ];
  v_keys := array['shared', 'private', 'sealed', 'future', 'today'];
  for v_i in 1..array_length(v_entries, 1) loop
    v_path := v_couple::text || '/' || v_entries[v_i]::text || '/photo.jpg';
    insert into storage.objects (bucket_id, name, owner_id)
    values ('memories', v_path, auth.uid()::text)
    returning id into v_storage_id;
    insert into public.media_attachments (couple_id, day_id, entry_id, owner_id, storage_path)
    values (v_couple, v_day, v_entries[v_i], auth.uid(), v_path);
    perform set_config('test.object_' || v_keys[v_i] || '_id', v_storage_id::text, true);
  end loop;

  -- Non-UUID and foreign-UUID paths are rejected by RLS, not by a cast error.
  perform tests.expect_error(
    $sql$insert into storage.objects (bucket_id, name, owner_id)
       values ('memories', 'not-a-uuid/day/test.jpg', auth.uid()::text)$sql$,
    '42501'
  );
  perform tests.expect_error(
    format(
      $sql$insert into storage.objects (bucket_id, name, owner_id)
         values ('memories', %L, auth.uid()::text)$sql$,
      gen_random_uuid()::text || '/day/test.jpg'
    ),
    '42501'
  );
  perform tests.assert_true(
    public.object_couple_id('not-a-uuid/day/test.jpg') is null,
    'object_couple_id returns null for non-UUID paths'
  );
  perform tests.assert_true(
    public.object_couple_id(v_couple::text || '/day/test.jpg') = v_couple,
    'object_couple_id returns the couple id for valid paths'
  );
end
$$;

-- ---------------------------------------------------------------- B visibility and ownership

reset role;
select set_config('request.jwt.claims', json_build_object('sub', :'user_b', 'role', 'authenticated')::text, true);
set local role authenticated;

do $$
declare
  v_shared uuid := current_setting('test.shared_id')::uuid;
  v_private uuid := current_setting('test.private_id')::uuid;
  v_sealed uuid := current_setting('test.sealed_id')::uuid;
  v_future uuid := current_setting('test.future_capsule_id')::uuid;
  v_today uuid := current_setting('test.today_capsule_id')::uuid;
  v_other_couple uuid := gen_random_uuid();
  v_rows integer;
  v_obj uuid;
begin
  perform tests.assert_count(
    (select count(*) from public.memory_entries where id = v_shared), 1, 'B sees shared entry');
  perform tests.assert_count(
    (select count(*) from public.entry_bodies where entry_id = v_shared), 1, 'B sees shared body');

  perform tests.assert_count(
    (select count(*) from public.memory_entries where id = v_private), 0, 'B does not see private entry');
  perform tests.assert_count(
    (select count(*) from public.entry_bodies where entry_id = v_private), 0, 'B does not see private body');

  perform tests.assert_count(
    (select count(*) from public.memory_entries where id = v_sealed), 1, 'B sees sealed entry metadata');
  perform tests.assert_count(
    (select count(*) from public.entry_bodies where entry_id = v_sealed), 0, 'B does not see sealed body');

  perform tests.assert_count(
    (select count(*) from public.memory_entries where id = v_future), 0, 'B does not see future capsule');
  perform tests.assert_count(
    (select count(*) from public.entry_bodies where entry_id = v_future), 0, 'B does not see future capsule body');

  perform tests.assert_count(
    (select count(*) from public.memory_entries where id = v_today), 1, 'B sees today capsule');
  perform tests.assert_count(
    (select count(*) from public.entry_bodies where entry_id = v_today), 1, 'B sees today capsule body');

  -- Media rows and storage objects follow the same entry visibility.
  perform tests.assert_count(
    (select count(*) from public.media_attachments where entry_id = v_shared), 1, 'B sees shared media');
  perform tests.assert_count(
    (select count(*) from public.media_attachments where entry_id = v_private), 0, 'B does not see private media');
  perform tests.assert_count(
    (select count(*) from public.media_attachments where entry_id = v_sealed), 0, 'B does not see sealed media');
  perform tests.assert_count(
    (select count(*) from public.media_attachments where entry_id = v_future), 0, 'B does not see future capsule media');
  perform tests.assert_count(
    (select count(*) from public.media_attachments where entry_id = v_today), 1, 'B sees today capsule media');

  perform tests.assert_count(
    (select count(*) from storage.objects where id = current_setting('test.object_shared_id')::uuid),
    1, 'B reads shared storage media');
  perform tests.assert_count(
    (select count(*) from storage.objects where id = current_setting('test.object_private_id')::uuid),
    0, 'B cannot read private storage media');
  perform tests.assert_count(
    (select count(*) from storage.objects where id = current_setting('test.object_sealed_id')::uuid),
    0, 'B cannot read sealed storage media');
  perform tests.assert_count(
    (select count(*) from storage.objects where id = current_setting('test.object_future_id')::uuid),
    0, 'B cannot read unrevealed capsule storage media');
  perform tests.assert_count(
    (select count(*) from storage.objects where id = current_setting('test.object_today_id')::uuid),
    1, 'B reads revealed capsule storage media');

  update public.memory_entries set author_id = auth.uid() where id = v_sealed;
  get diagnostics v_rows = row_count;
  perform tests.assert_true(v_rows = 0, 'B cannot rewrite an entry author');

  update public.memory_entries set couple_id = v_other_couple where id = v_sealed;
  get diagnostics v_rows = row_count;
  perform tests.assert_true(v_rows = 0, 'B cannot rewrite an entry couple');

  -- B uploads their own object at the couple root (README path) and sees it.
  insert into storage.objects (bucket_id, name, owner_id)
  values ('memories', current_setting('test.couple_id') || '/test.jpg', auth.uid()::text)
  returning id into v_obj;
  perform set_config('test.object_b_id', v_obj::text, true);

  perform tests.assert_count(
    (select count(*) from storage.objects where bucket_id = 'memories'),
    3,
    'B sees only shared, today capsule, and own uploads'
  );
end
$$;

-- ---------------------------------------------------------------- A reveals the sealed entry

reset role;
select set_config('request.jwt.claims', json_build_object('sub', :'user_a', 'role', 'authenticated')::text, true);
set local role authenticated;

do $$
declare
  v_sealed uuid := current_setting('test.sealed_id')::uuid;
  v_shared uuid := current_setting('test.shared_id')::uuid;
  v_rows integer;
begin
  update public.memory_entries set revealed_at = now() where id = v_sealed;
  get diagnostics v_rows = row_count;
  perform tests.assert_true(v_rows = 1, 'A reveals the sealed entry');

  perform tests.expect_error(
    format('update public.memory_entries set author_id = %L::uuid where id = %L::uuid', current_setting('test.user_b')::uuid, v_shared),
    '42501'
  );
  perform tests.expect_error(
    format('update public.memory_entries set couple_id = %L::uuid where id = %L::uuid', gen_random_uuid(), v_shared),
    '42501'
  );

  perform tests.assert_count(
    (select count(*) from storage.objects where bucket_id = 'memories' and owner_id = auth.uid()::text),
    5,
    'A sees all five of their own storage media objects'
  );
  perform tests.assert_count(
    (select count(*) from storage.objects where id = current_setting('test.object_b_id')::uuid),
    0,
    'A cannot read B''s unattached upload'
  );
  delete from storage.objects where id = current_setting('test.object_shared_id')::uuid;
  get diagnostics v_rows = row_count;
  perform tests.assert_true(v_rows = 1, 'A deletes their own object');
end
$$;

-- ---------------------------------------------------------------- B sees revealed body and can only delete own object

reset role;
select set_config('request.jwt.claims', json_build_object('sub', :'user_b', 'role', 'authenticated')::text, true);
set local role authenticated;

do $$
declare
  v_sealed uuid := current_setting('test.sealed_id')::uuid;
  v_object_sealed uuid := current_setting('test.object_sealed_id')::uuid;
  v_object_b uuid := current_setting('test.object_b_id')::uuid;
  v_rows integer;
begin
  perform tests.assert_count(
    (select count(*) from public.entry_bodies where entry_id = v_sealed),
    1,
    'B sees the sealed body after reveal'
  );
  perform tests.assert_count(
    (select count(*) from public.media_attachments where entry_id = v_sealed),
    1,
    'B sees the sealed media row after reveal'
  );
  perform tests.assert_count(
    (select count(*) from storage.objects where id = v_object_sealed),
    1,
    'B reads the sealed media object after reveal'
  );

  delete from storage.objects where id = v_object_sealed;
  get diagnostics v_rows = row_count;
  perform tests.assert_true(v_rows = 0, 'B cannot delete A''s object');

  delete from storage.objects where id = v_object_b;
  get diagnostics v_rows = row_count;
  perform tests.assert_true(v_rows = 1, 'B deletes their own object');
end
$$;

-- ---------------------------------------------------------------- media rows and writes cannot spoof private paths

reset role;
select set_config('request.jwt.claims', json_build_object('sub', :'user_a', 'role', 'authenticated')::text, true);
set local role authenticated;

do $$
declare
  v_couple uuid := current_setting('test.couple_id')::uuid;
  v_shared uuid := current_setting('test.shared_id')::uuid;
  v_thumb_path text;
  v_obj uuid;
begin
  -- A attaches a thumbnail for the shared entry under its own folder.
  v_thumb_path := v_couple::text || '/' || v_shared::text || '/thumb.jpg';
  insert into storage.objects (bucket_id, name, owner_id)
  values ('memories', v_thumb_path, auth.uid()::text)
  returning id into v_obj;
  perform set_config('test.object_thumb_id', v_obj::text, true);
  insert into public.media_attachments (couple_id, entry_id, owner_id, storage_path, thumb_path)
  values (
    v_couple,
    v_shared,
    auth.uid(),
    v_couple::text || '/' || v_shared::text || '/photo2.jpg',
    v_thumb_path
  );
end
$$;

reset role;
select set_config('request.jwt.claims', json_build_object('sub', :'user_b', 'role', 'authenticated')::text, true);
set local role authenticated;

do $$
declare
  v_couple uuid := current_setting('test.couple_id')::uuid;
  v_private uuid := current_setting('test.private_id')::uuid;
  v_private_path text := v_couple::text || '/' || v_private::text || '/photo.jpg';
begin
  perform tests.assert_count(
    (select count(*) from storage.objects where id = current_setting('test.object_thumb_id')::uuid),
    1,
    'B reads a thumbnail attached to a shared entry'
  );

  -- B cannot attach a media row to A's private path, neither as a day row nor
  -- as a row on a shared entry B can read.
  perform tests.expect_error(
    format(
      $sql$insert into public.media_attachments (couple_id, day_id, owner_id, storage_path)
         values (%L::uuid, %L::uuid, auth.uid(), %L)$sql$,
      v_couple,
      current_setting('test.day_id')::uuid,
      v_private_path
    ),
    '42501'
  );
  perform tests.expect_error(
    format(
      $sql$insert into public.media_attachments (couple_id, entry_id, owner_id, storage_path)
         values (%L::uuid, %L::uuid, auth.uid(), %L)$sql$,
      v_couple,
      current_setting('test.shared_id')::uuid,
      v_private_path
    ),
    '42501'
  );

  -- B cannot write an object into A's private entry folder.
  perform tests.expect_error(
    format(
      $sql$insert into storage.objects (bucket_id, name, owner_id)
         values ('memories', %L, auth.uid()::text)$sql$,
      v_couple::text || '/' || v_private::text || '/new.jpg'
    ),
    '42501'
  );
end
$$;

-- ---------------------------------------------------------------- C sees and changes nothing

reset role;
select set_config('request.jwt.claims', json_build_object('sub', :'user_c', 'role', 'authenticated')::text, true);
set local role authenticated;

do $$
declare
  v_couple uuid := current_setting('test.empty_couple_id')::uuid;
begin
  perform tests.assert_count((select count(*) from public.couples), 0, 'C sees no couples');
  perform tests.assert_count((select count(*) from public.memberships), 0, 'C sees no memberships');
  perform tests.assert_count((select count(*) from public.invites), 0, 'C sees no invites');
  perform tests.assert_count((select count(*) from public.day_pages), 0, 'C sees no day pages');
  perform tests.assert_count((select count(*) from public.memory_entries), 0, 'C sees no entries');
  perform tests.assert_count((select count(*) from public.entry_bodies), 0, 'C sees no entry bodies');
  perform tests.assert_count((select count(*) from public.milestones), 0, 'C sees no milestones');
  perform tests.assert_count((select count(*) from public.media_attachments), 0, 'C sees no media');
  perform tests.assert_count((select count(*) from storage.objects), 0, 'C sees no storage objects');

  perform tests.expect_error(
    format(
      $sql$insert into public.memberships (couple_id, user_id, status)
         values (%L::uuid, auth.uid(), 'active')$sql$,
      v_couple
    ),
    '42501'
  );
end
$$;

rollback;
