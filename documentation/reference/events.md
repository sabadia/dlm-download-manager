# Events

Every event type the daemon publishes, what its payload holds, how the server-sent events (SSE) stream is framed, and what a webhook delivery looks like.

The daemon has one internal event bus. The same events reach three kinds of listener: SSE clients (`GET /v1/events`, which is what the desktop app, the web version and `dlm watch` use), [webhooks](../guides/daemon/webhooks.md) you register, and plugins (which are told only when a task starts, fails or completes). Event names are part of the public API.

## The event envelope

Every event has the same outer shape; only `data` differs by type.

```json
{
  "id": 131,
  "type": "task.status",
  "time": "2026-12-11T14:07:35.940485Z",
  "taskId": "01a2656e-4803-7144-812d-0b47a6d8c90a",
  "queueId": "main",
  "data": {"from": "queued", "to": "running"}
}
```

| Field | Meaning |
|---|---|
| `id` | A number that grows by one for every event, counted from 1 each time the daemon starts. |
| `type` | The event type, such as `task.status`. |
| `time` | When the bus delivered it (RFC 3339, UTC). |
| `taskId`, `queueId` | Set when the event belongs to a task or a queue. Used by the stream filters. |
| `data` | The payload; absent for some events. Its shape depends on `type`, see below. |

## Event types

Types marked "webhooks: yes" can be subscribed to by a webhook; `task.progress`, `system.speed`, `resource.changed`, `limits.changed`, `task.refresh.requested`, `pairing.requested` and `pairing.resolved` are stream-only.

