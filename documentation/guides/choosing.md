# Choose what to install

DLM has four parts, and most people need only one or two. This page helps you pick; the next pages install them
and make a first download.

## Which part do I need?

| I want to... | Install | Notes |
|---|---|---|
| Download files on my own Mac, PC or Linux desktop | The **desktop app** | It brings its own download service (the `dlm` daemon), so nothing else is needed. |
| Send downloads from my browser to DLM | The desktop app **and** the **browser extension** | The extension talks to the app on the same computer. |
| Use DLM on a NAS or home server, from other devices | The **daemon** (`web` kind of the installer) | Open the web version in any browser. Needs a password and TLS for other devices. See [Remote access](daemon/remote-access.md). |
| Script downloads, or use DLM from a terminal | The **daemon and CLI** (`cli` kind) | One binary, `dlm`, is both the daemon and the command-line client. |
| Let an AI assistant manage downloads | The daemon | Its MCP endpoint is built in. See [MCP and agents](daemon/mcp-and-agents.md). |

## The short answer

1. Install the **desktop app** ([Install](../install.md)).
2. Make a [first download](../getting-started.md).
3. Add the [browser extension](extension/install.md) if you want your browser's downloads to go to DLM.

Everything else can wait until you need it.

## Audience map

=== "I just want to download things"

    1. [Install the app](../install.md)
    2. [Your first download](../getting-started.md)
    3. [Adding downloads](app/adding-downloads.md) and [managing them](app/managing-downloads.md)
    4. [Keyboard shortcuts](app/shortcuts.md)

=== "I use a browser a lot"

    1. [Install the extension](extension/install.md) and [pair it](extension/pairing.md)
    2. [Using the extension](extension/using.md) and [what it takes over](extension/rules.md)
    3. [Video and streams](extension/video-and-streams.md)

=== "I run a server or NAS"

    1. [Install and run the daemon](daemon/install-and-run.md)
    2. [Remote access](daemon/remote-access.md) and [web remote access](web/remote-access.md)
    3. [Hardening checklist](hardening.md)
    4. [Data and backup](daemon/data-and-backup.md)

=== "I script or automate"

    1. [CLI guide](command-line.md) and the [command reference](../reference/cli.md)
    2. [Using the REST API](api.md), [events](../reference/events.md) and [webhooks](daemon/webhooks.md)
    3. [Plugins](daemon/plugins.md) and [MCP](daemon/mcp-and-agents.md)

=== "I want to contribute"

    1. [Developers overview](../project/development/index.md)
    2. [Architecture](../concepts/architecture.md)
    3. [Building and testing](../project/development/building-and-testing.md) and [Contributing](../project/contributing.md)
