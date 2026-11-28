alter table public.requests drop constraint if exists requests_type_check;
alter table public.requests add constraint requests_type_check check (type in ('spesa','farmacia','passaggio','compagnia','casa','pulizie','auto','trainer','sos'));
