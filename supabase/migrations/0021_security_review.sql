-- Security review fix (issue #40): an invite code never lives longer than
-- 24 hours, whatever the caller asks.

create or replace function public.create_invite(
  p_couple_id uuid,
  p_ttl interval default '24 hours'
)
returns text
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_code text;
  v_active integer;
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;

  if not public.is_couple_member(p_couple_id) then
    raise exception 'not_a_member' using errcode = '42501';
  end if;

  perform 1 from public.couples where id = p_couple_id for update;

  select count(*) into v_active
  from public.memberships
  where couple_id = p_couple_id and status = 'active';

  if v_active >= 2 then
    raise exception 'couple_full' using errcode = '23514';
  end if;

  update public.invites
  set expires_at = now()
  where couple_id = p_couple_id and used_at is null and expires_at > now();

  v_code := encode(gen_random_bytes(16), 'hex');

  insert into public.invites (couple_id, code_hash, created_by, expires_at)
  values (
    p_couple_id,
    encode(digest(v_code, 'sha256'), 'hex'),
    v_uid,
    now() + least(p_ttl, interval '24 hours')
  );

  return v_code;
end;
$$;

revoke all on function public.create_invite(uuid, interval) from anon, public;
grant execute on function public.create_invite(uuid, interval) to authenticated;
