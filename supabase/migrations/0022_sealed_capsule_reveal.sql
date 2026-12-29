-- A sealed time capsule opens to the partner on its reveal date in the couple's
-- timezone. Sealed perspectives still unlock through revealed_at only. Applies
-- on top of 0006_couple_timezone_reveal.sql; never edit an applied migration.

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
