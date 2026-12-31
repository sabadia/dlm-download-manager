# Manage and Tools

The gear button at the foot of the sidebar (tooltip **Tools, manage and settings**) opens a large window with three sections: **Tools**, **Manage** and **Settings**. This page covers Tools and Manage. For Settings see [Settings](settings.md).

| Section | Pages, in order |
|---|---|
| **Tools** | Browser tool, Import and export, Statistics |
| **Manage** | Categories, Logins, Cookies, Webhooks, Plugins, Daemon, Access, Preferences, About |

The window is also reachable from the **File** and **Go** menus and from the command palette. ++esc++ closes it. If a Settings page has unsaved edits, the app asks before you leave.

## Tools

### Browser tool

Some sites only show their files after a script runs. The Browser tool opens a page in the daemon's headless browser and lists the files and streams it finds. It needs Chrome, Chromium, Edge or Brave on the computer where the daemon runs (see [Video and streams](video-and-streams.md)).

Paste a page address and start. When it finishes, each file or stream it found has a **Download** button. A second list, **Browser profiles**, holds the cookies and storage kept for each group of sites, with **Delete** for each. It also shows the state of the headless browser and which helper programs the daemon found.

### Import and export

**Import** moves downloads in from another place. Paste the text or use **Choose a file…**, pick the kind, pick the queue and press **Preview** to see what would be added before you commit.

| Kind | What it reads |
|---|---|
| **One link per line** | A plain text list. |
| **DLM JSON** | A file made by **Export**. |
| **aria2 input file** | The `--input-file` format of aria2. |

Tick **Add duplicates too** to add links that are already in DLM. Otherwise they are skipped.

**Export** writes the downloads out. Choose the kind, the queue and which downloads (**All of them**, **Queued**, **Active**, **Paused**, **Completed** or **Failed**), then copy the result or save it to a file. An exported DLM JSON file can contain links with tokens in them. Treat it as private.

### Statistics

- **Totals**: **Downloads**, **Downloaded in all**, **By state**, **By engine** and **Finished in the last period**.
- **Traffic timeline**: bytes over time, **Per hour** or **Per day**, optionally split by engine or queue.
- **Finished downloads**: a searchable history.
- **Clean up**: remove old history. Set **older than N days**, choose whether to also delete the files, press **Check what would go** to see the count, then **Clean up**. Files are only deleted if you tick the box.

## Manage

### Categories

Rules that choose a folder by file type. See [Categories](categories.md).

### Logins

Saved user names and passwords for sites that ask for them when downloading. Choose **Add a login** and fill in:

- **Site**: a host name such as `files.example.com`, or a pattern such as `*.example.com`.
- **User name**.
- **Password**. It is never shown again after you save it.
- **Method**: **Let the site decide**, **Basic** or **Digest**.

A login is used for downloads from hosts that match its **Site**.

### Cookies

Cookies the daemon keeps for sites, listed by domain. Values are never shown on the list.

- **Import cookies…** reads a `.json` file, or otherwise a Netscape `cookies.txt`.
- **Export all…**, or the export for one domain, writes Netscape `cookies.txt` or JSON. The export holds live session values, so the dialog warns you and asks you to choose **Reveal the cookies** before you can **Copy** or **Save to a file…**.
- Delete one cookie, or all of a domain.

A read-only token (see **Access** below) cannot see cookies.

### Webhooks

DLM can post a message to a web address when something happens. Choose **Add a webhook**:

- **Address**: an `http` or `https` address.
- **Secret** (optional): used to sign each delivery so the receiver can check it.
- **Send deliveries**: a switch that turns the webhook on or off.
- **Events**: tick the ones you want, or none to get all. They are `task.created`, `task.updated`, `task.status`, `task.deleted`, `task.refresh`, `queue.created`, `queue.updated`, `queue.deleted`, `queue.completed`, `queue.action_cancelled`, `settings.updated`, `quota.exhausted` and `quota.reset`.

**Test** sends a sample. **Deliveries** lists recent attempts and their results since the daemon last started. See [Webhooks](../daemon/webhooks.md).

### Plugins

Plugins are JavaScript programs that run inside the daemon. They can resolve links, renew expired ones and react to downloads starting, failing and finishing.

