# System integration

How the DLM desktop app fits into your operating system: the tray or menu-bar icon, starting at login, running downloads without the app window, notifications, the dock and taskbar, and staying awake while downloading. It does not apply to the [web version](../web/index.md), which has none of these.

## The daemon behind the app

The app starts and supervises its own download service, the daemon. You do not have to start it.

- It runs with its data under the app's data folder (see [Where things are stored](#where-things-are-stored)) and listens on a random port on `127.0.0.1`.
- If it stops unexpectedly the app restarts it, waiting 1 second at first and up to 30 seconds. After five crashes in two minutes it gives up and shows **The download service keeps stopping** with **Restart service**.
- If a daemon for the same data is already running, the app uses that one. If its version differs from the one bundled with the app, the app replaces it.
- Quitting the app stops the daemon it started, unless you installed the daemon's own login item (see **Keep downloading without the app** below).

The app looks for its bundled daemon inside itself: `DLM.app/Contents/Resources/bin/dlm` on macOS, and `bin/dlm` (or `bin\dlm.exe`) next to the app on Windows and Linux. The environment variable `DLM_DAEMON` overrides this with a path of your choice, and a newer server the app downloaded earlier is preferred to the bundled one (see [Troubleshooting](../troubleshooting/app.md)). If nothing is found there, the app looks for `dlm` on your `PATH`.

## The tray or menu-bar icon

**Manage > Preferences > Notifications > Keep DLM running in the background** (on by default, on systems that have a tray) puts an icon in the menu bar (macOS) or notification area. With it on, closing the window only hides it: downloads continue. The icon's menu has **Show DLM**, **Add downloads…**, **Pause all**, **Resume all** and **Quit DLM**.

On macOS the icon is a monochrome template image and the current speed is shown as text beside it. On other systems the speed is in the icon's tooltip.

With the option off, or on a desktop that has no tray, closing the window quits the app and stops its daemon. The setup dialog says **This system has no menu-bar icon, so closing the window quits the app.** when that applies. When DLM is set to keep running, the quit item in the app menu is named **Close window (DLM keeps running)**; use **Quit DLM** in the tray menu to stop it.

## Start when you log in

Under **Manage > Preferences > Startup**:

| Setting | Default | What it does |
|---|---|---|
| **Start when I log in** | off | Opens the app in the background when you sign in. |
| **Start hidden** | off | When started at login, keep the window closed and open it from the tray icon. Needs the tray icon to be visible. |
| **Keep downloading without the app** | off | Installs the daemon's own login item, so the daemon runs at login without the app and queues and schedules go on while the app is closed. Shown only when the app is using its own computer's daemon. |

How the login item is made on each system:

=== "macOS"

    The app registers itself with the system login items (`SMAppService`). You can also see it under System Settings > General > Login Items.

=== "Windows"

    A value in the current user's `Run` registry key. No administrator rights are needed.

=== "Linux"

    An autostart file at `$XDG_CONFIG_HOME/autostart/io.github.sabadia.dlm.desktop` (normally `~/.config/autostart/`). In a Flatpak the background portal is used instead.

The daemon's own login item is the same thing as `dlm service install`. See [Install and run](../daemon/install-and-run.md).

## Notifications

**Tell me when a download finishes or fails** (**Manage > Preferences > Notifications**, on by default) controls system notifications for:

| Notification | Buttons |
|---|---|
| **Download finished** | **Open**, **Show in folder** |
| **Download failed** or **Link expired** | **Retry** |
| **Waiting for a new link** | **Open the page** |
| **Queue finished** | none |
| **A browser extension wants to connect** | Opens the approval dialog. Not controlled by the switch above. |

!!! note "Opening files"
    **Open** and **Show in folder** exist only on the notification. The list and the details pane do not have them. The folder of a download is shown on its **Overview** tab and can be copied.

Opening uses the system: `open` and `open -R` on macOS, `explorer` and `explorer /select,` on Windows, and `xdg-open` on Linux (which opens the containing folder).

## Dock, taskbar and keep-awake

- On macOS the Dock icon shows a badge with the number of active downloads.
- Windows shows overall progress on the taskbar button. The figure is the combined fraction of all running downloads, and an indeterminate bar when a size is not known.
- While downloads are running the app asks the system not to sleep: macOS lets the display sleep but not the computer, Windows uses `SetThreadExecutionState`, and Linux uses `systemd-inhibit` when it is installed. It stops asking when nothing is running.

## Links from other programs

DLM can be the program that opens `magnet:`, `ed2k:` and `dlm:` links and `.torrent` files. How that is set up depends on how you installed it:

=== "macOS"

    The app declares these links and file type in its bundle, so macOS knows DLM can open them. Choose DLM as the default for `.torrent` files in Finder (Get Info > Open with) if another app has them.

=== "Windows"

    The installer has a task, **Open magnet:, ed2k:, dlm: links and .torrent files with DLM**. Leave it ticked to register them for the current user (or for everyone, if you choose an all-users install).

=== "Linux"

    The package's desktop file lists `x-scheme-handler/magnet`, `x-scheme-handler/ed2k`, `x-scheme-handler/dlm` and `application/x-bittorrent`. Your desktop picks DLM from it.

See [Adding downloads](adding-downloads.md#links-from-other-programs) for what happens when you click one.

## Browser extension

The browser extension hands downloads to the app. Pair it from the extension, approve the request in the app, and manage paired browsers under **Manage > Access**. See [Pairing](../extension/pairing.md).

## Where things are stored

| System | App data folder |
|---|---|
| macOS | `~/Library/Application Support/dlm` |
| Windows | `%LocalAppData%\dlm` |
| Linux | `$XDG_DATA_HOME/dlm`, usually `~/.local/share/dlm` |

Inside it:

- `daemon/`: the daemon's home. Config is in `config/` (`config.yaml`, `token`, `runtime.json`), the database in `data/dlm.db` and its log in `data/logs/dlm.log`.
- `logs/`: the app's own log `dlm-app.log` (rotated at 1 MiB, five files kept) and crash reports `crash-<time>.txt` (ten kept).
- `preferences.json`: your Preferences.
- `profiles.json`: the list of daemons the app knows. It holds no secrets; tokens are in the system's secret store (the app uses the platform's secure storage).
- `engines/`: newer daemon versions downloaded from **Manage > Daemon > Server version**.

See [Files and paths](../../reference/files.md) for the daemon's full layout and [Data and backup](../daemon/data-and-backup.md).

## Next steps

- [Remote daemons](remote-daemons.md)
- [Appearance and accessibility](appearance-and-accessibility.md)
- [Troubleshooting](../troubleshooting/app.md)
