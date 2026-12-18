# Reach the web version from other computers

By default only the computer that runs the daemon can open the web interface. This page shows how to make it available on your network safely: HTTPS, a listening address, a web password and a check that it works. It is for people who run a daemon on a NAS, a server or a home machine.

!!! warning "Do not expose it without a password and HTTPS"
    A daemon that listens on the network can start downloads, read their files and run configured programs for anyone who gets in. Follow every step below. Do not put it on the open internet unless you know why you need to, and read [Hardening](../hardening.md) first.

The commands below run on the computer that hosts the daemon. Pass `--server` to point `dlm` at a daemon that is not on the default address.

## The rules the daemon enforces

- It listens on `127.0.0.1:17171` by default.
- A non-loopback `server.address` is refused unless `server.allow_remote` is `true`, and `allow_remote` is refused unless both `server.tls_cert` and `server.tls_key` are set. The two TLS keys must be set together.
- From another computer the web interface is withheld until a web password is set.
- API clients with a token (the desktop app, the CLI, the extension) work with or without a web password. The password never gates the API.

## Set it up

### 1. Make a certificate

For a home network a self-signed certificate is enough:

```sh
dlm tls init --host nas.local --dir /home/alex/dlm-tls --apply
```

This writes a certificate and key into the folder and prints the certificate path, key path, a fingerprint (`sha256:…`), when it is valid until (825 days by default) and the names it covers (`localhost`, `127.0.0.1`, `::1` and the host you gave). `--apply` also sets `server.tls_cert` and `server.tls_key` for you. Without `--apply` it prints the two `dlm config set` commands to run. Add one `--host` for each name or address people will use to reach the daemon. See [dlm tls init](../../reference/cli.md#dlm-tls-init).

If you have a certificate from a public authority, set the two keys yourself:

```sh
dlm config set server.tls_cert /etc/dlm/fullchain.pem
dlm config set server.tls_key /etc/dlm/privkey.pem
```

### 2. Set a web password

```sh
dlm web password set --user admin
```

It asks for the password (at least 10 characters). To give it from a script, use `--password-stdin` and pipe it in. The command prints the user name, that the password is set and how many other sessions it ended. See [web password set](../../reference/cli.md#dlm-web-password-set).

You can also use **Manage > Access > Web access > Set password…** in the desktop app.

### 3. Listen on the network

```sh
dlm config set server.allow_remote true
dlm config set server.address 0.0.0.0:17171
dlm system restart
```

`0.0.0.0` means every network interface. Use a specific address, such as the machine's LAN address, to listen on one only. See [dlm config set](../../reference/cli.md#dlm-config-set) and [dlm system restart](../../reference/cli.md#dlm-system-restart). Open the port in the firewall for the computers that should reach it, and no further.

### 4. Check it

```sh
dlm web status
```

shows a table with the columns `PASSWORD SET`, `LOGIN REQUIRED`, `AUTO LOGIN`, `WEB UI`, `LOCAL` and `TLS`. For a ready remote setup the password is set and TLS is on. Then, from another computer, open `https://nas.local:17171/` in a browser. A self-signed certificate makes the browser warn. Check that the fingerprint it shows matches the one `dlm tls init` printed before you continue. The page shows **Sign in**. See [web status](../../reference/cli.md#dlm-web-status).

## Run it as a service

To keep the daemon running when nobody is logged in, install its login item. See [dlm service install](../../reference/cli.md#dlm-service-install) and [Install and run](../daemon/install-and-run.md).

## Manage sign-ins

- `dlm web sessions list` shows every signed-in browser with the columns `ID`, `USER`, `FROM`, `BROWSER`, `SIGNED IN` and `LAST SEEN`. See [dlm web sessions](../../reference/cli.md#dlm-web-sessions).
- Setting a new password ends every other session.
- `dlm web password clear` removes the password and ends all sessions, so other computers lose the web interface again. See [web password clear](../../reference/cli.md#dlm-web-password-clear). Removing the password needs a token; a signed-in browser cannot do it.
- The same actions are in **Manage > Access > Web access** in the desktop app.

## Behind a reverse proxy

You may put a proxy such as Caddy or nginx in front for a real certificate. Know the one trap: the daemon treats a request as local only if it comes from the loopback address with a loopback `Host` and none of the proxy headers (`Forwarded`, `X-Forwarded-*`, `X-Real-IP`, `Via`, `CF-Connecting-IP`, `True-Client-IP`). A proxy on the same computer that sends none of them, or a tunnel that rewrites `Host` to `localhost`, makes every visitor look local, and then they get in with no password. Always set a web password before putting a proxy in front.

## Use the desktop app instead

If you only want to control the remote daemon from a computer that has the DLM app, you do not need the web interface or a password. Make a token with `dlm token add` and add the server as described in [Remote daemons](../app/remote-daemons.md).

## Next steps

- [The web version](index.md)
- [Remote access in the daemon](../daemon/remote-access.md)
- [Security](../../concepts/security.md)
