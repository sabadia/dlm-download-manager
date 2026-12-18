# Settings and limits

Download behaviour in dlm is controlled by one set of settings that can be given at four levels: built-in defaults, the global layer, a queue and a single task. This page lists every setting, its default and where it may be set, and explains speed limits, quotas, proxies and retries.

These are the runtime settings kept in the daemon's database. The daemon's boot configuration (listen address, directories, TLS, engines) is a different thing; see [Configuration](../../reference/configuration.md).

## The four layers

For every setting the daemon uses the value from the nearest layer that sets it:

```
Task  >  Queue  >  Global  >  Defaults
```

- **Defaults** are built in and always complete.
- **Global** is what you change with `dlm settings set` (or the Settings screen of the app).
- **Queue** overrides apply to the tasks of that queue.
- **Task** overrides apply to one task.

Some settings only make sense at some levels, and the daemon refuses the rest with an error such as `schedule: cannot be set at global level`. The `Levels` column below says where each may be set.

A few settings **nest** rather than override: speed limits are applied one after another (task, then queue, then global), so a task is never faster than its queue or the whole daemon. The exceptions are called out below.

### See where a value comes from

```console
$ dlm task settings TASK_ID | head -8
PATH                     VALUE                  SOURCE
autoCategorize           false                  default
browserUsage             auto                   default
downloadDir              /home/alex/Downloads   default
fileExistsPolicy         rename                 default
maxActiveDownloadsTotal  0                      default
maxConcurrentDownloads   4                      default
maxConnections           8                      global
```

`dlm queue settings ID` does the same for a queue, and `dlm settings defaults` prints the built-in layer. `dlm settings schema` describes every field with its type, group, bounds and allowed levels, which is the machine-readable version of the tables here.

### Changing settings

```sh
dlm settings set maxConnections=8 retry.maxAttempts=10   # global
dlm settings unset maxConnections                        # inherit the default again
dlm queue set QUEUE_ID --set speedLimit=1000000 --unset retry.maxAttempts
dlm task set TASK_ID --set speedLimit=500000
dlm settings replace settings.yaml                       # replace the whole global layer from a file
```

Values are parsed as JSON when they are valid JSON (numbers, booleans, arrays, objects, quoted strings), otherwise they are taken as strings. Quote anything with brackets for your shell: `--set 'refresh.strategies=["origin-redirect","plugin"]'`.

Over the API, a patch is an RFC 7396 JSON Merge Patch: an absent field keeps its value, `null` unsets it, groups (`retry`, `refresh`, `torrent`) merge field by field, and everything else (headers, arrays, `proxy`, `schedule`, `checksum`) is replaced as a whole.

Numbers that are sizes accept units on the CLI where a flag says so (`--speed-limit 1MB`): `K`/`M`/`G` and `KiB`/`MiB`/`GiB` are powers of 1024, `KB`/`MB`/`GB` are powers of 1000. In `--set` the value is raw bytes per second.

## General

| Setting | Default | Levels | Notes |
|---|---|---|---|
| `downloadDir` | the user's Downloads folder | all | Absolute path. |
| `filenameTemplate` | unset | all | Accepted and validated (non-empty, no path separators), but no engine uses it in v0.9.1: it has no effect. |
| `fileExistsPolicy` | `rename` | all | `rename`, `overwrite`, `skip`, `resume`, `ask`. See below. |
| `autoCategorize` | `false` | all | Sort downloads into [category](categories-and-post-processing.md) folders. |
| `retentionDays` | `0` | global | Remove completed tasks from the list after this many days (0 keeps them, at most 36500). Files are never touched. |
| `checksum` | unset | task | `{"algorithm":"sha256","expected":"HEX"}`. Algorithms: `md5`, `sha1`, `sha256`, `blake3`. |
| `postActions` | unset | all | See [Categories and post-processing](categories-and-post-processing.md). |

**File-exists policy.** It applies when a download starts from nothing and the target file exists:

- `rename`: the task takes the next free name, `name (1).ext`, `name (2).ext`, and so on.
- `overwrite`: delete the existing regular file and download. A directory is never overwritten.
- `skip`: do not download; the existing file counts as the result and the task completes.
- `resume`: if the existing file already has the size of the download it counts as the result; otherwise behave like `rename`.
- `ask`: fail the task with `file_exists` so you can change the policy or name and resume.

## Speed and concurrency

| Setting | Default | Levels | Notes |
|---|---|---|---|
| `maxConnections` | `16` | all | Connections per task, 1 to 128. Used by HTTP and by the segment pool of HLS and DASH. |
| `maxConnectionsPerHost` | `8` | all | Requests in flight to one host across **all** HLS and DASH downloads together; 0 means no cap. HTTP downloads do not count against it. A host that keeps refusing or resetting connections is also given a short rest (2 seconds, doubling up to 2 minutes). |
| `maxConcurrentDownloads` | `4` | global, queue | Tasks a queue runs at once, 1 to 100. At global level it is the default for queues. |
| `maxActiveDownloadsTotal` | `0` | global | Running tasks across all queues; 0 means no cap (up to 10000). |
| `speedLimit` | `0` | all | Bytes per second; 0 is unlimited. |
| `speedProfiles` | unset | global, queue | Time-of-day limits. |
| `quota` | unset | global, queue | Bytes per period. |

### Speed limits nest

