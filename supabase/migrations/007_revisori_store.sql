-- Accesso per i revisori di Google Play e App Store:
-- una famiglia di esempio con due codici riutilizzabili che non scadono.
--   REVNONNI -> entra come "telefono dei nonni"
--   REVFAMIL -> entra come familiare (vede anche la vista Famiglia)

alter table public.family_invites add column if not exists reusable boolean not null default false;
alter table public.family_invites alter column created_by drop not null;

create or replace function public.join_family(p_code text, p_my_name text)
returns uuid language plpgsql security definer set search_path = public as $$
declare inv family_invites;
begin
  if auth.uid() is null then raise exception 'Accesso richiesto'; end if;
  select * into inv from family_invites
   where code = upper(trim(p_code)) and (reusable or used_at is null) and expires_at > now();
  if not found then raise exception 'Codice non valido o scaduto'; end if;
  insert into family_members (family_id, user_id, role, display_name)
  values (inv.family_id, auth.uid(), inv.role, p_my_name)
  on conflict (family_id, user_id) do nothing;
  if not inv.reusable then update family_invites set used_at = now() where code = inv.code; end if;
  return inv.family_id;
end $$;

do $$
declare fid uuid := 'a0000000-0000-4000-8000-00000000d0e0';
  m1 uuid := gen_random_uuid(); m2 uuid := gen_random_uuid(); m3 uuid := gen_random_uuid();
begin
  if exists (select 1 from families where id = fid) then return; end if;
  insert into families (id, nonno_name, address, trial_ends, paid_until, auto_service, solo_on, solo_from, solo_to, solo_every)
  values (fid, 'Nonna Lucia', 'Via di esempio 1, Roma', current_date + 30, date '2030-12-31', array[]::text[], true, '09:00', '21:00', 60);
  insert into meds (id, family_id, name, dose, at_time, note) values
    (m1, fid, 'Cardioaspirina', '1 compressa', '08:00', 'Dopo colazione'),
    (m2, fid, 'Vitamina D', '10 gocce', '13:00', null),
    (m3, fid, 'Pressione', '1 compressa', '20:00', 'Con un bicchiere d''acqua');
  insert into contacts (family_id, name, rel, phone, sos) values
    (fid, 'Marco', 'figlio', '333 000 0001', true),
    (fid, 'Giulia', 'nipote', '333 000 0002', true),
    (fid, 'Dott. Ferri', 'medico', '06 000 0003', false);
  insert into appointments (family_id, day, at_time, title, place, companion) values
    (fid, current_date + 7, '10:30', 'Visita dal cardiologo', 'Policlinico', 'Marco');
  insert into messages (family_id, author_name, kind, body) values
    (fid, 'Giulia', 'famiglia', 'Ciao nonna! Domenica veniamo a pranzo da te'),
    (fid, 'Nonna Lucia', 'nonno', 'Che bello! Preparo le lasagne');
  insert into family_invites (code, family_id, role, created_by, expires_at, reusable) values
    ('REVNONNI', fid, 'nonno', null, timestamptz '2099-12-31', true),
    ('REVFAMIL', fid, 'familiare', null, timestamptz '2099-12-31', true);
end $$;

select code, role, reusable, expires_at from family_invites where reusable;
