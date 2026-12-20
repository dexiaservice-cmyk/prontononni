-- Ripristina la famiglia di prova dei revisori (se è stata cancellata) e i codici REVNONNI / REVFAMIL.
-- Si può eseguire più volte.
do $$
declare fid uuid := 'a0000000-0000-4000-8000-00000000d0e0';
  m1 uuid := gen_random_uuid(); m2 uuid := gen_random_uuid(); m3 uuid := gen_random_uuid();
begin
  if not exists (select 1 from families where id = fid) then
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
  end if;
  update families set paid_until = date '2030-12-31' where id = fid;
  insert into family_invites (code, family_id, role, created_by, expires_at, reusable) values
    ('REVNONNI', fid, 'nonno', null, timestamptz '2099-12-31', true),
    ('REVFAMIL', fid, 'familiare', null, timestamptz '2099-12-31', true)
  on conflict (code) do update set family_id = excluded.family_id, role = excluded.role, expires_at = excluded.expires_at, reusable = true, used_at = null;
end $$;

select f.id is not null as famiglia_ok, (select count(*) from family_invites where reusable and family_id = 'a0000000-0000-4000-8000-00000000d0e0') as codici
from (select 1) x left join families f on f.id = 'a0000000-0000-4000-8000-00000000d0e0';
