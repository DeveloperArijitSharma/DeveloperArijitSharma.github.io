# Lodha Inspiro 4.1.0

## Delivered

- Responsive form controls and button wrapping for narrow mobile screens, tablets, laptops and desktop layouts.
- Centered sidebar collapse and mobile-menu hit areas, with correct visibility at each breakpoint.
- Classroom groups with teacher-owned class codes, student self-enrolment by code, class rosters, class-scoped announcements with optional file uploads, and course assignments.
- Classroom roster access is membership-checked. The API exposes SECURITY INVOKER wrappers; privileged implementation functions live in the non-exposed private schema.
- Admin Control Center metrics for students, staff, classrooms and enrolments; searchable student directory; shortcuts to classroom management, school mail, notices and staff permissions.
- School Mail composer with To/CC/BCC, bold, italic, underline, font sizing, file attachments, drafts and threaded replies. BCC recipients are not included in other recipients' message copies.
- Openable school announcement details with attachment links. Product release notes are no longer injected into the school announcement feed.
- PWA app-shell caching plus IndexedDB caching of previously loaded Supabase REST results and offline queuing for compatible REST and Storage writes. AI requests remain online-only.

## Offline behaviour and limits

The app shell can reopen without a network connection after the first successful online visit. Previously loaded data is cached per signed-in user on that device. Supported REST writes and Storage uploads can be queued locally and synchronized when the connection returns.

RPC-dependent operations (for example, joining a classroom by code, recipient resolution for School Mail, and some access-controlled actions), realtime messaging/calling, and AI provider requests still require connectivity. A view that has never been loaded online will not have a cached copy. This is a best-effort offline mode, not a replacement for a live school connection.

## Database

Apply database/lodha-inspiro-4.1.0-classrooms-mail.sql to a fresh environment. It contains the class membership, class announcement, mail metadata, Storage policies and private classroom RPC definitions. For the production database, the corresponding 4.1.0 migrations have been applied and verified.

## Release feed

No release announcement has been inserted into the school announcements table.
