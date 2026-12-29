create extension if not exists pgtap;

begin;

select plan(42);

insert into auth.users (id, email, aud, role, raw_user_meta_data, raw_app_meta_data, created_at, updated_at)
select id::uuid, id || '@example.test', 'authenticated', 'authenticated', '{}', '{}', now(), now()
from (values
  ('a0000000-0000-4000-8000-000000000023'),
  ('b0000000-0000-4000-8000-000000000023'),
  ('c0000000-0000-4000-8000-000000000023'),
  ('d0000000-0000-4000-8000-000000000023')
) as t(id);

create function pg_temp.act_as(p_user text) returns void language sql as $f$
  select set_config(
    'request.jwt.claims',
    json_build_object('sub', p_user || '0000000-0000-4000-8000-000000000023', 'role', 'authenticated')::text,
    true
  );
$f$;

create function pg_temp.couple() returns uuid language sql as $f$
  select current_setting('test.couple', true)::uuid;
$f$;

create function pg_temp.entry(
  p_id text,
  p_date date,
  p_visibility public.entry_visibility default 'shared',
  p_milestone boolean default false
) returns void language sql as $f$
  select public.push_entry(
    ('e0000000-0000-4000-8000-0000000000' || p_id)::uuid, pg_temp.couple(), p_date,
    'memory', p_visibility, null, clock_timestamp(), null, 'body ' || p_id,
    'title ' || p_id, 'none', p_milestone
  );
$f$;

create function pg_temp.perspective(p_id text, p_date date, p_ready boolean)
returns void language sql as $f$
  select public.push_perspective(
    ('e0000000-0000-4000-8000-0000000000' || p_id)::uuid, pg_temp.couple(), p_date,
    clock_timestamp(), 'view ' || p_id, p_ready, false
  );
$f$;

create function pg_temp.path(p_owner text, p_media text) returns text language sql as $f$
  select pg_temp.couple() || '/' || p_owner || '0000000-0000-4000-8000-000000000023/'
    || 'f0000000-0000-4000-8000-0000000000' || p_media || '/display.jpg';
$f$;

create function pg_temp.photo(p_owner text, p_media text, p_entry text) returns void language sql as $f$
  insert into storage.objects (bucket_id, name, owner_id, created_at)
  values ('memories', pg_temp.path(p_owner, p_media), auth.uid()::text, clock_timestamp());
  insert into public.media_attachments (id, couple_id, entry_id, owner_id, storage_path, created_at)
  values (
    ('f0000000-0000-4000-8000-0000000000' || p_media)::uuid, pg_temp.couple(),
    ('e0000000-0000-4000-8000-0000000000' || p_entry)::uuid, auth.uid(),
    pg_temp.path(p_owner, p_media), clock_timestamp()
  );
$f$;

create function pg_temp.seen(p_table text) returns text language plpgsql as $f$
declare
  v_column text := case p_table
    when 'entry_bodies' then 'body'
    when 'milestones' then 'title'
    when 'day_pages' then 'local_date::text'
    when 'media_attachments' then 'split_part(storage_path, ''/'', 3)'
    when 'storage.objects' then 'split_part(name, ''/'', 3)'
    else 'id::text'
  end;
  v_result text;
