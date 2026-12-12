# HoldMenu

A press-and-hold round menu for macOS. Hold still anywhere for half a second, and a round menu opens under your finger. Slide towards an action and lift to run it in the app you're using.

It's made first for touchscreen Macs, such as the MacBook Pro with PROLED XDR Display. The aim is to make the touchscreen do more than scroll. It also works with a trackpad, and with no touching at all: **hold the right Option key** and the menu opens at the pointer, with the actions for the app under it.

## Try it first, with nothing to install

Open **https://phumzxter.github.io/HoldMenu/** in Safari on a touchscreen Mac (for example a display model in a store). Press and hold the blue pad with your finger. The round menu opens, and a panel shows whether the Mac reports your finger as touch or mouse, which tells you whether HoldMenu will work with the touchscreen.

## Install on a new Mac

It takes about 10 minutes, most of it downloading Apple's developer tools. You need macOS 13 or later, an internet connection, and your Mac password. Do each step in the **Terminal** app (press Cmd+Space, type Terminal, press Return).

**1. Install Apple's Command Line Tools.** They're free and include `git` and Swift (about 1 GB).

```bash
xcode-select --install
```

Click **Install** in the window that opens, and wait for it to finish. If it says they're already installed, go to the next step.

**2. Download HoldMenu and install it.**

```bash
mkdir -p ~/Desktop/Projects && cd ~/Desktop/Projects && git clone https://github.com/phumzxter/HoldMenu.git && cd HoldMenu && ./install.sh
```

The installer builds the app, puts **HoldMenu** in Applications, sets it to start when you log in, and opens it. It may ask for your Mac password to copy the app into Applications.

**3. Allow Accessibility (first time only).** macOS asks to give HoldMenu Accessibility access. Click **Open System Settings** and turn on **HoldMenu**. A couple of seconds later the hold menu switches on by itself; look for the HoldMenu icon (a ring of six slices, one pulled out) in the menu bar.

Then try it: in Safari, press and hold still for half a second, slide towards a button, and lift.

### Using it

- The menu bar icon has **Hold menu on** (to turn it on or off), **Use in <app>** (switch it off just for the app you were using, for apps where holding still already means something), **Pause** for an hour or until tomorrow (the icon dims; **Resume** ends it early), **Settings…** (⌘,), **Welcome & how to use…**, **Take screenshot…**, a **Troubleshooting** submenu (Edit menus, Rebuild automatic menus, Open test window, Show log, and the two permission settings), and **Quit**.
- **Updates:** once a day HoldMenu asks GitHub for the latest version number (nothing about you is sent; switch it off in Settings → General). When there's a newer one, **Update available** appears at the top of the menu bar menu. After you update, a short **What's new** card shows what changed.
- **Greyed out right now?** Actions that the app has greyed out at the moment (Undo with nothing to undo, Copy with nothing selected) show faint in the menu; pointing at one turns the pick grey and says "not available", and letting go there does nothing.
- **Changed your mind?** Lift close to where you pressed, slide far past the menu (it fades to show it will cancel), or press **Esc**: nothing runs. So a press that pauses and then turns into a drag never fires an action.
- The first time it opens, a short **welcome** walks you through it: a live demo, the Accessibility permission (its status updates as you allow it), a practice pad where you can try a hold without running anything, and where to find HoldMenu afterwards. **Welcome & how to use…** in the menu bar menu shows it again.
- **Settings…** opens a window with four tabs. Changes apply the next time you hold:
  - **Appearance:** a live preview of the menu; primary colour (the pick, hold ring and flick badge; eight presets or any colour); secondary colour (icons and labels: automatic or custom); System, Light or Dark mode; Frosted or Clear glass; Small, Standard or Large size; whether the app's icon shows in the middle.
  - **Menus:** pick an app (and switch HoldMenu off for it if you like) (any app with its own menu, every running app, or "Any other app") and change its round menu with a live preview. Rename, drag to reorder or remove actions on the inner and outer ring; add one by recording a keyboard shortcut, as a screenshot, or straight from that app's own menu bar (commands without a shortcut work too). **Restore…** puts back the built-in menu; for other apps, **Use automatic…** goes back to the menu built from the app's menu bar. Changes are saved straight away.
  - **Behaviour:** hold time, the hold ring, flick, the keyboard key that opens the menu, holding still for Tools, automatic menus, haptic feedback and animations. Hold time, flick and automatic menus set here take priority over menus.json.
  - **General:** on/off, open at login, open menus.json or rebuild automatic menus, updates (check automatically or now), permissions, the log, and Reset to defaults.
