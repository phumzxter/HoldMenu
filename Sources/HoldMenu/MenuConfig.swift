import AppKit

// Per-app menus, read from ~/Library/Application Support/HoldMenu/menus.json.
// The file is created with built-in defaults on first run. Edit it to change any app's menu;
// changes apply on the next hold (no restart needed).
//
// Example entry (key = the app's bundle ID; "default" is used for every app not listed):
//   "com.apple.Safari": {
//     "name": "Safari",
//     "enabled": true,
//     "actions": [
//       { "label": "Tab ▶", "name": "Next tab", "key": "]", "modifiers": ["cmd", "shift"] },
//       ...
//     ]
//   }
// Keys: a-z, 0-9, [ ] - = ; ' , . / \ `, space, return, tab, escape, delete, forwarddelete,
//       left, right, up, down, home, end, pageup, pagedown, f1-f12.
// Special: "key": "screenshot" opens HoldMenu's area screenshot (pick 1:1, 16:9 ... and drag);
//          "key": "screenshot:9:16" opens it with that shape already picked.
// "more": a second list of up to 8 actions for the outer ring (slide further out to reach them).
// Modifiers: cmd, shift, option (or alt), ctrl (or control). Leave modifiers out for a plain key.
// "icon": optional SF Symbol name (e.g. "scissors"); without it HoldMenu picks one from the name.
// "path": optional menu bar item to press instead, e.g. ["File", "Export…"]; "key" is then only a
//         fallback and may be "". Settings → Menus writes these for you.
// 2 to 8 actions per app; they are placed clockwise starting at the top.

struct ActionConfig: Codable, Equatable {
    var label: String
    var name: String
    var key: String
    var modifiers: [String]?
    var icon: String?   // optional SF Symbol name; otherwise one is picked from the action's name
    var path: [String]? // optional menu bar item to press, e.g. ["File", "Export…"]; key is then the fallback ("" = none)
}

struct AppConfig: Codable, Equatable {
    var name: String?
    var enabled: Bool?
    var actions: [ActionConfig]?
    var more: [ActionConfig]?   // the outer ring: slide further out to reach these (up to 8)
}

struct MenuConfig: Codable {
    var holdSeconds: Double?
    // Apps not listed here get a menu built from their own menu bar (see AutoMenu.swift).
    // Set to false to use the "default" menu for them instead.
    var autoMenus: Bool?
    // Flick: once you feel the tick, slide straight away and the action runs without the menu drawing.
    var flick: Bool?
    var apps: [String: AppConfig]
}

// A ready-to-send action.
struct MenuAction {
    // key: press a shortcut. screenshot: HoldMenu's own area screenshot.
    // menuItem: press an item in the app's menu bar (menuPath), falling back to its shortcut.
    enum Kind { case key, screenshot, menuItem, tool }
    let label: String
    let name: String
    let keyCode: CGKeyCode
    let flags: CGEventFlags
    var kind: Kind = .key
    var menuPath: [String] = []
    var hasShortcut = true
    var shotRatio: String?      // screenshot with this shape already picked ("1:1", "9:16" ...)
    var icon: String?           // SF Symbol override from menus.json
    var tool: Tool?             // kind .tool: which one
}

let screenshotKey = "screenshot"

// macOS virtual key codes (US layout positions).
let keyCodeTable: [String: CGKeyCode] = [
    "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9,
    "b": 11, "q": 12, "w": 13, "e": 14, "r": 15, "y": 16, "t": 17,
    "1": 18, "2": 19, "3": 20, "4": 21, "6": 22, "5": 23, "=": 24, "9": 25, "7": 26,
    "-": 27, "8": 28, "0": 29, "]": 30, "o": 31, "u": 32, "[": 33, "i": 34, "p": 35,
    "return": 36, "l": 37, "j": 38, "'": 39, "k": 40, ";": 41, "\\": 42, ",": 43,
    "/": 44, "n": 45, "m": 46, ".": 47, "tab": 48, "space": 49, "`": 50, "delete": 51,
    "escape": 53, "f5": 96, "f6": 97, "f7": 98, "f3": 99, "f8": 100, "f9": 101,
    "f11": 103, "f10": 109, "f12": 111, "home": 115, "pageup": 116, "forwarddelete": 117,
    "f4": 118, "end": 119, "f2": 120, "pagedown": 121, "f1": 122,
    "left": 123, "right": 124, "down": 125, "up": 126,
]

