# Lodha Inspiro Web

A browser-based implementation of the supplied Lodha Inspiro Flutter project. The UI uses the supplied Supabase dashboard capture as a visual reference and includes the supplied fonts, SVG icons, design notes and original Flutter source tree.

## Run it

**Recommended:** run the included local server so assets and the SQL download resolve correctly. Supabase and Groq features also need an internet connection:

1. Extract the ZIP.
2. Open the `Lodha-Inspiro-Web` folder.
3. Double-click `start-local.bat` (Windows with Python installed), or run `python -m http.server 5173` in this folder.
4. Visit `http://localhost:5173`.
5. Select **Explore demo workspace** to use the app without signing in, or sign in with your Supabase account. The standalone `index.html` is the app entry point, but the complete folder must stay together.

## Included modules

- Overview dashboard with workspace status and quick access.
- Email/password sign-in and account creation through Supabase Auth.
- Inspiro AI powered by Groq (API key configured in Settings).
- Notebooks with text/Markdown/PDF sources, source-grounded chat, summaries and editable notes.
- Classwork, assignments and student submissions.
- File Manager with local demo storage or Supabase Storage uploads, downloads, renaming and deletion.
- Messages with chat filters, sending and optional Supabase Realtime refresh.
- Announcements and profile/theme settings.

Demo mode stores its sample data in this browser's local storage. It does not write to Supabase. Clearing browser data removes the local demo workspace.

## Cloud sign-in and data

`config.js` is prefilled with the Supabase project URL and **publishable key already present in the uploaded Flutter source**. A publishable key is designed for client-side use; it is not a substitute for Row Level Security. Do not paste a `service_role` key into this project.

The browser app uses the public Supabase JS client. Sign-in is required before cloud tables can be used. Review the individual SQL migrations in `database/` or the combined `database/lodha-inspiro-setup-bundle.sql` in your Supabase SQL Editor:

1. `supabase_notebooks_schema.sql`
2. `supabase_classroom_schema.sql`
3. `20260908150000_add_file_manager_storage.sql`
4. `file_manager_folders_setup.sql`
5. `supabase_messaging_schema.sql`
6. `supabase_security_hardening.sql`

The folder setup script adds `file_manager_folders` and `folder_id` where they are not already present. Review it before applying to a live database. The source bundle also references existing `chats`, `messages`, `announcements` and `classroom_recordings` tables. Their complete base schemas are not all included in the uploaded source, so this web port does not invent their missing columns or security policies. If a table is absent or a query is blocked by RLS, its page shows the backend error.

## Groq AI setup

Open **Settings → AI assistant**, replace the visible example with your own Groq API key and save. The app uses the model configured in `config.js` (`openai/gpt-oss-120b`) and the endpoint `https://api.groq.com/openai/v1/chat/completions`.

**Security warning:** this is a static browser app. A Groq key entered here is stored in local browser storage and sent directly from the browser to Groq. Do not deploy a shared/public version with a private key. Do not publish a real Groq key inside this static website. For a shared/production deployment, use a protected server-side service.

## Files and references

- `assets/fonts/` contains the supplied Inter, Manrope, Source Code Pro and Codicon files.
- `assets/icons/` contains all 59 supplied SVGs and their `assets.json` manifest.
- `assets/brand/` contains the Lodha World School logo extracted from the Flutter app.
- `reference/supabase-dashboard/` preserves the supplied static Supabase dashboard page, CSS, metadata and images.
- `source/flutter/Lodha-Inspiro-Source-Code-main/` contains the Flutter source used to map the features and schemas.
- `reference/design-spec/DESIGN.md` contains the captured design specification.

## Browser support

Designed for current desktop Chromium/Firefox/Safari and responsive mobile browsers. Demo mode runs without a backend. Supabase authentication, cloud storage, database sync and Groq responses require the relevant online services, configuration and database policies to be available. This package was syntax-checked and statically inspected; a live browser session was not available in the build sandbox, so cloud sign-in and real-device rendering still need a local check.


## Web build

This web workspace is labelled **2.2.6** to match the requested target. The GitHub repository currently exposes the `main` branch source; no `2.2.6` ref was available when checked, so the web build is kept in its own version-labelled directory/branch rather than changing the Flutter app version.

## GitHub sync

