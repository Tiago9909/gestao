-- Executar no Supabase (SQL Editor) DEPOIS de registar a conta admin no site.
alter table public.user_data add column if not exists email text;

create table if not exists public.admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);
alter table public.admins enable row level security;

drop policy if exists "ler a propria linha admin" on public.admins;
create policy "ler a propria linha admin" on public.admins
  for select using (auth.uid() = user_id);

drop policy if exists "admin ve tudo" on public.user_data;
create policy "admin ve tudo" on public.user_data
  for select using (exists (select 1 from public.admins a where a.user_id = auth.uid()));

-- Torna esta conta administradora
insert into public.admins (user_id)
select id from auth.users where email = 'tiagomgf9909@gmail.com'
on conflict do nothing;
