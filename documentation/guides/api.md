# Using the REST API

A guide to the daemon's REST API for people who script it or build a client: how to connect, sign in, read errors, follow events and add downloads, with `curl`, the equivalent `dlm` command, Python and JavaScript.

The daemon (`dlm serve`) serves the API under `/v1`. Every operation, field and error is listed in [API operations](../reference/api.md); this page explains the rules they share. Everything the API does is also available as a `dlm` command ([CLI reference](../reference/cli.md), [CLI guide](command-line.md)), because the CLI is a client of this same API.

## Base URL and address

The daemon listens on `http://127.0.0.1:17171` by default (`--address`, or `server.address` in the [config file](../reference/configuration.md)). It refuses to bind an address that is not a loopback address unless `server.allow_remote` is on and a TLS certificate and key are set; see [Remote access](daemon/remote-access.md).

A program that starts its own daemon should not fight over port 17171. Start it with `--address 127.0.0.1:0` and the system picks a free port. The daemon then writes the real address to `runtime.json` in its config directory (see [Files and paths](../reference/files.md)):

```json
{
  "pid": 39508,
  "address": "127.0.0.1:29117",
  "url": "http://127.0.0.1:29117",
  "version": "0.9.2",
  "apiVersion": 1,
  "startedAt": "2026-12-11T14:06:06.141251Z"
}
```

`tlsFingerprint` is added when the daemon serves HTTPS. A file left behind by a crash is not trustworthy on its own: `dlm` checks that the daemon still holds `dlm.lock` before using the address.

Check that a daemon is up (one of four `/v1` operations that need no token: this and the three web sign-in operations):

```sh
curl http://127.0.0.1:17171/v1/health
```

```json
{"status":"ok","version":"dev","apiVersion":1,"minClientApi":1,"authenticated":false}
```

`apiVersion` is the revision of the API, `minClientApi` the oldest client revision the daemon still supports, and `authenticated` says whether the request carried a valid token or session. CLI: `dlm health`.

## Authentication

Every request under `/v1` needs credentials, except `GET /v1/health` and the few sign-in operations (`/v1/auth/session`, `/v1/auth/login`, `/v1/auth/logout`). Without them the answer is `401` with `WWW-Authenticate: Bearer realm="dlm"`.

### Bearer token

Send the token in the `Authorization` header:

```sh
TOKEN=$(cat "$HOME/.config/dlm/token")      # Linux; see the table below for other systems
curl -H "Authorization: Bearer $TOKEN" http://127.0.0.1:17171/v1/auth/whoami
```

```json
{"name":"primary","scope":"admin","primary":true,"local":true,"tls":false}
```

The primary token is created on the daemon's first start and stored in a file named `token` in the config directory (mode `0600` on Linux and macOS). Clients on the same machine, such as the CLI, read it from there. `dlm token show` prints the path; `dlm token show --reveal` prints the token itself.

| System | Token file (default layout) |
|---|---|
| Linux | `~/.config/dlm/token` (or `$XDG_CONFIG_HOME/dlm/token`) |
| macOS | `~/Library/Application Support/dlm/token` |
| Windows | `%AppData%\dlm\token` |

With `--home DIR` (portable mode) it is `DIR/config/token`. [Files and paths](../reference/files.md) has the full list.

!!! warning "Treat tokens like passwords"
    The token grants full control of the daemon, including starting commands through post-processing actions. Do not commit it, paste it into tickets or send it over plain HTTP across a network. Replace it with `dlm token rotate` (`POST /v1/auth/token/rotate`): the old one stops working at once.

### Token scopes

A token has a scope. The code defines three:

| Scope | Who gets it | What it may do |
|---|---|---|
| `admin` | The primary token; tokens made with `dlm token add NAME --scope admin`; a signed-in web browser session | Everything the API offers. |
| `read` | Tokens made with `dlm token add NAME --scope read` | `GET` and `HEAD` only (anything else is `403 auth.read_only`). Not allowed even to read the cookie export, the token list, the task file contents (`/v1/tasks/{id}/content`) or the MCP endpoint. Some secrets are masked in what it reads: captured request headers and bodies of tasks, and proxy credentials and the extra request headers in the global and the effective task settings. Queue settings and a task's own setting overrides are not masked, so keep proxy credentials and secret headers out of them. |
| `extension` | Issued only by [pairing](extension/pairing.md) a browser extension; you cannot create it with `dlm token add` | A fixed list of operations: hand downloads to the daemon, follow them, pause, resume and move tasks, read queues, categories and limits, and set or clear the temporary speed override. It cannot change settings, manage tokens, export cookies or delete anything (`403 auth.extension_scope`). It is rate limited (below). |

