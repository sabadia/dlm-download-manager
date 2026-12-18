# Categories and post-processing

This page covers what the daemon does around the file itself: sorting downloads into folders by type (categories), and the steps that run after a download finishes (checksum check, archive extraction, your own commands, a virus scan).

## Categories

A category is a sorting rule: files whose name or content type match go to a directory. Categories are tried in order and the **first match wins**.

### Create and test categories

```console
$ dlm category add Archives --dir Archives --ext zip --ext tar.gz
$ dlm category add Videos --dir Videos --ext mp4 --mime 'video/*'
$ dlm category list
ID                                    NAME      POSITION  DIR       EXTENSIONS  MIME TYPES
01a265ea-14bb-76ce-a009-703dc1f6a131  Archives  0         Archives  zip,tar.gz
01a265ea-14d1-7ad5-a128-cf9d9346d708  Videos    1         Videos    mp4         video/*
$ dlm category match --name backup.tar.gz
ID                                    NAME      POSITION  DIR       EXTENSIONS  MIME TYPES
01a265ea-14bb-76ce-a009-703dc1f6a131  Archives  0         Archives  zip,tar.gz
$ dlm category match --name x.txt
no category matches
```

Rules:

- A category needs a name, a directory, and at least one extension or MIME type.
- Extensions are lower case, without the dot (`mp4`, not `.MP4`; the daemon tidies a leading dot and case for you). Multi-part extensions such as `tar.gz` work. They match the end of the file name, case-insensitively.
- MIME types are `type/subtype` or `type/*`. Parameters such as `; charset=utf-8` are ignored.
- The directory is either absolute or relative to the task's download directory. A relative one may not contain `..`.
- Names are unique, ignoring case.
- `dlm category set ID --position N` sets the category's position; lower numbers are tried first and nothing else is shifted, so give every category its own number (a tie goes to the older category). `--ext` and `--mime` on `set` replace the whole list.
- Deleting a category does not move files that were already sorted.

### When sorting happens

Sorting is **off by default**. Turn it on with the `autoCategorize` setting, globally, per queue or per task:

```sh
dlm settings set autoCategorize=true
```

The directory is chosen **when the task starts**, once the daemon knows the file name and content type, and only for a task that has no directory of its own (no `--dir`). The file is then downloaded straight into the category folder; it is not moved afterwards. If no category matches, the file goes to `downloadDir`. A category whose directory is relative is placed below the task's effective `downloadDir`.

!!! note "Existing files are not re-sorted"
    Changing a category or turning on `autoCategorize` affects tasks that start afterwards. Finished files stay where they are.

## What happens after a download

When the last byte is written, the task enters `postprocessing` and runs these steps in order:

1. **Checksum verification**, if the task has a `checksum`.
2. **Post actions**, in the order of the `postActions` list.
3. The task becomes `completed`.

### Checksum

Set an expected hash when adding the task:

```sh
dlm task add https://example.com/big.iso --checksum sha256:9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08
```

Algorithms: `md5`, `sha1`, `sha256`, `blake3` (hex, 32, 40, 64 and 64 characters). Only a single regular file can be verified; a multi-file torrent cannot.

**On a mismatch the daemon deletes the file and downloads it again from scratch**, up to `retry.maxAttempts` times in a row (the count is kept per daemon run). Then the task fails with `checksum_mismatch`, which is marked retryable. A real run with a deliberately wrong checksum and `retry.maxAttempts` set to 10:

```json
{
  "status": "error",
  "error": {
    "code": "checksum_mismatch",
    "message": "postproc: sha256 checksum of \"/home/alex/Downloads/wrong.txt\" is 5891b5b5...6be03, expected aaaa...aaaa (downloaded 11 times)",
    "retryable": true
  }
}
```

### Post actions

`postActions` is a list of `{"kind": ..., "params": {...}}` objects, set on the global layer, a queue or a task:

