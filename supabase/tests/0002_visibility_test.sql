-- Entry visibility, reveal, trash and ownership checks for 0001_core.sql.
-- Run with: supabase test db

create extension if not exists pgtap;

begin;

select plan(44);

-- Users A (author), B (partner) and C (outsider).
insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
values
  ('11111111-1111-4111-8111-111111111111', 'a@example.test', 'authenticated', 'authenticated', '{"display_name":"A"}', '{}', now(), now()),
  ('22222222-2222-4222-8222-222222222222', 'b@example.test', 'authenticated', 'authenticated', '{"display_name":"B"}', '{}', now(), now()),
  ('33333333-3333-4333-8333-333333333333', 'c@example.test', 'authenticated', 'authenticated', '{"display_name":"C"}', '{}', now(), now());

-- One couple with A and B as active members. Fixtures are inserted as the
-- test owner role so each test file can set up its own data independently.
insert into public.couples (id, name, timezone)
values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'Test couple', 'UTC');

insert into public.memberships (couple_id, user_id, status)
values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '11111111-1111-4111-8111-111111111111', 'active'),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '22222222-2222-4222-8222-222222222222', 'active');

select set_config('test.couple_id', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', true);

-- ---------------------------------------------------------------- A writes every visibility level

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
  v_ids uuid[];
  v_i integer;
begin
  insert into public.day_pages (couple_id, local_date)
  values (v_couple, current_date)
  returning id into v_day;
  perform set_config('test.day_id', v_day::text, true);

  insert into public.memory_entries (day_id, couple_id, author_id, visibility, kind)
  values (v_day, v_couple, auth.uid(), 'shared', 'memory')
  returning id into v_entry;
  insert into public.entry_bodies (entry_id, body) values (v_entry, 'shared body');
  perform set_config('test.shared_id', v_entry::text, true);

  insert into public.memory_entries (day_id, couple_id, author_id, visibility, kind)
  values (v_day, v_couple, auth.uid(), 'private', 'memory')
  returning id into v_entry;
  insert into public.entry_bodies (entry_id, body) values (v_entry, 'private body');
  perform set_config('test.private_id', v_entry::text, true);

  insert into public.memory_entries (
    day_id, couple_id, author_id, visibility, kind, sealed_state
  )
  values (v_day, v_couple, auth.uid(), 'sealed', 'perspective', 'draft')
  returning id into v_entry;
  insert into public.entry_bodies (entry_id, body) values (v_entry, 'sealed draft body');
  perform set_config('test.sealed_draft_id', v_entry::text, true);

  insert into public.memory_entries (
    day_id, couple_id, author_id, visibility, kind, sealed_state
  )
  values (v_day, v_couple, auth.uid(), 'sealed', 'perspective', 'ready')
  returning id into v_entry;
  insert into public.entry_bodies (entry_id, body) values (v_entry, 'sealed ready body');
  perform set_config('test.sealed_ready_id', v_entry::text, true);

  insert into public.memory_entries (
    day_id, couple_id, author_id, visibility, kind, reveal_date
  )
  values (v_day, v_couple, auth.uid(), 'secret_capsule', 'capsule', current_date + 1)
  returning id into v_entry;
  insert into public.entry_bodies (entry_id, body) values (v_entry, 'future capsule body');
  perform set_config('test.future_capsule_id', v_entry::text, true);

  insert into public.memory_entries (
    day_id, couple_id, author_id, visibility, kind, reveal_date
  )
  values (v_day, v_couple, auth.uid(), 'secret_capsule', 'capsule', current_date)
  returning id into v_entry;
  insert into public.entry_bodies (entry_id, body) values (v_entry, 'today capsule body');
  perform set_config('test.today_capsule_id', v_entry::text, true);

  insert into public.memory_entries (
    day_id, couple_id, author_id, visibility, kind, reveal_date
  )
  values (v_day, v_couple, auth.uid(), 'secret_capsule', 'capsule', current_date - 1)
  returning id into v_entry;
  insert into public.entry_bodies (entry_id, body) values (v_entry, 'past capsule body');
  perform set_config('test.past_capsule_id', v_entry::text, true);

  insert into public.memory_entries (day_id, couple_id, author_id, visibility, kind)
  values (v_day, v_couple, auth.uid(), 'shared', 'memory')
  returning id into v_entry;
  insert into public.entry_bodies (entry_id, body) values (v_entry, 'trashed body');
  perform set_config('test.trashed_id', v_entry::text, true);

  -- Attach one media row to every entry so media visibility follows the
  -- parent entry visibility.
  v_ids := array[
    current_setting('test.shared_id')::uuid,
    current_setting('test.private_id')::uuid,
    current_setting('test.sealed_draft_id')::uuid,
    current_setting('test.sealed_ready_id')::uuid,
    current_setting('test.future_capsule_id')::uuid,
    current_setting('test.today_capsule_id')::uuid,
    current_setting('test.past_capsule_id')::uuid,
    current_setting('test.trashed_id')::uuid
  ];
  for v_i in 1..array_length(v_ids, 1) loop
    insert into public.media_attachments (
      couple_id, day_id, entry_id, owner_id, storage_path
    )
    values (
      v_couple,
      v_day,
      v_ids[v_i],
      auth.uid(),
      v_couple::text || '/' || v_ids[v_i]::text || '/photo.jpg'
    );
  end loop;
end
$$;

select is(
  (
    with u as (
      update public.memory_entries
      set deleted_at = now()
      where id = current_setting('test.trashed_id', true)::uuid
      returning 1
    )
    select count(*)::int from u
  ),
  1,
  'A soft-deletes their own shared entry'
);
select is(
  (select count(*)::int from public.memory_entries),
  7,
  'soft-deleted entries are hidden from select'
);

-- ---------------------------------------------------------------- B visibility and ownership

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from public.memory_entries where id = current_setting('test.shared_id', true)::uuid),
  1,
  'B sees the shared entry'
);
select is(
  (select count(*)::int from public.entry_bodies where entry_id = current_setting('test.shared_id', true)::uuid),
  1,
  'B sees the shared body'
);
select is(
  (select count(*)::int from public.memory_entries where id = current_setting('test.private_id', true)::uuid),
  0,
  'B does not see the private entry'
);
select is(
  (select count(*)::int from public.entry_bodies where entry_id = current_setting('test.private_id', true)::uuid),
  0,
  'B does not see the private body'
);
select is(
  (select count(*)::int from public.memory_entries where id = current_setting('test.sealed_draft_id', true)::uuid),
  1,
  'B sees sealed draft entry metadata'
);
select is(
  (select count(*)::int from public.entry_bodies where entry_id = current_setting('test.sealed_draft_id', true)::uuid),
  0,
  'B does not see the sealed draft body'
);
select is(
  (select count(*)::int from public.memory_entries where id = current_setting('test.sealed_ready_id', true)::uuid),
  1,
  'B sees sealed ready entry metadata'
);
select is(
  (select count(*)::int from public.entry_bodies where entry_id = current_setting('test.sealed_ready_id', true)::uuid),
  0,
  'B does not see the sealed ready body before reveal'
);
select is(
  (select count(*)::int from public.memory_entries where id = current_setting('test.future_capsule_id', true)::uuid),
  0,
  'B does not see a future secret capsule'
);
select is(
  (select count(*)::int from public.entry_bodies where entry_id = current_setting('test.future_capsule_id', true)::uuid),
  0,
  'B does not see a future secret capsule body'
);
select is(
  (select count(*)::int from public.memory_entries where id = current_setting('test.today_capsule_id', true)::uuid),
  1,
  'B sees a secret capsule that reveals today'
);
select is(
  (select count(*)::int from public.entry_bodies where entry_id = current_setting('test.today_capsule_id', true)::uuid),
  1,
  'B sees a secret capsule body that reveals today'
);
select is(
  (select count(*)::int from public.memory_entries where id = current_setting('test.past_capsule_id', true)::uuid),
  1,
  'B sees a secret capsule from a past reveal date'
);
select is(
  (select count(*)::int from public.entry_bodies where entry_id = current_setting('test.past_capsule_id', true)::uuid),
  1,
  'B sees the body of a past secret capsule'
);

