# DLM in your browser

The `dlm` service that does your downloads also serves DLM as a web page, so you can reach it from a
browser on any device. It is the same app: your downloads, queues and settings are the same ones the
desktop app shows. Needs `dlm` v0.9.0 or newer.

## Open it

```sh
dlm serve &          # if it is not running already
dlm web url          # prints the address, http://127.0.0.1:17171/ by default
```

On the computer the service runs on, open that address and you are in: there is nothing to sign in to
until you decide to let other computers in.

## Use it from another computer

Three things, in this order:

1. **Set a password.** In the desktop app: **Manage → Access → Web access → Set password…**, or
   `dlm web password set` in a terminal. Choose a username and a password of at least ten characters.
2. **Turn on TLS**, so the password is not sent in the clear: `dlm tls init --host nas.local --apply`.
3. **Let the service listen beyond its own computer:** `dlm config set server.allow_remote true` and
   `dlm config set server.address 0.0.0.0:17171`, then `dlm system restart`.

Open `https://nas.local:17171/` from the other computer and sign in. Your browser will warn about a
certificate it does not know (the one `dlm tls init` makes is self-signed); check that its fingerprint is
the one `dlm tls init` printed, then continue.

Until a password is set, other computers are shown a page that says so and nothing else. Programs that use
an API token (the command line, scripts, the browser extension) are not affected by any of this.

### Who is signed in

**Manage → Access → Web access** lists the browsers that are signed in, with where and when, and signs one
out. **Sign out** ends the one you are using. A browser stays signed in for a week of not using it, and for a
month at most. Changing the password signs every other browser out. To remove the password, use the desktop
app or `dlm web password clear`: a browser cannot remove the password that protects it.

After five wrong attempts from one computer, the next ones have to wait a little longer each time.

## What is different from the desktop app

| | In the browser |
|---|---|
| Opening a finished file | **Download to this computer** in the download's menu and details saves it through the browser. For a torrent with several files, each file has its own button in the Files tab. |
| Adding a `.torrent` | Drop the file on the page, or **Add downloads → Torrent file…** |
| Notifications | The browser's own. Switch them on in **Manage → Preferences**; the browser asks once, and you can change it in its site settings. They show while the page is open, also in a background tab. |
| Install it as an app | Use the browser's *Install* option (Chrome, Edge). |
| Screen size | The layout is the desktop app's. It fits a tablet or a laptop window (about 800 pixels wide and up); on a phone it is cramped. |
| Not there | The tray icon, global shortcuts, starting with the computer, updating the app, watching the clipboard, switching between servers and the server's engines: they belong to the desktop app. |

Text in scripts other than Latin letters (for example Chinese file names) shows as empty boxes in the
browser. The page loads nothing from the internet, and the fonts that would fix this are not in it.

## When it does not work

- **A page saying the web UI is off for this connection**: set a password (above); that page is what other
  computers see until then.
- **The sign-in screen again and again**: the password was changed, or the session ended. Sign in again.
- **A page saying "this build does not include the web UI"**: the `dlm` you run was built without the web app.
  Use a release build, or point `server.web_dir` at a build of the web app.
- **Nothing happens on a download button**: the browser may be blocking downloads from this site; allow them in
  its site settings.
