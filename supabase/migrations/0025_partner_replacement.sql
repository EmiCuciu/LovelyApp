create table public.partner_replacements (
  couple_id uuid primary key references public.couples (id) on delete cascade,
  requested_by uuid not null references public.profiles (id) on delete cascade,
  ready_at timestamptz not null,
  expires_at timestamptz not null
);

create index partner_replacements_requested_by_idx
  on public.partner_replacements (requested_by);

alter table public.partner_replacements enable row level security;

create policy partner_replacements_select on public.partner_replacements
  for select to authenticated using (public.is_couple_member(couple_id));

create or replace function public.partner_replacement_cooling_off()
returns interval
language sql
immutable
set search_path = public
as $$ select interval '14 days' $$;

create or replace function public.partner_replacement_confirm_window()
returns interval
language sql
immutable
set search_path = public
as $$ select interval '7 days' $$;

create or replace function public.password_confirmation_lifetime()
returns interval
language sql
immutable
set search_path = public
as $$ select interval '10 minutes' $$;

create or replace function public.require_recent_password()
returns void
language plpgsql
stable
set search_path = public
as $$
begin
  if not exists (
    select 1
    from jsonb_array_elements(coalesce((select auth.jwt()) -> 'amr', '[]')) a
    where a ->> 'method' = 'password'
      and to_timestamp((a ->> 'timestamp')::bigint)
        > now() - public.password_confirmation_lifetime()
  ) then
    raise exception 'reauthentication_required' using errcode = '42501';
  end if;
end;
$$;

