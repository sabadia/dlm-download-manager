# Troubleshooting

Start here when something does not work. Find your symptom, read the short answer, or follow the link to the page of
the part that has the full list. Each part has its own troubleshooting page; this one routes you to the right one.

## Which part is it?

| Symptom | Likely part | Go to |
|---|---|---|
| The app opens but shows "Cannot reach the download service" or "The access token was refused" | App and daemon | [Answer 1](#the-app-cannot-reach-the-download-service) |
| macOS says the app is damaged or cannot be checked; Windows says "Windows protected your PC" | App install | [Answer 2](#the-system-warns-about-the-app-when-it-is-first-opened) |
| `dlm` says the daemon is not running, or a certificate error | CLI and daemon | [Answer 3](#the-command-line-says-the-daemon-is-not-running-or-the-certificate-is-unknown) |
| The browser shows "dlm web UI is off for this connection" | Web version | [Answer 4](#the-web-page-says-the-web-ui-is-off-for-this-connection) |
| Downloads in the browser do not go to DLM; pairing fails | Browser extension | [Extension troubleshooting](extension.md) |
| A download fails, stalls, or says the link expired | Daemon and sites | [Daemon troubleshooting](daemon.md), [Expired links](../daemon/link-refresh.md) |
| The tray icon is missing, a shortcut does nothing, notifications do not show | Desktop app | [App troubleshooting](app.md) |
| A video or audio page does not download | Daemon (yt-dlp, ffmpeg) | [Video and streams](../app/video-and-streams.md), [Manage tools](../app/manage-tools.md) |
| Sign-in to the web UI is refused or slow | Web version | [Web version](../web/index.md), [Remote access](../web/remote-access.md) |
| A torrent does not start | Daemon | [Torrents](../app/torrents.md), [Protocols](../daemon/protocols.md) |
| An API call returns an error code | API | [Errors](../../reference/errors.md) |

The part-by-part pages:

- [Desktop app troubleshooting](app.md)
- [Web version](../web/index.md)
- [Browser extension troubleshooting](extension.md)
- [Daemon and CLI troubleshooting](daemon.md)

## The most common problems

### The app cannot reach the download service

The app starts its own daemon and talks to it over a local address. You see **Cannot reach the download service**
when it cannot connect, **The access token was refused** when the daemon does not accept the saved token, or
**This version of the app cannot talk to that service** when the versions do not match.

1. Press **Try again**. The daemon can take a moment to start.
2. If it keeps failing, look at what the screen says after **Reason**.
3. For **The access token was refused** with a server you added: the token may have been revoked or replaced
   (`dlm token rotate` makes a new primary token). Add the server again with a current token from
   **Manage**, **Access** on that server, or `dlm token add NAME`.
4. For a version mismatch, update the app or the service so their versions match. Under **Manage**, **About**, the
   **Together** line says which one is too old.
5. If the screen says the server's certificate is different from the one you trusted, **do not continue** unless
   you know the certificate was replaced. See [Hardening](../hardening.md#2-pin-the-certificate-on-every-client).

More: [App troubleshooting](app.md).

### The system warns about the app when it is first opened

The app is not signed or notarised yet, so both systems are cautious the first time. This is expected.

=== "macOS"

    Right-click DLM in **Applications**, choose **Open**, then **Open** again. Or run this once:

    ```sh
    xattr -dr com.apple.quarantine /Applications/DLM.app
    ```

=== "Windows"

    On "Windows protected your PC" choose **More info**, then **Run anyway**.

=== "Linux"

    There is no warning from the system; check the download against `SHA256SUMS` if you want to be sure.

Details and what else is not signed: [Known limitations](../../project/roadmap.md#the-desktop-app-is-not-signed).

### The command line says the daemon is not running, or the certificate is unknown

`dlm` commands talk to the daemon. Two messages are common:

```text
error: dlm daemon is not running at https://127.0.0.1:17171 (start it with `dlm serve`): ... connection refused
```

(The address in the message is the one the CLI tried; it starts with `http://` when no certificate is configured.)

Start it with `dlm serve` (or open the desktop app, which starts one). If the daemon runs on another address or
port, tell the CLI with `--server`, for example `dlm --server https://nas.local:17171 ...`. Without `--server` the
CLI derives the address from its own configuration: `127.0.0.1:17171` by default, with `https://` when
`server.tls_cert` and `server.tls_key` are set.

```text
error: client: GET /v1/config: Get "https://127.0.0.1:17998/v1/config": tls: failed to verify certificate: x509: certificate signed by unknown authority
```

The daemon uses a self-signed certificate and the CLI does not know it. Pass the fingerprint that `dlm tls init`
printed: `--tls-fingerprint sha256:<64 hex digits>`. A daemon on the same machine is found by itself. See
[Hardening](../hardening.md#2-pin-the-certificate-on-every-client).

For `401` (missing or invalid token), the CLI reads the token from the daemon's token file on the same machine;
from another machine pass `--token`. Check which token you are using with `dlm auth whoami`.

More: [Daemon troubleshooting](daemon.md), [Errors](../../reference/errors.md).

### The web page says "the web UI is off for this connection"

This is not a fault. A daemon shows its web UI to **other machines** only after a username and password are set. On
the machine the daemon runs on, run:

```sh
dlm web password set --user admin
```

then reload the page. API clients that use a token are not affected. If you reach the daemon through a reverse
proxy on the same machine and it opens without asking for a password, see
[the proxy warning](../hardening.md#5-reverse-proxy-caveats). More:
[Web version](../web/index.md).

## Still stuck

1. Collect the facts: versions (`dlm version`; the app's **Manage**, **About**), the operating system, and the
   steps that lead to the problem.
2. In the app, **Manage**, **About**, **Copy diagnostics** puts versions, connections without tokens and the recent
   log on the clipboard, with secrets removed. `dlm logs` shows the daemon's log.
3. Read what you collected before you share it: logs can hold file paths and host names.
4. [Open an issue](../../project/about.md#getting-help) in the repository of the part that fails.

## Next steps

- [FAQ](../../faq.md)
- [Known limitations](../../project/roadmap.md)
- [Glossary](../../concepts/glossary.md)
