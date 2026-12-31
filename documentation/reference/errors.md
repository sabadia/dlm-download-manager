# Errors

The stable error codes of the REST API, the HTTP statuses behind them, the command-line exit codes, and what to do about each. For people who script the API or the CLI and for anyone reading a log.

## How errors are reported

The API answers every error with an RFC 9457 problem document (`application/problem+json`). Besides the standard `type`, `title`, `status` and `detail` it has a stable `code`, and sometimes `params` with the values for a message. See [Using the REST API](../guides/api.md#errors) for the full shape.

```json
{
  "type": "urn:dlm:problem:task.not_found",
  "title": "Not Found",
  "status": 404,
  "detail": "service: restart task: domain: task \"nope\" not found",
  "code": "task.not_found",
  "params": {"entity": "task", "id": "nope"}
}
```

Branch on `code`. Codes never change meaning; new ones can appear, so treat an unknown code like its HTTP status. `detail` is an English fallback and its wording can change.

Two other places carry a code. In a bulk result each failed item has an `error` that is a problem document with a code. And a failed task carries a `error.code` of its own, a different list: see [Task error codes](#task-error-codes).

!!! note "One answer is not a problem document"
    A path the API does not have, such as `/v1/nothing`, is answered by the Go HTTP server with a plain `404 page not found` and no JSON. Check the path.

## HTTP statuses

| Status | Meaning in this API | Generic `code` |
|---|---|---|
| `200`, `201`, `204` | Success. A bulk operation is `200` even when some items failed: check each item. | |
| `202` | Accepted: stop and restart of the daemon answer this before going down. | |
| `400` | The body is not valid JSON, or a parameter cannot be read. | `bad_request` |
| `401` | No valid token or session. Has `WWW-Authenticate: Bearer realm="dlm"`. | `unauthorized` |
| `403` | Authenticated but not allowed (read-only token, extension scope, cross-origin request, wrong place). | `forbidden` |
| `404` | Unknown ID or path. | `not_found` |
| `405` | The method is not allowed for this path. | `method_not_allowed` |
| `406` | The server cannot produce the type you accept. | `not_acceptable` |
| `409` | Conflict with the current state: duplicate, name taken, not allowed in this status. | `conflict` |
| `412` | An `If-Match` check failed: the settings changed since you read them. | `precondition_failed` |
| `413` | The request body is larger than the limit (1 MiB for most operations). | `payload_too_large` |
| `415` | Wrong `Content-Type`; send `application/json` (or `application/merge-patch+json` for settings). | `unsupported_media_type` |
| `422` | The input is well-formed but invalid. `errors[]` lists each field with a `location`. | `validation_failed` |
| `429` | Too many requests or failed sign-ins. Has `Retry-After` in seconds. | `too_many_requests` |
| `500` | A bug or an unexpected failure in the daemon. Details are in the log, not in the answer. | `internal` |
| `502` | A website or webhook endpoint answered badly (`origin.failed`, test webhook). | `bad_gateway` |
| `503` | The daemon is starting, a service is not available, or the request was cancelled. | `unavailable` |

When no more specific code applies, `code` is the generic code of the status.

## API error codes

### Not found (`404`)

`params` hold `entity` and `id`. What to do: the ID is wrong, or the thing was deleted; list the collection to
find the right ID. For `resolve_result.not_found`: results are kept for five minutes (browser results for 30), so
resolve again.

| Code | What was not found |
|---|---|
| `task.not_found`, `queue.not_found`, `category.not_found` | A task, queue or category |
| `webhook.not_found`, `credential.not_found`, `plugin.not_found`, `cookie.not_found` | A webhook, stored login, plugin or cookie |
| `token.not_found`, `session.not_found` | A named token, or a web session (the API never returns `session.not_found`: revoking a session that does not exist answers `auth.session_not_found`) |
| `browser_profile.not_found`, `browser_result.not_found`, `candidate.not_found` | A browser profile, a page result or one of its candidates |
| `resolve_result.not_found`, `refresh_attempt.not_found` | A probe result, or a task's refresh history |
| `engine.not_found`, `engine_state.not_found` | A protocol engine, or its saved state |
| `not_found` | Anything else |

Other `404` codes:

| Code | When | What to do |
|---|---|---|
| `fs.disabled` | Folder browsing is off. | Set `server.fs_roots` ([configuration](configuration.md#daemon-boot-configuration)) and restart. |
| `fs.path_not_found` | The folder does not exist on the daemon's machine. | Check the path on that machine. |
| `task.file_missing` | A completed task's file is gone from disk. | Restore the file, or restart the task. |
| `task.no_torrent` | The task is not a torrent. | Use this only on torrent tasks. |
| `pairing.not_found` | The pairing request expired or never existed. | Start pairing again from the extension. |

### Already exists and conflicts (`409`)

| Code | When | What to do |
|---|---|---|
| `task.duplicate` | Another task has the same link, expected checksum or file name and size. `params`: `taskId`, `name`, `status`. | Look at the existing task, or send `"allowDuplicate": true` (`--allow-duplicate`). |
| `queue.name_taken`, `category.name_taken` | The name is used. | Pick another name. |
| `queue.already_exists`, `category.already_exists`, `credential.already_exists`, `plugin.already_exists`, `task.already_exists`, `token.already_exists`, `webhook.already_exists`, `already_exists` | The ID or name is taken. | Use the existing one or choose another name. |
| `queue.not_empty` | The queue still has tasks. | Move or delete its tasks first. |
| `task.invalid_state` | The operation is not allowed in the task's status. `params`: `status`, `operation`. | Check the status; for example only completed or failed tasks can be restarted, and a link cannot be replaced while the task is running, refreshing, postprocessing or completed. |
| `task.invalid_transition` | A status change the state machine does not allow. | Pause, resume or restart through the proper operation. |
| `task.state_changed` | The task changed while the operation was running (for example it was restarted while being stopped). | Read the task again and retry. |
| `task.locked` | Another operation holds the task. | Wait a moment and retry. |
| `task.file_exists` | A restart would overwrite an existing file. | Delete or move that file, then restart. |
| `task.not_completed` | Only a completed task's files can be read or fetched. | Wait for completion. |
| `task.files_locked` | The file selection can no longer change in this status. | Change it before the download starts. |
| `task.not_seeding` | The task is not a seeding torrent. | Only seeding torrents can be told to stop seeding. |
| `refresh.capture_mismatch` | A captured link serves a different file than the task. | Capture the link of the right file; see [Expired links](../guides/daemon/link-refresh.md). |
| `pairing.not_pending` | The pairing was already answered. `params`: `status`. | Nothing; it is settled. |
| `pairing.too_many` | Too many pairing requests wait for an answer. | Answer or wait for the pending ones to expire. |
| `browser.running` | A browser profile cannot be removed while its browser runs. | Try again when the browser is idle. |
| `conflict` | Another conflict without a specific code (for example deleting the default queue). | Read `detail`. |

### Invalid input (`422`)

| Code | When | What to do |
|---|---|---|
| `validation_failed` | A required field is missing or a value has the wrong type or range; `errors[]` says which. | Fix the field named in `errors[].location`. |
| `settings.invalid` | A settings value is out of range or not allowed; one `errors[]` entry per field. | See the [settings table](configuration.md#settings-layers) for ranges. |
| `invalid_argument` | Another invalid value without a specific code. | Read `detail`. |
| `config.unknown_key`, `config.read_only`, `config.bad_value`, `config.invalid` | See [Configuration](#configuration). | |
| `token.bad_name` | A token name is empty, longer than 64 characters or has control characters. | Choose a shorter name. |
| `token.bad_scope` | The scope must be `admin` or `read`. | Extension tokens are made by pairing only. |
| `pairing.bad_field`, `pairing.bad_browser` | A pairing request field is too long, has control characters, or the browser is unknown. | Update the extension. |
| `auth.invalid_username`, `auth.weak_password` | The web sign-in user name or password is not acceptable. | Choose a longer password and a valid user name. |
| `task.unknown_file`, `task.file_required`, `task.no_files`, `task.no_file_selected` | A file index is out of range, a multi-file task needs `file`, or the selection is empty. | List the files with `dlm task files ID`. |
| `capture.bad_resolver`, `capture.body_too_large`, `capture.too_large` | A capture has an unknown `resolverKind`, a body above the cap, or more cookies, headers or candidates than an extension may send. | Send less; the caps are listed in [Rate limiting](../guides/api.md#rate-limiting). |
| `batch.too_large` | A batch makes more tasks than allowed after patterns expand (200 for an extension token, 10 000 otherwise). | Split it. |
| `torrent.not_a_torrent` | The uploaded body is not a `.torrent` file. | Check the file. |
| `limits.bad_limit`, `limits.bad_duration` | A negative speed, or an override outside 1 to 1440 minutes. | Use `0` for unlimited and 1 to 1440 minutes. |
| `stats.bad_bucket`, `stats.bad_range`, `stats.range_too_large` | Traffic history buckets are `hour` or `day`; the range must not be empty and has at most 1000 buckets. | Narrow the range. |
| `cleanup.bad_age` | `olderThanDays` must not be negative. | Use 0 or more. |
| `fs.outside_roots`, `fs.not_absolute`, `fs.not_directory`, `fs.unreadable` | The folder is outside `server.fs_roots`, is not an absolute path or a directory, or cannot be read. | Use an absolute folder below a configured root. |
| `browser.not_a_page` | The browser resolver was given something that is not a web page. | Give the page's address. |
| `browser.disabled` | A plugin needs the browser, but the download's settings have `browserUsage` set to `never`. | Allow the browser for this download or queue. |
| `browser.local_address` | A browser extension's token asked to open a page on the daemon's own machine. | Add the link from the app or the command line. |
| `browser.script_failed` | A plugin's function for a web page threw. `params`: `reason`. | Fix the function; the plugin's settings show a test box. |
| `browser.script_timeout` | A plugin's function for a web page did not finish in time. | Raise the rule's timeout, or wait for something the page really has. |
| `plugin.config_invalid` | A plugin's settings do not fit what the plugin declares. `params`: `path`, `reason`. | Correct the field named in `path`. |
| `plugin.resolve_failed` | A plugin took the link and reported why it could not resolve it. `params`: `plugin`, `reason`. | Read `reason`, and `dlm plugin logs NAME`. |
| `plugin.multiple_links` | A plugin found several files on the page, so no single task can be made. `params`: `plugin`, `count`. | Choose the files in the Add dialog, or run `dlm task add URL --pick all`. |

### Authentication and permission (`401`, `403`, `429`)

| Code | Status | When | What to do |
|---|---|---|---|
| `unauthorized` | 401 | No or wrong token. | Send `Authorization: Bearer TOKEN`; read it from the [token file](files.md). |
| `auth.invalid_credentials` | 401 | Wrong web username or password. | Retry. |
| `auth.read_only` | 403 | A read-only token tried to change something, or to read cookie exports, tokens, task content or MCP. | Use an admin token. |
| `auth.extension_scope` | 403 | An extension token tried an operation outside its list. | Use an admin token. |
| `auth.admin_required` | 403 | Token management needs an admin token. | Use the primary or an admin token. |
| `auth.token_required` | 403 | Rotating the token, creating or revoking tokens, or removing the web password needs a real token, not a browser session. | Use `dlm` or a token. |
| `auth.password_required` | 403 | A web sign-in from another machine before a password is set. | Run `dlm web password set` on the daemon's machine. |
| `auth.wrong_password` | 403 | The current web password you gave is wrong. | Retry. |
| `auth.session_not_found` | 404 | No such browser session. | List sessions. |
| `forbidden` | 403 | Also used for a refused cross-origin request or a preflight from an unlisted origin. | Add the origin to `server.allowed_origins`; see [CORS](../guides/api.md#cors-and-origin-rules). |
| `pairing.local_only` | 403 | Pairing works only from the machine the daemon runs on. | Pair on that machine. |
| `native_host.local_only` | 403 | Installing the browser native host works only from that machine. | Run it on the daemon's machine. |
| `native_host.nothing_to_install` | 422 | No extension ID was given. | Pass the extension ID. |
| `auth.too_many_attempts` | 429 | Too many wrong sign-ins from this address. | Wait for `Retry-After`. |
| `rate_limited` | 429 | An extension token is over its rate limit. | Wait for `Retry-After`. |

### Precondition (`412`)

| Code | When | What to do |
|---|---|---|
| `settings.changed` | `If-Match` no longer matches: someone changed the global settings. | `GET /v1/settings` again, merge, and retry. |

### The daemon cannot do it now (`502`, `503`)

| Code | Status | When | What to do |
|---|---|---|---|
| `origin.failed` | 502 | The website failed the probe. `params`: `kind` (`fatal`, `transient`, `link_expired`, `canceled`) and `code`. | Check the link, your network and any needed login or cookies. |
| `browser.unavailable` | 503 | The internal browser needed for this link is not installed and could not be fetched. | Install Chrome or Chromium, or set `browser.path`. |
| `service.unavailable` | 503 | The daemon is starting, or a part of it is not running. | Retry shortly; read the log if it persists. |
| `request.cancelled` | 503 | The request was cancelled before it finished. | Retry. |

### Configuration

Returned by `PATCH /v1/config` and `dlm config set` as `422`. `errors[].location` is `body.values.KEY` and `params.key` has the key.

| Code | When | What to do |
|---|---|---|
| `config.unknown_key` | The key does not exist. | Check the spelling against [the key list](configuration.md#daemon-boot-configuration). |
| `config.read_only` | `home`, `paths.config_dir` and the web sign-in keys cannot be set here. | For the sign-in use `dlm web password set`. |
| `config.bad_value` | The value has the wrong type (not a number, not `true` or `false`, not a duration). | Fix the value. |
| `config.invalid` | The result would not load: for example a bad address, TLS without both files, or a missing file. Nothing was written. | Read `detail` for the key and reason. |

## Task error codes

When a download fails, the task's `status` is `error` and its `error` object has a `code`, `message`, `retryable` and `at`. These codes describe the class of failure:

| `error.code` | Meaning | What to do |
|---|---|---|
| `network` | Connection reset, timeout or DNS failure. Transient: the daemon retries by itself. | Check your connection; wait for the automatic retries, or resume. |
| `http_status` | The server answered with an unexpected status. | Open the link in a browser to see why. |
| `link_expired` | The link no longer serves the file. A [link refresh](../guides/daemon/link-refresh.md) may fix it. | Let refresh run, or give a new link. |
| `browser` | The headless browser could not open a page. | See [Browser and cookies](../guides/daemon/browser-and-cookies.md). |
| `disk_full` | Not enough free space at the destination. | Free space or change `downloadDir`, then resume. |
| `checksum_mismatch` | The finished file does not match the expected checksum. | Download again (`dlm task restart`). |
| `file_exists` | The destination exists and the file-exists policy is `ask`. | Choose what to do, or change `fileExistsPolicy`. |
| `postprocess` | A step of the finishing pipeline itself broke, for example the file could not be read for the checksum; the downloaded file is in place. A failing post action (extraction, a command) does not fail the task: it is only noted on it. | Look at the message and the [post-processing](../guides/daemon/categories-and-post-processing.md) setup. |
| `infected` | The virus scan flagged the file. Not retryable. | Do not open the file. |
| `fatal` | Any other failure that retrying cannot fix. | Read `message`. |

`retryable` is true for `network` and expired-link failures. Automatic retries are governed by `retry.taskAttempts` and `retry.taskBackoff` in the [settings](configuration.md#settings-layers).

## Command-line exit codes

`dlm` exits with one of three codes:

| Exit code | Meaning |
|---|---|
| `0` | Success. |
| `1` | The command ran and failed: the daemon answered with an error, could not be reached, or some items of a bulk operation failed. |
| `2` | Usage error: an unknown command or flag, a missing argument, an invalid value, or an unknown configuration key. |

Errors go to standard error as `error: ...`, usage errors followed by a hint to run `--help`. For an API error the CLI prints the status title and the daemon's message, not the code; call the API directly (see [Using the REST API](../guides/api.md)) when you need the code. Examples from a real run:

```text
$ dlm task get nope
error: Not Found: service: get task: domain: task "nope" not found          (exit 1)
$ dlm --token bad task list
error: Unauthorized: missing or invalid bearer token or session               (exit 1)
$ dlm task add
error: give at least one URL or --file                                        (exit 2)
$ dlm --server http://127.0.0.1:29555 task list
error: dlm daemon is not running at http://127.0.0.1:29555 (start it with `dlm serve`): ...   (exit 1)
```

For a bulk command such as `dlm task pause A B`, the table lists each result and the exit code is `1` when any item failed (`error: 1 of 2 items failed`).

`dlm serve` exits `1` when it cannot start: an invalid configuration, an address already in use, or another daemon already running for the same config directory (`instance: another dlm daemon is already running for this configuration`).

## Native messaging errors

The browser extension talks to `dlm native-host` over a separate channel, not HTTP. Its replies on failure are `{"ok": false, "error": CODE, "message": "..."}` with `CODE` one of `invalid_request`, `unknown_type`, `origin_not_allowed` or `pairing_failed`. `origin_not_allowed` means the caller is not the published extension; add its origin to `server.allowed_origins`. See [Extension troubleshooting](../guides/troubleshooting/extension.md).

## See also

- [Using the REST API](../guides/api.md)
- [Troubleshooting the daemon](../guides/troubleshooting/daemon.md) and [Help: troubleshooting](../guides/troubleshooting/index.md)
- [API operations](api.md) lists which statuses each operation can return.
