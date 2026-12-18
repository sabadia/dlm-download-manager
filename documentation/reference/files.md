# Files and paths

Where DLM keeps its configuration, database, logs, token, certificates, helper programs and integration files on macOS, Linux and Windows, and how portable mode changes that. For admins, backups and troubleshooting.

Paths below use `~` for your home folder. `XDG_*` variables apply on Linux only, and only when they hold an absolute path.

!!! tip "Find them on your machine"
    `dlm system info` lists the directories of the running daemon (`GET /v1/system/info`). `dlm config get paths` shows the four directories and where each value came from. `dlm token show` prints the token file's path.

## The three directories

The daemon uses a config directory, a data directory and a cache directory. By default they follow each system's conventions:

| | Config directory | Data directory | Cache directory |
|---|---|---|---|
| **macOS** | `~/Library/Application Support/dlm` | `~/Library/Application Support/dlm` (the same folder) | `~/Library/Caches/dlm` |
| **Linux** | `$XDG_CONFIG_HOME/dlm`, default `~/.config/dlm` | `$XDG_DATA_HOME/dlm`, default `~/.local/share/dlm` | `$XDG_CACHE_HOME/dlm`, default `~/.cache/dlm` |
| **Windows** | `%AppData%\dlm` | `%LocalAppData%\dlm` | `%LocalAppData%\dlm` (the same folder as data) |

