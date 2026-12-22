-- Soft delete is an UPDATE, and Postgres requires the updated row to still pass
-- the SELECT policy. Let authors keep seeing their own trashed entries so the
-- soft delete (and a later restore) is allowed; partners still never see them.
drop policy entries_select on public.memory_entries;

create policy entries_select on public.memory_entries
  for select using (
    public.is_couple_member(couple_id)
    and (
      author_id = (select auth.uid())
      or (
        deleted_at is null
        and (
          visibility = 'shared'
          or visibility = 'sealed'
          or (
            visibility = 'secret_capsule'
            and reveal_date is not null
            and reveal_date <= current_date
          )
        )
      )
    )
  );
