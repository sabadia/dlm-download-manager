# The desktop app

This page explains how the Flutter code in the `dlm-download-manager` repository is laid out: the workspace, the packages and the rules between them, how the app starts and connects to the daemon, and how state, skins and translations work.

The same code also builds the [web version](web-build.md). The decisions behind the structure are in [ADR 001 to 004](../../adr/index.md).

## The workspace

The repository is one Dart **pub workspace**. The root `pubspec.yaml` lists every member, and `dart pub get` at the root resolves all of them together.

```text
apps/dlm_app/        the app, its platform runners (macos, windows, linux, web), test_e2e/, test_web/
apps/dlm_gallery/    every UI kit component in every skin, for development and golden tests
packages/dlm_api/    the generated REST client and the event stream reader
packages/dlm_core/   state: repositories, the entity cache, controllers, preferences, diagnostics
packages/dlm_ui_kit/ tokens, the skin interface, behaviour layer, components
packages/dlm_skin_*  macos, fluent, adwaita, breeze: one look each
packages/dlm_platform/ OS-specific code: daemon supervisor, tray, window chrome, login item, secret store
packages/dlm_l10n/   translations (ARB files) and the generated localisations class
packages/hotkey_manager_macos/  the DLM build of a macOS hotkey plugin
tools/dlm_tools/     the checks CI runs (see Building and testing)
tools/               packaging and fetch scripts
packaging/           per-OS installer material and the pinned daemon version
```

## Who may depend on whom

The rules are in `tools/import_rules.yaml` and are enforced by `dart run dlm_tools:check_imports`, which CI runs in the `analyze` job. A `dlm_*` package that is not listed in the file is an error.

| Package | May depend on |
|---|---|
| `dlm_api`, `dlm_l10n`, `dlm_platform`, `dlm_ui_kit`, `hotkey_manager_macos` | no other `dlm_*` package |
| `dlm_core` | `dlm_api` |
| `dlm_skin_macos`, `dlm_skin_fluent`, `dlm_skin_adwaita`, `dlm_skin_breeze` | `dlm_ui_kit` |
| `dlm_gallery` | `dlm_ui_kit`, `dlm_platform`, the four skins |
| `dlm_app` | `dlm_api`, `dlm_core`, `dlm_ui_kit`, `dlm_platform`, `dlm_l10n`, the four skins |

A skin may be named in only two files, the **skin registries**: `apps/dlm_app/lib/src/skin_registry.dart` and `apps/dlm_gallery/lib/skins.dart`. Features ask the registry and never import a skin. In the app, only the generated models and failures of `dlm_api` are meant to be used directly; the generated operation names are used by `dlm_core`.

Other rules from `documentation/internal/CONVENTIONS.md`:

- `lib/src/` is private to its package; export a deliberate API from `lib/<package>.dart`.
- No global mutable state and no singletons: dependencies come through Riverpod providers and are overridden in tests.
- OS-specific code lives in `dlm_platform` only. Feature and UI kit code asks `dlm_platform` or the skin.
- Every string is localised; colours, type, spacing, radii and motion come from tokens (`DlmTheme`), never literals.
- Time-dependent code takes a `Clock`. No `unawaited` futures without a reason (the `unawaited_futures` lint).
- Errors: typed failures from `dlm_api` (`ApiProblem` carries the daemon's machine `code`), mapped to localised text. Never show a raw exception, never swallow one.
- Logging goes through the app logger only, and never includes tokens, cookie values, passwords, `Authorization` headers or URLs with credentials.

## Start-up

`apps/dlm_app/lib/main.dart` runs everything inside one guarded zone (Flutter needs the binding and `runApp` in the same zone; crashes are written to the log directory). It:

1. resolves the app directories and creates the logger, with a redactor that hides the home directory and secrets;
2. opens the preferences file and the server profile store (tokens go to the operating system's secure store through `SecretTokenVault`);
3. locates the daemon executable: the `DLM_DAEMON` environment variable, then a newer downloaded engine, then the copy bundled with the app, then `dlm` on the `PATH`;
4. claims the single-instance slot, handing its arguments (a link, a torrent file, `--minimised`) to a running instance and exiting if there is one;
5. overrides the Riverpod providers that touch the machine (preferences, profiles, local daemon, window chrome, system appearance) and runs `DlmApp`.

Because everything outside the app is a provider, tests run the whole app on fakes. `documentation/project/development/app-shell.md` in the repository describes the shell in more detail, but parts of it are dated (it lists some items as not there yet); check the code before relying on it.

## The daemon supervisor and the connection

`DaemonSupervisor` (`packages/dlm_platform/lib/src/daemon/daemon_supervisor.dart`):

- runs `dlm serve --home <home> --address 127.0.0.1:0` (without `--address` if the configuration file holds one) and learns the real port from `runtime.json`;
- adopts a daemon that already runs for the same home, instead of fighting it;
- restarts it after a crash with growing pauses and gives up after repeated crashes, reporting the exit code and last lines of output (no secrets);
- replaces a running daemon of another version than the one the app ships;
- stops it gracefully through the API, or leaves it running.

`ConnectionController` (`apps/dlm_app/lib/src/connection/connection_controller.dart`) is the only place that talks to the supervisor and the connector. For the local profile it starts or adopts the daemon and connects with the address and token the daemon wrote. For a remote profile it uses the stored token and pinned certificate. The result is a sealed `ConnectionStatus`: connecting, ready, needs trust, incompatible, token rejected, or failed. `ConnectionGate` shows the app only when ready and a state screen otherwise. The task store is recreated per connection so nothing from another daemon survives a reconnect.

## State: Riverpod and a normalised cache

From ADR 002:

- **Riverpod**, with providers written by hand (no code generation), live in `dlm_core`. Widgets use `ref.watch(...select(...))` so a progress tick rebuilds one row, not a list.
- `EntityStore<T>` in `dlm_core` is a normalised cache (id to entity). `SyncEngine` patches it from the daemon's events and from command results. List views hold ordered id windows (the downloads list pages in 100 rows at a time) and re-fetch when a `reset` event arrives. Progress events are coalesced to one frame.
- **Writes** go through repositories. Controllers apply the change optimistically and roll back with a localised error if the daemon refuses, using the problem `code`.
- **Models** are the transport models generated into `dlm_api`; `dlm_core` maps them to immutable entities where needed. Unions (events, status, errors) are Dart 3 `sealed` classes so `switch` is exhaustive.
- **Routing** is `go_router` with one shell route. Routes are addressable (`/downloads/<filter>`, `/queues/<id>`), so deep links and the command palette share one table.
- **Persistence.** UI preferences are a small typed store, secrets are only in the secure store, and everything else is fetched from the daemon.

## The generated API client

`dlm_api` is generated from `packages/dlm_api/spec/openapi-3.0.json`, a copy of the `dlm_<version>_openapi-3.0.json` asset of a daemon release (ADR 003). The generated code is committed under `lib/src/generated` so neither CI nor contributors need the generator.

To update it after a daemon release:

1. Copy the new `dlm_<version>_openapi-3.0.json` over `packages/dlm_api/spec/openapi-3.0.json` and update `packages/dlm_api/spec/PINNED.md`.
2. Run `packages/dlm_api/tool/generate.sh`. It runs `tool/prepare_spec.dart`, then `swagger_parser`, then `build_runner`, then `dart format`.
3. Fix compile errors in `dlm_core`.

`prepare_spec.dart` patches two things the generators cannot express: the server-sent events operation (rewritten to the `StreamEvent` union) and a `Last-Event-ID` header and query parameter that would collide in one method. The event stream itself is read by hand (`EventHub`, with reconnect, backoff and `Last-Event-ID`).

A test fails when the spec and the generated sources disagree, or when an operation has no generated method. `DlmApi` wraps the client with the bearer token, timeouts, cancellation and TLS pinning, and turns failures into `ApiProblem`, `ApiConnectionFailure` or `ApiCancelled`.

## Skins and the UI kit

Four skins, one kit (ADR 001). `dlm_ui_kit` owns tokens, behaviour (focus, keyboard, hit target, semantics) and the component API. A skin (`DlmSkin`) supplies tokens and the visual builders of components, plus the shell pattern. The skin is chosen at start-up from the platform (`defaultSkinId`): macOS on macOS, Fluent on Windows, Breeze on KDE Plasma (when `XDG_CURRENT_DESKTOP` includes `KDE`), and Adwaita on any other Linux desktop. Preferences has a **Look and feel** setting (Match this system, macOS, Windows (Fluent), GNOME (Adwaita), KDE (Breeze)) that overrides it.

Native window effects (the macOS glass sidebar, Windows Mica, title bars) go through `dlm_platform` interfaces such as `WindowChrome`; content is drawn by Flutter from the skin's tokens. See [Add a skin](add-a-skin.md) and [Add a component](add-a-component.md), and `documentation/project/development/ui-kit.md` in the repository for the token list and the rules `validateSkin` enforces.

## Localisation

Messages live in `packages/dlm_l10n/lib/l10n/app_en.arb`, the template. The only shipped locale is English; `app_en_XA.arb` is a generated pseudo-locale used to find hard-coded strings and layout problems. CI runs `dart run dlm_tools:check_l10n` and regenerates the pseudo-locale (`dart run tool/gen_pseudo.dart` in `packages/dlm_l10n`), failing on any diff. To add a language, copy `app_en.arb` to `app_<code>.arb`, translate the values (keep keys and placeholders), run `flutter gen-l10n` in the package, and run `check_l10n` to see what is untranslated. Missing messages fall back to English.

## Tests

| Where | Kind | Notes |
|---|---|---|
| `packages/*/test`, `apps/*/test` | Unit and widget tests | Fakes over mocks for the daemon API. Run with `dart run dlm_tools:test_all --exclude-tags golden`. |
| tests tagged `golden` | Golden images | Only valid on the pinned Linux image. Regenerate with the **Update goldens** workflow, never locally. |
| `apps/dlm_app/test_e2e` | End to end, real daemon | Tagged `e2e`; needs `DLM_DAEMON`. Includes killing a real daemon and checking the restart. |
| `apps/dlm_app/test_web` | Playwright, real daemon and browser | See [The web build](web-build.md). |
| `packages/dlm_core/test/perf`, `packages/dlm_ui_kit/test/perf_test.dart` | Performance budgets | Budgets are about ten times the measured values so slow CI machines do not fail them. |

`documentation/project/quality/performance.md` and `documentation/project/quality/resilience.md` in the repository list the budgets and the failure scenarios (daemon crash, network loss, version mismatch, corrupt preferences) with the test that proves each.

## Next steps

- [Building and testing](building-and-testing.md) for the commands.
- [The web build](web-build.md) for the second entry point.
- [Releasing](releasing.md) for packaging and the pinned daemon.
