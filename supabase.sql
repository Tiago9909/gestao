-- Pode correr varias vezes sem problema. Corra de novo depois de registar
-- a conta admin (tiagomgf9909@gmail.com) para ela ficar como administradora.

-- 1) Tabela antiga (por utilizador); mantida para migrar dados existentes
create table if not exists public.user_data (
  user_id uuid primary key references auth.users(id) on delete cascade,
  orders jsonb not null default '[]'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.user_data add column if not exists email text;
alter table public.user_data enable row level security;
drop policy if exists "ler os proprios dados" on public.user_data;
create policy "ler os proprios dados" on public.user_data for select using (auth.uid() = user_id);

-- 2) Dados partilhados (usados pelo site)
create table if not exists public.shared_data (
  id int primary key default 1 check (id = 1),
  orders jsonb not null default '[]'::jsonb,
  updated_by text,
  updated_at timestamptz not null default now()
);
alter table public.shared_data enable row level security;
drop policy if exists "ler partilhado" on public.shared_data;
drop policy if exists "criar partilhado" on public.shared_data;
drop policy if exists "atualizar partilhado" on public.shared_data;
create policy "ler partilhado" on public.shared_data for select to authenticated using (true);
create policy "criar partilhado" on public.shared_data for insert to authenticated with check (true);
create policy "atualizar partilhado" on public.shared_data for update to authenticated using (true) with check (true);

-- Copia encomendas antigas para o conjunto partilhado (so se ainda nao existir)
insert into public.shared_data (id, orders)
select 1, coalesce(jsonb_agg(o), '[]'::jsonb)
from public.user_data u, jsonb_array_elements(u.orders) o
on conflict (id) do nothing;

-- 3) Administradores
create table if not exists public.admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);
alter table public.admins enable row level security;
drop policy if exists "ler a propria linha admin" on public.admins;
create policy "ler a propria linha admin" on public.admins for select using (auth.uid() = user_id);

insert into public.admins (user_id)
select id from auth.users where email = 'tiagomgf9909@gmail.com'
on conflict do nothing;

-- 4) Lista de contas para o admin (so devolve dados se quem chama for admin)
create or replace function public.admin_list_users()
returns table (id uuid, email text, created_at timestamptz, last_sign_in_at timestamptz)
language sql
security definer
set search_path = public, auth
as $$
  select u.id, u.email::text, u.created_at, u.last_sign_in_at
  from auth.users u
  where exists (select 1 from public.admins a where a.user_id = auth.uid())
  order by u.created_at desc;
$$;
revoke all on function public.admin_list_users() from public, anon;
grant execute on function public.admin_list_users() to authenticated;
notify pgrst, 'reload schema';
