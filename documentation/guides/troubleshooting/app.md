# Troubleshooting the app

Problems with the DLM desktop app, listed by what you see. Each entry says what is going on and what to try. For problems with the browser extension see [its troubleshooting page](extension.md); for the daemon see [Daemon troubleshooting](daemon.md); for general questions see [Troubleshooting](index.md).

## Collect information first

### Copy diagnostics

Open **Manage > About** and choose **Copy diagnostics** in the **Support** group. The app puts on the clipboard, with secrets removed:

- the app version and the system (OS and locale);
- the connections it knows: name, kind, host and port, and whether a certificate is pinned, but no tokens;
- the daemon's system information, as `dlm system info` shows it;
- the last 500 lines of the app log.

Paste it into a bug report. It does not include your download list, but log lines can mention file names or addresses, so read it before you share it.

### Where the logs are

| System | App data folder |
|---|---|
| macOS | `~/Library/Application Support/dlm` |
| Windows | `%LocalAppData%\dlm` |
| Linux | `$XDG_DATA_HOME/dlm`, usually `~/.local/share/dlm` |

- `logs/dlm-app.log`: the app's log. It rotates at 1 MiB and keeps five files.
- `logs/crash-<time>.txt`: a report written when the app itself crashes. The ten newest are kept.
- `daemon/data/logs/dlm.log`: the daemon's log. You can read it in the app under **Manage > Daemon > Log**, with a level filter and a search box.

Logs hold file names and addresses of downloads. Look at a log before you share one.

## The app does not start downloading

### "Cannot reach the download service"

The app could not connect to its daemon. Choose **Try again**. If you use your own computer's daemon, open **File > Setup and health check…** or **Manage > Daemon** and look at the log. If you use a remote server, check that it is running and that the address and port are open. See [Remote daemons](../app/remote-daemons.md).

If a remote server is down and you want to carry on, open **Manage > Daemon > Servers** (or use the button on the connection-error screen) and choose **Use this computer**.

### "The download service stopped unexpectedly" or "keeps stopping"

The bundled daemon crashed. The app restarts it, waiting longer each time, and downloads continue from where they were. After five crashes within two minutes it stops trying and shows **The download service keeps stopping** with **Restart service**. Check the daemon log for the cause. Copy the diagnostics and report it if the log does not explain it.

### "The download service is not ready yet"

It is still starting. Wait a moment and try again.

### "The access token was refused"

The saved token for this connection was revoked, replaced or is wrong. For a remote server, make a new token with `dlm token add` and add the server again. For this computer's daemon, close and reopen the app. If you replaced the main token on **Manage > Access**, other clients need the new one.

### "This version of the app cannot talk to that service"

The app and the daemon are too far apart in version. Update whichever is older. **Manage > About** shows both versions and says, for example, **The service is older than this app supports.** The banner **The server is older than this app** with **Restart the server** appears when an already-running daemon is older than the one bundled with the app.

### The certificate warning

**Trust this server?** appears the first time you connect to an HTTPS server. **The server's certificate is different from the one you trusted** means the certificate changed. Continue only if you know why. See [Remote daemons](../app/remote-daemons.md).

## A single download has a problem

| What you see | What it means and what to do |
|---|---|
| **Network problem** | The connection broke. DLM retries by itself a few times (**Retry: task attempts** in [Settings](../app/settings.md)). Press **Resume** or **Retry** to try now. |
| **Link expired**, **Waiting for a link** | See [Expired links](../app/expired-links.md). |
| **Not enough disk space** | Free space in the download folder or change **Download dir**. |
| **The server refused the request** | The site said no: it may need a login or cookies, a **Referrer**, or the right **User agent**. See [Manage tools](../app/manage-tools.md) and [Adding downloads](../app/adding-downloads.md). |
| **File does not match its checksum** | The file differed from the checksum you gave on every attempt (DLM deletes a mismatching file and downloads again before it gives up). Check the checksum, or the link. |
| **A step after the download failed** | A post-processing action failed. The download's **Overview** tab shows the message. |
| **Flagged by the virus scan** | Your scanner reported the file. The file is deleted unless you set the action to keep it. |
| A download stays in **Queued** | Its queue is **Stopped**, outside its schedule, over its quota, or already running as many downloads as **Max concurrent downloads** allows. Open the queue page. |
| A speed far below your line | Check the speed limits: the download's, its queue's and the global one, and whether **Turbo** might help. A speed profile may also be active. |
| A video page downloads as a small HTML file | Choose **A video or audio page (yt-dlp)** in **More options**. See [Video and streams](../app/video-and-streams.md). |
| **No browser is available…** | Install Chrome, Chromium, Edge or Brave on the daemon's computer. |
| A download fails with a certificate error | The server's certificate is not trusted by the daemon. Do not turn off **Tls verify** unless you accept the risk. |

Select a failed download and read the **Overview** tab: the red box shows the message, the error code and whether trying again may help, with a **Copy** button.

## The window and the app itself

### Closing the window does not stop DLM

That is by design when **Keep DLM running in the background** is on. Use **Quit DLM** in the tray or menu-bar icon. See [System integration](../app/system-integration.md).

### The tray icon is missing

Some Linux desktops do not show tray icons. The app then quits when the window closes.

### Global shortcuts do nothing

On Wayland the system does not allow them. See [Keyboard shortcuts](../app/shortcuts.md#global-shortcuts).

### A restart is needed

A banner says **A restart is needed** with **Restart DLM** after you save a setting that only applies on restart. Choose it. Running downloads are requeued and start again after the restart.

### My settings page says "Needs restart" or the save was refused

If the daemon rejects a value, the message is shown beside the field. If you see that settings changed elsewhere, your edits are kept on top of the latest version; review and save again.

### The app does not find the bundled daemon

The app uses the first it finds of: the file named by `DLM_DAEMON`, a newer server it downloaded earlier, the copy bundled inside the app (`bin/dlm`), and `dlm` on your `PATH`. A broken installation can be repaired by reinstalling. See [Install](../../install.md).

## Web version

- A blank page or a 403 page that says the web UI is off for this connection: you are not on the daemon's computer and no web password is set. See [Reach the web version from other computers](../web/remote-access.md).
- **Too many attempts. Wait a little, then try again.**: wait; the delay grows with each failed sign-in.
- Text in some scripts shows as boxes: the web version ships Latin fonts only. See [The web version](../web/index.md).

## If nothing helps

Copy the diagnostics, note what you did, and report an issue. See [Troubleshooting](index.md) and [About](../../project/about.md).

## Next steps

- [Remote daemons](../app/remote-daemons.md)
- [Manage tools](../app/manage-tools.md)
- [Known limitations](../../project/roadmap.md)