To install one, choose **Install a plugin** and give a folder on the daemon's computer or a git address, with an optional **Version** (a branch, tag or commit). A new plugin is installed switched off. A review dialog, **What name may do**, lists the events it reacts to and the hosts it may contact. Choose **Switch it on** or **Keep it off**. Each plugin has a **Log**, a switch and a **Remove** button, which deletes its files and stored data.

A plugin that has settings also has a **Configure** button. It opens a form made from what the plugin declares. Where the plugin finds files on web pages, a **Test** box saves the settings, looks a page up and shows the links or the reason there are none.

The review dialog also says when a plugin may open web pages in the browser with your cookies.

A plugin runs with access to what you allow it. Only install ones you trust. See [Plugins](../daemon/plugins.md).

### Daemon

The settings that the daemon reads when it starts, from `config.yaml`, grouped by the start of the key (for example `server`). Each row shows where the value comes from, and **Needs restart** if a change only applies after a restart. A new value that is waiting shows as "after the restart: value". A value set by a command-line flag or an environment variable is shown read-only: **set by a flag or the environment**.

**Restart now** asks **Restart the daemon?**: downloads that are running are requeued and start again afterwards. This page also has:

- A **Log** viewer for the daemon's log with a level filter (**All**, **Info and above**, **Warnings and errors**, **Errors only**) and a search box.
- **Server version**: check for a newer published server release and update. This is only for the daemon the app starts itself.
- **Servers**: the computer's own daemon and any remote ones. See [Remote daemons](remote-daemons.md).

### Access

Who and what can talk to the daemon.

| Group | What it does |
|---|---|
| **This app** | **Signed in as** the token's name, with its scope (can change everything, or read only), and **Replace the main token**, which makes a new main token and stops the old one working at once. The app signs in again by itself; clients such as a browser extension or a script stop working until they get the new token. |
| **Web access** | Password for the [web version](../web/index.md): **Not set: only this computer can open the web UI** or **Set: other machines can sign in to the web UI**, **Set password…** (at least 10 characters), **Change password…**, **Remove password**, **Sign out**, and a list of **Signed-in browsers** each with its own **Sign out**. |
| **Named tokens** | **Add a token** with a **Name** and **Can**: admin or read only (a read-only token can look at everything except cookies and change nothing). The secret shows once. **Revoke** ends one. |
| **Browser extensions** | The paired extensions, each with **Revoke**. Only on the computer that runs the daemon. |
| **Browser extension** | Installs or removes the native-messaging file the extension uses, per browser. Tick the browsers; ticking none means all. Only on the computer that runs the daemon. |
| **Assistants (MCP)** | The address `<server>/mcp` and ready-to-copy lines to connect an AI assistant, such as `claude mcp add --transport http dlm <url> --header "Authorization: Bearer <token>"`. |

See [Pairing the extension](../extension/pairing.md), [MCP and agents](../daemon/mcp-and-agents.md) and [Remote access](../daemon/remote-access.md).

### Preferences

How the app looks and asks. See [Appearance and accessibility](appearance-and-accessibility.md) and [System integration](system-integration.md).

### About

Versions of the app and the daemon, the daemon's address (**Listens on**), whether they work together, **Copy diagnostics**, **Updates** and **Open-source licences**. See [Troubleshooting](../troubleshooting/app.md#copy-diagnostics) for diagnostics. **Updates** has a **Channel** (**Stable** or **Beta**) and **Check for updates**. It asks the GitHub releases list of the app's repository. (The app also contacts GitHub under **Manage > Daemon > Server version**, to look for and fetch a newer daemon, and the daemon it runs can fetch helper programs: see [Privacy](../../concepts/privacy.md).) On macOS with a Homebrew install it tells you to run `brew upgrade dlm-app`.

## The first-run setup

The first time the app starts with its own daemon it shows a setup dialog, which you can open again from **File > Setup and health check…**. It lets you choose the **Download folder**, shows whether **ffmpeg**, **yt-dlp** and a **Browser** were found (**Check again** re-tests), offers **Start when I log in**, shows the **Browser extension** state with **Set up…** and **Get the extension**, and ends with **Done**.

## Next steps

- [Settings](settings.md)
- [Remote daemons](remote-daemons.md)
- [Troubleshooting](../troubleshooting/app.md)