func eventFlags(_ modifiers: [String]?) -> CGEventFlags {
    var flags: CGEventFlags = []
    for m in modifiers ?? [] {
        switch m.lowercased() {
        case "cmd", "command": flags.insert(.maskCommand)
        case "shift": flags.insert(.maskShift)
        case "option", "alt", "opt": flags.insert(.maskAlternate)
        case "ctrl", "control": flags.insert(.maskControl)
        default: writeLog("[config] unknown modifier \"\(m)\" ignored")
        }
    }
    return flags
}

// MARK: - Built-in defaults

private func act(_ label: String, _ name: String, _ key: String, _ mods: [String] = []) -> ActionConfig {
    ActionConfig(label: label, name: name, key: key, modifiers: mods.isEmpty ? nil : mods)
}

private let shotAction = act("Shot", "Screenshot", screenshotKey)
private func shot(_ ratio: String) -> ActionConfig { act("Shot \(ratio)", "Screenshot \(ratio)", "\(screenshotKey):\(ratio)") }

// Clockwise from the top. Up: new tab, down: close, left/right: switch tabs,
// top corners: back/forward, bottom corners: screenshot/reopen.
private let browserMenu: [ActionConfig] = [
    act("New tab", "New tab", "t", ["cmd"]),
    act("Forward ›", "Forward", "]", ["cmd"]),
    act("Tab ▶", "Next tab", "]", ["cmd", "shift"]),
    act("Reopen", "Reopen closed tab", "t", ["cmd", "shift"]),
    act("Close", "Close tab", "w", ["cmd"]),
    shotAction,
    act("◀ Tab", "Previous tab", "[", ["cmd", "shift"]),
    act("‹ Back", "Back", "[", ["cmd"]),
]

private let finderMenu: [ActionConfig] = [
    act("New tab", "New tab", "t", ["cmd"]),
    act("Tab ▶", "Next tab", "]", ["cmd", "shift"]),
    act("Forward", "Forward", "]", ["cmd"]),
    act("Folder +", "New folder", "n", ["cmd", "shift"]),
    act("Back", "Back", "[", ["cmd"]),
    act("◀ Tab", "Previous tab", "[", ["cmd", "shift"]),
    shotAction,
]

// For terminals, which is where Claude Code runs.
private let terminalMenu: [ActionConfig] = [
    act("Esc", "Interrupt (Esc)", "escape"),
    act("Mode", "Switch mode (Shift+Tab)", "tab", ["shift"]),
    act("Enter", "Submit (Return)", "return"),
    act("Ctrl+C", "Cancel (Ctrl+C)", "c", ["ctrl"]),
    act("↑", "Previous prompt (Up)", "up"),
    act("New tab", "New tab", "t", ["cmd"]),
    shotAction,
]

private let editorMenu: [ActionConfig] = [
    act("Commands", "Command palette", "p", ["cmd", "shift"]),
    act("Save", "Save", "s", ["cmd"]),
    act("Terminal", "Toggle terminal", "`", ["ctrl"]),
    act("Undo", "Undo", "z", ["cmd"]),
    act("Find", "Find", "f", ["cmd"]),
    act("Open", "Quick open", "p", ["cmd"]),
    shotAction,
]

private let resolveMenu: [ActionConfig] = [
    act("Play", "Play / Stop", "space"),
    act("Split", "Split clip at playhead", "\\", ["cmd"]),
    act("Redo", "Redo", "z", ["cmd", "shift"]),
    act("Undo", "Undo", "z", ["cmd"]),
    act("Select", "Selection mode (A)", "a"),
    act("Blade", "Blade mode (B)", "b"),
    shotAction,
]

private let generalMenu: [ActionConfig] = [
    act("Copy", "Copy", "c", ["cmd"]),
    act("Paste", "Paste", "v", ["cmd"]),
    act("Find", "Find", "f", ["cmd"]),
    act("Undo", "Undo", "z", ["cmd"]),
    act("Redo", "Redo", "z", ["cmd", "shift"]),
    act("Select all", "Select all", "a", ["cmd"]),
    shotAction,
]

