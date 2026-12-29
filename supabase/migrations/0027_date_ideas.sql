create table public.date_ideas (
  id uuid primary key,
  couple_id uuid not null references public.couples (id) on delete cascade,
  title text not null
    check (char_length(btrim(title)) > 0 and char_length(title) <= 120),
  details text not null default '' check (char_length(details) <= 1000),
  status text not null default 'idea' check (status in ('idea', 'done')),
  planned_date date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  history_at timestamptz not null
);

create index date_ideas_couple_id_idx on public.date_ideas (couple_id);

alter table public.date_ideas enable row level security;

revoke update on public.date_ideas from anon, authenticated;
grant update (title, details, status, planned_date)
  on public.date_ideas to authenticated;

create policy date_ideas_member on public.date_ideas
  for all to authenticated
  using (public.in_member_history(couple_id, history_at))
  with check (public.in_member_history(couple_id, history_at));

create trigger date_ideas_history_at
  before insert or update on public.date_ideas
  for each row execute function public.stamp_history_at();

create trigger date_ideas_updated_at
  before update on public.date_ideas
  for each row execute function public.touch_updated_at();

create trigger date_ideas_signal_changed
  after insert or update or delete on public.date_ideas
  for each row execute function public.signal_media_changed();

create or replace function public.push_date_idea(
  p_id uuid,
  p_couple_id uuid,
  p_title text,
  p_details text,
  p_status text,
  p_planned_date date,
  p_created_at timestamptz
)
returns void
language sql
security invoker
set search_path = public
as $$
  insert into public.date_ideas (
    id, couple_id, title, details, status, planned_date, created_at
  )
  values (
    p_id, p_couple_id, p_title, p_details, p_status, p_planned_date,
    least(p_created_at, now())
  )
  on conflict (id) do update
    set title = excluded.title,
        details = excluded.details,
        status = excluded.status,
        planned_date = excluded.planned_date;
$$;

create or replace function public.edit_date_idea(
  p_id uuid,
  p_title text,
  p_details text,
  p_status text,
  p_planned_date date
)
returns void
language sql
security invoker
set search_path = public
as $$
  update public.date_ideas
  set title = p_title,
      details = p_details,
      status = p_status,
      planned_date = p_planned_date
  where id = p_id;
$$;

create or replace function public.delete_date_idea(p_id uuid)
returns void
language sql
security invoker
set search_path = public
as $$
  delete from public.date_ideas where id = p_id;
$$;

revoke all on function public.push_date_idea(uuid, uuid, text, text, text, date, timestamptz) from anon, public;
revoke all on function public.edit_date_idea(uuid, text, text, text, date) from anon, public;
revoke all on function public.delete_date_idea(uuid) from anon, public;
grant execute on function public.push_date_idea(uuid, uuid, text, text, text, date, timestamptz) to authenticated;
grant execute on function public.edit_date_idea(uuid, text, text, text, date) to authenticated;
grant execute on function public.delete_date_idea(uuid) to authenticated;
