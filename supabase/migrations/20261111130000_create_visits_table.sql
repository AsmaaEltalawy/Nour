create table if not exists public.visits (
  id uuid primary key default gen_random_uuid(),
  client_id text not null,
  visit_date timestamptz not null default now(),
  visit_type text not null check (visit_type in ('Examination', 'Follow-up')),
  notes text not null default '',
  section_data jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists visits_client_id_idx
  on public.visits (client_id);

alter table public.visits enable row level security;

create policy "Authenticated users can read visits"
  on public.visits for select
  to authenticated
  using (true);

create policy "Authenticated users can create visits"
  on public.visits for insert
  to authenticated
  with check (true);

create policy "Authenticated users can update visits"
  on public.visits for update
  to authenticated
  using (true)
  with check (true);
