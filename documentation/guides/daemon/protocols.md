# Protocols and engines

dlm downloads with a set of engines, one per kind of source. You do not choose an engine: the daemon picks the first one that accepts the link. This page lists what each engine handles and what it can and cannot do.

## How an engine is chosen

Engines are tried in this order, and the first whose rule matches wins:

| Order | Engine | Takes a link when |
|---|---|---|
| 1 | `browser` | The link uses the internal `dlm-browser://` scheme (a file the headless browser downloaded; see [Browser and cookies](browser-and-cookies.md)). |
| 2 | `hls` | `http(s)` link whose path ends in `.m3u8`, or a capture that says it is an HLS stream. |
| 3 | `dash` | `http(s)` link whose path ends in `.mpd`, or a capture that says it is a DASH stream. |
| 4 | `ftp` | Scheme `ftp`, `ftps` or `ftpes`. |
| 5 | `bt` | `magnet:` link, a `data:application/x-bittorrent;base64,...` URL, or an `http(s)` link whose path ends in `.torrent`. |
| 6 | `ed2k` | Link starting with `ed2k://`. |
| 7 | `ytdlp` | Only when the task was created with the yt-dlp resolver (`dlm task add --ytdlp`). |
| 8 | `http` | Any other `http(s)` link: the catch-all. |

`dlm system info` lists the engines of a running daemon in this order. The engine used by a task is in its `engine` field.

`dlm resolve URL` probes a link without downloading it and shows which engine would take it, the file name, the size, whether ranges are supported and when the probe expires.

## HTTP and HTTPS

The engine behind most downloads.