begin
  execute format(
    'select coalesce(string_agg(right(v, 2), '','' order by right(v, 2)), '''') from (select %s as v from %s) s',
    v_column, p_table
  ) into v_result;
  return v_result;
end;
$f$;

select pg_temp.act_as('a');
set local role authenticated;
select set_config('test.couple', public.create_couple('Ours')::text, true);
select set_config('test.code', public.create_invite(pg_temp.couple()), true);
select pg_temp.entry('01', '2026-01-01');

reset role;
select pg_temp.act_as('b');
set local role authenticated;
select public.accept_invite(current_setting('test.code'));

reset role;
select pg_temp.act_as('a');
set local role authenticated;
select public.push_entry(
  'e0000000-0000-4000-8000-000000000002', pg_temp.couple(), '2026-01-02', 'memory',
  'shared', null, now() - interval '1 day', null, 'body 02', 'title 02', 'none', true
);
select pg_temp.photo('a', '12', '02');
select pg_temp.perspective('03', '2026-01-03', true);
select pg_temp.perspective('05', '2026-01-05', true);
insert into public.comments (entry_id, couple_id, author_id, body)
values ('e0000000-0000-4000-8000-000000000002', pg_temp.couple(), auth.uid(), 'hello');
insert into public.reactions (entry_id, couple_id, author_id, reaction_type)
values ('e0000000-0000-4000-8000-000000000002', pg_temp.couple(), auth.uid(), 'heart');

reset role;
select pg_temp.act_as('b');
set local role authenticated;
select pg_temp.perspective('04', '2026-01-03', true);

select is(pg_temp.seen('memory_entries'), '01,02,03,04,05', 'first pairing: earlier entries stay visible');
select is(pg_temp.seen('entry_bodies'), '01,02,03,04', 'first pairing: earlier bodies and revealed perspectives stay visible');
select is(pg_temp.seen('milestones'), '02', 'first pairing: earlier milestones stay visible');
select is(pg_temp.seen('day_pages'), '01,02,03,05', 'first pairing: earlier day pages stay visible');
select is(pg_temp.seen('media_attachments'), '12', 'first pairing: earlier photo rows stay visible');
select is(pg_temp.seen('storage.objects'), '12', 'first pairing: earlier photo files stay visible');

select pg_temp.photo('b', '13', '02');
select public.leave_couple(pg_temp.couple());

reset role;
select pg_temp.act_as('a');
set local role authenticated;
select pg_temp.entry('06', '2026-01-06');
select set_config('test.code', public.create_invite(pg_temp.couple()), true);

reset role;
select pg_temp.act_as('c');
set local role authenticated;
select public.accept_invite(current_setting('test.code'));

select is(pg_temp.seen('memory_entries'), '', 'newcomer: no earlier entries or perspectives');
select is(pg_temp.seen('entry_bodies'), '', 'newcomer: no earlier bodies');
select is(pg_temp.seen('milestones'), '', 'newcomer: no earlier milestones');
select is(pg_temp.seen('day_pages'), '', 'newcomer: no earlier day pages');
select is(pg_temp.seen('media_attachments'), '', 'newcomer: no earlier photo rows');
select is(pg_temp.seen('storage.objects'), '', 'newcomer: no earlier photo files');
select is(pg_temp.seen('comments'), '', 'newcomer: no earlier comments');
select is(pg_temp.seen('reactions'), '', 'newcomer: no earlier reactions');
select is((select count(*)::int from public.memberships), 2, 'newcomer: no earlier memberships');
select is((select count(*)::int from public.couple_departures), 0, 'newcomer: departures are not readable');

update public.milestones set title = 'changed';
delete from public.milestones;
update public.day_pages set mood = 'changed';
delete from public.media_attachments;

select lives_ok(
  $$ select pg_temp.entry('07', '2026-01-02') $$,
  'newcomer: can write on a date that has hidden history'
);
select is(pg_temp.seen('day_pages'), '02', 'newcomer: sees that date once they add to it');
select is(pg_temp.seen('entry_bodies'), '07', 'newcomer: sees only their own text there');
select pg_temp.photo('c', '14', '07');
select is(pg_temp.seen('storage.objects'), '14', 'newcomer: sees their own photo');
select lives_ok(
  $$ select pg_temp.perspective('08', '2026-01-05', true) $$,
  'newcomer: can write a perspective on a hidden date'
);
select throws_ok(
  $$ select pg_temp.entry('01', '2026-01-01') $$,
  '42501', null, 'newcomer: cannot overwrite a hidden entry'
);

reset role;
select pg_temp.act_as('a');
set local role authenticated;

select is(
  (select sealed_state::text from public.memory_entries where id = 'e0000000-0000-4000-8000-000000000005'),
  'ready', 'an earlier perspective does not pair with the newcomer'
);
select is(
  (select title || ':' || (deleted_at is null) from public.milestones),
  'title 02:true', 'newcomer writes leave hidden milestones alone'
);
select is(pg_temp.seen('media_attachments'), '12,13,14', 'stayer: keeps every photo row');

select pg_temp.entry('01', '2026-01-01');
update public.entry_bodies set body = 'edited 01' where entry_id = 'e0000000-0000-4000-8000-000000000001';
update public.milestones set title = 'edited 02';
update public.media_attachments set description = 'edited' where id = 'f0000000-0000-4000-8000-000000000012';
select public.push_entry(
  'e0000000-0000-4000-8000-000000000009', pg_temp.couple(), '2026-01-09', 'memory',
  'shared', null, now() - interval '1 day', null, 'body 09', 'title 09', 'none', true
);
select pg_temp.entry('10', '2026-01-10', 'shared', true);
select pg_temp.photo('a', '15', '10');

select is(pg_temp.seen('memory_entries'), '01,02,03,04,05,06,07,08,09,10', 'stayer: keeps seeing everything');
select is(pg_temp.seen('day_pages'), '01,02,03,05,06,09,10', 'stayer: keeps every day page');
select is(pg_temp.seen('storage.objects'), '12,13,14,15', 'stayer: keeps every photo file');

reset role;
select pg_temp.act_as('c');
set local role authenticated;

select is(pg_temp.seen('memory_entries'), '07,08,10', 'newcomer: new content only, edited and late uploaded old rows stay hidden');
select is(pg_temp.seen('entry_bodies'), '07,08,10', 'newcomer: new bodies only');
select is(pg_temp.seen('milestones'), '10', 'newcomer: new milestones only');
select is(pg_temp.seen('storage.objects'), '14,15', 'newcomer: new photo files only');

select public.leave_couple(pg_temp.couple());

reset role;
select pg_temp.act_as('a');
set local role authenticated;
select set_config('test.code', public.create_invite(pg_temp.couple()), true);

reset role;
select pg_temp.act_as('b');
set local role authenticated;
select public.accept_invite(current_setting('test.code'));

select is(pg_temp.seen('memory_entries'), '', 'rejoin: no earlier entries, their own included');
select is(pg_temp.seen('entry_bodies'), '', 'rejoin: no earlier bodies');
select is(pg_temp.seen('milestones'), '', 'rejoin: no earlier milestones');
select is(pg_temp.seen('day_pages'), '', 'rejoin: no earlier day pages');
select is(pg_temp.seen('media_attachments'), '', 'rejoin: no earlier photo rows');
select is(pg_temp.seen('storage.objects'), '', 'rejoin: no earlier photo files, their own included');
select throws_ok(
  $$ select public.reveal_my_perspective('e0000000-0000-4000-8000-000000000004') $$,
  'P0002', 'entry_not_found', 'rejoin: cannot act on an earlier perspective'
);

reset role;
update public.memberships set history_from = now() - interval '1 hour'
where user_id = 'b0000000-0000-4000-8000-000000000023';
set local role service_role;
select public.delete_account_data('a0000000-0000-4000-8000-000000000023');
reset role;
select pg_temp.act_as('b');
set local role authenticated;

select is(
  (select count(*)::int from public.profiles where id = 'a0000000-0000-4000-8000-000000000023'),
  1, 'a later stayer keeps the deleted partner profile'
);
select is(
  (select count(*)::int from public.memberships),
  1, 'a later stayer still has no departed membership rows'
);

select set_config('test.code', public.create_invite(pg_temp.couple()), true);
reset role;
select pg_temp.act_as('d');
set local role authenticated;
select public.accept_invite(current_setting('test.code'));

select is(
  (select count(*)::int from public.profiles where id = 'a0000000-0000-4000-8000-000000000023'),
  0, 'a newcomer does not see a profile deleted before they joined'
);

select * from finish();

rollback;
