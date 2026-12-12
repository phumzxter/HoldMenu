import AppKit
import ApplicationServices

// Automatic menus: for an app with no menu of its own in menus.json, HoldMenu reads the app's
// menu bar through the Accessibility API and picks its most useful commands.
//
// - Built in the background when an app comes to the front, so it's ready before you hold.
// - Saved to ~/Library/Application Support/HoldMenu/auto-menus.json the first time, and never
//   re-ordered after that: the same action stays in the same direction (muscle memory).
//   "Rebuild automatic menus" in the menu bar deletes the saved ones.
// - Running an action presses the real menu item, so commands without a shortcut work too.
//   If the item can't be found (its title changed), its shortcut is sent instead.

struct AutoAction: Codable {
    var label: String
    var name: String
    var path: [String]
    var key: String?           // keyCodeTable name, when the item has a shortcut we can type
    var modifiers: [String]?
}

struct AutoEntry: Codable {
    var name: String
    var built: Date
    var actions: [AutoAction]   // the first 7 are the inner ring, the rest (up to 8) the outer ring
    var hasOuter: Bool?         // false/missing: saved before the outer ring existed
}

final class AutoMenus {
    static let shared = AutoMenus()

    let url: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("HoldMenu/auto-menus.json")
    }()

    private var entries: [String: AutoEntry] = [:]   // main thread only
    private var building: Set<String> = []
    private var failedAt: [String: Date] = [:]
    private let queue = DispatchQueue(label: "HoldMenu.autoMenus", qos: .userInitiated)
    private var observer: NSObjectProtocol?

    private init() {
        if let data = try? Data(contentsOf: url) {
            let d = JSONDecoder()
            d.dateDecodingStrategy = .iso8601
            entries = (try? d.decode([String: AutoEntry].self, from: data)) ?? [:]
        }
    }

    // Builds menus for apps as they come to the front.
    func startWatching() {
        guard observer == nil else { return }
        observer = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            if let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication {
                self?.prepare(app)
            }
        }
        if let front = NSWorkspace.shared.frontmostApplication { prepare(front) }
    }

    // Starts building this app's menu in the background if it isn't saved yet.
    func prepare(_ app: NSRunningApplication) {
        guard let id = app.bundleIdentifier, entries[id]?.hasOuter != true, !building.contains(id),
              app.activationPolicy == .regular,
              !MenuConfigStore.shared.hasOwnMenu(id), MenuConfigStore.shared.autoMenusOn,
              !systemUIBundleIDs.contains(id), id != Bundle.main.bundleIdentifier,
              AXIsProcessTrusted() else { return }
        if let t = failedAt[id], Date().timeIntervalSince(t) < 60 { return }
        building.insert(id)
        let pid = app.processIdentifier
        let name = app.localizedName ?? id
        queue.async { [weak self] in
            let started = Date()
            let actions = Self.build(pid: pid)
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.building.remove(id)
                let ms = Int(Date().timeIntervalSince(started) * 1000)
                guard actions.count >= 2 else {
                    self.failedAt[id] = Date()
                    writeLog("[auto-menu] \(name): menu bar not readable yet (\(ms) ms), will try again later")
                    return
                }
                if let old = self.entries[id] {
                    // Saved before the outer ring: keep the inner ring exactly as it was, add an outer ring.
                    let inner = Array(old.actions.prefix(7))
                    let taken = Set(inner.map { $0.name })
                    let outer = actions.filter { !taken.contains($0.name) }.prefix(8)
                    self.entries[id] = AutoEntry(name: name, built: old.built, actions: inner + outer, hasOuter: true)
                    writeLog("[auto-menu] added an outer ring for \(name): " + outer.map { $0.name }.joined(separator: ", "))
                } else {
                    self.entries[id] = AutoEntry(name: name, built: Date(), actions: actions, hasOuter: true)
                    writeLog("[auto-menu] built for \(name) in \(ms) ms: " + actions.map { $0.name }.joined(separator: ", "))
                }
                self.save()
            }
        }
    }

    // The saved menu for an app, ready to run, plus Shot. Nil if it isn't built yet.
    func actions(for app: NSRunningApplication) -> [MenuAction]? {
        guard let id = app.bundleIdentifier else { return nil }
        guard let entry = entries[id] else {
            prepare(app)
            return nil
        }
        var out = entry.actions.prefix(7).map(Self.ready)
        out.append(MenuAction(label: "Shot", name: "Screenshot", keyCode: 0, flags: [], kind: .screenshot))
        return out
    }

    // The outer ring of the saved menu (may be empty).
    func outerActions(for app: NSRunningApplication) -> [MenuAction]? {
        guard let id = app.bundleIdentifier, let entry = entries[id] else { return nil }
        // The last outer slot is always Tools.
        return entry.actions.dropFirst(7).prefix(7).map(Self.ready) + MenuConfigStore.resolve([Tool.tools.config])
    }

    private static func ready(_ a: AutoAction) -> MenuAction {
        let code = a.key.flatMap { keyCodeTable[$0] }
        return MenuAction(label: a.label, name: a.name, keyCode: code ?? 0, flags: eventFlags(a.modifiers),
                          kind: .menuItem, menuPath: a.path, hasShortcut: code != nil)
    }

    // The saved automatic menu for an app (inner ring first), if one has been built.
    func saved(for bundleID: String) -> [AutoAction]? { entries[bundleID]?.actions }

    // Every command in an app's menu bar (one submenu deep), grouped by top menu, for Settings → Menus.
    static func allItems(pid: pid_t) -> [(menu: String, items: [AutoAction])] {
        let appEl = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(appEl, 1.0)
        guard let bar: AXUIElement = attr(appEl, kAXMenuBarAttribute) else { return [] }
        var out: [(menu: String, items: [AutoAction])] = []
        for (topIndex, top) in (attr(bar, kAXChildrenAttribute) as [AXUIElement]? ?? []).enumerated() {
            guard topIndex > 0, let topTitle: String = attr(top, kAXTitleAttribute), !topTitle.isEmpty,
                  !["help", "services"].contains(topTitle.lowercased()) else { continue }
            var items: [AutoAction] = []
            func walk(_ menu: AXUIElement, path: [String], depth: Int) {
                for item in (attr(menu, kAXChildrenAttribute) as [AXUIElement]? ?? []) {
                    guard let raw: String = attr(item, kAXTitleAttribute) else { continue }
                    let title = clean(raw)
                    if title.isEmpty { continue }
                    let sub: [AXUIElement] = attr(item, kAXChildrenAttribute) ?? []
                    if let submenu = sub.first {
                        if depth == 0 { walk(submenu, path: path + [raw], depth: 1) }
                        continue
                    }
                    let (key, mods) = shortcut(item)
                    items.append(AutoAction(label: shortLabel(title), name: String(title.prefix(28)), path: path + [raw],
                                            key: key, modifiers: mods.isEmpty ? nil : mods))
                }
            }
            for menu in (attr(top, kAXChildrenAttribute) as [AXUIElement]? ?? []) { walk(menu, path: [topTitle], depth: 0) }
            if !items.isEmpty { out.append((topTitle, items)) }
        }
        return out
    }

    func rebuildAll() {
        entries = [:]
        failedAt = [:]
        try? FileManager.default.removeItem(at: url)
        writeLog("[auto-menu] saved automatic menus cleared; they'll be rebuilt as apps come to the front")
        if let front = NSWorkspace.shared.frontmostApplication { prepare(front) }
    }

    private func save() {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let e = JSONEncoder()
            e.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
            e.dateEncodingStrategy = .iso8601
            try e.encode(entries).write(to: url)
        } catch {
            writeLog("[auto-menu] could not save: \(error.localizedDescription)")
        }
    }

    // MARK: - Reading the menu bar

    private struct Candidate {
        var title: String
        var path: [String]
        var key: String?
        var modifiers: [String]
        var score: Double
        var order: Int
    }

    // Top-level menus that rarely hold an app's useful commands.
    private static let skipMenus: Set<String> = ["help", "window", "services"]

    // Items never worth a slot (matched against the lowercased title).
    private static let skipWords = [
        "quit", "hide", "about", "services", "settings", "preferences", "print", "page setup",
        "minimize", "zoom", "bring all", "emoji", "dictation", "autofill", "full screen",
        "check for updates", "show all", "close window", "close all", "log out", "sign out",
        "customize toolbar", "show toolbar", "hide toolbar", "show sidebar", "hide sidebar",
        "show tab bar", "hide tab bar", "enter ", "exit ", "speech", "substitutions", "transformations",
        "spelling", "writing tools", "open recent", "revert to", "move to", "rename", "share",
        "show fonts", "show colors", "send feedback", "report", "keyboard shortcuts", "install",
    ]

    // Never put a command that throws things away one slide from your finger.
    private static let riskyWords = [
        "trash", "erase", "delete", "remove", "clear", "reset", "discard", "force", "restart",
        "shut down", "uninstall", "empty", "revert", "overwrite",
    ]

    // The everyday edit commands work in every app already; keep them for the general menu.
    private static let generic: Set<String> = [
        "cut", "copy", "paste", "select all", "delete", "paste and match style", "deselect all",
    ]

    // Commands that are good bets in most apps.
    private static let boosts: [(String, Double)] = [
        ("undo", 3), ("redo", 2.5), ("new", 2), ("save", 2), ("find", 2), ("export", 2),
        ("duplicate", 2), ("play", 2.5), ("split", 2), ("run", 2), ("build", 1.5), ("reload", 2),
        ("refresh", 2), ("back", 1.5), ("forward", 1.5), ("zoom in", 1.5), ("zoom out", 1.5),
        ("bold", 1.5), ("italic", 1), ("comment", 1.5), ("open", 1), ("search", 1.5), ("send", 1.5),
        ("reply", 1.5), ("add", 1), ("insert", 1), ("crop", 1.5), ("rotate", 1), ("render", 1.5),
        ("record", 1.5), ("mute", 1), ("next", 1), ("previous", 1), ("go to", 1), ("toggle", 0.5),
    ]

    static func build(pid: pid_t) -> [AutoAction] {
        let appEl = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(appEl, 1.0)
        guard let bar: AXUIElement = attr(appEl, kAXMenuBarAttribute) else { return [] }
        let tops: [AXUIElement] = attr(bar, kAXChildrenAttribute) ?? []
        var found: [Candidate] = []
        var order = 0
        for (topIndex, top) in tops.enumerated() {
            guard topIndex > 1,   // the Apple menu, then the app menu (About, Settings, Quit)
                  let topTitle: String = attr(top, kAXTitleAttribute), !topTitle.isEmpty,
                  !skipMenus.contains(topTitle.lowercased()) else { continue }
            let standard = ["file", "edit", "view", "format", "go", "history", "bookmarks"].contains(topTitle.lowercased())
            for menu in (attr(top, kAXChildrenAttribute) as [AXUIElement]? ?? []) {
                collect(menu, path: [topTitle], depth: 0, appSpecific: !standard, topIndex: topIndex,
                        order: &order, into: &found)
            }
        }
        // Best first; the same command can appear twice (in a menu and a submenu), keep one.
        found.sort { $0.score != $1.score ? $0.score > $1.score : $0.order < $1.order }
        var seenTitles = Set<String>()
        var seenLabels = Set<String>()
        var seenKeys = Set<String>()
        var firstWords: [String: Int] = [:]
        var picked: [Candidate] = []
        for c in found {
            let t = c.title.lowercased()
            let label = shortLabel(c.title).lowercased()
            let k = (c.key ?? "") + c.modifiers.joined()
            let first = t.split(separator: " ").first.map(String.init) ?? t
            // Skip repeats, and variants of a command already picked ("New Tab at End" after "New Tab").
            if seenTitles.contains(t) || seenLabels.contains(label) || (c.key != nil && seenKeys.contains(k)) { continue }
            if seenTitles.contains(where: { t.hasPrefix($0 + " ") }) { continue }
            if firstWords[first, default: 0] >= 2 { continue }   // at most two "New …" items
            seenTitles.insert(t)
            seenLabels.insert(label)
            firstWords[first, default: 0] += 1
            if c.key != nil { seenKeys.insert(k) }
            picked.append(c)
            if picked.count == 15 { break }
        }
        // The best 7 make the inner ring, the next 8 the outer ring. Within each ring, menu-bar order,
        // so related commands sit next to each other.
        let inner = picked.prefix(7).sorted { $0.order < $1.order }
        let outer = picked.dropFirst(7).sorted { $0.order < $1.order }
        return (inner + outer).map { c in
            AutoAction(label: shortLabel(c.title), name: String(c.title.prefix(28)), path: c.path,
                       key: c.key, modifiers: c.modifiers.isEmpty ? nil : c.modifiers)
        }
    }

    private static func collect(_ menu: AXUIElement, path: [String], depth: Int, appSpecific: Bool, topIndex: Int,
                                order: inout Int, into found: inout [Candidate]) {
        for item in (attr(menu, kAXChildrenAttribute) as [AXUIElement]? ?? []) {
            guard let raw: String = attr(item, kAXTitleAttribute) else { continue }
            let title = clean(raw)
            if title.isEmpty { continue }
            let lower = title.lowercased()
            if skipWords.contains(where: { lower.hasPrefix($0) }) { continue }
            if riskyWords.contains(where: { lower.contains($0) }) { continue }
            let sub: [AXUIElement] = attr(item, kAXChildrenAttribute) ?? []
            if let submenu = sub.first {
                if depth == 0 {
                    collect(submenu, path: path + [raw], depth: 1, appSpecific: appSpecific, topIndex: topIndex,
                            order: &order, into: &found)
                }
                continue
            }
            order += 1
            let (key, mods) = shortcut(item)
            var score = 0.0
            if key != nil { score += 3 }
            // Shortcuts with Option or Control, or three modifiers, are usually the variant of
            // a simpler command ("Reload Page From Origin").
            if mods.contains("option") || mods.contains("ctrl") { score -= 1.5 }
            if mods.count >= 3 { score -= 1 }
            if appSpecific { score += 1.5 }
            if depth > 0 { score -= 1 }
            score -= Double(topIndex) * 0.05
            if generic.contains(lower) { score -= 6 }
            for (word, boost) in boosts where lower == word || lower.hasPrefix(word + " ") {
                score += boost
                break
            }
            if (attr(item, kAXEnabledAttribute) as Bool?) == false { score -= 0.5 }   // greyed out right now
            found.append(Candidate(title: title, path: path + [raw], key: key, modifiers: mods, score: score, order: order))
        }
    }

    // "Undo Typing" -> "Undo", "Export…" -> "Export".
    static func clean(_ s: String) -> String {
        var t = s.replacingOccurrences(of: "…", with: "").replacingOccurrences(of: "...", with: "")
            .trimmingCharacters(in: .whitespaces)
        for verb in ["Undo", "Redo"] where t.hasPrefix(verb + " ") { t = verb }
        return t
    }

    // A label that fits on a button: at most two words of up to 10 letters (drawn on two lines).
    static func shortLabel(_ title: String) -> String {
        if title.count <= 10 { return title }
        let words = title.split(separator: " ").map(String.init)
        let filler: Set<String> = ["show", "toggle", "the", "a", "an", "to", "as", "and", "with", "from", "at",
                                   "by", "in", "of", "for", "on", "selection", "current", "all"]
        let useful = words.enumerated().filter { $0.offset == 0 && words.count == 1 || !filler.contains($0.element.lowercased()) }
            .map { $0.element }
        let ws = (useful.isEmpty ? words : useful).map { $0.count > 10 ? String($0.prefix(9)) + "…" : $0 }
        return ws.prefix(2).joined(separator: " ")
    }

    // The item's keyboard shortcut as a keyCodeTable name and modifiers, if it has one we can type.
    static func shortcut(_ item: AXUIElement) -> (String?, [String]) {
        let modsRaw: Int = attr(item, kAXMenuItemCmdModifiersAttribute) ?? 0
        var key: String?
        if let vk: Int = attr(item, kAXMenuItemCmdVirtualKeyAttribute),
           let name = keyCodeTable.first(where: { Int($0.value) == vk })?.key {
            key = name
        } else if let ch: String = attr(item, kAXMenuItemCmdCharAttribute), !ch.isEmpty {
            let c = ch.lowercased()
            if keyCodeTable[c] != nil { key = c }
            else if c == " " { key = "space" }
            else if ch == "\u{8}" || ch == "\u{7F}" { key = "delete" }
        }
        guard let k = key else { return (nil, []) }
        var mods: [String] = []
        if modsRaw & 8 == 0 { mods.append("cmd") }   // bit 3 set means "no Command"
        if modsRaw & 1 != 0 { mods.append("shift") }
        if modsRaw & 2 != 0 { mods.append("option") }
        if modsRaw & 4 != 0 { mods.append("ctrl") }
        return (k, mods)   // (macOS reports letters in uppercase whether or not Shift is part of it)
    }

    // MARK: - Pressing an item

    // Finds the item by its path and presses it. Titles that changed since the menu was built
    // ("Undo Typing" -> "Undo Paste") are matched by their first word.
    static func press(path: [String], pid: pid_t) -> Bool {
        guard let current = find(path: path, pid: pid) else { return false }
        if (attr(current, kAXEnabledAttribute) as Bool?) == false { return false }
        return AXUIElementPerformAction(current, kAXPressAction as CFString) == .success
    }

    // Whether a menu bar item can be used right now (greyed out = false). Nil if it can't be found.
    static func isEnabled(path: [String], pid: pid_t) -> Bool? {
        guard let item = find(path: path, pid: pid, timeout: 0.25) else { return nil }
        return attr(item, kAXEnabledAttribute) as Bool?
    }

    private static func find(path: [String], pid: pid_t, timeout: Float = 1.0) -> AXUIElement? {
        let appEl = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(appEl, timeout)
        guard path.count >= 2, let bar: AXUIElement = attr(appEl, kAXMenuBarAttribute) else { return nil }
        var current: AXUIElement = bar
        for (i, title) in path.enumerated() {
            var children: [AXUIElement] = attr(current, kAXChildrenAttribute) ?? []
            // Menus and submenus keep their items inside one AXMenu child.
            if i > 0, children.count == 1, (attr(children[0], kAXRoleAttribute) as String?) == kAXMenuRole {
                children = attr(children[0], kAXChildrenAttribute) ?? []
            }
            // Compared loosely: some apps put invisible direction marks in titles (WhatsApp), and "..." vs "…".
            let titles = children.map { menuMatchKey((attr($0, kAXTitleAttribute) as String?) ?? "") }
            let want = menuMatchKey(title)
            var idx = titles.firstIndex(of: want)
            if idx == nil, let word = want.split(separator: " ").first {
                idx = titles.firstIndex { $0.hasPrefix(String(word)) }
            }
            guard let j = idx else { return nil }
            current = children[j]
        }
        return current
    }
}

// Reads one Accessibility attribute as a Swift type.
private func attr<T>(_ el: AXUIElement, _ name: String) -> T? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(el, name as CFString, &value) == .success, let v = value else { return nil }
    if T.self == AXUIElement.self {
        guard CFGetTypeID(v) == AXUIElementGetTypeID() else { return nil }
        return (v as! AXUIElement) as? T
    }
    if T.self == [AXUIElement].self { return (v as? [AXUIElement]) as? T }
    if T.self == Int.self { return (v as? NSNumber)?.intValue as? T }
    if T.self == Bool.self { return (v as? NSNumber)?.boolValue as? T }
    return v as? T
}

// Menu titles compared loosely: invisible direction marks removed, "..." read as "…".
func menuMatchKey(_ s: String) -> String {
    s.unicodeScalars.filter { !["\u{200E}", "\u{200F}", "\u{202A}", "\u{202C}"].contains($0) }
        .map(String.init).joined()
        .replacingOccurrences(of: "...", with: "…")
        .trimmingCharacters(in: .whitespacesAndNewlines)
}
