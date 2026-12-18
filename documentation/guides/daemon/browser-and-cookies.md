# Browser and cookies

Some downloads only exist behind a web page: a link made by a script, a file behind a login, a video the page loads by itself. For these the daemon has an internal headless browser and an encrypted cookie store that every engine shares. This page explains both and how to manage them.

## The internal headless browser

The browser is a Chromium-family browser driven by the daemon through the Chrome DevTools Protocol. It starts on demand, so it costs nothing until a page is opened.

### Which browser is used

In order:

1. `browser.path` from the boot configuration, if set.
2. The first of Chrome, Chromium, Edge or Brave found on the machine.
3. A `chrome-headless-shell` downloaded from the Chrome for Testing endpoints into the cache directory, when `browser.auto_download` is true (the default).

```console
$ dlm browser status
BROWSER        PATH  RUNNING  MAX
(not started)                 2
```

When a browser has been started, the row shows its path and the number of running browser processes. `dlm system info` also prints the browser the daemon found.

### Profiles and limits

There is one browser process and one persistent **profile** per site group (the registrable domain of the page), so logins on `example.com` stay in the `example.com` profile and are not visible to other sites. Profiles live in the data directory (`browser-profiles`).

| Boot setting | Default | Meaning |
|---|---|---|
| `browser.path` | empty | Browser executable. |
| `browser.auto_download` | `true` | Download `chrome-headless-shell` if no browser is installed. |
| `browser.max_browsers` | `2` | Browser processes at once. |
| `browser.idle_timeout` | `2m` | How long a browser with no open pages stays alive. Idle browsers shut down gracefully so cookies reach the profile. |
| `browser.no_sandbox` | `false` | Start with `--no-sandbox`, for containers that run as root. |

These are boot settings: see [Configuration](../../reference/configuration.md).

```sh
dlm browser profiles list
dlm browser profiles rm GROUP     # deletes the profile's cookies and storage
```

### Finding the downloads behind a page

```sh
dlm browser resolve 'https://example.com/watch?v=1'
dlm browser download RESULT_ID 0 --queue main
```

`resolve` opens the page with the stored cookies of the site, records what it downloads for up to `--wait` seconds (default 20), and prints the **candidates**. The sniffer reports HLS and DASH manifests, progressive video and audio, file responses, and downloads the browser itself starts, including JavaScript-made `blob:` downloads, which exist only inside the browser and are saved to a staging directory. Stream segments, later range requests, images, scripts and API calls are not candidates.

`download` creates a task for one candidate by its index. Files the browser downloaded itself are imported; other candidates are downloaded from their URL, with `.m3u8` going to the HLS engine and `.mpd` to the DASH engine. The resolve result and its staged files are kept only for a while, so download soon after resolving.

### Where the browser is used automatically

The browser is used by the **page-reload** link refresh strategy: when a link expires, the page the link came from is reopened and the matching download on it becomes the new link ([Link refresh](link-refresh.md)). The same page logic backs the app and extension features for video pages.

The `browserUsage` setting has three accepted values, `never`, `auto` (default) and `always`. In this version only `never` changes behaviour: it makes `page-reload` skip the task. `auto` and `always` act the same.

## The cookie store

Cookies are kept in the daemon's database, encrypted with AES-256-GCM, and shared by every engine and by the browser: a cookie you import is sent by HTTP downloads, passed to yt-dlp, and pushed into the browser's profile before a page opens. Cookies the page sets come back into the store afterwards.

### The encryption key

The 32-byte key lives in the operating system keyring (Keychain, Secret Service, Credential Manager) under the service `dlm-server` and the user `cookie-encryption-key`. If the keyring is unavailable, the daemon logs a warning and keeps the key in a file named `cookies.key` in the configuration directory. In [portable mode](data-and-backup.md#portable-mode) (`--home`) the key is always in that file, so everything stays below one directory.

The same key also seals the passwords of stored site logins (`dlm credential`) and webhook secrets.

### Managing cookies

```sh
dlm cookies import cookies.txt            # JSON array or Netscape cookies.txt, detected
dlm cookies list --domain example.com
dlm cookies export --format netscape -f cookies.txt
dlm cookies rm COOKIE_ID
dlm cookies clear --domain example.com
```

A real import and listing:

```console
$ dlm cookies import ck.txt
imported 1, skipped 0 expired, rejected 0
$ dlm cookies list
ID                                    DOMAIN       PATH  NAME     SECURE  HTTPONLY  EXPIRES
01a265eb-d4ad-7d2b-b4c6-75ed7ecc70a9  example.com  /     session  false   false     2100-01-01 06:00:00
```

- `list` never shows values. `export` writes the unexpired cookies **with** their values, to stdout or to a file created with mode 0600. Treat the output as a secret. A read-only API token cannot export cookies.
- A cookie with the same domain, name, path and partition key is replaced on import. Rejected cookies are reported on stderr.
- `--domain` matches exactly; subdomains are separate domains.

### Per-download cookies

When the browser extension or `dlm capture` creates a task, the cookies of the request can be stored in the shared cookie store (default) or kept **for that download only** (`dlm capture --cookie-scope task`). Task-only cookies are removed some time after the task finishes, so restarting it still works for a while.

Cookies are matched to requests by domain, path, `Secure` (https only) and partition key, as a browser would.

## Next steps

- [Link refresh](link-refresh.md)
- [Protocols](protocols.md): how the engines use cookies
- [Data and backup](data-and-backup.md): what to back up, including the key
- [Hardening](../hardening.md)
