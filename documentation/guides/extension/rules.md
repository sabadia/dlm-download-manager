# Options and rules

This page documents the extension's options page section by section, with every default, and explains exactly how the rules decide which browser downloads DLM takes over.

Open the options with right-click on the toolbar button then **Options**, ++alt+shift+o++, or **More** then **Settings** in the Files panel. The page is titled **DLM options**: *Choose where downloads go, which ones DLM takes, and how the Files panel works.* A side list jumps to **Get started**, **Servers**, **Files panel**, **When to take downloads**, **Sites and routing** and **Advanced**.

Settings are kept in the browser's local storage and are never synced between devices. Press **Save** after changing the Files panel, rules, notification and routing sections of the options page; the Files panel's sort and naming also save as you change them in the panel.

## Defaults at a glance

| Option | Default |
|---|---|
| Take over browser downloads | on |
| Leave files smaller than this (bytes) | `1000000` |
| Sites to leave in the browser | none |
| Sites to always take | none |
| Only these extensions | none (every extension) |
| Only these types | none (every type) |
| Key that keeps a download in the browser | Alt |
| Queue downloads are added to | Main queue |
| Ask before sending | off |
| Also take downloads from private windows | off |
| Show the badge | on |
| Show notifications | on |
| Send mirror links from download pages | off |
| Look for expired links and tell me | on |
| Open the Files list as | Side panel |
| Name files after | Page title |
| Sort by | Largest first |
| Follow redirects to the real file | on |

## Get started

The **Set up DLM** card: the five steps (install the app, register the browser helper, connect, allow access, check the connection) and the **Connect** panel. See [Install](install.md) and [Pairing](pairing.md). It checks again by itself every few seconds while setup is unfinished.

## Servers

The **DLM servers** card: **DLM on this computer** and any servers you add by address and token. See [Remote targets](remote-targets.md).

## Files panel

The **Files panel** card: *The toolbar button lists the files of the page you are on, with their sizes.*

