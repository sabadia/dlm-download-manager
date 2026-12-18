# How the parts fit together

DLM is one download service with several ways to talk to it. Understanding that single idea answers most "where does
this run?" and "why do I need that?" questions. This page is the user-level picture; contributors will find the code
level in [Architecture](architecture.md).

## One engine, many front ends

The **`dlm` daemon** does all the downloading. It keeps the list of downloads in a local database, runs queues,
schedules, retries and resumes, talks to websites, and exposes everything through a REST API on a local address
(by default `127.0.0.1:17171`, reachable only from the same computer).

Everything else is a client of that API:

```mermaid
flowchart LR
    subgraph Your computer or server
        D["dlm daemon<br/>(dlm serve)"]
        DB[(Database<br/>and files)]
        D --- DB
    end
    APP["Desktop app"] -->|REST + events| D
    WEB["Web version<br/>(in a browser)"] -->|REST + events| D
    CLI["dlm command line"] -->|REST| D
    SCRIPT["Your scripts and<br/>AI assistants (MCP)"] -->|REST / MCP| D
    EXT["Browser extension"] -->|"pairs through Native Messaging,<br/>then REST with a scoped token"| D
    D -->|downloads| NET(("Websites, torrent<br/>peers, FTP, streams"))
```

| Part | What it is | Where it runs |
|---|---|---|
| **Daemon** (`dlm serve`) | The service that downloads, with the REST API, an events stream, an MCP endpoint and the web UI. | On your computer, or on a NAS or server. |
| **Desktop app** | A Flutter app that shows and controls downloads. It starts its own daemon and keeps it running, or connects to one you point it at. | macOS, Windows, Linux. |
| **Web version** | The same app compiled for browsers, served by the daemon at its own address. | In any modern browser. |
| **Command line** (`dlm ...`) | The same program as the daemon, used as a client: one command for every API operation. | Wherever you can reach a daemon. |
| **Browser extension** | Hands your browser's downloads to DLM and lists the files on the page you are viewing. | Chromium browsers and Firefox. |

## The desktop app and its daemon

The desktop app carries a copy of the daemon. When you open the app it finds that copy and runs
`dlm serve --home <its own folder> --address 127.0.0.1:0` (an automatic free port). It watches the process, restarts it
after a crash with growing pauses, takes over a daemon that is already running for the same folder (for example a
second app window, or one kept running after the app quit), and replaces a running daemon of a different version after an
update.

Two consequences are worth knowing:

- **The app's daemon is separate from one you start yourself.** The app keeps its data in its own folder (the
  `daemon` folder of the app's data directory), while a `dlm serve` you start by hand uses the default directories and
  address. They are two daemons with two lists of downloads. To use one list from both, point the app at your daemon
  (see [Remote daemons](../guides/app/remote-daemons.md)) or point the CLI at the app's folder with `dlm --home <that folder> ...`,
  which makes it read that daemon's address and token. [Files and paths](../reference/files.md) lists the folders.
- **Closing the window does not stop downloads** when the app can stay in the menu bar or tray.

## Local, remote and the web

| You want | What to do |
|---|---|
| Everything on one computer | Install the app. It is all you need. |
| The app on your laptop, downloads on a home server | Run the daemon on the server and [connect the app to it](../guides/app/remote-daemons.md). |
| No app on the device at all | Run the daemon and open the [web version](../guides/web/index.md) in a browser. |
| Scripts or tools | Use the [CLI](../guides/command-line.md) or the [REST API](../guides/api.md). |

A daemon listens on the loopback address only, unless you turn on remote mode, which **requires TLS**. Clients prove who
they are with a **bearer token**; browsers using the web version sign in with a **password** instead and get a session
cookie. The details are in [Security](security.md) and [Remote access](../guides/daemon/remote-access.md).

## How the browser extension connects

1. You install the extension and the app registers a **native host** (`dlm native-host`) that the browser may start.
2. The extension asks the native host to **pair**. A six-digit code appears in the extension and in the app; you check
   they match and choose **Allow**.
3. From then on the extension calls the daemon's REST API directly with a token that has limited scope. You can revoke
   it at any time.

The extension can also talk to a **remote** daemon, using a URL and a token you enter yourself. See
[Pairing](../guides/extension/pairing.md) and [Remote targets](../guides/extension/remote-targets.md).

## What happens to a link

```mermaid
flowchart LR
    A["Add a link"] --> B["Resolve<br/>(probe the link)"]
    B --> C["Queue"]
    C --> D["Download<br/>(several connections)"]
    D -->|link expired| E["Refresh the link"]
    E --> D
    D --> F["Post-process<br/>(checksum, extract)"]
    F --> G["Done: notify, webhooks"]
```

1. **Resolve.** The daemon probes the link to learn the name, size and whether it can resume.
2. **Queue.** The download waits in a queue. Each queue has its own number of slots, schedule, limits and quota.
3. **Download.** An engine for the link's protocol (HTTP, FTP, HLS, DASH, BitTorrent, ed2k, yt-dlp, or a headless
   browser) does the work, with the speed limits of the task, the queue and the whole program applied.
4. **Refresh.** If the server says the link has expired, DLM gets a new one from the page it came from, then carries on
   from the same place. See [Expired links](../guides/daemon/link-refresh.md).
5. **Post-process.** Verify a checksum and run actions such as extracting an archive. (The category folder was already chosen when
   the download started; the file is not moved afterwards.) See [Categories and post-processing](../guides/daemon/categories-and-post-processing.md).
6. **Finish.** DLM sends notifications and calls webhooks and plugins.

## Settings that inherit

Settings (speed limit, connections, retries, and so on) exist at four levels, and the nearest one that sets a value wins:

**Defaults, then Global, then the queue, then the task.**

So you can limit all downloads to 2 MiB/s, give one queue no limit, and give one task its own. DLM can show where a value
came from. See [Settings and limits](../guides/daemon/settings-and-limits.md) and, in the app, [Settings](../guides/app/settings.md).

## Next steps

- [Install](../install.md) if you have not yet
- [The desktop app tour](../guides/app/index.md)
- [The glossary](glossary.md) for the words used here
