alter table public.memory_entries add column purged_at timestamptz;

alter table public.entry_bodies
  add column is_milestone boolean;

update public.entry_bodies b
set is_milestone = true
from public.milestones m
where m.id = b.entry_id and m.purged_at is null;

update public.memory_entries e
set purged_at = e.deleted_at
where e.deleted_at is not null
  and e.kind <> 'perspective'
  and not exists (select 1 from public.entry_bodies b where b.entry_id = e.id);

create or replace function public.refuse_purged_entry_update()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if old.purged_at is not null then
    raise exception 'entry_purged' using errcode = '23514';
  end if;
  return new;
end;
$$;

revoke all on function public.refuse_purged_entry_update() from anon, public;
grant execute on function public.refuse_purged_entry_update() to authenticated, service_role;

create trigger memory_entries_02_refuse_purged
  before update on public.memory_entries
  for each row execute function public.refuse_purged_entry_update();

create or replace function public.signal_entry_hidden()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.couples set updated_at = now() where id = new.couple_id;
  return new;
end;
$$;

revoke all on function public.signal_entry_hidden() from anon, public;

create trigger memory_entries_signal_hidden
  after update on public.memory_entries
  for each row
  when (
    (old.visibility in ('shared', 'sealed') and new.visibility in ('private', 'secret_capsule'))
    or (old.visibility = 'sealed' and old.deleted_at is null and new.deleted_at is not null)
  )
  execute function public.signal_entry_hidden();

create or replace function public.purge_entry(p_id uuid)
returns void
language plpgsql
security invoker
set search_path = public
as $$
begin
  update public.memory_entries
  set deleted_at = coalesce(deleted_at, now()),
      purged_at = now()
  where id = p_id and author_id = (select auth.uid()) and purged_at is null;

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

  insert into public.entry_bodies as b (entry_id, body, title, recurrence, is_milestone)
  values (p_id, p_body, p_title, p_recurrence, p_is_milestone)
  on conflict (entry_id) do update
    set body = excluded.body,
        title = excluded.title,
        recurrence = excluded.recurrence,
        is_milestone = excluded.is_milestone;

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

create or replace function public.purge_expired_entry(p_id uuid)
returns void
language plpgsql
security invoker
set search_path = public
as $$
begin
  perform 1 from public.memory_entries
  where id = p_id and deleted_at <= now() - interval '30 days'
  for update;

  if found then
    perform public.purge_entry(p_id);
  end if;
end;
$$;

create or replace function public.purge_expired_milestone(p_id uuid)
returns void
language plpgsql
security invoker
set search_path = public
as $$
begin
  perform 1 from public.milestones
  where id = p_id and deleted_at <= now() - interval '30 days'
  for update;

  if found then
    perform public.purge_milestone(p_id);
  end if;
end;
$$;

revoke all on function public.purge_expired_entry(uuid) from anon, public;
revoke all on function public.purge_expired_milestone(uuid) from anon, public;
grant execute on function public.purge_expired_entry(uuid) to authenticated;
grant execute on function public.purge_expired_milestone(uuid) to authenticated;

alter publication supabase_realtime add table
  public.memory_entries,
  public.day_pages,
  public.milestones,
  public.couples,
  public.memberships;
