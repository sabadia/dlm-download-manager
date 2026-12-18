# Keyboard shortcuts

This page lists the shortcuts in the DLM app, how to change the three you can change, and how to set up the two that work from any app. Where a key differs by system, the Windows and Linux key comes first and the macOS key second.

## App shortcuts

| Action | Windows and Linux | macOS | Changeable |
|---|---|---|---|
| **Add downloads** | ++ctrl+n++ | ++cmd+n++ | Yes |
| **Search downloads** | ++ctrl+f++ | ++cmd+f++ | Yes |
| **Commands** (the command palette) | ++ctrl+k++ | ++cmd+k++ | Yes |
| Delete the selected downloads | ++delete++ or ++backspace++ | ++delete++ or ++backspace++ | No |
| Select every download on the page | ++ctrl+a++ | ++cmd+a++ | No |
| Quit, or close the window when DLM keeps running in the background | ++ctrl+q++ | ++cmd+q++ | No |
| Clear the search box | ++esc++ | ++esc++ | No |

Delete asks first unless you switched off **Ask before deleting downloads** in **Manage > Preferences**.

## Change the app shortcuts

1. Choose the gear button, then **Manage > Preferences**.
2. In the **Shortcuts** group, choose **Change** beside the shortcut, then press the new keys.
3. Press the new key combination. ++esc++ cancels.
4. If another action already uses it, the app refuses with **Already used by** and the name of that action.

**Reset shortcuts** puts all three back to the defaults.

## Global shortcuts

Global shortcuts work when DLM is in the background. They are off until you set them, and they are available on the desktop app only (not in the [web version](../web/index.md)).

| Action | What it does |
|---|---|
| **Show or hide DLM** | Shows the window if it is hidden, and hides it if it is visible. |
| **Add the link on the clipboard** | Shows the window and opens the Add downloads dialog with every link on the clipboard already in the links box, one per line. Lines that are not bare links are ignored; with no link on the clipboard the dialog opens empty. You still choose **Add**. |

Set them under **Manage > Preferences > Global shortcuts**. A global shortcut needs at least one modifier: ++ctrl++, ++alt++, ++shift++ or the system key (++cmd++ on macOS, the Windows key on Windows).

!!! note "Wayland"
    On a Wayland session the system does not let an app claim keys for the whole desktop. The page then says **Not available here: a Wayland session does not let apps claim keys for the whole desktop.** Use the tray icon, the menu or the command palette instead. On X11, Linux global shortcuts need the `libkeybinder-3.0` library, which may be missing on a minimal system.

## Moving around with the keyboard

Every control can be reached with ++tab++ and ++shift+tab++, and activated with ++enter++ or ++space++. Other keys:

| Where | Keys |
|---|---|
| Menus and context menus | ++up++ and ++down++ move, ++enter++ chooses, ++esc++ closes. A letter jumps to the next matching item. The menu key or ++shift+f10++ opens a context menu. |
| Download list | ++up++, ++down++, ++page-up++, ++page-down++, ++home++, ++end++ move. ++shift++ extends the selection. ++space++ toggles. ++enter++ opens. |
| File tree | ++up++ and ++down++ move. ++right++ opens a folder, ++left++ closes it or goes to the parent. ++space++ ticks. |
| Schedule grid (queue settings) | Arrows move, ++space++ toggles an hour, ++shift+up++ and other ++shift++ with arrows paint, ++home++ and ++end++ jump to the ends of the day. |
| Split between list and details | Arrows resize by 16 px, ++home++ and ++end++ go to the limits. Double-click resets. |
| Dialogs | ++esc++ closes. A dialog that deletes something starts on **Cancel**. |

See [Appearance and accessibility](appearance-and-accessibility.md) for screen readers and large text.

## Next steps

- [System integration](system-integration.md)
- [Managing downloads](managing-downloads.md)
