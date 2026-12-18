# ADR-004: The web app

Status: accepted (2026-12-01) · Plan task: W (web)

## Context

DLM was a desktop app that bundles a daemon. People also run the daemon on a NAS or a server and
want to reach it from any browser, without installing anything on the machine they sit at. The
daemon (`dlm-server` v0.9.0) now serves a web UI and signs browsers in; this records how the app
becomes that UI.

## Decisions

**One codebase, a second entry point.** `lib/main_web.dart` runs the same `DlmApp` as `lib/main.dart`.
Everything that needs the machine is behind a Riverpod provider that already had a safe default
(`Unsupported*`), and the web entry point overrides what the browser can do better.
`dart:ffi` and `win32_registry` are the only things dart2js cannot compile: they sit behind
conditional imports (`if (dart.library.ffi)`) with stubs, so the barrel files stay whole.
`dart:io` compiles and is only called on the desktop paths; `PlatformInfo` answers for the OS in
both.

**The server that serves the page is the only server.** `WebConnectionController` talks to
`Uri.base.origin`. There is no server list, no certificate pinning (the browser decides), no token in
the page, no CORS, no mixed content. `PlatformCapabilities` (one provider) says what to hide for
that reason (engines, servers, tray, hotkeys, updates, start at login, clipboard watching), instead
of asking which platform it is.

**A session cookie, never a token.** The browser signs in with a username and password and gets an
`HttpOnly`, `SameSite=Strict` cookie. No credential is readable by the page's script, so XSS cannot
steal one, and nothing is kept in `localStorage` but preferences. A bearer token still works for
every other client; the password protects the UI only. Where the daemon lets a browser in without a
password (this machine, none set) is the daemon's decision (`GET /v1/auth/session`); the app just
asks.

**The event stream is read with `fetch`.** dio's browser adapter holds a response back until it is
complete, so an SSE stream would never deliver. `fetchSseOpener` (behind a conditional import, with
`package:web`) hands the body over as it arrives; the hub's reconnect and `Last-Event-ID` handling
are unchanged. `EventSource` is not used: it cannot report a 401.

**Nothing is fetched from a CDN.** CanvasKit is built in (`--no-web-resources-cdn`), the page's
Content-Security-Policy is `connect-src 'self'`, and the one fallback font the interface needs (the
arrows of the status bar) is vendored under `web/fonts/` with `fontFallbackBaseUrl` pointing at it.
The cost: scripts outside Roboto and that font (CJK file names, emoji) draw as empty boxes in the
browser. The desktop app is unaffected. Allowing Google's font CDN would fix it and would also make
every page load tell Google that it happened; that is a decision for a person to make, not a default.

**No service worker.** `--pwa-strategy=none`. The app ships inside the daemon and changes with it; a
cached old copy would outlive a daemon update. It is still installable (manifest, icons, a secure
context: `localhost` or TLS).

**Files go to the browser's machine.** "Open" and "Show in folder" mean nothing when the daemon is
elsewhere, so a finished file is saved through `GET /v1/tasks/{id}/content` (an anchor with the
`download` attribute; the answer is always an attachment). Dropping a `.torrent` reads the file in
the page and hands the daemon its bytes. Notifications use the browser's Notification API; permission
is asked from the switch in Preferences, because a browser only lets a click ask.

**Packaged for the daemon to embed.** A release builds `dlm-web-<tag>.tar.gz` and its checksum;
`dlm-server`'s `tools/fetch_web.sh` downloads, verifies and embeds it. The package leaves out what
the build never loads (the WebAssembly renderer's CanvasKit variants and debug symbols), which is
about 24 MB of the 42 MB build.

**Desktop layout only.** The web app is the desktop UI in a browser window. It was checked at 820 px
(no overflow) and 420 px (usable but cramped: the sidebar and the list compete). A phone layout is a
design task of its own, not a port, and is not part of this decision.

## Consequences

- A change that touches a provider the web entry point overrides needs a look at `main_web.dart`.
- Code that must run in a browser cannot import `dart:ffi` or a desktop plugin directly: add a
  conditional import and a stub, as `awake_lock_windows.dart` does.
- `test_web/` (Playwright) drives the built app against a real daemon in a real browser; it is the
  only test that proves the pieces fit, and CI runs it.
