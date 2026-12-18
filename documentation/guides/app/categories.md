# Categories

A category is a named folder plus rules that say which downloads belong in it. This page explains how to set categories up in the app and, importantly, when they are applied.

## When categories are applied

Categories do not do anything until you switch them on.

- Turn on **Auto categorize** ("Sort finished downloads into category folders") under **Settings > General**. It is off by default.
- A category then picks the folder only for a download that has no folder of its own. A folder typed in the Add downloads dialog, or set for the download, always wins.
- The folder is chosen when the download starts, once the daemon knows the file name and type, not after the download finishes.

!!! warning "Wording in the app"
    The introduction in the Categories page says a category "sorts a finished download into a folder". In the daemon the folder is picked when the download starts. Files that are already finished are never moved.

Without categories, or with **Auto categorize** off, downloads go to the download folder (see **Download folder** in [Settings](settings.md)).

## Create a category

1. Choose the gear button at the foot of the sidebar, then **Manage > Categories**.
2. Choose **Add a category**. Until you add one, the page says **No categories yet**.
3. Fill in the form:

| Field | What to enter |
|---|---|
| **Name** | A label, for example `Videos`. Shown in the sidebar and on download cards. |
| **Folder** | Where its downloads go. An absolute path, or a path relative to the download folder (for example `Videos`). A relative path may not contain `..`. |
| **Extensions** | File extensions, separated by commas or spaces, without the dot and case does not matter: `mp4, mkv, webm`. The app's dialog accepts only letters, digits, `_`, `+` and `-`, so it rejects multi-part extensions such as `tar.gz`; the daemon accepts them, so add those with `dlm category add --ext tar.gz` or the API. |
| **Content types** | Server-reported types, one per line: `video/mp4`, or a whole family with `video/*`. |

A download matches when its file name ends with one of the extensions or its content type matches one of the types.

## Order matters

Categories are an ordered list. The first category that matches wins. Drag a category, or use **Move up** and **Move down**, to change its place. Put narrow rules before broad ones.

## Test your rules

Use **Try a file** on the Categories page. Fill in **File name** and, if you like, **Content type**. The app answers **Goes to Videos: /path** or **No category matches: the file stays in the normal download folder.**

## What you see elsewhere

- The sidebar has a **Categories** section, shown once at least one category exists. Choose one to list its downloads.
- Each download card shows its category as a chip.
- The Add downloads dialog shows a line such as **Will be sorted into Videos** under the folder field when a link matches. This preview does not check whether **Auto categorize** is on, so with it off the preview can promise a folder that is not used.

## Deleting a category

**Delete category** (confirm in the dialog) removes the rule only. Files already sorted stay where they are.

## From the command line

See [Categories and post-processing](../daemon/categories-and-post-processing.md) for the daemon's side, and [dlm category](../../reference/cli.md#dlm-category) for the commands.

## Next steps

- [Settings](settings.md) for **Auto categorize** and post-processing actions
- [Adding downloads](adding-downloads.md)
- [Manage tools](manage-tools.md)
