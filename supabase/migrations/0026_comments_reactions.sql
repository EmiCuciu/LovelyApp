alter table public.comments
  add constraint comments_body_length
  check (char_length(btrim(body)) > 0 and char_length(body) <= 500);

alter table public.reactions
  add constraint reactions_type_known check (reaction_type = 'heart');

revoke update on public.comments from anon, authenticated;
grant update (body) on public.comments to authenticated;

create policy comments_update on public.comments
  for update using (
    author_id = (select auth.uid())
    and exists (
      select 1 from public.memory_entries e
      where e.id = comments.entry_id
        and e.deleted_at is null
        and public.can_read_entry_body(e)
    )
  )
  with check (
    author_id = (select auth.uid())
    and public.is_couple_member(couple_id)
  );

create or replace function public.push_comment(
  p_id uuid,
  p_entry_id uuid,
  p_body text,
  p_created_at timestamptz
)
returns void
language plpgsql
security invoker
set search_path = public
as $$
begin
  insert into public.comments (id, entry_id, couple_id, author_id, body, created_at)
  select p_id, e.id, e.couple_id, (select auth.uid()), p_body, least(p_created_at, now())
  from public.memory_entries e
  where e.id = p_entry_id
  on conflict (id) do update set body = excluded.body;

  if not found then
    raise exception 'entry_not_found' using errcode = '42501';
  end if;
end;
$$;

create or replace function public.edit_comment(p_id uuid, p_body text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.comments c
  set body = p_body
  from public.memory_entries e
  where c.id = p_id
    and c.author_id = (select auth.uid())
    and e.id = c.entry_id
    and e.deleted_at is null
    and public.can_read_entry_body(e);

  if not found and exists (
    select 1 from public.comments
    where id = p_id and author_id = (select auth.uid())
  ) then
    raise exception 'entry_not_found' using errcode = '42501';
  end if;
end;
$$;

create or replace function public.delete_comment(p_id uuid)
returns void
language sql
security definer
set search_path = public
as $$
  delete from public.comments c
  using public.memory_entries e
  where c.id = p_id
    and c.author_id = (select auth.uid())
    and e.id = c.entry_id
    and public.in_member_history(e.couple_id, e.history_at);
$$;

create or replace function public.remove_reaction(p_entry_id uuid)
returns void
language sql
security definer
set search_path = public
as $$
  delete from public.reactions r
  using public.memory_entries e
  where r.entry_id = p_entry_id
    and r.author_id = (select auth.uid())
    and e.id = r.entry_id
    and public.in_member_history(e.couple_id, e.history_at);
$$;

create or replace function public.set_reaction(
  p_entry_id uuid,
  p_reacted boolean
)
returns void
language plpgsql
security invoker
set search_path = public
as $$
begin
  if not p_reacted then
    perform public.remove_reaction(p_entry_id);
    return;
  end if;

  insert into public.reactions (entry_id, couple_id, author_id, reaction_type)
  select e.id, e.couple_id, (select auth.uid()), 'heart'
  from public.memory_entries e
  where e.id = p_entry_id
  on conflict (entry_id, author_id, reaction_type) do nothing;

  if not exists (
    select 1 from public.reactions
    where entry_id = p_entry_id and author_id = (select auth.uid())
  ) then
    raise exception 'entry_not_found' using errcode = '42501';
  end if;
end;
$$;

revoke all on function public.push_comment(uuid, uuid, text, timestamptz) from anon, public;
revoke all on function public.set_reaction(uuid, boolean) from anon, public;
revoke all on function public.delete_comment(uuid) from anon, public;
revoke all on function public.edit_comment(uuid, text) from anon, public;
grant execute on function public.edit_comment(uuid, text) to authenticated;
revoke all on function public.remove_reaction(uuid) from anon, public;
grant execute on function public.delete_comment(uuid) to authenticated;
grant execute on function public.remove_reaction(uuid) to authenticated;
grant execute on function public.push_comment(uuid, uuid, text, timestamptz) to authenticated;
grant execute on function public.set_reaction(uuid, boolean) to authenticated;

create or replace function public.drop_purged_entry_responses()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  delete from public.comments where entry_id = new.id;
  delete from public.reactions where entry_id = new.id;
  return null;
end;
$$;

revoke all on function public.drop_purged_entry_responses() from anon, public;

create trigger memory_entries_drop_purged_responses
  after update of purged_at on public.memory_entries
  for each row
  when (new.purged_at is not null)
  execute function public.drop_purged_entry_responses();

create trigger comments_signal_changed
  after insert or update or delete on public.comments
  for each row execute function public.signal_media_changed();

create trigger reactions_signal_changed
  after insert or update or delete on public.reactions
  for each row execute function public.signal_media_changed();
