# Remote daemons

The DLM app can download through a daemon that runs on another computer, such as a NAS, a home server or a rented box, instead of the one it starts on your own machine. This page shows how to connect the app to one and what changes when you do.

## Before you start

On the remote computer you need:

1. A running DLM daemon that listens on a network address, not only on `127.0.0.1`. The daemon refuses that unless `server.allow_remote` is on and TLS is set up (`server.tls_cert` and `server.tls_key`). See [Remote access](../daemon/remote-access.md) for the steps, including `dlm tls init`.
2. An access token. On that computer run `dlm token add` (see [dlm token add](../../reference/cli.md#dlm-token-add)) and copy the secret it prints. Give the token the scope you need: an admin token can change everything, a read-only one can only watch.
3. A network route from your computer to the daemon's address and port.

Keep the token private. Anyone holding it can control that daemon.

## Add the server

1. Choose the gear button, then **Manage > Daemon**, and find the **Servers** group.
2. Choose **Add a server** and fill in:

| Field | What to enter |
|---|---|
| **Name** | A label such as `Home server`. If empty, the host name is used. |
| **Address** | A full address such as `https://nas.lan:7777`. It must start with `http://` or `https://`. Anything after the host and port is dropped. |
| **Access token** | The token from `dlm token add`. |

3. Choose **Save and use**. The app saves the server and switches to it at once.

The token is stored in the system's secure storage, not in the app's `profiles.json`. The list of servers holds only the name, address and a certificate fingerprint.

### The first time over HTTPS

If the address is `https://` with a certificate the app has not seen, it shows **Trust this server?** with the **Subject**, **Issuer**, **Valid until** and **Fingerprint**. Compare the fingerprint with the one on the server (`dlm tls init` prints it as `sha256:…`), then choose **Trust and connect**. The app remembers it. If the certificate later changes, the app refuses to connect and warns: **The server's certificate is different from the one you trusted. Do not continue unless you know it was replaced.**

Plain `http://` is possible for a trusted network, but the token and everything you download are then sent unencrypted. Prefer HTTPS.

## Switch between servers

The **Servers** group lists **This computer** and every server you added. The one in use is marked **In use**. Choose **Use** on another to switch. **Remove** deletes a saved server (the daemon itself is untouched). Choose **Use this computer** to go back to the daemon the app starts itself; it is also offered on the connection error screen if a server stops answering.

## What is different on a remote server

The app shows the remote daemon's downloads, queues and settings, and everything in [Managing downloads](managing-downloads.md), [Queues and schedules](queues-and-schedules.md) and [Settings](settings.md) works the same. Files are saved on the remote computer, in its folders. Anything that needs the daemon's own machine is hidden or off:

- The first-run setup dialog does not appear.
- **Manage > Access** hides **Browser extensions** and **Browser extension** (the native host), because they belong to the computer the browser is on.
- **Manage > Preferences > Startup** hides **Keep downloading without the app** (the daemon's login item).
- **Server version** in **Manage > Daemon** is disabled, and says "This app is connected to another server, or runs without its own; update that server where it runs."
- Paths you type, such as the download folder, refer to the remote computer's file system.
- Restarting the daemon from **Manage > Daemon** goes through the API.

The app's own tray, notifications, login item and shortcuts keep working, because they belong to the app.

## When the connection fails

| What you see | Meaning and fix |
|---|---|
| **Cannot reach the download service** with **Try again** | The address, port, firewall or the daemon itself. Check the daemon is running and the address is right. |
| **The access token was refused** | The token was revoked or typed wrongly. Make a new one with `dlm token add` and add the server again. |
| **This version of the app cannot talk to that service** | The versions are too far apart. Update the app or the daemon. |
| **Trust this server?** every time, or the certificate-changed warning | The certificate was replaced. If you did that, trust it again; if not, stop. |
| **Connection to the download service lost**, **Trying to reconnect…** | A short network gap. The status bar shows **Reconnecting…** and the app retries. |

See [Troubleshooting](../troubleshooting/app.md) for more.

## The web version

A browser can also use a daemon directly, with no app to install. See [The web version](../web/index.md).

## Next steps

- [Manage tools](manage-tools.md)
- [Security](../../concepts/security.md)
- [Remote access in the daemon](../daemon/remote-access.md)
