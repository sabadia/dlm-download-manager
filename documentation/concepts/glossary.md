# Glossary

The words DLM uses, in alphabetical order, each with the page that explains it. Field names and values are the ones
the daemon's API uses.

## A

**Access (page).** The app page at **Manage**, **Access**: the current sign-in, named tokens, the browser-extension
helper, MCP settings and the web password. See [Settings](../guides/app/settings.md) and
[Security model](security.md).

**Admin scope.** The token scope that may do everything the API offers. The primary token is always `admin`. See
[Scope](#s).

**Allowed origins.** The daemon setting `server.allowed_origins`: browser origins that may call the API from another
site, written as full origins (a wildcard is refused). See [Security model](security.md).

**Archive.** In the app, finished downloads can be moved to an archive. It needs a daemon of version 0.8.0 or
later, and only completed or failed downloads can be archived. See [Managing downloads](../guides/app/managing-downloads.md).

**Awaiting link.** The task status `awaiting_link`: the link expired and the task is waiting for a new one, from the
extension or a manual update. See [Expired links](../guides/app/expired-links.md).

## B

**Bearer token.** The secret a client sends in the `Authorization: Bearer ...` header. See [Token](#t).

## C

**Capture.** What a browser extension sends the daemon for a download: the link, headers, cookies and page. See
[API](../guides/api.md) and [Browser extension](../guides/extension/index.md).

**Category.** An auto-sort rule: files whose extension or MIME type match are saved in the category's folder. See
[Categories](../guides/app/categories.md) and
[Categories and post-processing](../guides/daemon/categories-and-post-processing.md).

**Completed.** The task status for a finished download whose files are in place.

**Config (boot configuration).** The daemon's `config.yaml` and its environment variables and flags (`server.address`,
`server.allow_remote`, `paths.*`, `torrent.*` and so on). It is read when the daemon starts, in contrast to
[settings](#s). See [Configuration](../reference/configuration.md).

**Cookie store.** The daemon's encrypted store of cookies, shared by every engine. See
[Browser and cookies](../guides/daemon/browser-and-cookies.md).

## D

**Daemon.** The background program `dlm serve`. It downloads, stores data and serves the REST API, live events, MCP
and the web UI. See [Daemon](../guides/daemon/index.md).

## E

**Engine.** The part of the daemon that downloads one kind of link, such as `http`, `hls`, `dash`, `bt` (BitTorrent),
`ed2k`, `ftp`, `ytdlp` and `browser` (files found by the headless browser). A task's `engine` is empty until it is resolved. See [Protocols](../guides/daemon/protocols.md).

**Error (status).** The task status `error`: failed; the task's error has a code, a message and whether it can be
retried. See [Errors](../reference/errors.md).

**Event.** A message the daemon streams as server-sent events at `/v1/events` when something changes. See
[Events](../reference/events.md).

**Extension scope.** The restricted token scope of a paired browser extension. See [Scope](#s) and
[Pairing](#p).

## F

**Fingerprint (file).** What identifies the file behind a link (size, strong ETag and file name: two fingerprints match unless one of these differs), so a refreshed link can be checked to point at the same file. See
[Link refresh](../guides/daemon/link-refresh.md).

**Fingerprint (TLS).** `sha256:` followed by 64 hex digits: the SHA-256 of a certificate. Clients pin a self-signed
certificate by it (`--tls-fingerprint`). Not the same as the file fingerprint. See
[Hardening](../guides/hardening.md#2-pin-the-certificate-on-every-client).

**FS roots.** The setting `server.fs_roots`: the absolute directories clients may browse through the daemon. Empty
turns browsing off.

## H

**Hook.** A point where a plugin runs: `resolve`, `refresh`, `start`, `error` or `done`. See
[Plugins](../guides/daemon/plugins.md).

## L

**Link refresh.** Getting a new download link for a task whose link expired. See [Refresh](#r).

**Loopback.** The address of your own computer (`127.0.0.1`, `::1`, `localhost`). The daemon listens only on loopback
by default.

## M

**Main queue.** The built-in queue (ID `main`, name `Main`). It is the default and cannot be deleted. See
[Tasks and queues](../guides/daemon/tasks-and-queues.md).

**Manage.** The part of the app with Categories, Logins, Cookies, Webhooks, Plugins, Browser tool, Import and export,
Statistics, Daemon, Access, Preferences and About.

**MCP (Model Context Protocol).** A standard way for AI assistants to use tools. The daemon offers one at `/mcp`,
behind a token, with fewer permissions than the REST API. See [MCP and agents](../guides/daemon/mcp-and-agents.md).

**Mirror.** Another `http(s)` link to the same file. A ranged download spreads its connections over the mirrors that
serve a file of the same size; others are ignored. Set as `mirrors` in a task's source.

## N

**Named token.** A token you create with `dlm token add` or in **Manage**, **Access**. It starts with `dlmt_`, has a
name and a scope, and can be revoked. See [Token](#t).

**Native host.** The small program `dlm native-host` that a browser starts to let the extension find the app and pair.
It speaks the browser's Native Messaging protocol and uses the primary token, which the extension never sees. See
[Pairing](../guides/extension/pairing.md).

## P

**Pairing.** How a browser extension gets a token of its own: it asks through the native host, the app shows a
six-digit code, you compare it with the one the extension shows and press **Allow**. See
[Pairing](../guides/extension/pairing.md) and [Security model](security.md#browser-extension-tokens-and-pairing).

**Paused.** The task status `paused`: stopped by the user and never started automatically.

**Plugin.** A JavaScript extension that runs inside the daemon in a sandbox. See [Plugins](../guides/daemon/plugins.md).

**Portable mode.** Running the daemon with `--home DIR`, which keeps every directory (and the encryption key file)
below one folder. See [Data and backup](../guides/daemon/data-and-backup.md).

**Post action.** A step run after a download completes: `extract`, `add-torrent`, `command` or `av-scan`. See
[Categories and post-processing](../guides/daemon/categories-and-post-processing.md).

**Postprocessing.** The task status `postprocessing`: the download finished and post actions are running.

**Primary token.** The token in the daemon's `token` file (mode `0600`). It is created on first start and replaced by
`dlm token rotate`.

**Priority.** A task's order within its queue: low (-1), normal (0) or high (1).

**Profile (connection).** In the app, how it reaches one daemon: the local one or a server you added. A profile holds
the address and the certificate fingerprint but not the token. See [Remote daemons](../guides/app/remote-daemons.md).

## Q

**Queue.** An independently scheduled list of tasks with its own settings, schedule and state (`running` or
`stopped`). See [Queues and schedules](../guides/app/queues-and-schedules.md).

**Queued.** The task status `queued`: waiting in its queue for a free slot.

## R

**Read scope.** The token scope for looking but not changing: `GET` and `HEAD` only, and not the paths that hand out
secrets. See [Scope](#s).

**Refresh.** Obtaining a new link for a task whose link expired. The strategies are `origin-redirect` (ask the
original link again), `page-reload` (reopen the page in the internal browser), `extension-capture` (take the link the
extension sees), `plugin` and `manual`. The task is `refreshing` meanwhile. See
[Link refresh](../guides/daemon/link-refresh.md).

**Resolve.** Finding out what a link would download without downloading it: the result is a *resource* with a name, a
size and, for several files, a file list. Also the step in which a plugin or yt-dlp turns a page address into a real
link. See [API](../guides/api.md).

**Resolver kind.** How a task's link was produced: `direct` (a plain link), `browser` (found by the internal
browser), `ytdlp` or `plugin`.

**Resource.** The result of resolving a link: a suggested name, the total size (`-1` when unknown), whether ranges
are supported and the files.

**Running.** The task status `running`: an engine is transferring data.

## S

**Scope.** What a token may do: `admin`, `read` or `extension`. See
[Security model](security.md#bearer-tokens-and-scopes).

**Segment.** A byte range of a file that one connection downloads, with its start, end and the number of bytes done.
See [Tasks and queues](../guides/daemon/tasks-and-queues.md).

**Session (web).** A signed-in browser, carried by the `dlm_session` cookie. It ends after 7 days unused or 30 days at
most. See [Security model](security.md#web-sign-in-and-sessions).

**Settings.** Download behaviour (speed limit, connections, retries, post actions and more) that can be set at three
levels, Global, Queue and Task, where the nearest level that sets a value wins. In contrast to the boot
[config](#c). See [Settings and limits](../guides/daemon/settings-and-limits.md).

**Skin.** One of the four looks of the desktop app: macOS, Fluent (Windows), Adwaita (GNOME) and Breeze (KDE). See
[Appearance and accessibility](../guides/app/appearance-and-accessibility.md).

**Source.** Everything needed to get a task's link again: the current and original link, the page it came from, the
referrer, headers, cookie domains, mirrors and the file fingerprint.

**Stable and beta.** The two release channels. See [About](../project/about.md#release-channels).

## T

**Task.** One download. It has an ID, a queue, a status, a priority, a source, an engine and settings overrides. The
statuses are `queued`, `running`, `paused`, `awaiting_link`, `refreshing`, `postprocessing`, `completed` and `error`.
See [Tasks and queues](../guides/daemon/tasks-and-queues.md).

**TLS.** Encryption of the connection to the daemon. Required whenever the daemon listens beyond loopback. See
[Hardening](../guides/hardening.md).

**Token.** A secret that identifies a client to the daemon. See [Primary token](#p), [Named token](#n) and
[Scope](#s).

**Tool.** A helper program the daemon uses: ffmpeg, yt-dlp or a headless browser. See
[Manage tools](../guides/app/manage-tools.md).

**TrulyLocal.** The daemon's strict test for "this request comes from the machine the daemon runs on": the connection
is loopback, the `Host` header is a loopback name and no proxy header such as `Forwarded` or `X-Forwarded-For` is
present. It decides whether the web UI opens without a password. See
[Security model](security.md#web-sign-in-and-sessions).

**Turbo.** A temporary speed-limit override: `dlm limits override` or Turbo in the app lifts the global limit
for 1 to 1440 minutes, after which the normal limit applies again.

## W

**Web UI (web version).** The desktop app compiled for the browser and served by the daemon at its own address. See
[Web version](../guides/web/index.md).

**Webhook.** An address the daemon sends events to as a JSON `POST`, signed with HMAC-SHA256 when it has a secret.
See [Webhooks](../guides/daemon/webhooks.md).

## See also

- [Errors](../reference/errors.md)
- [Configuration](../reference/configuration.md)
- [Files and paths](../reference/files.md)
