# Torrents

DLM downloads torrents from magnet links and `.torrent` files, lets you pick which files to fetch, and can keep seeding afterwards. This page covers how to add one, what the Torrent tab shows and how seeding is controlled.

## Add a torrent

Any of these work in the Add downloads dialog (see [Adding downloads](adding-downloads.md)):

- Paste a `magnet:` link.
- Paste an address that ends in `.torrent` (any other `http` address is downloaded as a plain file).
- Choose **Torrent file…** and pick a `.torrent` from disk (up to 16 MiB), or drop one on the window.

A magnet link has no file list at first, so DLM asks other peers for the torrent's metadata before anything downloads. This can take a moment; if no peer has it, the download fails after `torrent.metadata_timeout` (2 minutes by default) with a network error. Once the file list is known the dialog and the **Files** tab show a tree, and you can untick files you do not want.

A torrent uses the `bt` engine. You can see this in the engine chip on its card, and filter on it under **View > Engine**.

## Choose files

Open the download and its **Files** tab. While the download is not running (paused, queued or failed), **Choose files** lets you tick and untick files, then **Save selection**. Skipped files are marked "not downloaded". The tab says **Pause the download to change which files are downloaded.** when it is running. Files still in progress carry a `.part` suffix on disk until they finish.

## The Torrent tab

For a torrent, the **Torrent** tab replaces **Segments**.

| Row | Meaning |
|---|---|
| **State** | What the engine is doing now. |
| **Info hash** | The torrent's identifier. |
| **Private torrent** | Yes or no. DLM does not add its extra trackers to private torrents. |
| **Peers** | `N connected, M known, K seeders`. |
| **Shared** | `X uploaded, ratio R`. |
| **Seeding for** | How long it has been seeding. |
| **Trackers** | The announce addresses in use. |
| **Connected peers** | A list with the peer's address, client and the rate you receive from it. |

Before the torrent has started the tab says **There is no swarm to show yet: the torrent has not started.**

## Seeding

When a torrent finishes, DLM keeps uploading only if you asked it to. These settings are on the **Torrent** page of [Settings](settings.md) and can also be set for a single download in its **Settings** tab:

| Setting | Default | What it does |
|---|---|---|
| **Torrent: seed keep** (`torrent.seedKeep`) | off | Keep seeding with no end, until you stop it. |
| **Torrent: seed ratio** (`torrent.seedRatio`) | 1.0 | Stop when the bytes uploaded reach this multiple of the size of the chosen files. 0 means no ratio limit. |
| **Torrent: seed time** (`torrent.seedTime`) | 2h | Stop after this long. 0 means no time limit. |
| **Torrent: trackers** (`torrent.trackers`) | empty | Extra announce addresses (http, https, udp or wss) added to public torrents. |

Seeding ends at whichever limit is reached first. If seed keep is off and both limits are 0, the torrent is not seeded at all. While seeding, the card shows **Seeding**. To end it early, choose **Stop seeding and mark complete** in the toolbar or the right-click menu. Pausing a seeding torrent also stops it. Uploaded bytes and seeding time are remembered across restarts.

## Network notes

Peer traffic uses the torrent engine's own connections. The proxy setting in [Settings](settings.md) applies when DLM fetches a `.torrent` file from an address, not to peers. The upload rate limit of the torrent engine covers all torrents together. If you must not expose your address to peers, do not use torrents.

## Next steps

- [Managing downloads](managing-downloads.md)
- [Settings](settings.md)
- [Protocols](../daemon/protocols.md)