select is(
  (select count(*)::int from public.media_attachments where entry_id = current_setting('test.shared_id', true)::uuid),
  1,
  'B sees media on the shared entry'
);
select is(
  (select count(*)::int from public.media_attachments where entry_id = current_setting('test.private_id', true)::uuid),
  0,
  'B does not see media on the private entry'
);
select is(
  (select count(*)::int from public.media_attachments where entry_id = current_setting('test.sealed_draft_id', true)::uuid),
  0,
  'B does not see media on the sealed draft entry'
);
select is(
  (select count(*)::int from public.media_attachments where entry_id = current_setting('test.sealed_ready_id', true)::uuid),
  0,
  'B does not see media on the sealed ready entry before reveal'
);
select is(
  (select count(*)::int from public.media_attachments where entry_id = current_setting('test.future_capsule_id', true)::uuid),
  0,
  'B does not see media on a future secret capsule'
);
select is(
  (select count(*)::int from public.media_attachments where entry_id = current_setting('test.today_capsule_id', true)::uuid),
  1,
  'B sees media on a capsule that reveals today'
);
select is(
  (select count(*)::int from public.media_attachments where entry_id = current_setting('test.past_capsule_id', true)::uuid),
  1,
  'B sees media on a past secret capsule'
);

select is(
  (select count(*)::int from public.memory_entries where id = current_setting('test.trashed_id', true)::uuid),
  0,
  'B does not see a soft-deleted entry'
);
select is(
  (select count(*)::int from public.entry_bodies where entry_id = current_setting('test.trashed_id', true)::uuid),
  0,
  'B does not see the body of a soft-deleted entry'
);
select is(
  (select count(*)::int from public.media_attachments where entry_id = current_setting('test.trashed_id', true)::uuid),
  0,
  'B does not see media on a soft-deleted entry'
);

