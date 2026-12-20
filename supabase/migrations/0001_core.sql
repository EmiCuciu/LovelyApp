-- Lovely - V1 core schema and row level security.
-- Apply this to a TEST project first (see supabase/tests/README.md).
-- It replaces an earlier unsafe draft that has been removed.
--
-- Design rules enforced here:
-- 1. A couple space has at most two active members.
-- 2. A user belongs to at most one active couple space.
-- 3. Entry bodies live in a separate table so RLS can hide the text of
--    private, sealed and unrevealed capsule entries from the partner.
-- 4. Couples, memberships and invites are only written through SECURITY
--    DEFINER functions, never by direct table writes from the client.
-- 5. The invite code is stored as a SHA-256 hash and can be used once.

create extension if not exists pgcrypto with schema extensions;

-- ---------------------------------------------------------------- types

create type public.membership_status as enum ('active', 'invited', 'left');
create type public.entry_visibility as enum ('shared', 'private', 'sealed', 'secret_capsule');
create type public.sealed_state as enum ('draft', 'ready', 'revealed');
create type public.entry_kind as enum ('memory', 'perspective', 'capsule');
create type public.milestone_recurrence as enum ('none', 'yearly');

-- ---------------------------------------------------------------- helpers

create or replace function public.touch_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- ---------------------------------------------------------------- profiles

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default '',
  avatar_path text,
  locale text not null default 'en',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create trigger profiles_touch
  before update on public.profiles
  for each row execute function public.touch_updated_at();

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, display_name, locale)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'display_name', ''),
    case
      when new.raw_user_meta_data ->> 'locale' in ('en', 'ro')
        then new.raw_user_meta_data ->> 'locale'
      else 'en'
    end
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------- couples

