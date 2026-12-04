-- Car documents: the grey card and the rest get a name, a number, an issue date and the file's name and type, and two more
-- kinds (green card, purchase or lease contract). Files go in the private vehicle-docs bucket under <vehicle id>/...
alter table public.vehicle_documents add column if not exists title text;          -- the name of an "other" document
alter table public.vehicle_documents add column if not exists number text;         -- registration, policy or reference number
alter table public.vehicle_documents add column if not exists issued_on date;
alter table public.vehicle_documents add column if not exists file_name text;
alter table public.vehicle_documents add column if not exists mime text;
alter table public.vehicle_documents drop constraint if exists vehicle_documents_kind_check;
alter table public.vehicle_documents add constraint vehicle_documents_kind_check
  check (kind in ('carte_grise', 'insurance', 'green_card', 'inspection', 'tax', 'purchase', 'other'));
create index if not exists vehicle_documents_expires_on_idx on public.vehicle_documents (expires_on);
