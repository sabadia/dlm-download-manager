# CLI guide

This is a task-oriented tour of the `dlm` command line: connect to a daemon, add downloads, follow them, control them, and set up queues and limits. All the output below was captured from a real v0.9.2 daemon running in an isolated test folder, with a throwaway local web server as the source and paths shortened.

For every command and flag, see the generated [CLI reference](../reference/cli.md); `dlm COMMAND --help` prints the same text.

## How the CLI finds the daemon

Apart from `dlm serve` and a few commands that work on files (such as `dlm tls init`), the commands talk to a running daemon over HTTP.

- **Local daemon:** the CLI reads `runtime.json` in the configuration directory to learn the address, and the `token` file for the token. So `dlm task list` just works on the machine the daemon runs on. If the desktop app runs its own daemon in a custom folder, add `--home DIR` or use `--server`.
- **Any daemon:** `--server URL` (and `--token`, `--tls-fingerprint`). See [Remote access](daemon/remote-access.md).

```console
$ dlm health
STATUS  VERSION  API  AUTHENTICATED
ok      0.9.2    1    true
$ dlm version
COMPONENT  VERSION
client     0.9.2
server     0.9.2
$ dlm auth whoami
TOKEN    SCOPE  PRIMARY  LOCAL  TLS
primary  admin  true     true   false
```

If no daemon is running you get a clear message:

```text
error: dlm daemon is not running at http://127.0.0.1:38171 (start it with `dlm serve`): Get "http://127.0.0.1:38171/v1/health": dial tcp 127.0.0.1:38171: connect: connection refused
```

## Output formats

Every command accepts `-o table` (default), `-o json` or `-o yaml`. Use JSON in scripts, and `jq` to pick fields.

!!! warning "Task tables show short IDs"
    `dlm task list` prints only the **last 8 characters** of each ID. No command accepts those. Use the full ID from `-o json` or from the output of `task add`:

    ```sh
    ID=$(dlm -o json task list --status running | jq -r '.tasks[0].id')
    ```

## Add downloads

```console
$ dlm task add http://127.0.0.1:38081/hello.txt
ID                                    NAME                              STATUS  PROGRESS  SIZE  QUEUE
01a2656d-d400-7ea6-a3ca-aba1cc180df3  http://127.0.0.1:38081/hello.txt  queued  -         -     main
```

The name is the URL until the daemon has probed the file. A moment later:

```console
$ dlm task list
ID        NAME       STATUS     PROGRESS  SIZE  QUEUE
cc180df3  hello.txt  completed  100.0%    6 B   main
```

Common variations:

```sh
dlm task add URL --queue QUEUE_ID --paused           # into a queue, not started
dlm task add URL --name big1.bin --speed-limit 1MB   # name and a per-task limit
dlm task add -f urls.txt                             # one URL per line ('-' reads stdin)
dlm task add URL --mirror URL2 --mirror URL3         # same file, several servers
dlm task add URL --checksum sha256:HEX               # verify after download
dlm task add ./ubuntu.iso.torrent 'magnet:?xt=urn:btih:...'
dlm task add --ytdlp 'https://video.example/watch?v=abc' --format 'bv*[height<=720]+ba/b'
```

Quote URLs: `?`, `&` and `[ ]` mean things to the shell.

### Many files at once

`dlm task expand` shows what a numbered pattern stands for, without creating anything. `--expand` on `task add` creates the tasks:

```console
$ dlm task expand 'http://127.0.0.1:38081/img[1-3].jpg'
#  URL
1  http://127.0.0.1:38081/img1.jpg
2  http://127.0.0.1:38081/img2.jpg
3  http://127.0.0.1:38081/img3.jpg
$ dlm task add 'http://127.0.0.1:38081/img[1-3].jpg' --expand --paused
ID                                    RESULT  STATUS  ERROR
01a265f0-d57b-73d4-8120-14571a452f6f  ok      paused
01a265f0-d57d-7c4c-b52c-89ebf8ad5422  ok      paused
01a265f0-d57e-71e0-a4d1-170e79bb146d  ok      paused
```

Zero-padded ranges (`[001-100]`), letter ranges (`[a-e]`) and steps (`[1-10:2]`) work too. With several URLs, the command prints one result row per URL and keeps going when one fails.

### Duplicates