create table public.couples (
  id uuid primary key default gen_random_uuid(),
  name text,
  anniversary_date date,
  timezone text not null default 'UTC',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create trigger couples_touch
  before update on public.couples
  for each row execute function public.touch_updated_at();

create table public.memberships (
  couple_id uuid not null references public.couples (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  status public.membership_status not null default 'active',
  joined_at timestamptz not null default now(),
  primary key (couple_id, user_id)
);

-- One active couple per user.
create unique index memberships_one_active_couple_per_user
  on public.memberships (user_id) where status = 'active';

-- At most two active members per couple.
create or replace function public.enforce_two_members()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  active_others integer;
begin
  if new.status <> 'active' then
    return new;
  end if;

  select count(*) into active_others
  from public.memberships
  where couple_id = new.couple_id
    and status = 'active'
    and user_id <> new.user_id;

  if active_others >= 2 then
    raise exception 'couple_full' using errcode = '23514';
  end if;

  return new;
end;
$$;

create trigger memberships_two_member_limit
  before insert or update of status on public.memberships
  for each row execute function public.enforce_two_members();

-- ---------------------------------------------------------------- invites

create table public.invites (
  id uuid primary key default gen_random_uuid(),
  couple_id uuid not null references public.couples (id) on delete cascade,
  code_hash text not null unique,
  created_by uuid not null references public.profiles (id) on delete cascade,
  expires_at timestamptz not null,
  used_at timestamptz,
  used_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------- content

create table public.day_pages (
  id uuid primary key default gen_random_uuid(),
  couple_id uuid not null references public.couples (id) on delete cascade,
  local_date date not null,
  cover_media_id uuid,
  mood text,
  location_label text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (couple_id, local_date)
);

create trigger day_pages_touch
  before update on public.day_pages
  for each row execute function public.touch_updated_at();

create table public.memory_entries (
  id uuid primary key default gen_random_uuid(),
  day_id uuid not null references public.day_pages (id) on delete cascade,
  couple_id uuid not null references public.couples (id) on delete cascade,
  author_id uuid not null references public.profiles (id) on delete cascade,
  kind public.entry_kind not null default 'memory',
  visibility public.entry_visibility not null default 'shared',
  sealed_state public.sealed_state,
  reveal_date date,
  revealed_at timestamptz,
  revision integer not null default 1,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  constraint capsule_needs_reveal_date check (
    visibility <> 'secret_capsule' or reveal_date is not null
  ),
  constraint sealed_only_for_sealed_visibility check (
    sealed_state is null or visibility in ('sealed', 'secret_capsule')
  )
);

create trigger memory_entries_touch
  before update on public.memory_entries
  for each row execute function public.touch_updated_at();

-- Entry text is separated so row level security can hide the body while the
-- partner still sees that an entry exists (sealed) or nothing at all (private
-- and unrevealed secret capsule).
create table public.entry_bodies (
  entry_id uuid primary key references public.memory_entries (id) on delete cascade,
  body text not null
);

create table public.media_attachments (
  id uuid primary key default gen_random_uuid(),
  couple_id uuid not null references public.couples (id) on delete cascade,
  day_id uuid references public.day_pages (id) on delete cascade,
  entry_id uuid references public.memory_entries (id) on delete cascade,
  owner_id uuid not null references public.profiles (id) on delete cascade,
  storage_path text not null,
  thumb_path text,
  media_type text not null default 'photo' check (media_type = 'photo'),
  taken_at timestamptz,
  width integer,
  height integer,
  checksum text,
  created_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.milestones (
  id uuid primary key default gen_random_uuid(),
  couple_id uuid not null references public.couples (id) on delete cascade,
  title text not null,
  local_date date not null,
  recurrence public.milestone_recurrence not null default 'none',
  icon text,
  color text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create trigger milestones_touch
  before update on public.milestones
  for each row execute function public.touch_updated_at();

create table public.comments (
  id uuid primary key default gen_random_uuid(),
  entry_id uuid not null references public.memory_entries (id) on delete cascade,
  couple_id uuid not null references public.couples (id) on delete cascade,
  author_id uuid not null references public.profiles (id) on delete cascade,
  body text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create trigger comments_touch
  before update on public.comments
  for each row execute function public.touch_updated_at();

create table public.reactions (
  id uuid primary key default gen_random_uuid(),
  entry_id uuid not null references public.memory_entries (id) on delete cascade,
  couple_id uuid not null references public.couples (id) on delete cascade,
  author_id uuid not null references public.profiles (id) on delete cascade,
  reaction_type text not null,
  created_at timestamptz not null default now(),
  unique (entry_id, author_id, reaction_type)
);

-- Cover foreign keys with plain indexes for cascades and RLS lookups.
create index invites_couple_id_idx on public.invites (couple_id);
create index invites_created_by_idx on public.invites (created_by);
create index invites_used_by_idx on public.invites (used_by);

create index memberships_user_id_idx on public.memberships (user_id);

create index memory_entries_day_id_idx on public.memory_entries (day_id);
create index memory_entries_couple_id_idx on public.memory_entries (couple_id);
create index memory_entries_author_id_idx on public.memory_entries (author_id);

create index media_attachments_couple_id_idx on public.media_attachments (couple_id);
create index media_attachments_day_id_idx on public.media_attachments (day_id);
create index media_attachments_entry_id_idx on public.media_attachments (entry_id);
create index media_attachments_owner_id_idx on public.media_attachments (owner_id);
create index media_attachments_storage_path_idx on public.media_attachments (storage_path);
create index media_attachments_thumb_path_idx on public.media_attachments (thumb_path);

create index milestones_couple_id_idx on public.milestones (couple_id);

create index comments_entry_id_idx on public.comments (entry_id);
create index comments_couple_id_idx on public.comments (couple_id);
create index comments_author_id_idx on public.comments (author_id);

create index reactions_couple_id_idx on public.reactions (couple_id);
create index reactions_author_id_idx on public.reactions (author_id);

-- ---------------------------------------------------------------- membership checks

-- Extract the couple id from a storage object path
-- (<couple_id>/<entry_or_day>/<file>). Non-UUID paths yield null, which
-- public.is_couple_member treats as false instead of raising a cast error.
create or replace function public.object_couple_id(p_name text)
returns uuid
language sql
stable
set search_path = public
as $$
  select case
    when (storage.foldername(p_name))[1]
      ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
      then ((storage.foldername(p_name))[1])::uuid
    else null
  end;
$$;

-- Extract the entry or day id from a storage object path
-- (<couple_id>/<entry_or_day>/<file>). Non-UUID paths yield null instead of
-- raising a cast error.
create or replace function public.object_ref_id(p_name text)
returns uuid
language sql
stable
set search_path = public
as $$
  select case
    when (storage.foldername(p_name))[2]
      ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
      then ((storage.foldername(p_name))[2])::uuid
    else null
  end;
$$;

revoke all on function public.object_couple_id(text) from anon, public;
revoke all on function public.object_ref_id(text) from anon, public;
grant execute on function public.object_couple_id(text) to authenticated;
grant execute on function public.object_ref_id(text) to authenticated;

-- SECURITY DEFINER so policies on memberships do not recurse into themselves.
create or replace function public.is_couple_member(c uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.memberships m
    where m.couple_id = c
      and m.user_id = (select auth.uid())
      and m.status = 'active'
  );
$$;

-- True when the current user may read the body of the given entry.
create or replace function public.can_read_entry_body(e public.memory_entries)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select
    e.deleted_at is null
    and public.is_couple_member(e.couple_id)
    and (
      e.author_id = (select auth.uid())
      or e.visibility = 'shared'
      or (
        e.visibility in ('sealed', 'secret_capsule')
        and (
          e.revealed_at is not null
          or (e.reveal_date is not null and e.reveal_date <= current_date)
        )
      )
    );
$$;

-- A media row must point at a storage path in its own couple and entry/day
-- folder, and at an entry the caller can read or a day in the same couple.
-- Evaluated under the caller's RLS; used by the media_attachments insert and
-- update checks so a member cannot attach a row to someone else's object.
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

-- ---------------------------------------------------------------- write RPCs

create or replace function public.create_couple(p_name text default null)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_couple uuid;
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;

  if exists (
    select 1 from public.memberships
    where user_id = v_uid and status = 'active'
  ) then
    raise exception 'already_in_couple' using errcode = '23505';
  end if;

  insert into public.couples (name) values (p_name) returning id into v_couple;
  insert into public.memberships (couple_id, user_id, status)
  values (v_couple, v_uid, 'active');

  return v_couple;
end;
$$;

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

  select count(*) into v_active
  from public.memberships
  where couple_id = p_couple_id and status = 'active';

  if v_active >= 2 then
    raise exception 'couple_full' using errcode = '23514';
  end if;

  v_code := encode(gen_random_bytes(16), 'hex');

  insert into public.invites (couple_id, code_hash, created_by, expires_at)
  values (
    p_couple_id,
    encode(digest(v_code, 'sha256'), 'hex'),
    v_uid,
    now() + p_ttl
  );

  -- Returned once to the caller; only the hash is stored.
  return v_code;
end;
$$;

create or replace function public.accept_invite(p_code text)
returns uuid
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_invite public.invites;
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;

  select * into v_invite
  from public.invites
  where code_hash = encode(digest(p_code, 'sha256'), 'hex')
  for update;

  if not found then
    raise exception 'invite_invalid' using errcode = 'P0002';
  end if;

  if v_invite.used_at is not null then
    raise exception 'invite_used' using errcode = '23505';
  end if;

  if v_invite.expires_at <= now() then
    raise exception 'invite_expired' using errcode = '22023';
  end if;

  insert into public.memberships (couple_id, user_id, status)
  values (v_invite.couple_id, v_uid, 'active')
  on conflict (couple_id, user_id)
  do update set status = 'active', joined_at = now();

  update public.invites
  set used_at = now(), used_by = v_uid
  where id = v_invite.id;

  return v_invite.couple_id;
end;
$$;

create or replace function public.leave_couple(p_couple_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := (select auth.uid());
begin
  update public.memberships
  set status = 'left'
  where couple_id = p_couple_id and user_id = v_uid and status = 'active';

  if not found then
    raise exception 'not_a_member' using errcode = '42501';
  end if;
end;
$$;

revoke all on function public.create_couple(text) from anon, public;
revoke all on function public.create_invite(uuid, interval) from anon, public;
revoke all on function public.accept_invite(text) from anon, public;
revoke all on function public.leave_couple(uuid) from anon, public;
grant execute on function public.create_couple(text) to authenticated;
grant execute on function public.create_invite(uuid, interval) to authenticated;
grant execute on function public.accept_invite(text) to authenticated;
grant execute on function public.leave_couple(uuid) to authenticated;

-- ---------------------------------------------------------------- row level security

alter table public.profiles enable row level security;
alter table public.couples enable row level security;
alter table public.memberships enable row level security;
alter table public.invites enable row level security;
alter table public.day_pages enable row level security;
alter table public.memory_entries enable row level security;
alter table public.entry_bodies enable row level security;
alter table public.media_attachments enable row level security;
alter table public.milestones enable row level security;
alter table public.comments enable row level security;
alter table public.reactions enable row level security;

-- Profiles: own row plus the partner's display data inside a shared space.
create policy profiles_select on public.profiles
  for select using (
    id = (select auth.uid())
    or exists (
      select 1
      from public.memberships mine
      join public.memberships theirs on theirs.couple_id = mine.couple_id
      where mine.user_id = (select auth.uid())
        and mine.status = 'active'
        and theirs.user_id = profiles.id
        and theirs.status = 'active'
    )
  );

create policy profiles_update on public.profiles
  for update using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- Couples and memberships: read only from the client, writes go through RPCs.
create policy couples_select on public.couples
  for select using (public.is_couple_member(id));

create policy couples_update on public.couples
  for update using (public.is_couple_member(id))
  with check (public.is_couple_member(id));

create policy memberships_select on public.memberships
  for select using (public.is_couple_member(couple_id) or user_id = (select auth.uid()));

-- Invites: the creator may list their own couple's invites, nothing else.
create policy invites_select on public.invites
  for select using (
    public.is_couple_member(couple_id) and created_by = (select auth.uid())
  );

-- Day pages and milestones: members only.
create policy day_pages_member on public.day_pages
  for all using (public.is_couple_member(couple_id))
  with check (public.is_couple_member(couple_id));

create policy milestones_member on public.milestones
  for all using (public.is_couple_member(couple_id))
  with check (public.is_couple_member(couple_id));

-- Entries: partner sees shared and sealed metadata, never private or an
-- unrevealed secret capsule.
create policy entries_select on public.memory_entries
  for select using (
    deleted_at is null
    and public.is_couple_member(couple_id)
    and (
      author_id = (select auth.uid())
      or visibility = 'shared'
      or visibility = 'sealed'
      or (
        visibility = 'secret_capsule'
        and reveal_date is not null
        and reveal_date <= current_date
      )
    )
  );

create policy entries_insert on public.memory_entries
  for insert with check (
    public.is_couple_member(couple_id) and author_id = (select auth.uid())
  );

create policy entries_update on public.memory_entries
  for update using (author_id = (select auth.uid()))
  with check (
    author_id = (select auth.uid())
    and public.is_couple_member(couple_id)
  );

create policy entries_delete on public.memory_entries
  for delete using (author_id = (select auth.uid()));

-- Entry bodies: the actual visibility boundary.
create policy entry_bodies_select on public.entry_bodies
  for select using (
    exists (
      select 1 from public.memory_entries e
      where e.id = entry_bodies.entry_id
        and public.can_read_entry_body(e)
    )
  );

create policy entry_bodies_insert on public.entry_bodies
  for insert with check (
    exists (
      select 1 from public.memory_entries e
      where e.id = entry_bodies.entry_id
        and e.author_id = (select auth.uid())
        and public.is_couple_member(e.couple_id)
    )
  );

create policy entry_bodies_update on public.entry_bodies
  for update using (
    exists (
      select 1 from public.memory_entries e
      where e.id = entry_bodies.entry_id
        and e.author_id = (select auth.uid())
    )
  )
  with check (
    exists (
      select 1 from public.memory_entries e
      where e.id = entry_bodies.entry_id
        and e.author_id = (select auth.uid())
    )
  );

create policy entry_bodies_delete on public.entry_bodies
  for delete using (
    exists (
      select 1 from public.memory_entries e
      where e.id = entry_bodies.entry_id
        and e.author_id = (select auth.uid())
    )
  );

-- Media: visible only when the parent entry is visible.
create policy media_select on public.media_attachments
  for select using (
    deleted_at is null
    and public.is_couple_member(couple_id)
    and (
      owner_id = (select auth.uid())
      or entry_id is null
      or exists (
        select 1 from public.memory_entries e
        where e.id = media_attachments.entry_id
          and public.can_read_entry_body(e)
      )
    )
  );

create policy media_insert on public.media_attachments
  for insert with check (
    public.is_couple_member(couple_id)
    and owner_id = (select auth.uid())
    and public.media_attachment_target_ok(
      couple_id, entry_id, day_id, storage_path, thumb_path
    )
  );

create policy media_update on public.media_attachments
  for update using (
    owner_id = (select auth.uid())
    and public.media_attachment_target_ok(
      couple_id, entry_id, day_id, storage_path, thumb_path
    )
  )
  with check (
    owner_id = (select auth.uid())
    and public.media_attachment_target_ok(
      couple_id, entry_id, day_id, storage_path, thumb_path
    )
  );

create policy media_delete on public.media_attachments
  for delete using (owner_id = (select auth.uid()));

-- Comments and reactions: only on entries the user can read.
create policy comments_select on public.comments
  for select using (
    deleted_at is null
    and exists (
      select 1 from public.memory_entries e
      where e.id = comments.entry_id
        and public.can_read_entry_body(e)
    )
  );

create policy comments_insert on public.comments
  for insert with check (
    author_id = (select auth.uid())
    and public.is_couple_member(couple_id)
    and exists (
      select 1 from public.memory_entries e
      where e.id = comments.entry_id
        and public.can_read_entry_body(e)
    )
  );

create policy comments_delete on public.comments
  for delete using (author_id = (select auth.uid()));

create policy reactions_select on public.reactions
  for select using (
    exists (
      select 1 from public.memory_entries e
      where e.id = reactions.entry_id
        and public.can_read_entry_body(e)
    )
  );

create policy reactions_insert on public.reactions
  for insert with check (
    author_id = (select auth.uid())
    and public.is_couple_member(couple_id)
    and exists (
      select 1 from public.memory_entries e
      where e.id = reactions.entry_id
        and public.can_read_entry_body(e)
    )
  );

create policy reactions_delete on public.reactions
  for delete using (author_id = (select auth.uid()));

-- ---------------------------------------------------------------- storage

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'memories',
  'memories',
  false,
  10485760,
  array['image/jpeg', 'image/png', 'image/webp', 'image/heic']
)
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- Object path convention: <couple_id>/<entry_or_day>/<file>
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
          and ma.deleted_at is null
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
              )
            )
            or (ma.entry_id is null and ma.day_id is not null)
          )
      )
    )
  );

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

create policy memories_delete on storage.objects
  for delete using (
    bucket_id = 'memories'
    and owner_id = (select auth.uid())::text
    and public.is_couple_member(public.object_couple_id(name))
  );
