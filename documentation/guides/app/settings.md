# Settings

The Settings window controls how the daemon downloads: connections, speed, retries, network, link renewal, what happens after a download, torrents and browser use. This page lists every setting, its default and what it does.

## Open it

Choose the gear button at the foot of the sidebar, then **Settings**. Pages are listed on the left: **General**, **Speed**, **Network**, **Retry**, **Refresh**, **Post-processing**, **Torrent** and **Browser**. How the app itself looks and behaves (theme, tray, notifications) is under **Manage > Preferences**; see [Appearance and accessibility](appearance-and-accessibility.md).

The window is built from the daemon's own description of its settings, so it always matches the daemon you are connected to. Labels are made from the setting names: `maxConnections` becomes **Max connections**, and a nested one such as `retry.maxAttempts` becomes **Retry: max attempts**. A search box filters the fields by name, key or description.

## How settings layer

A setting can be set at four levels. The most specific one that has a value wins:

**Default** < **Global** < **Queue** < **This download**

This window edits the **Global** level. A queue's own values are in its **Queue settings…** dialog (see [Queues and schedules](queues-and-schedules.md)), and one download's are in the **Settings** tab of its details pane. Each field shows a badge for where its current value comes from. The button beside a field resets it to what it inherits.

Not every setting exists at every level. Where a setting has a level it does not apply to, it is not shown at that level.

## Saving

Changes are not applied as you type. A bar at the bottom shows **Unsaved changes** with **Save** and **Revert**. Leaving the page with unsaved changes asks first. A field marked **Needs restart** takes effect only after you restart the daemon; after saving, a banner offers **Restart DLM**.

If someone else changed the settings while you were editing, the app loads their version, keeps your edits on top and tells you the settings changed elsewhere. If the daemon rejects a value, the message appears beside that field.

Time values use the forms `30s`, `1m30s` or `2h`. Sizes use `500K`, `2 MB` and similar (a bare letter counts 1024; `KB` and `MB` count 1000; `KiB` and `MiB` count 1024).

## General

