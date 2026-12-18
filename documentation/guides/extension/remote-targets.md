# Remote targets

A target is a DLM the extension sends downloads to. By default there is one, **DLM on this computer**. This page shows how to add a DLM on another machine (a NAS, a home server, a VPS) by address and token, how to send some sites to one DLM and the rest to another, and how Safari connects. It is for people who run the [daemon](../daemon/index.md) on another computer.

## What you need

- A DLM daemon reachable from the browser, ideally over **https**. The daemon refuses non-loopback addresses unless it has TLS; see [Remote access](../daemon/remote-access.md) and [Security](../../concepts/security.md).
- A token for that server (below).

## Get a token

The extension needs to hand downloads over, so a **read only** token is not enough. Two choices:

=== "Full-access token (simplest)"

    In the DLM app (connected to that server) open **Manage, Access**, press **Add a token**, name it (for example `laptop browser`), and under **Can** choose **can change everything**. Copy the secret: **This is the only time the token is shown.** From a terminal:

    ```sh
    dlm --server https://nas.example.com token add laptop-browser
    ```

    This token can do everything on that server. Give each browser its own so you can revoke it alone.

=== "Restricted extension token"

    The token a paired extension gets only hands downloads over and follows them. Pairing is refused from any other machine (`403 pairing.local_only`), so you cannot do it from your laptop against a remote server. Run the three commands on the machine that runs the daemon, then copy the token it prints.

    ```sh
    # on the NAS itself:
    dlm pairing start --browser other --name "Laptop browser"
    dlm pairing approve PAIRING_ID
    dlm pairing show PAIRING_ID    # prints the token, once
    ```

    These commands need the administrator token, which the `dlm` command finds by itself on that machine. Revoke it later with `dlm token rm` or **Manage, Access**.

## Add the server

1. Open the options and go to **DLM servers**. The card says: *Send downloads to DLM on another computer. Use https:// where you can; the token is stored in this browser only.*
2. Fill in **Name** (optional, a label for you), **Address** (for example `https://dlm.example.test:17171`) and **Token**. An address with a path prefix is kept; a trailing slash is removed; with no scheme `https://` is assumed. A user name and password in the address are refused (`Leave the user name and password out of the address; use the token field.`).
3. Press **Test**. The extension asks the server for its health and then checks your token. Success reads **Connected to DLM {version}.**
4. Press **Add server**. Your browser may ask to allow the extension to reach that host: allow it, otherwise the server is not added (`The browser did not allow access to this address, so the server was not added.`).
5. Press **Use this one** beside the server to make it the **Active** target, or leave it and use [routing](#send-some-sites-elsewhere).

The list shows each server with its address; **No token** marks a server whose token is missing (for example after an import). **Remove** forgets the server and its token and gives the host permission back when no other server uses it. **DLM on this computer** cannot be removed.

The token is stored in the browser, kept apart from your settings, and never shown again, exported or written to logs. Replace it by removing and adding the server again.

### Messages you may see

| Message | Meaning |
|---|---|
| `Enter the address of the server.` | The address is empty |
| `That is not a valid address.` | It cannot be read as a web address |
| `The address must start with https:// or http://.` | Another scheme |
| `The server did not accept this token.` | Wrong or revoked token (HTTP 401) |
| `The server cannot be reached: …` | Wrong address or port, server off, firewall, or a certificate problem |
| `This address is not encrypted: the token and the addresses of your downloads can be read on the way. Use https:// if the server offers it.` | You used `http://` to another computer. Loopback addresses (`localhost`, `127.x`, `::1`) do not trigger this |
| `DLM 0.6.0 or newer is needed. Update the DLM app.` / `DLM needs a newer version of this extension. Update the extension.` | Version mismatch |

For a server with a certificate it made itself, the browser must trust it. The extension cannot accept it for you: add the certificate to your system's trust store. (`If the server uses a certificate it made itself, the browser must trust it: add it to the system, because an extension cannot accept it for you.`)

### "Cross-origin request rejected"

The daemon only answers browser extensions whose address it knows. The published Chrome and Firefox extensions work without setup on a local DLM. If a server answers `cross-origin request rejected` the extension shows: `DLM refused requests from this browser's address, {origin}. In the DLM app open Manage, Daemon, add that address under Allowed origins, save, and restart DLM.` In the app that daemon setting appears under its own name, `server.allowed_origins`, in **Manage, Daemon**; it takes full origins (no `*`). See the [configuration reference](../../reference/configuration.md).

## Send some sites elsewhere

Under **Sites that use another DLM** add a site and choose a server. Downloads from that site and its subdomains go there; everything else goes to the active target. The longest matching site wins. The default queue is stored per server, so a routed download uses that server's own default queue. The queue picker in the Files panel only applies to downloads that go to the active target.

## Safari

Safari cannot start the browser helper, so it never pairs automatically. It connects exactly as above, with an address and a token, and you set the server **Active**. The options page also shows the extension's own address (it looks like `safari-web-extension://3F9A8B2C-…`; different on every Mac). The first **Send a test download** will probably fail with the origin message above. Add that address once: in the app **Manage, Daemon**, add it to `server.allowed_origins`, **Save**, **Restart now**. For a local DLM, set a fixed address under **Manage, Daemon** first, because the app's own server may choose a new port each start.

!!! warning "Safari holds a powerful token"
    The restricted extension token is only issued by pairing, which Safari cannot do. With the app you can only create full-access or read-only tokens, so give Safari a full-access token of its own, or use the pairing commands above, and do not do this on a shared Mac user.

## Next steps

- [Rules](rules.md#sites-and-routing)
- [Browser differences](browsers.md)
- [Troubleshooting](../troubleshooting/extension.md)
