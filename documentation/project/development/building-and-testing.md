# Building and testing

This page lists what you need to build each repository and the exact commands its CI workflow runs, so you can run the same checks before you push.

The commands below were read from each repository's `.github/workflows` files. If a workflow changes, the workflow wins.

## Prerequisites

| Repository | Tool | Version | Where the version is pinned |
|---|---|---|---|
| dlm-server | Go | 1.27 (`go 1.27` in `go.mod`) | `go.mod`; CI uses `go-version-file: go.mod` |
| dlm-server | golangci-lint | v2.15 in CI | `.github/workflows/ci.yml`; config in `.golangci.yml` |
| dlm-server | sqlc | 1.31.1 in CI | `ci.yml`; only needed if you change SQL |
| dlm-server | GoReleaser | `~> v2` | `ci.yml`; only needed for `make snapshot` |
| dlm-server | ffmpeg | any recent | needed by the HLS and DASH engine tests (CI installs it on Linux) |
| dlm-server | Chrome or Chromium | any recent | only for the `browser` tests |
| dlm-app | Flutter and Dart | Flutter 3.47.8 (`.fvmrc`); the workspace needs Dart `^3.13.0` | `.fvmrc`; CI reads it in `.github/actions/setup-flutter` |
| dlm-app | fvm | any | optional: `fvm install` installs the pinned Flutter |
| dlm-app | Linux desktop libraries | see below | only for Linux builds and tests |
| dlm-app | Node and npm | not pinned | only for `apps/dlm_app/test_web` (Playwright 1.64.1) |
| dlm-extension | Node | `>=26` (`engines`; `.nvmrc` says `26`) | `package.json`, `.nvmrc` |
| dlm-extension | pnpm | 12.16.1 | `packageManager` in `package.json` (`corepack enable`) |

The Linux libraries that the app's CI installs are `clang cmake ninja-build pkg-config libgtk-3-dev libx11-dev libxi-dev liblzma-dev libsecret-1-dev libayatana-appindicator3-dev libkeybinder-3.0-dev`. Always use the Flutter version from `.fvmrc`: bumping it is its own pull request, and golden images are only valid on the pinned CI image.

## dlm-server

```sh
git clone https://github.com/sabadia/dlm-server && cd dlm-server
make build          # CGO_ENABLED=0 go build ... -o bin/dlm ./cmd/dlm
bin/dlm version
```

`make build` embeds the web UI only if you ran `make web` first (it fetches the version pinned in `packaging/web-version`). With the pin at `none`, or without `make web`, the binary serves a placeholder page.

### What CI runs

Every push to `main` and every pull request runs these jobs (`.github/workflows/ci.yml`):

| Job | Command |
|---|---|
| lint | `golangci-lint run ./...` (golangci-lint v2.15) |
| release config | `goreleaser check`, then `goreleaser release --snapshot --clean --skip=publish` |
| web UI fetch script | `sh tools/fetch_web_test.sh` |
| installer (Linux, macOS, Windows) | `shellcheck -s sh scripts/install.sh scripts/install_test.sh` (Linux), `sh scripts/install_test.sh`, the same under Alpine's busybox `ash`, a wget-only check, PSScriptAnalyzer on `scripts`, `./scripts/install_test.ps1`, then install and uninstall from the live release with an isolated `HOME` or profile |
| generate | `sqlc diff -f internal/storage/sqlite/sqlc.yaml` |
| test (Linux, macOS, Windows) | `go vet ./...`, then `go test -race -count=1 ./...` (Linux and macOS) or `go test -count=1 ./...` (Windows) |
| browser tests | `go test -tags browser -race -count=1 ./internal/browser/...` |
| build (six targets) | `CGO_ENABLED=0 GOOS=<os> GOARCH=<arch> go build -trimpath -o /dev/null ./cmd/dlm` for linux, darwin and windows on amd64 and arm64 |
| intent record (pull requests only) | `uvx intentline==0.1.0 check --range "origin/<base>..HEAD"` |
| govulncheck | `golang/govulncheck-action` |

The `Makefile` wraps the same commands for convenience (CI calls the underlying commands directly):

