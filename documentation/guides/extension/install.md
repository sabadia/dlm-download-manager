# Install the extension

This page installs the DLM browser extension (version 0.4.0) in Chrome, Edge, Brave, Chromium or Firefox, and tells you what is and is not finished for Safari. It also covers updating and uninstalling.

!!! note "Install the app first"
    The extension hands downloads to a DLM on your computer (the [desktop app](../app/index.md) or the [daemon](../daemon/index.md)), or to a DLM server you reach by address and token. Install and open that first. See [Install DLM](../../install.md).

## What to download

Every release has its files on the [extension releases page](https://github.com/sabadia/dlm-extension/releases/latest). Version 0.4.0 has these files:

| File | For |
|---|---|
| `dlm-extension-0.4.0-firefox.xpi` | Firefox. Signed by Mozilla (as an unlisted add-on), so it installs without developer settings |
| `dlm-extension-0.4.0-chrome.zip` | Chrome, Edge, Brave, Chromium (loaded unpacked) |
| `dlm-extension-0.4.0-safari.zip` | Safari on macOS: `DLM Safari.app`. Not notarised. See [Safari](#safari) |
| `dlm-extension-0.4.0-safari-xcode-project.zip` | The Safari Xcode project, to build and sign yourself |
| `dlm-extension-0.4.0-firefox.zip`, `-sources.zip`, `-sbom.cdx.json` | Source and build material, not needed to install |
| `SHA256SUMS` | Checksums of every file above |

The extension is **not in any browser store yet**. Chromium browsers therefore load it as an unpacked extension.

Check a download before you use it:

```sh
sha256sum -c SHA256SUMS --ignore-missing      # Linux
shasum -a 256 -c SHA256SUMS --ignore-missing  # macOS
```

Minimum browser versions come from the manifest: Chrome-family browsers 116 or newer, Firefox 140 or newer.

## One-command installer

The installer in `dlm-server` can download the right file, check it against `SHA256SUMS`, put it in place and register the browser helper:

```sh
curl -fsSL https://raw.githubusercontent.com/sabadia/dlm-server/main/scripts/install.sh | sh -s -- install extension --browser firefox
```

`--browser` takes `chrome`, `edge`, `brave`, `chromium`, `firefox` or `safari` and can be repeated. On Windows, run `install.ps1` and choose "extension". The installer cannot finish everything: for Chromium browsers you still turn on Developer mode and press **Load unpacked** (it prints the folder). See [Install DLM](../../install.md) for the installer in full.

## Firefox

1. Download `dlm-extension-0.4.0-firefox.xpi` and open it in Firefox (drag it onto a window, or use File, Open File).
2. Accept the install prompt.
3. Allow access to all sites. Firefox does not grant that at install; the extension's setup page has a button, **Allow access to every site**, that asks for it.
4. Continue with [Pairing](pairing.md).

## Chrome, Edge, Brave, Chromium

Chromium browsers need **Developer mode** for an unpacked extension, and show a notice about it each time the browser starts. That is expected for an extension that does not come from a store.

1. Unzip `dlm-extension-0.4.0-chrome.zip` into a folder you will keep. The browser reads the extension from that folder: if you delete it, the extension stops working.
2. Open the extensions page: `chrome://extensions` (Edge: `edge://extensions`, Brave: `brave://extensions`).
3. Turn on **Developer mode**.
4. Choose **Load unpacked** and select the unzipped folder.
5. Pin the DLM button to the toolbar (the puzzle-piece menu).

The extension carries a fixed key, so its id is the same in every Chromium browser: `gfjgahdobbldpjiijaakihgmmjemdalg`. The DLM helper that lets the browser talk to the app allows exactly this id (and the Firefox add-on id `dlm-extension@sabadia.github.io`).

A setup page (**Set up DLM**) opens by itself after a fresh install. Continue with [Pairing](pairing.md).

!!! warning "Opera and Vivaldi"
    The extension recognises Opera and Vivaldi and the daemon accepts them as browser names. But `dlm native-host install` registers the helper only for Chrome, Chromium, Edge, Brave and Firefox, so automatic pairing is not set up for Opera or Vivaldi. This was not tested. Add your DLM as a server by address and token instead: [Remote targets](remote-targets.md).

## Safari

!!! warning "Not a finished path"
    The Safari build is a preview. It is ad-hoc signed and not notarised, you must switch on a Safari developer setting after every Safari restart, it cannot pair automatically, and it cannot take over the browser's own downloads. A notarised build inside the DLM app is only planned.

What the Safari build does: the right-click menu entries (**Download link with DLM** and the others, see [Using the extension](using.md#right-click-menu)), magnet and `.torrent` links, and the Files list of the page in a toolbar popup. What it lacks, because Safari has no `downloads` API: taking over downloads that start in the browser. See [Browser differences](browsers.md#safari).

Steps (macOS 14 or newer):

1. Unzip `dlm-extension-0.4.0-safari.zip` and move **DLM Safari.app** to `/Applications`.
2. macOS marks the download as quarantined. Clear it once: `xattr -dr com.apple.quarantine "/Applications/DLM Safari.app"`. Open the app once; it only shows a button that opens Safari's settings.
3. In Safari, open **Settings, Advanced** and tick **Show features for web developers**. Then, in the **Develop** menu, choose **Allow Unsigned Extensions**. Do this again after every Safari restart.
4. In **Settings, Extensions**, tick **DLM** and allow it on all websites.
5. Connect it with an address and a token (Safari cannot start the helper). Follow [Remote targets](remote-targets.md#safari). You also have to add the extension's own address to the daemon's allowed origins, once.

If you have Xcode and an Apple ID you can build from `dlm-extension-0.4.0-safari-xcode-project.zip` and sign with your team, which avoids the unsigned-extension setting.

## Check it works

Open the extension's options (right-click the toolbar button, then **Options**, or press ++alt+shift+o++). The **Set up DLM** card lists the steps and ticks each one as it is done. When **DLM is ready.** shows, press **Send a test download**.

!!! warning "Known bug: the test download is refused by a local daemon"
    The test asks DLM to download its own health report (`/v1/health`) at the daemon's own address. The daemon refuses an extension token links to `localhost` and to loopback, unspecified and link-local addresses, so with a daemon reached at `127.0.0.1` or `localhost` (the default) the test answers `403 auth.extension_scope` (checked against dlm 0.9.1 with a paired token). Pairing and everything else work. Check your setup with a real download from a web page instead. See [Known limitations](../../project/roadmap.md).

## Update

- **Firefox:** open the new `.xpi`.
- **Chromium browsers:** replace the folder's contents with the new unzipped files, then press the reload button on the extension's card on the extensions page. The one-command installer does the replacing for you; you still press reload.
- **Safari:** replace the app in `/Applications` and repeat steps 2 and 3.

Your settings stay. They are kept by the browser, and the extension migrates them when the shape changes. The extension and DLM must be compatible: this extension needs DLM 0.6.0 or newer; the state line then reads **DLM {minVersion} or newer is needed. Update the DLM app.** or **DLM needs a newer version of this extension. Update the extension.** when they do not match.

## Uninstall

1. Remove the extension on the browser's extensions page. A script cannot do that for you.
2. Revoke its access in the DLM app: **Manage, Access**, under **Browser extensions** (shown only when the app is connected to the daemon on this computer), press the trash-can button beside the browser (its screen-reader label is "Revoke {name}"). Removing the extension deletes its copy of the token from the browser but does not tell DLM; revoking does. Or from a terminal: `dlm token list` then `dlm token rm ID` (see [the CLI reference](../../reference/cli.md#dlm-token-rm)).
3. Optional: remove the browser helper registration. In the app, **Manage, Access**, **Browser extension** card, choose the browsers and press **Remove** (with none ticked it acts on all of them). Or run `dlm native-host uninstall`; `dlm native-host status` shows what is registered ([CLI reference](../../reference/cli.md#dlm-native-host-uninstall)). Do not do this if you use the extension in another browser.

## Next steps

- [Pairing](pairing.md): connect the extension to your DLM.
- [Using the extension](using.md)
- [Troubleshooting](../troubleshooting/extension.md)
