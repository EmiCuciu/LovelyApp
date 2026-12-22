-- Capsule reveals follow the couple's local calendar date instead of the
-- server's UTC current_date. Applies on top of 0001_core.sql through
-- 0005_two_perspectives_reveal.sql; never edit an applied migration.

-- ---------------------------------------------------------------- 1. couple local date

-- The local date for a couple at p_at (default now()). Tests pass a fixed
-- timestamp to exercise midnight and DST boundaries.
create or replace function public.couple_today(
  p_couple_id uuid,
  p_at timestamptz default now()
)
returns date
language sql
stable
security definer
set search_path = public
as $$
  select (p_at at time zone c.timezone)::date
  from public.couples c
  where c.id = p_couple_id;
$$;

revoke all on function public.couple_today(uuid, timestamptz) from anon, public;
grant execute on function public.couple_today(uuid, timestamptz) to authenticated;

-- ---------------------------------------------------------------- 2. reveal checks

-- Keep the sealed-perspective and revealed_at branches unchanged; only the
-- secret capsule reveal_date comparison moves to the couple's local date.
create or replace function public.can_read_entry_body(e public.memory_entries)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select
    public.is_couple_member(e.couple_id)
    and (
      e.author_id = (select auth.uid())
      or e.visibility = 'shared'
      or (
        e.deleted_at is null
        and (
          (
            e.visibility = 'sealed'
            and e.revealed_at is not null
          )
          or (
            e.visibility = 'secret_capsule'
            and (
              e.revealed_at is not null
              or (
                e.reveal_date is not null
                and e.reveal_date <= public.couple_today(e.couple_id)
              )
            )
          )
        )
      )
    );
$$;

drop policy entries_select on public.memory_entries;

create policy entries_select on public.memory_entries
  for select to authenticated
  using (
    public.is_couple_member(couple_id)
    and (
      author_id = (select auth.uid())
      or visibility = 'shared'
      or (
        deleted_at is null
        and (
          visibility = 'sealed'
          or (
            visibility = 'secret_capsule'
            and reveal_date is not null
            and reveal_date <= public.couple_today(couple_id)
          )
        )
      )
    )
  );

-- ---------------------------------------------------------------- 3. timezone validation

alter table public.couples
  alter column timezone set default 'Europe/Bucharest';

create or replace function public.validate_couple_timezone()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.timezone is null
    or not exists (
      select 1
      from pg_catalog.pg_timezone_names tz
      where tz.name = new.timezone
    )
  then
    raise exception 'invalid_timezone' using errcode = '23514';
  end if;

  return new;
end;
$$;

revoke all on function public.validate_couple_timezone() from anon, public;
grant execute on function public.validate_couple_timezone() to authenticated, service_role;

create trigger couples_validate_timezone
  before insert or update of timezone on public.couples
  for each row execute function public.validate_couple_timezone();

-- ---------------------------------------------------------------- 4. couple setup timezone

-- Existing one-argument callers keep working through the default. Drop the old
-- single-argument signature first so the overload is not ambiguous.
drop function public.create_couple(text);

create or replace function public.create_couple(
  p_name text default null,
  p_timezone text default 'Europe/Bucharest'
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_couple uuid;
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;

  if exists (
    select 1 from public.memberships
    where user_id = v_uid and status = 'active'
  ) then
    raise exception 'already_in_couple' using errcode = '23505';
  end if;

  insert into public.couples (name, timezone)
  values (p_name, p_timezone)
  returning id into v_couple;

  insert into public.memberships (couple_id, user_id, status)
  values (v_couple, v_uid, 'active');

  return v_couple;
end;
$$;

revoke all on function public.create_couple(text, text) from anon, public;
grant execute on function public.create_couple(text, text) to authenticated;
