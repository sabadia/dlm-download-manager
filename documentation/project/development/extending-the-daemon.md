# Extending the daemon

This page lists the extension points of the Go daemon, what to implement for each, where to register it, and which tests will tell you that you forgot something.

The daemon's own `docs/ARCHITECTURE.md` summarises the same table:

| To add | Implement | Register in |
|---|---|---|
| A protocol | `engine.Engine` (`Match`, `Resolve`, `NewDownload`) | `daemon.Run`, in front of `httpx` |
| A link-refresh strategy | `refresh.Strategy` | `daemon.NewServices` |
| A post action | `postproc.Action` | `postproc.Default` and `settings.postActionParams` |
| A site, without Go | a JavaScript plugin | `dlm plugin install` |
| An API operation | a huma operation and a CLI command annotated with its operation id | `api`, `cli` |

Before you start, read [The daemon](daemon.md) for the layering rules, and run the checks in [Building and testing](building-and-testing.md).

## Add a protocol engine

An engine resolves and downloads sources of one protocol family. The contract is in `internal/engine/engine.go`.

```go
type Engine interface {
	Name() string                                          // stable id stored on tasks, e.g. "http"
	Match(src domain.Source) bool                          // can this engine take the source?
	Resolve(ctx context.Context, req Request) (*Probe, error)
	NewDownload(spec Spec) (Download, error)               // must not do I/O
}
```

A `Download` has `Run(ctx) error` and `Progress() Progress`. `Run` returns nil when the download completes, an error (ideally an `*engine.Error`) when it fails, and `ctx.Err()` when the context is cancelled, which is how pause works. A `Download` is not reusable: to resume, build a new one from a `Spec` that carries the saved `Segments` and `EngineState`.

Steps:

1. **Create `internal/engine/<name>/`** with an `engine.go` and a `doc.go`. Take `engine.Env` (logger, clock, HTTP clients) in the constructor. Do not use package-level state.
2. **Choose a stable `Name()`.** It is stored on tasks, and the runner uses it to resume a task with the engine that started it (`Registry.Get`). Names must be unique and non-empty or `engine.NewRegistry` fails at start-up.
3. **Write `Match` narrowly.** The registry asks engines in order and the first match wins.
4. **Classify errors.** Return `engine.Transient(code, err)`, `engine.Fatal(code, err)` or `engine.LinkExpired(err)` from `internal/engine/errors.go` so the runner knows whether to retry with backoff, fail, or start link refresh. Anything unclassified counts as fatal.
5. **Report durable state through the `Checkpointer`** in the `Spec`: downloaded bytes, size, segments, opaque `EngineState`, and any source updates such as a redirect URL. Write a final checkpoint before `Run` returns. Engines never persist anything themselves.
6. **Register it in `daemon.Run`** (`internal/daemon/daemon.go`), in the `list` of engines. Order matters: specific engines come before generic ones, and `httpx` is last because it matches every `http(s)` URL. The current order is `browserx`, `hls`, `dash`, `ftp`, `bt` and `ed2k` (each only when enabled in configuration), `ytdlp`, then `httpx`.
7. **If it needs boot configuration**, add fields to `internal/config` (koanf tags, environment variable `DLM_<SECTION>_<KEY>`), and a test in `internal/config`.
8. **If a client needs to see the engine name**, it is already listed through `engines.Names()` in the system information; no API change is needed.

Optional interfaces let an engine describe more: `Inspectable` and `Describer` (swarm details, used by torrents) and `SeedStopper` (stop seeding).

Test with a local `httptest`-style server or an in-memory fake; tests must be hermetic. Engines that need an external program (ffmpeg for HLS and DASH) have tests that run against the real one in CI on Linux.

## Add a link-refresh strategy

A strategy obtains a new link for a task whose link expired. The interface is in `internal/refresh/strategy.go`:

```go
type Strategy interface {
	Name() settings.RefreshStrategy
	Refresh(ctx context.Context, req Request) (Candidate, error)
}
```

`Refresh` returns a `Candidate` (a new `Source`, optionally with an open `Probe`), `refresh.ErrNotApplicable` when the strategy cannot work for this task (the chain records a skip and moves on), or an error. The service then probes the candidate and compares its fingerprint with what was downloaded, according to `refresh.onMismatch`, before it resumes the existing segments.

Steps:

1. **Add a constant** for the strategy name in `internal/settings/settings.go`. The existing ones are `origin-redirect`, `page-reload`, `extension-capture`, `plugin` and `manual`.
2. **Add it to the list of known strategies** in `internal/settings/validate.go` (the `known` slice under `refresh.strategies`), otherwise validation rejects it. A duplicate is also rejected.
3. **Implement `refresh.Strategy`** in `internal/refresh/`. Do not modify the task in the request: it is a snapshot.
4. **Register it in `daemon.Run`** by passing it as an extra argument to `NewServices` (today `refresh.PageReload{...}` and `refresh.Plugin{...}` are passed there; `OriginRedirect` is always added). A strategy named in settings but not registered is skipped with a history entry ("strategy is not available").
5. **Add tests** next to the strategy, and in `internal/service/refresh_test.go` if the chain behaviour changes.

