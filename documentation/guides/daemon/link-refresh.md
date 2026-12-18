# Link refresh

Many download links stop working after a while: they are signed, single-use or tied to a login. When that happens in the middle of a download, dlm does not throw the partial file away. It looks for a fresh link to the same file and continues from where it stopped. This page explains how.

## What counts as an expired link

The HTTP engine classifies a failure as `link_expired` (the task error code) when:

- the server answers `401`, `403`, `404` or `410`;
- it answers an HTML page although the file's content type is known to be something else;
- it serves different content from what was fingerprinted: another size, or a changed strong ETag so that `If-Range` fails (what happens then depends on `refresh.onMismatch`).

A task remembers more than its link so that it can get a new one later: the original URL, the page the link came from, the referrer, headers, cookie domains, and a fingerprint of the file (size, strong ETag, file name, content type). The browser extension and `dlm capture` fill these in; a plain `dlm task add` only knows the URL you gave.

## The strategy chain

When a running task fails with an expired link and `refresh.auto` is true (the default), the task moves to `refreshing` and the strategies in `refresh.strategies` run **in the listed order**. The default order is:

1. `origin-redirect`
2. `page-reload`
3. `extension-capture`

| Strategy | What it does | Skipped when |
|---|---|---|
| `origin-redirect` | Requests the task's **original URL** again. If it redirects, the redirect target is the fresh link. | The task has no original URL. |
| `page-reload` | Reopens the **page** the link came from in the [internal headless browser](browser-and-cookies.md) with the stored cookies, and picks the download on the page that matches the task. | The task has no page URL, or `browserUsage` is `never`. |
| `plugin` | Asks the installed [plugins](plugins.md) (`refresh` hook) for a link. Not in the default list. | No plugin handles the link. |
| `extension-capture` | Parks the task in `awaiting_link` for up to `refresh.awaitTimeout` (default 10 minutes) until the browser extension captures a download that matches. | The task cannot wait (for example it is already in a state that cannot be parked). |
| `manual` | Parks the task in `awaiting_link` **with no timeout** until someone sets a link (`dlm task set-url`). Not in the default list. | |

The two waiting strategies end the chain: nothing after them runs. Put `manual` last if you want it as a fallback.

How `page-reload` chooses among the downloads on the page: each candidate is scored (media hint matches 4, same size 3, same file name 3, same URL path 2, compatible kind 1) and needs at least 3 points. A candidate whose size contradicts the fingerprint is rejected, and browser `blob:` URLs are never chosen.

### Validating the new link

A candidate is never trusted blindly. It is probed and compared with what was downloaded so far (size, strong ETag, announced file name). If it matches, the download resumes from its saved segments. If it does not, `refresh.onMismatch` decides:

| Value | Effect |
|---|---|
| `fail` (default) | Reject the link and try the next strategy. |
| `restart` | Throw away the partial data and download the new file from the start. |
| `ask` | In the automatic chain the task waits in `awaiting_link` for a decision. Through `dlm task set-url` and for browser captures it is treated as `fail`, so data is never discarded unasked. |

`refresh.maxAttempts` (default 3) bounds the attempts made **without download progress**. Strategies that are skipped do not count.

When the chain is exhausted, the task fails with its original `link_expired` error, annotated with what was tried.

## Settings

| Setting | Default | Meaning |
|---|---|---|
| `refresh.auto` | `true` | Refresh by itself when a link expires. When false the task simply fails with `link_expired`. |
| `refresh.strategies` | `["origin-redirect","page-reload","extension-capture"]` | Order of strategies. Known names only, no duplicates. |
| `refresh.maxAttempts` | `3` | Attempts without progress (0 to 20). |
| `refresh.awaitTimeout` | `10m` | How long `extension-capture` waits. |
| `refresh.onMismatch` | `fail` | `restart`, `fail` or `ask`. |

They can be set at every level; see [Settings and limits](settings-and-limits.md). For example, to add the plugin strategy and a manual fallback:

```sh
dlm settings set 'refresh.strategies=["origin-redirect","page-reload","plugin","extension-capture","manual"]'
```

!!! note "dlm does not refresh a link before it fails"
    The code can read the expiry out of signed URLs (AWS, Google, Azure and generic `exp`/`expires` parameters), but nothing uses it yet. Refresh starts after a download fails, not ahead of time.

## Doing it by hand

### See what happened

```console
$ dlm task refresh-history TASK_ID
TIME                 CAUSE    STRATEGY           OUTCOME  DETAIL
2026-12-11 20:09:00  expired  origin-redirect    failed   origin-redirect: engine: link_expired (status 404): httpx: unexpected status "404 Not Found" from http://127.0.0.1:38081/gone.bin
2026-12-11 20:09:00  expired  page-reload        skipped  refresh: strategy not applicable: the task has no page URL
2026-12-11 20:09:00  expired  extension-capture  waiting  waiting for a matching browser capture (until 2026-12-11 20:19:00)
```

That is a real run: a plain task whose file returned 404. The chain tried each strategy in order and ended waiting for the extension; the task's status was `awaiting_link`. Outcomes are `success`, `failed`, `mismatch`, `restarted`, `waiting`, `timeout` and `skipped`.

### Run the chain now

```sh
dlm task refresh TASK_ID
```

The task must not be running, refreshing, postprocessing or completed (pause a running one first). A refreshed task is queued again and resumes. If only waiting strategies remain it goes to `awaiting_link`. If no strategy finds a usable link the command reports a `link_expired` error with the reasons.

### Give it a link yourself

```sh
dlm task set-url TASK_ID 'https://cdn.example.com/f.zip?token=fresh' --referrer https://example.com/
```

The link is probed and checked against the partial download. Use `--on-mismatch restart` to accept a different file, `--page-url`, `--header` and `--user-agent` to change the request context. The task must not be running, refreshing, postprocessing or completed (pause a running one first).

### Wait for the browser extension

```sh
dlm task await-link TASK_ID
```

Puts a failed or `awaiting_link` task into `awaiting_link`. The next download the [extension](../extension/expired-links.md) captures that matches the task's size or file name becomes its new link. The wait ends after `refresh.awaitTimeout`.

Over the API these are `POST /v1/tasks/{id}/refresh`, `.../refresh/await` and the task's URL update; see the [API guide](../api.md).

## Next steps

- [Browser and cookies](browser-and-cookies.md): what `page-reload` runs on
- [Plugins](plugins.md): write a `refresh` hook for a site
- [Expired links in the app](../app/expired-links.md) and [in the extension](../extension/expired-links.md)
