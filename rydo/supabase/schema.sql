-- RYDO initial Supabase schema
-- Run in Supabase SQL Editor. Uses authenticated user IDs and row-level security.

create extension if not exists pgcrypto;

create table if not exists public.rydo_rides (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references auth.users(id) on delete cascade,
  vehicle_category text not null check (vehicle_category in ('bike','scooter','auto','cab_non_ac','cab_ac')),
  pickup_address text not null,
  destination_address text not null,
  status text not null default 'requested'
    check (status in ('requested','accepted','captain_arriving','in_progress','completed','cancelled')),
  captain_id uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.rydo_captains (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  city text not null,
  vehicle_category text not null check (vehicle_category in ('bike','auto','cab')),
  status text not null default 'pending'
    check (status in ('pending','approved','rejected','suspended')),
  verification_notes text,
  is_available boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists rydo_rides_customer_created_idx
  on public.rydo_rides(customer_id, created_at desc);
create index if not exists rydo_rides_status_created_idx
  on public.rydo_rides(status, created_at desc);
create index if not exists rydo_captains_status_idx
  on public.rydo_captains(status);

alter table public.rydo_rides enable row level security;
alter table public.rydo_captains enable row level security;

drop policy if exists "Customers can create own ride requests" on public.rydo_rides;
create policy "Customers can create own ride requests"
on public.rydo_rides for insert to authenticated
with check (auth.uid() = customer_id and status = 'requested' and captain_id is null);

drop policy if exists "Customers can read own ride requests" on public.rydo_rides;
create policy "Customers can read own ride requests"
on public.rydo_rides for select to authenticated
using (auth.uid() = customer_id);

drop policy if exists "Users can submit own captain application" on public.rydo_captains;
create policy "Users can submit own captain application"
on public.rydo_captains for insert to authenticated
with check (auth.uid() = user_id and status = 'pending' and is_available = false);

drop policy if exists "Captains can read own application" on public.rydo_captains;
create policy "Captains can read own application"
on public.rydo_captains for select to authenticated
using (auth.uid() = user_id);

-- Deliberately no public UPDATE policies. Captain approval, ride assignment,
-- trip status changes and owner administration must be implemented with
-- authenticated owner/admin authorization or trusted server-side functions.

-- Owner-controlled administration. Run this section after the base schema.
create table if not exists public.rydo_user_roles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('owner','admin')),
  created_at timestamptz not null default now()
);
alter table public.rydo_user_roles enable row level security;

create or replace function public.rydo_is_owner()
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists (
    select 1 from public.rydo_user_roles
    where user_id = auth.uid() and role = 'owner'
  );
$$;

drop policy if exists "Owner reads roles" on public.rydo_user_roles;
create policy "Owner reads roles" on public.rydo_user_roles
for select to authenticated using (public.rydo_is_owner() or user_id = auth.uid());

drop policy if exists "Owner reads all captain applications" on public.rydo_captains;
create policy "Owner reads all captain applications" on public.rydo_captains
for select to authenticated using (auth.uid() = user_id or public.rydo_is_owner());

drop policy if exists "Owner updates captain applications" on public.rydo_captains;
create policy "Owner updates captain applications" on public.rydo_captains
for update to authenticated using (public.rydo_is_owner()) with check (public.rydo_is_owner());

drop policy if exists "Owner reads all rides" on public.rydo_rides;
create policy "Owner reads all rides" on public.rydo_rides
for select to authenticated using (auth.uid() = customer_id or public.rydo_is_owner());

drop policy if exists "Owner updates rides" on public.rydo_rides;
create policy "Owner updates rides" on public.rydo_rides
for update to authenticated using (public.rydo_is_owner()) with check (public.rydo_is_owner());

grant select on public.rydo_user_roles to authenticated;
grant update on public.rydo_captains to authenticated;
grant update on public.rydo_rides to authenticated;

-- OWNER ACTIVATION: sign in to RYDO once, then copy that account's UUID
-- from Supabase Dashboard > Authentication > Users. Replace the placeholder
-- below and run this statement separately. Do not give owner access to anyone else.
-- insert into public.rydo_user_roles(user_id, role)
-- values ('PASTE-YOUR-OWNER-USER-UUID-HERE', 'owner')
-- on conflict (user_id) do update set role = 'owner';
