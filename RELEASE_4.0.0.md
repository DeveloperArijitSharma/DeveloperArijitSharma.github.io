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
- Keep privileged implementations in the non-exposed `private` schema; expose only authenticated `SECURITY INVOKER` RPC wrappers.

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
- [x] Admin account `admin@lws.com` assigned and verified in the Supabase project configured by the web app.
- [x] Demo Mode cannot override a valid live Supabase session.
- [x] Student is denied the administrator staff-assignment RPC.
- [x] Existing call-room and parent-link RPC paths pass transactional smoke tests.
- [ ] Real admin account can sign in through a browser and see the ADMIN role.
- [ ] Teacher/staff permissions match the assigned role.
- [ ] Parent access is limited to explicitly linked student data.
- [ ] Core learning and communication flows pass on mobile and desktop.
- [x] 4.0.0 role, staff-management, private-RPC and performance migrations applied to the configured project.
- [x] Database permission smoke tests pass for admin and student identities.
- [x] Added 16 foreign-key indexes and optimized seven RLS policies.
- [x] Removed superseded duplicate school-profile, staff-directory and school-role policies.
- [x] Supabase health advisor reports no findings; performance advisor no longer reports missing FK indexes, repeated auth calls or duplicate permissive school policies.
- [x] All 24 public tables have RLS enabled.
- [x] Public privileged RPC implementations moved to `private` with invoker wrappers; security advisor no longer reports exposed `SECURITY DEFINER` RPCs.
- [x] GitHub Actions JavaScript syntax and contract-test workflow passes on the current `main` branch.
- [x] GitHub Pages build and deployment completed successfully for the latest 4.0.0 development commit.
- [x] Removed an unreachable duplicate mail-form handler and added a regression test.
- [ ] Leaked-password protection enabled in Supabase Auth settings. Supabase advisor still flags this setting; it must be enabled in the Auth dashboard.
- [x] Repository scan found no Supabase service-role or secret key in browser-shipped source.

## Current known setup note
The Supabase project referenced by `config.js` contains the admin account `admin@lws.com`. That account now has the `admin` role and a School Administrator directory record. The browser must be signed into that exact account for the admin assignment to apply. The local demo identity is not an authenticated school account.
