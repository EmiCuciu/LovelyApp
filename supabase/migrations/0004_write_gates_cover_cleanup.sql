-- Review fixes on top of 0003_cross_couple_integrity.sql:
-- 1. Keep couple-visible shared trash read-only for writes (comments, reactions,
--    media attachments and storage uploads require a live entry).
-- 2. Enforce day_pages.cover_media_id integrity with a foreign key and clear
--    covers when the referenced media is soft-deleted, moved or hard-deleted.
-- 3. Provide a server-side cleanup path for empty day pages so abandoned pages
--    do not accumulate now that clients cannot delete day pages.

-- ---------------------------------------------------------------- 1. live-entry write gates

-- A media row may only target a live entry the caller can read, or an existing
-- day page in the same couple. Trashed shared entries stay readable but accept
-- no new or updated attachments.
create or replace function public.media_attachment_target_ok(
  p_couple uuid,
  p_entry uuid,
  p_day uuid,
  p_storage_path text,
  p_thumb_path text
)
returns boolean
language sql
stable
set search_path = public
as $$
  select
    (storage.foldername(p_storage_path))[1] = p_couple::text
    and (storage.foldername(p_storage_path))[2] = coalesce(p_entry, p_day)::text
    and (
      p_thumb_path is null
      or (
        (storage.foldername(p_thumb_path))[1] = p_couple::text
        and (storage.foldername(p_thumb_path))[2] = coalesce(p_entry, p_day)::text
      )
    )
    and (
      (
        p_entry is not null
        and exists (
          select 1
          from public.memory_entries e
          where e.id = p_entry
            and e.couple_id = p_couple
            and e.deleted_at is null
            and public.can_read_entry_body(e)
        )
      )
      or (
        p_entry is null
        and p_day is not null
        and exists (
          select 1
          from public.day_pages d
          where d.id = p_day
            and d.couple_id = p_couple
        )
      )
    );
$$;

revoke all on function public.media_attachment_target_ok(uuid, uuid, uuid, text, text) from anon, public;
grant execute on function public.media_attachment_target_ok(uuid, uuid, uuid, text, text) to authenticated;

drop policy comments_insert on public.comments;

create policy comments_insert on public.comments
  for insert with check (
    author_id = (select auth.uid())
    and public.is_couple_member(couple_id)
    and exists (
      select 1 from public.memory_entries e
      where e.id = comments.entry_id
        and e.deleted_at is null
        and public.can_read_entry_body(e)
    )
  );

drop policy reactions_insert on public.reactions;

create policy reactions_insert on public.reactions
  for insert with check (
    author_id = (select auth.uid())
    and public.is_couple_member(couple_id)
    and exists (
      select 1 from public.memory_entries e
      where e.id = reactions.entry_id
        and e.deleted_at is null
        and public.can_read_entry_body(e)
    )
  );

-- Uploads into an entry folder require the entry to be live; trashed shared
-- objects remain readable through memories_read but read-only for uploads.
drop policy memories_write on storage.objects;

create policy memories_write on storage.objects
  for insert with check (
    bucket_id = 'memories'
    and public.is_couple_member(public.object_couple_id(name))
    and (
      public.object_ref_id(name) is null
      or exists (
        select 1
        from public.memory_entries e
        where e.id = public.object_ref_id(name)
          and e.couple_id = public.object_couple_id(name)
          and e.deleted_at is null
          and public.can_read_entry_body(e)
      )
      or exists (
        select 1
        from public.day_pages d
        where d.id = public.object_ref_id(name)
          and d.couple_id = public.object_couple_id(name)
      )
    )
  );

-- ---------------------------------------------------------------- 2. day-page covers

-- Drop invalid covers already present before adding the foreign key.
update public.day_pages d
set cover_media_id = null
where d.cover_media_id is not null
  and not exists (
    select 1
    from public.media_attachments ma
    left join public.memory_entries e on e.id = ma.entry_id
    where ma.id = d.cover_media_id
      and ma.couple_id = d.couple_id
      and ma.deleted_at is null
      and (
        ma.day_id = d.id
        or (ma.entry_id is not null and e.day_id = d.id)
      )
  );