A transfer passes through a limiter chain: task, then queue, then global. The slowest wins. A queue's `speedLimit` is not inherited from the global layer (the global limit is applied separately on top), and the same is true of a queue's profiles and quota.

`dlm limits` shows what is in force:

```console
$ dlm limits
SCOPE        SPEED LIMIT  CONFIGURED   PROFILE  QUOTA
global       unlimited    unlimited
queue Main   unlimited    unlimited
queue night  488.3 KiB/s  488.3 KiB/s
```

(`--speed-limit 500KB` is 500000 bytes per second, which the table prints as 488.3 KiB/s.)

!!! note "Two engines do not follow the limiter chain"
    The yt-dlp engine gets only the **task's** `speedLimit`, passed to yt-dlp as `--limit-rate`; queue and global limits do not apply. The ed2k engine has no download limit at all (the library has none). See [Protocols](protocols.md).

### Speed profiles

A profile is a limit that applies while one of its time windows is active. The first active profile in list order replaces that level's `speedLimit`.

```sh
dlm settings set 'speedProfiles=[{"timezone":"UTC","windows":[{"days":["mon","tue","wed","thu","fri"],"start":"09:00","end":"17:00"}],"speedLimit":1048576}]'
```

Windows use the same format as queue schedules (`days` are `sun` to `sat`, `HH:MM`, an end earlier than the start spans midnight).

### Temporary override ("turbo")

```sh
dlm limits override            # unlimited for 60 minutes
dlm limits override 1MB -m 30  # 1 MB/s for 30 minutes
dlm limits override --clear    # end it now
```

It replaces the global limit for 1 to 1440 minutes; the configured limit and profiles apply again afterwards. The override is in memory and does not survive a daemon restart.

### Quotas

`quota` is `{"bytes": N, "period": "24h"}`. Period: 1 minute to 366 days. When a quota is used up, no task of that scope is admitted and its running tasks return to `queued`, until the window ends. Restarting the daemon resets all quotas. See [Tasks and queues](tasks-and-queues.md#schedules-quotas-and-the-action-at-the-end).

## Retries

| Setting | Default | Levels | Notes |
|---|---|---|---|
| `retry.maxAttempts` | `5` | all | Retries after the first failure, per connection (0 to 100). Also the number of checksum re-downloads in a row. |
| `retry.initialBackoff` | `1s` | all | First retry delay. |
| `retry.maxBackoff` | `1m` | all | Upper bound; must be at least the initial backoff. |
| `retry.respectRetryAfter` | `true` | all | Honour the server's `Retry-After`. |
| `retry.taskAttempts` | `3` | all | How many times a task that failed on the network starts again by itself; 0 turns it off. |
| `retry.taskBackoff` | `1m` | all | Wait before the first of those; doubles up to 15 minutes. |

Durations are Go duration strings such as `30s`, `5m`, `2h`. Wait durations may not exceed 30 days.

## Network

| Setting | Default | Levels | Notes |
|---|---|---|---|
| `proxy` | `{"mode":"system"}` | all | `none`, `system` or `custom` with a `url`. |
| `proxyRules` | unset | global | Host patterns routed through a specific proxy. |
| `userAgent` | a Chrome-on-Windows string | all | No line breaks. |
| `headers` | unset | all | Extra request headers; the map is replaced as a whole by the nearest layer that sets it. May carry credentials and is hidden in UIs and logs. |
| `tlsVerify` | `true` | all | Verify TLS certificates. |

A custom proxy URL must use `http`, `https`, `socks5` or `socks5h` and may embed credentials. Proxy rules are `{"hosts":["*.example.com","10.*"],"proxy":{...}}`; host patterns are case-insensitive globs where `*` matches any characters including dots. The first matching rule wins, otherwise `proxy` applies. A queue or task that sets `proxy` itself ignores the global rules entirely.

For TLS fingerprint impersonation (`http.tls_impersonation`), a boot setting, see [Configuration](../../reference/configuration.md).

## Link refresh

`refresh.auto`, `refresh.strategies`, `refresh.maxAttempts`, `refresh.awaitTimeout` and `refresh.onMismatch` are described, with defaults, in [Link refresh](link-refresh.md).

## Torrents

| Setting | Default | Levels | Notes |
|---|---|---|---|
| `torrent.seedKeep` | `false` | all | Keep seeding until the task is paused or deleted, whatever the limits say. |
| `torrent.seedRatio` | `1` | all | Stop at this upload/download ratio; 0 means no ratio limit (0 to 1000). |
| `torrent.seedTime` | `2h` | all | Stop this long after the download finished; 0 means no time limit. |
| `torrent.trackers` | unset | all | Extra announce URLs (`http`, `https`, `udp`, `wss`), added to every non-private torrent of the task. |

Seeding ends at whichever limit is reached first. A torrent with no limits and `seedKeep` off is not seeded at all. See [Protocols](protocols.md#bittorrent).

## Browser

`browserUsage` (`never`, `auto`, `always`; default `auto`) controls when the internal headless browser is used. See [Browser and cookies](browser-and-cookies.md).

## Queue-only settings

`schedule` and `onQueueComplete` can only be set on a queue. See [Tasks and queues](tasks-and-queues.md).

## Next steps

- [Tasks and queues](tasks-and-queues.md)
- [CLI guide](../command-line.md)
- [Configuration](../../reference/configuration.md): the boot configuration
