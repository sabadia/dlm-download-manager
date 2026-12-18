# Daemon troubleshooting

This page is organised by what you see: an error message, a task stuck in a state, a command that does not behave. Messages are quoted from the code or from real runs of v0.9.2. For the complete list of error codes see [Errors](../../reference/errors.md).

For problems in the desktop app see [App troubleshooting](app.md); for the extension see [Extension troubleshooting](extension.md); across everything, [Help](index.md).

## First, look at the evidence

```sh
dlm health                        # is a daemon answering, and is your token accepted?
dlm system info                   # directories, engines, which ffmpeg / yt-dlp / browser it found
dlm logs -n 50 --level warn       # recent warnings and errors
dlm task get ID -o json           # status, error.code, error.message, source
dlm task refresh-history ID       # why a link refresh did or did not work
```

The daemon keeps the last 5000 log records in memory (`dlm logs`); the log file is `dlm.log` in the log directory (default: `logs` inside the data directory), rotated at 20 MB, five backups, 30 days (`log.max_size_mb`, `log.max_backups`, `log.max_age_days`). `--log-level debug` (or `dlm config set log.level debug`, then restart) gives more detail, and `--log-stderr` also prints to the terminal.

## Connecting

### `dlm daemon is not running at http://127.0.0.1:17171`

```text
error: dlm daemon is not running at http://127.0.0.1:38171 (start it with `dlm serve`): Get "http://127.0.0.1:38171/v1/health": dial tcp ...: connect: connection refused
```

