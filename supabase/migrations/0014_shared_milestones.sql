alter table public.milestones add column purged_at timestamptz;

create or replace function public.guard_hidden_milestone()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if tg_op = 'UPDATE' then
    if old.purged_at is not null then
      new.purged_at := old.purged_at;
    end if;
  end if;

  if new.purged_at is not null or exists (
    select 1
    from public.memory_entries e
    where e.id = new.id
      and e.couple_id = new.couple_id
      and (
        e.visibility <> 'shared'
        or not exists (select 1 from public.entry_bodies b where b.entry_id = e.id)
      )
  ) then
    new.title := '';
    new.deleted_at := coalesce(new.deleted_at, now());
  end if;
  return new;
end;
$$;

create trigger milestones_guard_hidden
  before insert or update on public.milestones
  for each row execute function public.guard_hidden_milestone();

create or replace function public.push_milestone(
  p_id uuid,
  p_couple_id uuid,
  p_title text,
  p_local_date date,
  p_recurrence text,
  p_created_at timestamptz,
  p_deleted_at timestamptz
)
returns void
language sql
security invoker
set search_path = public
as $$
  insert into public.milestones (
    id, couple_id, title, local_date, recurrence, created_at, deleted_at
  )
  values (
    p_id, p_couple_id, case when p_deleted_at is null then p_title else '' end,
    p_local_date, p_recurrence::public.milestone_recurrence, p_created_at,
    p_deleted_at
  )
  on conflict (id) do update
    set title = excluded.title,
        local_date = excluded.local_date,
        recurrence = excluded.recurrence,
        deleted_at = excluded.deleted_at;
$$;

create or replace function public.purge_milestone(p_id uuid)
returns void
language sql
security invoker
set search_path = public
as $$
  update public.milestones
  set deleted_at = coalesce(deleted_at, now()),
      purged_at = coalesce(purged_at, now()),
      title = ''
  where id = p_id;
$$;

revoke all on function public.guard_hidden_milestone() from anon, authenticated, public;
revoke all on function public.push_milestone(uuid, uuid, text, date, text, timestamptz, timestamptz) from anon, public;
revoke all on function public.purge_milestone(uuid) from anon, public;
grant execute on function public.push_milestone(uuid, uuid, text, date, text, timestamptz, timestamptz) to authenticated;
grant execute on function public.purge_milestone(uuid) to authenticated;
