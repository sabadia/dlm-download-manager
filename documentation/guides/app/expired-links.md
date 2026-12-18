# Expired links

Many sites hand out download links that stop working after a while. DLM notices when a link has died and tries to get a new one without losing what it has already downloaded.

## How DLM notices

A link is treated as expired when the server:

- answers 401, 403, 404 or 410;
- returns a web page when the file should be something else; or
- serves a different file than before (another size, or a changed strong ETag).

The download then shows **Refreshing link** or **Waiting for a link** instead of **Failed**, and the failure reason, if it comes to that, reads **Link expired**.

## How DLM gets a new link

When **Refresh > Auto** (`refresh.auto`, on by default) is on, DLM works through a list of strategies in order. The default list is:

1. **origin-redirect**: ask the original address again. Many sites answer with a redirect to a fresh signed link.
2. **page-reload**: open the original page in the daemon's headless browser and look for the file again.
3. **extension-capture**: wait for the browser extension to hand the download over again. You do this by opening the page the file came from.

Two more strategies exist but are not in the default list: **plugin** (a [plugin](manage-tools.md#plugins) supplies the link) and **manual** (wait until you set one yourself). The strategies and their order are set on the **Refresh** page of [Settings](settings.md).

A new link is only used when it matches what was already downloaded: same size, same strong ETag and the same announced file name. Then the download carries on from where it stopped. If it does not match, **Refresh: on mismatch** decides:

| Choice | Result |
|---|---|
| `fail` (default) | Reject the link; the download fails. |
| `restart` | Throw away the partial data and download again. |
| `ask` | Wait for your decision. |

## When the app asks for your help

With the **extension-capture** or **manual** strategy, the download waits in **Waiting for a link**. The app tells you in three ways:

- A banner at the top of the window, **Waiting for a new link**, with the line "name stopped because its link expired. Open the page it came from in your browser: the extension hands the download to DLM again." Up to three are shown, then "N more downloads wait for a new link".
- A desktop notification, **Waiting for a new link**, if notifications are on.
- The badge **Waiting for a link** on the card.

Choose **Open the page** to open the download's source page in your browser. With the extension installed, it spots the same file and hands the fresh link to DLM. See [Expired links in the extension](../extension/expired-links.md). A download that has no page address cannot be listed here.

The wait ends after **Refresh: await timeout** (`refresh.awaitTimeout`, 10 minutes) for the extension strategy. The manual strategy has no timeout. **Refresh: max attempts** (`refresh.maxAttempts`, default 3) bounds how many times DLM tries without making progress.

## Do it yourself

In the download's details pane, open the **Link** tab.

| Control | What it does |
|---|---|
| **Current link**, **First link**, **Page**, **Referrer**, **Mirrors** | What DLM has on record. |
| **Renew link now** | Start the refresh chain at once. Disabled when the download is **Completed**. |
| **Wait for a new link** | Put the download in **Waiting for a link**. Enabled when it is **Failed** or already waiting. |
| **Replace link…** | Paste a new address under **New link**. Enabled when the download is queued, paused, waiting for a link or failed. The daemon checks that it matches the file; if it is not the same file, the download starts again from the beginning. |

The same first action is available from the toolbar and right-click menu as **Get a new link** for any unfinished downloads you have selected. The toast says **Asking for a new link**.

The **Link renewals** history below lists each attempt with its strategy and **Cause**. If nothing has happened yet it says **The link has not needed renewing.** The **Events** tab also shows refreshes since the app connected.

## Next steps

- [Video and streams](video-and-streams.md)
- [Link refresh in the daemon](../daemon/link-refresh.md)
- [Settings](settings.md)
