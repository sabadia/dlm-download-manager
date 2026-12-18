# The daemon

This page is a map of the Go code in `dlm-server`: how the packages are layered, how the daemon starts, what happens to a download, and the coding rules contributors follow.

The daemon, the CLI and the MCP server are one binary built from `cmd/dlm`. `dlm serve` runs the daemon; every other command is a client of a running daemon.

## Package map

Everything is under `internal/`.

| Layer | Packages | Job |
|---|---|---|
| Core, pure | `domain`, `settings` | Entities (task, queue, source, category, segment), the task status machine, typed errors, the layered settings model. No I/O. |
| Use-cases | `service` | `TaskService`, `QueueService`, `SettingsService`, `CaptureService`, `RefreshService`, the `Runner` that executes one task, and more. |
| Run the work | `scheduler`, `refresh`, `postproc`, `plugin`, `webhook`, `transfer` | Admission and queue gates, link-refresh strategies, post-download steps, the JavaScript plugin runtime, webhook delivery, traffic metering. |
| Protocols | `engine` and `engine/*` | The `Engine` contract and registry, plus `httpx`, `hls`, `dash`, `ftp`, `bt`, `ed2k`, `ytdlp`, `browserx`, and shared `retry` and `segmented` helpers. |
| Tools | `netclient`, `ratelimit`, `cookies`, `browser`, `ffmpeg`, `ytdlp` | HTTP clients (with optional TLS impersonation), rate limiters, the cookie store, the headless browser, ffmpeg and yt-dlp locators. |
| Persistence | `storage`, `storage/sqlite` | Repository interfaces and the SQLite adapter (goose migrations, sqlc queries). |
| Adapters | `api`, `mcp`, `cli`, `client`, `nativehost`, `webui` | REST and SSE (huma on `net/http`), MCP, the cobra CLI and its typed REST client, the Native Messaging host, the web UI host. |
| Security helpers | `auth`, `webauth`, `tlsinit`, `hostgate` | Tokens, pairings and sessions; the web password; TLS set-up; host checks. |
| Plumbing | `config`, `logging`, `events`, `instance`, `platform`, `callctx`, `portable`, `fsbrowse`, `urlpattern` | Boot configuration, logging, the event bus, the instance lock, OS-specific code, call context. |
| Composition root | `daemon` | Wires everything and runs it. The only package that may import everything. |

## Layering

The rule, from the daemon's `docs/CONVENTIONS.md`:

- `domain` and `settings` are pure and import nothing from the other layers.
- `service` depends on them and talks to storage and engines through interfaces.
- Adapters (`api`, `cli`, `mcp`, `storage`, `engine/*`) sit at the edge and "never import each other", with two named exceptions: `cli` may import `client` (it is a typed REST client) and `nativehost` (the shim run by `dlm native-host`, which depends on nothing but `platform`).
- `daemon` is the only composition root. `cli` may import `daemon` (for `dlm serve`) and no other server-side package. Tests are exempt.
- No package-level mutable state and no `init()` side effects. Dependencies go through constructors (`NewX(deps...)`).
- OS-specific code lives only in `internal/platform`, behind build tags. All builds are `CGO_ENABLED=0`.

!!! warning "Not enforced by a linter in the daemon"
    The Flutter app has a dependency linter (`dart run dlm_tools:check_imports`, see [The desktop app](app.md)). The daemon does not. Its `.golangci.yml` enables linters such as `errorlint`, `gosec`, `wrapcheck`, `noctx` and `contextcheck`, but no import-boundary rule, and nothing else in CI checks the direction of imports. The layering is kept by review, and the imports in the tree do not match the rule in every place (for example, `service` imports the `httpx` and `browserx` engine packages, and `api` imports `engine` and `storage`). Treat the rule as the direction to move in, and do not add new violations.

## How the daemon starts

`daemon.Run` in `internal/daemon/daemon.go` does the following, in order:

1. Creates the directories and takes the instance lock (`instance.Acquire`).
2. Starts logging, loads or creates the API token, opens SQLite and applies migrations.
3. Marks tasks that were interrupted by a crash (`service.RecoverInterrupted`).
4. Builds the event bus, the cookie store and cipher, the HTTP clients and the headless-browser manager.
5. Builds the engine list **in selection order**: `browserx`, `hls`, `dash`, `ftp`, then `bt` (if `torrent.enabled`), `ed2k` (if `ed2k.enabled`), `ytdlp`, and `httpx` last, because it matches every `http(s)` URL.
6. Builds the rate-limit manager, the runner, the scheduler, the plugin manager, the services, webhooks, tokens, pairings and sessions.
7. Builds the HTTP server (`BuildServer`), listens, and writes `runtime.json`.
8. Starts the long-running components in an `errgroup`: the event bus, resolve-cache and cookie sweeps, pairing expiry, link-refresh sweep, housekeeping, auto-retry, the browser resolver, webhooks, plugins, the scheduler, and the HTTP server.

On shutdown the scheduler re-queues its running tasks and waits for them, the server stops, the bus closes, and the store closes last.

## Life of a download

Follow it in the code with the package names in brackets.

