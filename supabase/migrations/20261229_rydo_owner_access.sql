-- RYDO owner authorization layer.
-- Apply only after the foundation and service-expansion migrations.
-- The owner UUID already inserted by the project owner is retained.
begin;

create table if not exists public.rydo_owner_allowlist (
  user_id uuid primary key references auth.users(id) on delete cascade,
  added_at timestamptz not null default now()
);

alter table public.rydo_owner_allowlist enable row level security;
revoke all on public.rydo_owner_allowlist from anon, authenticated;

create or replace function public.rydo_is_owner()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.rydo_owner_allowlist a
    where a.user_id = (select auth.uid())
  );
$$;

revoke all on function public.rydo_is_owner() from public, anon;
grant execute on function public.rydo_is_owner() to authenticated;

-- Owner read access is granted only after a successful Supabase session and
-- a positive server-side allowlist check. No client-side role flag is trusted.
drop policy if exists "rydo owner reads captains" on public.rydo_captains;
create policy "rydo owner reads captains" on public.rydo_captains
  for select to authenticated using ((select public.rydo_is_owner()));

drop policy if exists "rydo owner reads vehicles" on public.rydo_vehicles;
create policy "rydo owner reads vehicles" on public.rydo_vehicles
  for select to authenticated using ((select public.rydo_is_owner()));

drop policy if exists "rydo owner reads rides" on public.rydo_bookings;
create policy "rydo owner reads rides" on public.rydo_bookings
  for select to authenticated using ((select public.rydo_is_owner()));

drop policy if exists "rydo owner reads parcels" on public.rydo_parcel_bookings;
create policy "rydo owner reads parcels" on public.rydo_parcel_bookings
  for select to authenticated using ((select public.rydo_is_owner()));

commit;

-- This migration enables owner authentication verification and read-only
-- operational visibility. It does NOT implement dispatch, fare calculation,
-- captain approval mutations, payments, OTP, GPS, notifications or payouts.
-- Those require additional trusted server-side workflows and testing.
