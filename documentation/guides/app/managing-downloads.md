# Managing downloads

This page covers the main window: the sidebar, the list of downloads, what you can do to one or many downloads, the details pane and the status bar. It is for everyday desktop users.

![The downloads list with the details pane on macOS](../../images/macos/downloads_light.png)

## The window

| Part | What it holds |
|---|---|
| **Sidebar** (left) | The filters **All Downloads**, **Active**, **Queued**, **Paused**, **Completed**, **Failed** and **Archive**; your **Queues**; your **Categories** (shown once you have some). At the foot: **New queue** and the gear button (**Tools, manage and settings**). |
| **Toolbar** (top) | The page title, **Add downloads**, actions for the selection, the **Display** and **View** menus, the search box, **Commands** (the command palette) and **Show details** / **Hide details**. |
| **List** (centre) | One card per download. |
| **Details pane** (right) | Information about the one selected download. |
| **Status bar** (bottom) | Connection, speed, counts, quota, **Turbo**, pause all and resume all. |

On Windows and Linux there is also a menu bar inside the window (File, Go, Window, Help). On macOS the menus are in the system menu bar. Closing the window does not stop downloads when the tray or menu-bar icon is on; see [System integration](system-integration.md).

## A download card

Each card shows the name, a status badge, a progress bar with a percentage, and small chips: size (`downloaded / total` while running; an approximate size is marked `≈`), speed, time left, the failure reason or retry note, the engine, the queue and the category.

### Statuses

| Badge | Meaning |
|---|---|
| **Queued** | Waiting for its queue to have a free slot. |
| **Downloading** | Transferring. |
| **Paused** | Stopped by you. |
| **Waiting for a link** | The link expired and DLM is waiting for a new one. See [Expired links](expired-links.md). |
| **Refreshing link** | DLM is getting a new link. |
| **Finishing** | Downloaded; post-processing actions are running. |
| **Completed** | Done. |
| **Failed** | Stopped with an error. The card shows a short reason such as **Network problem**, **Link expired**, **Not enough disk space**, **The server refused the request**, **File does not match its checksum**, **A step after the download failed** or **Flagged by the virus scan**. |
| **Retrying** | Failed on the network and the daemon will start it again by itself (**Retry 2 of 3 in 40s**). See the **Retry** settings in [Settings](settings.md). |
| **Seeding** | A finished torrent that is still uploading. See [Torrents](torrents.md). |

## Selecting

Click a card to select it. Use ++ctrl++ or ++cmd++ and click, ++shift++ and click or the arrow keys to select several. ++ctrl+a++ or ++cmd+a++ selects every download the page matches, including the ones not loaded yet (the list loads more as you scroll). No banner says so: the selection count in the status bar is the only sign.

## Acting on downloads

The same actions are in three places: the toolbar (when something is selected), the right-click menu on a card, and the keyboard.

| Action | Notes |
|---|---|
| **Pause** | Shows **Paused N downloads** with **Undo**. |
| **Resume** | Called **Retry** when every selected download has failed. Shows **Undo**. |
| **Stop seeding and mark complete** | For finished torrents that still seed. |
| **Download again** | For completed or failed downloads: starts from the beginning. |
| **Move to archive** / **Move out of archive** | Only finished downloads can be archived. See below. |
| **Get a new link** | Asks for a fresh link for downloads that are not finished. See [Expired links](expired-links.md). |
| **Move to queue** | A group of items listing your queues. Appears when there is more than one. You can also drag selected cards onto a queue in the sidebar. |
| **Priority** | **High**, **Normal** or **Low**. |
| **Copy link** | One download only. |
| **Delete…** | Asks first; see below. ++delete++ or ++backspace++ does the same. |

**Retry all failed** appears in the toolbar on the **Failed** page.

### Deleting

**Delete…** opens **Delete this download?** (or **Delete N downloads?**). The download leaves the list. The files stay on disk unless you tick **Also delete the downloaded files**. There is no undo. Two preferences change this under **Manage > Preferences > Asking first**:

- **Ask before deleting downloads** (default on). Off deletes at once.
- **Delete the files too** (default off). The box starts ticked; with the question switched off, deleting removes the files as well.

### The archive

The archive keeps finished downloads out of your way without deleting them. **Move to archive** removes completed and failed downloads from every list except **Archive**; the files and the history stay. Selecting a mix of running and finished downloads archives only the finished ones and says how many were left out. The archive needs daemon 0.8.0 or newer; with an older one the app says so and points you to **Manage > Daemon**.

## Display, view and search

**Display** (the view-options icon) controls how the list looks:

- **Row height**: **Comfortable** (default) or **Compact**.
- **Group by**: **No grouping**, **Status**, **Queue** or **Engine**. Group headings show the name and count.
- **Sort by**: **Default order**, **Date added**, **Name**, **Size** or **Date completed**, then **Ascending** or **Descending**. The default is the newest download first. On a queue page the list starts in queue order, which is what drag-to-reorder changes.

**View** (the filter icon) has:

- **Engine**: **All engines**, or one of `http`, `bt`, `ed2k`, `ftp`, `hls`, `dash`, `ytdlp`, `browser`.
- **Saved views**: **Save current view…** stores the page, search text, sort and engine filter under a name. Choose a saved view to apply it; **Delete view name** removes it.

The **Search downloads** box filters by text. It waits 250 ms after you stop typing. ++ctrl+f++ or ++cmd+f++ jumps to it; ++esc++ clears it.

On a queue page you can drag one card onto another to change its place in the queue, when the list is in the default order with no grouping.

## The details pane

Select one download and open the pane with **Show details**. It remembers the tab you used last. The pane closes by itself when the window is narrower than 1000 px, and its width and the sidebar width are remembered. With several downloads selected it says **N downloads selected**.

| Tab | Content |
|---|---|
| **Overview** | Progress, size, downloaded, speed, time left and connections (while running); queue, engine, folder (copyable), priority, labels; times added, started and finished. A failed download shows **It stopped with an error** with the message, the code and whether trying again may work, with a **Copy** button. |
| **Files** | A tree of the files. **Choose files** lets you change which files are downloaded while the download is paused. |
| **Speed** | A live graph of the last 120 updates, kept only while the pane is open. |
| **Segments** | A map of the pieces of a plain download: downloaded or still to do. |
| **Torrent** | Replaces Segments for a torrent. See [Torrents](torrents.md). |
| **Link** | The current, first, page and referrer links, mirrors, **Renew link now**, **Wait for a new link**, **Replace link…** and the renewal history. See [Expired links](expired-links.md). |
| **Settings** | Settings for this one download, with the same fields as [Settings](settings.md) that make sense per download. |
| **Events** | What the app has seen happen to this download since it connected: status changes and link renewals. The daemon does not keep a longer history. |

!!! note "Opening a finished file"
    The desktop app has no **Open** or **Show in folder** item in the list or the details pane today. Those two buttons are on the "Download finished" notification. The folder of a download is shown, and can be copied, on the **Overview** tab. In the [web version](../web/index.md) the finished download has **Download to this computer** instead.

## The status bar

| Item | Meaning |
|---|---|
| Dot and **Connected** / **Reconnecting…** | State of the live event stream to the daemon. |
| `↓ 1.2 MiB/s ↑ 0 B/s` | Current total speed. |
| `2 active, 5 waiting` | Number of running and waiting downloads. |
| Quota bar | Appears when a global quota is set: bytes used of the total. Red when exhausted. |
| **Turbo** | Lifts the speed limit for 60 minutes. The button reads **Turbo on** while active; press it again to end it early. |
| Pause all / Resume all | Icon buttons at the right. |

## Banners

Coloured banners appear above the list when something needs attention: the connection is lost (**Trying to reconnect…**), the bundled daemon restarted or keeps stopping, a download is waiting for a new link, a queue is about to run a finish action, or a restart is needed after you saved a setting. See [Troubleshooting](../troubleshooting/app.md).

## Next steps

- [Queues and schedules](queues-and-schedules.md)
- [Categories](categories.md)
- [Keyboard shortcuts](shortcuts.md)
