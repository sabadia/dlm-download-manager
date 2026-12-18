# Configuration reference

Every key of the daemon's boot configuration file `config.yaml`, with its type, default and environment variable, and the table of layered download settings. For admins and people who run the daemon.

DLM has two separate kinds of configuration, and it helps to keep them apart:

| | Boot configuration | Settings |
|---|---|---|
| What it is | How the daemon itself runs: listen address, TLS, folders, logging, engines | How downloads behave: connections, speed limits, retries, proxy, download folder |
| Where it lives | A YAML file, `config.yaml`, plus environment variables and command-line flags | The daemon's database |
| When a change applies | After the daemon restarts | At once |
| Change it with | `dlm config set`, editing the file, `PATCH /v1/config` | `dlm settings set`, the app's Settings, `PATCH /v1/settings` |
| Layers | One | Defaults, then global, then queue, then task |

The desktop app edits both kinds for you; this page is the complete list for people who do it by hand. The tables are generated from the daemon release the app bundles and from the app's source.

## How the boot configuration is loaded

The daemon builds its configuration from these sources. A later source overrides an earlier one:

1. The built-in defaults (the [tables below](#daemon-boot-configuration)).
2. The config file.
3. Environment variables.
4. Command-line flags (only when you actually pass them).

The result is validated as a whole; an invalid value stops the daemon from starting with a message naming the key.

### The config file

The file is looked up in this order:

1. The `--config PATH` flag. The file must exist.
2. The `DLM_CONFIG` environment variable. The file must exist.
3. `config.yaml` in the config directory. This one is optional: no file means all defaults. The config directory depends on your system (see [Files and paths](files.md)), or on `--home` / `DLM_HOME` / `--config-dir`.

Keys are nested by their dots. This file sets four things and leaves the rest at their defaults:

```yaml
server:
  address: 0.0.0.0:17171
  allow_remote: true
  tls_cert: /etc/dlm/cert.pem
  tls_key: /etc/dlm/key.pem
log:
  level: debug
```

Unknown keys in the file are ignored by the loader. Durations are written like `30s`, `2m` or `1h30m`.

### Environment variables

Every key has an environment variable: the prefix `DLM_`, then the key in upper case with each `.` replaced by `_`. For example `server.address` is `DLM_SERVER_ADDRESS` and `log.max_size_mb` is `DLM_LOG_MAX_SIZE_MB`. Lists (`server.allowed_origins`, `server.fs_roots`) are comma-separated: `DLM_SERVER_FS_ROOTS=/data,/media`. Variables that match no key are ignored. Two more variables are not keys:

| Variable | Meaning |
|---|---|
| `DLM_CONFIG` | Path of the config file (same as `--config`). |
| `DLM_HOME` | Same as the key `home`: the portable-mode directory. |

The `dlm` command line client reads the same sources, so `DLM_SERVER_ADDRESS` also tells `dlm` where to reach the daemon. A systemd or launchd service does not see your shell's variables; put settings in the config file there.

### Command-line flags

These flags exist on `dlm` (and so on `dlm serve`) and override the file and environment:

| Flag | Key |
|---|---|
| `--home` | `home` |
| `--address` | `server.address` |
| `--allow-remote` | `server.allow_remote` |
| `--tls-cert`, `--tls-key` | `server.tls_cert`, `server.tls_key` |
| `--config-dir`, `--data-dir`, `--cache-dir`, `--log-dir` | `paths.config_dir`, `paths.data_dir`, `paths.cache_dir`, `paths.log_dir` |
| `--log-level`, `--log-format`, `--log-stderr` | `log.level`, `log.format`, `log.stderr` |
| `--config` | (the file itself) |

## Reading and changing it with `dlm config`

`dlm config get [KEY]` asks the running daemon for what it uses now, with where each value came from (`default`, `file`, `env` or `flag`) and, in the `PENDING` column, a value the file holds that will apply at the next start. A group such as `log` shows all keys below it.

```sh
dlm config get server
```

```text
KEY                            VALUE            SOURCE   PENDING
server.address                 127.0.0.1:17171  flag
server.allow_remote            false            default
server.allowed_origins                          default
server.fs_roots                                 default
server.shutdown_timeout        10s              default
server.tls_cert                                 default
server.tls_key                                  default
server.web_auth.password_hash                   default
server.web_auth.username                        default
server.web_dir                                  default
server.web_ui                  true             default
```

`dlm config set KEY VALUE` writes the file after checking that the result loads and validates; nothing is written otherwise. `--unset` removes the key so its default applies again. Lists are comma-separated. The running daemon does not change: restart it with `dlm system restart`.

```sh
dlm config set log.level debug
dlm config set server.fs_roots /data,/media
dlm config set torrent.dht --unset
dlm system restart
```

Things to know:

- Comments in the file are not kept when `dlm config set` rewrites it. Other keys are kept.
- A key that an environment variable or a flag overrides is still written, but the running value does not change; `SOURCE` shows who wins.
- `home` and `paths.config_dir` cannot be changed this way (moving the config directory would hide the file just written).
- `server.web_auth.username` and `server.web_auth.password_hash` are set only by `dlm web password set` and shown as `***`.
- Refused changes answer `422` with code `config.unknown_key`, `config.read_only`, `config.bad_value` or `config.invalid`; see [Errors](errors.md#configuration).

The same operations are `GET /v1/config` and `PATCH /v1/config`; see [`dlm config`](cli.md#dlm-config).

### What the validator checks

Beyond each key's own rule above, loading fails when: `server.address` is not `host:port` with a port from 0 to 65535; the address is not loopback and `server.allow_remote` is off, or on without a certificate and key; only one of `server.tls_cert` and `server.tls_key` is set; an entry of `server.allowed_origins` is not a full origin; an entry of `server.fs_roots` is not an absolute path; or only one of the web username and hash is set.

## Settings layers

Download settings are layered. A value comes from the most specific level that sets it:

**Task** (most specific) over **Queue** over **Global** over the built-in **defaults**. A field that is absent, or `null`, inherits from the level below. Some settings make sense at only some levels (column "Levels"). Speed limits nest rather than replace each other: a task is bounded by its own limit, its queue's and the global one. `GET /v1/tasks/{id}/settings/effective` (`dlm task settings ID`) shows every setting and the level it came from. The [Settings and limits](../guides/daemon/settings-and-limits.md) page explains how they behave; the tables below list the keys.

Change the global layer with `dlm settings set PATH=VALUE...` and `dlm settings unset`; queues with `dlm queue set` / `dlm queue add --set`; tasks with `dlm task add --set PATH=VALUE` or `dlm task set`. Values are parsed as JSON when valid, else taken as a string. `dlm settings defaults` prints the defaults and `dlm settings schema` the machine-readable description (`GET /v1/settings/schema`) the tables below come from.

Durations are Go-style strings such as `500ms`, `30s`, `1m30s`, `2h0m0s`. Speeds are bytes per second. Ranges are checked when you save; an invalid value is refused with `422 settings.invalid` and a message per field.

A `command` action or post action runs the given program directly, never through a shell, and needs an absolute path.

## See also

- [Files and paths](files.md): where each directory and file is on your system.
- [Settings and limits](../guides/daemon/settings-and-limits.md) and [Install and run](../guides/daemon/install-and-run.md).
- [Remote access](../guides/daemon/remote-access.md): the keys behind running the daemon for other machines.
- [Errors](errors.md#configuration) for `config.*` codes.
