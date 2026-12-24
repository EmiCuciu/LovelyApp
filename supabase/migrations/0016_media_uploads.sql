alter table public.media_attachments
  add column description text not null default '',
  add column position integer not null default 0,
  add column byte_size integer not null default 0;

create or replace function public.media_owner_path_ok(
  p_id uuid,
  p_owner uuid,
  p_couple uuid,
  p_entry uuid,
  p_storage_path text,
  p_thumb_path text
)
returns boolean
language sql
stable
set search_path = public
as $$
  select
    p_entry is not null
    and (storage.foldername(p_storage_path))[1] = p_couple::text
    and (storage.foldername(p_storage_path))[2] = p_owner::text
    and (storage.foldername(p_storage_path))[3] = p_id::text
    and (
      p_thumb_path is null
      or (
        (storage.foldername(p_thumb_path))[1] = p_couple::text
        and (storage.foldername(p_thumb_path))[2] = p_owner::text
        and (storage.foldername(p_thumb_path))[3] = p_id::text
      )
    )
    and exists (
      select 1
      from public.memory_entries e
      where e.id = p_entry
        and e.couple_id = p_couple
        and e.deleted_at is null
        and public.can_read_entry_body(e)
    );
$$;

revoke all on function public.media_owner_path_ok(uuid, uuid, uuid, uuid, text, text) from anon, public;
grant execute on function public.media_owner_path_ok(uuid, uuid, uuid, uuid, text, text) to authenticated;

drop policy media_insert on public.media_attachments;

create policy media_insert on public.media_attachments
  for insert with check (
    public.is_couple_member(couple_id)
    and owner_id = (select auth.uid())
    and (
      public.media_attachment_target_ok(
        couple_id, entry_id, day_id, storage_path, thumb_path
      )
      or public.media_owner_path_ok(
        id, owner_id, couple_id, entry_id, storage_path, thumb_path
      )
    )
  );

drop policy media_update on public.media_attachments;

create policy media_update on public.media_attachments
  for update using (
    owner_id = (select auth.uid())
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

drop policy memories_write on storage.objects;

create policy memories_write on storage.objects
  for insert with check (
    bucket_id = 'memories'
    and public.is_couple_member(public.object_couple_id(name))
    and case
      when (storage.foldername(name))[3] is null then (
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
      else (storage.foldername(name))[2] = (select auth.uid())::text
    end
  );

create or replace function public.signal_media_changed()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.couples
  set updated_at = now()
  where id = case when tg_op = 'DELETE' then old.couple_id else new.couple_id end;
  return null;
end;
$$;

revoke all on function public.signal_media_changed() from anon, public;

create trigger media_attachments_signal_changed
  after insert or update or delete on public.media_attachments
  for each row execute function public.signal_media_changed();

create or replace function public.drop_purged_entry_media()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  delete from public.media_attachments where entry_id = new.id;
  return new;
end;
$$;

revoke all on function public.drop_purged_entry_media() from anon, public;

create trigger memory_entries_drop_purged_media
  after update of purged_at on public.memory_entries
  for each row
  when (old.purged_at is null and new.purged_at is not null)
  execute function public.drop_purged_entry_media();