// Outer rings, clockwise from the top, lined up with the inner ring's directions where it helps.
private let browserMore: [ActionConfig] = [
    act("Address", "Address bar", "l", ["cmd"]),
    act("Reload", "Reload", "r", ["cmd"]),
    act("Zoom +", "Zoom in", "=", ["cmd"]),
    act("Private", "New private window", "n", ["cmd", "shift"]),
    act("Find", "Find on page", "f", ["cmd"]),
    shot("9:16"),
    act("Zoom −", "Zoom out", "-", ["cmd"]),
    Tool.tools.config,
]
// Before Tools existed (older versions wrote this into menus.json).
private let browserMoreV1 = Array(browserMore.dropLast()) + [shot("1:1")]

private let finderMore: [ActionConfig] = [
    act("Window", "New window", "n", ["cmd"]),
    act("Info", "Get info", "i", ["cmd"]),
    act("Preview", "Quick Look", "space"),
    act("Hidden", "Show hidden files", ".", ["cmd", "shift"]),
    act("Copy path", "Copy path", "c", ["cmd", "option"]),
    shot("1:1"),
    act("Home", "Home folder", "h", ["cmd", "shift"]),
    act("Downloads", "Downloads", "l", ["cmd", "option"]),
]

private let terminalMore: [ActionConfig] = [
    act("Search", "Search history (Ctrl+R)", "r", ["ctrl"]),
    act("Complete", "Complete (Tab)", "tab"),
    act("Text +", "Bigger text", "=", ["cmd"]),
    act("Window", "New window", "n", ["cmd"]),
    act("Clear", "Clear screen (Cmd+K)", "k", ["cmd"]),
    shot("9:16"),
    act("Text −", "Smaller text", "-", ["cmd"]),
    shot("1:1"),
]

private let editorMore: [ActionConfig] = [
    act("Sidebar", "Toggle sidebar", "b", ["cmd"]),
    act("Comment", "Toggle comment", "/", ["cmd"]),
    act("Redo", "Redo", "z", ["cmd", "shift"]),
    act("Find all", "Find in files", "f", ["cmd", "shift"]),
    act("Go to line", "Go to line", "g", ["ctrl"]),
    shot("16:9"),
    act("Close tab", "Close tab", "w", ["cmd"]),
    shot("1:1"),
]

private let resolveMore: [ActionConfig] = [
    act("Mark in", "Mark in (I)", "i"),
    act("Mark out", "Mark out (O)", "o"),
    act("Play ▶▶", "Play forward (L)", "l"),
    act("Snap", "Toggle snapping (N)", "n"),
    act("Stop", "Stop (K)", "k"),
    shot("16:9"),
    act("◀◀ Play", "Play reverse (J)", "j"),
    act("Zoom fit", "Zoom to fit (Shift+Z)", "z", ["shift"]),
]

private let generalMore: [ActionConfig] = [
    act("New", "New", "n", ["cmd"]),
    act("Open", "Open", "o", ["cmd"]),
    act("Zoom +", "Zoom in", "=", ["cmd"]),
    act("Save", "Save", "s", ["cmd"]),
    act("Close", "Close window", "w", ["cmd"]),
    shot("9:16"),
    act("Zoom −", "Zoom out", "-", ["cmd"]),
    Tool.tools.config,
]
private let generalMoreV1 = Array(generalMore.dropLast()) + [shot("1:1")]

// The built-in menus, built once.
func defaultMenuConfig() -> MenuConfig { builtInMenus }
private let builtInMenus = makeBuiltInMenus(researched: true)
// The menus older versions wrote into menus.json, before the researched ones existed.
let legacyBuiltInApps = makeBuiltInMenus(researched: false).apps

