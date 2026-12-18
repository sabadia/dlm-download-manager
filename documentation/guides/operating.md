# Operating and upgrading

Keeping a daemon running, updating it, and removing it. Installing it the first time is in
[Install](../install.md); running it as a service is in
[Install and run the daemon](daemon/install-and-run.md).

## Is it healthy?

```console
$ dlm health
STATUS  VERSION  API  AUTHENTICATED
ok      0.9.1    1    true
$ dlm version
COMPONENT  VERSION
client     0.9.1
server     0.9.1
```

`GET /v1/health` answers without a token, so a monitor can poll it. `dlm system info` shows the version,
directories, engines and which helper programs were found. `dlm logs` shows the log, and
`dlm system shutdown` or `dlm system restart` stop or restart the daemon.

## Upgrade

1. Back up the data directory if the daemon matters to you ([Data and backup](daemon/data-and-backup.md)).
2. Update the program the way you installed it:

    | Installed with | Command |
    |---|---|
    | The installer | `install.sh update` |
    | Homebrew | `brew upgrade dlm` (daemon), `brew upgrade dlm-app` (app) |
    | Scoop | `scoop update dlm` |
    | A `.deb` or `.rpm` | install the newer package |
    | An archive | replace the `dlm` file |

3. Restart it: `dlm system restart`, or restart the service. Downloads that were running resume.

The desktop app brings its own daemon and replaces a running one of another version. It can also fetch a newer
daemon by itself: **Manage ▸ Daemon ▸ Server version** ([Manage tools](app/manage-tools.md)).

The API has a version number (`apiVersion` in `/v1/health`, currently 1), and a client can read the oldest it
accepts (`minClientApi`).

Downgrading is not documented or tested: the database is not guaranteed to open in an older release. Restore
your backup if you have to go back.

## Uninstall

See [Uninstall](../install.md#uninstall). Downloaded files are never removed.

## Keep it safe

If other machines can reach the daemon, read [Hardening](hardening.md) first.
