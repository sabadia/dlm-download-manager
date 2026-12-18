# Queues and schedules

A queue holds downloads and runs them in order. Each queue can have its own speed limit, weekly schedule, quota and a plan for what happens when it runs dry. This page is for everyday users and power users.

## How queues work

- Every download belongs to exactly one queue. DLM always has a default queue, named **Main**, marked with a **Default** badge. It cannot be deleted.
- A queue is either **Running** or **Stopped**. A stopped queue does not start its downloads.
- How many downloads a queue runs at once is the **Max concurrent downloads** setting (default 4), and **Max active downloads total** (default 0, no cap) limits running downloads across all queues. Both are on the **Speed** page of [Settings](settings.md). The queue window of the app does not set a queue's own concurrency.
- Queues are listed in the sidebar under **Queues**, with a count of open downloads. Drag selected downloads onto a queue to move them.

## Create, rename, reorder and delete

| To | Do this |
|---|---|
| Create a queue | **New queue** at the foot of the sidebar, **File > New queue**, or the command palette. Enter a name (the placeholder suggests "Night downloads"). Names must be unique: **A queue with that name already exists.** |
| Start or stop | Open the queue and choose **Start queue** or **Stop queue** at the top right. |
| Rename | The **Queue actions** menu (three dots) > **Rename…**. |
| Reorder queues | **Queue actions** > **Move up** / **Move down**. |
| Delete | **Queue actions** > **Delete queue…**. Its downloads move to the default queue; nothing is removed from disk. |

Inside a queue page, downloads show in queue order, and you can drag a card onto another card to change its place. See [Managing downloads](managing-downloads.md).

## Queue settings

Open a queue and choose the **Queue settings…** button (the gear). The dialog is titled **Settings of "name"**. Anything left empty follows the global settings.

### Speed

**Speed limit** is per second for the whole queue. Empty means no limit of its own. Type a size such as `500K` or `2 MB`. Rules for sizes: a bare letter (`K`, `M`, `G`) counts 1024; `KB`, `MB`, `GB` count 1000; `KiB`, `MiB`, `GiB` count 1024.

### Schedule

Switch on **Run only at chosen times**. A weekly grid appears with one cell per hour, one row per day starting on Monday. Click or drag to switch hours on, or use the keyboard: arrows move, ++space++ toggles, ++shift+arrow++ paints. Outside the chosen hours the queue waits, and downloads resume when the next window opens.

If a schedule was set elsewhere (the CLI or API) with times that fall between full hours, the grid cannot show it. The dialog says so and keeps it as it is until you choose **Use the hourly grid**.

### Speed profiles

A profile limits the speed while its hours are active. Choose **Add a profile**, set **Limit while active** (empty means unlimited while active) and paint its hours on the grid. Each profile has its own weekly grid.

### Quota

Switch on **Limit the amount downloaded**, set **Amount** (a size) and **Per period** (a duration such as `1h`, `1d` or `90m`; at least one minute). When the quota is used up the queue waits for the period to roll over. A queue's quota counts only that queue's bytes. A global quota, set on the **Speed** page of [Settings](settings.md), shows as a bar in the status bar.

### When the queue finishes

The **Then** menu chooses what happens after the queue runs out of work:

| Choice | Effect |
|---|---|
| **Do nothing** | Default. |
| **Stop the queue** | The queue stops. |
| **Put the computer to sleep** | The daemon puts the computer to sleep. |
| **Shut the computer down** | The daemon shuts the computer down. |
| **Run a program** | Runs the program you name, with the arguments (one per line). |

For every choice except **Do nothing**, **Wait first** sets a grace period. Empty means 1 minute. During the grace period a warning banner shows **"name" has finished** and the seconds left, with **Cancel and stop the queue**. A notification **Queue finished** also appears if notifications are on. New work arriving in the queue, stopping or deleting it, or changing its settings cancels the pending action, and the app says **The action after "name" was cancelled.**

For **Run a program**, enter the full path of the program under **Program (full path)** and the arguments, one per line, under **Arguments, one per line**. It is run directly, not through a shell, with your permissions, so only use one you trust.

!!! note "Notifications for finished queues"
    The **Queue finished** notification and the countdown banner appear only for queues that have a finish action other than **Do nothing**.

## Turbo

**Turbo** in the status bar lifts the speed limit for 60 minutes. See [Managing downloads](managing-downloads.md#the-status-bar).

## From the command line

```sh
dlm queue list
dlm queue add "Night downloads"
```

See the [queue commands](../../reference/cli.md#dlm-queue) and [Tasks and queues](../daemon/tasks-and-queues.md) for the daemon's side, including settings the dialog does not show.

## Next steps

- [Settings](settings.md) for global limits and retries
- [Categories](categories.md)
