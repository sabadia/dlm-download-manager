# Plugins

A plugin is a small JavaScript program that runs inside the daemon and teaches it about a site the built-in engines cannot handle: turning a page link into the file's real URL, getting a fresh link when one expires, and reacting when a download starts, fails or finishes.

This page is for power users and self-hosters. A plugin decides which links your downloads use, so **install only plugins you trust**, even though they run in a sandbox.

## Install and manage

```console
$ dlm plugin install ./my-plugin
NAME         VERSION  ENABLED  HOOKS         NET  STATUS
local-watch  1.0.0    true     resolve,done       ok
```

| Command | Does |
|---|---|
| `dlm plugin install SOURCE` | Install from a directory, or from an `https://` git URL (the daemon needs `git` on its `PATH`; `--ref` picks a branch or tag). |
| `dlm plugin list` / `get NAME` | Show installed plugins and their status. |
| `dlm plugin enable NAME` / `disable NAME` | Switch a plugin on or off. `install --disabled` installs it off. |
| `dlm plugin config get NAME` / `set NAME --file values.json` | Read or replace the plugin's settings (admin token). `get --schema` also shows the fields. |
| `dlm plugin logs NAME` | Latest log records (500 are kept): what the script wrote with `dlm.log` and what the daemon said about it. Flags `-n`, `--level`, `--q`. |
| `dlm plugin rm NAME` | Uninstall it and delete its files and stored data. |
| `dlm plugin install SOURCE --replace` | Upgrade a plugin of the same name. Without `--replace`, installing an existing name fails with `plugin "NAME" already exists`. |

Install copies the directory (`.git` is not copied; a directory that contains a link or any other file that is not a regular file is refused; at most 200 files and 5 MiB in total), checks the manifest, **runs the script once**, and refuses a plugin that registers no handler. With `--replace`, a broken new version leaves the working one in place.

Git sources must be `https://`; a repository cannot redirect the clone to a local path or another protocol.

## The manifest

A plugin directory holds `manifest.json` and a script (default `index.js`):

```json
{
  "name": "local-watch",
  "version": "1.0.0",
  "title": "Local watch pages",
  "description": "Turns /watch/NAME links into /NAME.bin downloads",
  "main": "index.js",
  "hooks": {
    "resolve": { "match": ["http://127.0.0.1:38081/watch/*"] },
    "done": {}
  },
  "net": [],
  "timeout": "5s"
}
```

| Field | Rules |
|---|---|
| `name` | 1 to 64 lower-case letters, digits or dashes, starting with a letter or digit. |
| `version` | Required, any string up to 64 characters. |
| `title`, `description` | Optional; at most 200 and 1000 characters. |
| `main` | A relative `.js` file inside the plugin. Default `index.js`. |
| `hooks` | At least one of `resolve`, `refresh`, `start`, `error`, `done`. Each may have `match`: up to 32 patterns where `*` stands for any text. No `match` means every link. |
| `net` | Up to 32 hosts `dlm.http` may contact: `api.example.com` or `*.example.com`. Empty means no network at all. |
| `timeout` | Longest a single call may run, as a duration. Default `10s`, at most `60s`. |
| `config` | Settings you fill in; the script reads them as `dlm.config`. |
| `browser` | `true` lets the script open web pages in the headless browser. |

## The script

The script runs once when the plugin starts and registers handlers with `dlm.on`:

```js
dlm.on("resolve", function (ctx) {
  var name = ctx.url.split("/").pop();
  dlm.log.info("resolving", name);
  return { url: "http://127.0.0.1:38081/" + name + ".bin", name: name + ".bin", referrer: ctx.url };
});

dlm.on("done", function (ctx) {
  dlm.log.info("finished", ctx.task.name);
});
```

Adding a link that matches shows the plugin at work (real output from the plugin above):

