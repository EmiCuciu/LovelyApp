-- Cross-couple integrity, day-page deletion protection, couple-visible shared
-- trash and immutable entry identity. Applies on top of 0001_core.sql and
-- 0002_entries_soft_delete.sql; never edit an applied migration.

-- ---------------------------------------------------------------- 1. day pages

-- Day-page rows are created, read and edited by couple members, never deleted
-- by clients. Deleting a day page must not cascade into partner entries.
drop policy day_pages_member on public.day_pages;

create policy day_pages_select on public.day_pages
  for select using (public.is_couple_member(couple_id));

create policy day_pages_insert on public.day_pages
  for insert with check (public.is_couple_member(couple_id));

create policy day_pages_update on public.day_pages
  for update using (public.is_couple_member(couple_id))
  with check (public.is_couple_member(couple_id));

alter table public.memory_entries
  drop constraint memory_entries_day_id_fkey,
  add constraint memory_entries_day_id_fkey
    foreign key (day_id) references public.day_pages (id) on delete restrict;

alter table public.media_attachments
  drop constraint media_attachments_day_id_fkey,
  add constraint media_attachments_day_id_fkey
    foreign key (day_id) references public.day_pages (id) on delete restrict;

-- ---------------------------------------------------------------- 2. cross-couple integrity

-- SECURITY DEFINER so validation sees referenced rows across RLS and reports
-- a genuine mismatch instead of hiding it behind the caller's RLS filter.
create or replace function public.enforce_cross_couple_integrity()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if tg_table_name = 'memory_entries' then
    if not exists (
      select 1 from public.day_pages d
      where d.id = new.day_id and d.couple_id = new.couple_id
    ) then
      raise exception 'cross_couple_mismatch' using errcode = '23514';
    end if;
  elsif tg_table_name = 'media_attachments' then
    if new.day_id is not null and not exists (
      select 1 from public.day_pages d
      where d.id = new.day_id and d.couple_id = new.couple_id
    ) then
      raise exception 'cross_couple_mismatch' using errcode = '23514';
    end if;

    if new.entry_id is not null then
      if not exists (
        select 1 from public.memory_entries e
        where e.id = new.entry_id and e.couple_id = new.couple_id
      ) then
        raise exception 'cross_couple_mismatch' using errcode = '23514';
      end if;

      if new.day_id is not null and exists (
        select 1 from public.memory_entries e
        where e.id = new.entry_id and e.day_id <> new.day_id
      ) then
        raise exception 'cross_couple_mismatch' using errcode = '23514';
      end if;
    end if;
  elsif tg_table_name in ('comments', 'reactions') then
    if not exists (
      select 1 from public.memory_entries e
      where e.id = new.entry_id and e.couple_id = new.couple_id
    ) then
      raise exception 'cross_couple_mismatch' using errcode = '23514';
    end if;
  elsif tg_table_name = 'day_pages' then
    if new.cover_media_id is not null and not exists (
      select 1 from public.media_attachments ma
      where ma.id = new.cover_media_id
        and ma.couple_id = new.couple_id
        and ma.deleted_at is null
    ) then
      raise exception 'cross_couple_mismatch' using errcode = '23514';
    end if;
  end if;

  return new;
end;
$$;

create trigger memory_entries_couple_integrity
  before insert or update on public.memory_entries
  for each row execute function public.enforce_cross_couple_integrity();

create trigger media_attachments_couple_integrity
  before insert or update on public.media_attachments
  for each row execute function public.enforce_cross_couple_integrity();

create trigger comments_couple_integrity
  before insert or update on public.comments
  for each row execute function public.enforce_cross_couple_integrity();

create trigger reactions_couple_integrity
  before insert or update on public.reactions
  for each row execute function public.enforce_cross_couple_integrity();

create trigger day_pages_couple_integrity
  before insert or update on public.day_pages
  for each row execute function public.enforce_cross_couple_integrity();

-- ---------------------------------------------------------------- 3. couple-visible shared trash

-- Authors keep seeing their own trashed entries; partners see trashed shared
-- entries so couple-visible trash syncs and can be restored from both devices.
drop policy entries_select on public.memory_entries;

create policy entries_select on public.memory_entries
  for select using (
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
            and reveal_date <= current_date
          )
        )
      )
    )
  );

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
        and e.visibility in ('sealed', 'secret_capsule')
        and (
          e.revealed_at is not null
          or (e.reveal_date is not null and e.reveal_date <= current_date)
        )
      )
    );
$$;

drop policy media_select on public.media_attachments;

create policy media_select on public.media_attachments
  for select using (
    public.is_couple_member(couple_id)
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

-- Storage reads follow the same couple-visible shared trash rule.
drop policy memories_read on storage.objects;

create policy memories_read on storage.objects
  for select using (
    bucket_id = 'memories'
    and public.is_couple_member(public.object_couple_id(name))
    and (
      owner_id = (select auth.uid())::text
      or exists (
        select 1
        from public.media_attachments ma
        where (ma.storage_path = name or ma.thumb_path = name)
          and ma.couple_id = public.object_couple_id(name)
          and public.object_ref_id(name) = coalesce(ma.entry_id, ma.day_id)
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

-- ---------------------------------------------------------------- 4. immutable entry identity

create or replace function public.protect_memory_entry_identity()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.couple_id is distinct from old.couple_id
    or new.author_id is distinct from old.author_id
    or new.day_id is distinct from old.day_id
    or new.kind is distinct from old.kind
    or new.created_at is distinct from old.created_at
  then
    raise exception 'memory_entry_identity_immutable' using errcode = '23514';
  end if;

  new.revision := old.revision + 1;
  return new;
end;
$$;

revoke all on function public.enforce_cross_couple_integrity() from anon, public;
grant execute on function public.enforce_cross_couple_integrity() to authenticated, service_role;

-- Trigger names sort alphabetically; this one must run before
-- memory_entries_couple_integrity for identity rewrites.
create trigger memory_entries_00_immutable_identity
  before update on public.memory_entries
  for each row execute function public.protect_memory_entry_identity();