create index day_pages_cover_media_id_idx on public.day_pages (cover_media_id);

alter table public.day_pages
  add constraint day_pages_cover_media_id_fkey
  foreign key (cover_media_id) references public.media_attachments (id)
  on delete set null;

-- SECURITY DEFINER so validation sees referenced rows across RLS and reports
-- a genuine mismatch instead of hiding it behind the caller's RLS filter.
-- A cover must be live media from the same couple, and either belong to the
-- same day or be readable by the caller (for entry-attached media).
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
      select 1
      from public.media_attachments ma
      left join public.memory_entries e on e.id = ma.entry_id
      where ma.id = new.cover_media_id
        and ma.couple_id = new.couple_id
        and ma.deleted_at is null
        and (
          ma.day_id = new.id
          or (ma.entry_id is not null and e.day_id = new.id)
          or (
            case
              when ma.entry_id is null then true
              else public.can_read_entry_body(e)
            end
          )
        )
    ) then
      raise exception 'cross_couple_mismatch' using errcode = '23514';
    end if;
  end if;

  return new;
end;
$$;

-- Clear a day-page cover when its media is soft-deleted or moved so the cover
-- never points at deleted or out-of-day media. Hard deletes are handled by the
-- foreign key ON DELETE SET NULL above.
create or replace function public.sync_media_attachment_day_cover()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.deleted_at is not null then
    update public.day_pages
    set cover_media_id = null
    where cover_media_id = new.id;
    return new;
  end if;

  if new.couple_id is distinct from old.couple_id
    or new.day_id is distinct from old.day_id
    or new.entry_id is distinct from old.entry_id
  then
    update public.day_pages d
    set cover_media_id = null
    where d.cover_media_id = new.id
      and not exists (
        select 1
        from public.media_attachments ma
        left join public.memory_entries e on e.id = ma.entry_id
        where ma.id = new.id
          and ma.couple_id = d.couple_id
          and ma.deleted_at is null
          and (
            ma.day_id = d.id
            or (ma.entry_id is not null and e.day_id = d.id)
            or (
              case
                when ma.entry_id is null then true
                else public.can_read_entry_body(e)
              end
            )
          )
      );
  end if;

  return new;
end;
$$;

revoke all on function public.sync_media_attachment_day_cover() from anon, public;

create trigger media_attachments_day_cover_sync
  after update of deleted_at, day_id, entry_id, couple_id on public.media_attachments
  for each row execute function public.sync_media_attachment_day_cover();

-- ---------------------------------------------------------------- 3. empty day-page cleanup

-- Server-side cleanup for abandoned day pages. Clients still cannot delete day
-- pages directly; an authenticated caller only cleans empty pages in their own
-- couple, while service_role/postgres can run it across all couples.
create or replace function public.cleanup_empty_day_pages()
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_deleted integer;
  v_uid uuid := (select auth.uid());
  v_service boolean :=
    coalesce((select auth.jwt() ->> 'role'), '') = 'service_role'
    or (
      current_setting('request.jwt.claims', true) is null
      and session_user in ('postgres', 'supabase_admin', 'service_role')
    );
begin
  delete from public.day_pages d
  where d.mood is null
    and d.location_label is null
    and d.cover_media_id is null
    and not exists (
      select 1 from public.memory_entries e where e.day_id = d.id
    )
    and not exists (
      select 1 from public.media_attachments ma where ma.day_id = d.id
    )
    and (
      v_service
      or exists (
        select 1 from public.memberships m
        where m.couple_id = d.couple_id
          and m.user_id = v_uid
          and m.status = 'active'
      )
    );

  get diagnostics v_deleted = row_count;
  return v_deleted;
end;
$$;

revoke all on function public.cleanup_empty_day_pages() from anon, public;
grant execute on function public.cleanup_empty_day_pages() to authenticated, service_role;
