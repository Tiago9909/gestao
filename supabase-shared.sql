-- Dados partilhados: todos os utilizadores com sessao iniciada veem e editam o mesmo conjunto.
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

-- Copia as encomendas que ja existem (de todas as contas) para o conjunto partilhado
insert into public.shared_data (id, orders)
select 1, coalesce(jsonb_agg(o), '[]'::jsonb)
from public.user_data u, jsonb_array_elements(u.orders) o
on conflict (id) do nothing;
