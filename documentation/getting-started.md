# Your first download

Make a first download with whichever part you installed: the desktop app, the command line, the web version or the
browser extension. Pick the tab that fits; they all end the same way, with a finished file in your download folder.

!!! tip "Nothing to download yet?"
    Use a file you own, or any public file such as a Linux installer image from a distribution's website.

=== "Desktop app"

    1. **Open DLM.** The first time, a **Welcome** screen shows where your downloads will go and which helper programs
       it found on this computer.
        - Under **Download folder**, choose **Choose…** if you want a different folder from the default.
        - Under **Helper programs**, ffmpeg, yt-dlp and a browser are listed as **Found** or **Not found**. A missing
          one only matters when a download needs it (yt-dlp for video pages, ffmpeg to join video and audio, a
          browser for pages that only work in one).
        - Under **On this computer** you can choose to start DLM when you log in and set up the browser extension.
          Both are optional and can be changed later.
    2. **Open the Add dialog.** Press ++ctrl+n++ (++cmd+n++ on a Mac), or drop a link or a `.torrent` file onto the
       window. The dialog is called **Add downloads**.
    3. **Paste your links** in the **Links** box, one per line, and press **Add**.

    ![The Add downloads dialog](images/macos/add_dialog_light.png)

    DLM shows progress, speed and time left, and tells you when it is done. Close the window and downloads keep going
    from the menu bar or system tray (on a system without one, closing the window quits the app).

    Choose **Add without starting** in the dialog if you want to queue something and start it yourself.

    Next: [Adding downloads](guides/app/adding-downloads.md), [managing them](guides/app/managing-downloads.md).

=== "Command line"

    The `dlm` program is the daemon and the client. Start the daemon, add a link, watch it:

    ```sh
    dlm serve &                                  # the daemon, listening on 127.0.0.1:17171
    dlm task add https://example.com/big.iso     # add a download
    dlm watch                                    # live progress; press Ctrl+C to leave
    dlm task list                                # all tasks; add --status running to filter
    ```

    The first start writes a random API token to the config directory; the CLI finds and uses it by itself
    (`dlm token show` says where it is). Without a daemon running, client commands report that they cannot reach it.

    Many links at once, and patterns:

    ```sh
    dlm task add -f urls.txt                                   # one link per line
    dlm task add 'https://example.com/img[001-100].jpg' --expand   # a hundred files
    ```

    Next: [CLI guide](guides/command-line.md), [command reference](reference/cli.md).

=== "Web version"

    The daemon serves the web version of the app at its own address.

    ```sh
    dlm serve &
    dlm web url          # prints http://127.0.0.1:17171/
    ```

    Open that address in a browser on the same computer. On the machine the daemon runs on it opens straight away, with
    no password. To use it from another device you must first set a password and let the daemon listen beyond this
    machine with TLS; see [Web remote access](guides/web/remote-access.md).

    The page looks and works like the desktop app: press the add button, paste links, watch them download. Finished
    files are saved through your browser with **Download to this computer**.

    Next: [Web version](guides/web/index.md).

=== "Browser extension"

    With the extension installed and paired ([Install](guides/extension/install.md), [Pairing](guides/extension/pairing.md)):

    - **Click a download link** as you always did. DLM picks it up, with the cookies and referrer the site needs.
      Hold ++alt++ while clicking to keep one download in the browser.
    - Or click the **DLM toolbar button** to open the Files panel and press **Download** next to a file of the page you
      are on.
    - Or **right-click** a link, image, video, audio or page and choose the entry named for what you clicked, such as
      **Download link with DLM** or **Download image with DLM**.

    Next: [Using the extension](guides/extension/using.md).

## What happens to a download

1. DLM looks at the link to learn the file name, size and whether the server allows resuming (**Looking at the link…**).
2. The download is queued in a queue (the default is called **Main**) and starts when a slot is free.
3. Web files are fetched in several connections at once and written as `name.part`, which is renamed when the file is
   complete. If the connection drops or you quit, it resumes where it stopped.
4. When it finishes, DLM can verify a checksum, sort the file into a category folder and notify you.

If a download fails, its row says why and offers a retry. See [Troubleshooting](guides/troubleshooting/index.md).

## Next steps

- [How the parts fit together](concepts/how-it-works.md)
- [Queues and schedules](guides/app/queues-and-schedules.md) to download at night or limit speed
- [Categories](guides/app/categories.md) to sort files into folders automatically
