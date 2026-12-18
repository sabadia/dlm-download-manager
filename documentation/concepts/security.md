# Security model

How DLM keeps your downloads, your logins and your computer safe: who can talk to the daemon, how, and what each
kind of access is allowed to do. It is written for everyday users who want to know what is protected, and for
admins who run the daemon on a NAS or a server.

Every statement here was checked against the code of the daemon (v0.9.2), the desktop app (0.6.1) and the browser
extension (0.4.0). Where something is not protected, or not available, the page says so.

!!! note "The short version"
    - The daemon listens on **loopback only** by default (`127.0.0.1:17171`). Other machines cannot reach it.
    - Everything under `/v1` and `/mcp` needs a **bearer token** or a **browser session**. Only a few sign-in and
      health operations are public.
    - To listen on another address the daemon **requires TLS**. It refuses to start otherwise.
    - Tokens have **scopes**: `admin`, `read` and `extension`. The browser extension only ever gets the
      restricted `extension` scope.
    - Cookie values, stored logins and webhook secrets are **encrypted at rest**.
    - Nothing is sent to the makers of DLM. See [Privacy and data](privacy.md).

## The pieces and who trusts whom

```mermaid
flowchart LR
    CLI[CLI and scripts] -- bearer token --> D[(Daemon)]
    APP[Desktop app] -- bearer token --> D
    EXT[Browser extension] -- extension token --> D
    WEB[Web UI in a browser] -- session cookie --> D
    AI[AI assistant] -- bearer token, /mcp --> D
    EXT -. pairing via native host .-> APP
```

The daemon is the only part that downloads files and holds secrets. Every other part is a client of its REST API.
The daemon trusts a client only after it presents a token or a session, and then only for what that credential's
scope allows.

## Loopback by default, TLS for anything else

The default address is `127.0.0.1:17171` (`server.address`). If you set a non-loopback address, the daemon
checks the configuration when it starts and refuses to run unless both of these are true:

- `server.allow_remote` is `true`.
- `server.tls_cert` and `server.tls_key` are both set.

