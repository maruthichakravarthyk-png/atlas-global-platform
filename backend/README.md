# ATLAS 3.O secure account backend — setup notes

## What this foundation provides
- Supabase Auth owns credentials; this schema never stores passwords.
- A profile row is created when an authenticated user is created.
- Each signed-in user can read/update only their own profile.
- Driver, merchant and restaurant access begins as a pending partner application.
- No browser/client policy can approve a partner application.

## Setup (owner-operated)
1. Create a Supabase project in your own account.
2. In Project Settings, copy the Project URL and publishable/anon key for later client configuration. Never copy the service-role key into the website or GitHub.
3. Open SQL Editor and run `schema.sql`.
4. In Authentication settings, enable the email sign-in method. Configure an SMS provider before enabling phone OTP; SMS may incur charges.
5. Set the allowed site URL to `https://atlas-global-platform.pages.dev` and add the exact redirect URLs you intend to use.
6. Test with a non-sensitive test account. Verify that one user cannot read another user's profile or applications.
7. Only after these checks should the public registration form be connected.

## Current limitation
The public ATLAS Account Centre is still a demonstration. This SQL file does not activate registration by itself. A Supabase project, Auth configuration, client connection and security tests are still required. No customer details should be entered into the demo form.

## Important security rules
- Never commit service-role keys, database passwords, SMS provider secrets or personal customer data.
- Use the publishable/anon key only with Row Level Security enabled.
- Do not allow users to set their own privileged role. Partner applications remain pending until reviewed.
- Configure backups, rate limits, abuse protection and privacy/retention terms before production launch.
