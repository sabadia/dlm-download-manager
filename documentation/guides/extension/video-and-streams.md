# Videos and streams

This page explains how the extension finds videos, audio and streaming playlists on a page, how you choose a quality, and what it does on YouTube. The actual downloading is done by DLM; see [Video and streams in the app](../app/video-and-streams.md) and the [browser and cookies guide](../daemon/browser-and-cookies.md) for what DLM does with them.

## What shows up in the Files panel

Open the [Files panel](using.md#the-files-panel) on a page. It lists:

- **Files** the page links to (by extension, the `download` attribute or download wording) and `<video>`, `<audio>` and `<source>` addresses, plus Open Graph video addresses.
- **Media the page loads**, seen in the network responses of the tab: video and audio files, and HLS (`.m3u8`) and DASH (`.mpd`) playlists. Responses of every request type on http and https pages are checked (the download hand-off itself watches only navigations and "other" requests). Segments of a stream (`.ts`, `.m4s` and similar) are not listed: you see the playlist that owns them.
- **Streams**, marked with the **Stream** badge, with the kind **HLS** or **DASH**. A stream has no size shown because it is made of parts.

Left out on purpose: files under 100,000 bytes that are not playlists, and requests to well-known ad and tracking hosts.

A stream with an address that does not end in `.m3u8` or `.mpd` is still handled as a stream when the server says so with its content type.

## Choose a quality

For an HLS master playlist or a DASH manifest, open the row's menu and choose **Choose quality…**. The extension fetches the playlist itself, with your browser's cookies for that site, and shows a chip per quality, such as `1080p` or `720p`, and `audio` for an audio-only variant, largest bandwidth first. Press a chip to send that quality. If no qualities can be read (for example a plain media playlist), the row says **This stream has one quality.**

The chip is sent to DLM as a hint with the playlist's own address; DLM reads the master playlist itself, picks the variant and adds separate audio. Pressing the row's **Download** button instead sends the stream without choosing, and DLM decides.

A stream is saved as a video file (`.mp4`).

## YouTube

A video site's player does not fetch one file: it fetches many short-lived, signed pieces, which expire if sent to DLM on their own. So for YouTube the extension:

- **Does not list those requests** (the `googlevideo.com` `/videoplayback` requests).
- **Lists the page** as one row with the **YouTube** badge, named after the video (the site name is removed from the title). A row is shown for `youtube.com/watch?v=`, `/shorts/`, `/live/`, `/embed/`, `m.youtube.com`, `music.youtube.com` and `youtu.be/` addresses. A playlist, channel or home page gets no row.
- **Follows the video** as YouTube moves between videos without loading a page.

Press **Download** on the row: the page address is sent to DLM, which downloads with **yt-dlp** and names the file after the video. The address sent is the video alone (`https://www.youtube.com/watch?v=ID`): a `list=`, a time or a tracking parameter is dropped, so a video is never downloaded as a whole playlist by accident. **Choose quality…** asks DLM which formats the video offers (one entry per height, and the best audio) and sends the one you press.

Needs: yt-dlp on the computer that runs DLM (see [Manage tools](../app/manage-tools.md)) and a current DLM. Without them the row is still listed and the download fails with DLM's reason. A video that needs you to be signed in (age, membership) works when you are signed in in that browser, because the site's cookies travel with the download, for that download only.

Only YouTube has this treatment. Other video pages work through the generic detection above, or through the page actions below.

## Page actions

In the panel's **More** menu, for any page:

| Entry | What it does |
|---|---|
| **Download this page with yt-dlp** | Sends the page address for DLM to try with yt-dlp |
| **Open this page in DLM's browser** | Asks DLM to open the page in its own headless browser and look for the media itself. For pages whose player the extension cannot see. Uses DLM's headless browser; see the browser and cookies guide |

A row's own menu also offers **Download with DLM's browser**.

## Protected video

A page that plays DRM-protected media shows the notice *This page plays protected (DRM) media. DLM cannot download it.* in the panel. That cannot be changed.

## Cookies and privacy

A download sent from the panel carries the cookies of the download's own site, for that task only: the daemon keeps them for that download and removes them when it completes or is deleted, or after 7 days. Private windows send none unless you turned on **Also take downloads from private windows**. **Send this site's cookies to DLM** is the only way cookies are kept in DLM's cookie store, and only on your confirmation. See [Privacy](privacy.md).

## Next steps

- [Expired links](expired-links.md)
- [Rules](rules.md)
