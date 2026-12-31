-- Avviso email a DEXIA Service: quando una richiesta viene affidata a DEXIA (svc = 'richiesta'),
-- il database chiama da solo la funzione "avviso". Così funziona con qualsiasi versione dell'app.
create extension if not exists pg_net with schema extensions;

-- per non mandare due volte la stessa email
alter table public.requests add column if not exists avvisato_at timestamptz;

create or replace function public.avvisa_dexia() returns trigger
language plpgsql security definer set search_path = public, extensions as $$
begin
  if new.svc = 'richiesta' and (tg_op = 'INSERT' or old.svc is distinct from 'richiesta') then
    perform net.http_post(
      url := 'https://ahlujlmovfimodqndmpz.supabase.co/functions/v1/avviso',
      headers := jsonb_build_object('Content-Type', 'application/json',
        'Authorization', 'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFobHVqbG1vdmZpbW9kcW5kbXB6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTU3MjA1OTQsImV4cCI6MjExMTI5NjU5NH0.adN4aPAEdTwjqgWonf7HfoW89pjwkj52rYTlPQ1TByo'),
      body := jsonb_build_object('id', new.id)
    );
  end if;
  return new;
end $$;

drop trigger if exists requests_avvisa_dexia on public.requests;
create trigger requests_avvisa_dexia after insert or update of svc on public.requests
  for each row execute function public.avvisa_dexia();
