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