dlm refuses a second task for the same link, checksum, or file name and size. `dlm task import --dry-run` shows what would happen without creating anything:

```console
$ dlm task import urls.txt --dry-run
ID  RESULT  STATUS  ERROR
    failed          Conflict: domain: service: import: duplicate of task 01a2656d-d400-7ea6-a3ca-aba1cc180df3 ("hello.txt", completed)
    failed          Conflict: domain: service: import: duplicate of task 01a2656e-6015-729f-b47b-dbb4a12b1526 ("big1.bin", completed)
error: 2 of 2 items failed
```

Add `--allow-duplicate` to override. `import` reads dlm JSON, a URL list or an aria2 input file (the format follows the file extension).

### Look before you download

`dlm resolve URL` probes a link and shows what the daemon would do:

```console
$ dlm resolve http://127.0.0.1:38081/big.bin
RESOLVE ID                            NAME     SIZE     RANGES  ENGINE  EXPIRES   FORMATS
01a265eb-a35d-7ee4-a762-a8d19f986b07  big.bin  4.8 MiB  true    http    22:29:31
```

A dead link shows the error with its class:

```text
error: Bad Gateway: origin request failed [link_expired]: domain: service: resolve "http://127.0.0.1:38081/nope.bin": engine: link_expired (status 404): httpx: unexpected status "404 Not Found" from http://127.0.0.1:38081/nope.bin
```

## Follow downloads

```console
$ dlm task list --status running
ID        NAME      STATUS   PROGRESS  SIZE     QUEUE
a12b1526  big1.bin  running  24.9%     4.8 MiB  main
```

`task list` filters: `--status`, `--queue`, `--search`, `--category`, `--engine`, `--label`, `--min-size`, `--max-size`, dates, `--sort`, `--limit`, `--all`. `dlm task get ID` shows one task; `-o json` shows everything, including `source`, `resource`, `error` and timestamps.

`dlm task segments ID` shows the parts of an HTTP download and how far each one is, which is a good way to see multi-connection downloading at work:

```console
$ dlm task segments ID
#  START    END      DONE       %
0  0 B      1.8 MiB  1.4 MiB    78
1  2.7 MiB  3.9 MiB  768.0 KiB  65
2  1.8 MiB  2.7 MiB  448.0 KiB  48
3  3.9 MiB  4.8 MiB  448.0 KiB  48
```

`dlm watch` streams live events (task status changes, progress, queue events) until you stop it with `Ctrl+C`. Its columns are `TIME`, `TYPE`, `TASK`, `QUEUE` and `SUMMARY`. `dlm logs` shows the daemon log (`-n`, `--level`, `--since`, `-f`).

`dlm stats` summarises the history:

```console
$ dlm stats
WHAT              TASKS  BYTES
all tasks         10     9.5 MiB
status completed  5
status error      2
status paused     3
engine http       10     9.5 MiB
completed in 24h  5      9.5 MiB
completed in 7d   5      9.5 MiB
completed in 30d  5      9.5 MiB
```

## Control downloads

```console
$ dlm task pause ID
ID                                    RESULT  STATUS  ERROR
01a2656e-6015-729f-b47b-dbb4a12b1526  ok      paused
$ dlm task resume ID
ID                                    RESULT  STATUS  ERROR
01a2656e-6015-729f-b47b-dbb4a12b1526  ok      queued
```

`resume` queues the task; the scheduler starts it when a slot is free. A paused download keeps its parts and continues where it stopped. Other commands: `task restart` (from scratch), `task rm`, `task move`, `task reorder`, `task set` (name, directory, priority, labels, settings), and the bulk versions `update-tasks`, `restart-tasks`, `refresh-tasks` and `move-tasks`. See [Tasks and queues](daemon/tasks-and-queues.md).

## Queues and limits

```console
$ dlm queue add night --max-concurrent 2 --speed-limit 500KB
ID                                    NAME   STATE    POSITION  MAX CONCURRENT
01a2656e-928b-72fd-8ec0-285b8591cca8  night  running  1         2
$ dlm queue list
ID                                    NAME   STATE    POSITION  MAX CONCURRENT
main                                  Main   running  0         -
01a2656e-928b-72fd-8ec0-285b8591cca8  night  running  1         2
$ dlm limits
SCOPE        SPEED LIMIT  CONFIGURED   PROFILE  QUOTA
global       unlimited    unlimited
queue Main   unlimited    unlimited
queue night  488.3 KiB/s  488.3 KiB/s
```

