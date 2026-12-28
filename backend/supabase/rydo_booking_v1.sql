-- RYDO booking foundation v1
-- Run AFTER backend/supabase/schema.sql in Supabase SQL Editor.
-- No service-role key belongs in either app.
create table if not exists public.rydo_driver_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  phone text not null,
  city text not null,
  vehicle_type text not null check (vehicle_type in ('bike','auto','car')),
  vehicle_number text not null,
  licence_number text not null,
  approval_status text not null default 'pending' check (approval_status in ('pending','approved','rejected')),
  created_at timestamptz not null default now()
);

create table if not exists public.rydo_bookings (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references auth.users(id) on delete cascade,
  city text not null default 'Hyderabad',
  pickup text not null,
  destination text not null,
  vehicle_type text not null check (vehicle_type in ('bike','auto','car')),
  customer_phone text not null,
  status text not null default 'requested' check (status in ('requested','accepted','cancelled','completed')),
  driver_id uuid references auth.users(id),
  created_at timestamptz not null default now(),
  accepted_at timestamptz
);

create index if not exists rydo_bookings_customer_idx on public.rydo_bookings(customer_id, created_at desc);
create index if not exists rydo_bookings_dispatch_idx on public.rydo_bookings(city, vehicle_type, status, created_at);
create index if not exists rydo_driver_city_idx on public.rydo_driver_profiles(city, vehicle_type, approval_status);

alter table public.rydo_driver_profiles enable row level security;
alter table public.rydo_bookings enable row level security;
revoke all on public.rydo_driver_profiles from anon;
revoke all on public.rydo_bookings from anon;
grant select, insert on public.rydo_driver_profiles to authenticated;
grant select, insert on public.rydo_bookings to authenticated;

drop policy if exists "driver submits own profile" on public.rydo_driver_profiles;
create policy "driver submits own profile" on public.rydo_driver_profiles
for insert to authenticated with check (user_id = (select auth.uid()) and approval_status = 'pending');
drop policy if exists "driver reads own profile" on public.rydo_driver_profiles;
create policy "driver reads own profile" on public.rydo_driver_profiles
for select to authenticated using (user_id = (select auth.uid()));

drop policy if exists "customer creates own booking" on public.rydo_bookings;
create policy "customer creates own booking" on public.rydo_bookings
for insert to authenticated with check (customer_id = (select auth.uid()) and status = 'requested' and driver_id is null);
drop policy if exists "customer reads own bookings" on public.rydo_bookings;
create policy "customer reads own bookings" on public.rydo_bookings
for select to authenticated using (customer_id = (select auth.uid()));
drop policy if exists "approved driver sees matching requests" on public.rydo_bookings;
create policy "approved driver sees matching requests" on public.rydo_bookings
for select to authenticated using (
  exists (
    select 1 from public.rydo_driver_profiles d
    where d.user_id = (select auth.uid())
      and d.approval_status = 'approved'
      and d.city = rydo_bookings.city
      and d.vehicle_type = rydo_bookings.vehicle_type
  )
  and (status = 'requested' or driver_id = (select auth.uid()))
);

create or replace function public.rydo_accept_booking(p_booking_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking public.rydo_bookings;
begin
  if not exists (
    select 1 from public.rydo_driver_profiles d
    where d.user_id = auth.uid()
      and d.approval_status = 'approved'
  ) then
    raise exception 'Driver account is not approved';
  end if;

  update public.rydo_bookings b
     set status = 'accepted',
         driver_id = auth.uid(),
         accepted_at = now()
   where b.id = p_booking_id
     and b.status = 'requested'
     and exists (
       select 1 from public.rydo_driver_profiles d
       where d.user_id = auth.uid()
         and d.approval_status = 'approved'
         and d.city = b.city
         and d.vehicle_type = b.vehicle_type
     )
  returning b.* into v_booking;

  if not found then
    raise exception 'This booking is no longer available for your account';
  end if;

  return jsonb_build_object('id', v_booking.id, 'status', v_booking.status);
end;
$$;
revoke all on function public.rydo_accept_booking(uuid) from public;
grant execute on function public.rydo_accept_booking(uuid) to authenticated;

-- Owner-only approval: review documents offline, then run a controlled SQL update:
-- update public.rydo_driver_profiles set approval_status='approved' where user_id='AUTH_USER_UUID';
