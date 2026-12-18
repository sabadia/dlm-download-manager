# The web version

The daemon serves the same DLM interface in a web browser. You open it by going to the daemon's address, and you need nothing else installed. This page explains how to open it, what it can and cannot do compared with the desktop app, and how sign-in works.

## Open it

The daemon serves the web interface at its own root address. By default the daemon listens on `127.0.0.1:17171`, so on the computer that runs it:

```sh
dlm web url
```

prints the address, for example `http://127.0.0.1:17171/`. Open it in a browser. No password is needed on that computer.

!!! note "A daemon started by the desktop app"
    The desktop app starts its daemon on a random port, so the address differs each time. Use `dlm web url` with `--server` pointing at it, or set a fixed `server.address` in the daemon's `config.yaml`. See [Remote access](remote-access.md).

The interface is on by default. Turn it off by setting `server.web_ui` to `false`. A daemon build that does not include the interface serves a short placeholder page saying the build does not include the web UI. API use is not affected either way.

## Who can open it

| From where | What happens |
|---|---|
| The same computer as the daemon | It opens without a password. |
| Another computer | The daemon answers with a page saying the web UI is off for this connection, until you set a web password. Then the browser shows **Sign in**. |

"The same computer" means a connection from the loopback address to a loopback host name, with none of the headers a reverse proxy adds. A reverse proxy that adds forwarding headers (`Forwarded`, `X-Forwarded-*`, `X-Real-IP` and similar) therefore never counts as local. A proxy on the same machine that adds none of them, or a tunnel that rewrites the `Host` header to `localhost`, still looks local and would let its visitors in with no password: set a password before putting one in front. Programs that use the API with a token are not affected by any of this.

Set the password in the desktop app (**Manage > Access > Web access > Set password…**) or on the daemon computer:

```sh
dlm web password set --user admin
```

The password must be at least 10 characters. See [web password set](../../reference/cli.md#dlm-web-password-set), [web status](../../reference/cli.md#dlm-web-status) and [Remote access](remote-access.md) for the full setup, including HTTPS, which the daemon requires before it will listen beyond the local computer.

### Signing in

The **Sign in** page asks for **Username** and **Password**. A successful sign-in gives the browser a session cookie. Sessions end after 7 days without use, or 30 days at most, and a daemon keeps at most 50. After too many wrong attempts the page says **Too many attempts. Wait a little, then try again.** and the delay grows with each further failure. The cookie is HTTP-only and not sent on cross-site requests. When the session ends the page says **Your session ended. Sign in again.**

**Sign out** is in the web interface, and a signed-in browser is listed under **Manage > Access > Web access > Signed-in browsers** where you can sign it out.

## What works the same

The downloads list, adding downloads, queues, categories, settings, statistics, logins, cookies, webhooks, plugins, the daemon page and the access page are the same as in the desktop app (except as the table below says). Read [Adding downloads](../app/adding-downloads.md), [Managing downloads](../app/managing-downloads.md), [Queues and schedules](../app/queues-and-schedules.md) and [Settings](../app/settings.md).

## What is different

| Feature | In the browser |
|---|---|
| Access page | No **Browser extensions** or **Browser extension** groups: they need the daemon on the same computer as the app. |
| Connection | One fixed connection: the daemon that served the page. There is no server list and no **Servers** group. |
| Getting a finished file | The file is on the daemon's computer. Choose **Download to this computer** (in the right-click menu and on the **Overview** tab for a finished single-file download, or an arrow button labelled **Download** and the file name, next to each ticked file of a finished download on the **Files** tab) and the browser saves it. |
| Notifications | Through the browser. The permission is asked when you switch **Tell me when a download finishes or fails** on. If the browser blocks it, the page says "The browser blocks notifications from this site. Allow them in the browser's site settings." |
| Tray, start at login, background service | Not available. |
| Watch the clipboard, global shortcuts | Not available. Pasting into the Add dialog works. |
| Updates and **Server version** | Not shown: the daemon serves the page, so updating the daemon updates it. |
| Drag and drop | `.torrent` files can be dropped on the page. |
| Opening local files and folders | Not available. |
| Preferences | Kept in the browser's local storage, so they stay with that browser and address. |
| Fonts | Latin text only. Text in scripts such as Arabic, Chinese or Devanagari shows as empty boxes. |
| Offline | There is no offline mode and no service worker. The page needs the daemon. |

The web interface can be added to a home screen or installed from the browser's menu. It then opens in its own window, named **dlm**, but it is still just the page and needs the daemon to be reachable.

## Safety

- Files you download to your computer from the web interface are always sent as an attachment of an unknown type with content-sniffing off, so a downloaded web page cannot run inside the DLM address.
- A signed-in browser can use the whole interface but cannot create, rotate or revoke access tokens, remove the web password, or change it without the current one. Do those in the desktop app or the command line.
- The page is not allowed to be shown inside another site's frame.

See [Security](../../concepts/security.md) for the model in full.

## Next steps

- [Reach the web version from other computers](remote-access.md)
- [Remote daemons for the desktop app](../app/remote-daemons.md)
- [Web build for developers](../../project/development/web-build.md)
