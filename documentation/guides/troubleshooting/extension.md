# Troubleshooting the extension

Find your symptom below. The messages quoted are the extension's own words: hover the toolbar button, open the Files panel or the options page to read the current one. Problems with DLM itself are in [App troubleshooting](app.md) and [Daemon troubleshooting](daemon.md).

First, two quick checks:

- Open the options page. The **Set up DLM** card ticks what is done and shows what is not.
- **Copy diagnostics** (bottom of the options page) gives text for a bug report: versions, connection state, settings and recent log lines. It holds no token, cookie or password, but it does hold your server addresses, site rules and recent download addresses: read it before posting it.

## The extension cannot find the app

The state line shows one of these.

### `DLM is not set up for this browser. Install DLM and choose Install under Manage ▸ Access.`

No browser helper is registered for this browser. In the DLM app open **Manage, Access**, in the **Browser extension** card tick your browser's row and press **Install**. Or run `dlm native-host install`, then `dlm native-host status` to confirm:

```text
BROWSER   STATUS     MANIFEST                                                        REGISTRY
chrome    installed  .../Google/Chrome/NativeMessagingHosts/dev.sabadia.dlm.json
chromium  absent     ...

The REGISTRY column is filled on Windows only.
```

The helper is registered only for Chrome, Chromium, Edge, Brave and Firefox, and only for the user the daemon runs as. Opera and Vivaldi are not covered: use [Remote targets](../extension/remote-targets.md). After registering, restart the browser if it still does not see it.

### `DLM does not accept this extension. Reinstall the DLM host from the DLM app.`

The helper exists but does not list this extension's id. This happens with an extension build that is not the published one (a different id), or a registration written for another id. Press **Install** again in **Manage, Access**. For your own build: `dlm native-host install --extension-id ID` and add its origin to `server.allowed_origins`.

### `The DLM host failed: …`

The helper started and failed or exited. The text after the colon says why. Common reasons: the `dlm` binary was moved or deleted after you registered the helper (register again), or the helper could not read DLM's configuration. If the message is `The DLM host did not answer within 20 s.`, the helper was too slow to start; on a Mac the first start can wait for a permission the system asks for. Allow it, then press **Check again**.

### `DLM is not running. Start the DLM app.`

The helper works but no daemon answers. Start the DLM app (or `dlm serve`). The toolbar badge shows an amber `!`.

### `DLM is running but this browser cannot reach it. Check the address and certificate.`

The helper reported the daemon's address but the browser could not call it: a self-made HTTPS certificate the browser does not trust, or a firewall or proxy in the way.

### `Allow this extension to talk to DLM at …` with **Allow access**

The browser has not yet let the extension reach this address (Firefox asks first). Press **Allow access**, or **Allow access to every site** on the setup card.

## Pairing is stuck

- **Waiting for you to answer in the DLM app…** for a long time. The approval dialog (**Allow a browser extension?**) is in the app, not the browser. Bring the app to the front; a notification **A browser extension wants to connect** may have been dismissed. Or run `dlm pairing list` and `dlm pairing approve ID`. The request lives only 2 minutes.
- **The request ran out of time. Choose Connect to try again.** You did not answer within 2 minutes. Press **Connect** again; each press makes a new code.
- **DLM refused this browser. Choose Connect to try again.** You pressed **Deny**, or ran `dlm pairing deny`.
- **Could not connect: …** The text says why. `origin_not_allowed` means the helper refuses this extension (see above). A message that 5 pairings already wait for an answer means 5 requests are waiting in DLM; answer or let them expire.
- **The pairing was approved but the token did not arrive. Pair again.** The one-time token had already been taken, or was not fetched within 5 minutes and was revoked. Pair again.
- **The code in the app is different from the one in the browser.** Press **Deny**. Do not allow a request whose code you do not recognise.
- The **Connect** button is missing: it is shown only while the state needs pairing. If the state is **DLM no longer accepts this browser. Connect again.**, the token was revoked; press **Connect**.

## `DLM no longer accepts this browser. Connect again.`

Its token was revoked (in **Manage, Access** or with `dlm token rm`) or the DLM data was reset. Pair again. See [Pairing](../extension/pairing.md).

## `This extension and DLM do not match. Update the older one.`

