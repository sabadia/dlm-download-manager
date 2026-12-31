# Adding downloads

This page shows every way to get a download into DLM: the Add dialog, drag and drop, links opened from other programs, the clipboard and lists of links. It is for everyday desktop users.

## The Add downloads dialog

Open it in any of these ways:

- Press ++ctrl+n++ (Windows, Linux) or ++cmd+n++ (macOS).
- Choose the **Add downloads** button (the plus icon) in the toolbar.
- Choose **File > Add downloads…** in the menu bar, or **Add downloads…** from the tray menu.
- Open the command palette (++ctrl+k++ or ++cmd+k++) and type "Add".

The shortcut can be changed. See [Keyboard shortcuts](shortcuts.md).

![The Add downloads dialog on macOS](../../images/macos/add_dialog_light.png)

### Paste your links

Type or paste into the **Links** box, one link per line.

- Blank lines are skipped.
- A line that starts with `#` is skipped, so you can keep notes in a list.
- A link that appears twice counts once.
- Web addresses (`http`, `https`), `ftp`, magnet links and `ed2k` links all work.

About 400 ms after you stop typing, DLM asks the daemon to look at the link and shows what it found:

| You pasted | The dialog shows |
|---|---|
| One link | The file name, size, number of files (when there is more than one) and the engine that will download it, such as `http` or `bt`. |
| Several links, or a pattern | **N downloads** and the first few addresses. |

The **Add** button stays disabled until the look-up has finished successfully. If the daemon cannot read the link, a red banner explains why.

### Patterns

A pattern in a link is expanded into many links. These forms are recognised by the dialog:

- `http://example.com/photo[001-100].jpg` is a numbered range. Leading zeros are kept.
- Only bracket ranges expand. A link with braces such as `http://example.com/{a,b,c}.zip` is flagged as a pattern by the dialog, but the daemon does not expand braces, so it would be added as one literal link.

The daemon also understands letter ranges (`[a-c]`) and a step (`[1-10:4]`). The expansion is limited to 10 000 links at once. DLM shows the count before you add.

### Duplicates

If the link is already in your list, a yellow banner says **Already in the list: name** (or **Already in the archive** when it is archived). **Add** stays disabled until you tick **Add it anyway**.

### Choosing a queue, folder and name

Below the links you can set:

| Field | What it does |
|---|---|
| **Queue** | The queue the download joins. The default is the Default queue (named "Main"). Only shown when at least one queue exists. See [Queues and schedules](queues-and-schedules.md). |
| **Folder** | Where the file is saved. Empty means the download folder from [Settings](settings.md) (shown as the placeholder). The folder button opens a folder browser. |
| **Name** | Only for a single link. Empty means the name is taken from the link. |
| **Add without starting** | A switch. The download is created paused, so you can start it later. |

When you leave **Folder** empty and the link matches a [category](categories.md), the dialog adds a line: **Will be sorted into Name: folder**. Read the note on that page: sorting only happens when **Auto categorize** is on.

