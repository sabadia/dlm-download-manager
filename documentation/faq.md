# Frequently asked questions

Short, honest answers for everyone: new users, people running DLM on a server, and people who script it. Each answer
links to the page that explains more. If your question is not here, see [Getting help](project/about.md#getting-help).

## The basics

### What is DLM?

A download manager for files, torrents and streams. A program called the **daemon** (`dlm`) does the downloading.
The **desktop app**, the **web version**, the **command line** and the **browser extension** are different ways of
controlling it. See [About DLM](project/about.md) and [How it fits together](concepts/how-it-works.md).

### Do I need all the parts?

No. Most people install the desktop app, which brings its own daemon. Add the browser extension if you want your
browser's downloads to go to DLM. On a server or NAS, install only the daemon and use the web version or the CLI.
See [Install](install.md).

### Which systems does it run on?

- **Desktop app:** macOS (universal build), Windows on x86-64 and Linux on x86-64. There is no Arm build of the app
  for Windows or Linux today.
- **Daemon and CLI:** Linux, macOS and Windows, on `amd64` and `arm64`.
- **Web version:** any modern browser, served by a daemon.
- **Extension:** Chromium browsers (Chrome 116 or later and compatible), Firefox 140 or later, and limited
  groundwork for Safari.

See [Known limitations](project/roadmap.md).

### Is it free? What is the licence?

Yes. All three repositories are under the Apache License 2.0. The code has no account, no sign-in to a DLM
service and no licence check.

### Why does my computer warn me when I open the app?

The app is not signed or notarised yet, so macOS and Windows are cautious the first time. The steps to open it are
in [Troubleshooting](guides/troubleshooting/index.md#the-system-warns-about-the-app-when-it-is-first-opened).

## What it can download

### What kinds of download does it handle?

HTTP and HTTPS (split into several connections, with resume), FTP and FTPS, HLS and DASH streams (with ffmpeg),
BitTorrent and magnet links, ed2k, and video or audio pages through yt-dlp. See [Protocols](guides/daemon/protocols.md),
[Torrents](guides/app/torrents.md) and [Video and streams](guides/app/video-and-streams.md).

### Does it download protected (DRM) video?

No. HLS with AES-128 is decrypted, but SAMPLE-AES and other DRM are refused, and DASH streams with DRM are refused.

### What about links that expire?

DLM remembers the page each link came from and asks for a fresh link when the old one dies, by reopening the page
in an internal browser, with a plugin, or through the browser extension. See [Expired links](guides/app/expired-links.md)
and [Link refresh](guides/daemon/link-refresh.md).

### Can it download a whole playlist?

Not with the yt-dlp engine: give the address of one video. You can add many links at once, and patterns such as
`photo[001-100].jpg` expand into many downloads.

## Privacy and safety

### Does DLM send my data anywhere?

No telemetry, no analytics and no accounts. It talks to the sites you download from, to peers if you use torrents,
and to GitHub when you press **Check for updates** or look for a new server version under **Manage > Daemon** (and to fetch helper programs such as ffmpeg when a download
needs one and none is installed). The full list is on [Privacy and data](concepts/privacy.md).

### Is it safe to open DLM to the network?

By default the daemon listens on your own computer only. Listening on another address needs TLS, and you should
set a password for the web version and use named tokens. Follow the [Hardening checklist](guides/hardening.md)
before exposing it, and do not put an unprotected daemon on the open internet.

### Where are my passwords and cookies kept?

Cookie values, stored site logins and webhook secrets are encrypted in the daemon's database, with a key held in the
operating system's keyring (or in a file only you can read when there is no keyring). The desktop app keeps the
token for a remote server in the system's secure storage. See the [Security model](concepts/security.md).

### Can a web page make the extension download things?

Only in narrow ways the extension's threat model describes: page messages are limited to a few handlers, need real
user input, and the extension's token cannot change settings, run programs or delete data. See
[Security model](concepts/security.md#browser-extension-tokens-and-pairing).

## Using it

### Where are downloads saved?

In the folder you choose in the app (it asks on first start) or the `downloadDir` setting of the daemon. Categories
can sort finished files into other folders. See [Categories](guides/app/categories.md) and
[Settings and limits](guides/daemon/settings-and-limits.md).

### Can I run it on a NAS or a server with no screen?

Yes: run the daemon and open the [web version](guides/web/index.md) from any browser, or use the CLI. For access from
other machines you need TLS and a web password. See [Install and run](guides/daemon/install-and-run.md) and
[Remote access](guides/daemon/remote-access.md).

### Can the desktop app control a daemon on another computer?

Yes. Add it under **Manage**, **Daemon**, **Servers**, using an `https://` address and a token. The first time the
app asks you to trust the certificate's fingerprint. See [Remote daemons](guides/app/remote-daemons.md).

### Can several people share one daemon?

You can give each client its own named token, and the web UI has one username and password. There are no separate
user accounts: every `admin` credential can do everything, so share a daemon only with people you trust that much.
A `read` token lets someone watch but not change anything.

### Can I script it or use it from an AI assistant?

Yes. Every API operation has a CLI command (see the [CLI guide](guides/command-line.md) and
[reference](reference/cli.md)), the REST API is documented on [API](guides/api.md), and the daemon offers an
MCP endpoint for assistants with limits on what they can change (see
[MCP and agents](guides/daemon/mcp-and-agents.md)).

### How do I update?

Nothing updates by itself. In the app, **Manage**, **About**, **Updates**, **Check for updates** tells you when a new
version exists; on Homebrew run `brew upgrade dlm-app`. The installer script has `update`. The extension on Chromium
browsers is replaced by hand. See [Known limitations](project/roadmap.md#updates-are-checked-by-hand).

### What is the beta channel?

Beta builds are prereleases for people who want to test early. Switch in **Manage**, **About**, **Updates**,
**Channel**. See [Release channels](project/about.md#release-channels).

## Compared with other tools

### How is DLM different from the downloads built into my browser?

The browser extension hands the browser's downloads to DLM, which splits them into several connections, resumes them,
queues them and sorts them into folders. Safari cannot do that part, because it has no downloads API.

### Is it related to Gopeed?

DLM was inspired by [Gopeed](https://github.com/GopeedLab/gopeed), the fast, modern and open source download manager
built with Go and Flutter. We are grateful to its developers and contributors for the idea and for the example they
set. DLM is its own, separate project: it is written from scratch, is licensed under Apache-2.0 and contains no
Gopeed code. If you like what DLM does, please also take a look at Gopeed and give it a star.

This page makes no other comparison with other download managers, because there is nothing in the code to prove one.

## Problems

### The app says it cannot reach the download service.

See [Troubleshooting](guides/troubleshooting/index.md#the-app-cannot-reach-the-download-service).

### Port 17171 is already in use.

Another daemon, possibly the one from the app, is probably running. Use another address:
`dlm serve --address 127.0.0.1:17172`, and tell clients with `--server`. See
[Install and run](guides/daemon/install-and-run.md).

### Where do I report a bug or a security problem?

Bugs: [Getting help](project/about.md#getting-help). Security problems:
[Reporting a vulnerability](project/security.md), privately.

## Next steps

- [Troubleshooting](guides/troubleshooting/index.md)
- [Known limitations](project/roadmap.md)
- [Glossary](concepts/glossary.md)
