# Tasks and queues

A task is one download. A queue is an ordered list of tasks with its own limits, schedule and settings. This page explains how the daemon moves tasks through their states and how queues decide what runs.

It is for anyone who runs the daemon, scripts the CLI or REST API, or wants to understand why a task is where it is.

## Task states

Every task has exactly one status. The daemon changes it only along the transitions below, so a client never sees an impossible jump.

| Status | Meaning |
|---|---|
| `queued` | Waiting in its queue for a free slot. |
| `running` | An engine is transferring data. |
| `paused` | Stopped by you. It never starts by itself. |
| `awaiting_link` | The link expired and the task waits for a new one. See [Link refresh](link-refresh.md). |
| `refreshing` | A refresh strategy is looking for a new link. |
| `postprocessing` | The download finished and the post actions run. See [Categories and post-processing](categories-and-post-processing.md). |
| `completed` | Done; the file is in place. |
| `error` | Failed. The task's `error` object has a `code`, a `message` and a `retryable` flag. |

```mermaid
stateDiagram-v2
    [*] --> queued
    queued --> running
    running --> postprocessing
    postprocessing --> completed
    running --> refreshing
    refreshing --> running
    refreshing --> awaiting_link
    running --> error
    error --> queued
    queued --> paused
    running --> paused
    paused --> queued
    completed --> queued
```

