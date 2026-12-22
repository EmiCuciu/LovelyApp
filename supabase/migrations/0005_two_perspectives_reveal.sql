-- Server-side two-perspectives reveal: ready state, mutual unlock and early
-- self reveal. Applies on top of 0001_core.sql through
-- 0004_write_gates_cover_cleanup.sql; never edit an applied migration.
--
-- Pairing rule: two sealed perspective entries (kind = 'perspective',
-- visibility = 'sealed') written by different members of the same couple on the
-- same day page form a pair. This reuses day_id + kind instead of adding a
-- separate perspective_group column.
--
-- Body editing rule: a perspective body is locked as soon as its entry is
-- ready or revealed. The author must not be able to edit (or delete) text
-- after marking it ready, and the sealed state cannot move backwards to draft.

-- ---------------------------------------------------------------- 1. sealed bodies unlock only on reveal

-- Sealed perspectives unlock through revealed_at only (both ready or author
-- early reveal). A reveal_date on a sealed perspective must not let the partner
-- read it early. Secret capsules keep their reveal_date rule.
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
              or (e.reveal_date is not null and e.reveal_date <= current_date)
            )
          )
        )
      )
    );
$$;

-- ---------------------------------------------------------------- 2. reveal RPCs

-- Author marks their own perspective ready. When the partner's perspective for
-- the same day is also ready (or already revealed), both entries are revealed
-- in the same transaction by setting revealed_at.
create or replace function public.mark_perspective_ready(p_entry_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := (select auth.uid());
  v_entry public.memory_entries;
  v_partner_ready boolean;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;

  select * into v_entry
  from public.memory_entries
  where id = p_entry_id;

  if not found then
    raise exception 'entry_not_found' using errcode = 'P0002';
  end if;

  if v_entry.author_id <> v_uid then
    raise exception 'not_entry_author' using errcode = '42501';
  end if;

  if v_entry.kind <> 'perspective' or v_entry.visibility <> 'sealed' then
    raise exception 'not_a_perspective' using errcode = '22023';
  end if;

  if v_entry.deleted_at is not null then
    raise exception 'entry_deleted' using errcode = '22023';
  end if;

  if not public.is_couple_member(v_entry.couple_id) then
    raise exception 'not_a_member' using errcode = '42501';
  end if;

  -- Lock every perspective row of the day in a stable order so both partners
  -- calling mark_perspective_ready at the same time serialize instead of
  -- missing each other's ready state.
  perform 1
  from public.memory_entries e
  where e.day_id = v_entry.day_id
    and e.couple_id = v_entry.couple_id
    and e.kind = 'perspective'
  order by e.id
  for update;

  select * into v_entry
  from public.memory_entries
  where id = p_entry_id;

  if v_entry.deleted_at is not null then
    raise exception 'entry_deleted' using errcode = '22023';
  end if;

  update public.memory_entries
  set sealed_state = case
        when sealed_state = 'revealed' or revealed_at is not null
          then 'revealed'::public.sealed_state
        else 'ready'::public.sealed_state
      end
  where id = p_entry_id;

  select exists (
    select 1
    from public.memory_entries p
    where p.day_id = v_entry.day_id
      and p.couple_id = v_entry.couple_id
      and p.kind = 'perspective'
      and p.visibility = 'sealed'
      and p.author_id <> v_uid
      and p.deleted_at is null
      and (
        p.sealed_state in ('ready', 'revealed')
        or p.revealed_at is not null
      )
  ) into v_partner_ready;

  if v_partner_ready then
    update public.memory_entries e
    set revealed_at = coalesce(e.revealed_at, now()),
        sealed_state = 'revealed'
    where e.id = p_entry_id
       or (
         e.day_id = v_entry.day_id
         and e.couple_id = v_entry.couple_id
         and e.kind = 'perspective'
         and e.visibility = 'sealed'
         and e.author_id <> v_uid
         and e.deleted_at is null
         and (
           e.sealed_state in ('ready', 'revealed')
           or e.revealed_at is not null
         )
       );
  end if;
end;
$$;

-- Author reveals only their own perspective early. The partner's entry is not
-- touched, so the partner's text stays hidden until they are ready too.
create or replace function public.reveal_my_perspective(p_entry_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := (select auth.uid());
  v_entry public.memory_entries;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;

  select * into v_entry
  from public.memory_entries
  where id = p_entry_id
  for update;

  if not found then
    raise exception 'entry_not_found' using errcode = 'P0002';
  end if;

  if v_entry.author_id <> v_uid then
    raise exception 'not_entry_author' using errcode = '42501';
  end if;

  if v_entry.kind <> 'perspective' or v_entry.visibility <> 'sealed' then
    raise exception 'not_a_perspective' using errcode = '22023';
  end if;

  if v_entry.deleted_at is not null then
    raise exception 'entry_deleted' using errcode = '22023';
  end if;

  if not public.is_couple_member(v_entry.couple_id) then
    raise exception 'not_a_member' using errcode = '42501';
  end if;

  update public.memory_entries
  set revealed_at = coalesce(revealed_at, now()),
      sealed_state = 'revealed'
  where id = p_entry_id;
end;
$$;

revoke all on function public.mark_perspective_ready(uuid) from anon, public;
revoke all on function public.reveal_my_perspective(uuid) from anon, public;
grant execute on function public.mark_perspective_ready(uuid) to authenticated;
grant execute on function public.reveal_my_perspective(uuid) to authenticated;

-- ---------------------------------------------------------------- 3. lock ready perspective state and body

-- A ready or revealed perspective cannot move back to draft and cannot lose
-- revealed_at, so the body lock below cannot be bypassed by editing metadata.
create or replace function public.protect_perspective_state()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if old.kind = 'perspective' and old.visibility = 'sealed' then
    if old.sealed_state in ('ready', 'revealed')
      and coalesce(new.sealed_state::text, 'draft') not in ('ready', 'revealed')
    then
      raise exception 'perspective_state_locked' using errcode = '23514';
    end if;

    if old.sealed_state = 'revealed' and new.sealed_state = 'ready' then
      raise exception 'perspective_state_locked' using errcode = '23514';
    end if;

    if old.revealed_at is not null and new.revealed_at is null then
      raise exception 'perspective_state_locked' using errcode = '23514';
    end if;
  end if;

  return new;
end;
$$;

revoke all on function public.protect_perspective_state() from anon, public;
grant execute on function public.protect_perspective_state() to authenticated, service_role;

create trigger memory_entries_01_protect_perspective_state
  before update on public.memory_entries
  for each row execute function public.protect_perspective_state();

-- Existing perspective bodies are read-only once ready or revealed. Inserts are
-- left allowed so a missing body row can still be created for an entry that was
-- already marked ready; deleting the body is blocked so that cannot be used to
-- replace the text.
create or replace function public.protect_perspective_body()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_entry public.memory_entries;
  v_entry_id uuid;
begin
  if tg_op = 'DELETE' then
    v_entry_id := old.entry_id;
  else
    v_entry_id := new.entry_id;
  end if;

  select * into v_entry
  from public.memory_entries
  where id = v_entry_id;

  if found
    and v_entry.kind = 'perspective'
    and v_entry.visibility = 'sealed'
    and (
      v_entry.sealed_state in ('ready', 'revealed')
      or v_entry.revealed_at is not null
    )
  then
    raise exception 'perspective_body_locked' using errcode = '23514';
  end if;

  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;

revoke all on function public.protect_perspective_body() from anon, public;
grant execute on function public.protect_perspective_body() to authenticated, service_role;

create trigger entry_bodies_protect_perspective_body
  before update or delete on public.entry_bodies
  for each row execute function public.protect_perspective_body();
