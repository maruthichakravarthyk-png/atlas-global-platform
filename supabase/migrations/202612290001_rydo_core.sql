-- RYDO core production foundation
-- Apply in Supabase SQL Editor. Never put service-role/secret keys in browser code.

create extension if not exists pgcrypto;

create table if not exists public.rydo_owner_allowlist (
  user_id uuid primary key references auth.users(id) on delete cascade,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.rydo_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  phone text,
  account_type text not null default 'customer' check (account_type in ('customer','captain')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.rydo_captains (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  city text not null,
  vehicle_category text not null check (vehicle_category in ('bike','auto','cab')),
  status text not null default 'pending' check (status in ('pending','approved','rejected','suspended')),
  verification_notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.rydo_rides (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references auth.users(id),
  captain_id uuid references public.rydo_captains(id),
  vehicle_category text not null check (vehicle_category in ('scooter','bike','auto','cab_ac','cab_non_ac')),
  pickup_address text not null,
  destination_address text not null,
  status text not null default 'requested' check (status in ('requested','accepted','captain_arriving','in_progress','completed','cancelled')),
  estimated_fare numeric(10,2) check (estimated_fare is null or estimated_fare >= 0),
  final_fare numeric(10,2) check (final_fare is null or final_fare >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.rydo_parcels (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references auth.users(id),
  parcel_size text not null check (parcel_size in ('small','large')),
  sender_name text not null,
  sender_phone text not null,
  receiver_name text not null,
  receiver_phone text not null,
  pickup_address text not null,
  delivery_address text not null,
  weight_band text not null,
  contents_category text not null,
  status text not null default 'requested' check (status in ('requested','accepted','picked_up','in_transit','delivered','cancelled','rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.rydo_trip_events (
  id uuid primary key default gen_random_uuid(),
  ride_id uuid not null references public.rydo_rides(id) on delete cascade,
  actor_id uuid references auth.users(id),
  event_type text not null,
  notes text,
  created_at timestamptz not null default now()
);

create table if not exists public.rydo_audit_logs (
  id bigint generated always as identity primary key,
  actor_id uuid references auth.users(id),
  action text not null,
  entity_type text not null,
  entity_id uuid,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists rydo_rides_customer_created_idx on public.rydo_rides(customer_id, created_at desc);
create index if not exists rydo_rides_status_created_idx on public.rydo_rides(status, created_at desc);
create index if not exists rydo_parcels_customer_created_idx on public.rydo_parcels(customer_id, created_at desc);
create index if not exists rydo_captains_status_created_idx on public.rydo_captains(status, created_at desc);
create index if not exists rydo_trip_events_ride_created_idx on public.rydo_trip_events(ride_id, created_at desc);

create or replace function public.rydo_is_owner()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.rydo_owner_allowlist a
    where a.user_id = auth.uid() and a.active = true
  );
$$;

create or replace function public.rydo_touch_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists rydo_profiles_touch on public.rydo_profiles;
create trigger rydo_profiles_touch before update on public.rydo_profiles
for each row execute function public.rydo_touch_updated_at();
drop trigger if exists rydo_captains_touch on public.rydo_captains;
create trigger rydo_captains_touch before update on public.rydo_captains
for each row execute function public.rydo_touch_updated_at();
drop trigger if exists rydo_rides_touch on public.rydo_rides;
create trigger rydo_rides_touch before update on public.rydo_rides
for each row execute function public.rydo_touch_updated_at();
drop trigger if exists rydo_parcels_touch on public.rydo_parcels;
create trigger rydo_parcels_touch before update on public.rydo_parcels
for each row execute function public.rydo_touch_updated_at();

alter table public.rydo_owner_allowlist enable row level security;
alter table public.rydo_profiles enable row level security;
alter table public.rydo_captains enable row level security;
alter table public.rydo_rides enable row level security;
alter table public.rydo_parcels enable row level security;
alter table public.rydo_trip_events enable row level security;
alter table public.rydo_audit_logs enable row level security;

drop policy if exists "owner reads allowlist" on public.rydo_owner_allowlist;
create policy "owner reads allowlist" on public.rydo_owner_allowlist
for select to authenticated using (public.rydo_is_owner());

drop policy if exists "users read own profile or owner reads all" on public.rydo_profiles;
create policy "users read own profile or owner reads all" on public.rydo_profiles
for select to authenticated using (user_id = auth.uid() or public.rydo_is_owner());
drop policy if exists "users create own profile" on public.rydo_profiles;
create policy "users create own profile" on public.rydo_profiles
for insert to authenticated with check (user_id = auth.uid());
drop policy if exists "users update own profile or owner" on public.rydo_profiles;
create policy "users update own profile or owner" on public.rydo_profiles
for update to authenticated using (user_id = auth.uid() or public.rydo_is_owner())
with check (user_id = auth.uid() or public.rydo_is_owner());

drop policy if exists "captain reads own or owner reads all" on public.rydo_captains;
create policy "captain reads own or owner reads all" on public.rydo_captains
for select to authenticated using (user_id = auth.uid() or public.rydo_is_owner());
drop policy if exists "captain creates own application" on public.rydo_captains;
create policy "captain creates own application" on public.rydo_captains
for insert to authenticated with check (user_id = auth.uid() and status = 'pending');
drop policy if exists "owner updates captain applications" on public.rydo_captains;
create policy "owner updates captain applications" on public.rydo_captains
for update to authenticated using (public.rydo_is_owner()) with check (public.rydo_is_owner());

drop policy if exists "customer reads own rides or owner" on public.rydo_rides;
create policy "customer reads own rides or owner" on public.rydo_rides
for select to authenticated using (customer_id = auth.uid() or public.rydo_is_owner());
drop policy if exists "customer creates own ride" on public.rydo_rides;
create policy "customer creates own ride" on public.rydo_rides
for insert to authenticated with check (customer_id = auth.uid() and status = 'requested' and captain_id is null);
drop policy if exists "owner manages rides" on public.rydo_rides;
create policy "owner manages rides" on public.rydo_rides
for all to authenticated using (public.rydo_is_owner()) with check (public.rydo_is_owner());

drop policy if exists "customer reads own parcels or owner" on public.rydo_parcels;
create policy "customer reads own parcels or owner" on public.rydo_parcels
for select to authenticated using (customer_id = auth.uid() or public.rydo_is_owner());
drop policy if exists "customer creates own parcel" on public.rydo_parcels;
create policy "customer creates own parcel" on public.rydo_parcels
for insert to authenticated with check (customer_id = auth.uid() and status = 'requested');
drop policy if exists "owner manages parcels" on public.rydo_parcels;
create policy "owner manages parcels" on public.rydo_parcels
for all to authenticated using (public.rydo_is_owner()) with check (public.rydo_is_owner());

drop policy if exists "participants and owner read trip events" on public.rydo_trip_events;
create policy "participants and owner read trip events" on public.rydo_trip_events
for select to authenticated using (
  public.rydo_is_owner() or exists (
    select 1 from public.rydo_rides r
    where r.id = ride_id and (
      r.customer_id = auth.uid() or exists (
        select 1 from public.rydo_captains c where c.id = r.captain_id and c.user_id = auth.uid()
      )
    )
  )
);
drop policy if exists "owner writes trip events" on public.rydo_trip_events;
create policy "owner writes trip events" on public.rydo_trip_events
for insert to authenticated with check (public.rydo_is_owner());

drop policy if exists "owner reads audit logs" on public.rydo_audit_logs;
create policy "owner reads audit logs" on public.rydo_audit_logs
for select to authenticated using (public.rydo_is_owner());
drop policy if exists "owner writes audit logs" on public.rydo_audit_logs;
create policy "owner writes audit logs" on public.rydo_audit_logs
for insert to authenticated with check (public.rydo_is_owner());

revoke all on public.rydo_owner_allowlist from anon, authenticated;
grant select on public.rydo_owner_allowlist to authenticated;
grant select, insert, update on public.rydo_profiles to authenticated;
grant select, insert, update on public.rydo_captains to authenticated;
grant select, insert, update on public.rydo_rides to authenticated;
grant select, insert, update on public.rydo_parcels to authenticated;
grant select, insert on public.rydo_trip_events to authenticated;
grant select, insert on public.rydo_audit_logs to authenticated;
grant execute on function public.rydo_is_owner() to authenticated;

-- IMPORTANT: add the owner's authenticated user id to rydo_owner_allowlist
-- using the separate owner bootstrap SQL instructions. Never make the allowlist public.
