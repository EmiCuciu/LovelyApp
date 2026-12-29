create table public.push_tokens (
  token text primary key check (char_length(token) between 1 and 4096),
  user_id uuid not null references public.profiles (id) on delete cascade,
  updated_at timestamptz not null default now()
);

create index push_tokens_user_id_idx on public.push_tokens (user_id);

create table public.perspective_announcements (
  day_id uuid not null references public.day_pages (id) on delete cascade,
  author_id uuid not null references public.profiles (id) on delete cascade,
  primary key (day_id, author_id)
);

alter table public.push_tokens enable row level security;
alter table public.perspective_announcements enable row level security;

revoke all on public.push_tokens from anon, authenticated;
revoke all on public.perspective_announcements from anon, authenticated;

insert into public.perspective_announcements (day_id, author_id)
select day_id, author_id
from public.memory_entries
where kind = 'perspective'
  and visibility = 'sealed'
  and (sealed_state in ('ready', 'revealed') or revealed_at is not null)
on conflict do nothing;

create or replace function public.push_tokens_per_member()
returns integer
language sql
immutable
set search_path = public
as $$ select 10 $$;

create or replace function public.register_push_token(p_token text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;

  insert into public.push_tokens (token, user_id, updated_at)
  values (p_token, v_uid, clock_timestamp())
  on conflict (token) do update
    set user_id = excluded.user_id,
        updated_at = excluded.updated_at;

  delete from public.push_tokens
  where token in (
    select token from public.push_tokens
    where user_id = v_uid
    order by updated_at desc
    offset public.push_tokens_per_member()
  );
end;
$$;

create or replace function public.remove_push_token(p_token text)
returns void
language sql
security definer
set search_path = public
as $$
  delete from public.push_tokens where token = p_token;
$$;

create or replace function public.drop_push_tokens_of_departed_member()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if old.status = 'active' and (tg_op = 'DELETE' or new.status <> 'active') then
    delete from public.push_tokens where user_id = old.user_id;
  end if;
  return null;
end;
$$;

create trigger memberships_drop_push_tokens
  after update of status or delete on public.memberships
  for each row execute function public.drop_push_tokens_of_departed_member();

create or replace function public.claim_perspective_push(p_author uuid)
returns table (day_id uuid, token text)
language sql
security definer
set search_path = public
as $$
  with ready as (
    select e.day_id, e.couple_id, e.history_at
    from public.memory_entries e
    join public.memberships m
      on m.couple_id = e.couple_id
      and m.user_id = e.author_id
      and m.status = 'active'
    where e.author_id = p_author
      and e.kind = 'perspective'
      and e.visibility = 'sealed'
      and e.deleted_at is null
      and (e.sealed_state in ('ready', 'revealed') or e.revealed_at is not null)
  ),
  claimed as (
    insert into public.perspective_announcements as a (day_id, author_id)
    select r.day_id, p_author from ready r
    on conflict do nothing
    returning a.day_id
  )
  select distinct c.day_id, t.token
  from claimed c
  join ready r on r.day_id = c.day_id
  join public.memberships partner
    on partner.couple_id = r.couple_id
    and partner.user_id <> p_author
    and partner.status = 'active'
    and (partner.history_from is null or r.history_at >= partner.history_from)
  join public.push_tokens t on t.user_id = partner.user_id;
$$;

revoke all on function public.push_tokens_per_member() from anon, public, authenticated;
revoke all on function public.drop_push_tokens_of_departed_member() from anon, public, authenticated;
revoke all on function public.register_push_token(text) from anon, public;
revoke all on function public.remove_push_token(text) from anon, public;
revoke all on function public.claim_perspective_push(uuid) from anon, public, authenticated;
grant execute on function public.register_push_token(text) to authenticated;
grant execute on function public.remove_push_token(text) to authenticated;
grant execute on function public.claim_perspective_push(uuid) to service_role;
