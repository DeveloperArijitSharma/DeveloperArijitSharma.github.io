# Lodha Inspiro desktop builds

## What this package does

The Electron app is a hosted desktop wrapper. It opens the existing Lodha Inspiro web app at:

https://developerarijitsharma.github.io/

It deliberately keeps the current HTML/CSS/JavaScript interface as the single source of truth. It does not ship a second, divergent copy of the website. A network connection is required to load the app and use Supabase/AI services.

## Build locally

Requirements: Node.js 22 or newer and npm.

1. Install dependencies: npm install
2. Windows x64 installer and portable build: npm run desktop:win
3. Windows ARM64 installer: npm run desktop:win-arm64
4. macOS universal DMG: npm run desktop:mac

Artifacts are written to dist/.

## GitHub Actions

The Desktop Builds workflow can be started manually from Actions or by pushing a v4.7.0 tag. It creates separate Windows x64, Windows ARM64 and macOS universal DMG artifacts. The workflow is a build pipeline; it does not publish or attach releases automatically.

## Google sign-in setup

The desktop wrapper launches Google authorization in the operating system's default browser. Supabase redirects the completed OAuth flow to:

lodhainspiro://auth/callback

Add this exact URL to Supabase Dashboard → Authentication → URL Configuration → Redirect URLs. Keep the Google OAuth Web Client ID and Client Secret in Supabase provider settings. Google Cloud should continue to use the Supabase callback URL as the provider redirect URI.

The desktop app registers the lodhainspiro protocol. Test this on a packaged build and verify email/password sign-in separately. The web site keeps its regular HTTPS OAuth callback.

## Security and permissions

- Renderer Node integration is disabled.
- Context isolation and Chromium sandbox are enabled.
- The preload exposes only an HTTPS external-link action and a narrowly-scoped OAuth callback.
- External windows and cross-origin navigations are opened in the system browser.
- Camera/microphone and notification permissions are granted only to the configured app origin.
- Do not add service-role credentials, Google client secrets or private AI keys to app.js, config.js or the desktop package.

## Signing and notarisation

Signing is not configured in this branch. For public distribution, add the relevant Windows code-signing and Apple Developer ID/notarisation credentials as protected GitHub Actions secrets and configure electron-builder signing. Unsigned installers may trigger SmartScreen or macOS Gatekeeper warnings.

## Hosted-mode limitation

This version does not bundle a local web server or an offline copy of the app. If the hosted site is unavailable, desktop startup may fail. The existing web/PWA service worker continues to provide the browser's offline shell; live authentication, database access and AI requests still need a network connection.