| Type | When it is emitted | `data` | Webhooks |
|---|---|---|---|
| `task.created` | A task was created. | The [task](#the-task-object). | yes |
| `task.updated` | A task's fields changed (name, directory, settings, source, labels, ...). | The task. | yes |
| `task.status` | A task moved to another status. | [`from`, `to`, `error`](#taskstatus). | yes |
| `task.progress` | Transfer progress of a running task. Coalesced per task: at most one every 500 ms. | [Progress](#taskprogress). | no |
| `task.deleted` | A task was deleted. | The task's last state. | yes |
| `task.refresh` | A link-refresh step happened: a strategy ran or was skipped, a wait started or ended. | A refresh attempt. | yes |
| `task.refresh.requested` | A task's link expired and it waits for the browser extension to capture a fresh one. | [Refresh request](#taskrefreshrequested). | no |
| `queue.created` | A queue was created. | The [queue](#the-queue-object). | yes |
| `queue.updated` | A queue changed (name, state, settings, position). | The queue. | yes |
| `queue.deleted` | A queue was deleted. | The queue's last state. | yes |
| `queue.completed` | A queue with an `onQueueComplete` action ran out of work. The action runs at `executeAt` unless cancelled. | [Queue completed](#queuecompleted). | yes |
| `queue.action_cancelled` | A pending post-queue action was cancelled. | [Action cancelled](#queueaction_cancelled). | yes |
| `settings.updated` | The global settings changed. | The new global settings layer (see [settings](configuration.md#settings-layers)). | yes |
| `quota.exhausted` | A global or queue byte quota was used up. | [Quota](#quotaexhausted-and-quotareset). | yes |
| `quota.reset` | An exhausted quota is available again. | Quota. | yes |
| `system.speed` | The transfer speed of the whole daemon, once a second while anything moves, and once more (zeros) when it stops. An idle daemon sends none. | [Speed](#systemspeed). | no |
| `resource.changed` | A category, webhook, credential, cookie, plugin or the boot configuration was created, changed or deleted. | [Resource](#resourcechanged). | no |
| `limits.changed` | The temporary global speed override was set, cleared or ran out. | [Limits](#limitschanged). | no |
| `pairing.requested` | A browser extension asked to be paired and waits for the user to allow or deny it. | [Pairing request](#pairingrequested). | no |
| `pairing.resolved` | A pairing was allowed, denied or ran out of time. | [Pairing result](#pairingresolved). | no |

Two more things appear on the wire that are not bus events: the SSE `reset` event ([below](#reset-events)) and, in webhooks only, the `webhook.test` event from `dlm webhook test`.

### The task object

`task.created`, `task.updated` and `task.deleted` carry the full task, the same object as `GET /v1/tasks/{id}`. Its main fields: `id`, `queueId`, `status`, `priority`, `position`, `engine`, `name`, `dir`, `size` (`-1` unknown), `downloaded`, `source`, `resource`, `settings` (the task's own overrides), `labels`, `error`, `createdAt`, `updatedAt`, `startedAt`, `completedAt`, `archived`. For a stream client without an admin token the captured request `headers` and `body` of `source` are removed; see [Who sees what](#who-sees-what).

### The queue object

`queue.created`, `queue.updated` and `queue.deleted` carry `id`, `name`, `isDefault`, `position`, `state` (`running` or `stopped`), `settings` (the queue's overrides), `createdAt`, `updatedAt`.

### `task.status`

```json
{"from": "running", "to": "postprocessing"}
```

`from` and `to` are task statuses (`queued`, `running`, `paused`, `awaiting_link`, `refreshing`, `postprocessing`, `completed`, `error`). When `to` is `error` an `error` object follows with `code`, `message`, `retryable`, `at` and, while an automatic retry is waiting, `retry` (`attempt`, `max`, `nextAt`).

### `task.progress`

```json
{"downloaded": 2424624, "size": 3000000, "speed": 95461, "connections": 1}
```

`speed` is smoothed bytes per second. For torrents `uploadSpeed` and `peers` are added (omitted when zero).

### `task.refresh.requested`

`name` (file name), `pageUrl` (the page to open so the extension can capture a new link), `originalUrl`, `deadline` (when the wait ends and the task fails; absent without limit) and `fingerprint` (what a capture has to match: size, ETag and file name).

### `queue.completed`

`completedTasks` (tasks completed since the queue last ran out of work), `action` (`none`, `stop`, `sleep`, `shutdown` or `command`) and `executeAt`.

### `queue.action_cancelled`

`action` and `reason`, one of `new_work`, `queue_stopped`, `queue_deleted`, `settings_changed`.

### `quota.exhausted` and `quota.reset`

`scope` (`global` or `queue`), `queueId` (for a queue quota, which also sets the event's `queueId`), `bytes`, `period`, `used`, and for an exhausted quota `windowStart` and `resetsAt` (both omitted after a reset).

### `system.speed`

```json
{"down": 131080, "up": 0, "active": 1, "queued": 0}
```

Bytes per second over the last second, summed over all tasks (`up` is what torrents send), and the number of active and queued tasks.

### `resource.changed`

```json
{"kind": "webhook", "id": "01a2656e-3801-762a-9ead-fcc22e5b51c6", "op": "created"}
```

`kind` is `category`, `webhook`, `credential`, `cookie`, `plugin` or `config`; `op` is `created`, `updated` or `deleted`. An empty `id` means several resources changed (a cookie import) or there is only one (`config`): refetch the whole list. This is how several windows or devices stay in step.

### `limits.changed`

`speedLimit` (the global limit now in force, bytes per second, `0` unlimited) and, while one is active, `override` with `speedLimit` and `until`.

### `pairing.requested`

`id`, `name`, `browser`, `clientId`, `clientVersion`, `code` (six digits the user compares with the extension's) and `expiresAt`. Only admin tokens receive it.

### `pairing.resolved`

`id`, `status` (`approved`, `denied` or `expired`) and, when approved, `tokenId`.

## The SSE stream

`GET /v1/events` answers `200` with `Content-Type: text/event-stream` and stays open. It needs a token like any other operation (see [authentication](../guides/api.md#authentication)). Query parameters:

| Parameter | Meaning |
|---|---|
| `types` | Comma-separated event types, such as `task.progress,task.status`. Empty streams everything. An unknown type simply never matches. |
| `taskId`, `queueId` | Only events of that task or queue. |
| `lastEventId` | A fallback for clients that cannot set the `Last-Event-ID` header; the header wins. |

The filters combine with AND; the list of `types` is an OR.

### Framing

Each event is one SSE message:

```text
id: 470ea1248b1f-131
event: task.status
data: {"id":131,"type":"task.status","time":"2026-12-11T14:07:35.940485Z","taskId":"01a2656e-4803-7144-812d-0b47a6d8c90a","queueId":"main","data":{"from":"queued","to":"running"}}

```

- `id` is `<bootId>-<seq>`: a random token for this daemon process, a dash, and the bus number from the envelope's `id`. The token changes every time the daemon starts.
- `event` is the event type.
- `data` is the envelope as one line of JSON.
- The response sets `Cache-Control: no-cache` and `X-Accel-Buffering: no` so proxies such as nginx do not buffer the stream.
- Nothing is sent when the stream opens; you only see events that happen after you connect (or are replayed, below).

### Heartbeat

Every 15 seconds the daemon sends a comment line to keep proxies and clients from closing an idle connection:

```text
: ping

```

SSE clients ignore comments. A write that stalls for 10 seconds drops the connection.

### Reconnecting with `Last-Event-ID`

Remember the `id` of the last message you received. When you reconnect, send it back in the `Last-Event-ID` header (browsers' `EventSource` does this by itself). The daemon first replays the matching events after that number, then continues live. It keeps the last 1024 events for this.

Replaying the status events of a task after `...-130`:

```sh
curl -sN -H "Authorization: Bearer $TOKEN" -H "Last-Event-ID: 470ea1248b1f-130" \
  'http://127.0.0.1:17171/v1/events?types=task.status'
```

### Reset events

When the daemon cannot give you a gapless history it sends a `reset` event instead of guessing. It means: you may have missed events, so refetch the state you mirror (tasks, queues, ...), then carry on with the stream.

```text
id: 470ea1248b1f-135
event: reset
data: {"reason":"restart"}

```

| `reason` | Why |
|---|---|
| `restart` | The `Last-Event-ID` belongs to another daemon process (it restarted) or is malformed. The reset's own `id` is the current position, so reconnecting at once does not reset you again. |
| `gap` | Events after your `Last-Event-ID` were already dropped from the replay buffer; the replay that follows is incomplete. |
| `overflow` | You read too slowly and events were dropped from your buffer (256 events per client). |

Progress events are the ones that fill buffers fastest; filter them out with `types` if you do not need them.

### Who sees what

A token with the `admin` scope sees events as they are. A `read` or `extension` token gets the same events with the captured request `headers` and `body` removed from any task, and never receives `pairing.requested`. See [token scopes](../guides/api.md#token-scopes).

## Webhooks

A webhook is an HTTP endpoint the daemon calls for the events it subscribes to. Create one with `dlm webhook add`, or `POST /v1/webhooks` ([API operations](api.md#group-webhooks)); the [webhooks guide](../guides/daemon/webhooks.md) explains how to use them.

Subscribable events: `task.created`, `task.updated`, `task.status`, `task.deleted`, `task.refresh`, `queue.created`, `queue.updated`, `queue.deleted`, `queue.completed`, `queue.action_cancelled`, `settings.updated`, `quota.exhausted` and `quota.reset`. `task.progress` is not offered because it fires several times a second per task. A webhook with an unknown event name is refused with `422`.

### What the daemon sends

For each matching event it makes one `POST` to the webhook's URL, with a body that is the [event envelope](#the-event-envelope):

```http
POST /hook HTTP/1.1
Content-Type: application/json
User-Agent: dlm-webhook
X-DLM-Event: task.status
X-DLM-Delivery: 131-01a2656e-3801-762a-9ead-fcc22e5b51c6
X-DLM-Signature: sha256=8dd45217f88bfd8fd8ac095cb53cf82f48fa5a9561b2f673a5b88edc54ef165f

{"id":131,"type":"task.status","time":"2026-12-11T14:07:35.940485Z","taskId":"01a2656e-4803-7144-812d-0b47a6d8c90a","queueId":"main","data":{"from":"queued","to":"running"}}
```

| Header | Value |
|---|---|
| `X-DLM-Event` | The event type. |
| `X-DLM-Delivery` | `<event id>-<webhook id>`. Use it to drop repeats. |
| `X-DLM-Signature` | Only when the webhook has a secret: `sha256=` and the hex HMAC-SHA256 of the raw request body, keyed with the secret. |

Header names are case-insensitive; Go-based receivers may see them as `X-Dlm-Event`. The secret is never returned by the API.

`dlm webhook test ID` (`POST /v1/webhooks/{id}/test`) sends one `webhook.test` event now, even to a disabled webhook, and fails with `502` if the endpoint does not accept it. Its envelope has `id` `0` and `data` `{"webhookId": "..."}`.

### Verifying the signature

Compute the HMAC over the exact bytes you received, not over re-encoded JSON, and compare in constant time:

```python
import hmac, hashlib

def verify(secret: bytes, body: bytes, header: str) -> bool:
    want = "sha256=" + hmac.new(secret, body, hashlib.sha256).hexdigest()
    return hmac.compare_digest(want, header or "")
```

This check passed against real deliveries from a daemon run in isolation.

### Success, retries and limits

- Any `2xx` answer is success.
- A network error, a timeout, `408`, `429` or any `5xx` is retried. The daemon makes up to 4 attempts in all, waiting 1 s, 4 s and 16 s between them. Each attempt times out after 10 seconds.
- Any other answer (`4xx`, or a redirect, which is never followed) is final: no retry.
- Deliveries run on 4 workers with a queue of 256. When the queue is full new deliveries are logged and dropped.
- A webhook gets the events that happen after the daemon started delivering; nothing is replayed after a restart.
- `dlm webhook deliveries ID` (`GET /v1/webhooks/{id}/deliveries`) shows the last 100 attempts since the daemon started, newest first: time, event, attempt number, HTTP status, duration, error and whether a retry follows.

```text
TIME      EVENT         ATTEMPT  STATUS  TOOK  RESULT
20:07:45  webhook.test  1        204     2ms   ok
20:07:35  task.status   1        204     1ms   ok
20:07:35  task.created  1        204     2ms   ok
```

## See also

- [Using the REST API](../guides/api.md)
- [API operations: events](api.md#group-events)
- [Webhooks](../guides/daemon/webhooks.md) and [Plugins](../guides/daemon/plugins.md)
- [CLI reference: dlm watch](cli.md#dlm-watch)
