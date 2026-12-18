# Known limitations

What DLM cannot do yet, what is not verified, and what needs a manual step. Each item was checked against the
code, the release workflows or the repositories' own notes (daemon v0.9.2, app 0.6.1, extension 0.4.0). If
something here is wrong for your setup, [tell us](about.md#getting-help).

## Installing and updating

### The desktop app is not signed

- **macOS.** The DMG has no Developer ID signature (only an ad-hoc one) and is not notarised: the release workflow only signs when signing secrets are set, and
  the repository has none (only a Homebrew deploy key). macOS says it cannot check the app. Right-click DLM in
  **Applications**, choose **Open**, then **Open** again, or run
  `xattr -dr com.apple.quarantine /Applications/DLM.app` once. The macOS app is also **not sandboxed**, because it
  runs a bundled daemon that writes where you choose.
- **Windows.** The installer and the zip are unsigned (the workflow has a placeholder comment where signing will go).
  SmartScreen shows "Windows protected your PC": choose **More info**, then **Run anyway**.
- **Linux.** Packages are checked by checksum only (`SHA256SUMS`); there is no package signing.

Every release carries checksums (the app and the extension also ship an SBOM), and the installer scripts check
every download against the published sums. Signed builds are planned but are not part of the current releases.

### Which computers have a build

- **Windows and Linux: x86-64 only.** Release assets for the app are `windows_x64` and `linux_amd64` / `x64` /
  `x86_64`. There is no Arm build of the app for either. macOS builds are universal (one DMG).
- **The daemon** has archives for Linux, macOS and Windows on both `amd64` and `arm64`. On a computer the app does
  not support, run the daemon and use the [web version](../guides/web/index.md).
- **Package managers.** Homebrew has the app (`brew install --cask sabadia/tap/dlm-app`) and the daemon. The daemon
  is also on Scoop and winget, but the newest winget version lags: `sabadia.dlm` 0.9.1 is the latest one accepted into
  winget (the 0.9.2 pull request had not been merged when this page was written). Scoop, winget and Flatpak
  definitions for the **app** exist in the repository but have **not been submitted**, so the app is available only
  through Homebrew, the installer or a release file.

### The installer script is only partly proven

The one-line installer (`install.sh`, `install.ps1`) is tested in CI against a fake release, and `install cli` is
also run from the live release on Linux, macOS and Windows. These paths have **never been run on a real machine**
or are not exercised by CI against a live release:

- the macOS `.dmg` path for the app,
- the Linux `--system` path (deb and rpm),
- installing the app, the extension and `web` from the live release,
- `install.ps1` on Windows PowerShell 5 (CI uses PowerShell 7).

If one fails for you, use the manual download from the release page and [report it](about.md#getting-help).

### Updates are checked by hand

Nothing checks for updates by itself. In the app you press **Check for updates** (**Manage**, **About**). The app
does not install a new version of itself: on Linux it opens the release page, on a Homebrew install it tells you
to run `brew upgrade dlm-app`, and on macOS and Windows installs through an updater are not built yet (the code
says "once packaging exists"). The bundled daemon can be updated separately (**Manage**, **Daemon**, **Server
version**).

## The browser extension

- **"Send a test download" fails with a daemon on the same computer.** The setup card's test asks DLM to download its own health report at the daemon's own address (`<address>/v1/health`). The daemon refuses an extension token links to `localhost` and to loopback, unspecified and link-local addresses, so with a daemon reached at `127.0.0.1` or `localhost`, so the test answers `403 auth.extension_scope` (checked on 18 December 2026 against dlm 0.9.1 with a paired token). This is a bug in the extension's test, reported as [dlm-extension#118](https://github.com/sabadia/dlm-extension/issues/118); pairing and real downloads are not affected by it.

- **Chromium browsers: manual install.** The extension is not in the Chrome Web Store or any other store. You load
  the unzipped folder with **Load unpacked** in developer mode, and the browser shows a developer-mode notice. The
  daemon's installer notes that Chrome 137 and later ignore command-line loading of extensions, so even the
  installer script cannot finish this step for you. Updating means replacing the folder and pressing reload.
  Needs Chrome-family version 116 or later.
- **Firefox.** Installed from a `.xpi` signed by Mozilla (unlisted, not on addons.mozilla.org). Needs Firefox 140
  or later.
- **Safari is groundwork, not a finished port.**
    - It must be installed as a small app that is signed ad hoc and not notarised, so Safari needs
      **Allow Unsigned Extensions** turned on again after every restart.
    - It **cannot take over browser downloads** (Safari has no downloads API) or show notifications. Send to DLM,
      magnet and torrent links, and the file list work.
    - It **cannot pair automatically**. You paste a token, and the token you can create by hand is a full-access
      one, not the restricted `extension` token the other browsers get. Safari's origin must also be added to
      `server.allowed_origins` once.
- **Pinning a certificate** is not possible from a browser, so for a remote daemon with a self-signed certificate
  you must trust it in the browser itself.
- Features of the extension are described in [the extension section](../guides/extension/index.md), including what is
  different per browser on [Browsers](../guides/extension/browsers.md).

## The web version

- **Text in scripts the web app does not bundle shows as empty boxes.** The web app draws its own text and loads
  fonts bundled with it (it loads none from the internet). Text in a script that the bundled Roboto and Noto Sans Symbols do not cover, such as
  CJK file names and emoji, appears as boxes. The desktop app uses system fonts and is not affected.
- **Missing compared with the desktop app:** the tray, global shortcuts, starting with the computer, updating
  itself, and switching between servers. A finished file is saved through the browser (**Download to this
  computer**) and notifications come from the browser, which you must allow.
- **Other machines need a password and TLS.** See [Remote access](../guides/web/remote-access.md).

## Desktop app

- **English only.** The app has one language (the pseudo-locale used for tests is hidden). The first extra
  languages have not been chosen or translated yet. Names of settings that come from the daemon stay in English.
- **Native look has not been reviewed on every real desktop.** The four skins are built and tested by automated
  screenshots on one Linux image. Reviews by people on macOS, Windows, GNOME and KDE are still open items in the
  plan.
- **Screen readers.** Names, contrast, large text and keyboard use are checked by automated tests; runs with
  VoiceOver, Narrator, NVDA and Orca on each system are not done yet.
- **Linux and Wayland.** Global shortcuts are not available on a Wayland session (the app says "Not available
  here"). On GNOME without the AppIndicator extension there is no tray, so closing the window quits the app.
- **Windows notifications.** The manual test list notes that, for unpackaged builds, a shown notification cannot
  be cleared by the app.
- **Remote servers over plain `http://`.** The app accepts an `http://` address and sends the token unencrypted,
  without a warning. Use `https://` (see [Hardening](../guides/hardening.md)).
- **No automatic certificate rotation.** A changed certificate on a remote daemon is refused until you trust it
  again.
- **Single-instance port.** Any local process can ask the running app to open its add dialog; it cannot add anything.

## Downloading

- **Streams.** HLS with AES-128 is decrypted; SAMPLE-AES and other DRM are refused. DASH supports static manifests
  only: live manifests and DRM-protected streams are refused. A live HLS stream is recorded until it ends, and there
  is no way yet to stop a recording of a stream that never ends other than letting it stall.
- **yt-dlp.** Playlists are not supported: give the address of one video. The task's own speed limit is passed to
  yt-dlp, but the queue and daemon-wide limits do not apply to it. The downloaded build is pinned to a fixed
  release, and sites change often: install a current yt-dlp yourself and set `ytdlp.path` for best results.
- **Cloudflare and similar challenges.** JavaScript challenges are not solved. Optional TLS impersonation
  (`http.tls_impersonation`, off by default) retries with a Chrome-like handshake but does not run scripts.
- **ed2k** finds sources only through servers you list (`ed2k.servers`, `ed2k.server_met`), Kad (`ed2k.kad`) or the
  sources in the link itself.
- **A remote daemon cannot open files on your computer.** Folder pickers and "show in folder" only make sense on
  the machine that runs the daemon.

## What is not verified

- Real-machine runs for the installer paths listed above.
- Behaviour on the Linux desktops and Windows versions you use: the manual test lists in the app repository are
  still unticked for macOS, Windows, GNOME and KDE.
- The Safari path end to end on current macOS and Safari versions.

## Next steps

- [FAQ](../faq.md)
- [Troubleshooting](../guides/troubleshooting/index.md)
- [Security model](../concepts/security.md): what the threat models do not cover.
