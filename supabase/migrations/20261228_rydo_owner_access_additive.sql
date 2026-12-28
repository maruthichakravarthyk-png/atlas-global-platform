-- RYDO owner-read access foundation (additive and reversible).
-- Does not alter existing rows, columns, or existing policies.
-- Apply only after reviewing the existing policies. Do NOT add a user until
-- the owner's Supabase Auth UUID has been verified from Authentication > Users.

begin;

create table if not exists public.rydo_owner_allowlist (
  user_id uuid primary key references auth.users(id) on delete cascade,
  added_at timestamptz not null default now()
);

alter table public.rydo_owner_allowlist enable row level security;
revoke all on table public.rydo_owner_allowlist from anon, authenticated;

create or replace function public.rydo_is_owner()
returns boolean
language sql
stable
security definer
set search_path = pg_catalog, public
as $$
  select exists (
    select 1
    from public.rydo_owner_allowlist a
    where a.user_id = auth.uid()
  );
$$;

revoke all on function public.rydo_is_owner() from public, anon;
grant execute on function public.rydo_is_owner() to authenticated;

-- Owner-only read policies. PostgreSQL combines permissive policies with OR;
-- these add owner access without removing the existing customer/driver policies.
drop policy if exists "rydo owner reads profiles" on public.profiles;
create policy "rydo owner reads profiles" on public.profiles
  for select to authenticated using (public.rydo_is_owner());

drop policy if exists "rydo owner reads driver applications" on public.driver_applications;
create policy "rydo owner reads driver applications" on public.driver_applications
  for select to authenticated using (public.rydo_is_owner());

drop policy if exists "rydo owner reads ride bookings" on public.ride_bookings;
create policy "rydo owner reads ride bookings" on public.ride_bookings
  for select to authenticated using (public.rydo_is_owner());

drop policy if exists "rydo owner reads customer orders" on public.customer_orders;
create policy "rydo owner reads customer orders" on public.customer_orders
  for select to authenticated using (public.rydo_is_owner());

-- Grant SELECT at table level; RLS still restricts which rows each user can see.
grant select on public.profiles, public.driver_applications,
  public.ride_bookings, public.customer_orders to authenticated;

commit;

-- IMPORTANT BOOTSTRAP:
-- After applying this migration, add ONLY the verified owner's Auth UUID:
-- insert into public.rydo_owner_allowlist (user_id)
-- values ('YOUR-VERIFIED-AUTH-USER-UUID');
-- Run that INSERT separately in the SQL editor as project owner/postgres.
-- Never put a service-role key in browser/mobile code.
-- This migration provides owner READ access only; approvals, dispatch, payouts,
-- status changes and other privileged writes require audited server functions.
