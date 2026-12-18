# Downloads and releases

DLM is three projects, each with its own version numbers and release page.

| Part | Latest release described here | Downloads |
|---|---|---|
| App (desktop and web version) | 0.6.1 | [App releases](https://github.com/sabadia/dlm-download-manager/releases/latest) |
| Daemon and command line, `dlm` | 0.9.2 (the app bundles 0.9.1) | [Daemon releases](https://github.com/sabadia/dlm-server/releases/latest) |
| Browser extension | 0.4.0 | [Extension releases](https://github.com/sabadia/dlm-extension/releases/latest) |

Daemon 0.9.2 adds the one-command installer and its documentation to 0.9.1; the program itself is unchanged,
so the reference pages of this site, generated from 0.9.1, describe it too.

[Install](install.md) says which file is for which computer and how to check a download.

## App release files

| File | For |
|---|---|
| `DLM_<version>.dmg` | macOS 13 or later, Intel and Apple silicon |
| `DLM_<version>_windows_x64_setup.exe`, `..._windows_x64.zip` | Windows, installer or portable |
| `DLM_<version>_linux_amd64.deb`, `..._x86_64.rpm`, `..._x64.tar.gz` | Linux on x86-64 |
| `dlm-web-v<version>.tar.gz` | The web version as files (the daemon already carries its own copy) |
| `DLM_<version>_sbom.cdx.json` | The list of components (CycloneDX) |
| `SHA256SUMS`, `*.sha256` | Checksums |

## Release notes

There is no changelog file in the repositories. What changed is in the notes of each release, linked above, and
in the commit history.

## Signing

None of the app's builds are signed or notarised yet. See [the first-run warnings](install.md#first-run-warnings-on-macos-and-windows).
