-- Pass five: return charges on a rental, a flag on a client, and the owner's settings kept as one row per key
-- (price overrides, seasons, automatic messages, fines, drivers per stop, staff names). Push with `supabase db push`
-- before switching the database on; the owner app reads all three.
alter table public.rentals add column if not exists charges jsonb not null default '[]';   -- [{k, t, c, mark}]: fuel, km, late, damage
alter table public.clients add column if not exists flag text check (flag in ('trusted', 'blocked'));

create table if not exists public.owner_settings (
  key text primary key check (key in ('prices', 'seasons', 'autos', 'fines', 'drivers', 'staff')),
  value jsonb not null default '{}',
  updated_at timestamptz not null default now()
);
alter table public.owner_settings enable row level security;
drop policy if exists owner_settings_owner_all on public.owner_settings;
create policy owner_settings_owner_all on public.owner_settings for all to authenticated
  using (public.is_owner()) with check (public.is_owner());
grant select, insert, update, delete on public.owner_settings to authenticated;
