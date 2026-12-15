-- Lovely - draft Supabase/Postgres schema (V1)
-- WARNING: not production-safe. Sealed bodies, media visibility, invites and
-- membership limits need further server-side enforcement. Do not apply to real
-- data before the RLS design and two-account tests are complete.
-- See docs/OWNER_SETUP.md for the required rollout steps.

create extension if not exists pgcrypto;

-- Profiles (1:1 with auth.users)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  avatar_path text,
  locale text not null default 'en',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Couple space (exactly 2 members enforced by app + membership constraints)
create table if not exists public.couples (
  id uuid primary key default gen_random_uuid(),
  name text,
  anniversary_date date,
  timezone text not null default 'UTC',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create type public.membership_status as enum ('active', 'invited', 'left');

create table if not exists public.memberships (
  couple_id uuid not null references public.couples(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  status public.membership_status not null default 'active',
  joined_at timestamptz not null default now(),
  primary key (couple_id, user_id)
);

-- One active couple per user (V1 simplicity)
create unique index if not exists memberships_one_active_couple_per_user
  on public.memberships(user_id) where status = 'active';

create table if not exists public.invites (
  id uuid primary key default gen_random_uuid(),
  couple_id uuid not null references public.couples(id) on delete cascade,
  code_hash text not null unique,
  created_by uuid not null references public.profiles(id),
  expires_at timestamptz not null,
  used_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.day_pages (
  id uuid primary key default gen_random_uuid(),
  couple_id uuid not null references public.couples(id) on delete cascade,
  local_date date not null,
  cover_media_id uuid,
  mood text,
  location_label text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (couple_id, local_date)
);

create type public.entry_visibility as enum ('shared', 'private', 'sealed', 'secret_capsule');
create type public.sealed_state as enum ('draft', 'ready', 'revealed');

create table if not exists public.memory_entries (
  id uuid primary key default gen_random_uuid(),
  day_id uuid not null references public.day_pages(id) on delete cascade,
  couple_id uuid not null references public.couples(id) on delete cascade,
  author_id uuid not null references public.profiles(id) on delete cascade,
  body text,
  visibility public.entry_visibility not null default 'shared',
  sealed_state public.sealed_state,
  reveal_date date,
  revision integer not null default 1,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table if not exists public.media_attachments (
  id uuid primary key default gen_random_uuid(),
  couple_id uuid not null references public.couples(id) on delete cascade,
  day_id uuid references public.day_pages(id) on delete cascade,
  entry_id uuid references public.memory_entries(id) on delete set null,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  storage_path text not null,
  thumb_path text,
  media_type text not null check (media_type in ('photo','video','audio')),
  taken_at timestamptz,
  width integer,
  height integer,
  checksum text,
  created_at timestamptz not null default now(),
  deleted_at timestamptz
);

create type public.milestone_recurrence as enum ('none','yearly');

create table if not exists public.milestones (
  id uuid primary key default gen_random_uuid(),
  couple_id uuid not null references public.couples(id) on delete cascade,
  title text not null,
  local_date date not null,
  recurrence public.milestone_recurrence not null default 'none',
  icon text,
  color text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table if not exists public.comments (
  id uuid primary key default gen_random_uuid(),
  entry_id uuid not null references public.memory_entries(id) on delete cascade,
  couple_id uuid not null references public.couples(id) on delete cascade,
  author_id uuid not null references public.profiles(id) on delete cascade,
  body text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table if not exists public.reactions (
  id uuid primary key default gen_random_uuid(),
  entry_id uuid not null references public.memory_entries(id) on delete cascade,
  couple_id uuid not null references public.couples(id) on delete cascade,
  author_id uuid not null references public.profiles(id) on delete cascade,
  reaction_type text not null,
  created_at timestamptz not null default now(),
  unique (entry_id, author_id, reaction_type)
);

-- Helper: is current user active member of couple?
create or replace function public.is_couple_member(c uuid)
returns boolean language sql stable as $$
  select exists (
    select 1 from public.memberships m
    where m.couple_id = c and m.user_id = auth.uid() and m.status = 'active'
  );
$$;

-- RLS
alter table public.profiles enable row level security;
alter table public.couples enable row level security;
alter table public.memberships enable row level security;
alter table public.invites enable row level security;
alter table public.day_pages enable row level security;
alter table public.memory_entries enable row level security;
alter table public.media_attachments enable row level security;
alter table public.milestones enable row level security;
alter table public.comments enable row level security;
alter table public.reactions enable row level security;

-- Profiles: own profile
create policy "profiles_self" on public.profiles
  for all using (id = auth.uid()) with check (id = auth.uid());

-- Couples/memberships: members only
create policy "couples_member" on public.couples
  for select using (public.is_couple_member(id));
create policy "couples_member_update" on public.couples
  for update using (public.is_couple_member(id)) with check (public.is_couple_member(id));

create policy "memberships_member" on public.memberships
  for select using (public.is_couple_member(couple_id) or user_id = auth.uid());

-- Day pages / milestones: members only
create policy "day_pages_member" on public.day_pages
  for all using (public.is_couple_member(couple_id)) with check (public.is_couple_member(couple_id));
create policy "milestones_member" on public.milestones
  for all using (public.is_couple_member(couple_id)) with check (public.is_couple_member(couple_id));

-- Memory entries: visibility-aware
-- NOTE: secret_capsule hides existence until reveal_date; sealed hides body via app + separate view recommended.
create policy "entries_select" on public.memory_entries
  for select using (
    public.is_couple_member(couple_id)
    and deleted_at is null
    and (
      author_id = auth.uid()
      or (visibility = 'shared')
      or (visibility = 'sealed') -- metadata visible; app must not expose sealed body until revealed
      or (visibility = 'secret_capsule' and reveal_date <= current_date)
    )
    and not (visibility = 'private' and author_id <> auth.uid())
  );

create policy "entries_insert" on public.memory_entries
  for insert with check (public.is_couple_member(couple_id) and author_id = auth.uid());
create policy "entries_update" on public.memory_entries
  for update using (author_id = auth.uid()) with check (author_id = auth.uid());
create policy "entries_delete" on public.memory_entries
  for delete using (author_id = auth.uid());

-- Media: owner or shared-day member (simplified; tighten with entry visibility join in production)
create policy "media_member_select" on public.media_attachments
  for select using (public.is_couple_member(couple_id) and deleted_at is null);
create policy "media_owner_write" on public.media_attachments
  for insert with check (public.is_couple_member(couple_id) and owner_id = auth.uid());
create policy "media_owner_update" on public.media_attachments
  for update using (owner_id = auth.uid()) with check (owner_id = auth.uid());

-- Comments/reactions: members on shared content (tighten to shared entries in production)
create policy "comments_member" on public.comments
  for all using (public.is_couple_member(couple_id)) with check (public.is_couple_member(couple_id) and author_id = auth.uid());
create policy "reactions_member" on public.reactions
  for all using (public.is_couple_member(couple_id)) with check (public.is_couple_member(couple_id) and author_id = auth.uid());

-- Storage bucket 'memories' to be created in Supabase dashboard.
-- Storage policies must enforce couple membership and object ownership.
