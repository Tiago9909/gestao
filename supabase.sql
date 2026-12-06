-- Executar no Supabase: SQL Editor -> New query -> Run
create table if not exists public.user_data (
  user_id uuid primary key references auth.users(id) on delete cascade,
  orders jsonb not null default '[]'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.user_data enable row level security;

create policy "ler os proprios dados" on public.user_data
  for select using (auth.uid() = user_id);
create policy "criar os proprios dados" on public.user_data
  for insert with check (auth.uid() = user_id);
create policy "atualizar os proprios dados" on public.user_data
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
