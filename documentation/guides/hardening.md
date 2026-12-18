# Hardening checklist

Steps to take before you let anything other than your own computer reach the DLM daemon: a NAS, a home server, a
VPS, or a laptop whose daemon you open from your phone. It is written for admins.

If the daemon only listens on `127.0.0.1` (the default) you can skip most of this: the defaults are already safe
for a single-user machine. Read [the security model](../concepts/security.md) first if you want to know why each step matters.

!!! warning "Do these in order"
    TLS comes first because the daemon refuses to listen beyond loopback without it. Set a web password **before**
    you put a reverse proxy in front.

## 1. Turn on TLS

A daemon that listens on a non-loopback address must have `server.allow_remote` set and a certificate and key.
Without them it refuses to start:

```text
error: cli: config: invalid configuration: server.address "0.0.0.0:17997" is not a loopback address; set server.allow_remote to bind it
error: cli: config: invalid configuration: server.allow_remote requires server.tls_cert and server.tls_key
```

Create a self-signed certificate that names every host name and address clients will use, and write it into the
config file:

```sh
dlm tls init --host nas.local --host 192.168.1.10 --apply
```

```text
WHAT         VALUE
certificate  /home/alex/.config/dlm/cert.pem
key          /home/alex/.config/dlm/key.pem
fingerprint  sha256:9555dfdae2a76413d504cd3dbe62fdbfe7d56d6b8df8b4e7e570bf222f596104
valid until  2029-03-15
names        [localhost 127.0.0.1 ::1 nas.local 192.168.1.10]
config file  server.tls_cert and server.tls_key set; restart the daemon
```

(The paths above depend on your system; the fingerprint is the one of your certificate. The example output was
produced in an isolated test directory.) The key file is mode `0600` and the certificate `0644`. The certificate
is valid for 825 days (`--days` changes it), and `localhost`, `127.0.0.1` and `::1` are always included. Write
down the fingerprint: clients pin it.

