-- ProntoNonni – eliminazione dell'account dall'app (richiesta da Apple e Google)
-- Chiamata solo dalla funzione "assistente" con la chiave di servizio.
create or replace function public.pn_account_cleanup(p_uid uuid)
returns uuid[] language plpgsql security definer set search_path = public as $$
declare sole uuid[];
begin
  -- famiglie in cui l'utente è l'unico membro: verranno cancellate del tutto
  select coalesce(array_agg(m.family_id), '{}') into sole
    from family_members m
   where m.user_id = p_uid
     and not exists (select 1 from family_members o where o.family_id = m.family_id and o.user_id <> p_uid);
  delete from family_invites where created_by = p_uid;
  update requests set svc_operator = null where svc_operator = p_uid;
  update storage.objects set owner = null, owner_id = null where owner = p_uid or owner_id = p_uid::text;
  return sole;
end $$;
revoke all on function public.pn_account_cleanup(uuid) from public, anon, authenticated;
grant execute on function public.pn_account_cleanup(uuid) to service_role;
