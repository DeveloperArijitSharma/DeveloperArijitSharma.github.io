# Lodha Inspiro 5.0.0 — Performance

## Focus

5.0.0 is a performance-focused release for users on slower networks and lower-powered devices. It preserves the existing application screens and navigation.

## Changes

- Defer the Supabase JavaScript SDK until a saved cloud session must be restored or the user starts a cloud sign-in flow. Demo mode no longer downloads the cloud SDK just to open.
- Switch the service worker to cache-first for the local app shell and static same-origin assets. Cached assets are not automatically re-fetched in the background.
- Add a bounded, 12-second, user-scoped in-memory cache for Supabase GET/HEAD requests. Cache snapshots are written to IndexedDB asynchronously so a successful network response does not wait for local disk writes.
- Invalidate read caches after supported writes and realtime chat refreshes.
- Deduplicate the initial authentication event so token refresh and session bootstrap do not repeatedly reload the whole workspace.
- Reduce reminder and alarm checks to once per minute and pause those checks while the tab is hidden.
- Automatically disable decorative cursor motion, expensive blur/shadow effects and nonessential transitions when the browser reports Save-Data, 2G/slow-2G, limited device memory/CPU or reduced-motion preference.

## Compatibility and connectivity

- No database migration is required for the performance changes.
- Existing pages, navigation, Supabase tables, offline queue behavior and Electron wrapper are retained.
- Cloud sign-in, uncached cloud reads, Realtime features and AI requests still require connectivity. The existing offline queue remains limited to supported REST/storage mutations; RPC calls and signed storage URLs are not queued.
- The automatic low-power mode preserves layout and controls; it only reduces decorative visual effects.
- No FPS, startup-time or latency number is claimed without representative device/network benchmarks.

## Verification

Release contract tests, JavaScript syntax validation and the existing browser smoke suite are included in CI. Hardware/network benchmarking still needs real low-end-device and throttled-network testing.
