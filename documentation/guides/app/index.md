# The DLM app

The DLM app is the desktop program you use every day. It runs on macOS, Windows and Linux, starts and looks after the download service (the daemon) for you, and can also connect to a daemon on another computer. This page is a map of the app and of these guides.

![The downloads list on macOS](../../images/macos/downloads_light.png)

## What the app is

The app is a window onto the daemon, which does the downloading. The app starts its own daemon on your computer, restarts it if it stops and shows its state. Closing the app does not have to stop your downloads (see [System integration](system-integration.md)). If you prefer a browser, the same interface is served by the daemon: see [The web version](../web/index.md). For the overall picture read [How it fits together](../../concepts/how-it-works.md).

It has four skins, one per system it targets (macOS, Windows, GNOME and KDE), and it follows your system's light or dark setting.

## A tour of the window

- **Sidebar**: the filters **All Downloads**, **Active**, **Queued**, **Paused**, **Completed**, **Failed** and **Archive**, your **Queues** and your **Categories**. At the foot are **New queue** and the gear button for **Tools**, **Manage** and **Settings**.
- **List**: one card per download with progress, speed and status.
- **Details pane**: seven tabs for the selected download.
- **Status bar**: connection, total speed, counts, quota, **Turbo**, and pause or resume all.

Details are in [Managing downloads](managing-downloads.md).

## What you can do

| I want to | Read |
|---|---|
| Add a link, a magnet, a `.torrent`, or a list | [Adding downloads](adding-downloads.md) |
| Pause, resume, retry, search, sort or delete | [Managing downloads](managing-downloads.md) |
| Run downloads at night, cap speed, shut down at the end | [Queues and schedules](queues-and-schedules.md) |
| Put videos, documents and so on in their own folders | [Categories](categories.md) |
| Download or seed torrents | [Torrents](torrents.md) |
| Download a video page or a stream | [Video and streams](video-and-streams.md) |
| Fix a link that stopped working | [Expired links](expired-links.md) |
| Change connections, retries, proxy, what happens after a download | [Settings](settings.md) |
| Manage logins, cookies, webhooks, plugins, tokens, statistics | [Manage tools](manage-tools.md) |
| Run in the background, start at login, notifications | [System integration](system-integration.md) |
| Use keyboard shortcuts | [Keyboard shortcuts](shortcuts.md) |
| Control a daemon on a NAS or server | [Remote daemons](remote-daemons.md) |
| Change theme, accent, skin, size units | [Appearance and accessibility](appearance-and-accessibility.md) |
| Fix a problem | [Troubleshooting the app](../troubleshooting/app.md) |

## Where settings live

There are three places, and it helps to know which is which:

1. **Settings** (gear button > **Settings**): how the daemon downloads. These are stored by the daemon and apply to everything it does.
2. **Manage > Preferences**: how this app looks and asks: theme, tray, notifications, shortcuts. These are stored on this computer, by the app.
3. **Queue settings** and a download's **Settings** tab: the same kind of settings as the first, for one queue or one download only.

## Command palette

Press ++ctrl+k++ (++cmd+k++ on macOS) to open **Commands**. It jumps to any filter or queue, adds downloads, creates a queue, opens the setup check and focuses search.

## Next steps

- [Install DLM](../../install.md) and [add your first download](../../getting-started.md)
- [Adding downloads](adding-downloads.md)
- [The browser extension](../extension/index.md)
- [The command line](../command-line.md)