Using your own certificate (for example from Let's Encrypt or an internal CA) works too. Set `server.tls_cert`
and `server.tls_key` to the files and skip `dlm tls init`. Both keys must be set together.

Then allow the remote bind and choose the address:

```sh
dlm config set server.allow_remote true
dlm config set server.address 0.0.0.0:17171
dlm system restart
```

Binding `0.0.0.0` listens on every interface. To listen on one network only, give that interface's address
instead, for example `192.168.1.10:17171`.

??? info "Other ways to set the same keys"
    Every key can also be an environment variable (upper-case, dots become underscores, prefix `DLM_`) such as
    `DLM_SERVER_ADDRESS`, or a flag such as `--address`, `--allow-remote`, `--tls-cert` and `--tls-key`. A flag
    beats the environment, which beats the config file. See [Configuration](../reference/configuration.md).

## 2. Pin the certificate on every client

A self-signed certificate is not trusted by a certificate authority, so clients pin it by fingerprint.

On the **command line**, pass the fingerprint once per command:

```sh
dlm --server https://nas.local:17171 --token YOUR_TOKEN \
    --tls-fingerprint sha256:9555dfdae2a76413d504cd3dbe62fdbfe7d56d6b8df8b4e7e570bf222f596104 \
    auth whoami
```

Without the right fingerprint a self-signed certificate is refused:

```text
error: client: GET /v1/config: Get "https://127.0.0.1:17998/v1/config": tls: failed to verify certificate: x509: certificate signed by unknown authority
```

A fingerprint that is not `sha256:` followed by 64 hex digits is rejected up front. A daemon on the same machine
is found by itself, so you only need the flag for remote ones.

In the **desktop app**, add the server under **Manage**, **Daemon**, **Servers**, **Add a server** with an
`https://` address and a token. The first connection shows the certificate's fingerprint and asks **Trust this
server?**. Compare it with the one `dlm tls init` printed. From then on only that exact certificate is accepted,
and a different one is refused with a warning. There is no automatic rotation: if you create a new certificate,
trust it again.

!!! warning "Do not add a remote server over plain `http://`"
    The app accepts an `http://` address and then sends the token unencrypted, without a warning. Use `https://`.
    The browser extension does warn about plain `http://` to another computer, but it cannot pin a certificate:
    for a self-signed one you must trust the certificate in the browser itself.

## 3. Set a web password

The password protects the **web UI** only. API clients use tokens either way. Until a password is set, other
machines get a page that says how to set one instead of the UI.

```sh
dlm web password set --user admin
```

You are asked for the password twice (hidden); at least 10 characters. For scripts use `--password-stdin`.
Check the result:

```sh
dlm web status
```

```text
PASSWORD SET  LOGIN REQUIRED  AUTO LOGIN  WEB UI  LOCAL  TLS
true          false           false       true    true   true
```

Once a password is set, signing in is needed from this machine too (the CLI signs in with a token, so LOGIN REQUIRED shows `false` there; a browser is asked to sign in). Setting a new password signs every other
browser out. If you do not need the web UI at all, switch it off: `dlm config set server.web_ui false`.

## 4. Use named tokens with the smallest scope

Do not hand the primary token to every client. Create one token per client, and make it read-only when the client
only watches:

```sh
dlm token add dashboard --scope read
dlm token list
```

```text
note: this is the only time the token is shown
TOKEN
dlmt_...

ID                                    NAME       SCOPE  CLIENT  CREATED              LAST USED
01a265ea-a4f2-7d42-a6e8-511b0357f3c2  dashboard  read           2026-12-11 22:23:26  never
```

The secret is shown once. Revoke a token with `dlm token rm`, and replace the primary token with
`dlm token rotate`; everything that uses the old primary token from another machine (scripts, remote CLI or app connections) must be
given the new one; clients on the daemon's own machine, including the browser-extension host, read the token file. See [Security model](../concepts/security.md#bearer-tokens-and-scopes) for what each scope may do. A read-only token
also keeps an AI assistant from changing anything, because it cannot use `/mcp` at all.

Check from any client which token it is using:

```sh
dlm auth whoami
```

## 5. Reverse proxy caveats

You do not need a reverse proxy, because the daemon serves TLS itself. If you want one anyway (for a real
certificate on a shared port, say):

- **Set the web password first.** A proxy on the daemon's own machine that adds none of the headers `Forwarded`,
  `X-Forwarded-*`, `X-Real-Ip`, `Via`, `Cf-Connecting-Ip` or `True-Client-Ip`, or a tunnel that rewrites `Host`
  to `localhost`, makes every visitor look like "this machine". With no password set, they would open the web UI
  with no sign-in.
- Make the proxy **send** the forwarding headers (most do by default). The daemon then treats the request as
  remote and requires the password.
- Proxy **everything** under `/`: the web UI, `/v1` (including server-sent events at `/v1/events`) and `/mcp` if
  you use it. Turn off response buffering for event streams.
- Keep the proxy-to-daemon hop on loopback, or use TLS on it as well, and keep the daemon's own address on
  loopback. A proxy that talks to the daemon over plain HTTP across a network undoes the TLS requirement.
- If browsers on another origin call the API (the extension does not need this for a normal setup), list the exact
  origin in `server.allowed_origins`. A wildcard is rejected.
- Do not forward `/mcp` to the internet unless you want to: it takes the same bearer tokens.

## 6. Firewall

Allow the daemon's port only from the networks that need it, and do not forward it from the internet to a
machine you have not hardened. The daemon's torrent client uses a **second** port for peers (`torrent.listen_port`,
random unless you set it; ed2k has `ed2k.listen_port`). If you want peers to reach you, forward that port; if you
do not, you can leave it closed. Port forwarding (UPnP or NAT-PMP) is on by default for torrents (`torrent.port_forwarding`; `ed2k.upnp` is off by default); turn it off
if you do not want the daemon to ask your router to open ports.