The diagram shows the common paths. The full table is in the source, [`internal/domain/status.go`](https://github.com/sabadia/dlm-server/blob/v0.9.2/internal/domain/status.go). A few rules worth knowing:

- `paused` can only go back to `queued`. Resuming a task queues it; the scheduler then starts it when a slot is free.
- `completed` can go back to `queued`. That is what `dlm task restart` does.
- A task in `running`, `refreshing` or `postprocessing` holds a scheduler slot.
- Stopping the daemon returns running tasks to `queued`, so they continue on the next start. A task that was post-processing when the daemon stopped becomes a retryable `error`.

### Errors and automatic retries

A failed task has `error.code`, one of `network`, `http_status`, `link_expired`, `browser`, `disk_full`, `checksum_mismatch`, `file_exists`, `postprocess`, `infected` or `fatal`. The full list with remedies is in [Troubleshooting](../troubleshooting/daemon.md) and [Errors](../../reference/errors.md).

Two retry layers exist:

1. **Inside a run.** Each connection retries transient failures with a backoff (`retry.maxAttempts`, `retry.initialBackoff`, `retry.maxBackoff`; `Retry-After` is honoured when `retry.respectRetryAfter` is true).
2. **Whole task.** When a run ends with a retryable `network` or `http_status` error, the task waits in `error` and is queued again by itself, up to `retry.taskAttempts` times (default 3). The wait is `retry.taskBackoff` (default 1 minute), doubles each time and is capped at 15 minutes. While a retry is waiting, `error.retry` has `attempt`, `max` and `nextAt`. Set `retry.taskAttempts` to 0 to turn this off. The daemon checks for due retries every 10 seconds.

## Adding tasks

```sh
dlm task add https://example.com/big.iso
```

`dlm task add` creates one task per URL (and per line of `--file`). Useful flags:

| Flag | Effect |
|---|---|
| `--queue ID` | Put the task in this queue (default: `main`). |
| `--paused` | Add it paused. |
| `--priority low\|normal\|high` | Order inside the queue. |
| `--name`, `--dir` | File name and absolute directory. |
| `--speed-limit 1MB` | Per-task limit. `MB` is 1000 x 1000; `MiB` is 1024 x 1024. |
| `--connections N` | Maximum connections for this task. |
| `--checksum sha256:HEX` | Verify after download; see [Categories and post-processing](categories-and-post-processing.md). |
| `--mirror URL` | Another link to the same file (single URL only). |
| `--set path=value` | Any task setting, for example `--set retry.maxAttempts=10`. |
| `--expand` | Expand ranges such as `img[001-100].jpg` into many tasks. |
| `--allow-duplicate` | Add even when a task with the same link, checksum, or file name and size exists. |

Duplicates are refused by default. The daemon compares the link, the expected checksum, and the file name together with the size.

All flags are in the [CLI reference](../../reference/cli.md#dlm-task-add). The same operation over HTTP is `POST /v1/tasks`; see the [API guide](../api.md).

### Task IDs

IDs are UUIDs such as `01a2656e-6015-729f-b47b-dbb4a12b1526`. `dlm task list` prints only the last eight characters to keep the table narrow, and **those short IDs are not accepted by other commands**. Use `-o json` to get full IDs:

```sh
dlm -o json task list --status running | jq -r '.tasks[].id'
```

## Pause, resume, restart, remove

```sh
dlm task pause ID
dlm task resume ID        # paused or failed tasks go back to queued
dlm task restart ID       # download a completed or failed task again from scratch
dlm task rm ID
```

These commands print one line per task with `RESULT`, `STATUS` and `ERROR` columns, so several IDs can be given at once. For many tasks selected by filter, see `dlm task update-tasks`, `restart-tasks`, `refresh-tasks` and `move-tasks` in the [CLI reference](../../reference/cli.md#dlm-task).

`dlm task cleanup --older-than 30 --dry-run` shows which completed tasks would be removed from the list; `--files` also deletes their files. The global setting `retentionDays` does the same automatically but never touches files.

## Queues

Every daemon has a built-in queue with ID `main` and name `Main`. It cannot be deleted. You can add more:

```console
$ dlm queue add night --max-concurrent 2 --speed-limit 500KB
ID                                    NAME   STATE    POSITION  MAX CONCURRENT
01a2656e-928b-72fd-8ec0-285b8591cca8  night  running  1         2
```

A queue has a `state` of `running` or `stopped`. `dlm queue stop ID` stops admitting new tasks and returns the queue's running tasks to `queued`; `dlm queue start ID` lets it run again. `dlm queue add --stopped` creates a stopped queue.

Queue names are unique, at most 100 characters, with no leading or trailing spaces.

### How the scheduler picks tasks

The scheduler runs a pass whenever something changes, when a run ends, and periodically.

1. Stopped queues are skipped.
2. Each running queue may run as many tasks as its effective `maxConcurrentDownloads` (default 4) minus what it already runs.
3. Within a queue the order is priority (high first), then position, then creation time.
4. If `maxActiveDownloadsTotal` is greater than 0, it caps running tasks across all queues, and the free slots are handed out round-robin over the queues, one task per queue per round.
5. A queue outside its schedule window, or with an exhausted quota (own or global), admits nothing, and its running tasks go back to `queued`.

Lowering a limit never interrupts running tasks; the count drains as they finish. Priority only orders admission; a high-priority task does not pre-empt a running one.

### Schedules, quotas and the action at the end

These are queue-level settings, set with `dlm queue set ID --set path=value`. Values are parsed as JSON when valid.

**Schedule.** Time windows when the queue may run. Days are `sun` to `sat`, times are `HH:MM` 24-hour, and an end earlier than the start spans midnight (the days name the day the window starts).

```sh
dlm queue set QUEUE_ID \
  --set 'schedule={"timezone":"UTC","windows":[{"days":["mon","tue","wed","thu","fri"],"start":"01:00","end":"06:00"}]}'
```

`timezone` is an IANA name; empty means the machine's local zone.

**Quota.** Bytes per period, for example 50 GB a day: `--set 'quota={"bytes":53687091200,"period":"24h"}'`. The period must be between 1 minute and 366 days. Accounting uses fixed windows that open with the first byte and last one period. A queue's quota counts only that queue's bytes; the global quota counts every byte. Usage is kept in memory, so **restarting the daemon resets every quota**. The daemon emits `quota.exhausted` and `quota.reset` events ([Events](../../reference/events.md)).

**When the queue finishes.** `onQueueComplete` runs when a queue has run out of work after completing at least one task. Actions: `none`, `stop`, `sleep`, `shutdown`, `command`. There is a grace `delay` (default 1 minute, at most 24 hours) during which new work or stopping the queue cancels the action (a `queue.action_cancelled` event says why). A `command` needs the absolute path of an executable and optional `args`; it is run directly, never through a shell, and is stopped after 10 minutes.

```sh
dlm queue set QUEUE_ID --set 'onQueueComplete={"action":"command","command":"/usr/local/bin/notify-done","args":["night"]}'
```

!!! warning "sleep and shutdown affect the whole machine"
    `sleep` and `shutdown` act on the computer the daemon runs on. Use them only on a machine you mean to switch off.

### Queue settings and inheritance

A queue can override any setting that is allowed at queue level. Whatever it does not set is inherited from the global settings and the built-in defaults. `dlm queue settings ID` shows the effective values and where each comes from:

```console
$ dlm queue settings QUEUE_ID | head -9
PATH                     VALUE                  SOURCE
autoCategorize           false                  default
browserUsage             auto                   default
downloadDir              /home/alex/Downloads   default
fileExistsPolicy         rename                 default
maxActiveDownloadsTotal  0                      default
maxConcurrentDownloads   2                      queue
maxConnections           8                      global
maxConnectionsPerHost    8                      default
```

The layers and every setting are explained in [Settings and limits](settings-and-limits.md).

## Moving and reordering

- `dlm task move ID QUEUE_ID` moves a task to the end of another queue.
- `dlm task reorder ID POSITION` moves it to a 0-based position in its queue.
- `dlm queue reorder ID POSITION` changes the order of queues. Queue order is the order of the round-robin for the global cap.

## Next steps

- [Settings and limits](settings-and-limits.md): speed limits, connections and retries
- [CLI guide](../command-line.md): a tour with real output
- [Events](../../reference/events.md): watching status changes live