A password is **not** required for a remote bind: the bearer token alone is enough for the CLI, the app and the
extension. The password only gates the browser UI (see [Web sign-in](#web-sign-in-and-sessions)).

`dlm tls init` creates a self-signed ECDSA P-256 certificate (valid for 825 days by default) and prints its
SHA-256 fingerprint. Clients pin that fingerprint instead of trusting a certificate authority. The steps are in
[Hardening](../guides/hardening.md).

## Bearer tokens and scopes

There are two kinds of token.

**The primary token** is a random secret (32 bytes, base64url) that the daemon writes to a file called `token` in
its config directory, readable by its owner only (mode `0600`; directories are created `0700`). The CLI and the
desktop app read it from there. `dlm token rotate` replaces it. On Windows the file inherits the ACL of the per-user
config directory.

**Named tokens** start with `dlmt_` and are created with `dlm token add`. Only the SHA-256 hash is stored, so the
secret is shown once and cannot be recovered. Revoking a token takes effect at once.

| Scope | Who gets it | What it may do |
|---|---|---|
| `admin` | The primary token, and named tokens you create with `--scope admin`. | Everything the API offers. |
| `read` | Named tokens you create with `--scope read`. | `GET` and `HEAD` only, and not the paths that hand out secrets: cookie export, the `/mcp` endpoint, token management and the downloaded files themselves (`/v1/tasks/{id}/content`). |
| `extension` | A paired browser extension. Cannot be created by hand. | Only a fixed list of operations that hand downloads to the daemon and follow them (see below). |

The checks happen in one place, the API's authentication middleware. A token compare of the primary token is
constant-time. An unknown token, or a missing one, gets `401` with `WWW-Authenticate: Bearer realm="dlm"`. A
read-only token that tries to change something gets `403` with the error code `auth.read_only`. Error codes are
listed in [Errors](../reference/errors.md).

!!! tip "Give every client its own token"
    A dashboard, a script or another device should each have a named token, so you can revoke one without
    breaking the others. In the app: **Manage**, **Access**, **Add a token**. On the command line:

    ```sh
    dlm token add --help
    ```

    See [the CLI reference](../reference/cli.md#dlm-token-add).

## Browser extension tokens and pairing

The extension never sees the primary token. It gets a token of its own through **pairing**:

1. The extension asks the app's native host (`dlm native-host`, started by the browser) to pair. The host uses the
   primary token, which only the host reads from the token file.
2. The daemon creates a pending request with a **six-digit code** and shows it in the desktop app. The extension
   shows the same code. You compare them and press **Allow** (or **Deny**).
3. After you allow it, the extension collects its token **once**. If it does not collect it within five minutes,
   the token is revoked.

Limits on pairing: a request waits two minutes for an answer, at most five can wait at the same time, and pairing
works only from the machine the daemon runs on and only with an admin token. Pending requests live in memory, so a
restart drops them.

The `extension` scope is deliberately narrow. It can add downloads, pause, resume and move them, read the task
list, queues and categories, use link refresh, set or clear the temporary speed override, ask the headless browser
to open a page, and import cookies for a download. It cannot change settings, manage
tokens, export cookies, delete anything, install the native host, or use `/mcp`. On top of that, any download an
extension token creates is held to extra rules:

- Only these task settings are allowed: limits, retries, checksum, link refresh and seeding rules. Nothing that
  runs a program, chooses a directory, names a proxy or relaxes TLS.
- The download directory must be inside the download directory or `server.fs_roots`, and absolute paths that
  resolve (through symbolic links) outside them are refused.
- It may not download from the daemon's own machine: loopback, link-local (cloud metadata) and unspecified
  addresses are refused, by literal or by name. Addresses on your local network stay allowed.
- Request rates are limited per token: 10 writes per second (burst 30) and 50 reads per second (burst 100), plus
  caps on cookies, headers and batch sizes per request.

A leaked extension token can therefore add downloads and read the list until you revoke it in **Manage**,
**Access**. Pairing is covered in more detail on the [extension pairing page](../guides/extension/pairing.md).

## Web sign-in and sessions

The daemon serves the web version of the app at its own address. The page itself contains no data: everything comes
from `/v1`, which has its own authentication. A browser signs in with a username and a password and receives a
session cookie. Bearer tokens keep working with or without a web password, so a script is never locked out by it.

**Who sees the UI.** On the machine the daemon runs on, while no password is set, a browser opens straight in.
From any other machine the UI is withheld and sign-in is refused until a password is set. "This machine" is decided
strictly (the code calls it `TrulyLocal`): the connection is loopback, the `Host` header is a loopback name (so a
DNS-rebinding page cannot pass) and none of the proxy headers `Forwarded`, `X-Forwarded-For`, `X-Forwarded-Host`,
`X-Forwarded-Proto`, `X-Forwarded-Port`, `X-Original-Forwarded-For`, `X-Real-Ip`, `Via`, `Cf-Connecting-Ip` or
`True-Client-Ip` is present.

!!! warning "A proxy on the same machine can look local"
    A reverse proxy on the daemon's own machine that sends none of those headers, or a tunnel that rewrites `Host`
    to `localhost`, still looks local to the daemon. If no password is set, its visitors get in with no password.
    **Set a password before putting any proxy or tunnel in front of the daemon.** See [Hardening](../guides/hardening.md).

**The password.** It must have at least 10 characters. It is stored as an **argon2id** hash (64 MiB, one pass, four
lanes) in `config.yaml` under `server.web_auth` and is never returned by the API (`***`). A new password takes
effect at once and signs every other browser out. Set or remove it with `dlm web password set` and
`dlm web password clear`, or in the app under **Manage**, **Access**, **Web access**.

**The session.** The cookie is named `dlm_session`. It is `HttpOnly` and `SameSite=Strict`, and `Secure` when the
daemon itself serves TLS. Only the SHA-256 of its secret is stored. A session ends after 7 days without use, and at
the latest 30 days after sign-in. At most 50 sessions exist; a new one beyond that ends the oldest. List and end
sessions with `dlm web sessions list` and `dlm web sessions revoke`.

**Guessing.** From the fifth wrong sign-in from one address (an IPv6 address counts as its whole `/64`), each
wrong attempt doubles the wait before the next, from 1 second up to 15 minutes. The daemon answers `429` with a
`Retry-After` header. At most four password checks run at once, because each uses 64 MiB.

**A browser session is not a token.** A session may use the API like an admin, except that it cannot create,
rotate or revoke tokens, cannot remove the password, and must give the current password to change it. A session
that could mint a token could use it to undo the password that guards it.

**Other protections.** The cookie of another site is refused by the daemon's cross-origin check, and cross-origin
browser calls only work from origins listed in `server.allowed_origins` (a wildcard is not accepted). The UI is
served with a strict `Content-Security-Policy` (own origin only, WebAssembly allowed), `X-Frame-Options: DENY` and
`Referrer-Policy: same-origin`. Downloaded files are always sent as attachments of type
`application/octet-stream` with `nosniff` and `Content-Security-Policy: sandbox`, and the path is resolved through
symbolic links and must stay inside the task's own location, so a downloaded web page is never shown in the UI's
origin.

## Secrets at rest

| Secret | Where it lives |
|---|---|
| Primary API token | `token` file in the daemon's config directory, mode `0600`. |
| Named tokens, browser sessions | Only their SHA-256 hashes, in the daemon's database. |
| Web password | argon2id hash in `config.yaml` (`server.web_auth.password_hash`). |
| Cookie values, stored site passwords (HTTP Basic and Digest logins), webhook secrets | In the database, **sealed with AES-GCM** (AES-256). |
| The sealing key | In the operating system's keyring (Keychain, Secret Service or Credential Manager). If no keyring is available, in a `cookies.key` file of mode `0600`. With `--home` (portable mode) it is always the file. |
| Request headers and body captured from a browser (can include an `Authorization` header or form fields) | In the database as plain JSON, **not** sealed. Hidden from read-only and extension tokens, visible to admin. |
| Remote server tokens in the desktop app | In the operating system's secure storage, never in the app's profile file. |
| Extension token | In the extension's own storage, **unencrypted** in the browser profile: anyone who can read your profile can read it (revoke it under **Manage, Access**). On Chrome the extension sets the storage access level `TRUSTED_CONTEXTS`, which keeps content scripts away from it. Firefox has no such setting, so there the protection is only that none of the extension's own content scripts read it. |

Secrets go only to an admin credential: token creation and rotation return the token once, the cookie export
returns cookie values, a task carries the request headers and body captured with it, and the global and effective
settings include proxy credentials and the `headers` setting. A read-only or extension caller gets tasks without the
captured headers and body, and in the global and effective task settings the `headers` setting is dropped and proxy
credentials are masked (queue settings and a task's own overrides are not masked).

!!! warning "Back up the key with the data"
    If the sealing key is lost, the sealed values cannot be read again. A key that exists but is corrupt stops the
    daemon from opening the cookie store instead of silently replacing it. See
    [Data and backup](../guides/daemon/data-and-backup.md).

## Code that runs on your machine

Three features can make DLM run code. Each is limited to what you configure with an admin credential.

**Post-action commands.** A post-download action can run a program (the `command` and `av-scan` actions). The
program must be an absolute path, is started **directly and never through a shell**, runs in the task's directory
and is stopped after a timeout (5 minutes unless you set one). Arguments can use the placeholders `{path}`,
`{dir}`, `{name}`, `{taskId}`, `{url}` and `{size}`. Only an admin token or a signed-in browser session can set
these; the extension scope cannot, and neither can MCP. See
[Categories and post-processing](../guides/daemon/categories-and-post-processing.md).

**Plugins.** A plugin is JavaScript that runs inside the daemon in a sandbox (the pure-Go goja engine). It has no
file system, no processes and no `require`. It can reach the network only through `dlm.http`, and only the hosts
its manifest lists under `net`, including after redirects. Each call is interrupted after the manifest's `timeout`
(10 seconds by default, 60 at most), a response is capped at 8 MiB and a plugin's stored data at 256 KiB. When you
install one from git, only `https://` repositories are cloned, and the install is limited to 200 files and 5 MiB.
A plugin still sees the links it resolves, so install only plugins you trust. See [Plugins](../guides/daemon/plugins.md).

**MCP.** AI assistants connect to `/mcp` with a bearer token (read-only and extension tokens are refused there).
An assistant can delete downloads and, with `deleteFiles`, their files. Otherwise what it may change is narrower than the REST API: tasks cannot be given a directory, and settings
changes are limited to `speedLimit`, `maxConnections`, `retry`, `fileExistsPolicy` and `autoCategorize`. Post
actions, proxies, headers and directories are read-only for MCP. See
[MCP and AI agents](../guides/daemon/mcp-and-agents.md).

The daemon also starts programs of its own, such as ffmpeg and yt-dlp. If they are not installed, it can download
pinned builds, checks their SHA-256 and runs them. See [Privacy and data](privacy.md) for when that happens.

## What the threat models cover, and what they do not

The three parts each have a written threat model:

- The [daemon](https://github.com/sabadia/dlm-server/blob/v0.9.2/docs/ARCHITECTURE.md) (security model section),
  the [desktop app](https://github.com/sabadia/dlm-download-manager/blob/main/documentation/concepts/threat-model.md) and the
  [extension](https://github.com/sabadia/dlm-extension/blob/v0.4.0/docs/threat-model.md).

They cover: stolen or leaked tokens, a man in the middle (certificate pinning in the app and CLI), hostile links
and file names, hostile web pages talking to the extension, cross-site request forgery and password guessing
against the web sign-in, a downloaded page running in the UI's origin, and a leaked extension token.

They explicitly **do not** cover, or accept:

- **Other local processes and users on the same machine.** Any process that can read your user's files can read the
  token. The daemon's directories are owner-only; that is the protection. The app's single-instance port accepts
  any local process, but what it receives can only open the add dialog.
- **An admin who is already an admin.** An admin token can run any program through post actions, and can point a
  completed task at any file and download it. This is accepted: it adds nothing a holder of that token could not do.
- **Certificate pinning in a browser.** The extension and the web UI rely on the browser's own TLS checks. The
  extension shows a warning while you type an `http://` address for another computer, but does not forbid it.
- **Plain `http://` to a remote daemon from the desktop app.** The app accepts an `http://` address for a server
  you add and sends the token over it, without a warning. Use `https://`, where the app asks you to trust the
  certificate's fingerprint the first time and then refuses any other certificate.
- **A login in flight while the password changes.** It can finish just after other sessions are ended and holds a
  session for the old password until it idles out. The window is the length of one password check.
- **Safari.** There is no pairing for Safari yet, so it usually holds a token you paste, which is a full-access one (unless you pair by command line on the daemon's own machine).
  See [Known limitations](../project/roadmap.md).
- **Update authenticity.** The app's update check only reads GitHub release metadata over HTTPS and installs
  nothing by itself. The release builds are not signed or notarised.
- **Vulnerable dependencies.** The app's dependencies are audited for licences, not for known vulnerabilities.

## Next steps

- [Hardening checklist](../guides/hardening.md) before you expose the daemon beyond your own computer.
- [Privacy and data](privacy.md): what is stored, and what leaves your machine.
- [Reporting a vulnerability](../project/security.md).