Give a queue a schedule and an action for when it finishes with `--set` (values are parsed as JSON when valid):

```sh
dlm queue set QUEUE_ID \
  --set 'schedule={"timezone":"UTC","windows":[{"days":["mon","tue","wed","thu","fri"],"start":"01:00","end":"06:00"}]}' \
  --set 'onQueueComplete={"action":"stop"}'
dlm queue stop QUEUE_ID
dlm queue start QUEUE_ID
```

A temporary speed boost, without touching the configuration:

```console
$ dlm limits override 2MB -m 5
SCOPE        SPEED LIMIT  CONFIGURED   PROFILE         QUOTA
global       1.9 MiB/s    unlimited
queue Main   unlimited    unlimited
queue night  488.3 KiB/s  488.3 KiB/s
override     1.9 MiB/s                 until 20:12:58
$ dlm limits override --clear
```

## Settings and where values come from

```console
$ dlm settings set maxConnections=8 retry.maxAttempts=10
PATH            VALUE
maxConnections  8
retry           {"maxAttempts":10}
$ dlm queue settings QUEUE_ID | head -9
PATH                     VALUE                  SOURCE
autoCategorize           false                  default
browserUsage             auto                   default
downloadDir              /home/alex/Downloads   default
fileExistsPolicy         rename                 default
maxActiveDownloadsTotal  0                      default
maxConcurrentDownloads   2                      queue
maxConnections           8                      global
maxConnectionsPerHost    8                      default
```

The `SOURCE` column shows which layer each effective value comes from. `dlm task settings ID` does the same for a task, and `--speed-limit 1MB` on a task shows up as `speedLimit 1000000 task`. Everything about the layers is on [Settings and limits](daemon/settings-and-limits.md).

## Categories, webhooks, cookies

```console
$ dlm category add Archives --dir Archives --ext zip --ext tar.gz
$ dlm category match --name backup.tar.gz
ID                                    NAME      POSITION  DIR       EXTENSIONS  MIME TYPES
01a265ea-14bb-76ce-a009-703dc1f6a131  Archives  0         Archives  zip,tar.gz
$ dlm webhook add http://127.0.0.1:38082/hook --event task.status --secret YOUR_SECRET
$ dlm webhook test WEBHOOK_ID
delivered
$ dlm cookies import cookies.txt
imported 1, skipped 0 expired, rejected 0
```

More in [Categories and post-processing](daemon/categories-and-post-processing.md), [Webhooks](daemon/webhooks.md) and [Browser and cookies](daemon/browser-and-cookies.md).

## Administer the daemon

| Task | Command |
|---|---|
| Show versions, directories, engines and tools | `dlm system info` |
| Stop or restart gracefully | `dlm system stop`, `dlm system restart` |
| Boot configuration | `dlm config get`, `dlm config set KEY VALUE` (then restart) |
| Tokens | `dlm token show`, `token add NAME --scope read`, `token list`, `token rm`, `token rotate` |
| Web password and sessions | `dlm web password set`, `dlm web sessions list` |
| TLS certificate | `dlm tls init --host NAME --apply` |
| Login service | `dlm service install`, `status`, `uninstall` |
| Plugins | `dlm plugin install`, `list`, `logs` |
| Copy a finished file from a remote daemon | `dlm task fetch ID` |
| The API's OpenAPI document | `dlm openapi` |

## Scripting tips

- Prefer `-o json` and `jq`.
- Commands that act on tasks print one row per task; a non-zero exit status means at least one item failed (as in `error: 2 of 2 items failed` above).
- There is no blocking "wait" command. Poll `task get`, use `dlm watch`, or follow the event stream ([Events](../reference/events.md)). The agent skills include a helper: [MCP and agents](daemon/mcp-and-agents.md).
- Shell completion scripts for bash, zsh and fish are in the release archives and in the deb/rpm packages, and `dlm completion bash|zsh|fish` prints them.

## Next steps

- [CLI reference](../reference/cli.md): every command and flag
- [Tasks and queues](daemon/tasks-and-queues.md)
- [API guide](api.md): the REST API behind every command
