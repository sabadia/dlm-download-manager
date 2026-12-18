# The extension

This page describes the `dlm-extension` repository: the stack, the rules that Manifest V3 forces on the code, how the source is organised, how the extension finds and pairs with the daemon, and how its API client is generated.

For using the extension, see [Browser extension](../../guides/extension/index.md).

## Stack

- **WXT** (a browser-extension build tool) with **TypeScript** in `strict` mode plus `noUncheckedIndexedAccess`, and **Preact** for the popup, options and panels.
- **Manifest V3 on every browser.** Chromium browsers run the background as a service worker; Firefox runs it as an event page. Safari is a reduced build, described below.
- **pnpm** for packages, **Vitest** with `happy-dom` for unit tests, **Playwright** for end-to-end tests, **ESLint** and **Prettier**.
- The Chromium build has a fixed extension id (set by a public key in `wxt.config.ts`) and the Firefox add-on has a fixed id (`dlm-extension@sabadia.github.io`). The daemon's native-host allow-list refers to both, so they never change.

## Layout

```text
entrypoints/
  background.ts           the background: registers every listener synchronously
  gesture.content.ts      content script: Alt/Shift state
  page.content.ts         content script: links, <video>, page hints, magnet and ed2k clicks
  popup/ sidepanel/ options/ ask/ links/    Preact pages
src/background/           register.ts (listener wiring), services.ts (builds the services), handlers.ts, surface.ts
src/lib/
  api/                    the typed daemon client (client.ts), generated schema.d.ts, SSE reader, errors
  connection/             finds the daemon: local through the native host, or remote
  native/                 the native-messaging host client
  pairing/                the pairing flow and browser detection
  intercept/              download hand-off: rules, metadata, cookies, observations
  downloads/ links/ media/ files/ refresh/ remote/
  settings/ storage/      settings schema, migrations and stores over storage.local / storage.session
  log/                    ring log and the redactor
  i18n/                   message catalogue
src/ui/                   shared Preact components (files panel, pairing, remote targets)
e2e/                      Playwright specs, a daemon launcher, a fixture website
spec/                     pinned OpenAPI document and the list of operations the client uses
tools/                    generate-api.mjs, check-contract.mjs, check-licenses.mjs, Safari scripts
docs/                     CONVENTIONS.md, PLAN.md, ADR, browser-differences.md, safari.md, spikes
```

`src/background/services.ts` builds every service (`ConnectionService`, `InterceptService`, `LinksService`, `MediaService`, `RefreshService`, `RemoteService`, `PairingService`, `DownloadsService` and others) from an `Environment` object that describes what the browser offers. Because the browser APIs are passed in as small interfaces ("ports"), the same services are built and tested without a browser.

## Rules that Manifest V3 imposes

From `docs/CONVENTIONS.md`:

- **Register every listener synchronously at the top level of the background entry.** In Firefox, a `webRequest` listener registered after an `await` receives nothing. Listeners read their state from storage.
- **The background keeps no state in memory that matters.** It lives in `storage.session` or `storage.local` and survives a restart of the worker. The one bounded exception is the request cache of the download hand-off: it lives seconds, is capped, and losing it only costs metadata.
- **Never intercept our own downloads.** Fallback downloads the extension starts are recognised and left alone.
- **Secrets.** Tokens live only in `storage.local` (never `sync`), are never logged, never put in a URL, and never sent to a content script or page. Errors shown to the user and written to the log pass through a redactor.
- **Pages are untrusted.** Content scripts only report what they saw. The background validates the sender of every message (extension id, frame, tab).
- **Least data.** Cookies are read only for the download's own domain, not in a private window unless the user allowed it, and are sent to a per-task jar. The headers sent are an allow-list.
- **Smallest permission set**, each justified in `docs/PLAN.md`. A new permission is a plan change.
- **No remote code, no `eval`, no analytics**, and no network except to the user's DLM targets and the checks of files, playlists and torrents on the pages' own sites.
- **Both browsers.** Use the `browser` namespace through WXT. Anything Chrome-only or Firefox-only is isolated in one adapter file and listed in `docs/browser-differences.md`.
- **Pure logic is in plain functions** (rules, classifier, playlist parsing, redaction) with table tests and no browser API.

## The manifest

