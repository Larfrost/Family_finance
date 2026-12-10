-- Apply once in Supabase SQL Editor for an existing installation.
-- Explicitly bind the new row to a family the current user belongs to.
drop policy if exists "family members can update shared data" on public.family_data;
create policy "family members can update shared data"
on public.family_data for update to authenticated
using (
  exists (
    select 1 from public.family_members m
    where m.family_id = family_data.family_id
      and m.user_id = auth.uid()
  )
)
with check (
  exists (
    select 1 from public.family_members m
    where m.family_id = family_data.family_id
      and m.user_id = auth.uid()
  )
);