1. **Resolve** (`POST /v1/resolve`, optional) [`engine`]. The registry asks each engine in order whether it `Match`es the source and uses the first that does. The engine probes the link and returns a resource. For HTTP the probe response stays open, so a one-time link still works when the download starts.
2. **Create** [`service`]. The task is stored in a queue (default `main`) with its `Source`: the link plus everything needed to get it again (original URL, page URL, referrer, headers, mirrors, fingerprint). The scheduler is woken.
3. **Schedule** [`scheduler`]. Each queue has its own slot count and a global cap spans queues. Order is priority, then position. Time windows, quotas and speed profiles gate admission.
4. **Run** [`service.Runner`]. It computes the effective settings, asks the engine for a `Download`, and runs it with a limiter chained task, queue, global. Progress goes to the event bus, coalesced. Resume state is checkpointed periodically and on exit.
5. **Errors** [`engine`, `service`, `refresh`]. Engines classify failures as transient, fatal or link-expired. Transient ones are retried with bounded backoff. A link-expired failure starts link refresh (see [Extending the daemon](extending-the-daemon.md#add-a-link-refresh-strategy)).
6. **Post-process** [`postproc`]. Checksum verification, then the configured post actions, then the file is sorted into its category folder.
7. **Notify** [`events`]. Every transition is an event. Webhooks, plugin hooks, SSE clients and MCP waiters are subscribers.

### The task status machine

`internal/domain/status.go` holds the only transition table. `Task.TransitionTo` is the one way to change a status, and a per-task lock serialises read-modify-write cycles.

```mermaid
stateDiagram-v2
  [*] --> queued
  queued --> running
  queued --> paused
  queued --> error
  running --> queued
  running --> paused
  running --> awaiting_link
  running --> refreshing
  running --> postprocessing
  running --> error
  refreshing --> running
  refreshing --> queued
  refreshing --> awaiting_link
  refreshing --> paused
  refreshing --> error
  awaiting_link --> refreshing
  awaiting_link --> queued
  awaiting_link --> paused
  awaiting_link --> error
  postprocessing --> completed
  postprocessing --> queued
  postprocessing --> error
  paused --> queued
  error --> queued
  error --> paused
  error --> awaiting_link
  completed --> queued
```

Statuses are lower-case strings in JSON and storage: `queued`, `running`, `paused`, `awaiting_link`, `refreshing`, `postprocessing`, `completed`, `error`. Tasks in `running`, `refreshing` and `postprocessing` hold a scheduler slot. Only `completed` is terminal, and even it can go back to `queued` (a restart).

## Settings

One `Settings` struct with `Optional[T]` fields is used at every level. Resolution picks the nearest layer that sets a value (defaults, then global, then queue, then task) and records which layer did, which is how `dlm task settings` can explain itself. Absent and `null` both mean "unset, inherit". Some fields only make sense at some levels, and validation (`internal/settings/validate.go`) rejects the rest. Rate limits nest instead of overriding.

## Storage

SQLite through the pure-Go `modernc.org/sqlite` driver in WAL mode. Migrations are goose files in `internal/storage/sqlite/migrations`, embedded in the binary. Queries are written in `queries/` and compiled by sqlc (`go generate` runs `sqlc generate`; CI runs `sqlc diff` to prove the generated code is current). Timestamps are UTC milliseconds. `source`, `resource` and settings are JSON columns.

## Conventions

From `docs/CONVENTIONS.md`:

- **Errors** wrap with context: `fmt.Errorf("storage: get task %q: %w", id, err)`. Messages start with the package name, lower-case, no trailing punctuation. Branch on sentinel or typed errors from `internal/domain` with `errors.Is` or `errors.As`, never on strings. Never `panic` for runtime errors.
- **Context and goroutines.** `ctx` is the first parameter of anything that does I/O. Every goroutine has an owner that can stop it and wait for it (`errgroup` or `sync.WaitGroup`). Long-running components expose `Run(ctx) error` or a `Start`/`Close` pair.
- **Logging** uses `log/slog` only, injected as `*slog.Logger`, with structured attributes. Never log secrets.
- **Time.** Code that depends on time takes a clock (`func() time.Time` or a small interface). Store UTC.
- **JSON** field names are `camelCase`; enums are lower-case strings.
- **Tests** use the standard `testing` package, table-driven, with `go-cmp` allowed for diffs and no other assertion library. They must be hermetic: no network beyond `httptest`, temp directories from `t.TempDir()`, configuration injected (never the real user directories). `go test -race ./...` must pass. Never hard-code Unix absolute paths where an absolute path is required. On Apple silicon, run numeric code also under `GOARCH=amd64`, because float-to-int overflow behaves differently.
- **Dependencies.** Check the latest version, the licence (Apache-2.0 compatible) and the current docs before adding one.

## Generated files

`docs/CLI.md`, `docs/openapi.json` and `docs/openapi-3.0.json` are generated by `make docs` and a test fails when they are stale. The Agent Skills under `skills/` are kept in step by `python3 skills/dlm/scripts/maintain_skills.py generate` (the daemon's `AGENTS.md` asks contributors to run it after changing commands, API operations, settings or events; CI does not run it).

## Next steps

- [Extending the daemon](extending-the-daemon.md): adding an engine, a strategy, an action or an operation.
- [Building and testing](building-and-testing.md): the exact commands.
- [Reference: events](../../reference/events.md), [errors](../../reference/errors.md), [configuration](../../reference/configuration.md).
