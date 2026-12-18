# The dlm daemon and command line

The daemon is the part of DLM that does the downloading. It is one program, `dlm`, written in Go with no runtime to install. `dlm serve` runs the daemon; every other `dlm` command is a client that talks to it. The desktop app, the web version, the browser extension and AI assistants all use the same daemon through the same API.

This section is for people who run the daemon themselves (on a desktop, a NAS or a server), script it, or want to know exactly what it does. If you only use the desktop app, you can ignore most of it.

## What the daemon provides

- **Protocols:** multi-connection HTTP(S) with resume, FTP/FTPS, HLS and DASH streams, BitTorrent and magnet links with seeding rules, ed2k, and video pages through yt-dlp. See [Protocols](protocols.md).
- **Queues and settings:** several independent queues, with settings that inherit Defaults, Global, Queue, Task and show where each value comes from. Speed limits nest; queues have schedules, quotas and an action when they finish. See [Tasks and queues](tasks-and-queues.md) and [Settings and limits](settings-and-limits.md).
- **Links that expire:** each task remembers where its link came from and can get a new one. See [Link refresh](link-refresh.md).
- **A headless browser and a cookie store** for pages that only a browser can handle. See [Browser and cookies](browser-and-cookies.md).
- **After a download:** checksum verification, sorting into category folders, archive extraction, your own commands and a virus-scan hook. See [Categories and post-processing](categories-and-post-processing.md).
- **Integration:** a REST API with live events, [webhooks](webhooks.md), JavaScript [plugins](plugins.md), an [MCP server for AI assistants](mcp-and-agents.md), and the web version of the app served from the daemon itself.

## How the pieces connect

```mermaid
flowchart LR
    app[Desktop app] --> d
    web[Web app in a browser] --> d
    ext[Browser extension] --> d
    cli[dlm CLI] --> d
    ai[AI assistant via MCP] --> d
    d[dlm daemon: REST, events, MCP] --> engines[Download engines]
    d --> db[(SQLite database)]
    engines --> files[Your files]
```

The daemon listens on `127.0.0.1:17171` by default, accepts only requests with its API token, and stores everything in a SQLite database in its data folder. A new daemon creates its token and database on first start.

## Where to start

| I want to... | Read |
|---|---|
| Install the daemon and keep it running | [Install and run](install-and-run.md) |
| Learn the commands with real output | [CLI guide](../command-line.md) |
| Understand queues, states and the scheduler | [Tasks and queues](tasks-and-queues.md) |
| Tune speed, connections, retries, proxies | [Settings and limits](settings-and-limits.md) |
| Download torrents, streams, video pages, FTP | [Protocols](protocols.md) |
| Sort files and run something after a download | [Categories and post-processing](categories-and-post-processing.md) |
| Understand and fix expired links | [Link refresh](link-refresh.md) |
| Handle login-protected or script-made links | [Browser and cookies](browser-and-cookies.md) |
| Get notified when something happens | [Webhooks](webhooks.md) |
| Add support for a site with code | [Plugins](plugins.md) |
| Let an AI assistant manage downloads | [MCP and agents](mcp-and-agents.md) |
| Reach the daemon from another machine | [Remote access](remote-access.md) |
| Back up, move or upgrade a daemon | [Data and backup](data-and-backup.md) |
| Fix a problem | [Troubleshooting](../troubleshooting/daemon.md) |

Reference material lives elsewhere: the [CLI reference](../../reference/cli.md), the [API guide](../api.md) and the [full API operations](../../reference/api.md), [events](../../reference/events.md), [boot configuration](../../reference/configuration.md), [error codes](../../reference/errors.md) and [files and paths](../../reference/files.md).

## The two kinds of configuration

It helps to keep these apart:

- **Boot configuration** decides how the daemon starts: listen address, directories, TLS, which engines are on, the browser, ffmpeg and yt-dlp paths. It is read from a YAML file, environment variables (`DLM_...`) and flags, and changes need a restart. Change it with `dlm config set`.
- **Settings** decide how downloads behave: connections, speed limits, retries, proxies, refresh and post-actions. They live in the database, apply immediately and are layered. Change them with `dlm settings set`, `dlm queue set` and `dlm task set`, or in the app.

## Versions

This documentation describes daemon v0.9.2 (API version 1). `dlm version` prints the client and daemon versions. The daemon is open source (Apache-2.0) at [github.com/sabadia/dlm-server](https://github.com/sabadia/dlm-server).
