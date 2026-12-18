# Install and run the daemon

This page is for anyone who wants the `dlm` daemon running on a computer, a NAS or a server: installing the binary, starting it, keeping it running as a login service, stopping and restarting it, and running it in a self-contained "portable" folder.

If you only want the desktop app, you do not need this page: the app bundles and starts its own daemon. The one-line installer for everything is described in [Install](../../install.md).

## What the daemon is

`dlm` is one binary. `dlm serve` runs the daemon: it does the downloading and serves the REST API, the event stream, the MCP endpoint and the web app. Every other `dlm` command is a client of a running daemon, so downloads continue after the command that started them returns, and they survive a restart.

## Install the binary

=== "Script"

    ```sh
    curl -fsSL https://raw.githubusercontent.com/sabadia/dlm-server/main/scripts/install.sh | sh -s -- install cli     # macOS, Linux
    irm https://raw.githubusercontent.com/sabadia/dlm-server/main/scripts/install.ps1 | iex                           # Windows (PowerShell)
    ```

    `install cli` installs the command line and daemon. `install web` also installs the daemon as a login service. The kinds, flags and where everything goes are in [Install](../../install.md).

=== "Homebrew (macOS, Linux)"

    ```sh
    brew install sabadia/tap/dlm
    ```

=== "Scoop (Windows)"

    ```sh
    scoop bucket add sabadia https://github.com/sabadia/scoop-bucket
    scoop install dlm
    ```

=== "winget (Windows)"

    ```sh
    winget install sabadia.dlm
    ```

