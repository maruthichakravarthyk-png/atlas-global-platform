-- RYDO expanded mobility and parcel schema.
-- Prerequisite: apply 20261228_rydo_foundation.sql first.
-- Review this migration against the target Supabase project before running.

alter table public.rydo_captains drop constraint if exists rydo_captains_vehicle_type_check;
alter table public.rydo_captains add constraint rydo_captains_vehicle_type_check
  check (vehicle_type in ('scooter','bike','auto','cab_ac','cab_non_ac'));

alter table public.rydo_vehicles drop constraint if exists rydo_vehicles_vehicle_type_check;
alter table public.rydo_vehicles add constraint rydo_vehicles_vehicle_type_check
  check (vehicle_type in ('scooter','bike','auto','cab_ac','cab_non_ac'));

alter table public.rydo_bookings drop constraint if exists rydo_bookings_vehicle_type_check;
alter table public.rydo_bookings add constraint rydo_bookings_vehicle_type_check
  check (vehicle_type in ('scooter','bike','auto','cab_ac','cab_non_ac'));

create table if not exists public.rydo_parcel_bookings (
  id uuid primary key default gen_random_uuid(),
  customer_user_id uuid not null references auth.users(id) on delete restrict,
  captain_user_id uuid references public.rydo_captains(user_id) on delete set null,
  parcel_size text not null check (parcel_size in ('small','large')),
  pickup_address text not null,
  delivery_address text not null,
  sender_name text not null,
  sender_phone text not null,
  receiver_name text not null,
  receiver_phone text not null,
  parcel_category text not null check (parcel_category in
    ('documents','clothing','household','permitted_electronics','food_grocery','other_permitted')),
  weight_band text not null check (weight_band in
    ('up_to_1kg','1_to_5kg','5_to_10kg','10_to_20kg','over_20kg_review')),
  special_instructions text,
  status text not null default 'requested' check (status in
    ('requested','quoted','matched','picked_up','in_transit','delivered','cancelled','rejected')),
  quoted_fare_paise integer check (quoted_fare_paise is null or quoted_fare_paise >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists rydo_bookings_customer_created_idx
  on public.rydo_bookings(customer_user_id, created_at desc);
create index if not exists rydo_bookings_captain_status_idx
  on public.rydo_bookings(captain_user_id, status);
create index if not exists rydo_parcel_customer_created_idx
  on public.rydo_parcel_bookings(customer_user_id, created_at desc);
create index if not exists rydo_parcel_captain_status_idx
  on public.rydo_parcel_bookings(captain_user_id, status);

alter table public.rydo_parcel_bookings enable row level security;
revoke all on table public.rydo_parcel_bookings from anon, authenticated;
grant select on table public.rydo_parcel_bookings to authenticated;
grant insert (customer_user_id, parcel_size, pickup_address, delivery_address,
  sender_name, sender_phone, receiver_name, receiver_phone, parcel_category,
  weight_band, special_instructions) on public.rydo_parcel_bookings to authenticated;

drop policy if exists "customer creates own parcel booking" on public.rydo_parcel_bookings;
create policy "customer creates own parcel booking" on public.rydo_parcel_bookings
  for insert to authenticated with check (auth.uid() = customer_user_id);

drop policy if exists "customer and assigned captain read parcel booking" on public.rydo_parcel_bookings;
create policy "customer and assigned captain read parcel booking" on public.rydo_parcel_bookings
  for select to authenticated using (auth.uid() = customer_user_id or auth.uid() = captain_user_id);

-- IMPORTANT: assignment, quotes, status changes, OTP validation, payment capture,
-- proof-of-delivery and owner/admin actions must be trusted server-side operations.
-- Never expose Supabase service-role credentials in client code.
