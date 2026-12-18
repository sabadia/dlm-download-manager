# Pair the extension with DLM

Pairing gives the extension a token of its own for the DLM on your computer, after you approve it in the DLM app. This page is for everyone who installs the extension; it also explains what is happening for people who run the daemon without the app.

## How it works

The browser cannot see which port your DLM listens on, and a web page must not be able to ask for a token. So the extension uses **Native Messaging**: the browser starts a small helper, `dlm native-host`, that ships inside the `dlm` binary. The helper talks to the extension over standard input and output.

```mermaid
sequenceDiagram
    participant E as Extension
    participant H as dlm native-host
    participant D as DLM daemon
    participant U as You (in the app)
    E->>H: connect
    H-->>E: where the daemon is (address, version)
    E->>H: pair (name, browser, version)
    H->>D: start a pairing
    D-->>U: "Allow a browser extension?" with a code
    D-->>E: the same six-digit code (via the helper)
    U->>D: Allow
    E->>H: pair.status
    H-->>E: the extension's own token, once
```

Points worth knowing:

- The helper reads the daemon's real address on every call, so it finds a daemon that restarted on another port.
- The helper never hands the extension your main token. The extension gets a token of its own, with the **extension** scope, which can hand downloads to DLM, follow, pause and resume them, and import cookies, and nothing else (it cannot change settings, manage access, export cookies or delete data). The scope is enforced by the daemon, which also rate-limits it.
- Which extension may talk to the helper is decided by the browser from the helper's registration: the published extension's id is built in. Another build (for example one you made yourself) must be added with `dlm native-host install --extension-id ID` and to `server.allowed_origins`.
- The token is stored in the extension's own storage in your browser. It is never shown again, and never written to the extension's log, a notification or the diagnostics text.

## Pair, step by step

1. **Install and open the DLM app** (or run `dlm serve`). See [Install DLM](../../install.md).
2. **Register the helper with your browser.** In the app open **Manage**, then **Access**. In the **Browser extension** card, tick your browser's row and press **Install**. It says how many browsers it did. With no browser ticked, **Install** acts on all of them. Without the app you can run `dlm native-host install` (see [CLI reference](../../reference/cli.md#dlm-native-host-install)).
3. **Open the extension's options** (right-click the toolbar button, then **Options**, or ++alt+shift+o++). The **Set up DLM** card shows the steps.
4. Press **Connect** under **Connect to DLM**. The extension shows a six-digit code, for example `382 002`, and **Waiting for you to answer in the DLM app…**.
5. In the DLM app a dialog **Allow a browser extension?** appears (and a notification, **A browser extension wants to connect**). It says which extension and browser, and shows a **Code**. **Check that the code is the same as in the browser**, then press **Allow**. Press **Deny** if it is not yours.
6. The browser shows **Connected.** and the setup steps tick off. On Firefox, press **Allow access to every site** if the step asks for it.
7. Press **Send a test download**. With a daemon on this computer the daemon currently refuses it (see the [known bug](install.md#check-it-works)); download any file from a web page to check the connection.

On a Mac the first connection may wait for a permission that the system asks for. Allow it.

### Time limits

| What | Limit |
|---|---|
| You must answer the request | 2 minutes. Afterwards the extension says **The request ran out of time. Choose Connect to try again.** |
| The extension must fetch its token after you allow | 5 minutes. After that the token is revoked unused |
| Requests waiting for an answer at once | 5. More are refused |

You can cancel a request with **Cancel**; the daemon drops it by itself after two minutes.

## From the command line

The app is a convenience; the daemon does the same through the CLI. This is real output from a throwaway daemon:

```text
$ dlm pairing list
ID                                STATUS   NAME              BROWSER  CODE    EXPIRES
0ae1de55a30d2330ec9e82d17e4dd024  pending  Chrome extension  chrome   382002  20:10:03
$ dlm pairing approve 0ae1de55a30d2330ec9e82d17e4dd024
allowed Chrome extension (382002)
```

Compare the `CODE` with what the browser shows before you approve. See [`dlm pairing`](../../reference/cli.md#dlm-pairing).

## See and revoke access

Each paired browser is a token with the scope `extension`.

- In the app: **Manage, Access**, **Browser extensions**. Each entry shows the browser and version; the trash-can button beside it (screen-reader label "Revoke {name}") ends its access at once and touches nothing else.
- In a terminal:

```text
$ dlm token list
ID                                    NAME              SCOPE      CLIENT        CREATED              LAST USED
01a2656e-c145-7298-a0f5-ce126d9f8369  Chrome extension  extension  chrome 0.4.0  2026-12-11 20:08:06  never
$ dlm token rm 01a2656e-c145-7298-a0f5-ce126d9f8369
revoked
```

After a revoke the extension says **DLM no longer accepts this browser. Connect again.** Press **Connect** to pair again.

## Pairing a remote or Safari browser

Automatic pairing needs the helper, so it works only with a DLM on the same computer and in Chrome, Chromium, Edge, Brave and Firefox. For anything else add a server by address and token: [Remote targets](remote-targets.md).

## Next steps

- [Using the extension](using.md)
- [Troubleshooting](../troubleshooting/extension.md#pairing-is-stuck)
- [Privacy](privacy.md)
