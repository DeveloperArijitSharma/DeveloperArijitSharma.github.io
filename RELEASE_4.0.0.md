# Lodha Inspiro 4.0.0 Development

**Track:** 4.0.0 development  
**Current code label:** 4.0.0-dev  
**Baseline:** 3.4.0  
**Status:** In development, not a production release

## Product goal

Deliver one reliable school workspace connecting students, parents, teachers, staff and administrators across learning, communication, AI and cloud files. Preserve the existing Lodha Inspiro identity and visual language. Do not introduce an unrequested Liquid Glass redesign.

## Release workstreams

### 1. Identity, roles and access
- Resolve the signed-in Supabase identity from the live Auth session before loading role-protected screens.
- Keep local Demo Mode isolated from live account state.
- Complete student, parent, teacher, staff and administrator permissions.
- Add clear role diagnostics and recoverable permission errors.
- Verify every protected database operation with RLS.

### 2. Learning workspace
- Unify notebooks, classwork, revision planning, mock tests and subject-focused AI.
- Improve AI reliability, provider fallback and transparent error states.
- Keep student learning data scoped to the correct account and class.

### 3. Inspiro Connect
- Stabilize school messaging, calls, mail, groups, announcements and notifications.
- Improve attachment and file-sharing flows.
- Add calendar and drive integrations only with explicit account authorization.

### 4. Cloud files and offline reliability
- Complete upload progress, storage quotas, file organization and recovery.
- Improve offline essentials, background sync and backup/restore.
- Prevent duplicate writes and preserve local work during network interruptions.

### 5. Responsive quality and release hardening
- Validate mobile, tablet and desktop layouts.
- Improve accessibility, loading, empty, offline and failure states.
- Run role-based end-to-end tests for student, parent, teacher and admin accounts.
- Keep migrations compatible with the existing production schema; do not replay incompatible historical migrations.

## 4.0.0 entry work completed
- Corrected the admin bootstrap target to the Supabase project actually referenced by `config.js` (`orsarmmwvjkltpditpnt`).
- Assigned `admin@lws.com` the `admin` role and added the School Administrator directory record in that project.
- Added and verified role lookup functions plus role-based RLS policies; an authenticated-role SQL smoke test returned `role=admin` and `is_admin=true`.
- Fixed boot ordering so a valid Supabase session takes priority over a stale local Demo Mode flag.
- Clear the Demo Mode flag after password sign-in.
- Verify the live Auth user before looking up their school role.
- Show an explicit warning when School Administration is opened from Demo Mode.
- Mark the running application as `4.0.0-dev`.

## Release gates
- [ ] Real admin account can sign in and sees the ADMIN role.
- [ ] Demo Mode cannot impersonate or mask a live account.
- [ ] Student cannot access staff/admin write operations.
- [ ] Teacher/staff permissions match the assigned role.
- [ ] Parent access is limited to explicitly linked student data.
- [ ] Core learning and communication flows pass on mobile and desktop.
- [ ] Database migrations are reviewed, applied once, and verified.
- [ ] No service-role or secret key is shipped to the browser.

## Current known setup note
The Supabase project referenced by `config.js` contains the admin account `admin@lws.com`. That account now has the `admin` role and a School Administrator directory record. The browser must be signed into that exact account for the admin assignment to apply. The local demo identity is not an authenticated school account.
