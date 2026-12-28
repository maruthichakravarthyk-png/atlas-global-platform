-- RYDO foundation migration
-- Apply in Supabase SQL Editor after reviewing the existing schema.
-- This migration creates new RYDO-prefixed tables and does not modify existing tables.

create table if not exists public.rydo_captains (
  user_id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  phone text,
  preferred_language text not null default 'te'
    check (preferred_language in ('te','hi','en')),
  vehicle_type text not null
    check (vehicle_type in ('bike','auto','cab')),
  onboarding_status text not null default 'pending'
    check (onboarding_status in ('pending','under_review','approved','rejected','suspended')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.rydo_vehicles (
  id uuid primary key default gen_random_uuid(),
  captain_user_id uuid not null references public.rydo_captains(user_id) on delete cascade,
  vehicle_type text not null check (vehicle_type in ('bike','auto','cab')),
  make_model text,
  registration_number text,
  document_status text not null default 'pending'
    check (document_status in ('pending','verified','rejected')),
  created_at timestamptz not null default now()
);

create table if not exists public.rydo_bookings (
  id uuid primary key default gen_random_uuid(),
  customer_user_id uuid not null references auth.users(id) on delete restrict,
  captain_user_id uuid references public.rydo_captains(user_id) on delete set null,
  pickup_text text not null,
  drop_text text not null,
  vehicle_type text not null check (vehicle_type in ('bike','auto','cab')),
  status text not null default 'requested'
    check (status in ('requested','matched','captain_arriving','in_progress','completed','cancelled')),
  estimated_fare_paise integer check (estimated_fare_paise is null or estimated_fare_paise >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.rydo_captains enable row level security;
alter table public.rydo_vehicles enable row level security;
alter table public.rydo_bookings enable row level security;

-- Captains can read and update only their own profile. Approval remains server/admin controlled.
drop policy if exists "captain reads own profile" on public.rydo_captains;
create policy "captain reads own profile" on public.rydo_captains
  for select to authenticated using (auth.uid() = user_id);

drop policy if exists "captain updates own contact preferences" on public.rydo_captains;
create policy "captain updates own contact preferences" on public.rydo_captains
  for update to authenticated using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "captain reads own vehicles" on public.rydo_vehicles;
create policy "captain reads own vehicles" on public.rydo_vehicles
  for select to authenticated using (auth.uid() = captain_user_id);

drop policy if exists "captain adds own vehicle" on public.rydo_vehicles;
create policy "captain adds own vehicle" on public.rydo_vehicles
  for insert to authenticated with check (auth.uid() = captain_user_id);

drop policy if exists "captain reads own bookings" on public.rydo_bookings;
create policy "captain reads own bookings" on public.rydo_bookings
  for select to authenticated using (
    auth.uid() = customer_user_id or auth.uid() = captain_user_id
  );

drop policy if exists "customer creates own booking" on public.rydo_bookings;
create policy "customer creates own booking" on public.rydo_bookings
  for insert to authenticated with check (auth.uid() = customer_user_id);

-- No public/anonymous access. Dispatch, payment, admin approval and status transitions
-- must be performed by trusted server-side functions using the service role key.
