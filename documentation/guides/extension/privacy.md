# Privacy and permissions

This page says what the extension reads, where that data goes, what it keeps, and why it asks for each permission. The short version: no analytics, no telemetry, no account and no server of the extension's makers. It talks to your DLM and, to read a file's size, to the file's own server. Both statements are checked against the code below.

For the wider picture across DLM, see [Security and privacy](../../concepts/privacy.md).

## What was checked

The extension's source was read for every network call. The only places that contact a network are:

| What | Where it goes | Why |
|---|---|---|
| The DLM client (`/v1/...` requests) | The DLM you chose: this computer's daemon, or a server you added | Hand over downloads, list queues, follow waiting links |
| The Files panel's size check | The server of a file that the open page links to | Read the file's size and name: a `HEAD` request, or a request for one byte |
| Playlist and torrent fetches | The server of a stream playlist you ask to choose a quality for, or of a `.torrent` file | Read the qualities; upload a torrent that needs your cookies to DLM |

There is no analytics or telemetry library in the code and no hard-coded address of the makers (the setup card's **Get the app** link opens the DLM app's releases page on GitHub, and only when you click it). The Firefox add-on declares that it collects no data. The manifest has no `web_accessible_resources`, no `externally_connectable` and no custom content security policy, and the extension answers no message from another extension.

!!! note "The browser contacts file servers directly"
    "Nothing leaves your computer except to your DLM" is true for your data, but not word for word: when the Files panel measures a file, your browser itself asks that file's server, from your own address, and a stream playlist is fetched the same way. These are the same servers the page you are looking at already links to. Cookies go with the size check only to the page's own site (the host, its parent or sub domains), never from a private window, and addresses on this computer or the local network are checked only when the page itself is there. The answers are not sent anywhere unless you press **Download**.

## What it handles, and where it goes

- **Downloads you hand to DLM.** The address, the page it came from, the referrer, file name and size, a few request headers (`accept`, `accept-language`, `authorization`, `content-type`, `referer`; `authorization` is dropped when a redirect goes to another origin: a different scheme, host or port), the browser's user agent, and the **cookies of the download's own site** (and its parent domains) so a sign-in is not lost. Cookies are kept by DLM for that download only and removed when it completes or is deleted, or after 7 days. Private windows send **no cookies** unless you allow them. At most 200 cookies and 256 KiB go with one download. They go to the DLM that downloads it.
- **A site's cookies, when you ask.** **Send this site's cookies to DLM** sends that site's cookies after a confirmation naming the site and how many. DLM keeps them in its cookie store until you remove them in the app.
- **The page you are on.** A content script runs in every frame of every http and https page. It reads links, media elements, the page title and, near download links, text that looks like a checksum or a "mirror" link, and reports them to the extension's background. It sends nothing to a website. A second, tiny content script only reports whether Alt or Shift is held (two yes/no values, never keys or text). What the page script reads is kept in the browser's session storage: the media list is forgotten when the tab closes, and checksum and mirror hints are kept up to 10 minutes or until the browser quits. A page cannot ask the extension to do anything beyond reporting that: messages from pages are checked and capped, take the page address from the browser, not from the message, and act only on real input.
- **A token.** For each DLM server, in the extension's own storage. Stored unencrypted in the browser profile, so anyone who can read your profile can read it. Never shown again, never in a log, a notification, diagnostics or an exported settings file. The token input is a password field.
- **Settings.** Your rules, in local storage. Never synced. Exported only when you press **Export settings**; the file has no token.
- **A short log.** The last 500 lines, kept in session storage (cleared when the browser closes), with tokens, cookies, authorization headers and secret parts of addresses removed when written. **Copy diagnostics** copies it, only when you press it.

## What it does not do

- It does not send your browsing history, the pages you visit or your downloads anywhere but to your own DLM.
- It does not read pages for any other purpose and does not load code from the internet.
- It does not share anything with the makers of the extension or anyone else.

## Why each permission

| Permission | Why |
|---|---|
| `downloads` | See a download the browser starts, cancel it and hand it to DLM, or restart it in the browser if DLM cannot take it |
| `webRequest` | See the headers of a download (name, size, type), and the media a page loads, before the download starts. Observe-only in Chrome |
| `webRequestBlocking` (Firefox only) | Cancel an attachment before a download entry appears |
| `cookies` | Give DLM the sign-in of the download's own site; send a site's cookies when you ask |
| `storage` | Your settings, the token, and short-lived working state |
| `nativeMessaging` | Find and pair with the DLM app on this computer through the browser helper |
| `alarms` | Check the connection once a minute and look for expired links every half minute |
| `notifications` | Tell you a download was sent, failed, or needs a fresh link |
| `contextMenus` | The right-click menu |
| `sidePanel` (Chrome family) | The Files side panel |
| Access to all sites (`http://*/*`, `https://*/*`) | See downloads, headers and cookies on any site, run the page scanner on any page, and check the files of any page you open the panel on. Also lets the extension reach a remote DLM you add. Firefox asks for it during setup |

Host access to `http://127.0.0.1/*` and `http://localhost/*` is also listed so the extension can reach DLM on your computer.

## What DLM does with it

Data that reaches DLM is covered by [DLM's privacy statement](../../concepts/privacy.md). The extension's token has the **extension** scope: it may hand downloads over, follow, pause and resume them and import cookies, and nothing else. A leaked token is rate-limited and you can revoke it ([Pairing](pairing.md#see-and-revoke-access)).

## Questions or a concern

Report security problems as described in [Reporting a problem](../../project/security.md).

## Next steps

- [Rules](rules.md): include only the sites you want
- [Pairing](pairing.md)
