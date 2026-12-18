# The web build

This page explains how the Flutter app becomes the web version that the daemon serves: the second entry point, what the browser cannot do, how the build is packed and embedded, and how it is tested.

For using the web version, see [Web version](../../guides/web/index.md). The decisions are recorded in [ADR 004](../../adr/0004-web-app.md).

## One codebase, two entry points

- `apps/dlm_app/lib/main.dart` is the desktop entry point.
- `apps/dlm_app/lib/main_web.dart` is the web entry point. It runs the same `DlmApp`.

Everything that needs the machine is behind a Riverpod provider that already had a safe default, and `main_web.dart` overrides what the browser can do better. For example, it replaces the connection controller (`WebConnectionController`), the dropped-files reader, the notifier (`WebNotifier`, the browser's Notification API), the file downloader (`AnchorFileDownloader`), and the local daemon (`MissingDaemon`, because a browser cannot start one). It keeps preferences in browser storage and the log in memory (with a console sink), because there are no files.

A change that touches a provider that `main_web.dart` overrides needs a look at that file.

### What the browser leaves out

`PlatformCapabilities.web()` (`apps/dlm_app/lib/src/platform/capabilities.dart`) is the single place that says what to hide. Instead of asking which platform it is, the UI asks the capability. In the web app these are off: `managesDaemon`, `multiServer`, `canOpenLocalFiles`, `hasTray`, `globalHotkeys`, `clipboardWatch`, `selfUpdate` and `launchAtLogin`. These are on: `browserDownload` and `browserNotifications`.

### Code that must compile for the browser

`dart:ffi` and `win32_registry` cannot be compiled by dart2js. They sit behind conditional imports with stubs, so the barrel files stay whole:

```dart
import 'abi_stub.dart' if (dart.library.ffi) 'abi_ffi.dart';
```

Existing examples are `awake_lock_windows.dart` and its stub, `login_item_win32.dart`, `windows_registry.dart`, and the event-stream opener. `dart:io` compiles but is only called on the desktop paths. When you add code that has to run in a browser, do not import `dart:ffi` or a desktop plugin directly: add a conditional import and a stub.

## How the page talks to the daemon

- **The server that served the page is the only server.** `WebConnectionController` talks to `Uri.base.origin`. There is no server list, no certificate pinning (the browser decides), no token in the page, no CORS and no mixed content.
- **A session cookie, never a token.** The browser signs in with a username and password and gets an `HttpOnly`, `SameSite=Strict` cookie, so page script cannot read a credential. Nothing but preferences goes into `localStorage`. Whether a browser is let in without a password (on the daemon's own machine, with no password set) is the daemon's decision, reported by `GET /v1/auth/session`; the app only asks.
- **The event stream is read with `fetch`.** dio's browser adapter holds a response until it completes, so server-sent events would never arrive. `fetch_sse_opener_web.dart` (using `package:web`) hands the body over as it streams, and the hub's reconnect and `Last-Event-ID` handling are unchanged. `EventSource` is not used because it cannot report a `401`.
- **Files go to the browser's machine.** "Open" and "Show in folder" mean nothing when the daemon is elsewhere, so a finished file is saved through `GET /v1/tasks/{id}/content` (an anchor with `download`; the daemon always answers an attachment). Dropping a `.torrent` file reads it in the page and sends the bytes to the daemon.

## Nothing from a CDN, no service worker

The build is made with `--no-web-resources-cdn` (CanvasKit is in the build), `--pwa-strategy=none` (no service worker, so a cached old copy never hides a newer daemon), and the page's Content-Security-Policy allows `connect-src 'self'`. Flutter would normally fetch a fallback font from Google's font CDN for characters Roboto lacks. `web/flutter_bootstrap.js` instead sets `fontFallbackBaseUrl: 'fonts/'`, and `web/fonts/` holds one vendored font (Noto Sans Symbols, SIL Open Font Licence 1.1) for the arrows of the status bar.

The cost is that text outside Roboto and that font, for example Chinese file names or emoji, draws as empty boxes in the browser. The desktop app is not affected. Allowing a font CDN would fix it but would tell Google about every page load; ADR 004 leaves that as a decision for a person to make.

The app is still installable from the browser's menu (it has a manifest and icons and needs a secure context: `localhost` or TLS).

!!! note "Desktop layout only"
    The web app is the desktop UI in a browser window. ADR 004 records that it was checked at 820 px (no overflow) and 420 px (usable but cramped). A phone layout is a design task of its own and is not part of the web build.

## Packaging

`tools/package_web.sh <version> [outdir]` builds and packs the app:

```sh
cd apps/dlm_app && flutter build web -t lib/main_web.dart --release \
  --no-web-resources-cdn --pwa-strategy=none \
  --build-name <version> --build-number <n> --dart-define=DLM_VERSION=<version>
```

It then copies the build, adds `LICENSE.txt`, and removes what a browser never loads: the WebAssembly renderer's CanvasKit variants (`skwasm*`, `wimp*`, `webparagraph`) and the `*.symbols` debug files. It writes `dlm-web-v<version>.tar.gz` (reproducible when GNU tar is present) and `dlm-web-v<version>.tar.gz.sha256`. Set `SKIP_BUILD=1` to pack an existing `apps/dlm_app/build/web`.

Try it:

```sh
bash tools/package_web.sh 0.0.0-dev dist
ls dist
# dlm-web-v0.0.0-dev.tar.gz  dlm-web-v0.0.0-dev.tar.gz.sha256
```

The release workflow runs this in its `web` job and attaches both files to the app's GitHub release.

## How the daemon embeds it

The daemon is a Go binary, so the web build is embedded with `go:embed` from `internal/webui/dist` (not in git). Fetching it is a separate step:

- `packaging/web-version` in `dlm-server` holds a dlm-app release tag, or `none`.
- `tools/fetch_web.sh` downloads `dlm-web-<tag>.tar.gz` and its `.sha256` from that release, verifies the checksum, refuses an archive with an absolute or parent-relative path or without `index.html`, and unpacks it into `internal/webui/dist`. With `none` it does nothing and the binary serves a placeholder page that says the UI is missing.
- GoReleaser runs it as its first `before` hook; `make web` runs it locally.
- At run time `server.web_dir` (environment variable `DLM_SERVER_WEB_DIR`) serves a directory instead of the embedded copy, which is how you develop against a local build.

The handler (`internal/webui`) serves files with a strict Content-Security-Policy and answers deep links such as `/downloads/active` with `index.html` so the app's router takes over.

To ship a new UI: release the app, put its tag in `packaging/web-version`, release the daemon. See [Releasing](releasing.md).

## Developing the web app

```sh
cd apps/dlm_app
flutter build web -t lib/main_web.dart --release --no-web-resources-cdn --pwa-strategy=none
DLM_SERVER_WEB_DIR=build/web dlm serve --address 127.0.0.1:17171
```

Use an address and home that do not collide with your own daemon, for example `--address 127.0.0.1:18181 --home /tmp/dlm-web-dev`. Then open the address in a browser.

## Tests

`apps/dlm_app/test_web` holds Playwright tests that start their own `dlm serve` for each test, with a fresh `DLM_HOME`, `HOME`, `USERPROFILE` and `XDG_DOWNLOAD_DIR` so nothing reaches a real Downloads folder, and drive the built app in a real browser. Because Flutter draws to a canvas, the tests work through the accessibility tree Flutter publishes. The specs in `tests/web.spec.mjs` cover: opening straight in on the daemon's machine, a download appearing live and completing, a finished file saved by the browser byte for byte, a dropped `.torrent` opening the add dialog, the web password (set, asked of a fresh browser, sign out), and a remote machine getting no UI until a password is set while a token still works.

```sh
cd apps/dlm_app/test_web
npm ci
npx playwright install --with-deps chromium
DLM=/path/to/dlm WEB_DIR=/path/to/unpacked/web npx playwright test
```

`DLM` defaults to `dlm` on the `PATH`; `WEB_DIR` defaults to `../build/web`; `CHROME=/path/to/chrome` uses an installed Chrome instead of Playwright's Chromium. CI builds the archive with `bash tools/package_web.sh 0.0.0-ci dist`, unpacks it, and runs these tests. They are the only tests that prove the build, the daemon's web host and the sign-in fit together.

## Next steps

- [Building and testing](building-and-testing.md) for the CI commands.
- [Remote access to the web version](../../guides/web/remote-access.md) for the operator's view.
- [Architecture](../../concepts/architecture.md) for how the web app relates to the other parts.
