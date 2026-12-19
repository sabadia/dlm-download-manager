# Install

How to install, update and remove each part of DLM on macOS, Windows and Linux. The quickest way is the
[one-command installer](#the-one-command-installer); every part can also be installed by hand.

!!! info "Which versions these pages describe"
    Desktop app 0.6.1, daemon (`dlm`) 0.9.2, browser extension 0.4.1. Each part has its own release numbers.

## The one-command installer

One script installs, updates and removes every part of DLM. It needs no Python or Node, checks every download
against the release's published SHA-256 sums, and hands over to your package manager when you installed a part with
one (Homebrew, Scoop, winget, `.deb`, `.rpm`).

| Kind | What it installs |
|---|---|
| `cli` | The `dlm` command line and daemon. The release binary also serves the web UI. |
| `web` | `cli`, plus the daemon as a login service, and the web UI address. |
| `app` | The desktop app. |
| `extension` | The browser extension (choose browsers with `--browser`). |
| `all` | `cli`, `app` and `extension`. |

=== "macOS, Linux, WSL"

    ```sh
    curl -fsSL https://raw.githubusercontent.com/sabadia/dlm-server/main/scripts/install.sh | sh -s -- install app
    # or, without curl:
    wget -qO- https://raw.githubusercontent.com/sabadia/dlm-server/main/scripts/install.sh | sh -s -- install web
    ```

=== "Windows (PowerShell)"

    ```powershell
    # Opens a menu:
    irm https://raw.githubusercontent.com/sabadia/dlm-server/main/scripts/install.ps1 | iex

    # Or name what you want:
    $env:DLM_INSTALL_ARGS = 'install web'; irm https://raw.githubusercontent.com/sabadia/dlm-server/main/scripts/install.ps1 | iex
    & ([scriptblock]::Create((irm https://raw.githubusercontent.com/sabadia/dlm-server/main/scripts/install.ps1))) install app
    ```

To read the script before running it, download it, look at it, then run it (`sh install.sh install cli`). Every
daemon release also carries `install.sh` and `install.ps1` as assets.

### Commands and flags

```text
install.sh [command] [kind ...] [flags]
  install | update | uninstall | status
```

With no command, the script asks what to do. `update` with no kind updates everything installed, `uninstall` with no
kind removes everything, and `status` shows each kind's version and how it was installed.

| Flag | Meaning |
|---|---|
| `--version V` | Install this release. One kind only, because each repository has its own version numbers. |
| `--channel beta` | Take pre-releases. Uses the GitHub API; set `GITHUB_TOKEN` if you are rate-limited. |
| `--method M` | `direct` (default), `brew`, `deb` or `rpm` (shell script); `scoop` or `winget` (PowerShell, `cli` only). |
| `--system` | `install.sh` only. Machine-wide, using `sudo`. On macOS the `cli` goes to `/usr/local`; on Linux the `cli` and the app are installed as `.deb` or `.rpm` packages. |
| `--prefix DIR` | Where the `cli` goes (default `~/.local`; on Windows `%LOCALAPPDATA%\Programs\dlm`). |
| `--browser B` | Extension: `chrome`, `edge`, `brave`, `chromium`, `firefox` or `safari` (Safari on macOS only, with `install.sh`). Repeatable; default is every browser found. |
| `--no-service` | With `web`: skip the login service (`web` installs it by default). `--service` is accepted but does nothing: `cli` never installs the service (run `dlm service install` for that). |
| `--purge` | Uninstall: also delete config, data and cache. Downloaded files are never touched. |
| `-y`, `--dry-run`, `-q` | Do not ask; show the plan only; print less. |

### Where things go

| | macOS | Linux | Windows |
|---|---|---|---|
| `cli` | `~/.local/bin/dlm`, with bash, zsh and fish completions | the same | `%LOCALAPPDATA%\Programs\dlm`, added to your user `PATH` (no completions) |
| `app` | `/Applications/DLM.app` (`~/Applications` if that is not writable) | `~/.local/opt/dlm`, a `.desktop` entry and a `dlm-app` launcher | the per-user installer, run silently |
| `extension` | See [Install the extension](guides/extension/install.md) | | |

The installer keeps a small receipt, `installer.state`, in the dlm config directory (see
[Files and paths](reference/files.md)). If a part was installed another way, `update` and `uninstall`
go through that tool instead.

!!! warning "Limits to know"
    - The app is built for x86-64 on Windows and Linux, and universal on macOS. On other CPUs install `web` and use the
      browser.
    - Chrome 137 and later ignore command-line extension loading, and the extension is not in a store yet, so Chromium
      browsers need one manual step. See [Install the extension](guides/extension/install.md).
    - The app is not signed or notarised yet. See [the first-run warnings](#first-run-warnings-on-macos-and-windows).
    - The macOS `.dmg` path and the Linux `--system` `.deb`/`.rpm` path of the installer have not been run on a real
      machine yet. See [Known limitations](project/roadmap.md).

## Install the desktop app by hand

=== "macOS"

    Requires macOS 13 (Ventura) or later. The app is a universal binary.

    ```sh
    brew install --cask sabadia/tap/dlm-app
    ```

    Or download `DLM_<version>.dmg` from the
    [latest release](https://github.com/sabadia/dlm-download-manager/releases/latest), open it and drag **DLM** to
    **Applications**.

    Update with `brew upgrade dlm-app`. `brew install --cask sabadia/tap/dlm` installs the command-line daemon, not the app.
    Homebrew 7 may ask you to run `brew trust --tap sabadia/tap` once.

=== "Windows"

    Download `DLM_<version>_windows_x64_setup.exe` from the
    [latest release](https://github.com/sabadia/dlm-download-manager/releases/latest) and run it. It installs just for
    you; no administrator rights are needed.

    Prefer no installer? Unzip `DLM_<version>_windows_x64.zip` anywhere and run `dlm_app.exe`.

=== "Linux"

    Download one of these from the
    [latest release](https://github.com/sabadia/dlm-download-manager/releases/latest) (x86-64 only):

    | File | Use it on |
    |---|---|
    | `DLM_<version>_linux_amd64.deb` | Debian, Ubuntu and relatives: `sudo apt install ./DLM_<version>_linux_amd64.deb` |
    | `DLM_<version>_linux_x86_64.rpm` | Fedora, RHEL, openSUSE and relatives: `sudo dnf install ./DLM_<version>_linux_x86_64.rpm` |
    | `DLM_<version>_linux_x64.tar.gz` | Anything else: unpack it anywhere and run the app inside |

    A Flatpak manifest exists in the repository, but no Flatpak has been published.

### First-run warnings on macOS and Windows

The app is not signed yet, so your computer is suspicious of it the first time. Signed builds are planned.

=== "macOS"

    macOS says it cannot check the app. Right-click **DLM** in Applications, choose **Open**, then **Open** again.
    Or run this once:

    ```sh
    xattr -dr com.apple.quarantine /Applications/DLM.app
    ```

=== "Windows"

    Windows shows "Windows protected your PC". Click **More info**, then **Run anyway**.

You only do this once.

### Check a download

Every release file has a `.sha256` file next to it, and `SHA256SUMS` lists them all.

=== "macOS"

    ```sh
    grep DLM_0.6.1.dmg SHA256SUMS | shasum -a 256 -c
    ```

=== "Linux"

    ```sh
    sha256sum --ignore-missing -c SHA256SUMS
    ```

=== "Windows"

    ```powershell
    Get-FileHash .\DLM_0.6.1_windows_x64_setup.exe -Algorithm SHA256
    # compare the hash with the line for that file in SHA256SUMS
    ```

## Install the daemon and command line by hand

The `dlm` program is both the daemon and the command-line client. You do not need it if you only use the desktop app,
because the app carries its own copy.

=== "Homebrew (macOS, Linux)"

    ```sh
    brew install --cask sabadia/tap/dlm
    ```

=== "Scoop (Windows)"

    ```powershell
    scoop bucket add sabadia https://github.com/sabadia/scoop-bucket
    scoop install dlm
    ```

=== "winget (Windows)"

    ```powershell
    winget install sabadia.dlm
    ```

    winget may be one release behind: version 0.9.1 is the newest one accepted into the winget repository, while
    0.9.2 is the current daemon release. Use Scoop or the installer for the newest version.

=== "Packages and archives"

    Download from the [daemon releases](https://github.com/sabadia/dlm-server/releases/latest):

    | Platform | Files |
    |---|---|
    | Linux (amd64, arm64) | `dlm_<version>_linux_<arch>.deb`, `.rpm` and `.tar.gz` |
    | macOS (amd64, arm64) | `dlm_<version>_darwin_<arch>.tar.gz` |
    | Windows (amd64, arm64) | `dlm_<version>_windows_<arch>.zip` |

    `dlm_<version>_checksums.txt` lists the SHA-256 of every file. Put the unpacked `dlm` on your `PATH`.

=== "From source"

    Needs Go 1.27 or later and no C compiler (the build is pure Go):

    ```sh
    git clone https://github.com/sabadia/dlm-server && cd dlm-server
    make build          # writes bin/dlm
    ```

    A plain `make build` serves a placeholder page instead of the web UI. Run `make web` first to fetch the UI that the
    release pins, or point `server.web_dir` at a built copy. See [Web build](project/development/web-build.md).

Check it worked:

```sh
dlm version
```

Then continue with [Install and run the daemon](guides/daemon/install-and-run.md).

## Install the browser extension

The extension is installed per browser and then paired with the app. Follow
[Install the extension](guides/extension/install.md), or run `install.sh install extension` (it installs for every
supported browser it finds).

## Update

| How you installed | Update with |
|---|---|
| The installer | `install.sh update` (all installed parts) or `install.sh update app` |
| Homebrew | `brew upgrade dlm-app` (app) or `brew upgrade dlm` (daemon) |
| Scoop | `scoop update dlm` |
| `.deb` or `.rpm` | Install the newer package over the old one |
| Archive, `.dmg`, setup `.exe` | Download the new release and install it the same way |

The app can also look for a newer release itself: **Manage > About > Updates** ([Manage tools](guides/app/manage-tools.md)).

## Uninstall

Downloaded files are never touched by any of these.

- **Installer:** `install.sh uninstall app` (or any kind, or nothing for all of them). Add `--purge` to also delete
  DLM's own config, data and cache.
- **Homebrew:** `brew uninstall --cask dlm-app` (add `--zap` to also remove the app's data) or `brew uninstall --cask dlm`.
- **Scoop:** `scoop uninstall dlm`.
- **Windows setup:** use **Settings, Apps** (the installer registers an uninstaller).
- **Extension:** remove it on your browser's extensions page. A script cannot do that for you; the installer removes
  the extension's files and the native-host registration and tells you to finish in the browser.

## Next steps

- [Your first download](getting-started.md)
- [How the parts fit together](concepts/how-it-works.md)