The log directory is `logs` inside the data directory. Any of the four can be moved with `--config-dir`, `--data-dir`, `--cache-dir`, `--log-dir`, the `paths.*` keys of the [config file](configuration.md#daemon-boot-configuration) or `DLM_PATHS_*` environment variables.

!!! note "Two layouts you may meet"
    A daemon you start yourself (`dlm serve`, a service, the installer's login item) uses the table above. The **desktop app** starts its own daemon in a separate folder so that it never mixes with yours; see [The desktop app's daemon](#the-desktop-apps-daemon).

## What lives where

### Config directory

| File | What it is |
|---|---|
| `config.yaml` | The [boot configuration](configuration.md). Optional; created by `dlm config set` or `dlm tls init --apply`. |
| `token` | The primary API bearer token: one line, created on the first start, mode `0600` on Linux and macOS. On Windows it inherits the folder's access rights, which for your own profile are yours alone. Replace it with `dlm token rotate`. |
| `runtime.json` | Written while the daemon runs: `pid`, `address`, `url`, `version`, `apiVersion`, `startedAt` and, with TLS, `tlsFingerprint`. Clients use it to find a daemon that picked a random port. Removed on a clean stop. |
| `dlm.lock` | Locked for as long as a daemon runs; a second daemon for the same config directory refuses to start. The system releases the lock if the daemon crashes. |
| `cookies.key` | The key that encrypts stored cookies and credentials. Only used when the system keyring is not (see [below](#cookie-and-credential-key)). Mode `0600`. |
| `cert.pem`, `key.pem` | The self-signed certificate and key from `dlm tls init` (key mode `0600`). A certificate you bring can be anywhere; `server.tls_cert` and `server.tls_key` point to it. |
| `installer.state` | The installer's receipt, see [below](#installer-receipt). Only exists if you used the install script. |

### Data directory

| Path | What it is |
|---|---|
| `dlm.db`, `dlm.db-wal`, `dlm.db-shm` | The SQLite database: tasks, queues, settings, categories, webhooks, tokens, sessions, cookies and credentials (encrypted) and traffic history. The `-wal` and `-shm` files exist while the daemon runs; copy all three or stop the daemon first. See [Data and backup](../guides/daemon/data-and-backup.md). |
| `logs/dlm.log` | The log file, rotated at `log.max_size_mb` (default 20 MB) with up to `log.max_backups` (5) compressed copies kept for `log.max_age_days` (30). |
| `plugins/` | Installed [plugins](../guides/daemon/plugins.md); `plugins/.data/` holds their stored values. |
| `browser-profiles/` | One profile per site group for the internal headless browser; they keep the logins of the pages it opened. |
| `native-messaging/` | The native-host launcher (`dlm-native-host`, `dlm-native-host.bat` on Windows) and, on Windows, the browser manifests. See [native host](#browser-native-host). |

### Cache directory

Safe to delete; DLM downloads again when needed.

| Path | What it is |
|---|---|
| `yt-dlp/<release>/` | The yt-dlp download, when `ytdlp.auto_download` is on and none is installed. |
| `ffmpeg/<release>/` | The ffmpeg download (`ffmpeg.auto_download`). |
| `chrome-headless-shell/<version>/` | The headless browser download (`browser.auto_download`). |
| `browser-staging/` | Files the internal browser downloaded until they are imported as tasks. |

## Portable mode (`--home`)

With `--home DIR` (or `DLM_HOME`, or `home:` in the config file), everything lives below one folder:

| Path | Same as |
|---|---|
| `DIR/config/` | config directory |
| `DIR/data/` | data directory (logs in `DIR/data/logs/`) |
| `DIR/cache/` | cache directory |

A directory you set explicitly (for example `--data-dir`) still wins over the folder derived from `--home`. In portable mode the cookie key is always kept in `DIR/config/cookies.key` and never in the system keyring, so the whole installation can be moved or copied together. The download folder is not inside `--home`: files still go to your Downloads folder unless you change `downloadDir`.

```sh
dlm serve --home /srv/dlm --address 0.0.0.0:17171 --allow-remote --tls-cert ... --tls-key ...
dlm --home /srv/dlm task list      # finds the daemon through /srv/dlm/config/runtime.json
```

## The desktop app's daemon

The desktop app starts `dlm serve --home <app folder>/daemon` and so keeps everything of its daemon in portable layout there. The app folder is:

| System | App folder | Daemon home (config, data and cache below it) |
|---|---|---|
| macOS | `~/Library/Application Support/dlm` | `~/Library/Application Support/dlm/daemon` |
| Windows | `%LocalAppData%\dlm` | `%LocalAppData%\dlm\daemon` |
| Linux | `$XDG_DATA_HOME/dlm` (default `~/.local/share/dlm`) | `~/.local/share/dlm/daemon` |

So the app's token is at `.../dlm/daemon/config/token` and its database at `.../dlm/daemon/data/dlm.db`. The app folder also holds the app's own `logs/`, `preferences.json` and `profiles.json` (connection profiles, without secrets). To control the app's daemon from the command line, pass its home: `dlm --home "$HOME/.local/share/dlm/daemon" task list`. See [Desktop app: remote daemons](../guides/app/remote-daemons.md).

## Cookie and credential key

Stored cookies and credentials are encrypted with a 32-byte key. The daemon looks for it in the system keyring first: the macOS Keychain, the Linux Secret Service, or the Windows Credential Manager, under the service `dlm-server` and the user `cookie-encryption-key`. If the keyring is unavailable, or in portable mode, it keeps the key in `cookies.key` in the config directory. A key that exists but is damaged stops the daemon from starting: a new one would make every stored cookie unreadable. Back the key up with the database.

## Download folder

The default download folder is the `downloadDir` setting. Its built-in default is your Downloads folder:

| System | Default |
|---|---|
| macOS | `~/Downloads` |
| Windows | `%USERPROFILE%\Downloads` |
| Linux | `$XDG_DOWNLOAD_DIR` if it is an absolute path, else `~/Downloads` |

Change it with `dlm settings set downloadDir=/data/downloads`, per queue, per task or through [categories](../guides/daemon/categories-and-post-processing.md). Unfinished files sit next to the final name with a `.part` suffix while a download runs.

## Start at login

`dlm service install` writes a login item for the current user (no administrator rights needed):

| System | What | Where |
|---|---|---|
| macOS | A launchd agent with the label `io.github.sabadia.dlm` | `~/Library/LaunchAgents/io.github.sabadia.dlm.plist` |
| Linux | A systemd user unit `dlm.service` | `~/.config/systemd/user/dlm.service` (under `$XDG_CONFIG_HOME` when set) |
| Windows | A registry value named `dlm` | `HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Run` |

It runs this `dlm` binary with `serve`, adding `--home` when you gave one. `dlm service uninstall` removes it.

## Browser native host

The [extension](../guides/extension/pairing.md) finds the daemon through a native messaging host called `dev.sabadia.dlm`. `dlm native-host install` (or the installer, or the app) registers it for your user:

- A launcher script, `<data dir>/native-messaging/dlm-native-host` (`dlm-native-host.bat` on Windows), starts `dlm native-host` with the config directory and server address built in, because browsers start hosts without your environment.
- A manifest file `dev.sabadia.dlm.json` per browser tells the browser to run that launcher.

Manifest locations:

| Browser | macOS (under `~/Library/Application Support`) | Linux (under `$XDG_CONFIG_HOME`, default `~/.config`) |
|---|---|---|
| Chrome | `Google/Chrome/NativeMessagingHosts/` | `google-chrome/NativeMessagingHosts/` |
| Chromium | `Chromium/NativeMessagingHosts/` | `chromium/NativeMessagingHosts/` |
| Edge | `Microsoft Edge/NativeMessagingHosts/` | `microsoft-edge/NativeMessagingHosts/` |
| Brave | `BraveSoftware/Brave-Browser/NativeMessagingHosts/` | `BraveSoftware/Brave-Browser/NativeMessagingHosts/` |
| Firefox | `Mozilla/NativeMessagingHosts/` | `~/.mozilla/native-messaging-hosts/` |

On Windows the manifest is stored at `%LocalAppData%\dlm\native-messaging\<browser>\dev.sabadia.dlm.json` (under the data directory) and the browser finds it through a registry key under `HKEY_CURRENT_USER`, whose default value is the manifest path:

| Browser | Registry key (below `HKEY_CURRENT_USER`, then `\dev.sabadia.dlm`) |
|---|---|
| Chrome | `Software\Google\Chrome\NativeMessagingHosts` |
| Chromium | `Software\Chromium\NativeMessagingHosts` |
| Edge | `Software\Microsoft\Edge\NativeMessagingHosts` |
| Brave | `Software\BraveSoftware\Brave-Browser\NativeMessagingHosts` |
| Firefox | `Software\Mozilla\NativeMessagingHosts` |

`dlm native-host uninstall` removes the manifests, registry keys and the launcher. Safari is not handled by this mechanism.

## Installer receipt

The install script (`install.sh` for macOS, Linux and WSL; `install.ps1` for Windows) records what it installed in a small `key=value` text file named `installer.state` so that `update`, `status` and `uninstall` know what to touch. It lives in the **config directory** of the standard layout (not the app's `daemon` home): `~/Library/Application Support/dlm/installer.state`, `~/.config/dlm/installer.state` or `%AppData%\dlm\installer.state`. Setting `DLM_INSTALL_STATE` points the installer at another file. Keys include `cli.path`, `cli.method`, `cli.version`, `cli.service`, `app.method`, `app.version`, `app.path`, `extension.version` and `extension.browsers`.

Where the installer puts programs:

| What | macOS | Linux | Windows |
|---|---|---|---|
| `dlm` command line (direct install) | `~/.local/bin/dlm` | `~/.local/bin/dlm` | `%LocalAppData%\Programs\dlm\dlm.exe` |
| Same, with `--system` | `/usr/local/bin/dlm` | `/usr/local/bin/dlm` | not applicable |
| Desktop app | `/Applications/DLM.app`, or `~/Applications/DLM.app` if `/Applications` is not writable | `~/.local/opt/dlm/`, with a `~/.local/bin/dlm-app` link and a desktop entry under `$XDG_DATA_HOME/applications` | see [Install](../install.md) |

`--prefix DIR` installs the command line under `DIR/bin` (on Windows, into `DIR`). `uninstall --purge` also deletes config, data and cache, but never your downloads. See [Install and run](../guides/daemon/install-and-run.md).

## See also

- [Configuration](configuration.md): every key, including the `paths.*` ones.
- [Data and backup](../guides/daemon/data-and-backup.md).
- [Security: privacy](../concepts/privacy.md) for what is stored.
