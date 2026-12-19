---
title: DLM documentation
---

# DLM documentation

DLM is a free, open source (Apache-2.0) download manager for macOS, Windows and Linux. It downloads web files
in several connections at once and resumes them when your connection drops. It also handles torrents and magnet
links, FTP, video streams (HLS and DASH) and video pages, and it can fetch a fresh link when one expires halfway
through.

It comes in four parts that work together:

| Part | What it is |
|---|---|
| [Desktop app](guides/app/index.md) | The window you use, on macOS, Windows, GNOME and KDE |
| [Web version](guides/web/index.md) | The same app in a browser, served by the daemon: reach a NAS or a server from another device |
| [Browser extension](guides/extension/index.md) | Sends your browser's downloads to DLM and lists the files of the page you are on |
| [Daemon and command line](guides/daemon/index.md) | `dlm`, one program: the background service that does the downloading, with a REST API, and a command-line client |

![The DLM app on macOS, showing a list of downloads with the details pane open](images/macos/downloads_light.png)

*Rendered by the project's automated tests with sample data, not a capture of a running computer.*

## Status

DLM is usable and released, and still young (app 0.6.1, daemon 0.9.x, extension 0.4.1). Before you rely on it:

- the app is **not signed** yet, so macOS and Windows warn on first start;
- the browser extension is **not in a browser store**: Chromium browsers load it by hand;
- the app is **English only**;
- the app for Windows and Linux is **x86-64 only**;
- screen readers and the four looks have **not been checked by people on each system** yet.

The full list is in [Roadmap and known limits](project/roadmap.md).

## Start here

| If you want to... | Go to |
|---|---|
| Install DLM on your computer | [Install](install.md) |
| Make your first download | [Your first download](getting-started.md) |
| Understand how the parts fit together | [How it fits together](concepts/how-it-works.md) |
| Not sure which part you need | [Choose what to install](guides/choosing.md) |
| Run DLM on a NAS or server and use it from other devices | [Install and run the daemon](guides/daemon/install-and-run.md), then [Remote access](guides/daemon/remote-access.md) and the [web version](guides/web/index.md) |
| Script DLM or build on its REST API | [Using the REST API](guides/api.md) and the [CLI guide](guides/command-line.md) |
| Let an AI assistant drive your downloads | [MCP and agents](guides/daemon/mcp-and-agents.md) |
| Fix something that does not work | [Troubleshooting](guides/troubleshooting/index.md) |
| Check what DLM stores and sends | [Privacy](concepts/privacy.md) |
| Contribute code | [Developers](project/development/index.md) |

## What DLM can do

- **Download almost anything.** Web files split into several connections, torrents and magnet links, FTP and FTPS,
  HLS and DASH streams, ed2k, and video or audio pages through yt-dlp when it is installed. Patterns such as
  `http://site/photo[001-100].jpg` expand to a hundred downloads.
- **Stay in control.** Several queues with their own schedules, speed limits, quotas and an action for when they finish.
  Settings inherit from global to queue to task, and DLM can tell you which layer a value came from.
- **Survive expiring links.** DLM remembers the page each link came from and gets a fresh one when it dies, even
  from pages that need a real browser, a login or cookies.
- **Tidy up afterwards.** Verify a checksum, sort the file into a category folder, extract an archive, run your own
  command or call a webhook.
- **Stay private.** Everything runs on your own machine. The documentation says exactly [what is stored and what
  leaves the computer](concepts/privacy.md).
- **Be automated.** Every action in the app is a REST API call and a CLI command. An MCP endpoint lets AI assistants
  use it, and JavaScript plugins teach it new sites.

## About this documentation

It describes app 0.6.1, daemon 0.9.1 (0.9.2 changes only the installer) and extension 0.4.1 (the pages were last checked against the code of extension 0.4.0; 0.4.1 changed only the setup check and the tests). The
[command](reference/cli.md), [API](reference/api.md), [configuration](reference/configuration.md) and
[limits](reference/limits.md) references are generated from the daemon release the app bundles, so they cannot
drift from it. The source is on [GitHub](https://github.com/sabadia/dlm-download-manager); see
[About](project/about.md) for the three repositories, credits and where to ask for help.