| Setting | Default | What it does |
|---|---|---|
| **Download dir** (`downloadDir`) | your Downloads folder | Where new downloads are saved unless a queue, category or the download itself says otherwise. A button opens a folder chooser (on the daemon's own computer). |
| **Filename template** (`filenameTemplate`) | none | A pattern for the saved file name. Leave empty to keep the name the server gives. |
| **Auto categorize** (`autoCategorize`) | off | Use [categories](categories.md) to pick the folder for a download that has none of its own. |
| **Retention days** (`retentionDays`) | 0 | Remove completed downloads from the list after this many days (0 to 36500). 0 keeps them. Files are never deleted by this. |
| **File exists policy** (`fileExistsPolicy`) | `rename` | What to do when the file already exists: `rename`, `overwrite`, `skip`, `resume` or `ask`. |

A **Checksum** setting also exists, but only for a single download, and the **Settings** tab does not show it (it has no editor there). Set it from the Add dialog under **More options**, or with `dlm task add --checksum` or the API.

## Speed

| Setting | Default | What it does |
|---|---|---|
| **Max connections** (`maxConnections`) | 16 | Connections used for one download (1 to 128). |
| **Max connections per host** (`maxConnectionsPerHost`) | 8 | Requests in flight to one host across all stream (HLS and DASH) downloads (0 to 128). 0 means no cap. |
| **Max concurrent downloads** (`maxConcurrentDownloads`) | 4 | How many downloads a queue runs at once (1 to 100). Global and queue levels. |
| **Max active downloads total** (`maxActiveDownloadsTotal`) | 0 | A cap across all queues (0 to 10 000). 0 means no cap. Global only. |
| **Speed limit** (`speedLimit`) | 0 | Bytes per second for all downloads. 0 means unlimited. |
| **Speed profiles** (`speedProfiles`) | none | Different limits at different hours of the week. Edited here under **Speed** (global) and in the queue dialog (per queue); see [Queues and schedules](queues-and-schedules.md). |
| **Quota** (`quota`) | none | A cap on bytes per period. Edited here under **Speed** (global) and in the queue dialog (per queue); a global quota also shows in the status bar. |

Speed limits nest: a download's limit, its queue's limit and the global limit each apply.

## Network

| Setting | Default | What it does |
|---|---|---|
| **Proxy** (`proxy`) | **The system's proxy** | **No proxy**, **The system's proxy**, or **A proxy I choose** with a **Proxy address**. Schemes: `http`, `https`, `socks5`, `socks5h`. |
| **Proxy rules** (`proxyRules`) | none | Global only. Send some hosts through a different proxy. Hosts are patterns such as `example.com, *.cdn.net`; the first rule that matches wins. A rule applies only if neither the queue nor the download sets a proxy itself. |
| **User agent** (`userAgent`) | a recent Chrome on Windows string | The browser name sent to servers. |
| **Headers** (`headers`) | none | Extra request headers for every request. Treated as secret. |
| **Tls verify** (`tlsVerify`) | on | Check the server's certificate. Turning it off makes downloads open to interception. |

## Retry

There are two layers. The first retries single requests inside a download. The second starts the whole download again if it failed on the network.

| Setting | Default | What it does |
|---|---|---|
| **Retry: max attempts** (`retry.maxAttempts`) | 5 | Attempts per request (0 to 100). |
| **Retry: initial backoff** (`retry.initialBackoff`) | 1s | First wait before a retry. |
| **Retry: max backoff** (`retry.maxBackoff`) | 1m | The longest wait. |
| **Retry: task attempts** (`retry.taskAttempts`) | 3 | How many times a download that failed on the network starts again by itself. 0 turns it off. |
| **Retry: task backoff** (`retry.taskBackoff`) | 1m | Wait before the first restart; it doubles up to 15 minutes. |
| **Retry: respect retry after** (`retry.respectRetryAfter`) | on | Wait as long as the server's `Retry-After` header asks. |

## Refresh

How expired links are renewed. See [Expired links](expired-links.md).

| Setting | Default | What it does |
|---|---|---|
| **Refresh: auto** (`refresh.auto`) | on | Renew an expired link by itself. |
| **Refresh: strategies** (`refresh.strategies`) | `origin-redirect`, `page-reload`, `extension-capture` | The order to try. Also available: `plugin`, `manual`. |
| **Refresh: max attempts** (`refresh.maxAttempts`) | 3 | Attempts without progress (0 to 20). |
| **Refresh: await timeout** (`refresh.awaitTimeout`) | 10m | How long to wait for the browser extension. |
| **Refresh: on mismatch** (`refresh.onMismatch`) | `fail` | When the new link is a different file: `restart`, `fail` or `ask`. |

## Post-processing

An ordered list of actions that run after a download finishes. Choose **Add an action**, pick a type and fill in its fields. They run in the order shown.

| Action | Fields |
|---|---|
| **Unpack archives** (`extract`) | **Folder** (empty: a folder named after the archive, next to it; `.`: the archive's own folder), **Delete the file afterwards**, **Password**. |
| **Add a downloaded .torrent file** (`add-torrent`) | **Folder** and **Delete the file afterwards**. If the finished file is a `.torrent`, it is added as a new download. |
| **Run a program** (`command`) | **Program** (full path), **Arguments** (one per line; `{path}`, `{dir}`, `{name}`, `{taskId}`, `{url}` and `{size}` are replaced by the file's details), **Time limit** (default 5m). Run directly, not through a shell. |
| **Scan for viruses** (`av-scan`) | **Program**, **Arguments**, **Time limit**, **Infected exit code** (default 1) and **When infected**: **Delete the file** (default) or **Keep the file**. |

A failing action does not fail the download; it is recorded as a warning. The only exception is the virus scan: an infected file fails the download with the reason **Flagged by the virus scan**. Programs run with your permissions, so use only ones you trust. See [Categories and post-processing](../daemon/categories-and-post-processing.md).

## Torrent

| Setting | Default | What it does |
|---|---|---|
| **Torrent: seed keep** (`torrent.seedKeep`) | off | Keep seeding without limit. |
| **Torrent: seed ratio** (`torrent.seedRatio`) | 1.0 | Stop at this ratio. 0 means no limit. |
| **Torrent: seed time** (`torrent.seedTime`) | 2h | Stop after this long. 0 means no limit. |
| **Torrent: trackers** (`torrent.trackers`) | none | Extra announce addresses, not used for private torrents. |

See [Torrents](torrents.md).

## Browser

| Setting | Default | What it does |
|---|---|---|
| **Browser usage** (`browserUsage`) | `auto` | When the daemon may use its headless browser: `never`, `auto` or `always`. Only `never` has a known effect today: it stops link renewal from using the browser. |

See [Video and streams](video-and-streams.md).

## Queue-only settings

`schedule` and `onQueueComplete` exist only on queues and are edited in the queue dialog, not here.

## Next steps

- [Queues and schedules](queues-and-schedules.md)
- [Settings and limits in the daemon](../daemon/settings-and-limits.md)
- [Configuration reference](../../reference/configuration.md)
