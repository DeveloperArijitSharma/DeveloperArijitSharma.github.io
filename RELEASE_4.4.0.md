# Lodha Inspiro 4.4.0 — Desktop foundation

- Added a hosted Electron shell for Windows x64, Windows ARM64 and macOS universal DMG packaging.
- Kept the website as the single UI source of truth.
- Added system-browser OAuth with a lodhainspiro://auth/callback deep link.
- Restricted renderer permissions, cross-origin navigation and external links.
- Added desktop build documentation and a GitHub Actions artifact workflow.

Hosted desktop mode needs internet access. Supabase redirect allow-list configuration and platform signing/notarisation are still deployment requirements.