Shown as one of two precise messages: `DLM 0.6.0 or newer is needed. Update the DLM app.` or `DLM needs a newer version of this extension. Update the extension.` Update whichever is older; see [Install](../extension/install.md#update).

## Downloads are not taken over

Work through this list. Each item is a reason in [Rules](../extension/rules.md#how-a-download-is-decided).

1. **Is it connected?** If DLM is not connected, the extension leaves downloads alone on purpose, so nothing is lost.
2. **Is interception on?** **Take over browser downloads** in the options, and ++alt+shift+i++ toggles it (a notification tells you the new state).
3. **Did you hold Alt** (or Shift, if you changed the key) while clicking?
4. **Is the file smaller than 1,000,000 bytes** (or your value)? Lower **Leave files smaller than this (bytes)**.
5. **Is the site in Sites to leave in the browser?** It matches the address, its redirect target and the page you were on.
6. **Do the extension and type lists exclude it?** A file that does not state its extension or type never matches a list that is set.
7. **Is it a private window?** Off by default: **Also take downloads from private windows**.
8. **Is it a `blob:` or `data:` address, an upload form, or a non-GET request?** Those stay in the browser.
9. **Is it Safari?** Safari cannot take over downloads at all. Use **Download link with DLM** and the Files list.
10. **Did it open in a new tab?** The Alt key is not seen there, but the rules still apply. If a rule seems ignored, check the options saved: press **Save**.

If it is taken but then the browser downloads it anyway, read the notification: `DLM could not take "name", so the browser is downloading it.` plus the reason (`DLM is not connected.`, `DLM did not accept it.`).

## The same file came twice

`"name" is already in DLM. Click to add it again.` is a duplicate notice, not an error. DLM has it already (in the list or the archive).

## The side panel or Files list is empty

- **DLM cannot see files on this page.** Browser pages (`chrome://`, `about:`), the extension store and other closed pages cannot be read by extensions. Open an ordinary web page.
- **No files found on this page** Files appear when the page offers downloads, videos or audio. Press **Check again** (the refresh button) after the page has loaded; the list updates every two seconds.
- **A file you expect is missing.** The panel lists a file only when its size is known. It asks the file's server for the size, but only for links that look like downloads (a file extension, a `download` attribute, download wording), at most 60 per page. A server that needs a sign-in the extension cannot use, or one on another site that needs cookies, is not listed. Images are not listed unless they have a `download` attribute.
- **Streams:** see [Videos and streams](../extension/video-and-streams.md). Segments are folded into their playlist.
- **A protected-video notice** means DRM: DLM cannot download it.
- **Nothing happens when I click Download.** The **Download** buttons are disabled until the state is **Connected**; the panel says `Connect DLM to download these files.` with a **Set up** button.
- **The toolbar button does nothing (Safari).** The default **Open the Files list as: Side panel** does not exist in Safari; set **Popup** in the options. Not verified on a Mac; see [Browser differences](../extension/browsers.md#safari).

## The extension disappeared or stopped after a restart

On Chromium browsers the extension runs from the folder you unzipped. If you deleted or moved it, load it again with **Load unpacked**. The browser also shows a notice about developer-mode extensions at every start; that is expected.

## `DLM refused requests from this browser's address, …`

The daemon answered `cross-origin request rejected`. Add the address shown to `server.allowed_origins` (in the app: **Manage, Daemon**), save and restart DLM. Always needed for Safari; for Chrome and Firefox only if you use another build of the extension. See [Remote targets](../extension/remote-targets.md#cross-origin-request-rejected).

## A remote server will not connect

- `The server did not accept this token.` The token is wrong or revoked. (A read-only token is accepted here but every download is then refused with `auth.read_only`: make an admin token.) Make a new one.
- `The server cannot be reached: …` Check the address, the port, the firewall and whether the server runs over https.
- `The browser did not allow access to this address, so the server was not added.` You declined the permission prompt. Press **Add server** again and allow it.
- `Enter the token of this DLM server.` A server is in the list with **No token**. Add it again.

## No notification for an expired link

Check **Look for expired links and tell me** and **Show notifications** in the options, that the system lets your browser show notifications, and that DLM shows the download as **Waiting for a new link**. See [Expired links](../extension/expired-links.md). Safari has no notifications.

## Still stuck

1. Press **Copy diagnostics** in the options and read it: it shows the connection state and the last log lines.
2. Check DLM itself: `dlm --server http://127.0.0.1:PORT version` (see [CLI guide](../command-line.md)).
3. Open an issue on [the extension's tracker](https://github.com/sabadia/dlm-extension/issues) and paste the diagnostics. Report security problems privately, see [Reporting](../../project/security.md).
