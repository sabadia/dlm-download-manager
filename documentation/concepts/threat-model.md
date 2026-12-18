# Threat model and security review (F6.6)

Reviewed 2026-10-29 against the code of `main` after M5b. Scope: this app and how it talks to the
dlm daemon. The daemon's own model lives in `sabadia/dlm-server`.

## What is protected

| Asset | Where it lives |
|---|---|
| The daemon's API token | the daemon's `config/token` file (mode 0600, checked) for the managed daemon; the OS secret store (Keychain, Credential Manager, libsecret) for remote profiles, never in `profiles.json` |
| Site logins, cookies, webhook secrets | in the daemon (cookie values encrypted with `cookies.key`, mode 0600); the app shows a secret only on an explicit reveal, once |
| TLS pin of a remote daemon | in `profiles.json` (a public fingerprint, not a secret) |
| The user's files and computer | what a download, a post-action or a plugin can touch |
| Clipboard contents | read only while the window is focused and the watcher is on |

## Who is trusted

- The **user** and the app they run.
- The **managed daemon** on the same machine, started by the app, listening on loopback with a token.
- A **remote daemon** only after the user pinned its certificate.
- **Not trusted:** web pages and other programs (they can hand the app a link), download sources
  (names, headers, redirects, contents), plugin manifests until the user reviews them, any other
  local process, and the network.

## Threats and what answers them

| Threat | Answer | Evidence |
|---|---|---|
| Token stolen from disk | Daemon token file is 0600; remote tokens only in the OS secret store; profile file holds no secret | `SecretTokenVault`, `profile_store_test.dart`; `ls -l` of the daemon's config on macOS |
| Token or credentials in logs, crash files or a support bundle | Everything logged passes the `Redactor` (bearer tokens, authorization and cookie headers, URL credentials, secret-looking keys, the live token, the home directory); the app logs almost nothing and never a link or the clipboard | `packages/dlm_core/test/diagnostics`, `about_test.dart` |
| Man in the middle of a remote daemon | Certificate pinning: only the exact certificate the user confirmed is trusted, CA trust switched off; trust on first use shows the fingerprint | `packages/dlm_api/test/tls_pinning_test.dart` |
| A malicious link opens a second download or a file | `dlm:`, `magnet:`, `ed2k:` and http(s)/ftp only; **any control character or space makes it not a link** (found in this review: a decoded newline could smuggle a second link into the add dialog); `file:` is accepted only as a `.torrent` path read from the launch arguments | `handed_open_test.dart` "hostile links" |
| A local process floods the single-instance port | One line, at most 1 MiB, read with a hard cap and a timeout (found in this review: the whole line was buffered first); what arrives only opens the add dialog, never adds | `instance_endpoint_test.dart` |
| A local process hands the app a link | Accepted: the dialog must be confirmed by the user; any process that can reach loopback can already talk to the user's session | documented |
| A download runs something | Post-actions that run a program or a virus scan are marked with warnings and need a program path; switching on is a deliberate edit | `settings_form_test.dart` "a program action warns" |
| A plugin does more than it says | Installing shows the permissions (hooks and network hosts) first; switching a plugin on is a grant | `plugins_screen.dart`, plugin tests |
| Clipboard snooping | The watcher is off by default, reads only while the window is focused, offers links only, never logs, and offers a value once | `clipboard_watch_test.dart` |
| Secrets shown on screen or copied by accident | Tokens and cookie values appear once on request; copy buttons are explicit | `access_screen.dart`, `cookies_screen.dart` |
| Supply chain | Licences checked against an allow list, SBOM per build, versions pinned by the lock file, the daemon fetched with a checksum check | CI jobs, `tools/fetch_daemon.sh` |
| Outdated or unreachable daemon | Version compatibility is checked and shown; a daemon of another version is replaced | `compatibility_test.dart` |

## The web app

The web app (ADR-004) is this app in a browser, served by the daemon it talks to. What changes:

| Threat | Answer | Evidence |
|---|---|---|
| A credential stolen from the page | There is none to steal: the browser holds an `HttpOnly`, `SameSite=Strict` session cookie the page's script cannot read; no token is in the page or in `localStorage` (preferences only) | `test_web` "opens straight in…", daemon `web_auth_test.go` |
| A script injected into the page | The page's Content-Security-Policy allows scripts and connections to its own origin only (and WebAssembly); nothing is fetched from a CDN, fonts included; the page cannot be framed | `test_web` asserts no request leaves the daemon's origin, and the headers |
| A downloaded file run in the app's origin | `GET /v1/tasks/{id}/content` is always an `application/octet-stream` attachment with `nosniff` and `Content-Security-Policy: sandbox`, so a downloaded `.html` or `.svg` is saved, never shown | daemon `task_content_test.go` |
| Another site makes the browser act | The cookie is `SameSite=Strict` and the daemon refuses cross-site requests that carry it | daemon `TestCookieRequestFromAnotherSiteIsRefused` |
| Guessing the password | Five wrong sign-ins from an address start an exponential wait (429); the app says to wait | `web_ui_test.dart`, daemon `TestLoginIsThrottledPerAddress` |
| Another machine reaching an open daemon | Without a password the UI is shown to this machine only (a loopback peer, a loopback `Host`, no proxy headers); other machines get a page saying how to set one. A bearer token works either way | `test_web` "another machine gets no UI…" |
| A session that outlives its welcome | It ends after 7 days unused, 30 days at most; setting a password ends every other session; a signed-out or ended session closes open dialogs and shows the sign-in | `web_connection_test.dart`, `ConnectionGate` |
| Removing the protection from inside it | A browser session cannot remove the password, and must give the current one to change it | daemon `TestClearPasswordNeedsAToken` |

Accepted: a daemon behind a reverse proxy on the same machine that sends no forwarding headers still
looks local to the daemon, so a password should be set before one is put in front. Text outside the
bundled fonts shows as empty boxes in the browser (no CDN).

## Open or accepted

- **Plain `http://` to a remote daemon.** The Servers screen (**Manage**, **Daemon**) creates profiles and
  accepts `http://` to a non-loopback address without a warning (this page was written before that screen
  existed and said it had none). Use `https://`, where the app pins the certificate.
- **The macOS app is not sandboxed** (`com.apple.security.app-sandbox` is false) because it runs a
  bundled daemon that writes where the user chooses. Hardened runtime and notarisation come with
  packaging: the release scripts sign with the hardened runtime and notarise when signing credentials exist, and the published builds have no Developer ID signature (an ad-hoc signature only) and are not notarised (see [Known limitations](../project/roadmap.md)); Flatpak confines the Linux app (F7.3).
- **Update authenticity** (signed appcasts, EdDSA key) is part of F7.1, F7.2 and F7.4; the update
  check in the app only reads GitHub release metadata over HTTPS and installs nothing.
- **The instance port** accepts any local process (and on a shared machine any local user). The
  effect is limited to opening the add dialog with links that passed the filter above.
- **Native-messaging host** registration writes files into browser directories of the current user;
  it needs the daemon on the same machine. The published extension's ids are built in; others are
  added only by command line. The registration is renewed on start, so the launcher always points
  at the running app, and removed by the uninstallers.
- **Browser extension pairing.** An extension asks the daemon (through the host) to pair; nothing is
  issued until the user allows it in the app, which shows a code to compare with the one the
  extension shows (defence against another program asking at the same moment). The request expires
  after two minutes; the prompt lives in the app and in the system notification only, never in a
  log. The token it gets has the `extension` scope (cannot change settings, manage tokens, export
  cookies or delete data), is limited per token, is listed and revocable under Access, and is
  stored by the extension in its own local storage. A leaked token can add downloads at the rate
  limit and read the list, until revoked.
- **Page addresses from the browser** (the "open the page" action of a waiting download) come from
  web pages. They are opened only if `http` or `https`, and are handed to the system opener as one
  argument, never through a shell (`url_opener.dart`).
- **TLS pin rotation:** a changed certificate is refused until the user re-trusts it; there is no
  automatic rotation.
- **Dependencies** are audited for licences, not for known vulnerabilities; add a scheduled
  `dart pub outdated`/advisory check before 1.0.

## How to re-run the review

Search for what reaches the outside: `Process.run`/`Process.start` (login item, file opener, daemon
service, awake lock), sockets (instance endpoint), file reads of paths that came from outside
(`readOpenedTorrent`, dropped list files: size capped), and every place a string from outside is
put in a dialog or a log. Then read the list above and check that each answer still holds.
