-- Account deletion (issue #13). Live shared entries stay for an active partner
-- under an anonymised profile; everything else the account owns is removed.

alter table public.profiles add column deleted_at timestamptz;

alter table public.profiles drop constraint profiles_id_fkey;

create or replace function public.drop_profile_of_deleted_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  delete from public.profiles where id = old.id and deleted_at is null;
  return old;
end;
$$;

revoke all on function public.drop_profile_of_deleted_user() from public, anon, authenticated;

create trigger on_auth_user_deleted
  after delete on auth.users
  for each row execute function public.drop_profile_of_deleted_user();

create or replace function public.protect_deleted_profile()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if current_user in ('anon', 'authenticated')
    and (old.deleted_at is not null or new.deleted_at is not null)
  then
    raise exception 'permission_denied' using errcode = '42501';
  end if;
  return new;
end;
$$;

create trigger profiles_protect_deleted
  before update on public.profiles
  for each row execute function public.protect_deleted_profile();

create policy profiles_select_deleted on public.profiles
  for select to authenticated
  using (
    deleted_at is not null
    and exists (
      select 1
      from public.memberships mine
      join public.memberships theirs on theirs.couple_id = mine.couple_id
      where mine.user_id = (select auth.uid())
        and mine.status = 'active'
        and theirs.user_id = profiles.id
    )
  );

create or replace function public.delete_account_data(p_user uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_couples uuid[];
  v_abandoned uuid[];
  v_entries uuid[];
begin
  if p_user is null then
    raise exception 'invalid_data' using errcode = '22023';
  end if;

  v_couples := array(
    select couple_id from public.memberships where user_id = p_user
  );
  perform 1 from public.couples where id = any(v_couples) order by id for update;

  update public.memberships set status = 'left' where user_id = p_user;

  v_entries := array(
    select e.id
    from public.memory_entries e
    where e.author_id = p_user
      and not (
        e.visibility = 'shared'
        and e.deleted_at is null
        and e.purged_at is null
        and exists (
          select 1 from public.memberships m
          where m.couple_id = e.couple_id
            and m.user_id <> p_user
            and m.status = 'active'
        )
      )
  );

  update public.media_attachments ma
  set entry_id = null, day_id = e.day_id
  from public.memory_entries e
  where ma.entry_id = e.id
    and e.id = any(v_entries)
    and ma.owner_id <> p_user;

  delete from public.media_attachments ma
  where ma.owner_id = p_user
    and not coalesce(
      ma.deleted_at is null
      and ma.entry_id in (
        select e.id from public.memory_entries e
        where e.author_id = p_user and e.id <> all(v_entries)
      ),
      false
    );

  delete from public.comments where author_id = p_user;
  delete from public.reactions where author_id = p_user;
  delete from public.memory_entries where id = any(v_entries);
  delete from public.invites where created_by = p_user;
  update public.invites set used_by = null where used_by = p_user;

  v_abandoned := array(
    select c.id
    from public.couples c
    where c.id = any(v_couples)
      and not exists (
        select 1
        from public.memberships m
        join public.profiles p on p.id = m.user_id
        where m.couple_id = c.id
          and m.user_id <> p_user
          and p.deleted_at is null
      )
  );
  delete from public.media_attachments where couple_id = any(v_abandoned);
  delete from public.memory_entries where couple_id = any(v_abandoned);
  delete from public.couples where id = any(v_abandoned);

  if exists (
    select 1
    from public.memberships mine
    join public.memberships theirs on theirs.couple_id = mine.couple_id
    where mine.user_id = p_user
      and theirs.user_id <> p_user
      and theirs.status = 'active'
  ) then
    update public.profiles
    set display_name = '',
        avatar_path = null,
        locale = 'en',
        deleted_at = coalesce(deleted_at, now())
    where id = p_user;
  else
    delete from public.profiles where id = p_user;
  end if;

  delete from public.profiles p
  where p.deleted_at is not null
    and not exists (select 1 from public.memberships m where m.user_id = p.id);
end;
$$;

create or replace function public.account_deletion_objects(p_user uuid)
returns text[]
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(array_agg(o.name order by o.name), '{}')
  from storage.objects o
  where o.bucket_id = 'memories'
    and (
      (
        (
          o.owner_id = p_user::text
          or (storage.foldername(o.name))[2] = p_user::text
        )
        and not exists (
          select 1 from public.media_attachments ma
          where ma.owner_id = p_user
            and (ma.storage_path = o.name or ma.thumb_path = o.name)
        )
      )
      or (
        public.object_couple_id(o.name) is not null
        and not exists (
          select 1 from public.couples c
          where c.id = public.object_couple_id(o.name)
        )
      )
    );
$$;

revoke all on function public.delete_account_data(uuid) from public, anon, authenticated;
revoke all on function public.account_deletion_objects(uuid) from public, anon, authenticated;
grant execute on function public.delete_account_data(uuid) to service_role;
grant execute on function public.account_deletion_objects(uuid) to service_role;
