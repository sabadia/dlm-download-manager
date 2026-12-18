# Data model

The things the daemon stores, and how they relate. The exact fields of each are in the
[schemas of the API reference](../reference/api.md#schemas).

```mermaid
erDiagram
    QUEUE ||--o{ TASK : holds
    TASK ||--|| SOURCE : "downloads from"
    TASK ||--o{ SEGMENT : "is split into"
    TASK ||--o{ REFRESH_ATTEMPT : records
    CATEGORY }o..o{ TASK : "sorts finished files of"
    COOKIE }o..o{ TASK : "is sent for"
    CREDENTIAL }o..o{ TASK : "signs in for"
    WEBHOOK }o..o{ TASK : "is told about"
```

## Task

One download. It belongs to one **queue**, has a **status**, a **priority** (`low`, `normal`, `high`) and a
position in its queue, and keeps its own [setting overrides](../reference/configuration.md#download-settings)
and free-form labels. A finished task can be **archived**: it and its files are kept, it leaves every list and
count except the archive's own, and it still counts when DLM checks for duplicates.

A task's status moves only along these paths:

```mermaid
stateDiagram-v2
    [*] --> queued
    queued --> running
    running --> queued
    running --> paused
    running --> refreshing
    running --> awaiting_link
    running --> postprocessing
    postprocessing --> completed
    postprocessing --> queued
    postprocessing --> error
    refreshing --> queued
    refreshing --> running
    refreshing --> awaiting_link
    refreshing --> paused
    awaiting_link --> queued
    awaiting_link --> refreshing
    awaiting_link --> paused
    paused --> queued
    error --> queued
    error --> paused
    error --> awaiting_link
    completed --> queued
    running --> error
    queued --> paused
    queued --> error
    refreshing --> error
    awaiting_link --> error
```

| Status | Meaning |
|---|---|
| `queued` | Waiting in its queue for a free slot |
| `running` | Bytes are being transferred |
| `paused` | Stopped by you; never started by itself |
| `refreshing` | DLM is getting a new link for it |
| `awaiting_link` | The link stopped working; it waits for a new one ([Link refresh](../guides/daemon/link-refresh.md)) |
| `postprocessing` | Downloaded; checksum, sorting, extraction or your actions are running |
| `completed` | Done, files in place |
| `error` | Failed; the task's `error` says why ([error codes](../reference/errors.md)) |

A task that is `running`, `refreshing` or `postprocessing` holds one of its queue's slots.

## Source

Where a task downloads from: the current link, the first link it was added with, the page it came from, the
referrer, extra headers, the request method and body, the browser cookie domains, other mirrors of the same
file and a fingerprint (size, ETag, name) used to recognise the same file behind a new link.

## Queue

A named group of tasks with a state (running or stopped), an order, and overrides for settings such as how
many tasks run at once, the speed limit, a schedule, a quota and what happens when it runs out of work. There
is always a queue called **Main**.

## Settings

Layers, from weakest to strongest: built-in defaults, global, queue, task. See
[Configuration](../reference/configuration.md).

## Segment

A byte range of a file that one connection fetches.

## Other stores

| Thing | What it is |
|---|---|
| Category | A rule by file extension or MIME type, with a folder |
| Credential | A user name and password for a host (HTTP Basic or Digest) |
| Cookie | A browser cookie, imported or captured, values encrypted |
| Webhook | An address told about events |
| Plugin | A JavaScript extension of the daemon |
| Token | A named API token with a [scope](../reference/roles.md) |

Where all of this is on disk is in [Files](../reference/files.md). It lives in an SQLite database, `dlm.db`, in
the daemon's data directory.
