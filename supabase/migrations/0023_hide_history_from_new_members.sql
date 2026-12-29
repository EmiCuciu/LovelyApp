create table public.couple_departures (
  couple_id uuid primary key references public.couples (id) on delete cascade
);

alter table public.couple_departures enable row level security;

alter table public.memberships add column history_from timestamptz;

insert into public.couple_departures (couple_id)
select distinct couple_id from public.memberships where status <> 'active';

update public.memberships m
set history_from = m.joined_at
where m.status = 'active'
  and m.couple_id in (select couple_id from public.couple_departures)
  and exists (
    select 1
    from public.memberships earlier
    where earlier.couple_id = m.couple_id
      and earlier.status = 'active'
      and earlier.joined_at < m.joined_at
  );

create or replace function public.set_member_history_from()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.status = 'active'
    and (tg_op = 'INSERT' or old.status <> 'active')
  then
    new.history_from := case
      when exists (
        select 1 from public.couple_departures d where d.couple_id = new.couple_id
      ) then clock_timestamp()
    end;
  end if;
  return new;
end;
$$;

create or replace function public.record_departure()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if old.status = 'active' and (tg_op = 'DELETE' or new.status <> 'active') then
    insert into public.couple_departures (couple_id)
    select c.id from public.couples c where c.id = old.couple_id
    on conflict (couple_id) do nothing;
  end if;
  return null;
end;
$$;

revoke all on function public.set_member_history_from() from anon, public;
revoke all on function public.record_departure() from anon, public;

create trigger memberships_history_from
  before insert or update of status on public.memberships
  for each row execute function public.set_member_history_from();

create trigger memberships_record_departure
  after update of status or delete on public.memberships
  for each row execute function public.record_departure();

alter table public.memory_entries add column history_at timestamptz;
alter table public.milestones add column history_at timestamptz;
alter table public.media_attachments add column history_at timestamptz;

alter table public.memory_entries disable trigger user;
alter table public.milestones disable trigger user;
alter table public.media_attachments disable trigger user;

update public.memory_entries set history_at = least(created_at, now());
update public.milestones set history_at = least(created_at, now());
update public.media_attachments set history_at = least(created_at, now());

alter table public.memory_entries enable trigger user;
alter table public.milestones enable trigger user;
alter table public.media_attachments enable trigger user;

alter table public.memory_entries alter column history_at set not null;
alter table public.milestones alter column history_at set not null;
alter table public.media_attachments alter column history_at set not null;

create or replace function public.stamp_history_at()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if tg_op = 'UPDATE' then
    new.history_at := old.history_at;
  else
    new.history_at := greatest(
      least(clock_timestamp(), new.created_at),
      (
        select m.history_from
        from public.memberships m
        where m.couple_id = new.couple_id
          and m.user_id = (select auth.uid())
          and m.status = 'active'
      )
    );
  end if;
  return new;
end;
$$;

revoke all on function public.stamp_history_at() from anon, public;

create trigger memory_entries_history_at
  before insert or update on public.memory_entries
  for each row execute function public.stamp_history_at();

create trigger milestones_history_at
  before insert or update on public.milestones
  for each row execute function public.stamp_history_at();

create trigger media_attachments_history_at
  before insert or update on public.media_attachments
  for each row execute function public.stamp_history_at();

create or replace function public.in_member_history(
  p_couple_id uuid,
  p_history_at timestamptz
)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.memberships m
    where m.couple_id = p_couple_id
      and m.user_id = (select auth.uid())
      and m.status = 'active'
      and (m.history_from is null or p_history_at >= m.history_from)
  );
$$;

