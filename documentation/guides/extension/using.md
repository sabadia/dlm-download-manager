# Using the extension

This page covers everyday use: what happens to downloads you start in the browser, the toolbar button, the right-click menu, magnet links, notifications and shortcuts. It assumes you have [installed](install.md) and [paired](pairing.md) the extension.

## What the extension does

- **Takes over browser downloads.** A download that starts in the browser is cancelled in the browser and handed to DLM, with the page address, referrer and the cookies of the file's own site so a sign-in is not lost. Which downloads it takes is up to your [rules](rules.md).
- **Lists the files of the page** you are on, with sizes, so you can pick what to download: the [Files panel](#the-files-panel).
- **Adds from the right-click menu** and takes magnet, eD2K and `.torrent` links.
- **Recognises videos and streams**: [Video and streams](video-and-streams.md).
- **Renews expired links**: [Expired links](expired-links.md).

Safari cannot take over browser downloads (it has no API for it). Use the menu and the Files list there.

## What happens to a download

1. You click a download link in the browser.
2. The extension checks it against your rules (is interception on, is the site excluded, is the file big enough, and so on).
3. If DLM takes it, the extension cancels and erases the browser's own download and sends it to DLM. A notification says `Sent "name" to DLM.`
4. If DLM cannot take it (not connected, refused), the browser downloads the file after all, and the notification says `DLM could not take "name", so the browser is downloading it.` with a reason: `DLM is not connected.`, `DLM did not accept it.`, `It was started in a private window; start it again there.` or `The browser could not start it again; open the link once more.`

If DLM cannot be reached at all when the download starts, the extension leaves the download alone, so nothing is lost, and shows no notification. (The **DLM is not connected.** notification is for a routed or remote target, or a renewal, that cannot be reached.)

If DLM already has the file, the notification reads `"name" is already in DLM. Click to add it again.` Click it to add a second copy on purpose (it stays clickable for 5 minutes).

### Keep one download in the browser

Hold **Alt** (**Option** on a Mac) while you click. The key can be changed to **Shift** or switched off in the options ([Rules](rules.md#key-that-keeps-a-download-in-the-browser)). A download that opens in a new tab (`target="_blank"`) is a known exception: the key press is not seen there.

### Ask before sending

With **Ask before sending** on, a small window opens for each download: `Download "name" from host with DLM?` with three buttons:

- **Download with DLM**
- **With the browser**
- **Always for this site**: sends this one and adds the site to **Sites to always take**.

If you close the window, or do not answer within two minutes, the browser downloads the file.

## The toolbar button

Click it to open the **Files on this page** list. By default this is a side panel (a sidebar in Firefox); you can switch to a popup in the options. The button also tells you things at a glance:

| Badge | Meaning |
|---|---|
| A number | On a page with files: how many candidate files the page offers (the panel may list fewer once their sizes are checked). Otherwise: how many downloads this browser session has sent to DLM (up to `99+`) |
| `…` | Waiting for you (pairing, or access to be allowed) |
| `!` (amber) | DLM is not running, or cannot be reached |
| `!` (red) | A problem to fix: no host installed, token refused, version mismatch |
| (none) | Connected and nothing to report, or **Show the badge** is off |

Hover the button for the full state text, for example `Connected to DLM 0.9.2.` The messages are listed in [Troubleshooting](../troubleshooting/extension.md).

## The Files panel

The panel lists the downloadable files, videos, audio and streams of the current tab. It follows the active tab. A page the browser keeps closed to extensions (browser pages, the extension store) shows **DLM cannot see files on this page**.

![The downloads list in the app](../../images/macos/downloads_light.png)

*The downloads then appear in the app, where you manage them.*

Top row: the connection (**Connected**, **DLM is not running**, or **Set up**), a refresh button (**Check again**), and a **More** menu with:

- **Send this site's cookies to DLM**: asks first, naming the site and how many cookies (`{count} cookies of {host} will be sent to DLM, so its downloads and its browser are signed in as you are here. DLM keeps them until you remove them in the app.`). Only on your click.
- **Open this page in DLM's browser** and **Download this page with yt-dlp**: see [Video and streams](video-and-streams.md).
- **Settings**: the options page.

Below: a search box, type chips (**All**, **Video**, **Audio**, **Archive**, **Document**, **App**, **Stream**, **Other**; only types present are shown, each with a count), **Sort by** and **Name files after**.

Each row has a tick box, a type icon, the name, then size, extension and host. Click the name to rename it before sending. The arrow button **Download** sends that file; the row's menu has **Download with DLM's browser**, **Choose quality…** (streams and YouTube pages) and **Copy link**.

Tick several rows and a bar appears: **Download N · size**, a **Queue** picker (when DLM has more than one queue) and **Add paused**. When something fails the panel says `Could not send: reason`.

Sizes are found by the extension asking each file's own server for its headers (a `HEAD` request, or a request for one byte). Only links that look like downloads are checked (a file extension, the `download` attribute, or download wording), at most 60 per page and four at a time. A link whose size cannot be found is not listed. How file names are chosen: [Rules and naming](rules.md#files-panel).

## Right-click menu

Right-click a link, selection, image, audio, video or the page itself. Each place has its own entry:

| You right-click | Entry |
|---|---|
| A link | **Download link with DLM** |
| Selected text (a link written as text) | **Download selection with DLM** |
| An image | **Download image with DLM** |
| Audio | **Download audio with DLM** |
| Video | **Download video with DLM** |
| The page background | **Download page with DLM** and **Download all links with DLM** |

Each entry opens a submenu with the queues of your DLM (the main queue if the list cannot be read) and a tick box **Add paused**, which sends the download in the paused state. **Download all links with DLM** opens a **Links on this page** page where you can filter by **Extensions**, a **Pattern** (a regular expression, up to 200 characters), **Minimum size in bytes**, use **Check sizes** (asks DLM about up to 8 links at a time), choose with **Select all** / **Select none**, and press **Download selected with DLM**.

The queue list is built when the browser starts and when DLM becomes reachable.

## Magnet, eD2K and torrent links

A real click on a `magnet:` or `ed2k:` link is sent to DLM, so the browser does not ask to open another application. The same rules apply as for downloads (interception on, private windows, the bypass key, excluded sites); if DLM does not take it, the browser gets it as before. A `.torrent` file you download is added as a torrent. See [Torrents](../app/torrents.md).

## Notifications

Notifications tell you: a download was sent, failed or is a duplicate; a link expired; and what the interception switch is now. **Show notifications** silences the first four; the interception-switch notice and the right-click menu's *Sent 1 to DLM* notice are always shown. Clicking an **already in DLM** or **Link expired** notification acts on it, as described above and in [Expired links](expired-links.md).

## Keyboard shortcuts

| Shortcut | Action |
|---|---|
| ++alt+shift+d++ | Open the files of this page (panel or popup) |
| ++alt+shift+i++ | Turn download interception on or off. A notification says `DLM takes over browser downloads again.` or `DLM leaves browser downloads alone until you turn it on again.` |
| ++alt+shift+o++ | Open the DLM options |

On a Mac, ++alt++ is ++option++. These are the suggested keys; your browser's shortcut settings can change them (in Chrome `chrome://extensions/shortcuts`; in Firefox, **Manage Extension Shortcuts** in the add-ons page).

## Next steps

- [Rules: when to take a download](rules.md)
- [Video and streams](video-and-streams.md)
- [Remote targets](remote-targets.md)