create or replace function public.lock_own_couple(p_couple_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  perform 1 from public.couples where id = p_couple_id for update;
  if not public.is_couple_member(p_couple_id) then
    raise exception 'not_a_member' using errcode = '42501';
  end if;
end;
$$;

create or replace function public.leave_couple(p_couple_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  perform public.lock_own_couple(p_couple_id);
  update public.memberships
  set status = 'left'
  where couple_id = p_couple_id
    and user_id = (select auth.uid())
    and status = 'active';
end;
$$;

create or replace function public.request_partner_replacement(p_couple_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_ready timestamptz := now() + public.partner_replacement_cooling_off();
begin
  perform public.lock_own_couple(p_couple_id);
  perform public.require_recent_password();

  if (
    select count(*) from public.memberships
    where couple_id = p_couple_id and status = 'active'
  ) < 2 then
    raise exception 'no_partner' using errcode = 'P0002';
  end if;

  delete from public.partner_replacements
  where couple_id = p_couple_id and expires_at <= now();

  insert into public.partner_replacements (couple_id, requested_by, ready_at, expires_at)
  values (
    p_couple_id,
    (select auth.uid()),
    v_ready,
    v_ready + public.partner_replacement_confirm_window()
  )
  on conflict (couple_id) do nothing;

  if not found then
    raise exception 'replacement_pending' using errcode = '23505';
  end if;

  update public.couples set updated_at = now() where id = p_couple_id;
end;
$$;

create or replace function public.cancel_partner_replacement(p_couple_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  perform public.lock_own_couple(p_couple_id);
  delete from public.partner_replacements where couple_id = p_couple_id;
  update public.couples set updated_at = now() where id = p_couple_id;
end;
$$;

create or replace function public.confirm_partner_replacement(p_couple_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := (select auth.uid());
  v_ready timestamptz;
begin
  perform public.lock_own_couple(p_couple_id);
  perform public.require_recent_password();

  select ready_at into v_ready
  from public.partner_replacements
  where couple_id = p_couple_id
    and requested_by = v_uid
    and expires_at > now();

  if not found then
    raise exception 'replacement_not_found' using errcode = 'P0002';
  end if;

  if v_ready > now() then
    raise exception 'replacement_not_ready' using errcode = '22023';
  end if;

  update public.memberships
  set status = 'left'
  where couple_id = p_couple_id and user_id <> v_uid and status = 'active';
end;
$$;

create or replace function public.drop_partner_replacement()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if old.status = 'active' and (tg_op = 'DELETE' or new.status <> 'active') then
    delete from public.partner_replacements where couple_id = old.couple_id;
  end if;
  return null;
end;
$$;

create trigger memberships_drop_partner_replacement
  after update of status or delete on public.memberships
  for each row execute function public.drop_partner_replacement();

revoke all on function public.require_recent_password() from anon, public, authenticated;
revoke all on function public.lock_own_couple(uuid) from anon, public, authenticated;
revoke all on function public.drop_partner_replacement() from anon, public, authenticated;
revoke all on function public.request_partner_replacement(uuid) from anon, public;
revoke all on function public.cancel_partner_replacement(uuid) from anon, public;
revoke all on function public.confirm_partner_replacement(uuid) from anon, public;
grant execute on function public.request_partner_replacement(uuid) to authenticated;
grant execute on function public.cancel_partner_replacement(uuid) to authenticated;
grant execute on function public.confirm_partner_replacement(uuid) to authenticated;

alter table public.couples
  add column name_at timestamptz,
  add column anniversary_at timestamptz;

alter table public.couples disable trigger user;

update public.couples
set name_at = case when name is not null then created_at end,
    anniversary_at = case when anniversary_date is not null then created_at end;

alter table public.couples enable trigger user;

revoke select on public.couples from anon, authenticated;
grant select (id, timezone, created_at, updated_at) on public.couples to authenticated;
revoke update on public.couples from anon, authenticated;
grant update (name, anniversary_date, timezone) on public.couples to authenticated;

create or replace function public.stamp_couple_name_at()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_hidden boolean := false;
begin
  if tg_op = 'INSERT' then
    new.name_at := case when new.name is not null then clock_timestamp() end;
    return new;
  end if;

  if (select auth.uid()) is not null then
    v_hidden := old.name is not null
      and not public.in_member_history(old.id, old.name_at);
  end if;

  if v_hidden and new.name is null then
    new.name := old.name;
  elsif v_hidden or new.name is distinct from old.name then
    new.name_at := clock_timestamp();
  end if;
  return new;
end;
$$;

revoke all on function public.stamp_couple_name_at() from anon, public;

create trigger couples_name_at
  before insert or update of name on public.couples
  for each row execute function public.stamp_couple_name_at();

create or replace function public.stamp_couple_anniversary_at()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_hidden boolean := false;
begin
  if tg_op = 'INSERT' then
    new.anniversary_at := case when new.anniversary_date is not null then clock_timestamp() end;
    return new;
  end if;

  if (select auth.uid()) is not null then
    v_hidden := old.anniversary_date is not null
      and not public.in_member_history(old.id, old.anniversary_at);
  end if;

  if v_hidden and new.anniversary_date is null then
    new.anniversary_date := old.anniversary_date;
  elsif v_hidden or new.anniversary_date is distinct from old.anniversary_date then
    new.anniversary_at := clock_timestamp();
  end if;
  return new;
end;
$$;

revoke all on function public.stamp_couple_anniversary_at() from anon, public;

create trigger couples_anniversary_at
  before insert or update of anniversary_date on public.couples
  for each row execute function public.stamp_couple_anniversary_at();

create or replace function public.couple_details(p_couple_id uuid)
returns table (name text, anniversary_date date, timezone text)
language sql
stable
security definer
set search_path = public
as $$
  select
    case when public.in_member_history(c.id, c.name_at) then c.name end,
    case when public.in_member_history(c.id, c.anniversary_at)
      then c.anniversary_date end,
    c.timezone
  from public.couples c
  where c.id = p_couple_id and public.is_couple_member(c.id);
$$;

revoke all on function public.couple_details(uuid) from anon, public;
grant execute on function public.couple_details(uuid) to authenticated;
