# Documentation sources

These files are the sources of the site at <https://dlm-download-manager.slog.cloud/>, built with
[Zensical](https://zensical.org) from `zensical.toml` at the repository root.

| Folder or file | Holds |
|---|---|
| `index.md`, `getting-started.md`, `install.md`, `faq.md`, `releases.md` | Top-level pages |
| `guides/` | Task guides: the app, the web version, the extension, the daemon, command line, API, cookbook, operating, troubleshooting |
| `concepts/` | How it works, data model, glossary, architecture, security, privacy, threat model |
| `reference/` | Errors, events, roles and files (hand-written), and `_configuration.md`, the prose above the generated tables |
| `project/` | Quality, roadmap, development, beta programme |
| `adr/` | Architecture decision records |
| `images/` | Screenshots rendered by the golden tests (`dart run dlm_tools:export_screenshots`) |
| `_daemon/` | Facts pinned from the bundled daemon release. Generated: do not edit |
| `internal/` | Documents for maintainers (plan, conventions, checklists). Not published |

The CLI, API, configuration and limits references are **generated**, and the contributing and security pages
are copied from the repository root.

## Build and preview

```sh
dart pub get                                  # once
dart run dlm_tools:build_docs                 # deletes and writes the git-ignored docs/
pip install zensical==0.1.7                   # the version CI uses, in a virtual environment
zensical build --clean --strict               # builds site/; a broken link or anchor fails
dart run dlm_tools:check_docs_links           # checks the built HTML
zensical serve                                # live preview of docs/
```

Run `build_docs` again after editing a source file: `zensical serve` watches `docs/`, not `documentation/`.

## When the bundled daemon changes

After changing `packaging/daemon-version`, refresh `_daemon/` from the released binary and a checkout of the
daemon at the same tag, then read the diff: new commands, settings and error codes need words, and tests fail
until they have them.

```sh
bin=$(bash tools/fetch_daemon.sh "$(cat packaging/daemon-version)" /tmp/dlm-pin)
git clone --depth 1 --branch "$(cat packaging/daemon-version)" https://github.com/sabadia/dlm-server /tmp/dlm-src
dart run dlm_tools:pin_docs_data --dlm "$bin" --source /tmp/dlm-src
```

## Writing rules

- **True of the code.** Take facts from code or a real run, not from memory, old documents or a plan. An
  interface or a planned task is not a shipped feature.
- **Say what was not verified**, and what is missing or broken.
- Write for a visitor who knows nothing. Explain a term when it first appears; link instead of repeating.
- British English, no emoji, one `#` heading per page, links between pages as relative `.md` paths.
- Examples use placeholders (`YOUR_TOKEN`, `example.com`, `nas.local`), never real tokens, hosts or paths.
- Never edit a generated page: change the code or `tools/dlm_tools/lib/docs_build.dart`.
- After a large change, have an independent reviewer read the pages against the code and report only
  discrepancies.