The web app is committed in the [web/2.2.6-student-ui branch](https://github.com/DeveloperArijitSharma/Lodha-Inspiro-Source-Code/tree/web/2.2.6-student-ui) under the `web/` directory. The native Flutter `main` branch and its `pubspec.yaml` version were left unchanged.


## v3 feature migration

The web app now includes Planner and reminders, Groq-generated daily/weekly/monthly MCQ practice tests, a privacy-limited parent progress overview, two-person audio/video calling, a school staff/admin area, Google OAuth entry, and a 100 MB per-account file quota.

After applying the original setup bundle and the existing notebook/classroom/file/messaging migrations, run **database/lodha-inspiro-v3-features.sql** in the Supabase SQL Editor. Review the SQL before applying it to an existing production project.

### Google sign-in
The Google button uses Supabase OAuth. Enable Google under Supabase Dashboard → Authentication → Sign In / Providers, configure the Google OAuth client, and add your deployed Pages domain to the Supabase redirect allow-list. The button alone cannot enable Google provider credentials.

### School administration
Every account starts with the student role. A school owner must identify the first admin account and run the one-time role assignment SQL shown at the bottom of the v3 migration. Admins can then add already-registered staff accounts by email and publish school notices. Students cannot assign themselves staff or admin privileges.

### Parent overview
Students generate a one-time invite code in Parent overview and share it privately with a guardian. The guardian signs in to their own account and accepts the code. The parent view exposes counts and mock-test averages only, not messages or notebook contents.

### Calling
Calls use browser WebRTC audio/video and Supabase Realtime broadcast signalling. Calls are limited to two participants and room codes expire. The implementation uses a public STUN endpoint; some networks require a TURN relay for reliable connectivity. A production deployment should configure a trusted TURN provider and test camera/microphone permissions on target devices. Calls require HTTPS and two authenticated accounts.

### Reminders and storage
Browser notifications are delivered while the site is open and notification permission is granted; this static site does not provide push notifications after the browser is closed. Cloud file storage is capped at 100 MB per user in both the UI and a database trigger. Apply the migration for server-side enforcement.


## v3.0 / v3.1 implementation notes

The GitHub Pages app includes AI study tools, provider selection for Groq or Google Gemini, image and scanned-PDF OCR, .dmg file storage/download, school staff roles, parent progress, AI mock tests, calls, reminders, alarms and in-app School Mail.

Apply migrations in this order after the existing base setup and the original notebook, classroom, file-storage and messaging migrations:
1. database/lodha-inspiro-v3-features.sql
2. database/lodha-inspiro-v3.1-mail-alarms.sql
3. database/lodha-inspiro-v3.2-security-hardening.sql
4. database/lodha-inspiro-v3.3-private-helpers.sql

The role model is stored in school_user_roles, not editable Auth user metadata. The first administrator must be assigned by a trusted project owner using the one-time SQL statement at the end of the v3 migration. The admin then assigns school roles to registered school accounts.

School Mail only reaches registered Lodha Inspiro accounts; it is not external SMTP email. Browser alarms and reminders are monitored while the site remains open. OCR downloads Tesseract.js and PDF.js from their CDNs and currently recognises English text. DMG images are stored and downloaded; the website does not mount or execute them.

Gemini and Groq API keys configured in the static site are stored in the current browser profile. This is suitable for a personal test environment only; keys in a public static app are not secret. A school-wide deployment should move provider calls to an authenticated server-side function with keys stored as server secrets. Google sign-in also requires a Google OAuth client configured in Supabase Auth.

Audio/video calling requires HTTPS, microphone/camera access, Realtime authorization, and may need a TURN relay on restrictive networks. It should be tested with two signed-in devices before being used by a school.


## Dashboard widgets

Overview includes configurable quick-view widgets for upcoming reminders, AI mock-test progress, alarms, unread School Mail, Parent overview and AI study tools. Widget visibility is stored in the current browser profile.


The v3.2 and v3.3 migrations restrict privileged RPC execution, move internal authorization helpers into a non-exposed schema, remove editable user-metadata role checks, and consolidate overlapping classroom policies. The existing email-existence helper is no longer callable anonymously.


5. database/lodha-inspiro-v3.4-search-path.sql


## Lodha Inspiro 3.0.0 UI update

The 3.0.0 web UI uses compact form actions, responsive mobile layouts, grouped navigation (Calls under Messages; Inspiro AI and AI mock tests under AI study tools), a distinct study-status Overview, product release announcements, and working keyboard shortcuts. The visible top-bar version is 3.0.0.


## Lodha Inspiro 3.0.2

This release adds automatic AI provider failover between Groq and Gemini. When the selected provider returns a quota or rate-limit error, the app can retry the request with the other configured provider, update the active provider after a successful fallback, and remember the preference. Automatic fallback can be enabled or disabled in Settings → AI assistant. Both provider keys are needed for backup switching; one key still works on its own without a backup.


## Lodha Inspiro 3.3.0–3.4.0

This milestone packages the school authorization and database hardening work. The existing Parent overview and School administration screens use server-enforced roles and linked-account RPCs. The v3.3 migration moves authorization helpers into the non-exposed `private` schema, tightens school-role, staff-directory, announcement, profile, classroom, file and call policies, and removes the old public helper functions. The v3.4 migration pins the search path on file-manager trigger routines.

### Migration order

Apply these in order after the base schema and earlier feature migrations:
1. `database/lodha-inspiro-v3-features.sql`
2. `database/lodha-inspiro-v3.1-mail-alarms.sql`
3. `database/lodha-inspiro-v3.2-security-hardening.sql`
4. `database/lodha-inspiro-v3.3-private-helpers.sql`
5. `database/lodha-inspiro-v3.4-search-path.sql`

A combined copy is available at `database/lodha-inspiro-v3.3-v3.4-release.sql`. Do not apply both the combined file and the two individual migrations. The SQL files being present in GitHub does not mean they have been applied to the connected Supabase project. After applying them, verify role access and run Supabase database security/performance advisors.


## Lodha Inspiro 4.7.0 release branch

The release/5.0-prep-4.3-to-4.7 branch preserves the current 4.2.0 interface and adds the 4.3–4.7 foundations in-place. It does not replace the navigation, theme or page design.

### Included in this branch
- 4.3.0: release metadata and service-worker cache alignment.
- 4.4.0: hosted Electron desktop shell for Windows and macOS. The app loads the existing hosted web application; it does not bundle a second copy of the website.
- 4.5.0: study files can be extracted into the existing Inspiro AI context (TXT, MD, CSV, JSON, PDF, DOCX, PPTX, PNG, JPG and WEBP).
- 4.6.0: attendance marking is added to teacher/admin classroom cards. Apply database/lodha-inspiro-4.6.0-classroom-attendance.sql after the existing classroom and v3.3 private-helper migrations before using it with Supabase.
- 4.7.0: threaded replies use the existing messages.reply_to_message_id field. Apply database/supabase_messaging_schema.sql if that field has not already been added.

### Desktop packaging
See DESKTOP_BUILD.md. Windows x64/ARM64 and macOS universal DMG GitHub Actions builds are configured. Google sign-in in the desktop wrapper uses the system browser and the lodhainspiro://auth/callback deep link. Add that URL to the Supabase Auth redirect allow-list. Google OAuth client secrets remain in Supabase.

### Important deployment notes
- The new SQL migration is committed but has not been applied to your Supabase project from this GitHub workflow.
- AI study-source extraction uses the existing browser-side AI provider setup. Extracted text remains in this browser until cleared, and is sent to the configured AI provider when you submit a prompt.
- The Electron wrapper is hosted-mode: the Windows/macOS app requires a network connection to load the existing site. Offline caching remains a web/PWA capability; AI calls still require internet and a configured AI key.
- Code signing/notarisation are not configured. Public distribution may show operating-system trust warnings until signing credentials are configured.
- Build artifacts are produced by GitHub Actions; no Windows EXE or macOS DMG is claimed until those jobs complete successfully.


## 5.0.0 performance and low-network behavior

Lodha Inspiro 5.0.0 is tuned to reduce avoidable work on slower connections and lower-powered phones and computers:

- The Supabase JavaScript client is loaded only when a saved cloud session needs restoring or when the user chooses email/password or Google sign-in. Demo mode can open without downloading that SDK.
- The service worker uses cache-first delivery for the application shell and static same-origin assets. A resource already in cache is returned without an automatic background re-download.
- Small Supabase GET/HEAD responses are briefly cached in memory per signed-in user to avoid duplicate reads while navigating. Successful changes invalidate that cache. Browser-side IndexedDB snapshots remain available for supported offline reads.
- Devices reporting Save-Data, a 2G/slow-2G connection, limited CPU/memory, or reduced-motion preference automatically disable the decorative cursor glow, costly blur/shadow layers and nonessential UI transitions.
- Background reminder/alarm checks are less frequent and pause while the tab is hidden.

**Connectivity boundary:** signing in, cloud database/storage reads that are not already cached, realtime messaging and AI provider requests still require a working internet connection. Offline queueing only applies to the supported existing REST/storage mutations; RPC calls and signed storage URLs are not queued. Demo workspace data remains local to the browser. Performance can vary with the device, browser, school network and Supabase response time; the release does not claim a measured FPS or latency guarantee.