=== "deb / rpm (Linux)"

    Download the `.deb` or `.rpm` from the [releases page](https://github.com/sabadia/dlm-server/releases). The package installs `dlm`, shell completions for bash, zsh and fish, the licence files and a **systemd user unit** at `/usr/lib/systemd/user/dlm.service`.

=== "Archive"

    Releases carry `dlm_VERSION_OS_ARCH` archives (`tar.gz`, `zip` on Windows) for Linux, macOS and Windows on amd64 and arm64, with the completions, a checksums file (SHA-256) and the OpenAPI documents.

=== "From source"

    With Go 1.27 or newer and no C compiler (the build uses no cgo): `make build` puts the binary in `bin/dlm`. The web app is embedded in release builds; a plain `make build` serves a placeholder page until you run `make web`, or point `server.web_dir` at a built copy.

Check it:

```console
$ dlm version
COMPONENT  VERSION
client     0.9.2
server     0.9.2
```

(The `server` row appears when a daemon is running.)

## Run it in the foreground

```sh
dlm serve
```

It runs until interrupted (`Ctrl+C`), binds `127.0.0.1:17171`, and on first start creates a random API token. Only one daemon can run per configuration directory; a second `dlm serve` for the same directory refuses to start:

```text
error: daemon: instance: another dlm daemon is already running for this configuration (pid 68209, 127.0.0.1:38171)
```

Useful flags (they map to [boot configuration](../../reference/configuration.md) keys; each key also has a `DLM_` environment variable, for example `DLM_SERVER_ADDRESS`):

| Flag | Meaning |
|---|---|
| `--address HOST:PORT` | Listen address. With port `0` the system picks a free port and the daemon records it in `runtime.json`, which the other commands read. |
| `--home DIR` | Portable mode: put every directory below `DIR`. |
| `--config-dir`, `--data-dir`, `--cache-dir`, `--log-dir` | Move individual directories. |
| `--config FILE` | Use this YAML config file (also `DLM_CONFIG`). |
| `--log-level`, `--log-format`, `--log-stderr` | Logging. |
| `--allow-remote`, `--tls-cert`, `--tls-key` | Remote mode; see [Remote access](remote-access.md). |

Every client command finds a local daemon through `runtime.json` in the configuration directory, so after `dlm serve` in one terminal, `dlm health` works in another:

```console
$ dlm health
STATUS  VERSION  API  AUTHENTICATED
ok      0.9.2    1    true
```

```console
$ dlm system info
KEY         VALUE
version     0.9.2
api         1
platform    darwin/arm64 (go1.27.5)
pid         40522
address     127.0.0.1:38171
tls         false
local       true
config dir  /home/alex/dlm/config
data dir    /home/alex/dlm/data
cache dir   /home/alex/dlm/cache
log dir     /home/alex/dlm/data/logs
database    /home/alex/dlm/data/dlm.db (221184 bytes)
downloads   /home/alex/Downloads
engines     browser, hls, dash, ftp, bt, ed2k, ytdlp, http
ffmpeg      9.1 path /usr/bin/ffmpeg
yt-dlp      2026.12.06 path /usr/bin/yt-dlp
browser     path /usr/bin/chromium
```

That output is from a real daemon started with `--home`, with the paths shortened. The `commit`, `started` and `uptime` rows are also printed.

### Where files live

Without `--home`, the daemon uses the usual per-user folders of each system, with a `dlm` subfolder. These come from the Go standard library's conventions, as the code builds them:

=== "macOS"

    - Config and data: `~/Library/Application Support/dlm` (the same folder for both)
    - Cache: `~/Library/Caches/dlm`

=== "Linux"

    - Config: `$XDG_CONFIG_HOME/dlm`, default `~/.config/dlm`
    - Data: `$XDG_DATA_HOME/dlm`, default `~/.local/share/dlm`
    - Cache: `$XDG_CACHE_HOME/dlm`, default `~/.cache/dlm`

=== "Windows"

    - Config: `%AppData%\dlm`
    - Data: `%LocalAppData%\dlm`
    - Cache: `%LocalAppData%\dlm` (the same folder as the data)

    Not verified by running on Windows; derived from the code.

The log directory is `data/logs` and holds `dlm.log` (rotated; see [Troubleshooting](../troubleshooting/daemon.md)). Downloads go to your Downloads folder by default (`$XDG_DOWNLOAD_DIR` on Linux, else `~/Downloads`). The complete table of files is in [Files and paths](../../reference/files.md), and what to back up is in [Data and backup](data-and-backup.md).

## Start it at login: `dlm service`

```sh
dlm service install     # start at login (and now, on macOS and Linux)
dlm service status
dlm service uninstall   # remove the login item (macOS, Linux: also stop the daemon it started)
```

`dlm service install` creates a per-user login item that runs **this `dlm` binary** with `serve` (and `--home DIR` if you gave one to the command). It needs no administrator rights. A daemon you started yourself is not touched by `uninstall`.

| System | What it creates |
|---|---|
| macOS | A launchd agent, `~/Library/LaunchAgents/io.github.sabadia.dlm.plist`, with `RunAtLoad` on. It is loaded with `launchctl bootstrap`. |
| Linux | A systemd user unit, `$XDG_CONFIG_HOME/systemd/user/dlm.service` (default `~/.config/systemd/user/`), enabled with `systemctl --user enable --now dlm.service`. It has `Restart=on-failure`. |
| Windows | A value named `dlm` under `HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Run`. The daemon starts at your next sign-in; `install` does not start it now. |

`dlm service status` prints a table with the columns `KIND` (`launchd`, `systemd` or `registry`), `INSTALLED`, `ACTIVE` and `PATH` (the plist, the unit file or the registry key). It is not shown here because running it would change the login items of the machine that wrote this page.

!!! note "It starts at login, not at boot"
    All three are login items. On a headless Linux server, a systemd user service only runs while the user has a session; to keep it running without logging in, enable lingering for the account: `loginctl enable-linger USER`. That is a systemd feature, not a dlm setting.

!!! note "On macOS the agent is not restarted after a crash"
    The launchd agent has `RunAtLoad` but no `KeepAlive`. On Linux, systemd restarts the daemon after a failure.

If you moved or upgraded the binary, run `dlm service install` again so the login item points to the new path. The installer script does this for you after an update when it installed the service.

### The packaged systemd unit

The `.deb` and `.rpm` ship `packaging/dlm.service` to `/usr/lib/systemd/user/dlm.service`:

```ini
[Service]
ExecStart=/usr/bin/dlm serve
Restart=on-failure
RestartSec=5
TimeoutStopSec=30
```

Enable it for your user with `systemctl --user enable --now dlm`. `TimeoutStopSec=30` gives running downloads time to write their resume state when the daemon stops.

## Stop and restart

```sh
dlm system stop       # graceful shutdown
dlm system restart    # stop gracefully and start again with the same arguments
```

On shutdown the daemon stops running tasks and leaves them `queued`, so they resume on the next start. `server.shutdown_timeout` (default 10 seconds) bounds the graceful phase. `dlm system restart` re-executes the daemon with the same arguments, so it works without a service manager. The boot configuration (`dlm config set`) is read only at start, so restart after changing it.

## Portable mode

`--home DIR` (or `DLM_HOME`) puts everything below one folder:

```
DIR/
  config/   token, config.yaml, runtime.json, dlm.lock, cookies.key
  data/     dlm.db, logs/, plugins/, browser-profiles/
  cache/
```

The cookie encryption key is kept in `config/cookies.key` instead of the operating system keyring, so a portable folder is self-contained and can be copied to another machine. This is also how the desktop app runs its bundled daemon. See [Data and backup](data-and-backup.md#portable-mode).

Pass the same `--home` to client commands that should talk to that daemon: `dlm --home DIR task list`. The `--server URL` and `--token` flags reach any daemon, including remote ones.

## Next steps

- [CLI guide](../command-line.md): a tour of the commands with real output
- [Remote access](remote-access.md): reach the daemon from other machines
- [Data and backup](data-and-backup.md)
- [Troubleshooting](../troubleshooting/daemon.md)