```sh
make fmt            # golangci-lint fmt ./...  (gofumpt + goimports)
make lint           # golangci-lint run ./...
make vet            # go vet ./...
make test           # go test ./...
make race           # go test -race ./...
make generate       # go generate ./...   (runs sqlc generate)
make generate-check # sqlc diff
make docs           # regenerate docs/CLI.md and the OpenAPI documents
make cross          # build all six os/arch targets into bin/
make snapshot       # goreleaser snapshot into dist/, nothing published
make vuln           # govulncheck ./...
```

The definition of done in `docs/CONVENTIONS.md` is: `golangci-lint fmt ./...`, `golangci-lint run ./...`, `go vet ./...` and `go test -race ./...` all clean.

### Hermetic tests

Tests must not touch the network beyond `httptest` or the real user directories. They use `t.TempDir()` and inject configuration (`DLM_HOME`). The tests that need ffmpeg or Chrome are skipped or tagged accordingly: the HLS and DASH tests use a real ffmpeg when present, and the `browser` build tag selects the tests that start Chrome.

## dlm-app (the desktop and web app)

```sh
git clone https://github.com/sabadia/dlm-download-manager dlm-app && cd dlm-app
fvm install                 # the Flutter and Dart versions are pinned in .fvmrc
dart pub get                # one pub workspace for every package
cd apps/dlm_app && flutter run -d macos     # or windows, linux
```

`flutter run` starts the daemon it finds: set `DLM_DAEMON` to a binary, or put `dlm` on your `PATH`. `bash tools/fetch_daemon.sh <tag|latest> <dir>` downloads a checksum-verified release for your machine and prints the path of the binary (it needs the GitHub CLI `gh`).

### What CI runs

`.github/workflows/ci.yml`:

| Job | Command |
|---|---|
| analyze | `dart format --output=none --set-exit-if-changed .` |
| | `dart analyze --fatal-infos` |
| | `dart run dlm_tools:check_imports` |
| | `dart run dlm_tools:check_l10n`, then `(cd packages/dlm_l10n && dart run tool/gen_pseudo.dart)` and `git diff --exit-code packages/dlm_l10n/lib/l10n` |
| | `dart run dlm_tools:export_screenshots`, then `git diff --exit-code documentation/images` |
| test (Linux, macOS, Windows) | `dart run dlm_tools:test_all --exclude-tags golden` |
| golden images (ubuntu-24.04) | `dart run dlm_tools:test_all --allow-empty --tags golden` |
| build (Linux, macOS, Windows) | `cd apps/dlm_app && flutter build <linux\|macos\|windows> --debug` (after analyze and test) |
| e2e (Linux, macOS, Windows) | fetch the daemon with `bash tools/fetch_daemon.sh "$DLM_VERSION" "$RUNNER_TEMP/dlm"`, then in `apps/dlm_app`: `flutter test test_e2e --tags e2e` with `DLM_DAEMON` set. `DLM_VERSION` is set in the workflow (v0.9.1 at the time of writing). |
| web | `bash tools/package_web.sh 0.0.0-ci dist`, fetch the daemon, unpack the archive, then in `apps/dlm_app/test_web`: `npm ci`, `npx playwright install --with-deps chromium`, `npx playwright test` with `DLM` and `WEB_DIR` set |
| licences | `dart run dlm_tools:check_licenses`, then `dart run dlm_tools:sbom "$GITHUB_SHA" > sbom.cdx.json` |
| intent record (pull requests) | `uvx intentline==0.1.0 check --range "origin/<base>..HEAD"` |

Two more workflows exist: **Update goldens** (manual) and **Nightly contract** (see below).

Run the first checks before every push:

```sh
dart format .
dart analyze --fatal-infos
dart run dlm_tools:check_imports
dart run dlm_tools:test_all --exclude-tags golden
```

### The tools in `tools/dlm_tools`

