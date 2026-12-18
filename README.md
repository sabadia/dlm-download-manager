<div align="center">

<img src="apps/dlm_app/assets/icon/dlm_256.png" alt="DLM" width="112" />

# DLM

**A download manager that feels at home on your desktop.**<br />
Fast, tidy and quiet. Paste a link, go and make a coffee, come back to your file.

**[Documentation](https://dlm-download-manager.slog.cloud/)**

[![Latest release](https://img.shields.io/github/v/release/sabadia/dlm-download-manager?label=download&color=4F5BD5)](https://github.com/sabadia/dlm-download-manager/releases/latest)
[![macOS · Windows · Linux](https://img.shields.io/badge/macOS%20%C2%B7%20Windows%20%C2%B7%20Linux-supported-4F5BD5)](#install)
[![Licence](https://img.shields.io/badge/licence-Apache--2.0-4F5BD5)](LICENSE)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="documentation/images/macos/downloads_dark.png">
  <img src="documentation/images/macos/downloads_light.png" alt="DLM showing a list of downloads with the details pane open" width="860">
</picture>

</div>

---

## Why you might like it

- 🧭 **It looks like it belongs.** On a Mac it looks like a Mac app, on Windows like a Windows app, on GNOME and
  KDE like theirs. It follows your light or dark mode and your accent colour.
- 🚀 **It is fast, even with a mountain of downloads.** Tens of thousands of items scroll smoothly, and it
  starts in about a quarter of a second.
- 🔗 **It deals with the awkward stuff.** Expiring links, sites that need a login, pages that hide the file,
  video pages, torrents: DLM handles them so you do not have to.
- 🔒 **It is private.** Everything runs on your computer. Passwords and cookies live in your system's secure
  storage and never end up in a log.
- 🆓 **It is free and open source** under the Apache-2.0 licence.

---

## Install

Pick your system. It takes about a minute.

| | |
|---|---|
| 🍎 **macOS** | `brew install --cask sabadia/tap/dlm-app`<br />or download the **`.dmg`** from the [latest release](https://github.com/sabadia/dlm-download-manager/releases/latest) and drag DLM to Applications. |
| 🪟 **Windows** | Download the **`…_setup.exe`** from the [latest release](https://github.com/sabadia/dlm-download-manager/releases/latest). It installs just for you; no administrator needed. Prefer no installer? Use the portable **`.zip`**. |
| 🐧 **Linux** | Download the **`.deb`**, **`.rpm`** or **`.tar.gz`** from the [latest release](https://github.com/sabadia/dlm-download-manager/releases/latest). |

**Prefer one command?** The installer sets up (and later updates or removes) the app, the command-line
tool and the browser extension for you, and checks every download:

```sh
curl -fsSL https://raw.githubusercontent.com/sabadia/dlm-server/main/scripts/install.sh | sh -s -- install app   # macOS, Linux
irm https://raw.githubusercontent.com/sabadia/dlm-server/main/scripts/install.ps1 | iex                           # Windows: opens a menu
```

More options in the [install guide](https://dlm-download-manager.slog.cloud/install/).

Every file comes with a checksum (and `SHA256SUMS` lists them all) so you can check your download.

> **Good to know: the app is not signed yet.** That is why your computer is a little suspicious of it
> the first time.
>
> - **macOS** says it cannot check the app: right-click DLM in Applications, choose **Open**, then **Open**
>   again. Or run `xattr -dr com.apple.quarantine /Applications/DLM.app` once.
> - **Windows** shows "Windows protected your PC": click **More info**, then **Run anyway**.
>
> You only do this once. Signed builds are planned.

**Updating with Homebrew:** `brew upgrade dlm-app`. (There is no `dlm@latest`, and plain `dlm` is the
command-line tool. Homebrew 7 may ask you to run `brew trust --tap sabadia/tap` once.)

---

## Your first download in 30 seconds

1. **Open DLM.** The first time, it asks where to save files and shows which helper tools it found.
2. **Press <kbd>Ctrl</kbd>+<kbd>N</kbd>** (<kbd>⌘</kbd>+<kbd>N</kbd> on a Mac), or drop a link or a `.torrent`
   file onto the window.
3. **Paste your links**, one per line, and press **Add**.

<div align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="documentation/images/macos/add_dialog_dark.png">
  <img src="documentation/images/macos/add_dialog_light.png" alt="The Add downloads dialog" width="640">
</picture>
</div>

That is it. DLM shows progress, speed and time left, and tells you when it is done. Close the window and it
keeps going quietly from the menu bar or tray.

---

## What it can do

### Download almost anything

- **Web files** split into several connections at once, so big files arrive faster, and **resume** where
  they stopped if your connection drops.
- **Torrents and magnet links**, plus FTP, video streams (HLS and DASH) and ed2k.
- **Video and audio pages** through yt-dlp, when you have it installed.
- **Patterns**: type `http://site/photo[001-100].jpg` and get all one hundred.
- **Lists**: import a list of links from a file, or export your downloads.
- **Mirrors and checksums**: give DLM other places that have the same file, and a checksum to verify it.

### Stay in control

- **Queues** that run at the times you choose, with a weekly schedule, speed limits, quotas and a plan for
  when they finish (do nothing, stop, sleep, shut down).
- **Turbo**: lift the speed limit for an hour with one click.
- **Categories** that sort finished files into the right folders by type.
- **Pause, resume and retry** one download or a hundred.
- **A live details pane** for each download: files, a speed graph, a map of its segments, and its links.

<div align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="documentation/images/macos/settings_dark.png">
  <img src="documentation/images/macos/settings_light.png" alt="The settings window" width="640">
</picture>
</div>

### Links that fix themselves

Download links often expire halfway. DLM remembers the page each link came from and **gets a fresh link for
you**, even from pages that need a real browser, a login or cookies. Your download carries on as if nothing
happened.

### Your browser's downloads, in DLM

DLM has its own **browser extension**, so the downloads you start in your browser can go straight to DLM.
Install it once and your browser stops juggling big files: DLM downloads them faster, resumes them, queues
them and keeps them tidy. See [Browser extension](#browser-extension) below for how to install and use it.

### Always within reach

- 🔔 **Notifications** when a download finishes, fails or a queue ends, with buttons to open the file, show
  it in its folder, or try again.
- 🧲 **Open links from anywhere:** magnet links, torrent files and `dlm:` links open straight in DLM.
- 📋 **Clipboard helper** (off until you turn it on) offers to add a link you just copied.
- ⌨️ **Global shortcuts** (you choose them) to show DLM or add the link on your clipboard from any program.
- 🌙 **Keeps your Mac or PC awake** while it downloads, and shows progress on the dock or taskbar.
- 🔎 **Search, filter, sort and group** your list, and a **command palette** (<kbd>Ctrl</kbd>/<kbd>⌘</kbd>+<kbd>K</kbd>)
  that finds any action by name.

### Made for everyone

- Works with the keyboard from top to bottom, labelled for screen readers, with high contrast and large text
  supported.
- Follows your system's light or dark mode, accent colour, text size and reduced-motion setting.
- Ready for translation, with a language picker (English today).

---

## Browser extension

The [**DLM browser extension**](https://github.com/sabadia/dlm-extension) is the companion for the app. It
works with **Chrome, Edge, Brave and other Chromium browsers, and with Firefox**, and it talks only to the DLM
on your own computer (or a DLM service you add yourself).

### What it does

- 🪄 **Takes over browser downloads.** Click a download link as usual and DLM picks it up, with the cookies and
  referrer the site needs. Hold <kbd>Alt</kbd> while clicking to keep one in the browser. You choose what it takes:
  a minimum size, file types, sites to leave alone or always take, and an "ask first" prompt.
- 🗂️ **A Files panel for the page you are on.** The toolbar button opens a **side panel** (a sidebar in Firefox)
  that lists only the real files and media of the open page, each with its **size**, largest first. Files are
  named after the **page title** by default (one click switches to the file's own name), links that redirect are
  followed to the real file, and pages that are not downloads never show up.
- 🌐 **Download with DLM's browser** for pages that hide the file, and **send this site's cookies to DLM** (after
  a confirmation) for sites that need a sign-in.
- 🖱️ **Right-click menus** to send a link, image, video or a whole page to a chosen queue, or to review and send
  every link on a page.
- 🧲 **Magnet links**, streams (HLS and DASH) with a quality choice, and **expired links**: when a link dies
  halfway, the extension tells you, opens the page, and gives the fresh link to the same download.
- 🔒 **Private by design.** No analytics, no accounts, nothing sent anywhere except to your DLM. Each browser
  is paired with a code you compare and allow in the app, and you can revoke it at any time.

### Install it

1. **Install and open the DLM app** (see [Install](#install)) once.
2. Download the extension from the [latest extension release](https://github.com/sabadia/dlm-extension/releases/latest):
   - **Firefox:** open `dlm-extension-<version>-firefox.xpi` in Firefox. It is signed by Mozilla, so no
     developer settings are needed.
   - **Chrome, Edge, Brave:** unzip `dlm-extension-<version>-chrome.zip` into a folder you will keep, open
     `chrome://extensions` (`edge://extensions`, `brave://extensions`), turn on **Developer mode**, choose
     **Load unpacked** and pick that folder. The extension is not in a browser store yet, so the browser shows its
     usual developer-mode notice; that is expected.
3. In DLM, open **Manage ▸ Access ▸ Browser extension** and choose **Install** for your browser. This lets the
   browser find the app.
4. In the extension's options, follow **Get started**: it shows a six-digit code. Check it matches the one DLM
   shows and choose **Allow**. Then press **Send a test download**.

More detail, including updating and troubleshooting, is in the
[extension install guide](https://github.com/sabadia/dlm-extension/blob/main/docs/install.md) and the
[extension guide](https://dlm-download-manager.slog.cloud/guides/extension/).

### Use it

- Click the **DLM button** to open the Files panel for the page you are on. Press **Download** on a file, tick
  several and download them together, or use **⋯** to download with DLM's browser or copy the link.
- Download in the browser as you always did; DLM takes over the ones your rules choose.
- Right-click a link, image, video or page and choose **Send to DLM**.
- The shortcut <kbd>Alt</kbd>+<kbd>Shift</kbd>+<kbd>D</kbd> opens the Files panel.

---

## It looks native, on every desktop

One app, four looks. Each one follows its desktop's own style.

<div align="center">

| macOS | Windows |
|:---:|:---:|
| <img src="documentation/images/macos/downloads_light.png" alt="DLM on macOS" width="400"> | <img src="documentation/images/fluent/downloads_light.png" alt="DLM on Windows" width="400"> |
| **GNOME** | **KDE Plasma** |
| <img src="documentation/images/adwaita/downloads_light.png" alt="DLM on GNOME" width="400"> | <img src="documentation/images/breeze/downloads_light.png" alt="DLM on KDE Plasma" width="400"> |

<sub>These pictures are drawn by our automated tests with sample data, so they always match the app.
<a href="documentation/images/README.md">See them all, in light and dark.</a></sub>

</div>

---

## DLM in your browser

The same app also runs in a web browser, served by the [`dlm`](https://github.com/sabadia/dlm-server) daemon
itself, so you can reach a daemon on a NAS or a server from any device with nothing to install there.

```sh
dlm serve &            # the daemon (it serves the web app at its own address)
dlm web url            # http://127.0.0.1:17171/
```

On the machine the daemon runs on it opens straight away. To use it from other machines, give it a password
(`dlm web password set`, or **Manage → Access → Web access** in the desktop app) and let the daemon listen
beyond that machine with TLS (see the daemon's README); until a password is set, other machines are shown
a page saying how. Programs that use an API token are not affected either way.

What is different from the desktop app: a finished file is saved through your browser
(**Download to this computer**), a `.torrent` file can be dropped on the page, notifications come from the
browser (switch them on in Preferences), and it can be installed as an app from the browser's menu. What the
browser cannot do is left out: the tray, global shortcuts, starting with the computer, updating itself and
switching between servers. The page talks only to the daemon that served it and loads nothing from the
internet; text in scripts outside Latin letters and the symbols the interface itself uses (for example Chinese
file names) shows as empty boxes there, as the desktop app does not.

---

## Questions

**Where are my downloads saved?** In the folder you chose on first start. Change it any time in Settings, or
let categories sort files into different folders.

**Does it send my data anywhere?** No. DLM and its download service run on your computer. It only talks to
the sites you download from, and to GitHub if you ask it to check for updates.

**Does it need anything else installed?** No. DLM brings its own download service. For video pages it can use
`yt-dlp` and `ffmpeg` if you have them, and the first-start screen tells you what it found.

**Can I use a download service on another computer?** Yes. Point DLM at a remote `dlm` service and trust its
certificate the first time.

**Something went wrong.** See the [troubleshooting guide](https://dlm-download-manager.slog.cloud/guides/troubleshooting/), or
[open an issue](https://github.com/sabadia/dlm-download-manager/issues/new/choose) and paste the diagnostics from the
**About** page (they contain no secrets).

**Want to try newer builds?** Join the [beta](https://dlm-download-manager.slog.cloud/project/beta/).

---

## Learn more

| | |
|---|---|
| 📖 [Documentation](https://dlm-download-manager.slog.cloud/) | Getting started, every feature, the command line, the API, troubleshooting |
| 🧪 [Beta programme](https://dlm-download-manager.slog.cloud/project/beta/) | Help us check it on real machines |
| 🛠️ [Contributing](CONTRIBUTING.md) | Set up, add a component, a skin or a language |
| 🗺️ [Plan](documentation/internal/PLAN.md) | What is built and what is next |
| 🧩 [dlm](https://github.com/sabadia/dlm-server) | The download service and command-line tool behind DLM |

---

## For developers

DLM is a [Flutter](https://flutter.dev) desktop app on top of the [`dlm`](https://github.com/sabadia/dlm-server)
daemon, which does the downloading and exposes a REST API. The app bundles the daemon and manages it, or
connects to a remote one.

```sh
git clone https://github.com/sabadia/dlm-download-manager && cd dlm-download-manager
fvm install                      # Flutter and Dart are pinned in .fvmrc
dart pub get                     # one pub workspace for every package
cd apps/dlm_app && flutter run -d macos     # or windows, linux
```

`flutter run` starts the daemon it finds: set `DLM_DAEMON` to a binary, or put `dlm` on your `PATH`
(`bash tools/fetch_daemon.sh <version> <dir>` downloads a checksum-verified release). Run the checks CI runs:

```sh
dart format .
dart analyze --fatal-infos
dart run dlm_tools:check_imports
dart run dlm_tools:test_all --exclude-tags golden
```

The web app is the same code with its own entry point:

```sh
cd apps/dlm_app
flutter build web -t lib/main_web.dart --release --no-web-resources-cdn --pwa-strategy=none
dlm serve --address 127.0.0.1:17171    # with DLM_SERVER_WEB_DIR=build/web in the environment
(cd test_web && npm ci && DLM=$(which dlm) npx playwright test)    # real daemon, real browser
```

```
apps/dlm_app/      the Flutter app, its platform runners and the web app (lib/main_web.dart, web/, test_web/)
apps/dlm_gallery/  every UI component in every skin, for development
packages/          dlm_api, dlm_core, dlm_ui_kit, dlm_skin_*, dlm_platform, dlm_l10n
tools/             checks and release scripts
packaging/         per-OS installers, Homebrew cask
documentation/     sources of the documentation site, the plan, architecture decisions
```

The look of each desktop is a *skin* on a shared UI kit, so features never care which OS they run on.
Read [the UI kit notes](documentation/project/development/ui-kit.md) and [the app shell](documentation/project/development/app-shell.md) to see how it fits together,
and [the engineering conventions](documentation/internal/CONVENTIONS.md) before sending a change.

---

## Credits

DLM was inspired by [**Gopeed**](https://github.com/GopeedLab/gopeed), the fast, modern and open source
download manager built with Go and Flutter. Gopeed showed what a friendly cross-platform download manager can
be, and we are grateful to **its developers and contributors** for the idea and for the example they set, and for
making it freely available to everyone.

DLM is its own, separate project: it is written from scratch, is licensed under Apache-2.0, and contains no
Gopeed code. If you like what DLM does, please also take a look at Gopeed and give it a star. ⭐


---

<div align="center">

Made with ☕ and Flutter · [Apache-2.0](LICENSE) · See [NOTICE](NOTICE)

</div>
