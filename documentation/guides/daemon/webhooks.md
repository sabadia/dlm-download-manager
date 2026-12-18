# Webhooks

A webhook makes the daemon send an HTTP request to a URL of yours whenever something happens: a download starts or finishes, a queue runs empty, a quota is used up. Use them to notify a chat, trigger a script or keep another system in step.

## Create a webhook

```console
$ dlm webhook add https://example.com/hook --event task.status --event queue.completed --secret YOUR_SECRET
ID                                    URL                          EVENTS                       ENABLED  SIGNED
01a265ec-91e5-7cdc-9242-98d41a7fc5a6  http://127.0.0.1:38082/hook  task.status,queue.completed  true     true
```

(The URL in this real output is a local test receiver.)

- At least one `--event` is required, and you can repeat it.
- `--secret` signs the deliveries. The secret is write-only: it is stored encrypted, never returned by any command or API response, and `SIGNED` only says whether one is set.
- `--disabled` creates it switched off.
- The URL must be `http` or `https`, with a host and **no credentials** in it. Use the secret to prove who is calling.

Other commands: `dlm webhook list`, `get`, `set`, `rm`, `test` and `deliveries`; see the [CLI reference](../../reference/cli.md#dlm-webhook).

## Events you can subscribe to

| Event | Fires when |
|---|---|
| `task.created`, `task.updated`, `task.deleted` | A task is added, changed or removed. |
| `task.status` | A task changes status. `data` has `from` and `to`. |
| `task.refresh` | A link refresh step happened. |
| `queue.created`, `queue.updated`, `queue.deleted` | A queue changes. |
| `queue.completed` | A queue ran out of work after completing at least one task. |
| `queue.action_cancelled` | A pending end-of-queue action was cancelled. |
| `settings.updated` | The global settings changed. |
| `quota.exhausted`, `quota.reset` | A quota was used up or became available again. |

`task.progress` is deliberately not available: it fires several times a second per task. For live progress use the event stream (`dlm watch`, or SSE). The meaning of each event's `data` is in [Events](../../reference/events.md).

An unknown event name is refused when you create or change the webhook.

## What a delivery looks like

Each event is one `POST` with a JSON body and these headers (real values from a test receiver):

```text
Content-Type: application/json
User-Agent: dlm-webhook
X-DLM-Event: task.status
X-DLM-Delivery: 49-01a265ec-91e5-7cdc-9242-98d41a7fc5a6
X-DLM-Signature: sha256=b013801e4f5ba1b9caa65a7cb11c0edac1babb388486bbb7d2c8fb0289c59248
```

```json
{"id":49,"type":"task.status","time":"2026-12-11T16:25:35.440483Z","taskId":"01a265ec-9dcc-720b-bb29-627ed0fb4025","queueId":"main","data":{"from":"queued","to":"running"}}
```

| Field | Meaning |
|---|---|
| `id` | A counter of events since the daemon started. |
| `type` | The event name. |
| `time` | UTC time of the event. |
| `taskId`, `queueId` | Present when the event concerns a task or queue. |
| `data` | Event-specific details. |

`X-DLM-Delivery` is the event `id` and the webhook's ID joined by a dash. It is stable across retries of the same event, so a receiver can use it to ignore duplicates.

## Verify the signature

When the webhook has a secret, `X-DLM-Signature` is `sha256=` followed by the hex **HMAC-SHA256 of the raw request body** using the secret as the key. Compute it over the bytes you received, before parsing the JSON, and compare in constant time.

=== "Python"

    ```python
    import hmac, hashlib

    def valid(secret: bytes, body: bytes, header: str) -> bool:
        expected = "sha256=" + hmac.new(secret, body, hashlib.sha256).hexdigest()
        return hmac.compare_digest(expected, header)
    ```

=== "Node.js"

    ```js
    const crypto = require("crypto");

    function valid(secret, rawBody, header) {
      const expected = "sha256=" + crypto.createHmac("sha256", secret).update(rawBody).digest("hex");
      const a = Buffer.from(expected), b = Buffer.from(header);
      return a.length === b.length && crypto.timingSafeEqual(a, b);
    }
    ```

Without a secret, no signature header is sent. The scheme has no timestamp, so a captured delivery could be replayed; check `X-DLM-Delivery` if that matters.

## Delivery, retries and limits

- Deliveries run on a pool of four workers with a queue of 256. Each attempt times out after 10 seconds. Redirects are not followed.
- A `2xx` answer is success. A network error, `408`, `429` or any `5xx` is retried: up to **4 attempts** in total, waiting 1 s, then 4 s, then 16 s. Any other `4xx` answer is permanent and is not retried.
- Order across events is not guaranteed once retries are involved.

!!! note "Disabled and queued deliveries"
    A disabled webhook receives nothing. `dlm webhook test` sends one `webhook.test` event even to a disabled webhook, with one attempt, and reports an error if the endpoint does not accept it.

## Check what happened

```console
$ dlm webhook test WEBHOOK_ID
delivered
$ dlm webhook deliveries WEBHOOK_ID
TIME      EVENT         ATTEMPT  STATUS  TOOK  RESULT
22:25:35  task.status   1        204     1ms   ok
22:25:35  task.status   1        204     0ms   ok
22:25:35  task.status   1        204     0ms   ok
22:25:35  webhook.test  1        204     2ms   ok
```

The delivery log keeps only recent attempts per webhook and is cleared when the daemon restarts.

## Webhooks and remote daemons

The daemon makes the request, so the URL must be reachable **from the daemon's machine**. A webhook to `http://localhost:...` reaches the daemon's own host, not yours.

## Next steps

- [Events](../../reference/events.md): every event and its `data`
- [Plugins](plugins.md): react to events with code that runs inside the daemon
- [Remote access](remote-access.md)
