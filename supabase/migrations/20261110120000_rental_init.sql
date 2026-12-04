-- Rental platform: initial data model with row level security for two roles.
-- owner  = fleet manager, approved by an existing owner (the first one is promoted in the SQL editor, see README).
-- renter = client, live at sign-up, sees only their own rows.
-- Applied once by `supabase db push`; `if not exists` / `or replace` wherever the syntax allows it.

create extension if not exists pgcrypto;

-- ===========================================================================
-- Helpers
-- ===========================================================================

-- Stamps updated_at; attached below to every table that has the column.
create or replace function public.set_updated_at() returns trigger
language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end $$;

-- ===========================================================================
-- Tables
-- ===========================================================================

-- profiles: one row per auth user, inserted by trigger (never by clients); role and approval live here.
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  role text not null default 'renter' check (role in ('owner', 'renter')),
  approved boolean not null default false,
  name text not null default '',
  email text check (email = lower(email)),
  phone text not null default '',
  locale text not null default 'fr',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- True for an approved owner. security definer: reads profiles without its RLS, so policies call it without recursion.
create or replace function public.is_owner() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'owner' and approved)
$$;
revoke all on function public.is_owner() from public, anon;
grant execute on function public.is_owner() to authenticated;

-- Only an approved owner changes role or approved. auth.uid() is null without a JWT (SQL editor, service role),
-- which is how the first owner gets promoted.
create or replace function public.profiles_guard() returns trigger
language plpgsql as $$
begin
  if (new.role is distinct from old.role or new.approved is distinct from old.approved)
     and auth.uid() is not null and not public.is_owner() then
    raise exception 'only an approved owner may change role or approved' using errcode = '42501';
  end if;
  return new;
end $$;
create or replace trigger profiles_guard before update on public.profiles
  for each row execute function public.profiles_guard();