`extension-capture` and `manual` are not `Strategy` implementations. They wait for something outside the daemon, so the service handles them itself by parking the task in `awaiting_link`. A new strategy that also has to wait would need the same special handling in `runChain` in `internal/service/refresh.go`.

Keep [Link refresh](../../guides/daemon/link-refresh.md) in step if the behaviour users see changes.

## Add a post action

A post action runs after a download completes. The interface is in `internal/postproc/actions.go`:

```go
type Action interface {
	Run(ctx context.Context, j *Job, params map[string]string) error
}
```

The pipeline runs actions in order. A failing action does not fail the task and does not stop the next one: the failure is logged and added as a note with `j.Note`. The one exception is an `*InfectedError`, which fails the task (this is how `av-scan` works).

Steps:

1. **Add a constant** such as `PostActionMyThing = "my-thing"` in `internal/settings/settings.go`, with a comment that lists its parameters.
2. **Add its parameters** to the `postActionParams` map in the same file. Validation rejects any parameter not listed there, and checks `delete` is `"true"` or `"false"`, that `dir` is not empty, and, for `command` and `av-scan`, that `cmd` is an absolute path.
3. **Implement `postproc.Action`** in `internal/postproc/`.
4. **Register it in `postproc.Default`** (`internal/postproc/postproc.go`), in the map of kinds.
5. **Test it** in `internal/postproc` with files from `t.TempDir()`.

Programs are executed directly, never through a shell. If your action runs one, follow `command.go`. See [Categories and post-processing](../../guides/daemon/categories-and-post-processing.md) for the user's view.

## Add an API operation and its CLI command

Every REST operation must have a CLI command. This is enforced by a test, not by convention.

### The rule

`TestCLIParity` (`internal/cli/parity_test.go`) builds a server, lists every OpenAPI operation id, walks the cobra command tree for commands whose `Annotations["operationId"]` names an operation, and fails in two cases:

- an API operation has no command annotated with its id ("API operations without a CLI command"), and
- a command is annotated with an operation id that does not exist.

A command may name several operations (comma-separated).

### Steps

1. **Write the service method** in `internal/service` first. REST and MCP both call services, so the logic lives there.
2. **Register the operation** in a file under `internal/api`, with `api.Register` (bearer token required) or `api.RegisterPublic` (no token; use sparingly). Do not call `huma.Register` directly. The helper panics at start-up if:
    - the `OperationID` is not kebab-case (`^[a-z][a-z0-9]*(-[a-z0-9]+)*$`),
    - there is no tag,
    - the path does not start with `/v1/`, or
    - the id is already used.
3. **Call the registration** from the server set-up (`s.registerWebhooks()` in `internal/api/server.go` is the pattern).
4. **Describe it well.** The `Summary`, `Description`, field `doc:"..."` tags and `Errors` end up in the OpenAPI document and the [API reference](../../reference/api.md).
5. **Add a method to `internal/client`** (a typed call such as `GetWebhook`), then a cobra command in `internal/cli` that uses it:

    ```go
    func (a *app) newWebhookGetCommand() *cobra.Command {
        return &cobra.Command{
            Use:         "get ID",
            Short:       "Show a webhook",
            Args:        cobra.ExactArgs(1),
            Annotations: map[string]string{annotationOperationID: "get-webhook"},
            RunE: func(cmd *cobra.Command, args []string) error {
                c, err := a.newClient(cmd, client.DefaultTimeout)
                // ... call c.GetWebhook, print the result
            },
        }
    }
    ```

6. **Regenerate the generated documents:** `make docs`. This rewrites `docs/CLI.md`, `docs/openapi.json` and `docs/openapi-3.0.json`. A test fails when they are stale.
7. **Run the parity test and the package tests:** `go test ./internal/cli ./internal/api`.
8. **If you changed commands, operations, settings or events**, also run `python3 skills/dlm/scripts/maintain_skills.py generate` as the daemon's `AGENTS.md` asks.
9. **Tell the other repositories** if clients should use it: the app and the extension update their pinned copy of the OpenAPI document and regenerate their clients (see [Architecture](../../concepts/architecture.md#contracts-between-the-repositories)).

### Events

Events have their own guard. `internal/events/catalogue_test.go` fails when a `Type*` constant in `event.go` is missing from `events.Catalogue()`, or the catalogue lists one that does not exist. Every entry needs a payload type and a description. See [Events](../../reference/events.md).

## Add a site without writing Go

Sites that the built-in engines cannot handle are best served by a JavaScript plugin, which runs in a sandbox inside the daemon and needs no rebuild. Writing one is covered in [Plugins](../../guides/daemon/plugins.md).

## Next steps

- [The daemon](daemon.md) for the architecture and conventions.
- [Contributing](../contributing.md) for the pull-request workflow, including the intentline record.
- [Reference: CLI](../../reference/cli.md) and [API operations](../../reference/api.md) to see what the generated output looks like.
