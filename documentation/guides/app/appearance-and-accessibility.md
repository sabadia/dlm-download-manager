# Appearance and accessibility

DLM can follow your system or be dressed as another one, in light or dark, with an accent colour of your choice. This page covers those choices, how the app responds to system accessibility settings and how to use it without a mouse.

## Appearance preferences

Open the gear button, then **Manage > Preferences**. Changes apply at once and are remembered for this installation.

| Setting | Choices | Default |
|---|---|---|
| **Theme** | **System**, **Light**, **Dark** | **System** |
| **Accent colour** | **The system's**, **DLM indigo**, **Blue**, **Green**, **Orange**, **Red**, **Purple**, **Pink** (and **Custom colour** if one was stored) | **The system's** |
| **Look and feel** | **Match this system**, **macOS**, **Windows (Fluent)**, **GNOME (Adwaita)**, **KDE (Breeze)** | **Match this system** |
| **Row height** | **Comfortable**, **Compact** | **Comfortable** |
| **Sizes** | **Kibibytes (KiB)**, **Kilobytes (kB)** | **Kibibytes (KiB)** |
| **Language** | **System** and `en` (the list shows bare language codes) | **System** |

Row height can also be changed from the **Display** menu in the toolbar.

### Look and feel

DLM has four skins, one for each system it targets. By default it uses the one of the system it runs on. Choose another to see the app dressed like that system, for example to check how it looks on a colleague's computer.

| Skin | Looks like |
|---|---|
| macOS | macOS |
| Windows (Fluent) | Windows |
| GNOME (Adwaita) | GNOME |
| KDE (Breeze) | KDE Plasma |

Only the looks change: the same features and menus are in each. The menu bar is in the system menu bar on macOS and inside the window on the others.

![Downloads list in the Fluent skin, light](../../images/fluent/downloads_light.png)

![Downloads list in the Adwaita skin, dark](../../images/adwaita/downloads_dark.png)

### Sizes and language

**Sizes** decides what "KB" means in the app. **Kibibytes (KiB)** shows 1024-based units (KiB, MiB, GiB). **Kilobytes (kB)** shows 1000-based units (kB, MB, GB). The numbers you type into settings follow their own rules; see [Settings](settings.md).

DLM's text is English only today. The **Language** list offers **System** and `en`.

## Accessibility

DLM follows the system's accessibility settings. You do not turn them on in the app.

| System setting | What the app does |
|---|---|
| High contrast | Switches to a high-contrast palette. Text reaches 7:1 contrast and focus rings and status colours 4.5:1. |
| Larger text | Scales all text, tested up to 200 %. Rows, buttons and dialogs make room instead of cutting text off. |
| Reduce motion | Turns animations off (their length becomes zero) and stops indeterminate spinners. |
| Reduce transparency | Replaces translucent materials with solid ones. |

Other guarantees:

- Normal text has at least 4.5:1 contrast in every skin, in light and dark, with every accent colour. The app adjusts an accent colour that would be too faint for a label.
- Every control can be reached and operated from the keyboard, and has an accessible name for screen readers.
- Click and tap targets are at least 24 by 24 logical pixels at every row height.
- The keyboard focus ring shows only when you use the keyboard.
- Dialogs keep the focus inside, close on ++esc++ and return the focus to where you were. A dialog that deletes something starts on **Cancel**.
- Colour is never the only signal: statuses also have a text badge.

The app is built to work with VoiceOver, Narrator, NVDA and Orca. The automated tests check names, contrast and layout at 200 % text on all four skins. A person has not tried every screen with a screen reader on every system yet, so please report problems you find (see [About](../../project/about.md)).

### Using only the keyboard

Press ++tab++ to move between controls and ++enter++ or ++space++ to use them. Lists, trees, menus and the weekly schedule grid have their own arrow-key rules. See [Keyboard shortcuts](shortcuts.md) for the full list.

## Next steps

- [Keyboard shortcuts](shortcuts.md)
- [System integration](system-integration.md)
- [Settings](settings.md)
