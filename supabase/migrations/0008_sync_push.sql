alter table public.entry_bodies
  add column title text not null default '',
  add column recurrence text not null default 'none';

create or replace function public.ensure_day_page(
  p_couple_id uuid,
  p_local_date date
)
returns uuid
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_day uuid;
begin
  insert into public.day_pages (couple_id, local_date)
  values (p_couple_id, p_local_date)
  on conflict (couple_id, local_date) do nothing;

  select d.id into v_day
  from public.day_pages d
  where d.couple_id = p_couple_id and d.local_date = p_local_date;

  return v_day;
end;
$$;

create or replace function public.push_entry(
  p_id uuid,
  p_couple_id uuid,
  p_local_date date,
  p_kind public.entry_kind,
  p_visibility public.entry_visibility,
  p_reveal_date date,
  p_created_at timestamptz,
  p_deleted_at timestamptz,
  p_body text,
  p_title text,
  p_recurrence text,
  p_is_milestone boolean
)
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_day uuid := public.ensure_day_page(p_couple_id, p_local_date);
begin
  insert into public.memory_entries as e (
    id, day_id, couple_id, author_id, kind, visibility, reveal_date,
    created_at, deleted_at
  )
  values (
    p_id, v_day, p_couple_id, (select auth.uid()), p_kind, p_visibility,
    p_reveal_date, p_created_at, p_deleted_at
  )
  on conflict (id) do update
    set visibility = excluded.visibility,
        reveal_date = excluded.reveal_date,
        deleted_at = excluded.deleted_at;

  insert into public.entry_bodies as b (entry_id, body, title, recurrence)
  values (p_id, p_body, p_title, p_recurrence)
  on conflict (entry_id) do update
    set body = excluded.body,
        title = excluded.title,
        recurrence = excluded.recurrence;

  if p_is_milestone and p_visibility = 'shared' then
    insert into public.milestones (
      id, couple_id, title, local_date, recurrence, created_at, deleted_at
    )
    values (
      p_id, p_couple_id,
      case when p_deleted_at is null then p_title else '' end, p_local_date,
      p_recurrence::public.milestone_recurrence, p_created_at, p_deleted_at
    )
    on conflict (id) do update
      set title = excluded.title,
          local_date = excluded.local_date,
          recurrence = excluded.recurrence,
          deleted_at = excluded.deleted_at;
  else
    update public.milestones
    set deleted_at = coalesce(deleted_at, now()),
        title = ''
    where id = p_id;
  end if;
end;
$$;

create or replace function public.push_perspective(
  p_id uuid,
  p_couple_id uuid,
  p_local_date date,
  p_created_at timestamptz,
  p_body text,
  p_ready boolean,
  p_reveal_early boolean
)
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_day uuid := public.ensure_day_page(p_couple_id, p_local_date);
begin
  insert into public.memory_entries (
    id, day_id, couple_id, author_id, kind, visibility, sealed_state, created_at
  )
  values (
    p_id, v_day, p_couple_id, (select auth.uid()), 'perspective', 'sealed',
    'draft', p_created_at
  )
  on conflict (id) do nothing;

  insert into public.entry_bodies as b (entry_id, body)
  values (p_id, p_body)
  on conflict (entry_id) do update
    set body = excluded.body
    where b.body is distinct from excluded.body;

  if found then
    update public.memory_entries set updated_at = now() where id = p_id;
  end if;

  if p_reveal_early then
    perform public.reveal_my_perspective(p_id);
  elsif p_ready then
    perform public.mark_perspective_ready(p_id);
  end if;
end;
$$;

create or replace function public.purge_entry(p_id uuid)
returns void
language plpgsql
security invoker
set search_path = public
as $$
begin
  update public.memory_entries
  set deleted_at = coalesce(deleted_at, now())
  where id = p_id and author_id = (select auth.uid());

  if not found then
    return;
  end if;

  delete from public.entry_bodies b
  using public.memory_entries e
  where b.entry_id = p_id and e.id = b.entry_id and e.kind <> 'perspective';

  update public.milestones
  set deleted_at = coalesce(deleted_at, now()),
      title = ''
  where id = p_id;
end;
$$;

revoke all on function public.ensure_day_page(uuid, date) from anon, public;
revoke all on function public.push_entry(uuid, uuid, date, public.entry_kind, public.entry_visibility, date, timestamptz, timestamptz, text, text, text, boolean) from anon, public;
revoke all on function public.push_perspective(uuid, uuid, date, timestamptz, text, boolean, boolean) from anon, public;
revoke all on function public.purge_entry(uuid) from anon, public;
grant execute on function public.ensure_day_page(uuid, date) to authenticated;
grant execute on function public.push_entry(uuid, uuid, date, public.entry_kind, public.entry_visibility, date, timestamptz, timestamptz, text, text, text, boolean) to authenticated;
grant execute on function public.push_perspective(uuid, uuid, date, timestamptz, text, boolean, boolean) to authenticated;
grant execute on function public.purge_entry(uuid) to authenticated;