- **Multiple connections.** It starts with one connection and doubles the number every 500 ms while data arrives, up to `maxConnections` (default 16). A new connection takes an unowned part of the file, or splits the largest remaining part in half when at least 1 MiB is left. A connection that finishes steals work from the others. You can see the parts with `dlm task segments ID`.
- **Resume.** The file is written as `name.part` and renamed when complete. Segment state is saved about once a second, so a crash or restart continues where it stopped. Resume needs a server that supports byte ranges and reports the size; otherwise the download is sequential from the start on every attempt.
- **Strict validation.** A `206` must start at the requested offset and stay within the requested range and the known total (a shorter range is accepted and the rest asked for again). `If-Range` with the strong ETag (or `Last-Modified`) guards against the file changing; if the server answers `200` instead, `refresh.onMismatch` decides ([Link refresh](link-refresh.md)).
- **No overwrite.** The engine itself never overwrites; the [file-exists policy](settings-and-limits.md#general) is applied before it starts.
- **Disk space.** If the size is known, free space is checked first and a shortage fails the task with `disk_full`. A fresh file is preallocated.
- **Stalls.** If no data arrives for 30 seconds the request is aborted and retried as a transient error.
- **Mirrors.** `--mirror URL` adds other links to the same file. Each mirror is probed first and kept only if it serves the same size with range support. A failing mirror is dropped without failing the task.
- **Credentials.** Stored logins for Basic and Digest sites: `dlm credential add`. See the [CLI reference](../../reference/cli.md#dlm-credential).
- **Cookies, proxies, headers, TLS.** The effective settings `proxy`, `proxyRules`, `userAgent`, `headers` and `tlsVerify` apply ([Settings and limits](settings-and-limits.md)). Cookies come from the [cookie store](browser-and-cookies.md).
- **TLS fingerprint impersonation** (`http.tls_impersonation`, boot config, off by default) retries a refused request through a Chrome-like TLS handshake. It does not solve JavaScript challenges.

## FTP, FTPS and FTPES

`ftp://` is plain FTP, `ftps://` implicit TLS (port 990), `ftpes://` explicit TLS (`AUTH TLS` on port 21). Put credentials in the URL (`ftp://user:pass@host/path`); without them the login is anonymous. The path is relative to the login directory; start it with `//` for an absolute path.

- Single files only, over one control and one passive data connection. The transfer is not split across connections.
- Resume uses `REST`. Before continuing, size and modification time (`MDTM`) are compared; a changed file follows `refresh.onMismatch`. A server that refuses `REST` makes the download start over, and a server without `SIZE` downloads without resume.
- Certificates are verified unless `tlsVerify` is off.
- Proxies: a `socks5` or `socks5h` custom proxy is honoured. An HTTP proxy cannot carry FTP and **fails the download** rather than bypassing it. The `system` proxy mode connects directly.

## HLS streams

Playlists ending in `.m3u8`.

- A master playlist is reduced to one stream by the task's media hint: `best` (default), `worst`, a height such as `720p`, or a pattern matched against the stream URL and name. When the chosen stream has a separate audio rendition, that is fetched too. With the CLI: `dlm task add URL --format 720`.
- Segments are fetched by a pool of workers (`maxConnections`), decrypted when the playlist uses AES-128, and stored in `<path>.hls`. fMP4 streams and byte-range segments work.
- When all segments are present, **ffmpeg** remuxes them without re-encoding into the destination, whose extension (`.mp4` by default) sets the container. A single MPEG-TS stream saved as `.ts` is concatenated and needs no ffmpeg.
- **Not supported:** SAMPLE-AES and other DRM; they are refused.
- Live streams (no `ENDLIST`) are recorded until the end tag appears or nothing new has arrived for three target durations (at least 30 seconds). There is no way yet to end a recording of a stream that never stops except letting it stall.
- Progress size is an estimate while downloading, and unknown for a live stream.
- `maxConnectionsPerHost` caps requests in flight to one host across all HLS and DASH downloads.

## DASH streams

Static MPEG-DASH manifests (`.mpd`). dlm reads the manifest, picks a video and an audio representation by the media hint, fetches the segments with the same segmented downloader as HLS and muxes them with ffmpeg. **Live (dynamic) manifests and DRM-protected streams are refused.**

See [Video and streams](../app/video-and-streams.md) for how the app presents them.

## BitTorrent

Magnet links, `.torrent` links and `.torrent` files. `dlm task add ./file.torrent` uploads a local file to the daemon (files above 512 KiB are sent as they are).

- One BitTorrent client is shared by all torrent tasks and starts when the first torrent needs it. It is configured in the boot configuration (`torrent.*`: `enabled`, `listen_port`, `listen_host`, `dht`, `pex`, `port_forwarding`, `upload_limit`, `metadata_timeout`); see [Configuration](../../reference/configuration.md). When `torrent.enabled` is false, magnet links and uploaded torrent files are refused, and an `http(s)` link to a `.torrent` file is downloaded as a plain file.
- A magnet link first fetches its metadata from peers; `torrent.metadata_timeout` bounds that (default 2 minutes).
- Files are written into their final place right away; unfinished files carry a `.part` suffix. After a restart, finished files are trusted and only partial ones are verified.
- **Choose files** of a multi-file torrent with `dlm task files ID --select 0,3` while the task is paused or not started.
- `dlm task torrent ID` shows the swarm of a running torrent.
- Proxy settings apply only to fetching a `.torrent` from a URL, not to peer traffic.
- The task's speed limit slows down writes; upload of all torrents together is capped by `torrent.upload_limit`.

### Seeding rules

When the selected files are complete, the task **stays `running` while it seeds**. Seeding is governed by the per-task [torrent settings](settings-and-limits.md#torrents):

- `torrent.seedKeep` true: seed until the task is paused or deleted.
- Otherwise seed until `torrent.seedRatio` (default 1: uploaded bytes equal to the torrent's size) **or** `torrent.seedTime` (default 2 hours after completion) is reached, whichever comes first.
- A torrent with no ratio limit, no time limit and `seedKeep` off is not seeded at all.

Uploaded bytes and seeding time survive restarts. Pausing a seeding task stops seeding. `dlm task stop-seeding ID` ends seeding and marks the task completed.

## ed2k

`ed2k://|file|name|size|hash|/` links. The link carries name, size and hash, so resolving needs no network. A link may end in `|/|sources,ip:port,ip:port|/` to name known peers.

- One client is shared by all ed2k tasks. Boot configuration `ed2k.*`: `enabled`, `listen_port`, `servers` (host:port list), `server_met`, `kad`, `upnp`, `upload_limit_kb`.
- Without `servers`, `server_met` or `kad`, a download only finds the sources the link names.
- The data goes to `<path>.part` and is renamed when complete and verified. Resume data is kept across restarts.
- **The task's speed limit does not apply to ed2k downloads** (the library has no limit). `ed2k.upload_limit_kb` caps upload. A finished file is not shared further.

## yt-dlp (video and audio pages)

For pages rather than files. The engine runs the `yt-dlp` program as a separate process, and only for tasks created with the yt-dlp resolver:

```sh
dlm task add --ytdlp 'https://video.example/watch?v=abc' --format 'bv*[height<=720]+ba/b'
```

`--format` is a yt-dlp format selector and defaults to the best video and audio. The engine merges with ffmpeg, resumes from a work directory next to the final path, and hands over cookies from the cookie store in a temporary 0600 file that is removed after the run.

- **Playlists are not supported.** Pass the URL of one video.
- The task's `speedLimit` is passed to yt-dlp as `--limit-rate`; queue and global limits do not apply.
- Where yt-dlp comes from: `ytdlp.path`, else `yt-dlp` on `PATH`, else a build already in the cache directory, else a pinned build downloaded into the cache directory when `ytdlp.auto_download` is true (the default). Sites change often, so keeping your own yt-dlp up to date is better than the pinned one. See [Tools](#tools-ffmpeg-and-yt-dlp).

## The browser engine

Files that the internal headless browser downloaded while visiting a page are staged by the daemon and turned into tasks with an internal `dlm-browser://` link. You rarely see this engine directly; use `dlm browser resolve` and `dlm browser download`. See [Browser and cookies](browser-and-cookies.md).

## Tools: ffmpeg and yt-dlp

The stream engines and yt-dlp need helper programs. Each has a path setting and an auto-download switch in the boot configuration:

| Tool | Setting | Resolution order |
|---|---|---|
| ffmpeg | `ffmpeg.path`, `ffmpeg.auto_download` (default true) | The configured path (one that does not work is an error, not skipped); else `ffmpeg` on `PATH`; else a build already in the cache directory; else, with auto-download, a pinned static build downloaded there. |
| yt-dlp | `ytdlp.path`, `ytdlp.auto_download` (default true) | The configured path; else `yt-dlp` on `PATH`; else a build already in the cache directory; else a pinned build downloaded there. |
| Browser | `browser.path`, `browser.auto_download` (default true) | See [Browser and cookies](browser-and-cookies.md). |

`dlm system info` shows which ffmpeg, yt-dlp and browser the daemon found, with versions and paths. Set `auto_download: false` for a machine that must not fetch binaries.

## Next steps

- [Tasks and queues](tasks-and-queues.md)
- [Settings and limits](settings-and-limits.md)
- [Configuration](../../reference/configuration.md): the engine boot settings
