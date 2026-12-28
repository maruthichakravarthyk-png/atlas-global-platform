# RYDO Supabase setup

This repository contains the first database foundation for RYDO. It is not a declaration that the service is live.

## Apply the database foundation
1. Open the correct Supabase project.
2. Open SQL Editor and create a new query.
3. Copy the complete contents of `supabase/migrations/202612290001_rydo_core.sql`.
4. Run it once. The migration is designed to be re-runnable for its policies and triggers.

## Add the sole owner
1. In Supabase Authentication, create or confirm the owner's account.
2. In SQL Editor, run the following after replacing the email with the exact owner login email:

```sql
insert into public.rydo_owner_allowlist (user_id)
select id from auth.users where lower(email) = lower('YOUR_OWNER_LOGIN_EMAIL')
on conflict (user_id) do update set active = true;
```

3. Confirm exactly one row was added:
```sql
select a.user_id, u.email, a.active
from public.rydo_owner_allowlist a
join auth.users u on u.id = a.user_id;
```

Do not add collaborators. Keep only the sole owner in this allowlist.

## Public browser configuration
The Project URL and publishable key may be used in browser apps. Never use a Supabase secret/service-role key in HTML, JavaScript, GitHub, or a public repository. Do not commit the publishable key either; configure it locally at runtime or through a public-only config file after verifying the deployment target.

## Current scope
The schema supports authenticated customer profiles, captain applications, ride requests, parcel requests, trip events, owner allowlisting and audit records. Real-time dispatch, OTP/SMS, GPS maps, pricing, payment processing, KYC document storage, insurance, push notifications, production monitoring and legal/compliance checks still require separate provider configuration and end-to-end testing.
