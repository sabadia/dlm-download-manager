# Browser extension

The DLM browser extension sends downloads, videos, magnet links and torrents from your browser to DLM, so they are managed in one place with queues, resuming and speed limits. This section is for anyone who browses and downloads; it assumes you have, or will install, DLM itself.

Current version: **0.4.0**. Works with Chrome and other Chromium browsers (Edge, Brave, Chromium), Firefox, and, as a limited preview, Safari on macOS.

## What it does

- **Takes over browser downloads.** A download that starts in the browser goes to DLM instead, unless the file is small, the site is excluded, or you hold **Alt**. You set the rules: [Options and rules](rules.md).
- **Lists the files of the page you are on** with their sizes in a side panel, so you can send several at once: [Using the extension](using.md#the-files-panel).
- **Adds from the right-click menu**, including to a chosen queue or paused: [Using](using.md#right-click-menu).
- **Handles magnet, eD2K and torrent links** without the browser asking to open another application.
- **Understands streams and YouTube**, with a quality choice: [Videos and streams](video-and-streams.md).
- **Passes what DLM needs**: the page address, the referrer, the cookies of the file's own site, and a fresh link when an old one expired: [Expired links](expired-links.md).
- **Sends to a DLM on another computer**, or different sites to different servers: [Remote targets](remote-targets.md).
- **Collects nothing.** No analytics and no account: [Privacy](privacy.md).

## How it connects

```mermaid
flowchart LR
    B[Browser extension] -- "Native Messaging: where is DLM, pair" --> H["dlm native-host"]
    B -- "HTTP with its own token" --> D["DLM daemon"]
    H --> D
    A["DLM app"] -. "you approve the pairing here" .-> D
```

The extension finds DLM on your computer through a small helper that browsers start (`dlm native-host`), pairs once with a code you approve in the app, and then talks to DLM's REST API with a token of its own that can hand downloads over, follow, pause and resume them, and import cookies, but cannot change settings or delete anything. Details: [Pairing](pairing.md).

## Get going

1. [Install the extension](install.md) in your browser.
2. [Pair it](pairing.md) with the DLM app.
3. Click a download link. Or open the toolbar button and pick files.

## All pages

| Page | What is in it |
|---|---|
| [Install](install.md) | Per-browser steps, updating, uninstalling |
| [Pairing](pairing.md) | The six-digit code, revoking access |
| [Using the extension](using.md) | Takeover, toolbar button, Files panel, menus, shortcuts |
| [Options and rules](rules.md) | Every option and default; how a download is decided |
| [Videos and streams](video-and-streams.md) | Streams, qualities, YouTube |
| [Expired links](expired-links.md) | Getting a fresh link into DLM |
| [Remote targets](remote-targets.md) | DLM on another computer, routing, Safari |
| [Browser differences](browsers.md) | Chrome-family, Firefox, Safari |
| [Privacy and permissions](privacy.md) | What is read, what is sent, why each permission |
| [Troubleshooting](../troubleshooting/extension.md) | Symptom-first fixes |

## Status

- Not in any browser store yet. Chromium browsers load it unpacked; Firefox installs a signed file; Safari needs a developer setting. See [Install](install.md).
- Safari cannot take over browser downloads and cannot pair automatically.
- The extension needs DLM 0.6.0 or newer.

The extension is open source (Apache-2.0): [github.com/sabadia/dlm-extension](https://github.com/sabadia/dlm-extension). Building it is covered in [Developers: extension](../../project/development/extension.md).
