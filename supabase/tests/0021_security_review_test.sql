-- Invite lifetimes are capped (0021_security_review.sql), and a departed member
-- can neither read nor change what is left in the couple space.

create extension if not exists pgtap;

begin;

select plan(9);

insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
values
  ('21212121-1111-4111-8111-111111111111', 'a21@example.test', 'authenticated', 'authenticated', '{"display_name":"A"}', '{}', now(), now()),
  ('21212121-2222-4222-8222-222222222222', 'b21@example.test', 'authenticated', 'authenticated', '{"display_name":"B"}', '{}', now(), now());

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '21212121-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

do $$
declare
  v_couple uuid;
begin
  v_couple := public.create_couple('Pair');
  perform set_config('test.couple', v_couple::text, true);
  perform set_config('test.code', public.create_invite(v_couple, interval '100 years'), true);
end
$$;

reset role;

select ok(
  (select max(expires_at) from public.invites
    where couple_id = current_setting('test.couple')::uuid)
    <= now() + interval '24 hours',
  'an invite never lives longer than 24 hours'
);

select set_config(
  'request.jwt.claims',
  json_build_object('sub', '21212121-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

do $$
declare
  v_couple uuid := current_setting('test.couple')::uuid;
  v_entry uuid := '21212121-3333-4333-8333-333333333333';
  v_media uuid := '21212121-4444-4444-8444-444444444444';
begin
  perform public.accept_invite(current_setting('test.code'));
  perform public.push_entry(
    v_entry, v_couple, date '2026-12-01', 'memory', 'shared', null,
    now(), null, 'written together', '', 'none', false
  );
  insert into public.media_attachments (id, couple_id, entry_id, owner_id, storage_path)
  values (
    v_media, v_couple, v_entry, '21212121-2222-4222-8222-222222222222',
    format('%s/21212121-2222-4222-8222-222222222222/%s/display.jpg', v_couple, v_media)
  );
  insert into public.comments (entry_id, couple_id, author_id, body)
  values (v_entry, v_couple, '21212121-2222-4222-8222-222222222222', 'comment');
  insert into public.reactions (entry_id, couple_id, author_id, reaction_type)
  values (v_entry, v_couple, '21212121-2222-4222-8222-222222222222', 'heart');
  perform public.leave_couple(v_couple);

  update public.entry_bodies set body = 'rewritten' where entry_id = v_entry;
  delete from public.entry_bodies where entry_id = v_entry;
  delete from public.comments where entry_id = v_entry;
  delete from public.reactions where entry_id = v_entry;
  delete from public.media_attachments where id = v_media;
  delete from public.memory_entries where id = v_entry;
end
$$;

select is_empty(
  $$select 1 from public.entry_bodies$$,
  'a departed member reads no bodies'
);
select is_empty(
  $$select 1 from storage.objects where bucket_id = 'memories'$$,
  'a departed member lists no photos'
);

reset role;

select is(
  (select body from public.entry_bodies
    where entry_id = '21212121-3333-4333-8333-333333333333'),
  'written together',
  'a departed member cannot rewrite or delete a body'
);
select is(
  (select count(*)::int from public.memory_entries
    where id = '21212121-3333-4333-8333-333333333333'),
  1,
  'a departed member cannot delete an entry'
);
select is(
  (select count(*)::int from public.media_attachments
    where id = '21212121-4444-4444-8444-444444444444'),
  1,
  'a departed member cannot delete a photo row'
);
select is(
  (select count(*)::int from public.comments
    where entry_id = '21212121-3333-4333-8333-333333333333'),
  1,
  'a departed member cannot delete a comment'
);
select is(
  (select count(*)::int from public.reactions
    where entry_id = '21212121-3333-4333-8333-333333333333'),
  1,
  'a departed member cannot delete a reaction'
);
select is_empty(
  $$select 1 from pg_class
    where relnamespace = 'public'::regnamespace
      and relkind in ('r', 'p') and not relrowsecurity$$,
  'every public table has row level security'
);

select * from finish();

rollback;
