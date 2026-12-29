alter table public.day_pages
  add column mood_at timestamptz,
  add column location_at timestamptz;

revoke select, update on public.day_pages from authenticated;
grant select (id, couple_id, local_date, cover_media_id, created_at, updated_at)
  on public.day_pages to authenticated;
grant update (id, couple_id, local_date, cover_media_id, mood, location_label, created_at, updated_at)
  on public.day_pages to authenticated;

create or replace function public.stamp_day_details_at()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_from timestamptz;
begin
  select m.history_from into v_from
  from public.memberships m
  where m.couple_id = new.couple_id
    and m.user_id = (select auth.uid())
    and m.status = 'active';

  if tg_op = 'INSERT' then
    new.mood_at := case when new.mood is not null
      then greatest(least(clock_timestamp(), new.mood_at), v_from) end;
    new.location_at := case when new.location_label is not null
      then greatest(least(clock_timestamp(), new.location_at), v_from) end;
    return new;
  end if;

  if new.mood_at is distinct from old.mood_at then
    new.mood_at := greatest(least(clock_timestamp(), new.mood_at), v_from);
  elsif new.mood is distinct from old.mood then
    new.mood_at := greatest(clock_timestamp(), v_from);
  end if;

  if new.location_at is distinct from old.location_at then
    new.location_at := greatest(least(clock_timestamp(), new.location_at), v_from);
  elsif new.location_label is distinct from old.location_label then
    new.location_at := greatest(clock_timestamp(), v_from);
  end if;
  return new;
end;
$$;

revoke all on function public.stamp_day_details_at() from anon, public;

create trigger day_pages_details_at
  before insert or update on public.day_pages
  for each row execute function public.stamp_day_details_at();

create or replace function public.set_day_detail(
  p_couple_id uuid,
  p_local_date date,
  p_field text,
  p_value text,
  p_edited_at timestamptz
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_day uuid := public.ensure_day_page(p_couple_id, p_local_date);
begin
  if p_field = 'mood' then
    update public.day_pages
    set mood = p_value, mood_at = p_edited_at
    where id = v_day
      and (mood is distinct from p_value
        or not public.in_member_history(couple_id, mood_at));
  elsif p_field = 'location' then
    update public.day_pages
    set location_label = p_value, location_at = p_edited_at
    where id = v_day
      and (location_label is distinct from p_value
        or not public.in_member_history(couple_id, location_at));
  else
    raise exception 'unknown_field' using errcode = '22023';
  end if;
end;
$$;

create or replace function public.day_details(
  p_couple_id uuid,
  p_after uuid,
  p_limit integer
)
returns table (
  id uuid,
  local_date date,
  mood text,
  mood_at timestamptz,
  location_label text,
  location_at timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  select
    d.id,
    d.local_date,
    case when v.mood_seen then d.mood end,
    case when v.mood_seen then d.mood_at end,
    case when v.location_seen then d.location_label end,
    case when v.location_seen then d.location_at end
  from public.day_pages d
  cross join lateral (
    select
      d.mood_at is not null
        and public.in_member_history(d.couple_id, d.mood_at) as mood_seen,
      d.location_at is not null
        and public.in_member_history(d.couple_id, d.location_at) as location_seen
  ) v
  where d.couple_id = p_couple_id
    and (p_after is null or d.id > p_after)
    and (v.mood_seen or v.location_seen)
  order by d.id
  limit p_limit;
$$;

revoke all on function public.set_day_detail(uuid, date, text, text, timestamptz) from anon, public;
revoke all on function public.day_details(uuid, uuid, integer) from anon, public;
grant execute on function public.set_day_detail(uuid, date, text, text, timestamptz) to authenticated;
grant execute on function public.day_details(uuid, uuid, integer) to authenticated;
