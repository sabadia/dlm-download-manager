# Video and streams

DLM can download more than plain file links: video and audio pages, streaming playlists and pages that only reveal their files in a real browser. This page explains how each is handled, what helper programs they need and what the limits are.

## Which engine takes my link

The app shows the engine as a chip on each download card, and you can filter by it under **View > Engine**.

| Engine | Takes | Notes |
|---|---|---|
| `http` | Ordinary web links to files | Splits the file into parts over several connections. |
| `hls` | A playlist address ending in `.m3u8`, or a link the browser extension flagged as HLS | An HLS stream. |
| `dash` | A manifest address ending in `.mpd`, or a link the browser extension flagged as DASH | A DASH stream. |
| `ytdlp` | A video or audio page, when you ask for it | Runs the separate program yt-dlp. |
| `browser` | A file the daemon's headless browser saved itself | See below. |

Other engines are `bt` ([Torrents](torrents.md)), `ftp` and `ed2k`. Nothing in the daemon picks `ytdlp` for you: yt-dlp accepts nearly any page, so it would claim plain file links too. You have to choose it, as described next.

## Choose how to treat a link

In the Add downloads dialog open **More options** and find **Treat the link as** (see [Adding downloads](adding-downloads.md)):

| Choice | Use when |
|---|---|
| **Let the app decide** (default) | You pasted a file link or a stream playlist address. |
| **A file** | You want the link fetched exactly as it is, with no page analysis. |
| **A video or audio page (yt-dlp)** | The link is a page that plays a video, such as a watch page. yt-dlp finds the real media. |
| **A page that needs a browser** | The page only shows its download after scripts run. The daemon opens it in a headless browser and offers what it finds. |

The [browser extension](../extension/video-and-streams.md) can also hand over streams it sees while you browse.

## Helper programs

Two separate programs do the media work. DLM never builds them in.

- **ffmpeg** joins audio and video and writes the final file for HLS and DASH streams, and does the merging for yt-dlp.
- **yt-dlp** extracts the real media from video pages.

The daemon looks for each in this order: a path you configured, the program on your `PATH`, a copy it downloaded earlier, and, if it is allowed to, it downloads a pinned release (checking its SHA-256 before running it). The first-run setup (**File > Setup and health check…**) lists them as **ffmpeg**, **yt-dlp** and **Browser** with **Found · version**, **Not found**, or **Not found · installed automatically when needed**. Choose **Check again** after installing one.

The pinned yt-dlp that the daemon downloads when it finds none is not kept current, because sites change quickly. If a site stops working, install a newer yt-dlp yourself and point the daemon to it. See [Browser and cookies](../daemon/browser-and-cookies.md) and [Protocols](../daemon/protocols.md).

## HLS and DASH streams

For an HLS or DASH stream DLM reads the playlist, chooses one variant, downloads the pieces in parallel and then joins them with ffmpeg without re-encoding. The result is an `.mp4` unless you name another extension. An HLS stream that is a single MPEG-TS file saved as `.ts` is simply joined and needs no ffmpeg.

- The quality is **best** by default. Use the command line to ask for another: `dlm task add --format 720 URL` picks a 720p variant. See [dlm task add](../../reference/cli.md#dlm-task-add).
- Encrypted HLS (AES-128) is decrypted for you. Streams with DRM (such as SAMPLE-AES) are refused. DASH streams must be static; live DASH is refused.
- The size is an estimate while the download runs, so the card shows it with a `≈`. The final size appears when it finishes.
- A stream that is live (an HLS playlist with no end) is recorded until it ends or stops sending for a while. There is no way yet to end the recording of a stream that never stops: it ends when the stream stops sending. Pausing keeps what was recorded but does not finish the file.
- **Max connections per host** (**Settings > Speed**) limits how many requests go to one host across all stream downloads.
- Pausing keeps the finished pieces. If the link expires during the download, DLM reloads the playlist once and carries on with the new addresses.

## Video pages with yt-dlp

Pick **A video or audio page (yt-dlp)**, paste the page address and add it. The daemon asks yt-dlp what it would download and shows the title, container and size. Notes:

- Give the address of one video. Playlists are not supported.
- Stored cookies for the site are passed to yt-dlp (see **Manage > Cookies** in [Manage tools](manage-tools.md)), so a video you can watch while logged in can usually be downloaded.
- Only the download's own speed limit is passed to yt-dlp. A queue's limit and the global limit do not apply to it.
- Pausing stops the process. The partial files stay and the next run resumes from them.

From the command line: `dlm task add --ytdlp 'https://video.example/watch?v=abc' --format 'bv*[height<=720]+ba/b'`, where `--format` is a yt-dlp format selector.

## Pages that need a browser

Some sites build the download link with scripts, or save a file straight from the page. The daemon can open the page in a headless Chrome, Chromium, Edge or Brave, and list the files and streams the page led to.

- In the app, use **Tools > Browser tool**: paste the page address, then **Download** next to a result.
- In the Add dialog, choose **A page that needs a browser**.
- If no browser is installed, the app says: "No browser is available. Install Chrome, Chromium, Edge or Brave, or allow downloading one in the settings."
- Files the browser could only produce internally (for example a `blob:` download) are imported by the `browser` engine: the file is moved to its place and the download completes at once.

The **Browser usage** setting (`browserUsage`, **Settings > Browser**) accepts `never`, `auto` (default) and `always`. Only `never` has a known effect today: it stops the page-reload strategy from using the browser to renew links. See [Expired links](expired-links.md).

Browser profiles, which hold the cookies and storage for each group of sites, are listed and removed in the Browser tool.

## Next steps

- [Expired links](expired-links.md)
- [Settings](settings.md)
- [Video and streams in the browser extension](../extension/video-and-streams.md)
