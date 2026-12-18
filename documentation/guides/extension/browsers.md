# Browser differences

The extension is one code base built three ways. This page says what works where, so you know what to expect from your browser. For installing, see [Install](install.md).

## At a glance

| | Chrome, Edge, Brave, Chromium | Firefox | Safari (macOS) |
|---|---|---|---|
| Minimum version | Chrome 116 or newer (and equivalents) | Firefox 140 | macOS 14 |
| How you install it | Load unpacked, Developer mode | Signed `.xpi` | Unsigned app, developer setting |
| Take over browser downloads | Yes | Yes | **No** |
| Automatic pairing (browser helper) | Yes | Yes | No: address and token |
| Right-click menu, magnet and `.torrent` links | Yes | Yes | Yes |
| Files list | Side panel (or popup) | Sidebar (or popup) | Popup only |
| Notifications | Yes | Yes | No |
| Site access | Granted at install | Asked for in setup (**Allow access to every site**) | Allowed in Safari settings |
| Extension id | `gfjgahdobbldpjiijaakihgmmjemdalg` | `dlm-extension@sabadia.github.io` | Set by the app that carries it |

Opera and Vivaldi are recognised by the extension, but the browser helper is not registered for them (see [Install](install.md#chrome-edge-brave-chromium)). Not tested.

## Permissions the extension asks for

The same list in every browser, except the notes. The reason for each is in [Privacy](privacy.md#why-each-permission).

`storage`, `nativeMessaging`, `alarms`, `downloads`, `notifications`, `webRequest`, `cookies`, `contextMenus`, host access to all `http` and `https` sites. Extra: Chrome-family browsers also get `sidePanel`; Firefox also gets `webRequestBlocking`. Safari's build leaves out `downloads`, `notifications` and `sidePanel`.

## Chrome, Edge, Brave and Chromium

- A download is taken over after it starts: the extension cancels the browser's download and erases its entry, then hands it to DLM. A cancelled entry may briefly appear in the browser's download list.
- The browser keeps the **file address after redirects** and the referrer, so DLM gets both.
- Cookies are read for the download's address, and again for cookies partitioned by the page's site (CHIPS), when the browser supports that.
- A private window is detected through the browser's cookie stores. No cookies are read unless you allow private windows.
- The Files list is Chrome's **side panel**, one per window, following the active tab. The toolbar button opens it. If you choose **Popup** in the options, the button opens a popup instead.
- A download that Chrome restarts for the extension in a private window cannot be started again there, so if DLM cannot take it you are told `It was started in a private window; start it again there.`

## Firefox

- Same hand-off, with a difference: for a download that is an **attachment** (`Content-Disposition: attachment`) that your rules take, the extension captures it while the response headers arrive and cancels the request, so no download entry appears in the browser at all. This is why the Firefox build asks for `webRequestBlocking`.
- Firefox does not give the final address or referrer on the download item, so the extension takes them from the request instead. The file name Firefox reports is a full path; only the last part is used.
- Cookies are read from the **container** or private store of the request, and a download restarted in the browser stays in that window or container.
- The Files list is a **sidebar** and the toolbar button toggles it. With **Popup** it is a popup.
- Host access is not granted at install: use **Allow access to every site** in setup, or the state line reads `Allow this extension to talk to DLM at …` with an **Allow access** button.
- Firefox needs 140 or newer. The add-on declares that it collects no data.

## Safari

!!! warning "Preview"
    Safari support is groundwork, not a finished product: see [Install](install.md#safari).

What Safari lacks, and what the build does about it:

| Missing in Safari | Effect |
|---|---|
| A `downloads` API | A download started in the browser **cannot** be cancelled and handed to DLM. Use **Download link with DLM** and the other menu entries, or the Files list |
| A side panel and sidebar | The Files list is the toolbar popup |
| Notifications | Failures are not announced; open the popup to see the state |
| A native-messaging helper | No automatic pairing; add a server by address and token ([Remote targets](remote-targets.md#safari)) |
| A browser name the daemon knows | The extension introduces itself as `other` |

The extension checks for each browser API before using it, so a missing one skips the feature instead of breaking the extension.

Safari sends the extension's requests as cross-site from an address that is different on every Mac, so the daemon refuses them until you add that address to `server.allowed_origins` once.

!!! note "Toolbar button"
    The default **Open the Files list as** is **Side panel**, which Safari does not have. If the toolbar button seems to do nothing, open the options and set it to **Popup**. This has not been verified on a Mac for this guide.

## Keyboard shortcuts

The same three suggested shortcuts in every browser that supports them (++alt+shift+d++, ++alt+shift+i++, ++alt+shift+o++). See [Using the extension](using.md#keyboard-shortcuts). In Firefox the open-files shortcut opens the sidebar.

## Next steps

- [Install](install.md)
- [Troubleshooting](../troubleshooting/extension.md)