create or replace function public.can_read_entry_body(e public.memory_entries)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select
    public.in_member_history(e.couple_id, e.history_at)
    and (
      e.author_id = (select auth.uid())
      or e.visibility = 'shared'
      or (
        e.deleted_at is null
        and (
          (
            e.visibility = 'sealed'
            and (
              e.revealed_at is not null
              or (
                e.kind = 'capsule'
                and e.reveal_date is not null
                and e.reveal_date <= public.couple_today(e.couple_id)
              )
            )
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
    public.in_member_history(couple_id, history_at)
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

drop policy entries_update on public.memory_entries;

create policy entries_update on public.memory_entries
  for update using (
    author_id = (select auth.uid())
    and public.in_member_history(couple_id, history_at)
  )
  with check (
    author_id = (select auth.uid())
    and public.is_couple_member(couple_id)
  );

drop policy entries_delete on public.memory_entries;

create policy entries_delete on public.memory_entries
  for delete using (
    author_id = (select auth.uid())
    and public.in_member_history(couple_id, history_at)
  );

drop policy milestones_member on public.milestones;

create policy milestones_member on public.milestones
  for all using (public.in_member_history(couple_id, history_at))
  with check (public.in_member_history(couple_id, history_at));

drop policy day_pages_select on public.day_pages;

create policy day_pages_select on public.day_pages
  for select using (
    public.is_couple_member(couple_id)
    and (
      public.in_member_history(couple_id, null)
      or exists (
        select 1 from public.memory_entries e where e.day_id = day_pages.id
      )
      or exists (
        select 1 from public.media_attachments ma where ma.day_id = day_pages.id
      )
    )
  );

drop policy day_pages_update on public.day_pages;

create policy day_pages_update on public.day_pages
  for update using (
    public.is_couple_member(couple_id)
    and (
      public.in_member_history(couple_id, null)
      or exists (
        select 1 from public.memory_entries e where e.day_id = day_pages.id
      )
      or exists (
        select 1 from public.media_attachments ma where ma.day_id = day_pages.id
      )
    )
  )
  with check (public.is_couple_member(couple_id));

create or replace function public.ensure_day_page(
  p_couple_id uuid,
  p_local_date date
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_day uuid;
begin
  if not public.is_couple_member(p_couple_id) then
    raise exception 'not_a_member' using errcode = '42501';
  end if;

  insert into public.day_pages (couple_id, local_date)
  values (p_couple_id, p_local_date)
  on conflict (couple_id, local_date) do nothing;

  select d.id into v_day
  from public.day_pages d
  where d.couple_id = p_couple_id and d.local_date = p_local_date;

  return v_day;
end;
$$;

drop policy media_select on public.media_attachments;

create policy media_select on public.media_attachments
  for select using (
    public.in_member_history(couple_id, history_at)
    and (
      owner_id = (select auth.uid())
      or (
        deleted_at is null
        and entry_id is null
      )
      or exists (
        select 1 from public.memory_entries e
        where e.id = media_attachments.entry_id
          and public.can_read_entry_body(e)
          and (
            media_attachments.deleted_at is null
            or (e.deleted_at is not null and e.visibility = 'shared')
          )
      )
    )
  );

drop policy media_update on public.media_attachments;

create policy media_update on public.media_attachments
  for update using (
    owner_id = (select auth.uid())
    and public.in_member_history(couple_id, history_at)
    and (
      public.media_attachment_target_ok(
        couple_id, entry_id, day_id, storage_path, thumb_path
      )
      or public.media_owner_path_ok(
        id, owner_id, couple_id, entry_id, storage_path, thumb_path
      )
    )
  )
  with check (
    owner_id = (select auth.uid())
    and (
      public.media_attachment_target_ok(
        couple_id, entry_id, day_id, storage_path, thumb_path
      )
      or public.media_owner_path_ok(
        id, owner_id, couple_id, entry_id, storage_path, thumb_path
      )
    )
  );

drop policy media_delete on public.media_attachments;

create policy media_delete on public.media_attachments
  for delete using (
    owner_id = (select auth.uid())
    and public.in_member_history(couple_id, history_at)
  );

drop policy comments_delete on public.comments;

create policy comments_delete on public.comments
  for delete using (
    author_id = (select auth.uid())
    and exists (
      select 1 from public.memory_entries e where e.id = comments.entry_id
    )
  );

drop policy reactions_delete on public.reactions;

create policy reactions_delete on public.reactions
  for delete using (
    author_id = (select auth.uid())
    and exists (
      select 1 from public.memory_entries e where e.id = reactions.entry_id
    )
  );

drop policy memberships_select on public.memberships;

create policy memberships_select on public.memberships
  for select using (
    user_id = (select auth.uid())
    or (status = 'active' and public.is_couple_member(couple_id))
    or public.in_member_history(couple_id, null)
  );

create or replace function public.can_see_deleted_profile(
  p_profile uuid,
  p_deleted_at timestamptz
)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.memberships mine
    join public.memberships theirs on theirs.couple_id = mine.couple_id
    where mine.user_id = (select auth.uid())
      and mine.status = 'active'
      and theirs.user_id = p_profile
      and (mine.history_from is null or p_deleted_at >= mine.history_from)
  );
$$;

revoke all on function public.can_see_deleted_profile(uuid, timestamptz) from anon, public;
grant execute on function public.can_see_deleted_profile(uuid, timestamptz) to authenticated;

drop policy profiles_select_deleted on public.profiles;

create policy profiles_select_deleted on public.profiles
  for select to authenticated
  using (
    deleted_at is not null
    and public.can_see_deleted_profile(id, deleted_at)
  );

drop policy memories_read on storage.objects;

create policy memories_read on storage.objects
  for select using (
    bucket_id = 'memories'
    and public.is_couple_member(public.object_couple_id(name))
    and (
      (
        owner_id = (select auth.uid())::text
        and public.in_member_history(public.object_couple_id(name), created_at)
      )
      or exists (
        select 1
        from public.media_attachments ma
        where (ma.storage_path = name or ma.thumb_path = name)
          and ma.couple_id = public.object_couple_id(name)
          and case
            when (storage.foldername(name))[3] is null
              then public.object_ref_id(name) = coalesce(ma.entry_id, ma.day_id)
            else (storage.foldername(name))[2] = ma.owner_id::text
              and (storage.foldername(name))[3] = ma.id::text
          end
          and (
            (
              ma.entry_id is not null
              and exists (
                select 1
                from public.memory_entries e
                where e.id = ma.entry_id
                  and public.can_read_entry_body(e)
                  and (
                    ma.deleted_at is null
                    or (e.deleted_at is not null and e.visibility = 'shared')
                  )
              )
            )
            or (ma.entry_id is null and ma.day_id is not null and ma.deleted_at is null)
          )
      )
    )
  );

drop policy memories_delete on storage.objects;

create policy memories_delete on storage.objects
  for delete using (
    bucket_id = 'memories'
    and owner_id = (select auth.uid())::text
    and public.in_member_history(public.object_couple_id(name), created_at)
  );

create or replace function public.refuse_update_outside_history()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if (select auth.uid()) is not null
    and not public.in_member_history(old.couple_id, old.history_at)
  then
    raise exception 'entry_not_found' using errcode = 'P0002';
  end if;
  return new;
end;
$$;

revoke all on function public.refuse_update_outside_history() from anon, public;

create trigger memory_entries_03_refuse_outside_history
  before update on public.memory_entries
  for each row execute function public.refuse_update_outside_history();

create or replace function public.reveal_ready_perspective_pair(
  p_entry_id uuid,
  p_uid uuid,
  p_day_id uuid,
  p_couple_id uuid
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := (select auth.uid());
  v_shared_from timestamptz;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;

  if p_uid is null or p_uid <> v_uid then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;

  if not public.is_couple_member(p_couple_id) then
    raise exception 'not_a_member' using errcode = '42501';
  end if;

  select coalesce(max(m.history_from), '-infinity') into v_shared_from
  from public.memberships m
  where m.couple_id = p_couple_id and m.status = 'active';

  perform 1
  from public.memory_entries e
  where e.id = p_entry_id
    and e.author_id = v_uid
    and e.day_id = p_day_id
    and e.couple_id = p_couple_id
    and e.kind = 'perspective'
    and e.visibility = 'sealed'
    and e.deleted_at is null;

  if not found then
    raise exception 'not_entry_author' using errcode = '42501';
  end if;

  if exists (
    select 1
    from public.memory_entries mine
    join public.memory_entries p
      on p.day_id = mine.day_id and p.couple_id = mine.couple_id
    where mine.id = p_entry_id
      and mine.history_at >= v_shared_from
      and p.history_at >= v_shared_from
      and p.kind = 'perspective'
      and p.visibility = 'sealed'
      and p.author_id <> v_uid
      and p.deleted_at is null
      and (
        p.sealed_state in ('ready', 'revealed')
        or p.revealed_at is not null
      )
  ) then
    update public.memory_entries e
    set revealed_at = coalesce(e.revealed_at, now()),
        sealed_state = 'revealed'
    where e.id = p_entry_id
       or (
         e.day_id = p_day_id
         and e.couple_id = p_couple_id
         and e.kind = 'perspective'
         and e.visibility = 'sealed'
         and e.author_id <> v_uid
         and e.deleted_at is null
         and e.history_at >= v_shared_from
         and (
           e.sealed_state in ('ready', 'revealed')
           or e.revealed_at is not null
         )
       );
  end if;
end;
$$;
