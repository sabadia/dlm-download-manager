# Developer guide

This section is for people who want to change DLM, build it from source, ship a release or extend it. It describes how the code is organised and the rules each repository enforces, and it shows the commands that the continuous-integration (CI) workflows run.

If you only want to use DLM, start with [Get started](../../guides/choosing.md). If you want to script it, see the [daemon guide](../../guides/daemon/index.md) and the [REST API reference](../../guides/api.md).

## The four parts and where they live

DLM is built from three repositories. The web version has no repository of its own: it is the Flutter app compiled for the browser.

| Part | Repository | Language and tools | What it holds |
|---|---|---|---|
| Daemon and CLI (`dlm`) | [`sabadia/dlm-server`](https://github.com/sabadia/dlm-server) | Go (version in `go.mod`), huma, cobra, SQLite | The download engines, REST API, SSE events, MCP server, web UI host and every command-line command |
| Desktop app | [`sabadia/dlm-download-manager`](https://github.com/sabadia/dlm-download-manager) (the local checkout is often called `dlm-app`) | Flutter and Dart, Riverpod, a pub workspace | The app, its four skins, the UI kit, the generated API client, the packaging scripts |
| Web version | same repository, entry point `apps/dlm_app/lib/main_web.dart` | Flutter web (CanvasKit) | The same app, packed as `dlm-web-<tag>.tar.gz` and embedded in the daemon |
| Browser extension | [`sabadia/dlm-extension`](https://github.com/sabadia/dlm-extension) | TypeScript, WXT, Preact, pnpm | Download hand-off, the Files panel, rules, pairing with the daemon |

!!! note "Repository names"
    The desktop app's repository is `dlm-download-manager`. Older links and the git remote of some checkouts say `dlm-app`; GitHub redirects them. This guide uses `dlm-app` for the checkout directory and `dlm-download-manager` for GitHub URLs.

## Where to start

| I want to... | Read |
|---|---|
| See how the parts talk to each other | [Architecture](../../concepts/architecture.md) |
| Understand the Go code | [The daemon](daemon.md) |
| Understand the Flutter code | [The desktop app](app.md) and [The web build](web-build.md) |
| Understand the extension | [The extension](extension.md) |
| Build and test something | [Building and testing](building-and-testing.md) |
| Send a pull request | [Contributing](../contributing.md) |
| Add a look for another desktop | [Add a skin](add-a-skin.md) |
| Add a widget to the UI kit | [Add a component](add-a-component.md) |
| Add a protocol, a link-refresh strategy, a post action or an API operation | [Extending the daemon](extending-the-daemon.md) |
| Cut a release | [Releasing](releasing.md) |
| Find out why something was built this way | [Decisions](../../adr/index.md) |

## Five rules that hold in every repository

These come from each repository's own conventions file and are checked by CI or by review. Read [Contributing](../contributing.md) for the full list.

1. **One task, one issue, one pull request**, squash-merged with a Conventional Commits title (`feat(ui-kit): ...`). The extension uses one branch and pull request per phase of its plan.
2. **CI must be green** before a merge. Each repository's required checks are listed in [Building and testing](building-and-testing.md).
3. **Dependencies must be Apache-2.0 compatible** (MIT, BSD, Apache-2.0, MPL-2.0, ISC). The app and the extension check this in CI.
4. **No secrets in logs, errors or the repository.** Tokens, cookie values, passwords and `Authorization` headers are never logged.
5. **Every change that needs a record of why carries an intentline record.** CI runs `intentline check` on pull requests. Never affirm a record yourself: affirming is for a human reviewer.

## Credits

DLM was inspired by [Gopeed](https://github.com/GopeedLab/gopeed), the open source download manager built with Go and Flutter. DLM is a separate project, written from scratch under the Apache-2.0 licence, and contains no Gopeed code.

## See also

- [How it fits together](../../concepts/how-it-works.md): the same picture for users, without the internals.
- [Reference: API](../../guides/api.md), [CLI](../../reference/cli.md), [configuration](../../reference/configuration.md).
- [Security: reporting a vulnerability](../security.md).
