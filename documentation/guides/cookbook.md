# Cookbook

Short recipes for the command line. Every command and its output below was run against **dlm 0.9.1** with a
local web server serving random test files (`http://127.0.0.1:18080/`); IDs and times will differ on your
machine. The recipes assume a daemon is running (`dlm serve`, or [as a service](daemon/install-and-run.md)).
All flags are in the [command reference](../reference/cli.md).

## Download a numbered series

A range in square brackets becomes one task per number. Quote the address so your shell leaves the brackets alone.

```console
$ dlm task add 'http://127.0.0.1:18080/photo[001-003].jpg' --expand
ID                                    RESULT  STATUS  ERROR
01a28947-1dad-71a9-8457-46dc9e995031  ok      queued
01a28947-1dad-7dee-85e6-0322bd1cfba5  ok      queued
01a28947-1dae-74a7-b4b7-143b69d7b189  ok      queued
```

`dlm task expand` lists the addresses a pattern stands for without adding them.

## Verify a file with a checksum

```sh
dlm task add https://example.com/big.iso --checksum sha256:<hex>
```

A file that does not match is downloaded again (`md5`, `sha1`, `sha256` and `blake3` are accepted). Adding a
link you already have is refused, so a second copy needs `--allow-duplicate`:

```console
$ dlm task add http://127.0.0.1:18080/sample.iso --checksum sha256:fa5d9906e9dcff16bf6422baf9419dd8c2bc68c70e95d4306f4ac620693c1444
error: Conflict: domain: service: create task: duplicate of task 01a28947-0708-7680-8c89-e19ba392357c ("sample.iso", completed); allow duplicates to add it anyway
```

## Download at night, at a limited speed

A queue can have a schedule (when it runs) and a speed limit. Create it stopped, then start it: from then on
its schedule decides when it downloads.

```console
$ dlm queue add Night --stopped --speed-limit 2MiB --set 'schedule={"timezone":"Europe/London","windows":[{"days":["mon","tue","wed","thu","fri"],"start":"23:00","end":"07:00"}]}'
ID                                    NAME   STATE    POSITION  MAX CONCURRENT
01a28947-49ea-70cf-b945-8ca0727bc3df  Night  stopped  1         -
$ dlm queue start 01a28947-49ea-70cf-b945-8ca0727bc3df
$ dlm limits
SCOPE        SPEED LIMIT  CONFIGURED  PROFILE  QUOTA
global       unlimited    unlimited
queue Main   unlimited    unlimited
queue Night  2.0 MiB/s    2.0 MiB/s
```

Add to it with `dlm task add --queue 01a28947-49ea-70cf-b945-8ca0727bc3df ...`. See
[Queues and schedules](daemon/tasks-and-queues.md).

## Sort finished files into folders

```console
$ dlm category add Archives --dir Archives --ext zip --ext 7z
ID                                    NAME      POSITION  DIR       EXTENSIONS  MIME TYPES
01a28947-4a40-7639-88d4-17003c550c78  Archives  0         Archives  zip,7z
$ dlm task add http://127.0.0.1:18080/notes.zip --set autoCategorize=true
```

`notes.zip` is saved as `Downloads/Archives/notes.zip`. To sort every download, set it globally:
`dlm settings set autoCategorize=true`.

## Pause and resume

```console
$ dlm task add http://127.0.0.1:18080/big.bin --speed-limit 4MiB
$ dlm task pause 01a28947-6b35-70d2-8042-7e2b95aa3498
ID                                    RESULT  STATUS  ERROR
01a28947-6b35-70d2-8042-7e2b95aa3498  ok      paused
$ dlm task resume 01a28947-6b35-70d2-8042-7e2b95aa3498
ID                                    RESULT  STATUS  ERROR
01a28947-6b35-70d2-8042-7e2b95aa3498  ok      queued
```

While a web download is unfinished its file is named `big.bin.part`. `dlm task segments ID` shows how far each
connection has got.

