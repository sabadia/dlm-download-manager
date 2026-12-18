# Access and scopes

The daemon has no user accounts. Whoever presents a valid **token** (a secret string), or a web sign-in, may
use it according to the token's **scope**.

## Who can sign in

| Credential | Scope | How it is made |
|---|---|---|
| Primary token | `admin` | Written to the `token` file in the config directory on first start. The `dlm` command line reads it by itself. Replace it with `dlm token rotate`. |
| Named token | `admin` or `read` | `dlm token add NAME --scope read` (the value is shown once) |
| Extension token | `extension` | Issued when you allow a browser extension's [pairing request](../guides/extension/pairing.md) |
| Web sign-in | `admin`, with the exceptions below | A user name and password set with `dlm web password set`; the browser holds a session cookie. Without a password, the web UI is open only to a browser on the daemon's own machine. |

Send a token as `Authorization: Bearer <token>`. A token never expires; revoke it with `dlm token rm ID`.
A web session ends after 7 days without use, or 30 days after it started.

Every path under `/v1` needs a credential except `GET /v1/health` and the three web sign-in operations
(`GET /v1/auth/session`, `POST /v1/auth/login`, `POST /v1/auth/logout`). `/openapi.json`, `/schemas/` and
`/docs` are open too.

## What each scope may do

| | `admin` | `read` | `extension` |
|---|---|---|---|
| Read tasks, queues, settings, statistics, events | yes | yes (secrets hidden) | only the routes below |
| Change anything | yes | no (`auth.read_only`) | only the routes below |
| Download the finished files (`/v1/tasks/{id}/content`) | yes | no | no |
| Export cookies, manage tokens, use MCP | yes | no | no |

A `read` token may send only `GET` and `HEAD` requests, and not to `/v1/cookies/export`, `/v1/auth/tokens`,
`/v1/tasks/{id}/content` or `/mcp`. Captured request headers and bodies are hidden from scopes other than `admin` in tasks and events, and proxy
passwords and custom headers are hidden in the global settings and a task's effective settings. Queue settings and
a task's own overrides are not masked, so keep secrets out of them.

## Extension tokens

An extension token may call only these operations; anything else answers `403 auth.extension_scope`.

| Method | Path |
|---|---|
| GET | `/v1/auth/whoami`, `/v1/system/info`, `/v1/events`, `/v1/limits` |
| POST, DELETE | `/v1/limits/override` |
| GET | `/v1/queues`, `/v1/queues/{id}` |
| GET | `/v1/categories`, `/v1/categories/match` |
| GET | `/v1/tasks`, `/v1/tasks/{id}`, `/v1/tasks/{id}/segments`, `/v1/tasks/{id}/refresh/history` |
| POST | `/v1/tasks`, `/v1/tasks/batch`, `/v1/tasks/expand`, `/v1/tasks/torrent` |
| POST | `/v1/tasks/pause`, `/v1/tasks/resume`, `/v1/tasks/move` |
| POST | `/v1/tasks/{id}/refresh`, `/v1/tasks/{id}/refresh/await` |
| POST | `/v1/capture`, `/v1/resolve`, `/v1/resolve/batch`, `/v1/browser/resolve` |
| POST | `/v1/browser/results/{id}/candidates/{index}/download` |
| POST | `/v1/cookies/import` |

It is also held to more rules when it adds downloads:

- only limits, retries, the checksum, link refresh, auto-categorising and seeding rules may be set on a task,
- the download folder must be inside the default or global download folder, or `server.fs_roots`,
- links to the daemon's own machine (loopback, link-local, unspecified addresses) are refused,
- and its requests are [rate limited](limits.md#extension-tokens).

## Actions that need a token rather than a browser session

A web session is `admin`, but it cannot create, rotate or revoke API tokens, or remove the web password
(`auth.token_required`), and changing the password needs the current one.

## Machine-local actions

Pairing and installing the browser's native host work only from the machine the daemon runs on
(`pairing.local_only`, `native_host.local_only`).
