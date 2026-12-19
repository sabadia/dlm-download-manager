# Releasing

This page describes how a release of each part is made, as the GitHub Actions workflows really work: the daemon, the desktop app with its web build, and the browser extension, plus the installer scripts that tie them together.

All three repositories release the same way: push a tag `vX.Y.Z` and a workflow builds and publishes. Each repository has its own version numbers. Releases are cut from `main` with everything merged and CI green. Fix forward with a new patch version: do not move a published tag.

## How the versions fit together

```mermaid
flowchart LR
  APPREL["App release<br/>dlm-web-vX.tar.gz"]
  SRVREL["Daemon release<br/>dlm_X_*.tar.gz, .deb, .rpm,<br/>openapi.json, install scripts"]
  APPPKG["App packages<br/>dmg, setup.exe, zip,<br/>tar.gz, deb, rpm"]
  EXTREL["Extension release<br/>zips, xpi, Safari"]
  APPREL -->|"pinned in packaging/web-version"| SRVREL
  SRVREL -->|"pinned in packaging/daemon-version"| APPPKG
  SRVREL -->|"e2e/DLM_VERSION (tests only)"| EXTREL
  SRVREL -.->|"OpenAPI 3.0 document copied into the clients"| APPPKG
  SRVREL -.->|"OpenAPI 3.0 document copied into the client"| EXTREL
```

There is a cycle in time, not in code: the daemon embeds a web build released from the app repository, and the app bundles a daemon released from the server repository. Each side pins a tag, so each release is reproducible and neither needs the other to be built at the same moment.

At the tags used when this page was written: daemon v0.9.2 pins web app v0.6.0; app 0.6.1 pins daemon v0.9.1; extension 0.4.1 tests against daemon v0.9.1 in Chromium and v0.7.0 in Firefox.

## The daemon (dlm-server)

```sh
git tag -a v1.2.3 -m "v1.2.3"
git push origin v1.2.3
```

Tags with a suffix (`v1.2.3-rc1`) are published as GitHub pre-releases (`prerelease: auto`) and are not pushed to the Homebrew tap or the Scoop bucket (`skip_upload: auto`).

### What the workflow does

`.github/workflows/release.yml` runs on `v*` tags on one Ubuntu runner:

1. Checks out the full history (the changelog reads it) and sets up Go from `go.mod`.
2. Works out which publishers are configured: if the secret `HOMEBREW_TAP_DEPLOY_KEY`, `SCOOP_BUCKET_DEPLOY_KEY` or `WINGET_GITHUB_TOKEN` is empty, that publisher is added to GoReleaser's `--skip` list. A release therefore works before those repositories exist.
3. Runs `goreleaser release --clean` (with `--skip=...` if needed) with the built-in `GITHUB_TOKEN` and the three secrets.

`.goreleaser.yaml` (GoReleaser v2) does the rest:

- **Before hooks:** `sh tools/fetch_web.sh` (embed the pinned web UI), then generate shell completions (`go run ./cmd/dlm completion bash|zsh|fish`) and the versioned OpenAPI documents (`dlm openapi` and `dlm openapi --oas 3.0`, with `-X main.version=<version>`).
- **Builds:** one build, `CGO_ENABLED=0`, `-trimpath`, for linux, darwin and windows on amd64 and arm64.
- **Archives:** `dlm_<version>_<os>_<arch>.tar.gz` (`.zip` on Windows) with `LICENSE`, `NOTICE`, `README.md` and the completions.
- **Packages (nfpm):** `.deb` and `.rpm`, which also install the completions and a systemd *user* unit (`packaging/dlm.service`).
- **Checksums:** `dlm_<version>_checksums.txt` (SHA-256).
- **Homebrew:** a cask `dlm` pushed to `sabadia/homebrew-tap` over SSH with a deploy key (`brew install sabadia/tap/dlm`).
- **Scoop:** a manifest pushed to `sabadia/scoop-bucket` with a deploy key.
- **winget:** a pull request from the fork `sabadia/winget-pkgs` to `microsoft/winget-pkgs`, using a classic personal access token with the `public_repo` scope (a repository-scoped credential cannot open that pull request). The first submission is reviewed by hand by the winget team.
- **Release assets:** `dlm_<version>_openapi.json` (OpenAPI 3.1), `dlm_<version>_openapi-3.0.json` (the 3.0.3 downgrade for generators that read only 3.0), and the installers `install.sh` and `install.ps1`.
- **Changelog:** from commit messages, grouped Features (`feat`), Fixes (`fix`) and Other changes. `docs`, `test`, `chore` and `ci` commits are excluded.

apt and dnf are not repositories: install the downloaded `.deb` or `.rpm`.

!!! note "Doc mismatch"
    The daemon's `docs/RELEASING.md` lists only the OpenAPI 3.1 asset. `.goreleaser.yaml` also attaches `dlm_<version>_openapi-3.0.json`, and the app and extension both consume the 3.0 one.