No daemon is listening there. Start one (`dlm serve`, or [`dlm service install`](../daemon/install-and-run.md#start-it-at-login-dlm-service)). If you expect one to be running:

- The **desktop app runs its own daemon** in its own folder on another port. A plain `dlm` looks in the default folder and finds nothing. Point at the app's daemon with `--home DIR` or `--server URL --token TOKEN`.
- You may have used `--home` or `--config-dir` for the daemon but not for the client. Pass the same one.
- The daemon may be on another machine: add `--server`.

### `another dlm daemon is already running for this configuration`

```text
error: daemon: instance: another dlm daemon is already running for this configuration (pid 68209, 127.0.0.1:38171)
```

Only one daemon runs per configuration directory. Use the running one, stop it (`dlm system stop`), or give the second one its own `--home`.

### `401 Unauthorized` / `missing or invalid bearer token or session`

```json
{"type":"urn:dlm:problem:unauthorized","title":"Unauthorized","status":401,"detail":"missing or invalid bearer token or session","code":"unauthorized"}
```

The request had no token, or the wrong one. Send `Authorization: Bearer TOKEN`. For the CLI, the token is read from the `token` file of the config directory; with `--server` for a remote daemon, pass `--token`. If you ran `dlm token rotate`, every client needs the new token. `GET /v1/health` and the three web sign-in operations are the only public API operations.

### `403` with `auth.read_only`, `auth.extension_scope`, `auth.admin_required`

The token's scope is too small. A `read` token can only read (and cannot export cookies, list tokens or use MCP); an `extension` token, from pairing, can only hand downloads over and follow them. Create an `admin` token for the job (`dlm token add NAME`), or use the primary token. A web **browser session** cannot create, rotate or revoke tokens, or remove the web password.

### TLS errors from the CLI

```text
tls: failed to verify certificate: x509: certificate signed by unknown authority
client: the daemon's certificate (sha256:...) is not the pinned one
```

The first means the daemon uses a self-signed certificate (the normal result of `dlm tls init`) and the client was not told to trust it: pass `--tls-fingerprint sha256:HEX` with the fingerprint `dlm tls init` printed. The second means a fingerprint was given and does not match: the certificate was replaced (for example with `--force`), or you are talking to a different daemon. See [Remote access](../daemon/remote-access.md).

### Refusing to start: `is not a loopback address` / `allow_remote requires server.tls_cert`

```text
server.address "0.0.0.0:17171" is not a loopback address; set server.allow_remote to bind it
server.allow_remote requires server.tls_cert and server.tls_key
server.tls_cert and server.tls_key must be set together
```

Remote mode needs `server.allow_remote: true`, a certificate and key, and the two TLS keys set together. See [Remote access](../daemon/remote-access.md). The daemon validates the whole configuration at start and prints every problem it finds; the same checks run when you save with `dlm config set`.

### The web app shows a page about setting a password

From another machine the UI is withheld until a web password is set: `dlm web password set --user admin`. See [Remote access](../daemon/remote-access.md#the-web-version). Wrong sign-ins are throttled (`429`, `auth.too_many_attempts`) after the fifth, with waits of up to 15 minutes.

## Adding downloads

### `duplicate of task ...`

```text
Conflict: domain: service: import: duplicate of task 01a2656d-... ("hello.txt", completed)
```

A task with the same link, expected checksum, or file name and size already exists. Use `--allow-duplicate` if you really want another.

### `task "cc180df3" not found`

```text
error: Not Found: service: get task: domain: task "cc180df3" not found
```

You used the 8-character ID from the task table. Commands need the **full** ID (`dlm task list -o json`).

### `engine: no engine supports "magnet:..."`

The engine for that link type is switched off or not built in. Magnet links and `.torrent` files need `torrent.enabled: true`, and `ed2k://` links need `ed2k.enabled: true`, in the [boot configuration](../../reference/configuration.md). Both are on by default.

### `settings ... cannot be set at ... level`

```text
schedule: cannot be set at global level
```

Some settings only exist at some levels: `schedule` and `onQueueComplete` on a queue, `checksum` on a task, `retentionDays` and `proxyRules` globally. See [Settings and limits](../daemon/settings-and-limits.md).

## A task is stuck or failed

Start with `dlm task get ID -o json` and read `status` and `error`.

| You see | Meaning and what to do |
|---|---|
| `queued` and not starting | The queue is **stopped** (`dlm queue list`), its concurrency is used up (`maxConcurrentDownloads`, default 4; `maxActiveDownloadsTotal`), it is **outside its schedule window**, or a **quota is exhausted** (`dlm limits` shows quotas; `dlm logs` shows `outside_window` / `queue_quota` / `global_quota`). Quotas reset when the daemon restarts. |
| `paused` | You paused it, or it was paused by something else. (`dlm queue stop` does not pause tasks: running ones go back to `queued`.) It never starts by itself; `dlm task resume ID`. |
| `error` with `retry` in the error object | An automatic retry is waiting (`error.retry.nextAt`). Controlled by `retry.taskAttempts` and `retry.taskBackoff`. |
| `awaiting_link` | The link expired and no strategy found a new one. See below. |
| `refreshing` for a long time | A refresh strategy is running (`page-reload` opens a browser). `dlm task refresh-history ID`. |
| `postprocessing` for a long time | A post action is running (`command` and `av-scan` have a timeout, default 5 minutes; extraction of a huge archive takes time). |

### `link_expired`

The server answered `401`, `403`, `404` or `410`, an HTML page instead of the file, or a changed file. Example from a real run, a plain link that returns 404:

```text
origin-redirect: engine: link_expired (status 404): httpx: unexpected status "404 Not Found" from http://127.0.0.1:38081/gone.bin
```

If the link only works from a page or with cookies, give the task that context (use the browser extension or `dlm capture`), or set a fresh link with `dlm task set-url`. The whole mechanism and the `awaiting_link` state are explained in [Link refresh](../daemon/link-refresh.md).

### `network` and `http_status`

Connection reset, timeout, DNS failure, or an unexpected HTTP status. These are retried inside the run and then by the task itself (up to `retry.taskAttempts` times). If the server throttles you, lower `maxConnections` for the task, add a `userAgent`, or set a [speed limit](../daemon/settings-and-limits.md). A download that stalls for 30 seconds is aborted and retried (`httpx: connection stalled`). Some sites refuse Go's TLS handshake: try `http.tls_impersonation` ([Protocols](../daemon/protocols.md#http-and-https)).

### `disk_full`

```text
httpx: not enough free space in "/data/downloads": need 8589934592 bytes, 1073741824 available
```

Free space, or change `downloadDir`. The check happens before the download starts when the size is known.

### `file_exists`

The target file exists and `fileExistsPolicy` is `ask`: set it to `rename`, `overwrite` or `skip`, or rename the task, then resume. See [Settings and limits](../daemon/settings-and-limits.md#general).

### `checksum_mismatch`

The downloaded file's hash differs from the one you gave. dlm deletes it and downloads again, up to `retry.maxAttempts` times in a row, then fails. Check the expected hash and algorithm (a typo is the usual cause), or the mirror serving a different file. See [Categories and post-processing](../daemon/categories-and-post-processing.md#checksum).

### `postprocess`

A step after the download failed, for example the checksum could not be computed because the file is missing. The downloaded file is in place; fix the cause and `dlm task resume ID` to run the steps again. A failing **post action** does not fail the task: look at the `postprocess` label of the completed task for the note.

### `infected`

Your `av-scan` post action reported the file (exit status `infectedExit`, default 1). The file was deleted unless `onInfected` is `keep`.

### `browser`

The headless browser could not open a page. Check `dlm browser status` and `dlm system info`:

```text
browser: no Chromium-based browser found: install Chrome, Chromium, Edge or Brave, or set the browser path
browser: no Chromium-based browser found: install Chrome, Chromium, Edge or Brave, set the browser path, or allow downloading chrome-headless-shell
```

Install one, set `browser.path`, or leave `browser.auto_download` on so `chrome-headless-shell` is fetched. In a container that runs as root, set `browser.no_sandbox: true`. See [Browser and cookies](../daemon/browser-and-cookies.md).

### ffmpeg or yt-dlp not found

```text
ffmpeg: ffmpeg was not found: install ffmpeg, set its path, or allow downloading it
ytdlp: yt-dlp was not found: install yt-dlp, set its path, or allow downloading it
```

HLS, DASH and yt-dlp downloads need these tools. Install them, set `ffmpeg.path` / `ytdlp.path`, or keep `auto_download` on. A configured path that does not work is an error, not silently skipped. On a machine without internet access, install them yourself. See [Protocols](../daemon/protocols.md#tools-ffmpeg-and-yt-dlp).

### Torrents with no progress

Check `dlm task torrent ID` for peers. A magnet link needs its metadata from peers first (`torrent.metadata_timeout`, default 2 minutes). Set a fixed `torrent.listen_port` and forward it on the router if you are behind NAT; `torrent.port_forwarding` (UPnP/NAT-PMP) is on by default. A private torrent ignores extra `torrent.trackers`.

### yt-dlp finds nothing on a page

Sites change often. Update yt-dlp (your own copy is preferred over the pinned download). Playlists are not supported; pass one video's URL. Pass `--ytdlp` explicitly: the daemon does not choose yt-dlp by itself.

## Settings did not take effect

- **Boot settings** (`dlm config set`, anything under [Configuration](../../reference/configuration.md)) are read only when the daemon starts. Run `dlm system restart`. `dlm config get` shows a `PENDING` column for values changed but not yet applied.
- **Download settings** (`dlm settings set`) are used whenever a task starts, so pause and resume a running task if you need it to pick up a change.
- **A queue or task overrides the global value.** Check `dlm task settings ID`; the `SOURCE` column names the layer.
- `autoCategorize` is off by default, and it only sorts tasks that start after it is on.

## Speed is lower than expected

Check, in order: `dlm limits` (a limit, a profile or a `limits override` may be active), the task's own `speedLimit`, `maxConnections`, whether the server supports ranges (`dlm resolve URL` shows `RANGES`; without them a download is one connection), and the proxy setting. For ed2k downloads the speed limit is not applied; for yt-dlp only the task's own limit is.

## The service

- **macOS:** the agent is `~/Library/LaunchAgents/io.github.sabadia.dlm.plist`; `dlm service status` says whether it is loaded. It is not restarted after a crash (no `KeepAlive`).
- **Linux:** `systemctl --user status dlm.service` and `journalctl --user -u dlm` show why it failed. It does not run without a login session unless you enable lingering (`loginctl enable-linger USER`).
- **Windows:** the login item is the registry value `dlm` under `HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Run`.
- After moving or upgrading the binary, run `dlm service install` again.

## Still stuck

Collect `dlm version`, `dlm system info`, the output of `dlm task get ID -o json` for the task and `dlm logs -n 200 --level warn`. Remove tokens and links you do not want to share. Then see [Reporting issues](../../project/security.md) for security matters, or open an issue on [GitHub](https://github.com/sabadia/dlm-server/issues).
