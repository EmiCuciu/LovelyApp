alter table public.entry_bodies add column revision integer not null default 1;
alter table public.milestones add column revision integer not null default 1;

create or replace function public.bump_body_revision()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.revision := old.revision
    + case when (new.body, new.title) is distinct from (old.body, old.title) then 1 else 0 end;
  return new;
end;
$$;

create trigger entry_bodies_revision
  before update on public.entry_bodies
  for each row execute function public.bump_body_revision();

create or replace function public.bump_milestone_revision()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.revision := old.revision
    + case when new.title <> '' and new.title is distinct from old.title then 1 else 0 end;
  return new;
end;
$$;

create trigger milestones_zz_revision
  before update on public.milestones
  for each row execute function public.bump_milestone_revision();

create or replace function public.push_entry_checked(
  p_base_revision integer,
  p_base_title_revision integer,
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
returns jsonb
language plpgsql
security invoker
set search_path = public
as $$
begin
  perform 1 from public.entry_bodies b
  where b.entry_id = p_id
    and b.revision <> p_base_revision
    and (b.body, b.title) is distinct from (p_body, p_title)
  for update;
  if found then
    raise exception 'revision_conflict' using errcode = '23514';
  end if;

  if p_is_milestone and p_visibility = 'shared' then
    perform 1 from public.milestones m
    where m.id = p_id
      and m.title <> ''
      and m.revision <> p_base_title_revision
      and m.title is distinct from
        (case when p_deleted_at is null then p_title else '' end)
    for update;
    if found then
      raise exception 'revision_conflict' using errcode = '23514';
    end if;
  end if;

  perform public.push_entry(
    p_id, p_couple_id, p_local_date, p_kind, p_visibility, p_reveal_date,
    p_created_at, p_deleted_at, p_body, p_title, p_recurrence, p_is_milestone
  );

  return jsonb_build_object(
    'text', (select revision from public.entry_bodies where entry_id = p_id),
    'title', (select revision from public.milestones where id = p_id)
  );
end;
$$;

create or replace function public.push_perspective_checked(
  p_base_revision integer,
  p_id uuid,
  p_couple_id uuid,
  p_local_date date,
  p_created_at timestamptz,
  p_body text,
  p_ready boolean,
  p_reveal_early boolean
)
returns integer
language plpgsql
security invoker
set search_path = public
as $$
begin
  perform 1 from public.entry_bodies b
  where b.entry_id = p_id
    and b.revision <> p_base_revision
    and b.body is distinct from p_body
  for update;
  if found then
    raise exception 'revision_conflict' using errcode = '23514';
  end if;

  perform public.push_perspective(
    p_id, p_couple_id, p_local_date, p_created_at, p_body, p_ready, p_reveal_early
  );

  return (select revision from public.entry_bodies where entry_id = p_id);
end;
$$;

create or replace function public.push_milestone_checked(
  p_base_revision integer,
  p_id uuid,
  p_couple_id uuid,
  p_title text,
  p_local_date date,
  p_recurrence text,
  p_created_at timestamptz,
  p_deleted_at timestamptz
)
returns integer
language plpgsql
security invoker
set search_path = public
as $$
begin
  perform 1 from public.milestones m
  where m.id = p_id
    and m.purged_at is null
    and m.title <> ''
    and m.revision <> p_base_revision
    and m.title is distinct from
      (case when p_deleted_at is null then p_title else '' end)
  for update;
  if found then
    raise exception 'revision_conflict' using errcode = '23514';
  end if;

  perform public.push_milestone(
    p_id, p_couple_id, p_title, p_local_date, p_recurrence, p_created_at, p_deleted_at
  );

  return (select revision from public.milestones where id = p_id);
end;
$$;

create or replace function public.purge_entry_checked(p_base_revision integer, p_id uuid)
returns void
language plpgsql
security invoker
set search_path = public
as $$
begin
  perform 1 from public.entry_bodies b
  join public.memory_entries e on e.id = b.entry_id
  where b.entry_id = p_id
    and e.kind <> 'perspective'
    and b.revision <> p_base_revision
  for update of b;
  if found then
    raise exception 'revision_conflict' using errcode = '23514';
  end if;

  perform public.purge_entry(p_id);
end;
$$;

create or replace function public.purge_milestone_checked(p_base_revision integer, p_id uuid)
returns void
language plpgsql
security invoker
set search_path = public
as $$
begin
  perform 1 from public.milestones m
  where m.id = p_id and m.purged_at is null and m.revision <> p_base_revision
  for update;
  if found then
    raise exception 'revision_conflict' using errcode = '23514';
  end if;

  perform public.purge_milestone(p_id);
end;
$$;

revoke all on function public.bump_body_revision() from anon, public;
revoke all on function public.bump_milestone_revision() from anon, public;
revoke all on function public.push_entry_checked(integer, integer, uuid, uuid, date, public.entry_kind, public.entry_visibility, date, timestamptz, timestamptz, text, text, text, boolean) from anon, public;
revoke all on function public.push_perspective_checked(integer, uuid, uuid, date, timestamptz, text, boolean, boolean) from anon, public;
revoke all on function public.push_milestone_checked(integer, uuid, uuid, text, date, text, timestamptz, timestamptz) from anon, public;
revoke all on function public.purge_entry_checked(integer, uuid) from anon, public;
revoke all on function public.purge_milestone_checked(integer, uuid) from anon, public;
grant execute on function public.bump_body_revision() to authenticated, service_role;
grant execute on function public.bump_milestone_revision() to authenticated, service_role;
grant execute on function public.push_entry_checked(integer, integer, uuid, uuid, date, public.entry_kind, public.entry_visibility, date, timestamptz, timestamptz, text, text, text, boolean) to authenticated;
grant execute on function public.push_perspective_checked(integer, uuid, uuid, date, timestamptz, text, boolean, boolean) to authenticated;
grant execute on function public.push_milestone_checked(integer, uuid, uuid, text, date, text, timestamptz, timestamptz) to authenticated;
grant execute on function public.purge_entry_checked(integer, uuid) to authenticated;
grant execute on function public.purge_milestone_checked(integer, uuid) to authenticated;