private func makeBuiltInMenus(researched: Bool) -> MenuConfig {
    var apps: [String: AppConfig] = [
        "default": AppConfig(name: "Any other app", enabled: true, actions: generalMenu, more: researched ? generalMore : generalMoreV1),
        "com.apple.finder": AppConfig(name: "Finder", enabled: true, actions: finderMenu, more: finderMore),
        "com.blackmagic-design.DaVinciResolve": AppConfig(name: "DaVinci Resolve", enabled: true, actions: resolveMenu, more: resolveMore),
        "com.blackmagic-design.DaVinciResolveLite": AppConfig(name: "DaVinci Resolve", enabled: true, actions: resolveMenu, more: resolveMore),
    ]
    let browsers = [
        "com.apple.Safari": "Safari", "com.google.Chrome": "Chrome", "company.thebrowser.Browser": "Arc",
        "org.mozilla.firefox": "Firefox", "com.microsoft.edgemac": "Edge", "com.brave.Browser": "Brave",
        "com.ardia.browser": "Ardia",
    ]
    for (id, name) in browsers { apps[id] = AppConfig(name: name, enabled: true, actions: browserMenu, more: researched ? browserMore : browserMoreV1) }
    let terminals = [
        "com.apple.Terminal": "Terminal", "com.googlecode.iterm2": "iTerm2", "com.mitchellh.ghostty": "Ghostty",
        "dev.warp.Warp-Stable": "Warp", "net.kovidgoyal.kitty": "kitty",
    ]
    for (id, name) in terminals { apps[id] = AppConfig(name: name, enabled: true, actions: terminalMenu, more: terminalMore) }
    let editors = [
        "com.microsoft.VSCode": "VS Code", "com.todesktop.230313mzl4w4u92": "Cursor", "dev.zed.Zed": "Zed",
    ]
    for (id, name) in editors { apps[id] = AppConfig(name: name, enabled: true, actions: editorMenu, more: editorMore) }
    // Researched menus for popular apps (AppMenus.swift) replace the generic ones above where they overlap.
    if researched { for (id, app) in researchedMenus { apps[id] = app } }
    return MenuConfig(holdSeconds: 0.5, autoMenus: true, flick: true, apps: apps)
}

// MARK: - Store

final class MenuConfigStore {
    static let shared = MenuConfigStore()

