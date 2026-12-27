-- ATLAS 3.O account foundation for Supabase
-- Run in Supabase SQL Editor. Never place service-role keys in browser code.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  city text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.partner_applications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  requested_role text not null check (requested_role in ('driver','merchant','restaurant')),
  business_or_vehicle_name text not null default '',
  city text not null default '',
  contact_phone text not null default '',
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  submitted_at timestamptz not null default now(),
  reviewed_at timestamptz,
  unique(user_id, requested_role)
);

create index if not exists partner_applications_user_id_idx on public.partner_applications(user_id);
create index if not exists partner_applications_status_idx on public.partner_applications(status);

create or replace function public.atlas_handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'display_name', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists atlas_on_auth_user_created on auth.users;
create trigger atlas_on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.atlas_handle_new_user();

alter table public.profiles enable row level security;
alter table public.partner_applications enable row level security;

revoke all on public.profiles from anon;
revoke all on public.partner_applications from anon;
grant select, insert, update on public.profiles to authenticated;
grant select, insert on public.partner_applications to authenticated;

drop policy if exists "profile owner reads own profile" on public.profiles;
create policy "profile owner reads own profile"
on public.profiles for select to authenticated
using ((select auth.uid()) = id);

drop policy if exists "profile owner inserts own profile" on public.profiles;
create policy "profile owner inserts own profile"
on public.profiles for insert to authenticated
with check ((select auth.uid()) = id);

drop policy if exists "profile owner updates own profile" on public.profiles;
create policy "profile owner updates own profile"
on public.profiles for update to authenticated
using ((select auth.uid()) = id)
with check ((select auth.uid()) = id);

drop policy if exists "applicant reads own applications" on public.partner_applications;
create policy "applicant reads own applications"
on public.partner_applications for select to authenticated
using ((select auth.uid()) = user_id);

drop policy if exists "authenticated user submits own partner application" on public.partner_applications;
create policy "authenticated user submits own partner application"
on public.partner_applications for insert to authenticated
with check ((select auth.uid()) = user_id and status = 'pending' and reviewed_at is null);

-- Intentionally no client-side policy to approve/reject partner applications.
-- Owner review must be performed through a protected server-side admin process.