For a single link, the dialog also says whether a login and cookies are stored for the site (**A login is stored for host**, **No login is stored for host**, **N cookies are stored for this site**). **Add a login** opens the login form straight away. See [Manage tools](manage-tools.md#logins).

### Choosing files inside a link

When one link holds several files (a torrent, for example), a tree appears with a checkbox on each file and a count such as **3 of 10 files selected**. Untick what you do not want. You must keep at least one: **Select at least one file.** shows otherwise. The choice can also be changed later in the **Files** tab of the details pane while the download is paused.

### Pages with several files

A [plugin](manage-tools.md#plugins) can find several files on one page. The dialog then shows the page's title, how many files were found and a list with nothing ticked. Tick the files you want, or use the filter box and **Select all**, which ticks what the filter shows. **Add** stays disabled until something is ticked.

If the plugin asks for every file (in its settings), there is no list: the dialog says **All of them will be added.** and **Add** takes them all. One file on a page is added like any other link.

When you paste several such pages at once, their lists open one after another.

### More options

**More options** opens a section with:

| Option | Meaning |
|---|---|
| **Treat the link as** | **Let the app decide** (default), **A file**, **A video or audio page (yt-dlp)** or **A page that needs a browser**. See [Video and streams](video-and-streams.md). |
| **Referrer** | The page the link came from. Some servers refuse a download without it. |
| **Headers** | One `Name: value` per line. Every line needs a name, a colon and a value. |
| **Mirrors** | Other places with the same file, one link per line. |
| **Checksum** | An algorithm (`md5`, `sha1`, `sha256`, `blake3`) and the expected value in hex. The length must match the algorithm (32, 40, 64 and 64 characters). After the download DLM checks the hash. On a mismatch it deletes the file and downloads it again, up to **Retry: max attempts** times in a row; only then does it fail with **File does not match its checksum**. |

Anything you set here is sent with the download. Headers can carry credentials, so treat them like a password.

## Torrent files

Choose **Torrent file…** in the dialog to pick a `.torrent` from disk. It appears as a chip with its name and a remove button. A `.torrent` file can be at most 16 MiB. Magnet links go in the **Links** box like any other link. See [Torrents](torrents.md).

## Import a list

**Import list…** reads a file of downloads and shows a preview first.

1. Choose **Import list…** and pick a file. DLM reads these kinds, decided by the file name: `.json` (DLM JSON), `.aria2` or `.input` (aria2 input file), and anything else (`.txt`, `.lst`) as one link per line.
2. A sheet titled **Import name** lists what would happen: **Added** or **Not added** per item, with the reason.
3. Choose **Add N downloads** to go ahead, or close the sheet to cancel.

The queue and **Add without starting** choices of the dialog apply to the import. For a bigger or repeated import, use **Tools > Import and export**; see [Manage tools](manage-tools.md#import-and-export).

If some links fail when you add several at once, a sheet titled **What happened** shows **N added, M not added** with a reason for each.

## Drag and drop

Drop files or text onto the main window:

- `.torrent` files are opened in the Add dialog.
- Text files with the extensions `.txt`, `.lst`, `.urls` or `.input` are read (up to 1 MiB) and the links in them go into the dialog.
- Anything else is ignored with the message **Nothing to add: drop .torrent files or text files with links.**

In the [web version](../web/index.md) you can drop `.torrent` files on the page too.

## Links from other programs

DLM registers itself to open `magnet:` links, `.torrent` files and `dlm:` links. When you click one, DLM comes to the front with the Add dialog filled in. If DLM is already running, the running copy is used; a second window is not started.

A `dlm:` link comes in two forms:

```text
dlm:https://example.com/file.zip
dlm://add?url=https%3A%2F%2Fexample.com%2Ffile.zip
```

The target must be `http`, `https`, `ftp`, `magnet` or `ed2k`, and must not contain spaces or control characters. See [System integration](system-integration.md) for how the registration works on each system.

## The clipboard

There are two clipboard helpers. Both are off until you set them up.

**Watch the clipboard for links** (**Manage > Preferences > Notifications**). While the DLM window is in front, DLM reads the clipboard when the window gains focus and then every 2 seconds. If it finds an `http`, `https`, `ftp`, `magnet` or `ed2k` link, a banner appears: **A link is on the clipboard**, with **Add** and **Not now**. Each link is offered only once. The clipboard is never written to the log.

**Add the link on the clipboard** is a global shortcut you can set under **Manage > Preferences > Global shortcuts**. From any program it brings DLM forward and opens the Add dialog filled with the links on the clipboard (every line that is a link). See [Keyboard shortcuts](shortcuts.md#global-shortcuts).

## From the browser

The [browser extension](../extension/index.md) sends downloads from your browser to DLM, with the cookies and referrer the site needs.

## After you add

The dialog closes and a notice says **Added name** (or **Added N downloads**). The download is at the top of the list, because the default sort is the newest first. See [Managing downloads](managing-downloads.md).

## From the command line

Everything the dialog does is also available from the CLI:

```sh
dlm task add 'http://example.com/photo[001-100].jpg' --expand --paused
```

See [`dlm task add`](../../reference/cli.md#dlm-task-add) and the [CLI guide](../command-line.md).

## Next steps

- [Managing downloads](managing-downloads.md)
- [Queues and schedules](queues-and-schedules.md)
- [Expired links](expired-links.md)
