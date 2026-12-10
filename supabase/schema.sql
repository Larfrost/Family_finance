-- Family Finance: семейные пространства и общий набор финансовых данных
create extension if not exists pgcrypto;

create table if not exists public.family_spaces (
  id uuid primary key default gen_random_uuid(),
  name text not null default 'Наша семья' check (char_length(name) between 1 and 80),
  invite_code text not null unique,
  created_by uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.family_members (
  family_id uuid not null references public.family_spaces(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('owner','member')),
  joined_at timestamptz not null default now(),
  primary key (family_id, user_id)
);

create table if not exists public.family_data (
  family_id uuid primary key references public.family_spaces(id) on delete cascade,
  data jsonb not null default '{"transactions":[],"budgets":{},"debts":[],"goals":[],"bills":[]}'::jsonb,
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id) on delete set null
);

alter table public.family_spaces enable row level security;
alter table public.family_members enable row level security;
alter table public.family_data enable row level security;

drop policy if exists "members can read their family space" on public.family_spaces;
create policy "members can read their family space"
on public.family_spaces for select to authenticated
using (exists (select 1 from public.family_members m where m.family_id=family_spaces.id and m.user_id=auth.uid()));

drop policy if exists "members can read family membership" on public.family_members;
create policy "members can read family membership"
on public.family_members for select to authenticated
using (user_id=auth.uid());

drop policy if exists "family members can read shared data" on public.family_data;
create policy "family members can read shared data"
on public.family_data for select to authenticated
using (exists (select 1 from public.family_members m where m.family_id=family_data.family_id and m.user_id=auth.uid()));

drop policy if exists "family members can create shared data" on public.family_data;
create policy "family members can create shared data"
on public.family_data for insert to authenticated
with check (exists (select 1 from public.family_members m where m.family_id=family_data.family_id and m.user_id=auth.uid()));

drop policy if exists "family members can update shared data" on public.family_data;
create policy "family members can update shared data"
on public.family_data for update to authenticated
using (exists (select 1 from public.family_members m where m.family_id=family_data.family_id and m.user_id=auth.uid()))
with check (exists (select 1 from public.family_members m where m.family_id=family_data.family_id and m.user_id=auth.uid()));

create or replace function public.create_family_space(p_name text, p_code text, p_data jsonb)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  new_family uuid;
begin
  if auth.uid() is null then
    raise exception 'Необходимо войти в аккаунт';
  end if;
  if exists (select 1 from public.family_members where user_id=auth.uid()) then
    raise exception 'Этот аккаунт уже состоит в семье';
  end if;
  insert into public.family_spaces(name, invite_code, created_by)
  values (coalesce(nullif(trim(p_name),''),'Наша семья'), upper(trim(p_code)), auth.uid())
  returning id into new_family;
  insert into public.family_members(family_id,user_id,role)
  values (new_family,auth.uid(),'owner');
  insert into public.family_data(family_id,data,updated_by)
  values (new_family,coalesce(p_data,'{}'::jsonb),auth.uid());
  return new_family;
end;
$$;

revoke all on function public.create_family_space(text,text,jsonb) from public;
grant execute on function public.create_family_space(text,text,jsonb) to authenticated;

create or replace function public.join_family_by_code(p_code text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  target_family uuid;
begin
  if auth.uid() is null then
    raise exception 'Необходимо войти в аккаунт';
  end if;
  if exists (select 1 from public.family_members where user_id=auth.uid()) then
    raise exception 'Этот аккаунт уже состоит в семье';
  end if;

  select id into target_family
  from public.family_spaces
  where invite_code = upper(trim(p_code));

  if target_family is null then
    raise exception 'Код семьи не найден';
  end if;

  insert into public.family_members (family_id, user_id, role)
  values (target_family, auth.uid(), 'member')
  on conflict (family_id, user_id) do nothing;

  return target_family;
end;
$$;

revoke all on function public.join_family_by_code(text) from public;
grant execute on function public.join_family_by_code(text) to authenticated;

grant select on public.family_spaces to authenticated;
grant select on public.family_members to authenticated;
grant select, insert, update on public.family_data to authenticated;

-- Включаем Realtime для уведомлений об изменениях общей семейной записи.
do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'family_data'
  ) then
    alter publication supabase_realtime add table public.family_data;
  end if;
end $$;