-- vehicles: the fleet. plate and VIN never leave the owner side (public_listings omits them).
create table if not exists public.vehicles (
  id uuid primary key default gen_random_uuid(),
  plate text not null unique,
  vin text,
  brand text,
  model text,
  year int,
  category text,                 -- free text; expected: citadine, berline, suv, utilitaire, premium
  color text,
  seats int,
  gearbox text,
  fuel_type text,
  specs jsonb not null default '{}',
  odometer_km int not null default 0,
  fuel_level int not null default 0 check (fuel_level between 0 and 100),   -- percent
  status text not null default 'available' check (status in ('available', 'rented', 'maintenance', 'unavailable')),
  photos jsonb not null default '[]',   -- array of storage paths in vehicle-photos
  damage jsonb not null default '[]',   -- condition marks: [{id, x, y, part, kind, note, at, rental_id, fixed_at}], x and y relative to the car picture
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- vehicle_documents: carte grise, insurance, inspection, tax... as files in vehicle-docs, with expiry.
create table if not exists public.vehicle_documents (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles (id) on delete cascade,
  kind text not null check (kind in ('carte_grise', 'insurance', 'inspection', 'tax', 'other')),
  storage_path text,
  expires_on date,
  created_at timestamptz not null default now()
);

-- vehicle_checks: what each car is due for (by date or km) and when it was done; feeds the live board.
create table if not exists public.vehicle_checks (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles (id) on delete cascade,
  kind text not null check (kind in ('oil_change', 'inspection', 'tax', 'insurance', 'wash', 'refuel', 'maintenance')),
  due_on date,
  due_km int,
  done_at timestamptz,
  note text,
  created_at timestamptz not null default now()
);

-- listings: the public offer for a vehicle (price rules); active = shown on the marketplace.
create table if not exists public.listings (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles (id) on delete cascade,
  title text,
  description text,
  price_day_cents int not null,
  price_week_cents int,
  price_month_cents int,
  deposit_cents int not null default 0,
  min_days int not null default 1,
  included_km_day int,
  extra_km_cents int,
  active boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- public_listings: the marketplace read by anon and renters. Plain view (security_invoker off) owned by
-- postgres, which also owns the tables, so it reads listings and vehicles without their RLS; the view itself
-- keeps only active listings and never exposes plate or VIN. vehicle_id is included because a booking needs it.
create or replace view public.public_listings as
  select l.id, l.vehicle_id, l.title, l.description,
         l.price_day_cents, l.price_week_cents, l.price_month_cents, l.deposit_cents, l.min_days,
         l.included_km_day, l.extra_km_cents,
         v.brand, v.model, v.year, v.category, v.seats, v.gearbox, v.fuel_type, v.photos
  from public.listings l
  join public.vehicles v on v.id = l.vehicle_id
  where l.active;

-- clients: the renter's file (identity, licence, documents, history). profile_id links the account when the
-- renter has one; document paths live in client-docs/<profile id>/... so the renter can read them.
create table if not exists public.clients (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid references public.profiles (id) on delete set null,
  name text not null default '',
  email text check (email = lower(email)),
  phone text not null default '',
  address text,
  birth_date date,
  licence_number text,
  licence_expires_on date,
  id_document_path text,
  licence_document_path text,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index if not exists clients_profile_id_idx on public.clients (profile_id) where profile_id is not null;

-- Sign-up: role from the sign-up metadata ({ data: { role, name } }); renters are live at once and get their
-- client row (so they can book), owners wait for approval by an existing owner.
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  r text := case when new.raw_user_meta_data->>'role' in ('owner', 'renter') then new.raw_user_meta_data->>'role' else 'renter' end;
  n text := coalesce(new.raw_user_meta_data->>'name', new.raw_user_meta_data->>'full_name', '');
begin
  insert into public.profiles (id, role, approved, name, email) values (new.id, r, r = 'renter', n, lower(new.email));
  if r = 'renter' then
    insert into public.clients (profile_id, name, email) values (new.id, n, lower(new.email));
  end if;
  return new;
end $$;
create or replace trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- discounts: codes applied to a rental. value = percent for 'percent', cents for 'fixed'.
-- Renters never read this table; code validation happens server-side later.
create table if not exists public.discounts (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  kind text not null check (kind in ('percent', 'fixed')),
  value int not null,
  starts_on date,
  ends_on date,
  active boolean not null default true,
  max_uses int,
  uses int not null default 0,
  created_at timestamptz not null default now()
);

-- rentals: one booking / contract period. draft -> booked -> out -> returned, or cancelled.
create table if not exists public.rentals (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles (id),
  client_id uuid not null references public.clients (id),
  listing_id uuid references public.listings (id) on delete set null,
  status text not null default 'draft' check (status in ('draft', 'booked', 'out', 'returned', 'cancelled')),
  starts_at timestamptz,
  ends_at timestamptz,
  delivery_place text,
  delivery_at timestamptz,
  pickup_place text,
  pickup_at timestamptz,
  price_cents int not null default 0,
  deposit_cents int not null default 0,
  deposit_status text not null default 'none' check (deposit_status in ('none', 'held', 'captured', 'released')),
  fuel_out int,
  fuel_in int,
  km_out int,
  km_in int,
  discount_id uuid references public.discounts (id) on delete set null,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- True when the rental belongs to the caller's client row. security definer: the tables hanging off rentals
-- call it from their policies without going through rentals' and clients' own RLS.
create or replace function public.is_my_rental(rid uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.rentals r join public.clients c on c.id = r.client_id
    where r.id = rid and c.profile_id = auth.uid())
$$;
revoke all on function public.is_my_rental(uuid) from public, anon;
grant execute on function public.is_my_rental(uuid) to authenticated;

-- rental_extensions: each period change; the contract gets a new version alongside.
create table if not exists public.rental_extensions (
  id uuid primary key default gen_random_uuid(),
  rental_id uuid not null references public.rentals (id) on delete cascade,
  previous_ends_at timestamptz,
  new_ends_at timestamptz,
  price_delta_cents int not null default 0,
  created_at timestamptz not null default now()
);

-- contracts: every version of a rental's contract, text as rendered plus the PDF in the contracts bucket.
create table if not exists public.contracts (
  id uuid primary key default gen_random_uuid(),
  rental_id uuid not null references public.rentals (id) on delete cascade,
  version int not null default 1,
  body text,
  pdf_path text,
  created_at timestamptz not null default now()
);

-- contract_signatures: who signed which version; signature_path = PNG from the canvas in the signatures bucket.
create table if not exists public.contract_signatures (
  id uuid primary key default gen_random_uuid(),
  contract_id uuid not null references public.contracts (id) on delete cascade,
  signer text not null check (signer in ('owner', 'renter')),
  signer_profile_id uuid references public.profiles (id) on delete set null,
  signature_path text,
  signed_at timestamptz not null default now(),
  ip text,
  user_agent text
);

-- invoices: numbered, per client, optionally tied to a rental.
create table if not exists public.invoices (
  id uuid primary key default gen_random_uuid(),
  rental_id uuid references public.rentals (id) on delete set null,
  client_id uuid not null references public.clients (id),
  number text not null unique,
  issued_on date,
  due_on date,
  total_cents int not null default 0,
  status text not null default 'draft' check (status in ('draft', 'sent', 'paid', 'overdue', 'cancelled')),
  pdf_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- payments: money in, against an invoice and/or a rental; provider_ref = the payment provider's id.
create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  invoice_id uuid references public.invoices (id) on delete set null,
  rental_id uuid references public.rentals (id) on delete set null,
  amount_cents int not null,
  method text check (method in ('card', 'transfer', 'cash', 'other')),
  provider text,
  provider_ref text,
  status text not null default 'pending' check (status in ('pending', 'received', 'failed', 'refunded')),
  received_at timestamptz,
  created_at timestamptz not null default now()
);

-- expenses: money out, per vehicle when it applies; receipt in vehicle-docs.
create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid references public.vehicles (id) on delete set null,
  category text not null check (category in ('fuel', 'maintenance', 'insurance', 'tax', 'wash', 'parking', 'fine', 'other')),
  amount_cents int not null,
  spent_on date,
  supplier text,
  receipt_path text,
  note text,
  created_at timestamptz not null default now()
);

-- threads: one conversation per client (optionally about a rental); messages below. Realtime.
create table if not exists public.threads (
  id uuid primary key default gen_random_uuid(),
  rental_id uuid references public.rentals (id) on delete set null,
  client_id uuid not null references public.clients (id),
  subject text,
  last_message_at timestamptz,
  created_at timestamptz not null default now()
);

-- messages: in-app messaging; attachments = array of storage paths.
create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  thread_id uuid not null references public.threads (id) on delete cascade,
  sender_profile_id uuid references public.profiles (id) on delete set null,
  body text not null,
  attachments jsonb not null default '[]',
  read_at timestamptz,
  created_at timestamptz not null default now()
);

-- incidents: reports from the renter or the owner; emergency = surfaced first on the owner side.
create table if not exists public.incidents (
  id uuid primary key default gen_random_uuid(),
  rental_id uuid references public.rentals (id) on delete set null,
  vehicle_id uuid not null references public.vehicles (id),
  reporter_profile_id uuid references public.profiles (id) on delete set null,
  severity text not null default 'low' check (severity in ('low', 'medium', 'high')),
  emergency boolean not null default false,
  description text,
  photos jsonb not null default '[]',   -- storage paths in incident-photos
  status text not null default 'open' check (status in ('open', 'handled', 'closed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- handovers: check-out and check-in state of the car (fuel, km, photos, condition).
create table if not exists public.handovers (
  id uuid primary key default gen_random_uuid(),
  rental_id uuid not null references public.rentals (id) on delete cascade,
  kind text not null check (kind in ('check_out', 'check_in')),
  fuel_level int check (fuel_level between 0 and 100),
  odometer_km int,
  photos jsonb not null default '[]',   -- storage paths in handover-photos
  condition_notes text,
  done_by uuid references public.profiles (id) on delete set null,
  done_at timestamptz not null default now()
);

-- ===========================================================================
-- Indexes: every foreign key plus the board / calendar lookups
-- ===========================================================================
create index if not exists vehicle_documents_vehicle_id_idx on public.vehicle_documents (vehicle_id);
create index if not exists vehicle_checks_vehicle_kind_done_idx on public.vehicle_checks (vehicle_id, kind, done_at);
create index if not exists vehicle_checks_due_on_idx on public.vehicle_checks (due_on);
create index if not exists listings_vehicle_id_idx on public.listings (vehicle_id);
create index if not exists rentals_vehicle_id_idx on public.rentals (vehicle_id);
create index if not exists rentals_client_id_idx on public.rentals (client_id);
create index if not exists rentals_listing_id_idx on public.rentals (listing_id);
create index if not exists rentals_discount_id_idx on public.rentals (discount_id);
create index if not exists rentals_status_period_idx on public.rentals (status, starts_at, ends_at);
create index if not exists rental_extensions_rental_id_idx on public.rental_extensions (rental_id);
create index if not exists contracts_rental_id_idx on public.contracts (rental_id);
create index if not exists contract_signatures_contract_id_idx on public.contract_signatures (contract_id);
create index if not exists contract_signatures_signer_profile_id_idx on public.contract_signatures (signer_profile_id);
create index if not exists invoices_rental_id_idx on public.invoices (rental_id);
create index if not exists invoices_client_id_idx on public.invoices (client_id);
create index if not exists invoices_status_due_idx on public.invoices (status, due_on);
create index if not exists payments_invoice_id_idx on public.payments (invoice_id);
create index if not exists payments_rental_id_idx on public.payments (rental_id);
create index if not exists expenses_vehicle_id_idx on public.expenses (vehicle_id);
create index if not exists threads_rental_id_idx on public.threads (rental_id);
create index if not exists threads_client_id_idx on public.threads (client_id);
create index if not exists messages_thread_created_idx on public.messages (thread_id, created_at);
create index if not exists messages_sender_profile_id_idx on public.messages (sender_profile_id);
create index if not exists incidents_rental_id_idx on public.incidents (rental_id);
create index if not exists incidents_vehicle_id_idx on public.incidents (vehicle_id);
create index if not exists incidents_reporter_profile_id_idx on public.incidents (reporter_profile_id);
create index if not exists handovers_rental_id_idx on public.handovers (rental_id);
create index if not exists handovers_done_by_idx on public.handovers (done_by);

-- ===========================================================================
-- updated_at triggers, RLS on every table, owner_all on every table but profiles
-- ===========================================================================
do $$ declare t text; begin
  foreach t in array array['profiles', 'vehicles', 'listings', 'clients', 'rentals', 'invoices', 'incidents'] loop
    execute format('create or replace trigger %I before update on public.%I for each row execute function public.set_updated_at()', t || '_updated_at', t);
  end loop;
  foreach t in array array['profiles', 'vehicles', 'vehicle_documents', 'vehicle_checks', 'listings', 'clients', 'discounts',
                           'rentals', 'rental_extensions', 'contracts', 'contract_signatures', 'invoices', 'payments',
                           'expenses', 'threads', 'messages', 'incidents', 'handovers'] loop
    execute format('alter table public.%I enable row level security', t);
    if t <> 'profiles' then
      execute format('create policy %I on public.%I for all to authenticated using (public.is_owner()) with check (public.is_owner())', t || '_owner_all', t);
    end if;
  end loop;
end $$;

-- ===========================================================================
-- Policies beyond owner_all
-- ===========================================================================

-- profiles: own row or owner; no insert from clients (the trigger inserts); delete owner only.
create policy profiles_select on public.profiles for select to authenticated
  using (id = auth.uid() or public.is_owner());
create policy profiles_update on public.profiles for update to authenticated
  using (id = auth.uid() or public.is_owner()) with check (id = auth.uid() or public.is_owner());
create policy profiles_delete on public.profiles for delete to authenticated
  using (public.is_owner());

-- listings: anyone reads active ones (anon has no execute on is_owner(), hence its own policy).
create policy listings_public_select on public.listings for select to anon, authenticated
  using (active);

-- clients: the renter reads and edits their own file.
create policy clients_renter_select on public.clients for select to authenticated
  using (profile_id = auth.uid());
create policy clients_renter_update on public.clients for update to authenticated
  using (profile_id = auth.uid()) with check (profile_id = auth.uid());

-- rentals: the renter sees their own; booking from the marketplace = status booked, own client row,
-- an active listing of that vehicle. Price and dates are validated server-side later.
create policy rentals_renter_select on public.rentals for select to authenticated
  using (exists (select 1 from public.clients c where c.id = client_id and c.profile_id = auth.uid()));
create policy rentals_renter_insert on public.rentals for insert to authenticated
  with check (status = 'booked'
    and exists (select 1 from public.clients c where c.id = client_id and c.profile_id = auth.uid())
    and exists (select 1 from public.listings l where l.id = listing_id and l.active and l.vehicle_id = rentals.vehicle_id));

create policy rental_extensions_renter_select on public.rental_extensions for select to authenticated
  using (public.is_my_rental(rental_id));
create policy contracts_renter_select on public.contracts for select to authenticated
  using (public.is_my_rental(rental_id));
create policy handovers_renter_select on public.handovers for select to authenticated
  using (public.is_my_rental(rental_id));

-- contract_signatures: the renter reads signatures on their contracts and adds their own.
create policy contract_signatures_renter_select on public.contract_signatures for select to authenticated
  using (exists (select 1 from public.contracts k where k.id = contract_id and public.is_my_rental(k.rental_id)));
create policy contract_signatures_renter_insert on public.contract_signatures for insert to authenticated
  with check (signer = 'renter' and signer_profile_id = auth.uid()
    and exists (select 1 from public.contracts k where k.id = contract_id and public.is_my_rental(k.rental_id)));

-- invoices and payments: the renter reads their own (via client.profile_id, or the rental).
create policy invoices_renter_select on public.invoices for select to authenticated
  using (exists (select 1 from public.clients c where c.id = client_id and c.profile_id = auth.uid()));
create policy payments_renter_select on public.payments for select to authenticated
  using ((rental_id is not null and public.is_my_rental(rental_id))
    or exists (select 1 from public.invoices i join public.clients c on c.id = i.client_id
               where i.id = invoice_id and c.profile_id = auth.uid()));

-- threads and messages: the renter reads and writes in their own conversations, as themselves.
create policy threads_renter_select on public.threads for select to authenticated
  using (exists (select 1 from public.clients c where c.id = client_id and c.profile_id = auth.uid()));
create policy threads_renter_insert on public.threads for insert to authenticated
  with check (exists (select 1 from public.clients c where c.id = client_id and c.profile_id = auth.uid())
    and (rental_id is null or public.is_my_rental(rental_id)));
create policy messages_renter_select on public.messages for select to authenticated
  using (exists (select 1 from public.threads t join public.clients c on c.id = t.client_id
                 where t.id = thread_id and c.profile_id = auth.uid()));
create policy messages_renter_insert on public.messages for insert to authenticated
  with check (sender_profile_id = auth.uid()
    and exists (select 1 from public.threads t join public.clients c on c.id = t.client_id
                where t.id = thread_id and c.profile_id = auth.uid()));

-- incidents: the renter reads what they reported or what concerns their rental, and reports on their own rental.
create policy incidents_renter_select on public.incidents for select to authenticated
  using (reporter_profile_id = auth.uid() or (rental_id is not null and public.is_my_rental(rental_id)));
create policy incidents_renter_insert on public.incidents for insert to authenticated
  with check (reporter_profile_id = auth.uid() and rental_id is not null and public.is_my_rental(rental_id));

-- ===========================================================================
-- Realtime: threads, messages, rentals (guarded, the publication may already list them)
-- ===========================================================================
do $$ declare t text; begin
  foreach t in array array['threads', 'messages', 'rentals'] loop
    if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;

-- ===========================================================================
-- Storage: vehicle-photos is public; the rest is private. Renter-visible objects live under <profile id>/...
-- ===========================================================================
insert into storage.buckets (id, name, public) values
  ('vehicle-photos', 'vehicle-photos', true),
  ('vehicle-docs', 'vehicle-docs', false),
  ('client-docs', 'client-docs', false),
  ('handover-photos', 'handover-photos', false),
  ('incident-photos', 'incident-photos', false),
  ('contracts', 'contracts', false),
  ('signatures', 'signatures', false)
on conflict (id) do nothing;

drop policy if exists rental_owner_all on storage.objects;
create policy rental_owner_all on storage.objects for all to authenticated
  using (bucket_id in ('vehicle-photos', 'vehicle-docs', 'client-docs', 'handover-photos', 'incident-photos', 'contracts', 'signatures') and public.is_owner())
  with check (bucket_id in ('vehicle-photos', 'vehicle-docs', 'client-docs', 'handover-photos', 'incident-photos', 'contracts', 'signatures') and public.is_owner());
drop policy if exists vehicle_photos_public_read on storage.objects;
create policy vehicle_photos_public_read on storage.objects for select to anon, authenticated
  using (bucket_id = 'vehicle-photos');
drop policy if exists renter_read_own on storage.objects;
create policy renter_read_own on storage.objects for select to authenticated
  using (bucket_id in ('client-docs', 'contracts', 'signatures', 'handover-photos', 'incident-photos')
    and name like auth.uid()::text || '/%');
drop policy if exists renter_upload_own on storage.objects;
create policy renter_upload_own on storage.objects for insert to authenticated
  with check (bucket_id in ('incident-photos', 'signatures') and name like auth.uid()::text || '/%');

-- ===========================================================================
-- Grants (RLS does the filtering)
-- ===========================================================================
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant select on public.listings to anon;
grant select on public.public_listings to anon, authenticated;