```sh
dlm settings set 'postActions=[{"kind":"extract","params":{"delete":"true"}}]'
dlm task add https://example.com/data.zip --set 'postActions=[{"kind":"extract"}]'
```

Unknown kinds and unknown parameters are rejected when you save the setting. Actions run in order. **An action that fails does not fail the task and does not stop the next action**: the failure is recorded as a note. The one exception is a virus scan that flags the file.

What the actions did, or why one could not, is kept on the completed task in the `postprocess` label (at most 1000 characters). From a real run:

```json
{ "status": "completed", "labels": { "postprocess": "extract: 1 files unpacked to /home/alex/Downloads/Archives/docs" } }
```

#### `extract`

Unpacks an archive: zip, rar (including multi-volume sets), 7z, tar and the compressed tar forms.

| Parameter | Meaning |
|---|---|
| `dir` | Where to unpack. Default: a folder named after the archive next to it. `.` unpacks into the archive's own folder. A relative path is relative to the archive's folder. |
| `delete` | `"true"` removes the archive (all volumes of a set) after unpacking. |
| `password` | Password for encrypted archives. |

Safety limits: an archive may unpack to at most 64 GiB and 1,000,000 entries. Entries that would land outside the destination, links, special files and files that already exist are skipped (the note counts them). A file that is not an archive is left alone. For a multi-volume rar set, the volume that completes the set unpacks all of them; earlier volumes only note that they are waiting.

#### `add-torrent`

Turns a downloaded `.torrent` file into a torrent task in the same queue. Other files are ignored.

| Parameter | Meaning |
|---|---|
| `dir` | Download directory of the new torrent. Default: the folder of the `.torrent` file. |
| `delete` | `"true"` removes the `.torrent` file afterwards. |

The file may be at most 16 MiB. A torrent that is already known is not an error.

#### `command`

Runs a program on the finished file.

| Parameter | Meaning |
|---|---|
| `cmd` | **Absolute** path of the program (required). It is started directly, never through a shell. |
| `args` | A JSON array of strings, as a string. `{path}`, `{dir}`, `{name}`, `{taskId}`, `{url}` and `{size}` are replaced. Default: `["{path}"]`. |
| `timeout` | Go duration; default `5m`. |

The program runs with the task's directory as its working directory. A non-zero exit becomes a note, with the end of its output.

```sh
dlm task add https://example.com/photo.jpg --set \
  'postActions=[{"kind":"command","params":{"cmd":"/usr/local/bin/publish","args":"[\"--file\",\"{path}\"]","timeout":"1m"}}]'
```

!!! warning "A command action runs programs on the daemon's machine"
    Anyone with an admin token can configure one. MCP clients cannot change settings that run programs; see [MCP and agents](mcp-and-agents.md).

#### `av-scan`

Runs a virus scanner you provide, for example ClamAV's `clamscan`.

| Parameter | Meaning |
|---|---|
| `cmd`, `args`, `timeout` | As for `command`. |
| `infectedExit` | The exit status that means "infected", 1 to 255. Default `1` (ClamAV's). |
| `onInfected` | `"delete"` (default) removes the file, `"keep"` leaves it. |

Exit 0 is clean. Exit `infectedExit` fails the task with error code `infected` (not retryable by itself) after handling the file as configured. Any other non-zero exit means the scan itself failed, which is only a note.

### Other post-processing errors

If a step itself breaks (not a post action), the task fails with `postprocess` and is retryable: the downloaded file is in place, and retrying runs the steps again. A task interrupted while post-processing by a shutdown or pause becomes a retryable `fatal` error with the message "interrupted during post-processing; retry to run it again".

## Webhooks and plugins

Completed tasks also trigger [webhooks](webhooks.md) and plugin `done` hooks ([Plugins](plugins.md)).

## Next steps

- [Settings and limits](settings-and-limits.md)
- [Protocols](protocols.md)
- [App categories](../app/categories.md): the same feature in the desktop app