Named tokens (`dlm token add NAME`) show their secret once, when they are created, and are stored only as a hash. They start with `dlmt_`. Managing tokens needs an admin token (`403 auth.admin_required`), and creating, rotating or revoking tokens and removing the web password need a real token rather than a browser session (`403 auth.token_required`).

=== "CLI"

    ```sh
    dlm token add dashboard --scope read
    dlm token list
    dlm token rm TOKEN_ID
    ```

=== "curl"

    ```sh
    curl -X POST -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
      -d '{"name":"dashboard","scope":"read"}' http://127.0.0.1:17171/v1/auth/tokens
    ```

Using a read-only token for a write:

```json
{"type":"urn:dlm:problem:auth.read_only","title":"Forbidden","status":403,"detail":"this token is read-only","code":"auth.read_only"}
```

### Browser session cookie

The web UI served by the daemon signs in with a username and password and then carries a cookie named `dlm_session` instead of a bearer token. The cookie is `HttpOnly`, `SameSite=Strict` and `Secure` when the daemon serves TLS. A session lasts seven days without use and thirty days at most; at most 50 sessions exist at once.

- `GET /v1/auth/session` (public) tells a browser whether it is signed in and what it must do (`loginRequired`, `autoLogin`, `passwordSet`).
- `POST /v1/auth/login` with `{"username":"...","password":"..."}` starts a session. On the daemon's own machine, while no web password is set, an empty body `{}` signs in without a password.
- `POST /v1/auth/logout` ends it.
- After five wrong sign-ins from one address, each further attempt waits twice as long (up to 15 minutes): `429` with `Retry-After` and code `auth.too_many_attempts`. An IPv6 address counts as its whole `/64`.

A session has the `admin` scope. Scripts should use a token; the cookie is for browsers. See [Web access](web/remote-access.md) for setting the web password.

## Request and response conventions

- **JSON.** Request and response bodies are JSON with `camelCase` field names. Send `Content-Type: application/json`. Enums are lower-case strings (`"running"`, `"awaiting_link"`). Settings updates also accept `application/merge-patch+json`.
- **Timestamps** are RFC 3339 in UTC (`2026-12-11T14:06:37.733251Z`). Sizes are bytes; `-1` means unknown. Speeds are bytes per second.
- **IDs** are UUIDv7 strings (time-ordered, lower case), for example `01a2656d-64a5-73d0-b951-15544c2dcf66`. The default queue has the fixed ID `main`. The CLI shows the last eight characters in tables; no command accepts them, so use the full ID.
- **`$schema`.** Responses carry a `$schema` property pointing to the JSON Schema of the body (`/schemas/Task.json`). Ignore it or use it.
- **Request size.** Bodies larger than 1 MiB are refused with `413`, except imports and `.torrent` uploads, which have larger limits.
- **Idempotency.** There is no `Idempotency-Key` header. Creating a download is protected another way: a link that another task already has is refused with `409 task.duplicate` unless you send `"allowDuplicate": true`. `PATCH` and `PUT` of settings are naturally repeatable; pausing a task that is already paused answers `ok`.
- **Lost updates.** `GET /v1/settings` returns an `ETag`. Send it back as `If-Match` with `PUT` or `PATCH /v1/settings`; if someone changed the settings meanwhile the answer is `412` with code `settings.changed`. Without the header the update is unconditional.
- **Partial updates** use `PATCH`. An RFC 7396 merge patch sets a field, or removes it with `null` so the value is inherited again.

### Errors

