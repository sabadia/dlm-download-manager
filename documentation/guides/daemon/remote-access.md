# Remote access

By default the daemon listens only on the machine it runs on. This page is for people who run it on a NAS, home server or VPS and want to use it from other machines: with the CLI, the desktop app, the browser extension, a script, or the web version in a browser.

## The default: loopback only

`dlm serve` binds `127.0.0.1:17171`. Nothing else on the network can reach it. Every request to `/v1` and `/mcp` needs the API token (a bearer token) or a browser session; only `GET /v1/health` and the sign-in operations are public.

The daemon refuses to bind anything else unless you ask for remote mode **and** give it TLS. These are the real messages:

```console
$ dlm serve --address 0.0.0.0:17171
error: cli: config: invalid configuration: server.address "0.0.0.0:17171" is not a loopback address; set server.allow_remote to bind it

$ dlm serve --address 0.0.0.0:17171 --allow-remote
error: cli: config: invalid configuration: server.allow_remote requires server.tls_cert and server.tls_key
```

## Turn on remote mode

Run these on the machine that hosts the daemon. Use the host names and addresses your clients will type.

1. **Create a certificate.** `dlm tls init` writes a self-signed ECDSA P-256 certificate and key to the configuration directory (`cert.pem`, `key.pem`, the key readable by you only) and prints the fingerprint clients pin:

    ```console
    $ dlm tls init --host nas.local --host 192.168.1.10 --apply
    WHAT         VALUE
    certificate  /home/alex/.config/dlm/cert.pem
    key          /home/alex/.config/dlm/key.pem
    fingerprint  sha256:9efb54c78ed712e82818a14248ef69af4f1a8a654cc19172ab85cb9ca2b69bdc
    valid until  2029-03-15
    names        [localhost 127.0.0.1 ::1 nas.local 192.168.1.10]
    config file  server.tls_cert and server.tls_key set; restart the daemon
    ```

    `localhost` is always included. `--days` sets validity (default 825), `--dir` the folder, `--force` replaces an existing pair, and `--apply` writes `server.tls_cert` and `server.tls_key` into the config file. You can use your own certificate instead (for example from your own CA or Let's Encrypt): set those two keys to its files.

2. **Allow remote and choose the address:**

    ```sh
    dlm config set server.allow_remote true
    dlm config set server.address 0.0.0.0:17171
    ```

3. **Restart the daemon** so it reads them: `dlm system restart` (or restart the service). `dlm config set` edits the config file only; boot settings change when the daemon restarts. Environment variables work too (`DLM_SERVER_ADDRESS`, `DLM_SERVER_ALLOW_REMOTE`, `DLM_SERVER_TLS_CERT`, `DLM_SERVER_TLS_KEY`) and so do the flags `--address`, `--allow-remote`, `--tls-cert`, `--tls-key`. Every key is in [Configuration](../../reference/configuration.md).

4. **Open the port** in the host's firewall (TCP 17171 or the one you chose), and nothing wider than your local network unless you know why.

!!! warning "TLS is not optional, and the token is the key"
    Anyone who can reach the port and holds an admin token can run programs on the machine (post-action commands) and read and write files you configure. Keep the token secret, prefer a dedicated named token per device (`dlm token add NAME`), and read [Hardening](../hardening.md).

## Connect from another machine

### Command line

Pass the address, the token and the pinned fingerprint:

```sh
dlm --server https://nas.local:17171 \
    --tls-fingerprint sha256:9efb54c78ed712e82818a14248ef69af4f1a8a654cc19172ab85cb9ca2b69bdc \
    --token YOUR_TOKEN task list
```

Without a trusted certificate the client refuses the connection, and with the wrong fingerprint it refuses too. Real messages from a TLS daemon with a self-signed certificate:

```text
error: client: GET /v1/health: Get "https://127.0.0.1:38172/v1/health": tls: failed to verify certificate: x509: certificate signed by unknown authority
error: client: GET /v1/health: Get "https://127.0.0.1:38172/v1/health": client: the daemon's certificate (sha256:9efb…bdc) is not the pinned one
```

A local daemon's fingerprint is found automatically from `runtime.json` in the config directory; for a remote one you pass it. If your certificate is signed by a CA your system trusts, no fingerprint is needed.

The token is in the `token` file in the daemon's configuration directory. `dlm token show` prints the path (and `--reveal` the token). Copy it to the other machine over a channel you trust. Create a read-only token for a dashboard with `dlm token add dashboard --scope read`; it can read everything except cookie exports, the token list, the task file contents and the MCP endpoint, and change nothing. The full token commands are in the [CLI reference](../../reference/cli.md#dlm-token).

### Desktop app and extension

The desktop app can connect to a remote daemon instead of its own: see [Remote daemons](../app/remote-daemons.md). A browser extension is paired with a daemon rather than given the primary token: see [Pairing](../extension/pairing.md) and [Remote targets](../extension/remote-targets.md).

### Cross-origin browsers

A web page on another origin can only call the API if its origin is listed in `server.allowed_origins` (full origins such as `https://app.example.com`; wildcards are rejected). The server also refuses cross-site form posts.

## The web version

The daemon serves the web app at its own address (`dlm web url`). `server.web_ui` (default true) turns it off; `server.web_dir` serves a build from a folder instead of the copy in the binary.

- **On the daemon's own machine**, while no password is set, a browser opens straight in.
- **From any other machine** the UI is withheld, and sign-in refused, until you set a username and password:

```console
$ echo 'a long password' | dlm web password set --user admin --password-stdin
USER   PASSWORD SET  OTHER SESSIONS ENDED
admin  true          0
$ dlm web status
PASSWORD SET  LOGIN REQUIRED  AUTO LOGIN  WEB UI  LOCAL  TLS
true          false           false       true    true   true
```

Leave out `--password-stdin` to be asked (hidden); avoid `--password`, which shows in the process list. The password is stored as an argon2id hash in `config.yaml` under `server.web_auth` and is never returned. Changing it takes effect at once and ends the other sessions. `dlm web password clear` removes it (this needs an API token, not a browser session).

How sign-in behaves:

- The password protects the **UI only**. An API client with a bearer token works on a remote daemon whether or not a password is set.
- A browser session is a cookie (`dlm_session`, `HttpOnly`, `SameSite=Strict`, `Secure` over TLS). A session ends after 7 days without use and at the latest 30 days after sign-in; at most 50 exist. `dlm web sessions list` shows them and `dlm web sessions revoke ID` signs one out.
- After five wrong sign-ins from one address, each further wrong attempt doubles the wait, up to 15 minutes (`429` with `Retry-After`).
- A browser session may use the API as an admin does, except to create, rotate or revoke tokens, to remove the password, or to change it without the current one.
- Finished files can be saved to the browser's machine from the web app (`dlm task fetch`, or `GET /v1/tasks/{id}/content`). Files always download as attachments of type `application/octet-stream`. A read-only token cannot download file contents.

### "This machine" is decided strictly

Local means: a loopback connection, a loopback `Host` header, and **no** `Forwarded`, `X-Forwarded-*`, `X-Real-IP`, `Via`, `X-Forwarded-Port`, `CF-Connecting-IP` or `True-Client-IP` header. So a reverse proxy that adds such headers cannot make a remote visitor look local.

!!! warning "Reverse proxies and tunnels"
    A proxy running on the daemon's own machine that adds none of those headers, or a tunnel that rewrites `Host` to `localhost`, still looks local and would let its visitors in **without a password**. Set a password before putting anything in front of the daemon, and do not expose a daemon with no password through one. See [Remote access for the web app](../web/remote-access.md).

## Browsing folders from a remote client

`dlm fs browse` and the app's folder picker can list directories on the daemon's machine, but only below the roots in `server.fs_roots` (absolute paths). The default is empty, which turns browsing off. Set it deliberately for a daemon others can reach:

```sh
dlm config set server.fs_roots /srv/downloads,/srv/media
```

## Next steps

- [Install and run](install-and-run.md): run the daemon as a service on the server
- [Hardening](../hardening.md)
- [Remote access for the web app](../web/remote-access.md)
- [Troubleshooting](../troubleshooting/daemon.md)
