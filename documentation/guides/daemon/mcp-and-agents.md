# MCP and AI agents

You can let an AI assistant manage downloads in two ways: through the daemon's built-in Model Context Protocol (MCP) server, or by teaching an agent to drive the `dlm` command line with the ready-made skills. This page covers both, and what an assistant is and is not allowed to do.

## The MCP endpoint

Every daemon serves [MCP](https://modelcontextprotocol.io) over streamable HTTP at `/mcp`, behind the same bearer token as the REST API. The tools call the same services as the REST API, so the two cannot drift apart.

### Connect a client

For Claude Code:

```sh
claude mcp add --transport http dlm http://127.0.0.1:17171/mcp \
  --header "Authorization: Bearer YOUR_TOKEN"
```

`dlm token show` prints where the token file is. Add `--reveal` to print the token itself; do not paste it anywhere public. For a remote daemon use its `https://` address ([Remote access](remote-access.md)). Any MCP client that supports streamable HTTP and custom headers works the same way.

Without a valid token the endpoint answers `401`. A token with the `read` scope cannot use MCP, and neither can the narrow token a paired browser extension gets.

### Tools

The tools of daemon v0.9.2, as returned by `tools/list`:

| Tool | Does |
|---|---|
| `add_download` | Add a download: `url`, optional `mirrors`, `name`, `queueId`, `paused`, `ytdlp`. Accepts http(s), ftp(s), magnet and ed2k links, or a video page with `ytdlp: true`. Duplicates are refused as in the API. |
| `list_downloads` | List, filtered by `status`, `queueId`, `search`; paged with `limit` (1 to 200, default 50) and `cursor`. |
| `get_download` | Show one download by `id`. |
| `wait_for_download` | Wait until a download completes, fails or is paused, or `timeoutSeconds` (1 to 3600, default 60) passes; reports progress notifications while waiting. |
| `pause_downloads`, `resume_downloads` | Act on a list of `ids`. |
| `restart_download` | Throw away what was downloaded and start over. |
| `delete_downloads` | Remove from the list; with `deleteFiles` also delete files from disk. |
| `get_stats` | Counts per status, bytes downloaded and recent completions. |
| `list_queues`, `create_queue`, `start_queue`, `stop_queue` | Manage queues. |
| `get_settings` | Global settings, or the effective settings of a queue or download with the level each value comes from. |
| `update_settings` | Change a few global settings (below). |

The tools are annotated as read-only, additive, idempotent or destructive so a client can ask you before running the destructive ones (`restart_download`, `delete_downloads`).

### What an assistant cannot do

An assistant may do less than the REST API allows:

- It **cannot choose a download directory**. `add_download` has no `dir`.
- `update_settings` only accepts these keys: `speedLimit`, `maxConnections`, `retry`, `fileExistsPolicy` and `autoCategorize`. Settings that run programs or redirect traffic (post actions, proxies, headers, directories) are read-only here. A real attempt:

```json
{"isError": true, "content": [{"type": "text",
  "text": "these settings cannot be changed through MCP: proxy (allowed: speedLimit, maxConnections, retry, fileExistsPolicy, autoCategorize)"}]}
```

- There are no tools for cookies, tokens, webhooks, plugins, categories or the headless browser.

!!! warning "A token is a token"
    These limits restrict the MCP tools, not the token. Anyone holding an admin token can call the REST API directly. Give an agent a dedicated named token (`dlm token add`) and revoke it when you are done; see [Hardening](../hardening.md).

## Driving the CLI with agent skills

The `dlm-server` repository ships four skills in the open [Agent Skills](https://agentskills.io) format, under [`skills/`](https://github.com/sabadia/dlm-server/tree/v0.9.2/skills). They teach an agent to operate dlm from the command line:

| Skill | Teaches |
|---|---|
| `dlm` | The daily loop: connect, add, follow, react. Includes helper scripts (below). |
| `dlm-organize` | Queues, schedules, limits, quotas, the settings layers, categories, post-processing, bulk changes, import/export, cleanup. |
| `dlm-sources` | Video pages, HLS/DASH, torrents, FTP, ed2k, logins, cookies, the headless browser, expired links. |
| `dlm-admin` | Installing, daemon lifecycle, boot config, tokens, remote use, webhooks, plugins. |

Copy the folders into your agent's skills directory (how depends on the agent; see its documentation). The `dlm` skill's scripts need only Python 3.9 or newer and the standard library:

| Script | Does |
|---|---|
| `dlm_connect.py` | Finds the running daemon and prints the command prefix that reaches it. Useful because the desktop app runs its own daemon in a custom `--home` on another port, so plain `dlm` can report "not running" while the app's downloads proceed. It never reads or prints the token. |
| `dlm_wait.py` | Waits until tasks settle and prints a JSON report with an outcome and next step per task. Exit status 0 means all completed (or seeding), 3 means some task needs attention, 4 timed out. |
| `dlm_doctor.py` | Read-only checks of the daemon, tools, disk space, queues, limits and unfinished tasks; prints each problem with the command that fixes it. |

The CLI has no blocking "wait" command, which is why `dlm_wait.py` exists: a task with a dead link sits in `awaiting_link` rather than ending in `error`.

### Tips for scripts and agents

- Always use `-o json` and keep the **full task ID**. The table shows only the last 8 characters, and no command accepts them.
- Quote URLs. `?`, `&` and `[ ]` mean things to the shell.
- Check the exit status and the task's `error.code`; the codes are listed in [Errors](../../reference/errors.md).
- Follow progress with `dlm watch` or the SSE stream rather than polling in a tight loop ([Events](../../reference/events.md)).

## Next steps

- [CLI guide](../command-line.md)
- [API guide](../api.md)
- [Hardening](../hardening.md): scoped tokens