Errors are [RFC 9457](https://www.rfc-editor.org/rfc/rfc9457) problem documents (`application/problem+json`) with two extra members: a stable `code` and, where useful, `params`. `type` is always `urn:dlm:problem:<code>`.

```sh
curl -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"url":"http://files.example.com/hello.txt"}' http://127.0.0.1:17171/v1/tasks
```

```json
{
  "type": "urn:dlm:problem:task.duplicate",
  "title": "Conflict",
  "status": 409,
  "detail": "domain: service: create task: duplicate of task 01a2656e-4803-7144-812d-0b47a6d8c90a (\"hello.txt\", completed); allow duplicates to add it anyway",
  "code": "task.duplicate",
  "params": {
    "name": "hello.txt",
    "status": "completed",
    "taskId": "01a2656e-4803-7144-812d-0b47a6d8c90a"
  }
}
```

Validation failures (`422`) list one entry per field in `errors[]`, each with a `message` and a `location` such as `body.maxConnections`:

```json
{"type":"urn:dlm:problem:settings.invalid","title":"Unprocessable Entity","status":422,"detail":"domain: service: settings: invalid global settings: maxConnections: must be between 1 and 128; fileExistsPolicy: must be one of rename, overwrite, skip, resume, ask","errors":[{"message":"must be between 1 and 128","location":"body.maxConnections"},{"message":"must be one of rename, overwrite, skip, resume, ask","location":"body.fileExistsPolicy"}],"code":"settings.invalid"}
```

Branch on `code`, not on `detail`: codes never change meaning and new ones may appear, while the English `detail` is only a fallback. [Errors](../reference/errors.md) lists every code with its status and what to do.

### Lists and filters

`GET /v1/tasks` is paged with a cursor. `limit` is 1 to 500 (default 50). When more results exist the answer has a `nextCursor`; pass it back as `cursor` with the same `sort` and `order`. Add `total=true` to get the number of matching tasks.

| Parameter | Meaning |
|---|---|
| `queueId`, `engine` | Only tasks of that queue or engine (`http`, `bt`, ...). |
| `status` | One or more of `queued`, `running`, `paused`, `awaiting_link`, `refreshing`, `postprocessing`, `completed`, `error` (comma-separated, or repeated). |
| `q` | Case-insensitive text in the name or URL. |
| `label` | `key` or `key=value`. |
| `category` | A category ID or name. |
| `minSize`, `maxSize` | Byte bounds. |
| `createdAfter`, `createdBefore`, `completedAfter`, `completedBefore` | RFC 3339 times. |
| `sort`, `order` | `position` (queue order, the default), `created`, `name`, `size`, `completed`; `asc` or `desc`. |
| `archived` | `exclude` (default), `only` or `any`. |

```sh
curl -H "Authorization: Bearer $TOKEN" \
  'http://127.0.0.1:17171/v1/tasks?status=running,queued&limit=20&total=true'
```

Other collections (queues, categories, webhooks, tokens) are short and returned whole.

### Bulk operations

Pause, resume, delete, move, create-batch and import act on many tasks. They answer `200` with one result per item, so a partly failed request is still `200`. Check each `ok`:

```json
{"results":[{"id":"01a2656d-a0d2-73e8-a30a-074bc25dc530","ok":true,"task":{"status":"paused"}}]}
```

(The `task` object is abbreviated here.) A failed item has an `error` member in the problem format. The CLI prints one row per item and exits with status `1` when any failed.

## Resolve, then create

Adding a download is two steps that you may run as one.

1. **Resolve.** `POST /v1/resolve` probes the link: which engine handles it, the file name, size, whether ranges are supported, and for torrents and playlists the list of files. Nothing is created.
2. **Create.** `POST /v1/tasks` makes the task. Pass the `resolveId` from step 1 to reuse the probe, or just a `url` to let the daemon probe and create in one request.

A resolve result is kept for five minutes (`expiresAt` in the answer). After that, resolve again.

=== "curl"

    ```sh
    curl -X POST -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
      -d '{"url":"http://files.example.com/sample.bin"}' http://127.0.0.1:17171/v1/resolve
    ```

    ```json
    {
      "resolveId": "01a2656d-57f6-7055-834a-f4614035da87",
      "engine": "http",
      "source": {
        "currentUrl": "http://files.example.com/sample.bin",
        "fingerprint": {"size": 3000000, "lastModified": "2026-12-11T14:06:05Z", "filename": "sample.bin", "contentType": "application/octet-stream"}
      },
      "resource": {
        "name": "sample.bin",
        "size": 3000000,
        "rangeSupported": false,
        "files": [{"index": 0, "name": "sample.bin", "size": 3000000, "selected": true}]
      },
      "name": "sample.bin",
      "expiresAt": "2026-12-11T14:11:34.486029Z"
    }
    ```

    ```sh
    curl -X POST -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
      -d '{"resolveId":"01a2656d-57f6-7055-834a-f4614035da87"}' http://127.0.0.1:17171/v1/tasks
    ```

=== "CLI"

    ```sh
    dlm resolve http://files.example.com/sample.bin
    dlm task add http://files.example.com/sample.bin
    ```

The create call answers `201` with the task (shortened):

```json
{
  "id": "01a2656d-64a5-73d0-b951-15544c2dcf66",
  "queueId": "main",
  "status": "queued",
  "priority": "normal",
  "position": 0,
  "engine": "http",
  "name": "sample.bin",
  "size": 3000000,
  "downloaded": 0,
  "settings": {},
  "createdAt": "2026-12-11T14:06:37.733251Z",
  "updatedAt": "2026-12-11T14:06:37.733251Z",
  "archived": false
}
```

Useful fields of `POST /v1/tasks`: `queueId` (default `main`), `name`, `dir` (absolute), `paused`, `priority` (`low`, `normal`, `high`), `labels`, `settings` (task-level overrides), `allowDuplicate`, and `source` instead of `url` for the full description of a link (`referrer`, `headers`, `mirrors`, `cookieDomains`, ...). `POST /v1/tasks/batch` creates many at once; `POST /v1/tasks/expand` previews what a pattern such as `img[001-100].jpg` expands to. See [Tasks and queues](daemon/tasks-and-queues.md) for what the daemon does next.

## Common tasks

Each example shows `curl` and the matching command. `$TOKEN` and the base URL are as above; all outputs are from a real daemon run in isolation.

### Add a download

=== "curl"

    ```sh
    curl -X POST -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
      -d '{"url":"http://files.example.com/sample.bin","queueId":"main","name":"slow.bin","settings":{"speedLimit":100000},"allowDuplicate":true}' \
      http://127.0.0.1:17171/v1/tasks
    ```

=== "CLI"

    ```sh
    dlm task add http://files.example.com/sample.bin --name slow.bin --speed-limit 100KB --allow-duplicate
    ```

    ```text
    ID                                    NAME      STATUS  PROGRESS  SIZE  QUEUE
    01a2656d-a0d2-73e8-a30a-074bc25dc530  slow.bin  queued  -         -     main
    ```

See [`dlm task add`](../reference/cli.md#dlm-task-add).

### List and inspect tasks

=== "curl"

    ```sh
    curl -H "Authorization: Bearer $TOKEN" 'http://127.0.0.1:17171/v1/tasks?limit=5&total=true'
    curl -H "Authorization: Bearer $TOKEN" http://127.0.0.1:17171/v1/tasks/TASK_ID
    ```

=== "CLI"

    ```sh
    dlm task list
    dlm task get TASK_ID
    dlm task list -o json
    ```

    ```text
    ID        NAME        STATUS     PROGRESS  SIZE     QUEUE
    4c2dcf66  sample.bin  completed  100.0%    2.9 MiB  main
    c25dc530  slow.bin    running    11.1%     2.9 MiB  main
    ```

`-o json` (or `-o yaml`) prints the API's own JSON; see [`dlm task list`](../reference/cli.md#dlm-task-list).

### Pause and resume

=== "curl"

    ```sh
    curl -X POST -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
      -d '{"ids":["01a2656d-a0d2-73e8-a30a-074bc25dc530"]}' http://127.0.0.1:17171/v1/tasks/pause
    curl -X POST -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
      -d '{"ids":["01a2656d-a0d2-73e8-a30a-074bc25dc530"]}' http://127.0.0.1:17171/v1/tasks/resume
    ```

=== "CLI"

    ```sh
    dlm task pause TASK_ID
    dlm task resume TASK_ID
    ```

    ```text
    ID                                    RESULT  STATUS  ERROR
    01a2656d-a0d2-73e8-a30a-074bc25dc530  ok      paused
    ```

Instead of `ids` you can send a `filter` object to act on every matching task. `resume` also restarts failed tasks.

### Create a queue

=== "curl"

    ```sh
    curl -X POST -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
      -d '{"name":"nightly","settings":{"maxConcurrentDownloads":1,"speedLimit":500000}}' \
      http://127.0.0.1:17171/v1/queues
    ```

    ```json
    {
      "id": "01a2656d-df06-797d-9141-245b62439e79",
      "name": "nightly",
      "isDefault": false,
      "position": 2,
      "state": "running",
      "settings": {"maxConcurrentDownloads": 1, "speedLimit": 500000},
      "createdAt": "2026-12-11T14:07:09.062623Z",
      "updatedAt": "2026-12-11T14:07:09.062623Z"
    }
    ```

=== "CLI"

    ```sh
    dlm queue add fast --max-concurrent 2 --speed-limit 1MB
    ```

    ```text
    ID                                    NAME  STATE    POSITION  MAX CONCURRENT
    01a2656d-deee-7dde-aa1b-b37f54a1235f  fast  running  1         2
    ```

`1MB` is 1 000 000 bytes per second (`KB`, `MB`, `GB` are decimal; `K`, `M`, `G`, `KiB`, `MiB`, `GiB` are binary). `GET /v1/queues` also answers `counts`: for each queue ID, the number of tasks per status. See [`dlm queue add`](../reference/cli.md#dlm-queue-add).

### Read and change settings

The global settings layer holds only what you changed; everything else inherits the built-in defaults. See [Settings and limits](daemon/settings-and-limits.md) and the [settings table](../reference/configuration.md#settings-layers).

=== "CLI"

    ```sh
    dlm settings set maxConnections=8 retry.maxAttempts=10
    dlm settings get
    ```

    ```text
    PATH            VALUE
    maxConnections  8
    retry           {"maxAttempts":10}
    ```

=== "curl"

    ```sh
    # Read, and keep the ETag header
    curl -si -H "Authorization: Bearer $TOKEN" http://127.0.0.1:17171/v1/settings
    # Change two things, remove one, only if nobody changed the settings meanwhile
    curl -X PATCH -H "Authorization: Bearer $TOKEN" \
      -H 'Content-Type: application/merge-patch+json' -H 'If-Match: "de85432567e2b942e6c98c26"' \
      -d '{"maxConnections":4,"retry":{"maxAttempts":null}}' http://127.0.0.1:17171/v1/settings
    ```

    The answer is the new global layer: `{"maxConnections":4}`. With a stale `If-Match` you get `412` and code `settings.changed`.

### Create a webhook

=== "CLI"

    ```sh
    dlm webhook add https://example.com/hook --event task.status --event task.created --secret s3cret
    dlm webhook test WEBHOOK_ID
    dlm webhook deliveries WEBHOOK_ID
    ```

    ```text
    ID                                    URL                          EVENTS                    ENABLED  SIGNED
    01a2656e-3801-762a-9ead-fcc22e5b51c6  http://127.0.0.1:29119/hook  task.status,task.created  true     true

    delivered

    TIME      EVENT         ATTEMPT  STATUS  TOOK  RESULT
    20:07:45  webhook.test  1        204     2ms   ok
    20:07:35  task.status   1        204     1ms   ok
    ```

    (The listing is from a test receiver on localhost.)

=== "curl"

    ```sh
    curl -X POST -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
      -d '{"url":"https://example.com/hook","events":["queue.completed"],"secret":"s3cret"}' \
      http://127.0.0.1:17171/v1/webhooks
    ```

The delivery format and signature are described in [Events](../reference/events.md#webhooks).

## Following events (SSE)

`GET /v1/events` streams server-sent events, so a client sees changes the moment they happen instead of polling. Filters: `types` (comma-separated), `taskId`, `queueId`. Reconnecting with `Last-Event-ID` replays what you missed. The framing, every event type and its payload are in [Events](../reference/events.md).

```sh
curl -N -H "Authorization: Bearer $TOKEN" 'http://127.0.0.1:17171/v1/events?types=task.status'
```

```text
id: 470ea1248b1f-124
event: task.status
data: {"id":124,"type":"task.status","time":"2026-12-11T14:07:29.861689Z","taskId":"01a2656d-a0d2-73e8-a30a-074bc25dc530","queueId":"main","data":{"from":"running","to":"postprocessing"}}
```

The CLI equivalent is `dlm watch` ([reference](../reference/cli.md#dlm-watch)).

A browser's `EventSource` cannot send an `Authorization` header. A web page served by the daemon uses its session cookie; any other client should use `fetch` or an HTTP library as in the examples below.

## CORS and origin rules

Clients that are not browsers (the CLI, scripts, the desktop app) send no `Origin` header and are not affected. For requests that carry one:

- Only origins listed in `server.allowed_origins` get CORS headers. Each entry is a full origin such as `chrome-extension://EXTENSION_ID` or `https://app.example.com`; there is no wildcard. A preflight (`OPTIONS`) from any other origin is refused with `403` (`origin not allowed`).
- Allowed methods are `GET, POST, PUT, PATCH, DELETE`; allowed request headers are `Authorization, Content-Type, If-Match, Last-Event-ID`; readable response headers are `ETag, Location, Retry-After, WWW-Authenticate`. Preflight answers are cacheable for 10 minutes.
- A state-changing request (`POST`, `PUT`, `PATCH`, `DELETE`) from a browser page of another, unlisted origin is rejected with `403 cross-origin request rejected`, even with a valid token. This protects a signed-in browser from other sites.

```text
HTTP/1.1 403 Forbidden
{"type":"urn:dlm:problem:forbidden","title":"Forbidden","status":403,"detail":"cross-origin request rejected","code":"forbidden"}
```

Add an origin with `dlm config set server.allowed_origins https://app.example.com` and restart the daemon. (The paired extension's origin is built in only for the native-host check, not for CORS.)

## Rate limiting

There is no general rate limit for admin and read tokens. Two limits exist:

- **Extension tokens** are limited per token: 10 writes per second (burst 30) and 50 reads per second (burst 100), where a write is anything but `GET` or `HEAD`. Over the limit the answer is `429`, code `rate_limited`, with a `Retry-After` header in seconds. Capture and batch sizes are capped too (`capture.too_large`, `batch.too_large`: 200 tasks per batch for an extension, 10 000 for other tokens).
- **Web sign-in** is throttled as described above (`auth.too_many_attempts`).

Separately, the daemon limits how many requests all downloads together make to one host; that is about downloads, not about the API. See [Settings and limits](daemon/settings-and-limits.md).

## The OpenAPI document and the interactive page

A running daemon serves, without a token:

| Path | What |
|---|---|
| `/openapi.json` | The OpenAPI 3.1 document. |
| `/openapi.yaml` | The same as YAML. |
| `/openapi-3.0.json` | A 3.0.3 downgrade, for generators that do not read 3.1. |
| `/docs` | An interactive reference. Its page loads its viewer script and style from `unpkg.com`, so the browser needs internet access. |
| `/schemas/NAME.json` | The JSON Schema of each body. |

`dlm openapi` prints the document, and `dlm openapi --oas 3.0` the 3.0 version. Both are also attached to each release. The same document is rendered in this site as [API operations](../reference/api.md). The MCP endpoint `/mcp` is described in [MCP and agents](daemon/mcp-and-agents.md).

## Client examples

Both programs below were run against a daemon started in isolation. They read the token from a file, resolve and create a download, poll until it ends, follow the event stream, and show an error. Set `DLM_TOKEN_FILE` to the token file path and `DLM_TEST_URL` to a link; `DLM_URL` defaults to `http://127.0.0.1:17171`.

### Python (httpx)

Install with `pip install httpx`.

```python
"""Add a download with the DLM REST API and follow it."""
import json
import os
import time
from pathlib import Path

import httpx

BASE = os.environ.get("DLM_URL", "http://127.0.0.1:17171")
TOKEN = Path(os.environ["DLM_TOKEN_FILE"]).read_text().strip()

client = httpx.Client(base_url=BASE, headers={"Authorization": f"Bearer {TOKEN}"}, timeout=30)


def call(method: str, path: str, **kwargs):
    """Call the API; raise with the problem's code and detail on an error."""
    r = client.request(method, path, **kwargs)
    if r.is_error:
        problem = r.json()  # application/problem+json
        raise RuntimeError(f"{r.status_code} {problem.get('code')}: {problem.get('detail')}")
    return r.json() if r.content else None


# 1. Look at the link first (nothing is created yet).
found = call("POST", "/v1/resolve", json={"url": os.environ["DLM_TEST_URL"]})
print("resolved:", found["name"], found["resource"]["size"], "bytes via", found["engine"])

# 2. Create the task from that probe.
task = call("POST", "/v1/tasks", json={"resolveId": found["resolveId"], "allowDuplicate": True})
print("created:", task["id"], task["status"])

# 3. Poll until it ends (events are better, see below).
while task["status"] not in ("completed", "error"):
    time.sleep(0.5)
    task = call("GET", f"/v1/tasks/{task['id']}")
print("finished:", task["status"], task["downloaded"], "bytes")

# 4. Follow events: read the SSE stream.
with client.stream("GET", "/v1/events", params={"types": "task.created,task.status"},
                   timeout=httpx.Timeout(5, read=None)) as stream:
    call("POST", "/v1/tasks", json={"url": os.environ["DLM_TEST_URL"], "allowDuplicate": True})
    event = None
    for line in stream.iter_lines():
        if line.startswith("event: "):
            event = line.removeprefix("event: ")
        elif line.startswith("data: "):
            data = json.loads(line.removeprefix("data: "))
            print("event:", event, data["data"].get("to", data["data"].get("status")))
            if data["data"].get("to") == "completed":
                break

# 5. An error looks like this.
try:
    call("GET", "/v1/tasks/does-not-exist")
except RuntimeError as err:
    print("error:", err)
```

Output:

```text
resolved: hello.txt 15 bytes via http
created: 01a2656f-5fd9-7a7b-a5e6-224ee1654b95 queued
finished: completed 15 bytes
event: task.created queued
event: task.status running
event: task.status postprocessing
event: task.status completed
error: 404 task.not_found: service: get task: domain: task "does-not-exist" not found
```

### JavaScript (fetch)

Node.js 18 or later, or any runtime with `fetch`. Save it as `dlm_client.mjs`.

```js
import { readFile } from "node:fs/promises";

const BASE = process.env.DLM_URL ?? "http://127.0.0.1:17171";
const TOKEN = (await readFile(process.env.DLM_TOKEN_FILE, "utf8")).trim();

async function call(method, path, body) {
  const res = await fetch(BASE + path, {
    method,
    headers: { Authorization: `Bearer ${TOKEN}`, ...(body ? { "Content-Type": "application/json" } : {}) },
    body: body ? JSON.stringify(body) : undefined,
  });
  const text = await res.text();
  if (!res.ok) {
    const problem = JSON.parse(text); // application/problem+json
    throw new Error(`${res.status} ${problem.code}: ${problem.detail}`);
  }
  return text ? JSON.parse(text) : null;
}

// 1. Look at the link first, 2. create from the probe.
const found = await call("POST", "/v1/resolve", { url: process.env.DLM_TEST_URL });
let task = await call("POST", "/v1/tasks", { resolveId: found.resolveId, allowDuplicate: true });
console.log("created:", task.id, task.status);

// 3. Poll until it ends.
while (!["completed", "error"].includes(task.status)) {
  await new Promise((r) => setTimeout(r, 500));
  task = await call("GET", `/v1/tasks/${task.id}`);
}
console.log("finished:", task.status, task.downloaded, "bytes");

// 4. Follow events. fetch streams the body; EventSource cannot send the Authorization header.
const abort = new AbortController();
const stream = await fetch(`${BASE}/v1/events?types=task.created,task.status`, {
  headers: { Authorization: `Bearer ${TOKEN}` },
  signal: abort.signal,
});
await call("POST", "/v1/tasks", { url: process.env.DLM_TEST_URL, allowDuplicate: true });
const decoder = new TextDecoder();
let buffer = "";
outer: for await (const chunk of stream.body) {
  buffer += decoder.decode(chunk, { stream: true });
  let end;
  while ((end = buffer.indexOf("\n\n")) >= 0) {
    const block = buffer.slice(0, end);
    buffer = buffer.slice(end + 2);
    const event = /^event: (.*)$/m.exec(block)?.[1];
    const data = /^data: (.*)$/m.exec(block)?.[1];
    if (!event || !data) continue; // a ": ping" comment
    const e = JSON.parse(data);
    console.log("event:", event, e.data.to ?? e.data.status);
    if (e.data.to === "completed") break outer;
  }
}
abort.abort();
```

It prints the same lines as the Python version.

## See also

- [API operations](../reference/api.md): every operation, field and schema.
- [Events](../reference/events.md): event types, SSE framing, webhook delivery.
- [Errors](../reference/errors.md): every error code and CLI exit codes.
- [CLI guide](command-line.md) and [CLI reference](../reference/cli.md).
- [Security](../concepts/security.md) and [Hardening](hardening.md) before you expose the API beyond one machine.