select is(
  (
    with u as (
      update public.memory_entries
      set author_id = auth.uid()
      where id = current_setting('test.sealed_draft_id', true)::uuid
      returning 1
    )
    select count(*)::int from u
  ),
  0,
  'B cannot rewrite an entry author'
);
select is(
  (
    with u as (
      update public.memory_entries
      set couple_id = gen_random_uuid()
      where id = current_setting('test.sealed_draft_id', true)::uuid
      returning 1
    )
    select count(*)::int from u
  ),
  0,
  'B cannot rewrite an entry couple'
);
select is(
  (
    with u as (
      update public.entry_bodies
      set body = 'tampered'
      where entry_id = current_setting('test.sealed_draft_id', true)::uuid
      returning 1
    )
    select count(*)::int from u
  ),
  0,
  'B cannot edit a partner entry body'
);
select is(
  (
    with d as (
      delete from public.memory_entries
      where id = current_setting('test.sealed_draft_id', true)::uuid
      returning 1
    )
    select count(*)::int from d
  ),
  0,
  'B cannot delete a partner entry'
);
select is(
  (
    with u as (
      update public.memory_entries
      set revealed_at = now()
      where id = current_setting('test.sealed_ready_id', true)::uuid
      returning 1
    )
    select count(*)::int from u
  ),
  0,
  'B cannot reveal a partner perspective'
);
select throws_ok(
  format(
    $$insert into public.memory_entries (day_id, couple_id, author_id, visibility)
      values (%L::uuid, %L::uuid, '11111111-1111-4111-8111-111111111111', 'shared')$$,
    current_setting('test.day_id', true),
    current_setting('test.couple_id', true)
  ),
  '42501',
  null::text,
  'B cannot create an entry attributed to A'
);

-- ---------------------------------------------------------------- A reveals own perspectives and cannot rewrite ownership

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (
    with u as (
      update public.memory_entries
      set revealed_at = now()
      where id = current_setting('test.sealed_draft_id', true)::uuid
      returning 1
    )
    select count(*)::int from u
  ),
  1,
  'A can reveal their own draft perspective'
);
select is(
  (
    with u as (
      update public.memory_entries
      set revealed_at = now()
      where id = current_setting('test.sealed_ready_id', true)::uuid
      returning 1
    )
    select count(*)::int from u
  ),
  1,
  'A can reveal their own ready perspective'
);
select throws_ok(
  format(
    $$update public.memory_entries
      set author_id = '22222222-2222-4222-8222-222222222222'::uuid
      where id = %L::uuid$$,
    current_setting('test.shared_id', true)
  ),
  '42501',
  null::text,
  'A cannot rewrite an entry author'
);
select throws_ok(
  format(
    $$update public.memory_entries
      set couple_id = %L::uuid
      where id = %L::uuid$$,
    gen_random_uuid(),
    current_setting('test.shared_id', true)
  ),
  '42501',
  null::text,
  'A cannot rewrite an entry couple'
);

-- ---------------------------------------------------------------- B sees revealed perspectives

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select is(
  (select count(*)::int from public.entry_bodies where entry_id = current_setting('test.sealed_draft_id', true)::uuid),
  1,
  'B sees the revealed draft perspective body'
);
select is(
  (select count(*)::int from public.entry_bodies where entry_id = current_setting('test.sealed_ready_id', true)::uuid),
  1,
  'B sees the revealed ready perspective body'
);
select is(
  (select count(*)::int from public.media_attachments where entry_id = current_setting('test.sealed_draft_id', true)::uuid),
  1,
  'B sees media on the revealed draft perspective'
);
select is(
  (select count(*)::int from public.media_attachments where entry_id = current_setting('test.sealed_ready_id', true)::uuid),
  1,
  'B sees media on the revealed ready perspective'
);

-- ---------------------------------------------------------------- C sees nothing

reset role;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '33333333-3333-4333-8333-333333333333', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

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
  (select count(*)::int from public.media_attachments),
  0,
  'C sees no media'
);

select * from finish();
rollback;