- **Open the Files list as**: **Side panel** or **Popup**. *The side panel stays open while you browse. Firefox shows it as a sidebar.* Safari has no side panel; see [Browser differences](browsers.md#safari).
- **Name files after**: **Page title** or **File name**. With the page title, a file is named after the page plus its extension (a video page is always named after the video). When several files would get the same name, later ones get the name of their own link in brackets, then a number. With **File name**, or when the page has no usable title, a file keeps the name the server gives or the last part of its address. Names are cleaned: characters a file system refuses and misleading characters are removed, `|` and `:` become a dash, and a name is at most 120 characters. This setting also names a file added from the right-click menu (only when the link has an extension).
- **Sort by**: **Largest first**, **Smallest first**, **Name**, **Type**.
- **Follow redirects to the real file**: *Links that forward to another address are checked, and sent, at their final address.* DLM follows redirects either way.

## When to take downloads

The **When to take a download** card: *Which browser downloads DLM takes over.*

### Take over browser downloads

The master switch. Off, nothing is taken over and magnet clicks go back to the browser. ++alt+shift+i++ flips it.

### Leave files smaller than this (bytes)

Default `1000000`. Files smaller than this stay in the browser. Enter a whole number; otherwise the field says `Enter a whole number of bytes, for example 1000000.` A size the browser does not know (reported as `0` or `-1`) is **not** treated as small.

### Sites to leave in the browser

One site per line. A site includes its subdomains (`example.com` covers `files.example.com`). Hint: `One site per line. A site includes its subdomains.` Write names such as `example.com`; a scheme, port, path or leading `*.` is stripped; a bare name such as `com` is refused (`Not a valid site name: com. Use names such as example.com.`), `localhost` and addresses are fine.

A rule matches the address the download started from, the address it ended at after redirects, **or** the page it was started on.

### Sites to always take

The same format. A download from these sites is taken whatever the size and type lists say, and without asking first. A site that is also in the exclude list stays excluded.

### Only these extensions / Only these types

- **Only these extensions**: for example `zip, pdf` (no dot).
- **Only these types**: MIME types, or a type and a slash for a group: `video/mp4`, or `video/` for every video. Error text: `Not a valid type: x. Use video/mp4, or video/ for every video.`

Empty means everything. If you fill one list, a download must match it. If you fill both, matching either is enough. A download that does not say its extension or type does not match a list that is set.

### Key that keeps a download in the browser

**Alt** (default), **Shift** or **No key**. Hold it while you click. This works from real clicks and key presses only; a page cannot fake it. It does not apply to downloads that open in a new tab.

### Queue downloads are added to

Default **Main queue**. Pick one of the queues of your DLM (the list needs DLM to be reachable). *Applies to downloads of the server this browser uses by default. If the queue is later deleted, downloads go to the main queue.* The choice is stored per server.

### Ask before sending

Off by default. Opens a small window per download; see [Using the extension](using.md#ask-before-sending).

### Also take downloads from private windows

Off by default. When off, a download in a private window stays in the browser and **no cookies are read** from that window. When on, the window's own cookies are used.

## How a download is decided

The first matching rule wins, in this fixed order:

1. The extension's own downloads (a fallback it started) stay in the browser.
2. Addresses DLM cannot fetch (`blob:`, `data:`) stay. Only `http`, `https` and `ftp` are taken.
3. A method other than GET stays in the browser, except a small POST (text body, at most 256 KiB, not a multipart upload) whose response looks like a download.
4. **Take over browser downloads** off: stays.
5. Private window and private windows not allowed: stays.
6. The bypass key held: stays.
7. A site in **Sites to leave in the browser**: stays.
8. A site in **Sites to always take**: taken now (no size, type or ask check).
9. Smaller than the minimum size: stays.
10. Not matching the extension or type lists: stays.
11. **Ask before sending** on: ask. Otherwise: taken.

!!! note "An expired download overrides this"
    When DLM has a download waiting for a fresh link and you start the matching download from its page, the extension takes it whatever the size, type and site rules say. See [Expired links](expired-links.md).

## Notifications and extras

The **Notifications and extras** card:

- **Show the badge**: the toolbar badge, see [Using](using.md#the-toolbar-button).
- **Show notifications**: sent, failed and duplicate downloads, expired links. (The switch-shortcut notice and the right-click menu notice are always shown.)
- **Send mirror links from download pages**: off by default. When a download page lists mirrors of the file you started, they are sent along so DLM can use them. Mirror links are sent only when this option is on. A checksum printed next to a link, which is noticed even with this option off (SHA-256, SHA-1 or MD5) is also noticed; you review it before it is sent. The review window reads `Expected sha256 …` and `Also from these mirrors: host, host.`, with **Send with this** and **Send without it**. A hint is used only for a download that started on the page that showed it.
- **Look for expired links and tell me**: on by default. Every half minute the extension asks DLM for downloads **Waiting for a new link**. See [Expired links](expired-links.md).

## Sites and routing

**Sites that use another DLM**: *Downloads from these sites, and their subdomains, go to the DLM chosen beside them. Every other site goes to the active one.* Press **Add a site**, type the site, choose a **DLM** (a server from **DLM servers**). The longest matching site wins. A remove button sits on each row. See [Remote targets](remote-targets.md).

## Advanced

**Advanced and diagnostics**:

- **Export settings** saves `dlm-settings.json`. **Import settings** reads one. *The file has no token. Remote servers need their token again.* An import cannot redirect a server you already trust to another address: a changed or new server gets a new identity and no token and is not active, and servers not in the file are removed along with their tokens. An import from a newer extension is refused (`That file was saved by a newer version of the extension.`).
- **Diagnostics** (a separate card at the foot of the page): **Copy diagnostics** copies a report for a bug report: versions, connection state, settings and recent log lines (up to 200, kept for the browser session). It contains no token, cookie or password (tokens, authorization and cookie headers and secret parts of addresses are removed), but it does contain your server addresses, site rules and the addresses of recent downloads: read it before posting it publicly.

## Next steps

- [Using the extension](using.md)
- [Remote targets](remote-targets.md)
- [Privacy](privacy.md)