- The first screenshot asks for **Screen Recording** permission. Turn on HoldMenu under **System Settings → Privacy & Security → Screen Recording**, or screenshots show only the desktop.
- **Update** to the latest version: `cd ~/Desktop/Projects/HoldMenu && git pull && ./install.sh`
- **Remove** it: `cd ~/Desktop/Projects/HoldMenu && ./uninstall.sh`. Your menus.json is kept.
- If the hold menu stops working after an update, macOS may have reset the permission. Open **System Settings → Privacy & Security → Accessibility**, remove HoldMenu with the **–** button, then choose **Hold menu on** in the menu bar menu and allow it again.

## What it does

- **Hold menu in any app (Global mode).** Press and hold still for 0.5 s until you feel a tick, and a round menu appears. The menu is a ring of slices round a middle hub. Slide towards a slice (you don't have to land on it exactly): it turns pink and slides out, and the middle shows its name. Lift to run it. Slide further and a second, bigger ring of slices grows out from under the first with more actions. Lifting near where you started cancels.
  - **Flick:** once you know where an action is, don't wait for the menu. Hold until the tick, then flick straight towards the action and lift. It runs without the menu drawing, and a small blue label shows what ran. A flick is a hold followed by a quick slide, so ordinary drags (which start moving before the tick) are not affected.
  - **Outer ring:** slide further out, past the inner buttons, and a second ring of up to 8 actions fades in, such as Reload, Zoom and shaped screenshots in a browser, or Mark in, Mark out and J/K/L playback in DaVinci Resolve. Long flicks reach it too. Faint dots outside the menu show it's there.
  - Each app gets its own menu, picked by the window under your finger. You can edit every menu (see below).
  - The menu is a small disc of Apple's Liquid Glass (macOS 26; frosted glass on older versions) with an icon for each action and the app's own icon in the middle. A pink dot glides to the action you point at and its name replaces the app icon. Outer-ring actions bead off the disc's edge as glass bubbles when you reach for them. A light trackpad tick plays as the selection moves. Set `"icon"` on an action in menus.json to choose its SF Symbol.
  - The Dock, menu bar and Control Center are left alone, so their own long-press menus still work.
- **No touchscreen? Use a key.** Hold **right ⌥ Option** on its own for a moment and the menu opens where the pointer is, for the app under it. Move the mouse towards an action and let go of the key (or click) to run it; Esc cancels. Typing with ⌥ isn't affected: pressing any other key with it cancels the menu. Settings → Behaviour → **Keyboard** can use right ⌘, right ⌃ or right ⇧ instead, or switch the key off.
- **Tools, for everyone and for developers.** Keep holding still for about 2 seconds after the menu opens (the middle says "Hold for Tools"), or pick **Tools** on the outer ring of a browser or general menu, or use **Tools** in the menu bar menu. A ring of tools opens:
  - **Colour picker:** pick any colour on screen. You get HEX, RGB, HSL, SwiftUI, UIKit and the nearest Tailwind colour, ready to copy; **Compare…** picks a second colour and shows the WCAG contrast ratio (AA, AAA, large text). Your last 10 colours are kept.
  - **Website stack:** in Safari, Chrome, Arc, Edge or Brave, see what the page is built with: framework, CMS, UI library, CSS framework, hosting and CDN, analytics, payments and more (271 technologies, with versions where the page shows them), plus the server, HTTP version, response time and which security headers it sends. It reads the public page without your cookies, so anything a page loads later with JavaScript or shows only after login can be missed.
  - **Text from screen:** drag over anything to copy its text (and read QR codes and barcodes), using Apple's on-device text recognition.
  - **App info:** what the app under the pointer is built with (Electron and its version, Chromium, Flutter, Qt, Catalyst, SwiftUI, AppKit, Python, Unity and others), its version, size, minimum macOS, who signed it, sandboxing, and whether it came from the App Store.
  - **Did AI write this?:** select text in any app and get a hint: *Strong*, *Some* or *Few AI signs*, with the reasons (words chatbots overuse, set phrases, very even sentences, leftover Markdown, chatbot leftovers such as "As an AI language model"; typos and casual writing lean the other way). It works on English text of about 120 words or more. **It's a hint, not proof:** no tool can tell AI text for sure, and formal or non-native writing can be flagged wrongly, so please don't use it to accuse anyone.
  - **Did AI make this photo?:** point at an image (in a browser, Finder, Preview or Photos), drop one in, or choose a file. HoldMenu reads labels saved inside the file: Content Credentials (C2PA) from ChatGPT, Google, Adobe Firefly, Microsoft and others; IPTC "made with generative AI" tags; settings saved by Stable Diffusion, ComfyUI, InvokeAI and others; and generator names. It says what the file's labels *say*, never that they're proven, and it can't see invisible watermarks such as SynthID. "No AI labels found" doesn't mean a person made it: most websites and screenshots strip these labels.
  - **What's in this menu:** a card listing every action in the current app's menu, which way to slide for it, and its shortcut. Settings → Menus → **All apps…** shows the menus HoldMenu has made for each app.
  - Everything runs on your Mac. Nothing is uploaded; the website tool only fetches the public page you're on.
- **Screenshot of an area, in the shape you want.** Choose **Shot** from the hold menu (or **Take screenshot…** in the menu bar menu). The screen dims and a row of shapes appears: Free, 1:1, 4:3, 3:2, 16:9, 9:16, 4:5. Pick one (or press 1–7), then drag over the area; the selection keeps that shape. On release it's saved to the Desktop as a PNG, copied to the clipboard, and a preview shows in the corner for a few seconds (click it to open). Esc cancels. Your last shape is remembered.
- **Normal clicks still work.** A press is held back for up to 0.5 s. If you let go or drag before then, the click or drag is replayed to the app unchanged.
- **Test window.** It shows touch dots, a hold ring, two-finger swipe tab switching, and a log of every touch, click, and gesture. The log is also written to `~/touch-log.txt`.

## Per-app menus

Your changes live in `~/Library/Application Support/HoldMenu/menus.json`, which is created on first run. Built-in menus you haven't changed aren't copied into it, so they improve with each update. The easiest way to change it is **Settings → Menus**; to edit the file by hand, choose **Troubleshooting → Edit menus…** in the menu bar menu. Changes apply on your next hold, with no restart.

Built-in menus:

| Apps | Actions |
| --- | --- |
| Browsers: Safari, Chrome, Arc, Ardia, Firefox, Edge, Brave | ↑ New tab, ↗ Forward, → Next tab, ↘ Reopen closed tab, ↓ Close tab, ↙ Screenshot, ← Previous tab, ↖ Back |
| Terminals, for Claude Code: Terminal, iTerm2, Ghostty, Warp, kitty | Esc (interrupt), Shift+Tab (switch mode), Return, Ctrl+C, Up (previous prompt), New tab, Screenshot |
| Apple apps: Mail, Messages, Notes, Calendar, Reminders, Photos, Preview, Music, Pages, Keynote, Numbers, Xcode, Maps, Freeform, Podcasts, TV, iMovie, Final Cut Pro, Logic Pro, GarageBand | Each app's own most-used actions, e.g. Mail: New message, Reply, Reply all, Forward, Archive, Delete |
| Chat and meetings: Slack, Discord, Zoom, Microsoft Teams, WhatsApp, Telegram | E.g. Zoom: Mute, Video, Share screen, Raise hand, Chat, Leave |
| Work: Notion, Obsidian, Word, Excel, PowerPoint, Outlook, Linear, Things 3, Todoist, 1Password, Spotify, ChatGPT, Claude | Each app's own most-used actions |
| Design and video: Figma, Photoshop, Illustrator, Premiere Pro, Lightroom Classic, After Effects, Sketch, Affinity Designer 2, Affinity Photo 2, Blender, CapCut, Canva, Framer, DaVinci Resolve | Tools (Move, Brush, Pen…), Undo/Redo, zoom, export |
| Code: VS Code, Cursor, Zed, Sublime Text, JetBrains IDEs, Android Studio | E.g. VS Code: Command palette, Quick open, Back, Forward, Toggle terminal, Search in files, Comment, Sidebar |
| Finder | New tab, Next tab, Forward, New folder, Back, Previous tab, Screenshot |
| Any other app | Built automatically from the app's own menu bar (see below), plus Screenshot |

Every built-in menu also has an outer ring. For example, the browser's is Address bar, Reload, Zoom in, New private window, Find, Screenshot 9:16, Zoom out and Screenshot 1:1, lined up with the inner buttons they relate to.
| Apps whose menu bar can't be read yet | Copy, Paste, Find, Undo, Redo, Select all, Screenshot |

### Automatic menus for every other app

Apps without a menu of their own get one built from their menu bar. For example, the Claude app gets New Session, Open File, Undo, Redo, Reload, Back and Search, and TextEdit gets New, Open, Save, Duplicate, Undo, Redo and Find.

- **Two rings:** the 7 best commands go on the inner ring and the next 8 on the outer ring. Menus saved before the outer ring existed keep their inner ring exactly as it was and get an outer ring added.
- **Which commands:** HoldMenu prefers commands that have a keyboard shortcut and commands from the app's own menus, such as Clip, Image or Track. It skips Copy and Paste (they work everywhere already), app housekeeping (Quit, Settings, Print, Window) and anything that throws things away (Delete, Trash, Clear, Reset).
- **Ready before you hold:** each menu is built in the background the first time the app comes to the front, in about 0.1–0.5 s. Until then you get the everyday menu above.
- **Positions never change:** a menu is saved to `~/Library/Application Support/HoldMenu/auto-menus.json` and stays the same from then on, so each action keeps its direction. **Troubleshooting → Rebuild automatic menus** in the menu bar menu starts over, for example after an app update.
- **Commands without a shortcut work too:** HoldMenu presses the real menu item. If its title has changed (Undo Typing becomes Undo Paste), it finds it by its first word, or sends the shortcut.
- **Your menus win:** add an app to menus.json to use your own actions instead. Set `"autoMenus": false` at the top of menus.json to use the everyday menu for every unlisted app.
- **Check what an app would get**, without saving anything: `.build/debug/HoldMenu --auto-menu "App Name"`.

The browser menu matches the web test: up opens a tab, down closes it, left and right switch tabs, the top corners go back and forward. Reload is still Cmd+R.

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
- **Screenshot:** use `"key": "screenshot"` (no modifiers) to put the area screenshot in any app's menu, or `"key": "screenshot:9:16"` to start with that shape picked (any of Free, 1:1, 4:3, 3:2, 16:9, 9:16, 4:5).
- **Outer ring:** add `"more": [ ... ]` next to `"actions"`, with up to 8 actions in the same format, placed clockwise from the top. An app with no `more` list uses the built-in one for that app, or the `default` entry's.
- **Flick:** set `"flick": false` at the top of the file to always draw the menu straight after the tick.
- **Getting new built-in menus:** your menus.json wins over the built-in ones. To pick up new defaults after an update, rename or delete menus.json; it's recreated on your next hold.
- **Turning it off:** set `"enabled": false` for an app where press-and-hold already means something, such as dragging clips in an editor.
- **Hold time:** `holdSeconds` at the top of the file sets how long to hold, from 0.2 to 2 seconds.

If the file has a mistake, the built-in menus are used and the log says what's wrong.

## Run it for development

Requires macOS 13+ and Swift 5.9+ (Xcode or the Command Line Tools). Quit the installed app first (menu bar icon → Quit) so the two don't both catch your holds.

```bash
swift run
```

This opens the test window instead of the menu bar icon. Tick **Global mode** and try a hold in Safari.

### Permissions

The installed app asks for Accessibility itself. When running with `swift run`, allow the app you launch it from (Terminal, iTerm, or your editor) in:

- **System Settings → Privacy & Security → Accessibility**
- **System Settings → Privacy & Security → Input Monitoring**, if Global mode reports it "could not start"

## How it works

- `Sources/HoldMenu/GlobalHold.swift` contains the event tap that holds back presses, detects a still hold, and shows the floating round menu. It picks the action by slide direction and sends the shortcut to the front app.
- `Sources/HoldMenu/MenuConfig.swift` contains the per-app menus and reads `menus.json`.
- `Sources/HoldMenu/AutoMenu.swift` builds automatic menus from an app's menu bar (Accessibility API), saves them, and presses the chosen menu item.
- `Sources/HoldMenu/Tools.swift` contains the Tools ring, the tool panels, the colour picker, text from screen and app info; `StackTool.swift` and `StackRules.swift` (rules in `StackRulesData.swift`) the website stack; `AIChecks.swift` and `AIDetect.swift` (word lists and generator names in `AIData.swift`) the AI checks; `MenuGuide.swift` the menu guide and the All apps library.
- `Sources/HoldMenu/Screenshot.swift` contains the area screenshot: the dimmed overlay with shape buttons, the shape-locked drag, and the capture (macOS `screencapture`).
- `Sources/HoldMenu/main.swift` contains the menu bar icon (installed app) and the test window: touch logging, hold ring, in-window round pop-up, and two-finger swipe to switch tabs.
- `install.sh` builds a release copy, wraps it in `HoldMenu.app`, signs it on your Mac (no Apple developer account needed), copies it to Applications, and adds a login item (`~/Library/LaunchAgents/com.phumzxter.HoldMenu.plist`). The log goes to `~/Library/Logs/HoldMenu.log`.

## Status and open questions

- Tested on an M1 MacBook Air with the trackpad (physical press and hold).
- Tested on a touchscreen MacBook Pro in a store (December 2026): the finger arrives as a mouse, and holds, picks and screenshots worked.
- Holding on the Dock or menu bar opens this menu instead of theirs while Global mode is on.
