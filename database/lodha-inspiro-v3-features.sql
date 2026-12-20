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


-- Enforce the same allowance at the Storage object layer when Supabase exposes size metadata.
-- The File Manager metadata trigger above remains as a second guard.
create or replace function public.enforce_file_manager_storage_object_quota()
returns trigger
language plpgsql
security definer
set search_path = public, storage
as $$
declare
  v_owner text;
  v_size bigint;
  v_used bigint;
begin
  if new.bucket_id <> 'file-manager' then return new; end if;
  if auth.uid() is null then raise exception 'Sign in before uploading files.'; end if;
  v_owner := coalesce(new.owner_id::text,auth.uid()::text);
  if v_owner <> auth.uid()::text then raise exception 'You can only upload files to your own storage quota.'; end if;
  v_size := coalesce(nullif(new.metadata->>'size','')::bigint,0);
  if v_size <= 0 then return new; end if;
  perform pg_advisory_xact_lock(hashtextextended(v_owner,0));
  execute 'select coalesce(sum(nullif(metadata->>''size'','''')::bigint),0) from storage.objects where bucket_id=$1 and owner_id::text=$2 and id <> $3'
    into v_used using new.bucket_id,v_owner,new.id;
  if v_used + v_size > 104857600 then
    raise exception 'Your account storage quota is 100 MB. Delete files or upload a smaller file.';
  end if;
  return new;
end;
$$;
do $$
begin
  if to_regclass('storage.objects') is not null
     and exists(select 1 from information_schema.columns where table_schema='storage' and table_name='objects' and column_name='metadata')
     and exists(select 1 from information_schema.columns where table_schema='storage' and table_name='objects' and column_name='owner_id') then
    execute 'drop trigger if exists enforce_file_manager_storage_object_quota on storage.objects';
    execute 'create trigger enforce_file_manager_storage_object_quota before insert or update of metadata, owner_id on storage.objects for each row execute function public.enforce_file_manager_storage_object_quota()';
  else
    raise notice 'Storage object quota trigger was skipped because required Storage columns were not found.';
  end if;
end $$;
