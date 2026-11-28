-- ProntoNonni – iscrizioni dal sito (al posto dei moduli Netlify)
create table if not exists public.leads (
  id         uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  nome       text not null check (char_length(nome) between 1 and 100),
  email      text not null check (char_length(email) between 3 and 200),
  telefono   text check (char_length(telefono) <= 40),
  chi        text check (char_length(chi) <= 60),
  servizi    text check (char_length(servizi) <= 60),
  contattato boolean not null default false
);
alter table public.leads enable row level security;
drop policy if exists leads_insert on public.leads;
drop policy if exists leads_op_read on public.leads;
drop policy if exists leads_op_update on public.leads;
create policy leads_insert on public.leads for insert to anon, authenticated with check (contattato = false);
create policy leads_op_read on public.leads for select using (is_operator());
create policy leads_op_update on public.leads for update using (is_operator()) with check (is_operator());
grant insert on public.leads to anon, authenticated;
grant select, update on public.leads to authenticated;