    let url: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("HoldMenu/menus.json")
    }()

    private var cached: MenuConfig?
    private var cachedDate: Date?
    private(set) var loadFailed = false   // menus.json didn't parse: Settings won't overwrite it

    // Writes the whole config to menus.json (Settings → Menus). Applies on the next hold.
    func save(_ c: MenuConfig) {
        guard !loadFailed else { return }
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
            try encoder.encode(Self.ownEntries(c)).write(to: url, options: .atomic)
            cached = nil   // re-read (and the built-ins merged back in) on next use
        } catch {
            writeLog("[config] could not save menus.json: \(error.localizedDescription)")
        }
    }

    // Writes the built-in menus to menus.json if the file doesn't exist yet.
    func ensureFile() {
        guard !FileManager.default.fileExists(atPath: url.path) else { return }
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
            // Only settings and the user's own changes go in the file; built-in menus come from the app,
            // so they improve with each update.
            try encoder.encode(MenuConfig(holdSeconds: nil, autoMenus: nil, flick: nil, apps: [:])).write(to: url)
            writeLog("[config] created \(url.path)")
        } catch {
            writeLog("[config] could not create menus.json: \(error.localizedDescription)")
        }
    }

    // The current config, re-read only when the file has changed.
    func config() -> MenuConfig {
        ensureFile()
        let date = (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date
        if let c = cached, date == cachedDate { return c }
        var c: MenuConfig
        do {
            c = try JSONDecoder().decode(MenuConfig.self, from: Data(contentsOf: url))
            loadFailed = false
            // Older versions copied every built-in menu into the file, which froze them. Copies nobody
            // changed are taken out, so those apps get the current built-in menu.
            let own = Self.ownEntries(c)
            if own.apps.count != c.apps.count {
                writeLog("[config] \(c.apps.count - own.apps.count) unchanged built-in menus now follow app updates")
                save(own)
                c = own
            }
            // Apps added to the built-in list later still get their menu; entries in the file always win.
            for (id, app) in defaultMenuConfig().apps where c.apps[id] == nil {
                c.apps[id] = app
            }
            writeLog("[config] loaded menus for \(c.apps.count) apps")
        } catch {
            loadFailed = true
            writeLog("[config] menus.json has a mistake, using built-in menus until it's fixed: \(error)")
            c = defaultMenuConfig()
        }
        cached = c
        cachedDate = (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date ?? date
        return c
    }

    // The config without entries that are just a copy of a built-in menu (current or older).
    static func ownEntries(_ c: MenuConfig) -> MenuConfig {
        var out = c
        let builtIn = defaultMenuConfig().apps
        // Files saved before the outer ring existed have no "more": those match on the inner ring alone.
        func copies(_ app: AppConfig, _ b: AppConfig?) -> Bool {
            guard let b = b, app.enabled != false, app.actions == b.actions else { return false }
            return app.more == nil || app.more == b.more
        }
        out.apps = c.apps.filter { id, app in !copies(app, builtIn[id]) && !copies(app, legacyBuiltInApps[id]) }
        return out
    }

    // HoldMenu on or off in one app (menu bar → "Use in <app>", Settings → Menus).
    func isEnabled(_ bundleID: String) -> Bool { config().apps[bundleID]?.enabled != false }

    func setEnabled(_ on: Bool, for bundleID: String, name: String) {
        guard bundleID != "default", !loadFailed else { return }
        var c = config()
        if var app = c.apps[bundleID] {
            if !on, app == defaultMenuConfig().apps[bundleID] {
                c.apps[bundleID] = AppConfig(name: name, enabled: false, actions: nil, more: nil)
            } else if on && app.actions == nil && app.more == nil {
                c.apps.removeValue(forKey: bundleID)   // was only there to switch it off
            } else {
                app.enabled = on
                c.apps[bundleID] = app
            }
        } else if !on {
            c.apps[bundleID] = AppConfig(name: name, enabled: false, actions: nil, more: nil)
        }
        save(c)
        writeLog("[config] HoldMenu \(on ? "on" : "off") in \(name)")
    }

    var holdSeconds: TimeInterval {
        min(max(Prefs.holdSecondsOverride ?? config().holdSeconds ?? 0.5, 0.2), 2.0)
    }

    func appConfig(for bundleID: String?) -> AppConfig {
        let c = config()
        if let id = bundleID, let app = c.apps[id] { return app }
        return c.apps["default"] ?? AppConfig(name: "Any other app", enabled: true, actions: generalMenu)
    }

    var autoMenusOn: Bool { Prefs.autoMenusOverride ?? config().autoMenus ?? true }
    var flickOn: Bool { Prefs.flickOverride ?? config().flick ?? true }

    // The outer ring for an app. Menus saved before the outer ring existed have no "more" list:
    // they get the built-in one for that app, or the everyday one.
    func outerActions(for app: NSRunningApplication?) -> [MenuAction] {
        let id = app?.bundleIdentifier
        if !hasOwnMenu(id), autoMenusOn, let app = app, let auto = AutoMenus.shared.outerActions(for: app), !auto.isEmpty {
            return auto
        }
        return outerActions(forID: id)
    }

    func outerActions(forID id: String?) -> [MenuAction] {
        let builtIn = defaultMenuConfig().apps
        let list = appConfig(for: id).more
            ?? (id.flatMap { builtIn[$0]?.more })
            ?? config().apps["default"]?.more
            ?? generalMore
        return Self.resolve(list)
    }

    // True when menus.json (or the built-in list) has a menu just for this app.
    func hasOwnMenu(_ bundleID: String?) -> Bool {
        guard let id = bundleID else { return false }
        return config().apps[id]?.actions != nil
    }

    // The menu for an app: its own menu if it has one, else one built from its menu bar,
    // else the "default" menu.
    func actions(for app: NSRunningApplication?) -> [MenuAction] {
        let id = app?.bundleIdentifier
        if !hasOwnMenu(id), autoMenusOn, let app = app,
           let auto = AutoMenus.shared.actions(for: app), auto.count >= 2 {
            return auto
        }
        return actions(for: id)
    }

    // Turns an app's configured actions into ready-to-send ones (2 to 8, unknown keys skipped).
    func actions(for bundleID: String?) -> [MenuAction] {
        let list = appConfig(for: bundleID).actions ?? []
        var out = Self.resolve(list)
        if out.count < 2 {
            writeLog("[config] fewer than 2 usable actions, using the general menu")
            out = Self.resolve(generalMenu)
        }
        return out
    }

    static func resolve(_ list: [ActionConfig]) -> [MenuAction] {
        var out: [MenuAction] = []
        for a in list.prefix(8) {
            let k = a.key.lowercased()
            if let path = a.path, path.count >= 2 {
                let code = keyCodeTable[k]
                out.append(MenuAction(label: a.label, name: a.name, keyCode: code ?? 0, flags: eventFlags(a.modifiers),
                                      kind: .menuItem, menuPath: path, hasShortcut: code != nil, icon: a.icon))
                continue
            }
            if k.hasPrefix("tool:"), let t = Tool(rawValue: String(k.dropFirst(5))) {
                out.append(MenuAction(label: a.label, name: a.name, keyCode: 0, flags: [], kind: .tool, icon: a.icon ?? t.symbol, tool: t))
                continue
            }
            if k == screenshotKey || k.hasPrefix(screenshotKey + ":") {
                let ratio = k.hasPrefix(screenshotKey + ":") ? String(k.dropFirst(screenshotKey.count + 1)) : nil
                out.append(MenuAction(label: a.label, name: a.name, keyCode: 0, flags: [], kind: .screenshot, shotRatio: ratio, icon: a.icon))
                continue
            }
            guard let code = keyCodeTable[a.key.lowercased()] else {
                writeLog("[config] unknown key \"\(a.key)\" in \"\(a.name)\", skipped")
                continue
            }
            out.append(MenuAction(label: a.label, name: a.name, keyCode: code, flags: eventFlags(a.modifiers), icon: a.icon))
        }
        return out
    }
}

// The shortcut as Mac menus write it ("⌘⇧T"), shown under the action's name while you point at it.
extension MenuAction {
    private static let keyNames: [CGKeyCode: String] = {
        var t: [CGKeyCode: String] = [:]
        for (k, code) in keyCodeTable { t[code] = k.count == 1 ? k.uppercased() : k.uppercased() }
        let symbols: [String: String] = ["return": "↩", "tab": "⇥", "escape": "esc", "delete": "⌫", "forwarddelete": "⌦",
                                         "left": "←", "right": "→", "up": "↑", "down": "↓", "space": "Space",
                                         "home": "↖", "end": "↘", "pageup": "⇞", "pagedown": "⇟"]
        for (k, sym) in symbols { if let code = keyCodeTable[k] { t[code] = sym } }
        return t
    }()

    var shortcutText: String? {
        guard kind != .screenshot, kind != .tool, hasShortcut, let key = Self.keyNames[keyCode] else { return nil }
        var s = ""
        if flags.contains(.maskControl) { s += "⌃" }
        if flags.contains(.maskAlternate) { s += "⌥" }
        if flags.contains(.maskShift) { s += "⇧" }
        if flags.contains(.maskCommand) { s += "⌘" }
        return s + key
    }
}

// Dev helper (--check-menus): for every running app with a built-in menu, looks up each action's
// menu-bar path in the real app and prints which ones it can't find.
enum MenuCheck {
    static func run() {
        let builtIn = defaultMenuConfig().apps
        for app in NSWorkspace.shared.runningApplications where app.activationPolicy == .regular {
            guard let id = app.bundleIdentifier, let cfg = builtIn[id] else { continue }
            var found = 0, missing: [String] = [], greyed: [String] = []
            for a in (cfg.actions ?? []) + (cfg.more ?? []) {
                guard let path = a.path, path.count >= 2 else { continue }
                switch AutoMenus.isEnabled(path: path, pid: app.processIdentifier) {
                case nil: missing.append(path.joined(separator: " > "))
                case false?: found += 1; greyed.append(a.name)
                case true?: found += 1
                }
            }
            print("\(cfg.name ?? id): \(found) paths found" + (greyed.isEmpty ? "" : " (greyed now: \(greyed.joined(separator: ", ")))"))
            for m in missing { print("   NOT FOUND: \(m)") }
        }
        exit(0)
    }
}
