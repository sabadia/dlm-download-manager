# About DLM

What DLM is, the repositories it is built from, its licence and credits, how releases are made, and where to get
help.

## What DLM is

DLM is a download manager for files, torrents and streams. It is made of a small number of parts that work
together:

- **The daemon (`dlm`).** A single program written in Go. `dlm serve` runs the daemon, which does the downloading
  and offers a REST API, live events, an MCP endpoint for AI assistants and the web version of the app. Every
  other `dlm` command is a command-line client of that API.
- **The desktop app.** A Flutter app for macOS, Windows and Linux. It starts and supervises its own copy of the
  daemon, or connects to a daemon on another machine. It has four native-looking skins: macOS, Fluent (Windows),
  Adwaita (GNOME) and Breeze (KDE).
- **The web version.** The same app compiled for the browser, embedded in the daemon and served by it.
- **The browser extension.** For Chromium browsers (Chrome, Edge, Brave and others) and Firefox. It hands
  downloads from the browser to DLM. There is groundwork for Safari, with limits (see
  [Known limitations](roadmap.md)).

How they fit together is on [How it fits together](../concepts/how-it-works.md).

## Repositories, versions and licences

| Part | Repository | Version in this documentation | Licence |
|---|---|---|---|
| Daemon and CLI | [sabadia/dlm-server](https://github.com/sabadia/dlm-server) | v0.9.2 | Apache-2.0 |
| Desktop app and web app | [sabadia/dlm-download-manager](https://github.com/sabadia/dlm-download-manager) (formerly `dlm-app`, which redirects) | 0.6.1 | Apache-2.0 |
| Browser extension | [sabadia/dlm-extension](https://github.com/sabadia/dlm-extension) | 0.4.0 | Apache-2.0 |

Each repository carries the Apache License 2.0 in `LICENSE` and a `NOTICE` file that reads "Copyright 2026
sabadia" and says third-party dependencies keep their own licences. The three version numbers are independent of
one another. Two pins tie them together:

- The app bundles a specific daemon release. The app 0.6.1 pins daemon v0.9.1 (`packaging/daemon-version`).
- The daemon embeds a specific build of the web app. The daemon v0.9.2 pins web app v0.6.0
  (`packaging/web-version`).

The app also checks that its daemon is compatible and tells you if either is too old for the other
(**Manage**, **About**, **Together**).

### Third-party notices

- The **web app** bundles the font Noto Sans Symbols (copyright The Noto Project Authors) under the SIL Open Font
  License 1.1. It is used for the arrows in the status bar and event list.
- The desktop app and the extension ship a software bill of materials (a CycloneDX file) with each release,
  listing the packages they were built from. The app also lists its open-source licences under **Manage**, **About**, **Open-source licences**.
- Helper programs the daemon can download or use, such as ffmpeg, yt-dlp and Chrome's headless shell, are separate
  programs and keep their own licences. See [Privacy and data](../concepts/privacy.md#helper-downloads-on-by-default-only-when-needed).

## Credits

DLM was inspired by [Gopeed](https://github.com/GopeedLab/gopeed), the fast, modern and open source download
manager built with Go and Flutter. Gopeed showed what a friendly cross-platform download manager can be, and we are
grateful to its developers and contributors for the idea and for the example they set, and for making it freely
available to everyone.

DLM is its own, separate project: it is written from scratch, is licensed under Apache-2.0, and contains no Gopeed
code. If you like what DLM does, please also take a look at Gopeed and give it a star.

The daemon's `NOTICE` adds a clean-room statement: the design of the project was informed by studying the publicly
available architecture of GopeedLab/gopeed (GPL-3.0); no source code from Gopeed has been copied or adapted into
the repository.

## Release channels

There are two channels, **stable** and **beta**.

- **Stable** releases are ordinary releases, such as `v0.9.2`. Homebrew carries stable releases only.
- **Beta** releases are GitHub *prereleases*, tagged with a suffix such as `v0.2.0-beta.1`. They exist to check the
  app on real machines. The [beta programme](https://github.com/sabadia/dlm-download-manager/blob/main/documentation/project/beta.md)
  asks for testers on macOS, Windows, GNOME and KDE.

How to choose a channel:

- **Desktop app:** **Manage**, **About**, **Updates**, **Channel**, then **Stable** or **Beta**. Then press
  **Check for updates**. The check only looks; it installs nothing. On Linux it can open the release page for you.
  On Homebrew installs it tells you to run `brew upgrade dlm-app`. See
  [Privacy and data](../concepts/privacy.md#update-checks-only-when-you-press-the-button) for what the check
  contacts.
- **Installer script:** `--channel beta` takes pre-releases of every part it installs. See
  [Install](../install.md).

## Getting help

- **Using the app, the CLI or the extension:** start with [Troubleshooting](../guides/troubleshooting/index.md) and the
  [FAQ](../faq.md). Each part has its own troubleshooting page, linked from there.
- **A bug or a question about the desktop app or the web app:**
  [open an issue](https://github.com/sabadia/dlm-download-manager/issues/new/choose). Paste the diagnostics from
  **Manage**, **About**, **Copy diagnostics**: they contain versions and recent log lines with secrets removed.
  Read them before you paste.
- **The daemon or the command line:** [issues of dlm-server](https://github.com/sabadia/dlm-server/issues).
  `dlm version` and `dlm system info` give the versions to include.
- **The browser extension:** [issues of dlm-extension](https://github.com/sabadia/dlm-extension/issues). In the
  options, **Advanced**, **Copy diagnostics** gives text that holds no token or cookie.
- **A security problem:** do not use a public issue. See [Reporting a vulnerability](security.md).

## Contributing

DLM is open source and welcomes changes: bug fixes, new skins, new languages and more. How to set up, build, test
and send a change is on [Contributing](contributing.md); an overview of the code is on
[For developers](development/index.md).

## Next steps

- [FAQ](../faq.md)
- [Known limitations](roadmap.md)
- [Glossary](../concepts/glossary.md)