Example for a Linux host using `ufw`, allowing only your LAN:

```sh
sudo ufw allow from 192.168.1.0/24 to any port 17171 proto tcp
```

## 7. Run it as its own user

Do not run the daemon as root, and do not share a login with other work. Create a service account and start the
daemon under it so that the token, key and database belong to that account only.

```sh
sudo useradd --system --create-home --home-dir /var/lib/dlm --shell /usr/sbin/nologin dlm
sudo -u dlm dlm tls init --host nas.local --apply
```

Start it at boot with a system service. The `.deb` and `.rpm` packages install a systemd **user** unit
(`dlm.service`, started with `systemctl --user enable --now dlm`); a system-wide unit is not shipped, so the one
below is an example you write yourself. It has not been tested for this page.

```ini
# /etc/systemd/system/dlm.service  (example)
[Unit]
Description=dlm download manager daemon
After=network-online.target

[Service]
User=dlm
Environment=HOME=/var/lib/dlm
ExecStart=/usr/bin/dlm serve
Restart=on-failure
TimeoutStopSec=30
NoNewPrivileges=true
ProtectSystem=full

[Install]
WantedBy=multi-user.target
```

If you use the download folder outside the service's home, give the `dlm` user write access to that folder, and
only that folder. `dlm service install` is a different feature: it starts the daemon **at your own login**
(see [Install and run](daemon/install-and-run.md)).

## 8. File permissions

The daemon creates its config, data, cache and log directories with mode `0700`, the `token`, `config.yaml`,
`cookies.key`, `runtime.json` and TLS key files with `0600`. Check them, and do not loosen them:

```sh
ls -la ~/.config/dlm
```

```text
.rw-r--r--  639  cert.pem
.rw-------  192  config.yaml
.rw-------   45  cookies.key
.rw-------    0  dlm.lock
.rw-------  241  key.pem
.rw-------  267  runtime.json
.rw-------   44  token
```

(The example listing is from a portable-mode test directory; yours will have the real paths and sizes. `cookies.key`
exists when no operating-system keyring is used.) The certificate is public and may be readable. Treat the
**database** like a secret too: it holds your download links, captured headers and the encrypted cookies. Back it up
to a place with the same protection ([Data and backup](daemon/data-and-backup.md)), and keep the sealing key
(keyring entry or `cookies.key`) with it, or the encrypted values cannot be read again.

On Windows the files inherit the ACL of the per-user config directory, which is owner-only by default. If you
change the config directory, check that.

## 9. Narrow what clients can reach

- Leave `server.fs_roots` empty unless a client needs to browse folders on the daemon's machine (a folder
  picker, for example). Empty turns folder browsing off. List only the roots you accept.
- Leave post actions that run programs off unless you need them, and only set absolute paths to programs you trust.
- Install plugins only from sources you trust: they run inside the daemon.
- Review paired browsers under **Manage**, **Access** in the app, and revoke any you do not recognise.

## Quick checklist

- [ ] Daemon listens only where it must; `server.allow_remote` is set only if it has to be.
- [ ] TLS on; fingerprint written down and pinned on every client.
- [ ] Web password set (or web UI turned off).
- [ ] One named token per client; read-only where possible; the primary token is not shared.
- [ ] Reverse proxy, if any, sends forwarding headers and the password was set first.
- [ ] Firewall allows only the networks that need the port; UPnP off if you do not want automatic port opening.
- [ ] Runs under its own unprivileged user.
- [ ] Directories are `0700`, key files `0600`; database and key backed up together.
- [ ] `server.fs_roots` empty or minimal; no untrusted plugins.

## Next steps

- [Remote access (daemon)](daemon/remote-access.md) for the step-by-step connection guide.
- [Remote daemons in the app](app/remote-daemons.md).
- [Security model](../concepts/security.md) and [Privacy and data](../concepts/privacy.md).
