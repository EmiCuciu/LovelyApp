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
  if not public.is_couple_member(p_couple_id) then
    raise exception 'not_a_member' using errcode = '42501';
  end if;
  perform 1 from public.couples where id = p_couple_id for update;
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
