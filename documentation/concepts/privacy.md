# Privacy and data

What data DLM keeps, where it is kept, what leaves your machine and what is never written down. DLM has no
analytics, no telemetry, no accounts and no server of its own.

!!! note "How this was checked"
    The daemon (v0.9.2), the desktop app (0.6.1) and the extension (0.4.0) were searched for every place that
    opens a network connection. The list under [What leaves your machine](#what-leaves-your-machine) is complete
    for the code in those releases. There is no code that reports usage, crashes or errors to anyone.

## What data exists, and where

| Data | Kept by | Where |
|---|---|---|
| Downloads: link, page the link came from, file name, folder, size, progress, status, history of link refreshes, settings | Daemon | SQLite database in the daemon's data directory |
| Request headers and body captured from a browser (for links that need them, which can include an `Authorization` header or form fields) | Daemon | The same database, **not encrypted**. Hidden from read-only and extension tokens. |
| Cookies | Daemon | The database; cookie **values** are encrypted (AES-GCM) |
| Stored site logins (HTTP Basic and Digest), webhook secrets | Daemon | The database, encrypted the same way |
| The encryption key | Daemon | The operating system's keyring, or a `cookies.key` file (mode `0600`) when there is none, or always the file in portable mode (`--home`) |
| API tokens, web sessions | Daemon | Hashes only, in the database; the primary token is a `token` file |
| Web password | Daemon | An argon2id hash in `config.yaml` |
| Logs | Daemon | A rotating log file in the log directory (20 MB per file, 5 backups, 30 days by default), plus the last 5000 records in memory |
| Downloaded files | Daemon | The folders you chose |
| Connection profiles of remote servers (name, address, certificate fingerprint) | Desktop app | A profile file. The token is **not** in it: it goes to the system's secure storage. |
| App preferences, window position | Desktop app | The app's own folder |
| App log and crash files | Desktop app | Next to the app's log. They stay on this machine. |
| Rules, settings, the token for your server | Extension | The browser's extension storage; the token is not encrypted there |

The daemon creates its config, data, cache and log directories readable by their owner only (mode `0700`).
Exact folder names per operating system are on [Files and paths](../reference/files.md); how to copy or
delete the data is on [Data and backup](../guides/daemon/data-and-backup.md).

Cookies that were sent with one particular task are removed by the daemon when that task completes or is deleted. A task that fails keeps them (so a restart
still works), for at most 7 days. Cookies in the shared store stay until they expire or you delete them
(**Manage**, **Cookies**, or `dlm cookies clear`).

## What leaves your machine

### Always, because you asked for the download

- **The sites you download from.** DLM connects to the host of every link, mirror, tracker, stream segment or
  redirect target involved, and sends what a browser would send: the link, headers such as `User-Agent`, the
  `Referer` page, and the cookies and logins you stored for that site. That is the job.
- **BitTorrent and ed2k peers.** Torrents are on by default with DHT, peer exchange and router port forwarding
  (UPnP and NAT-PMP). Peers and trackers can see your IP address, as with any torrent client. Turn these off
  with `torrent.dht`, `torrent.pex`, `torrent.port_forwarding` or `torrent.enabled`; ed2k has `ed2k.enabled`.
  See [Protocols](../guides/daemon/protocols.md).

### Only when you use the feature

- **Webhooks.** If you add one, the daemon sends event data (JSON, signed with HMAC-SHA256 when it has a secret)
  to the address you gave. See [Webhooks](../guides/daemon/webhooks.md).
- **Plugins.** A plugin you install can contact the hosts its manifest lists. See [Plugins](../guides/daemon/plugins.md).
- **Remote daemons.** The desktop app, CLI and extension talk to the daemon you point them at. Over `https://`
  that is encrypted; over plain `http://` it is not.

### Helper downloads, on by default, only when needed

The daemon can fetch helper programs when a download needs one and none is installed. Each is controlled by an
`auto_download` setting that is `true` by default and can be turned off:

| Helper | Setting | Fetched from | Checked how |
|---|---|---|---|
| ffmpeg (HLS and DASH streams, and merging for yt-dlp) | `ffmpeg.auto_download` | `github.com/eugeneware/ffmpeg-static` release b6.1.1 | Pinned SHA-256 per file |
| yt-dlp (video pages) | `ytdlp.auto_download` | `github.com/yt-dlp/yt-dlp` release 2026.08.19 | Pinned SHA-256 per file |
| chrome-headless-shell (the internal browser) | `browser.auto_download` | Chrome for Testing: the version is looked up at `googlechromelabs.github.io`, the download comes from `storage.googleapis.com` | Not checked beyond HTTPS and a size cap; the version is not pinned |

An installed copy on your `PATH`, or a path you set (`ffmpeg.path`, `ytdlp.path`, `browser.path`), is used first.
For the internal browser, an installed Chrome, Chromium, Edge or Brave is used before a download is considered.
Nothing about you is sent beyond what any HTTPS request reveals (your IP address). The list of what is installed
is on [Manage tools](../guides/app/manage-tools.md).

### Update checks: only when you press the button

There is **no automatic update check** in the daemon, the app or the extension. Two buttons in the desktop app
contact GitHub, and nothing else does:

| Button | Where | What it contacts |
|---|---|---|
| **Check for updates** | **Manage**, **About**, **Updates** | `api.github.com/repos/sabadia/dlm-app/releases` (reads release metadata; installs nothing). The **Channel** next to it, **Stable** or **Beta**, decides whether prereleases count. |
| **Check for a new server version** | **Manage**, **Daemon**, **Server version** (managed daemon only) | `api.github.com/repos/sabadia/dlm-server/releases/latest`. If you then choose to update, it downloads the archive from `github.com`, checks it against the release's published SHA-256 sums and restarts the server. |

These are plain requests with the user agent `dlm-app`. GitHub sees your IP address, as for any visit to it. The
installer scripts (`install.sh`, `install.ps1`) also talk to GitHub, but only when you run them.

### Links you click

The app opens a few web addresses in your browser when you choose to: release pages, the extension download
page and the source page of a download that is waiting for a new link. DLM does not load them itself.

## What DLM does not do

- It does not send analytics, usage statistics, crash reports or diagnostics anywhere. The app's crash files stay
  on your computer.
- It does not load fonts, scripts or images from the internet. The web version loads nothing from outside the
  daemon that served it (the page's security policy would refuse it anyway).
- It has no account, no sign-in to any DLM service and no licence check.
- The extension sends your browsing information nowhere but to the DLM server you chose (apart from the size checks your browser makes of the files a page links to). The
  [extension's privacy page](../guides/extension/privacy.md) lists its permissions and why each is needed, and Firefox's
  manifest declares `data_collection_permissions: none`.
- It does not read the clipboard unless you turn on the clipboard watcher (**off** by default). Even then it
  reads only while the window is focused, and only offers links.

## What is never logged

- **Daemon.** The code convention is that tokens, cookie values, passwords and `Authorization` headers are never
  logged. The access log records the method, the path **without the query string**, the status, the size, the
  time and the remote address, and no headers. The plugin log strips the query, the fragment and any
  `user:password@` from links before writing them.
- **Desktop app.** Everything it logs, copies as diagnostics or writes in a crash file passes a redactor that
  removes bearer tokens, `Authorization` and `Cookie` headers, credentials in links (`user:pass@host`),
  secret-looking keys such as `token`, `password` and `api_key`, the live token, and your home folder name. The
  app logs almost nothing and never a link or the clipboard. **Copy diagnostics** (**Manage**, **About**) puts
  versions, connections without tokens and the recent log on the clipboard for a bug report; nothing is sent.
- **Extension.** The token is never in a log, notification, diagnostics text or message to a page.

!!! warning "Logs can still contain private details"
    Error messages from the network layer can include a link, and the daemon log holds file paths, host names and
    the addresses of clients. Read a log before you paste it into a public issue.

## Next steps

- [Security model](security.md)
- [Hardening checklist](../guides/hardening.md)
- [Files and paths](../reference/files.md)
