# Expired links

Some download links stop working after a while: they are signed, single-use or tied to your session. This page explains how the extension helps DLM get a fresh link without you starting the download again from scratch.

How DLM itself handles expiry (automatic strategies, history) is in [Link refresh](../daemon/link-refresh.md), and the app's side is in [Expired links in the app](../app/expired-links.md). This page is about the browser.

## What you see

When a download's link expires and DLM cannot renew it by itself, the task stops with the status **Waiting for a new link** (shown in the extension as the same words) and DLM waits for a matching download to be captured again.

The extension looks for such tasks every half minute (an alarm; Chrome's shortest repeating alarm is 30 seconds). For each new one it shows a notification:

- Title: the file's name (or **Download** if DLM has none).
- Message: **Link expired: click to open the page** when it knows the page the download started from, or **Link expired: open the page you started it from** when it does not.

Nothing opens by itself. **Click the notification** to open the page in a new tab. Each task is announced once; if it is still waiting a week later you are told again.

## Renewing the link

1. Click the notification, then sign in or click the download on the page as you normally would.
2. The extension sees the browser start the download. Because DLM is waiting for a download from that site, the extension takes it **whatever your rules say** about size, type, site lists and ask-first, and sends it to the DLM server that is waiting. If more than one task waits on that site it picks the one whose file name or size matches; otherwise DLM decides by the file.
3. DLM replaces the link of the waiting task and queues it again. The notification reads `Renewed the link of "name" in DLM.` The status goes through **Renewing the link** and back to **Downloading**, resuming where it stopped.

The extension keeps looking for that renewing download for up to an hour after it last saw the task waiting, then forgets it.

A renewal is taken even when **Take over browser downloads** is off, and whatever the size, type and site rules say. Things that still win over it: holding the bypass key (Alt by default), a private window when private windows are not allowed, addresses DLM cannot fetch (`blob:`, `data:`), and methods other than GET or a small POST.

If the download you start is not the file DLM is waiting for, the extension does not create a new task. The task keeps waiting, the browser downloads the file, and you see `DLM could not take "name", so the browser is downloading it. It is not the download DLM is waiting for.`

## Settings

In the options, **Notifications and extras**:

- **Look for expired links and tell me** (on by default). Off, the extension stops polling and no renewal is armed.
- **Show notifications** must also be on to see the notification (turning it off silences it, but renewals that you start yourself still work while polling is on).

The check covers every server the extension can reach: your local DLM and any [remote targets](remote-targets.md) that have a token. It does not wake the browser helper each time; it uses the address that worked last.

## If it does not work

See [Troubleshooting](../troubleshooting/extension.md#no-notification-for-an-expired-link).

## Next steps

- [Link refresh in the daemon](../daemon/link-refresh.md)
- [Rules](rules.md)
