# HoldMenu

A press-and-hold round menu for macOS. Hold still anywhere for half a second, and a round menu opens under your finger. Slide towards an action and lift to run it in the app you're using.

It's a prototype for touchscreen Macs, such as the MacBook Pro with PROLED XDR Display. The aim is to make the touchscreen do more than scroll. It also works today with a trackpad.

## What it does

- **Hold menu in any app (Global mode).** Press and hold still for 0.5 s, and a round menu appears. Slide towards a button (you don't have to land on it exactly), then lift to run it. Lifting near where you started cancels.
  - Each app gets its own menu, picked by the window under your finger. You can edit every menu (see below).
  - A light trackpad tick plays as the selection moves, and the action's name shows in the centre.
  - The Dock, menu bar and Control Center are left alone, so their own long-press menus still work.
- **Normal clicks still work.** A press is held back for up to 0.5 s. If you let go or drag before then, the click or drag is replayed to the app unchanged.
- **Test window.** It shows touch dots, a hold ring, two-finger swipe tab switching, and a log of every touch, click, and gesture. The log is also written to `~/touch-log.txt`.

## Per-app menus

The menus live in `~/Library/Application Support/HoldMenu/menus.json`, which is created on first run. Click **Edit menus…** in the test window to open it. Changes apply on your next hold, with no restart.

Built-in menus:

| Apps | Actions |
| --- | --- |
| Browsers: Safari, Chrome, Arc, Ardia, Firefox, Edge, Brave | New tab, Next tab, Reload, Close tab, Reopen closed tab, Previous tab |
| Terminals, for Claude Code: Terminal, iTerm2, Ghostty, Warp, kitty | Esc (interrupt), Shift+Tab (switch mode), Return, Ctrl+C, Up (previous prompt), New tab |
| DaVinci Resolve | Play/Stop, Split clip, Redo, Undo, Selection mode, Blade mode |
| Editors: VS Code, Cursor, Zed | Command palette, Save, Toggle terminal, Undo, Find, Quick open |
| Finder | New tab, Next tab, Forward, New folder, Back, Previous tab |
| Any other app, including the Claude app | Copy, Paste, Find, Undo, Redo, Select all |

To add an app, add an entry keyed by its bundle ID. To find an app's bundle ID, run `osascript -e 'id of app "AppName"'`.

```json
"com.example.App": {
  "name": "My App",
  "enabled": true,
  "actions": [
    { "label": "Play", "name": "Play / Pause", "key": "space" },
    { "label": "Save", "name": "Save", "key": "s", "modifiers": ["cmd"] }
  ]
}
```

- **Actions:** 2 to 8 per app, placed clockwise from the top.
- **Keys:** `a`–`z`, `0`–`9`, `[ ] - = ; ' , . / \ \``, `space`, `return`, `tab`, `escape`, `delete`, `forwarddelete`, the arrow keys, `home`, `end`, `pageup`, `pagedown`, `f1`–`f12`.
- **Modifiers:** `cmd`, `shift`, `option`, `ctrl`.
- **Turning it off:** set `"enabled": false` for an app where press-and-hold already means something, such as dragging clips in an editor.
- **Hold time:** `holdSeconds` at the top of the file sets how long to hold, from 0.2 to 2 seconds.

If the file has a mistake, the built-in menus are used and the log says what's wrong.
- **Normal clicks still work.** A press is held back for up to 0.5 s. If you let go or drag before then, the click or drag is replayed to the app unchanged.
- **Test window.** It shows touch dots, a hold ring, two-finger swipe tab switching, and a log of every touch, click, and gesture. The log is also written to `~/touch-log.txt`.

## Run it

Requires macOS 13+ and Swift 5.9+ (Xcode or the Command Line Tools).

```bash
swift run
```

Then, in the test window, tick **Global mode** and try a hold in Safari.

### Permissions

Global mode uses a system event tap, and the shortcuts are sent as key presses. Allow the app you launch it from (Terminal, iTerm, or your editor) in:

- **System Settings → Privacy & Security → Accessibility**
- **System Settings → Privacy & Security → Input Monitoring**, if Global mode reports it "could not start"

## How it works

- `Sources/HoldMenu/GlobalHold.swift` contains the event tap that holds back presses, detects a still hold, and shows the floating round menu. It picks the action by slide direction and sends the shortcut to the front app.
- `Sources/HoldMenu/main.swift` contains the test window: touch logging, hold ring, in-window round pop-up, and two-finger swipe to switch tabs.

## Status and open questions

- Tested on an M1 MacBook Air with the trackpad (physical press and hold).
- Not yet tested on a touchscreen Mac. The key question is whether finger touches on the screen reach the event tap as clicks (Apple's mouse emulation for touch). If they don't, touch input needs a different path, such as gesture recognizers.
- Holding on the Dock or menu bar opens this menu instead of theirs while Global mode is on.
