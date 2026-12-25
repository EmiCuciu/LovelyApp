create extension if not exists pg_cron;
create extension if not exists pg_net;

create or replace function public.purge_expired_trash()
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_cutoff timestamptz := now() - interval '30 days';
  v_ids uuid[];
begin
  update public.milestones m
  set purged_at = now(),
      title = ''
  where m.deleted_at <= v_cutoff
    and m.purged_at is null
    and not exists (
      select 1
      from public.memory_entries e
      left join public.entry_bodies b on b.entry_id = e.id
      where e.id = m.id
        and (e.visibility <> 'shared' or b.is_milestone is not true)
    );

  v_ids := array(
    select id
    from public.memory_entries
    where deleted_at <= v_cutoff and purged_at is null and kind <> 'perspective'
    for update
  );

  update public.memory_entries set purged_at = now() where id = any(v_ids);

  delete from public.entry_bodies where entry_id = any(v_ids);

  update public.milestones
  set deleted_at = coalesce(deleted_at, now()),
      title = ''
  where id = any(v_ids);
end;
$$;

create or replace function public.remove_orphan_media_objects(
  p_grace interval default interval '7 days',
  p_limit integer default 1000
)
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_url text;
  v_key text;
  v_names text[];
begin
  select decrypted_secret into v_url
  from vault.decrypted_secrets where name = 'storage_api_url';
  select decrypted_secret into v_key
  from vault.decrypted_secrets where name = 'storage_service_key';

  if v_url is null or v_key is null then
    raise warning 'orphan_media_cleanup_not_configured';
    return;
  end if;

  v_names := array(
    select o.name
    from storage.objects o
    where o.bucket_id = 'memories'
      and o.created_at < now() - p_grace
      and not exists (
        select 1 from public.media_attachments ma
        where ma.storage_path = o.name or ma.thumb_path = o.name
      )
      and not exists (
        select 1 from public.profiles p where p.avatar_path = o.name
      )
    order by o.created_at
    limit p_limit
  );

  if cardinality(v_names) = 0 then
    return;
  end if;

  perform net.http_delete(
    url := rtrim(v_url, '/') || '/storage/v1/object/memories',
    headers := jsonb_build_object(
      'apikey', v_key,
      'Authorization', 'Bearer ' || v_key,
      'Content-Type', 'application/json'
    ),
    body := jsonb_build_object('prefixes', to_jsonb(v_names))
  );
end;
$$;

revoke all on function public.purge_expired_trash() from public, anon, authenticated;
revoke all on function public.remove_orphan_media_objects(interval, integer) from public, anon, authenticated;

select cron.schedule('purge-expired-trash', '17 3 * * *', 'select public.purge_expired_trash()');
select cron.schedule('remove-orphan-media', '47 3 * * *', 'select public.remove_orphan_media_objects()');