### The web UI the binary embeds

The first before hook, `tools/fetch_web.sh`, downloads `dlm-web-<tag>.tar.gz` and its `.sha256` from the dlm-download-manager release named in `packaging/web-version`, verifies the checksum, refuses unsafe paths or an archive without `index.html`, and unpacks it into `internal/webui/dist`. With the pin at `none` the binary serves a placeholder page. To ship a new UI: release the app, put its tag in `packaging/web-version`, release the daemon. `make web` does the same locally and `sh tools/fetch_web_test.sh` tests the script.

### Try it without publishing

```sh
make snapshot     # goreleaser release --snapshot --clean --skip=publish
ls dist/
```

CI runs `goreleaser check` and a snapshot build on every pull request, so a broken release configuration is found before a tag is pushed.

### Rotating a deploy key

From the daemon's `docs/RELEASING.md`:

```sh
ssh-keygen -t ed25519 -N "" -f key -C "dlm-server release"
gh repo deploy-key add key.pub --repo sabadia/homebrew-tap --title "dlm-server release workflow" --allow-write
gh secret set HOMEBREW_TAP_DEPLOY_KEY --repo sabadia/dlm-server < key
rm key key.pub       # then delete the old deploy key in the tap's settings
```

## The app and the web build (dlm-download-manager)

Before tagging, check `packaging/daemon-version` (the daemon release the app bundles and is tested against) and `packages/dlm_api/spec/PINNED.md`.

```sh
git tag -a vX.Y.Z -m "DLM X.Y.Z" && git push origin vX.Y.Z
```

A version with a `-` (for example `1.3.0-rc.1` or `1.3.0-beta.1`) is a prerelease.

### What the workflow does

`.github/workflows/release.yml` runs on `v*` tags (and as a dry run on pull requests that touch `packaging/**`, `tools/package_*`, `tools/fetch_daemon.sh` or the workflow itself, with nothing published and nothing signed with a real identity). Jobs:

| Job | Runner | Output |
|---|---|---|
| `version` | Ubuntu | The version (tag without `v`) and whether to publish. A non-tag run uses `0.0.<run number>-dev` and does not publish |
| macOS | macos-latest | `bash tools/package_macos.sh <version> dist`: a universal `DLM_<version>.dmg` plus `.sha256`. It joins the arm64 and amd64 daemons with `lipo` into `DLM.app/Contents/Resources/bin/dlm`. If the secret `MACOS_CERT_P12` exists, it imports the certificate and signs with the hardened runtime; with notary secrets it notarises and staples. Otherwise the bundle is ad-hoc signed |
| Windows | windows-latest | `tools/package_windows.ps1 -Version <version> -OutDir dist` (needs Inno Setup, installed with Chocolatey): `DLM_<version>_windows_x64.zip` and `DLM_<version>_windows_x64_setup.exe`. Unsigned: the workflow notes that signing is added when a certificate exists |
| Linux | ubuntu-latest | `bash tools/package_linux.sh <version> dist` (with nfpm v2.41.1): `DLM_<version>_linux_x64.tar.gz`, `DLM_<version>_linux_amd64.deb`, `DLM_<version>_linux_x86_64.rpm` and `.sha256` files |
| web | ubuntu-latest | `bash tools/package_web.sh <version> dist`: `dlm-web-v<version>.tar.gz` and `.sha256` (see [The web build](web-build.md)) |
| release | ubuntu-latest, only for tags | Downloads every artefact, writes a CycloneDX SBOM (`dart run dlm_tools:sbom`) and `SHA256SUMS`, attaches a build-provenance attestation, and runs `gh release create <tag> [--prerelease] --title "DLM <version>" --generate-notes dist/*`. Then it starts the Homebrew workflow |

Every package embeds the pinned daemon, fetched and checksum-verified by `tools/fetch_daemon.sh` from `packaging/daemon-version`. The app is passed the version as `DLM_DAEMON_VERSION`, and a running daemon of another version that the app started is replaced.

!!! warning "Signing status"
    Signing only happens when the secrets exist. As the app's README says, the app is not signed or notarised yet: macOS may need right-click and Open, and Windows SmartScreen may warn. `documentation/internal/packaging.md` records that a Developer ID certificate, notarisation and Sparkle updates have not been verified.

### Homebrew

`.github/workflows/homebrew.yml` renders the cask from `packaging/homebrew/dlm-app.rb.tmpl` with `tools/render_cask.sh <version> <sha256>`, using the checksum in the release's `DLM_<version>.dmg.sha256`, runs `brew style`, and pushes `Casks/dlm-app.rb` to `sabadia/homebrew-tap` with the deploy key `HOMEBREW_TAP_DEPLOY_KEY`. Without the secret it renders and warns but publishes nothing. Prereleases (a tag with `-`) are skipped. The release workflow starts it with `gh workflow run homebrew.yml -f tag=<tag>`, because a release made with the workflow's token does not fire `release: published`. Pull requests that touch the cask run a `brew style` check against a placeholder checksum.