| Command | What it does |
|---|---|
| `dart run dlm_tools:check_imports` | Checks the package dependency rules in `tools/import_rules.yaml` and that only the skin registries name a skin |
| `dart run dlm_tools:test_all [--allow-empty] [test args]` | Runs the tests of every workspace member that has `test/`, with `flutter test` or `dart test` as needed |
| `dart run dlm_tools:check_l10n` | Reports messages each locale has not translated |
| `dart run dlm_tools:check_licenses` | Fails on a copyleft or unrecognised dependency licence not listed in `tools/license_allowlist.yaml` |
| `dart run dlm_tools:export_screenshots` | Copies the golden images of the app screens to `documentation/images` |
| `dart run dlm_tools:check_contract <pinned> <latest>` | Fails when a newer daemon API dropped something the app uses |
| `dart run dlm_tools:sbom [version]` | Prints a CycloneDX SBOM |

### Golden images

Goldens are tests tagged `golden`. They are only valid on the pinned Linux image, so **never commit images made on your own machine**. After a UI change, open the repository's Actions tab, run the **Update goldens** workflow on your branch, and let it commit the regenerated images to it. CI's `golden images` job then compares on every push.

### Daemon contract (nightly)

The **Nightly contract** workflow (03:17 UTC, or on demand) fetches the newest daemon release, compares its OpenAPI 3.0 document with `packages/dlm_api/spec/openapi-3.0.json` (`check_contract`), and runs the end-to-end tests against it on three operating systems. A red run means a daemon release changed something the app relies on: fix the app or pin the older daemon.

### Running the web tests locally

```sh
bash tools/package_web.sh 0.0.0-dev dist
mkdir -p /tmp/dlm-web && tar -xzf dist/dlm-web-v0.0.0-dev.tar.gz -C /tmp/dlm-web
cd apps/dlm_app/test_web && npm ci && DLM=$(which dlm) WEB_DIR=/tmp/dlm-web npx playwright test
```

The tests start their own daemon on a free port with a throwaway home, so they do not touch a daemon you already run.

## dlm-extension

```sh
git clone https://github.com/sabadia/dlm-extension && cd dlm-extension
corepack enable && pnpm install --frozen-lockfile
pnpm dev                # Chrome, with hot reload (pnpm dev:firefox for Firefox)
```

### What CI runs

`.github/workflows/ci.yml` (Node from `.nvmrc`, pnpm from `package.json`, `pnpm install --frozen-lockfile`):

| Job | Commands |
|---|---|
| lint, types, tests | `pnpm format:check`, `pnpm lint`, `pnpm check:api`, `pnpm typecheck`, `pnpm test:coverage` |
| build (Chrome and Firefox) | `pnpm build`, `pnpm build:firefox`, `pnpm lint:ext` (`web-ext lint` on `.output/firefox-mv3`), `pnpm zip`, `pnpm zip:firefox` |
| end-to-end (Chromium) | fetch the daemon named in `e2e/DLM_VERSION` (checksum verified, by `.github/actions/fetch-dlm`), `pnpm exec playwright install --with-deps chromium`, `pnpm build`, `pnpm exec playwright test --project=chromium` |
| end-to-end (Firefox) | fetch the daemon, `pnpm build:firefox`, `pnpm exec playwright test --project=firefox` |
| licences and SBOM | `pnpm check:licenses`, `pnpm make:sbom` |
| intent record (pull requests) | `uvx intentline==0.1.0 check --range "origin/<base>..HEAD"` |

Locally, `pnpm e2e` runs `wxt build && wxt build -b firefox && playwright test` and needs `DLM=/path/to/dlm` (default: `dlm` on the `PATH`). `pnpm format` fixes formatting. A **Contract** workflow runs nightly (`node tools/check-contract.mjs spec/openapi-3.0.json <newest release's document>`).

## Running a daemon safely while you develop

If you already run DLM, your own daemon is probably on `127.0.0.1:17171`. When you start a development daemon, use another port and a separate home so you never share its database or download folder:

```sh
export DEV=$(mktemp -d)
HOME=$DEV USERPROFILE=$DEV XDG_DOWNLOAD_DIR=$DEV/Downloads \
  dlm serve --home $DEV/home --address 127.0.0.1:18181
dlm --server http://127.0.0.1:18181 health
```

The daemon takes its default download folder from the user's Downloads directory, which is why `HOME` and `XDG_DOWNLOAD_DIR` are redirected. The repository's own tests do the same.

## Next steps

- [Contributing](../contributing.md) for the full definition of done.
- [Releasing](releasing.md) for the release workflows.