## Repair a link that stopped working

A link that answers "not found" puts the task in `awaiting_link` instead of failing it: DLM waits for a fresh
address ([Link refresh](daemon/link-refresh.md)). See what it tried:

```console
$ dlm task refresh-history 01a28947-a6d3-74e5-a2a5-7777f1da9a0a
TIME                 CAUSE    STRATEGY           OUTCOME  DETAIL
2026-12-18 19:11:44  expired  origin-redirect    failed   origin-redirect: engine: link_expired (status 404): httpx: unexpected status "404 Not Found" from http://127.0.0.1:18080/missing.bin
2026-12-18 19:11:44  expired  page-reload        skipped  refresh: strategy not applicable: the task has no page URL
2026-12-18 19:11:44  expired  extension-capture  waiting  waiting for a matching browser capture (until 2026-12-18 19:21:44)
```

Then give it the new address yourself:

```console
$ dlm task set-url 01a28947-a6d3-74e5-a2a5-7777f1da9a0a http://127.0.0.1:18080/photo001.jpg
```

The task is queued again. Because a file of that name already existed, this one was saved as
`photo001 (1).jpg` (the default [file-exists policy](../reference/configuration.md#download-settings) is `rename`).

## Back up the list of downloads

```console
$ dlm task export --format urls
http://127.0.0.1:18080/sample.iso
http://127.0.0.1:18080/photo001.jpg
http://127.0.0.1:18080/photo002.jpg
http://127.0.0.1:18080/photo003.jpg
http://127.0.0.1:18080/notes.zip
```

`-f backup.json` writes the DLM format to a file and `dlm task import` reads it back. Captured headers and
cookies are never exported. To back up the whole daemon, see [Data and backup](daemon/data-and-backup.md).

## Give a script read-only access

```sh
dlm token add ci --scope read      # prints the token once
```

```console
$ curl -s -H "Authorization: Bearer $TOKEN" 'http://127.0.0.1:17171/v1/tasks?limit=1&total=true'
{"$schema":"http://127.0.0.1:17171/schemas/TaskList.json","tasks":[{"id":"01a28947-0708-7680-8c89-e19ba392357c", ...}],"nextCursor":"eyJz...","total":5}
$ curl -s -X POST -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
    http://127.0.0.1:17171/v1/tasks -d '{"url":"http://127.0.0.1:18080/sample.iso"}'
{"type":"urn:dlm:problem:auth.read_only","title":"Forbidden","status":403,"detail":"this token is read-only","code":"auth.read_only"}
```

See [Access and scopes](../reference/roles.md). `GET /v1/health` needs no token:

```console
$ curl -s http://127.0.0.1:17171/v1/health
{"$schema":"http://127.0.0.1:17171/schemas/HealthOutputBody.json","status":"ok","version":"0.9.1","apiVersion":1,"minClientApi":1,"authenticated":false}
```

## Follow what happens

`dlm watch` prints events as they happen. Over HTTP the same stream is Server-Sent Events:

```console
$ curl -sN -H "Authorization: Bearer $TOKEN" 'http://127.0.0.1:17171/v1/events?types=task.status,task.created'
id: 8fbda204df8c-32
event: task.status
data: {"id":32,"type":"task.status","time":"2026-12-18T13:11:28.823107Z","taskId":"01a28947-6b35-70d2-8042-7e2b95aa3498","queueId":"main","data":{"from":"queued","to":"running"}}
```

See [Events](../reference/events.md).

## Turbo for a while

```sh
dlm limits override            # lift the global speed limit for an hour
dlm limits override 1MB -m 30  # or cap it at 1 MB/s for half an hour
dlm limits override --clear
```

## Not run for this page

`dlm task add https://example.com/big.iso --checksum ...` uses a placeholder address, and the `dlm limits
override` lines were not run (their flags come from `dlm limits override --help`).