```console
$ dlm task add http://127.0.0.1:38081/watch/clip
$ dlm plugin logs local-watch
22:26:09.801 INFO  resolving clip plugin=local-watch
22:26:09.802 INFO  plugin resolved a link plugin=local-watch url=http://127.0.0.1:38081/watch/clip
22:26:09.845 INFO  finished clip.bin plugin=local-watch
```

The resulting task kept the page link as its `originalUrl` and `pageUrl`, and downloaded `http://127.0.0.1:38081/clip.bin`. That is what makes later [link refresh](link-refresh.md) possible.

### Hooks

| Hook | When | Receives | Returns |
|---|---|---|---|
| `resolve` | A task is added (or looked up) with a plain link | `{url, originalUrl, pageUrl, referrer, headers}` | `null` (not mine) or `{url, name, referrer, userAgent, headers, mirrors, mediaHint}` |
| `refresh` | A task's link expired and the `plugin` strategy runs | The same, plus `task` | The same as `resolve` |
| `start`, `error`, `done` | A task begins running, fails, completes | `{event, task}` | Nothing (errors are only logged) |

`task` is `{id, name, url, originalUrl, pageUrl, queueId, dir, size, downloaded, status, error}`.

- Plugins are tried in name order; the first `resolve` that returns a link wins.
- A plugin that throws is logged and skipped, so a broken plugin never stops a download.
- To use the `refresh` hook, add `plugin` to the strategies, for example `dlm settings set 'refresh.strategies=["origin-redirect","plugin"]'`.

### The `dlm` object

| API | Does |
|---|---|
| `dlm.on(hook, fn)` | Register the handler of a hook declared in the manifest. |
| `dlm.log.debug/info/warn/error(...)` | Write to the plugin's log. |
| `dlm.http.get(url, {headers, timeout})` | Synchronous request. |
| `dlm.http.post(url, body, {headers, timeout})` | A string body is sent as is; an object is sent as JSON. |
| `dlm.storage.get/set/delete/keys` | A small key-value store that survives restarts. |
| `dlm.plugin` | `{name, version}`. |

`dlm.http` answers `{status, headers (lower-case names), body, json()}`.

## Settings, web pages and several files

- **Settings.** A plugin declares fields in `config`; you fill them in with the app's **Configure** button or `dlm plugin config set`. A hook may take its URL patterns from a setting (`"matchConfig"`).
- **Web pages.** With `"browser": true`, `dlm.browser.evaluate(url, fn)` runs a function on the page in the headless browser, with your stored cookies for that site.
- **Several files.** `resolve` may return `{title, links}`. Choose with the app's list or `dlm task add URL --pick 1,3-5` (or `all`). With `addAll: true` every file is added without asking.
- **Errors.** `resolve` may return `{error: "text"}`, which is shown to you and adds nothing.

The full reference is the daemon's [plugin guide](https://github.com/sabadia/dlm-server/blob/main/docs/PLUGINS.md).

## Sandbox limits

The script runs in an embedded JavaScript engine (goja), not in Node.js or a browser.

- **No file system, no processes, no `require`, no `fetch`, no timers.** The language is ES5.1 with most of ES6. A handler may be `async` as long as it has finished when it returns, since there is no event loop.
- **Network** only to hosts listed in `net`. A request to another host, a redirect to one, a response over 8 MiB, or exceeding the timeout throws. Plugin requests use their own HTTP client without the cookie jar and with no stored logins.
- **Time:** each call is interrupted when it runs longer than `timeout`. Calls into one plugin never overlap.
- **Memory-ish limits:** script at most 1 MiB; call stack depth 256; `dlm.storage` 256 KiB in total per plugin, keys up to 128 characters.

## Plugins and the API

Every `dlm plugin` command has a REST operation behind it; see the [API guide](../api.md).

## Next steps

- [Link refresh](link-refresh.md)
- [Webhooks](webhooks.md): a way to react to events without writing JavaScript
- [Extending the daemon](../../project/development/extending-the-daemon.md)