The user commands are `brew install --cask sabadia/tap/dlm-app` and `brew upgrade dlm-app`. Plain `dlm` is the command-line cask.

### Templates that are not wired up

`packaging/scoop`, `packaging/winget` and `packaging/flatpak` hold templates for the app. `documentation/internal/packaging.md` says none has been submitted or built. Do not describe the app as available through those channels.

### After tagging: verify

On a machine that did not build it:

- The release has every file and `sha256sum -c SHA256SUMS` passes.
- `brew update && brew upgrade dlm-app` (or `brew install --cask sabadia/tap/dlm-app`) installs the new version; it opens and starts its bundled daemon.
- About shows the new version and "up to date".

A bad release can be edited into a prerelease on GitHub, and the cask corrected by publishing the next one. The repository's `documentation/internal/release-checklist.md` also lists the 1.0 criteria and the manual checks.

## The extension (dlm-extension)

The tag must match `package.json`: bump `version` first. The workflow fails with "tag does not match package.json version" otherwise.

```sh
# after bumping version in package.json and merging
git tag -a vX.Y.Z -m "X.Y.Z" && git push origin vX.Y.Z
```

`.github/workflows/release.yml` runs on `v*` tags, and as a dry run on pull requests that touch `wxt.config.ts`, `package.json`, `pnpm-lock.yaml` or the workflow. Jobs:

1. **package** (Ubuntu): runs `pnpm lint`, `pnpm typecheck`, `pnpm test` and `pnpm check:licenses`; then `pnpm build:firefox`, `pnpm lint:ext`, `pnpm zip`, `pnpm zip:firefox` and `pnpm make:sbom`. The zips come from `.output/*.zip`: `dlm-extension-<version>-chrome.zip`, `-firefox.zip` and the Firefox sources archive `-sources.zip`.
2. **Sign the Firefox add-on** (tags only): `web-ext sign --source-dir .output/firefox-mv3 --channel unlisted` with the secrets `AMO_JWT_ISSUER` and `AMO_JWT_SECRET` (an addons.mozilla.org API key). The signed file is copied as `dlm-extension-<version>-firefox.xpi`. A tag without the secrets **fails**, because a release without the signed add-on is one Firefox cannot install.
3. **safari** (macOS): `tools/safari-package.sh <version> release-safari` builds `dlm-extension-<version>-safari.zip` (`DLM Safari.app`, universal, ad-hoc signed, not notarised) and `dlm-extension-<version>-safari-xcode-project.zip`.
4. **publish** (tags only): merges the artefacts, writes `SHA256SUMS` for everything, attests build provenance for the zips and the `.xpi`, and runs `gh release create <tag> [--prerelease] --title "DLM extension <version>" --generate-notes`.

The extension is not in a browser store: releases are GitHub downloads, and the store-publication phase of the plan is gated on accounts.

## The installer scripts

`scripts/install.sh` (macOS, Linux, WSL) and `scripts/install.ps1` (Windows) live in dlm-server, are attached to every daemon release, and install, update and remove the four kinds: `cli`, `web`, `app` and `extension` (and `all`). They read **asset names** from the three repositories' releases: the daemon archives above, the app's installers, and the extension's zips and `.xpi`. Renaming any release asset therefore means changing the scripts and their tests.

The scripts verify downloads against each release's published SHA-256 sums. Their tests (`scripts/install_test.sh`, `scripts/install_test.ps1`) run against a fake release over `file://` with a throwaway home directory, and CI also installs from the live release in an isolated home and then uninstalls. Environment variables used by maintainers: `DLM_INSTALL_BASE_URL` (a mirror), `DLM_INSTALL_STATE` (move the receipt `installer.state`), `DLM_INSTALL_DETECT=0` (ignore package managers and any `dlm` on `PATH`). User documentation for the installer is in [Install](../../install.md).

## Release checklist

- [ ] CI is green on the release commit.
- [ ] Pins are intended: `packaging/web-version` (daemon), `packaging/daemon-version` and `packages/dlm_api/spec/PINNED.md` (app), `e2e/DLM_VERSION` and `spec/` (extension).
- [ ] Extension: `package.json` version matches the tag.
- [ ] Tag pushed; the workflow is green.
- [ ] Assets, checksums and (for the app and extension) provenance are on the release.
- [ ] Installed on a clean machine and opened.
- [ ] Docs and release notes say what changed and what is known to be missing.

## Next steps

- [Building and testing](building-and-testing.md) for the checks that run before a tag.
- [Web build](web-build.md) for how the web archive is made.