`wxt.config.ts` generates it. The permissions are `storage`, `nativeMessaging`, `alarms`, `webRequest`, `sidePanel` (Chromium builds), `cookies`, `contextMenus`, plus `downloads` and `notifications` (not in Safari) and `webRequestBlocking` (Firefox only). Host permissions are `http://127.0.0.1/*`, `http://localhost/*`, `http://*/*` and `https://*/*`. The Chromium build sets `minimum_chrome_version` to 116 and the Firefox build sets `strict_min_version` to 140.0 and declares `data_collection_permissions: { required: ['none'] }`. The default shortcuts are `Alt+Shift+D` (open files), `Alt+Shift+I` (toggle intercept) and `Alt+Shift+O` (open options). The user-facing meaning of each permission is in [Privacy](../../guides/extension/privacy.md).

Safari removes `side_panel`, the `sidePanel` permission, `downloads` and `notifications`, and uses `background.scripts` instead of a service worker (a build hook in `wxt.config.ts`). The background checks for each API before registering a listener, so a missing one skips the feature. See `docs/safari.md` in the repository, and [Browsers](../../guides/extension/browsers.md).

## Finding the daemon and pairing

The extension never guesses the daemon's address. ADR 0001 chose **Native Messaging** for local discovery and pairing:

1. The extension asks the native host (`dev.sabadia.dlm`, the `dlm native-host` command) to `connect`. The host reads the daemon's real address from `runtime.json` on every call, so a daemon on a random port, or one that restarted, is found.
2. To pair, the extension sends `pair`. The host, which alone reads the daemon's primary token file, asks the daemon for a pairing. The daemon creates a pending pairing with a six-digit code. The user compares the code and allows it in the desktop app.
3. `pair.status` returns the extension's own scoped token, once. The extension keeps it in `storage.local`.
4. From then on, the extension calls the daemon's REST API directly with `fetch` (and SSE through a streaming `fetch`).

Remote servers are a URL plus a token the user enters, with HTTPS recommended. The scoped token can capture and manage downloads, resolve links, import cookies, read events, health and limits. It cannot change settings, manage tokens, export cookies, use the native-host operations or delete data. The daemon side lives in `internal/nativehost`, `internal/auth` (pairings) and the `api` package.

ADR 0001 left open whether Chrome's Local Network Access would stop a service worker reaching `127.0.0.1`, with the native host as a proxy fallback. Spike E0.5 (`docs/spikes/e0-5.md`) tested Chrome 156 and Firefox 159 and found that a background with host access can call the loopback daemon directly: no prompt, no preflight. The native host therefore does not proxy requests, and no second transport is planned, although the client keeps a small transport interface.

## The generated API client

`src/lib/api/schema.d.ts` is generated from `spec/openapi-3.0.json`, a copy of a daemon release's `dlm_<version>_openapi-3.0.json` asset:

```sh
pnpm generate:api   # writes src/lib/api/schema.d.ts (records the spec's SHA-256 in a header)
pnpm check:api      # fails when the committed file is out of date (CI runs this)
```

`tools/check-contract.mjs` is the nightly guard: it compares the pinned document with the newest daemon release for the operations listed in `spec/used-operations.json` (and the response fields the client reads), and fails when an operation is gone or moved, a request body gained a required field, or a response field vanished. To update the contract, replace `spec/openapi-3.0.json` with the new asset, run `pnpm generate:api`, and fix type errors.

## Tests

- `pnpm test` runs Vitest (`src/**` and `entrypoints/**`, `*.test.ts(x)`). `pnpm test:coverage` enforces thresholds of 88% statements, 80% branches, 90% functions and 90% lines over `src/lib/**`.
- `pnpm e2e` builds both browsers and runs Playwright. The `chromium` project loads the built extension in Chromium against a real `dlm serve` and a local fixture site; the `firefox` project drives Firefox through geckodriver (Playwright cannot load a Firefox extension) in `e2e/specs-firefox`. Each test gets its own browser profile and daemon, one at a time. Set `DLM=/path/to/dlm`.
- Tests must not use the network except the fixture site and the local daemon, and a bug fix comes with the test that failed.

Commands and the CI jobs are in [Building and testing](building-and-testing.md).

## Next steps

- [Contributing](../contributing.md) for the phase-based workflow.
- [Releasing](releasing.md) for the zips, the signed `.xpi` and the Safari downloads.
- [Decisions](https://github.com/sabadia/dlm-extension/tree/main/docs) for ADR 0001.
