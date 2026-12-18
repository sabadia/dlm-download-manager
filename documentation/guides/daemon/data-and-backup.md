# Data and backup

This page says what the daemon stores and where, what to back up, how to move a daemon to another machine, and what happens to your data when you upgrade or downgrade. It is for self-hosters and anyone who wants to keep their queue and settings safe.

For the full list of files and environment variables see [Files and paths](../../reference/files.md). To find where your daemon keeps things, run `dlm system info`: it prints the config, data, cache and log directories and the database path.

## What lives where

Every daemon has four directories: **config**, **data**, **cache** and **logs** (the log directory is `logs` inside data by default). On macOS the config and data directories are the same folder; see [Install and run](install-and-run.md#where-files-live) for the per-system locations.

| Item | Where | What it is | Back it up? |
|---|---|---|---|
| `dlm.db` (plus `dlm.db-wal`, `dlm.db-shm`) | data | The SQLite database: tasks, queues, segments and engine resume state, global settings, categories, cookies, refresh history, webhooks, stored logins, plugins, named API tokens (hashed), web sessions, transfer statistics | **Yes** |
| `config.yaml` | config | Boot configuration written by `dlm config set`, `dlm tls init --apply` and `dlm web password set` (the web password hash lives here) | **Yes** |
| `token` | config | The primary API token (mode 0600) | Yes, if clients use it |
| `cookies.key` | config | Encryption key for cookies, stored logins and webhook secrets. Only exists when the OS keyring is not used (see below) | **Yes**, if it exists |
| `cert.pem`, `key.pem` | config | From `dlm tls init` | Yes, if you use remote mode |
| `plugins/` | data | Installed plugins and their stored data | Yes |
| `browser-profiles/` | data | One browser profile per site (logins) | Optional |
| `logs/dlm.log` | data/logs | Rotated daemon log | No |
| `runtime.json`, `dlm.lock` | config | Written while the daemon runs; say where it listens | No |
| Browser staging, downloaded ffmpeg, yt-dlp, headless browser | cache | Re-creatable | No |
| `name.part`, `name.hls` | next to the download | Partial downloads; the matching resume state is in the database | With the database |

Your downloaded files are where `downloadDir` and categories put them. They are not in any of the above and dlm never deletes them when you remove a task (only `--files` on `task cleanup` or `task rm`, or `files` in the API, does, when you ask).

### Secrets

Cookie values, stored site logins (`dlm credential`) and webhook secrets are encrypted at rest with AES-256-GCM. The 32-byte key is kept in the operating system keyring (Keychain, Secret Service, Credential Manager; service `dlm-server`, user `cookie-encryption-key`). If no keyring is available, or in portable mode, it is kept in `cookies.key` in the config directory. API tokens in the database are stored only as SHA-256 hashes; the secret is shown once when created.

!!! warning "A database copy without the key is missing your secrets"
    If your daemon uses the OS keyring, copying `dlm.db` to another machine does **not** bring the key. The new daemon creates a new key and cannot read the old cookies, stored logins or webhook secrets. Either use portable mode (the key is a file in the folder), or re-enter those secrets after moving. The tasks, queues and settings are not encrypted and move fine.

## Back up

The database runs in WAL mode, so its files change while the daemon runs. The safe way is to stop the daemon first:

```sh
dlm system stop
# copy the config and data directories (the paths are in `dlm system info`)
cp -a "CONFIG_DIR" "DATA_DIR" /backup/dlm-2026-12-11/
dlm serve        # or restart the service
```

Copy `dlm.db`, `dlm.db-wal` and `dlm.db-shm` together (copying the folder does this). A running daemon holds the lock file `dlm.lock`; take a copy only after it has stopped.

A lighter option: you can export the task list without stopping anything:

```sh
dlm task export -f tasks.json     # filters: --queue, --status, --search
dlm settings get -o json > settings.json
```

An export keeps only the link, mirrors, file name, directory, referrer and user agent. Captured headers, cookies, partial-download progress, settings and secrets are not exported. `dlm task import FILE` reads JSON, a URL list or an aria2 input file (at most 10000 entries and 8 MiB).

## Move a daemon to another machine

1. Stop the daemon on the old machine (`dlm system stop`).
2. Copy the config and data directories. For the least trouble use **portable mode** from the start: `dlm serve --home /path/to/dlm`, and copy that one folder.
3. Start the daemon on the new machine pointing at the copy (`dlm serve --home /new/path`, or set the directories with `--config-dir` and `--data-dir`).
4. Fix what is machine-specific: `downloadDir` and category directories must exist there; the TLS certificate must name the new host (`dlm tls init --host NEW_NAME --force --apply`); recreate the OS-keyring secrets if you did not use portable mode (above); re-point the app and extension to the new address.
5. Partial downloads continue only if their `.part` files were copied too, next to the same paths. Otherwise restart those tasks.

Tasks store absolute directories. If the folder layout differs on the new machine, change them with `dlm task set ID --dir /new/path` or re-add the tasks.

## Portable mode

`--home DIR` (or `DLM_HOME`) places everything under `DIR/config`, `DIR/data` and `DIR/cache`. It is the simplest thing to back up or move, the cookie key is a file inside it, and `dlm service install` run with `--home` makes the login item portable too. The desktop app uses a portable folder for its bundled daemon.

## Upgrades and downgrades

The database schema is managed by [goose](https://github.com/pressly/goose) migrations that are embedded in the binary. When the daemon starts it applies every migration it has not applied yet and logs each one:

```text
level=INFO msg="storage: migration applied" version=1 duration=601.334µs
...
level=INFO msg="storage: migration applied" version=12 duration=225.959µs
```

Version 0.9.2 has 12 migrations. A new daemon in an empty folder applies all of them.

- **Upgrade** is automatic and in place: install the new binary and start it. There is no separate upgrade command. The installer or your package manager replaces the binary; restart the daemon (the installer script restarts a login service it installed).
- **Take a backup before you upgrade.** Migrations only go forward.
- **Downgrade is not supported.** The daemon only runs migrations upwards. If you start an **older** binary against a database that a newer one has already migrated, it does **not** refuse: in a test, with a newer migration marked as applied in a copy of the database, version 0.9.2 started normally. It will then run against a schema it does not know, which may fail in strange ways. To go back to an older version, restore the backup you took before upgrading.
- A restart is always safe for downloads: running tasks are returned to `queued` and resume from their saved segments. Tasks that were post-processing become retryable errors.

Stop the daemon before replacing its binary on Windows, where a running executable cannot be overwritten.

## Reset

To start fresh, stop the daemon and delete its config and data directories (for the app's bundled daemon, its portable folder). This deletes all tasks, settings and secrets and **creates a new API token**, so every client has to be given it again. Downloaded files are not touched. The installer's `uninstall --purge` does the same for the folders it knows about; see [Install](../../install.md).

## Next steps

- [Install and run](install-and-run.md)
- [Files and paths](../../reference/files.md)
- [Browser and cookies](browser-and-cookies.md): the cookie key
- [Hardening](../hardening.md)
