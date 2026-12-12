import AppKit
import SwiftUI

// Settings → Menus: change any app's round menu without touching menus.json.
// Pick an app, then rename, reorder, remove or add actions on the inner and outer ring.
// Every change is saved straight away and applies on the next hold.

fileprivate struct EditRow: Identifiable, Equatable {
    let id = UUID()
    var a: ActionConfig

    static func == (l: EditRow, r: EditRow) -> Bool {
        l.id == r.id && l.a.name == r.a.name && l.a.key == r.a.key && l.a.modifiers == r.a.modifiers
            && l.a.path == r.a.path && l.a.icon == r.a.icon
    }
}

fileprivate struct AppChoice: Identifiable, Hashable {
    let id: String        // bundle ID, or "default"
    let name: String
    let custom: Bool      // has its own menu in menus.json (otherwise automatic)
}

fileprivate enum Ring: String, CaseIterable { case inner = "Inner ring", outer = "Outer ring" }

final class MenusModel: ObservableObject {
    @Published fileprivate var apps: [AppChoice] = []
    @Published fileprivate var selected = "default" { didSet { if oldValue != selected { load() } } }
    @Published fileprivate var inner: [EditRow] = []
    @Published fileprivate var outer: [EditRow] = []
    @Published fileprivate var ring: Ring = .inner
    @Published fileprivate var picked: UUID?
    @Published fileprivate var appMenus: [(menu: String, items: [AutoAction])] = []
    @Published fileprivate var isAutomatic = false
    @Published fileprivate var enabled = true
    private var loading = false

    init() {
        refreshApps()
        if let front = NSWorkspace.shared.runningApplications.first(where: {
            $0.activationPolicy == .regular && $0.bundleIdentifier != Bundle.main.bundleIdentifier && $0.isActive
        })?.bundleIdentifier, apps.contains(where: { $0.id == front }) {
            selected = front
        }
        load()
    }

    var store: MenuConfigStore { .shared }
    var cantSave: Bool { store.loadFailed }

    // Apps with their own menu (if installed), plus every running app, plus "Any other app".
    func refreshApps() {
        let c = store.config()
        var seen = Set<String>()
        var list: [AppChoice] = []
        for (id, app) in c.apps where id != "default" && (app.actions != nil || app.enabled == false) {
            guard NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) != nil else { continue }
            list.append(AppChoice(id: id, name: app.name ?? Self.appName(id), custom: app.actions != nil))
            seen.insert(id)
        }
        for r in NSWorkspace.shared.runningApplications where r.activationPolicy == .regular {
            guard let id = r.bundleIdentifier, !seen.contains(id), id != Bundle.main.bundleIdentifier else { continue }
            list.append(AppChoice(id: id, name: r.localizedName ?? id, custom: false))
            seen.insert(id)
        }
        list.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        apps = [AppChoice(id: "default", name: "Any other app", custom: true)] + list
    }

    static func appName(_ id: String) -> String {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)
            .map { FileManager.default.displayName(atPath: $0.path).replacingOccurrences(of: ".app", with: "") } ?? id
    }

    static func icon(_ id: String) -> NSImage {
        if id == "default" {
            return NSImage(systemSymbolName: "square.grid.2x2", accessibilityDescription: nil) ?? NSImage()
        }
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) else { return NSImage() }
        return NSWorkspace.shared.icon(forFile: url.path)
    }

    var selectedName: String { apps.first { $0.id == selected }?.name ?? Self.appName(selected) }

    func load() {
        loading = true
        defer { loading = false }
        picked = nil
        let c = store.config()
        enabled = store.isEnabled(selected)
        if let app = c.apps[selected], let acts = app.actions {
            isAutomatic = false
            inner = acts.prefix(8).map { EditRow(a: $0) }
            let more = app.more ?? defaultMenuConfig().apps[selected]?.more ?? c.apps["default"]?.more ?? []
            outer = more.prefix(8).map { EditRow(a: $0) }
        } else {
            // On an automatic menu: start from what HoldMenu built from the app's menu bar.
            isAutomatic = true
            let auto = AutoMenus.shared.saved(for: selected) ?? []
            let conv = auto.map { ActionConfig(label: $0.label, name: $0.name, key: $0.key ?? "",
                                               modifiers: $0.modifiers, icon: nil, path: $0.path) }
            if conv.isEmpty {
                let d = c.apps["default"]
                inner = (d?.actions ?? []).map { EditRow(a: $0) }
                outer = (d?.more ?? []).map { EditRow(a: $0) }
            } else {
                inner = conv.prefix(7).map { EditRow(a: $0) }
                    + [EditRow(a: ActionConfig(label: "Shot", name: "Screenshot", key: screenshotKey))]
                outer = conv.dropFirst(7).prefix(8).map { EditRow(a: $0) }
            }
        }
        loadAppMenus()
    }

    // Reads the app's menu bar in the background, for "Add from <app>'s menus".
    private func loadAppMenus() {
        appMenus = []
        let id = selected
        guard id != "default", AXIsProcessTrusted(),
              let app = NSRunningApplication.runningApplications(withBundleIdentifier: id).first else { return }
        let pid = app.processIdentifier
        DispatchQueue.global(qos: .userInitiated).async {
            let items = AutoMenus.allItems(pid: pid)
            DispatchQueue.main.async { if self.selected == id { self.appMenus = items } }
        }
    }

    var appIsRunning: Bool { !NSRunningApplication.runningApplications(withBundleIdentifier: selected).isEmpty }

    // Saves the current rows as this app's own menu.
    func save() {
        guard !loading, !cantSave else { return }
        var c = store.config()
        let inn = inner.map(\.a), out = outer.map(\.a)
        c.apps[selected] = AppConfig(name: selected == "default" ? "Any other app" : selectedName, enabled: c.apps[selected]?.enabled ?? true,
                                     actions: inn, more: out)
        store.save(c)
        if isAutomatic {
            isAutomatic = false
            refreshApps()
        }
    }

    func setEnabled(_ on: Bool) {
        guard selected != "default" else { return }
        store.setEnabled(on, for: selected, name: selectedName)
        enabled = store.isEnabled(selected)
        refreshApps()
    }

    var hasBuiltIn: Bool { defaultMenuConfig().apps[selected] != nil }
    // On the built-in menu, unchanged (it isn't in menus.json).
    var isBuiltIn: Bool {
        guard hasBuiltIn, !isAutomatic, let app = store.config().apps[selected] else { return false }
        return MenuConfigStore.ownEntries(MenuConfig(holdSeconds: nil, autoMenus: nil, flick: nil, apps: [selected: app])).apps.isEmpty
    }

    // Back to the built-in menu, or (for apps without one) back to the automatic menu.
    func restore() {
        guard !cantSave else { return }
        var c = store.config()
        let wasOff = c.apps[selected]?.enabled == false
        if var builtIn = defaultMenuConfig().apps[selected] {
            if wasOff { builtIn.enabled = false }
            c.apps[selected] = builtIn
        } else if wasOff {
            c.apps[selected] = AppConfig(name: selectedName, enabled: false, actions: nil, more: nil)
        } else {
            c.apps.removeValue(forKey: selected)
        }
        store.save(c)
        refreshApps()
        load()
    }

    fileprivate func rows(_ r: Ring) -> [EditRow] { r == .inner ? inner : outer }
    fileprivate func set(_ r: Ring, _ rows: [EditRow]) {
        if r == .inner { inner = rows } else { outer = rows }
        save()
    }

    func add(_ a: ActionConfig) {
        var list = rows(ring)
        guard list.count < 8 else { return }
        let row = EditRow(a: a)
        list.append(row)
        set(ring, list)
        picked = row.id
    }

    var full: Bool { rows(ring).count >= 8 }
}

struct MenusTab: View {
    @StateObject private var model = MenusModel()
    @State private var recording: UUID?
    @State private var confirmRestore = false
    @State private var showLibrary = false

    var body: some View {
        VStack(spacing: 0) {
            header
            Group {
            EditablePreview(inner: model.inner.map(\.a), outer: model.outer.map(\.a),
                            ring: model.ring, picked: pickedIndex, appID: model.selected, appName: model.selectedName)
                .frame(height: 200)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .padding(.horizontal, 20)

            Picker("", selection: $model.ring) {
                ForEach(Ring.allCases, id: \.self) { r in
                    Text("\(r.rawValue)  \(model.rows(r).count)/8").tag(r)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 20)
            .padding(.top, 12)

            list
            footer
            }
            .disabled(!model.enabled)
            .opacity(model.enabled ? 1 : 0.4)
        }
        .frame(width: 500, height: 620)
        .onChange(of: model.ring) { _ in model.picked = nil; recording = nil }
    }

    private var pickedIndex: Int? {
        guard let p = model.picked else { return nil }
        return model.rows(model.ring).firstIndex { $0.id == p }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Picker("App", selection: $model.selected) {
                    ForEach(model.apps) { app in
                        HStack {
                            Image(nsImage: MenusModel.icon(app.id))
                            Text(!MenuConfigStore.shared.isEnabled(app.id) ? "\(app.name) (off)"
                                 : app.custom ? app.name : "\(app.name) (automatic)")
                        }
                        .tag(app.id)
                    }
                }
                .labelsHidden()
                .fixedSize()
                Button("All apps…") { showLibrary = true }
                    .controlSize(.small)
                    .help("Browse every app HoldMenu has a ready-made menu for")
                    .sheet(isPresented: $showLibrary) { AppLibraryView { showLibrary = false } }
                Spacer()
                if model.selected != "default" {
                    Toggle(isOn: Binding(get: { model.enabled }, set: { model.setEnabled($0) })) { EmptyView() }
                        .toggleStyle(.switch)
                        .labelsHidden()
                        .disabled(model.cantSave)
                        .help("Use HoldMenu in \(model.selectedName)")
                }
            }
            Text(statusLine)
                .font(.caption)
                .foregroundStyle(model.cantSave ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 12)
        .confirmationDialog(model.hasBuiltIn ? "Restore the original menu for \(model.selectedName)?"
                                             : "Go back to the automatic menu for \(model.selectedName)?",
                            isPresented: $confirmRestore) {
            Button(model.hasBuiltIn ? "Restore" : "Use automatic", role: .destructive) { model.restore() }
        } message: {
            Text("Your changes to this app's menu will be lost.")
        }
    }

    private var statusLine: String {
        if model.cantSave { return "menus.json has a mistake, so changes can't be saved here. Fix or delete it (Troubleshooting → Edit menus…)." }
        if model.selected == "default" { return "Used in every app that has no menu of its own." }
        if !model.enabled { return "Off in \(model.selectedName): holding there works as normal. Turn it back on any time." }
        if model.isAutomatic { return "Built from \(model.selectedName)'s menu bar. Change anything to make it your own." }
        if model.isBuiltIn { return "Made for \(model.selectedName) and kept up to date with HoldMenu. Change anything to make it your own." }
        return "Your own menu. Changes are saved straight away and work on your next hold."
    }

    private var list: some View {
        let rows = model.rows(model.ring)
        return List(selection: $model.picked) {
            ForEach(rows) { row in
                ActionRowView(row: row, isRecording: recording == row.id,
                              onRename: { name in update(row.id) { $0.name = name; $0.label = AutoMenus.shortLabel(name) } },
                              onRecord: { recording = recording == row.id ? nil : row.id },
                              onShortcut: { key, mods in
                                  update(row.id) { $0.key = key; $0.modifiers = mods.isEmpty ? nil : mods; $0.path = nil }
                                  recording = nil
                              },
                              onCancel: { recording = nil },
                              onRemove: { model.set(model.ring, rows.filter { $0.id != row.id }) })
                    .tag(row.id)
            }
            .onMove { from, to in
                var r = rows
                r.move(fromOffsets: from, toOffset: to)
                model.set(model.ring, r)
            }
            if rows.isEmpty {
                Text(model.ring == .outer ? "Nothing on the outer ring yet. Slide further out to reach these."
                                          : "Add at least two actions.")
                    .font(.callout).foregroundStyle(.secondary)
            }
        }
        .listStyle(.inset(alternatesRowBackgrounds: false))
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    private var footer: some View {
        HStack {
            Menu {
                Button("Keyboard shortcut…") {
                    model.add(ActionConfig(label: "New", name: "New action", key: ""))
                    recording = model.picked
                }
                Button("Screenshot") { model.add(ActionConfig(label: "Shot", name: "Screenshot", key: screenshotKey)) }
                if !model.appMenus.isEmpty {
                    Divider()
                    Section("From \(model.selectedName)'s menus") {
                        ForEach(Array(model.appMenus.enumerated()), id: \.offset) { _, group in
                            Menu(group.menu) {
                                ForEach(Array(group.items.enumerated()), id: \.offset) { _, item in
                                    Button(item.path.dropFirst().map { AutoMenus.clean($0) }.joined(separator: " › ")
                                           + (item.key.map { "   " + shortcutText($0, item.modifiers ?? []) } ?? "")) {
                                        model.add(ActionConfig(label: item.label, name: item.name, key: item.key ?? "",
                                                               modifiers: item.modifiers, icon: nil, path: item.path))
                                    }
                                }
                            }
                        }
                    }
                } else if model.selected != "default" && !model.appIsRunning {
                    Divider()
                    Text("Open \(model.selectedName) to add from its menus")
                }
            } label: {
                Label("Add action", systemImage: "plus")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .disabled(model.full || model.cantSave)

            Spacer()
            Text(model.full ? "Ring full" : "Drag to reorder")
                .font(.caption).foregroundStyle(.tertiary)
            Spacer()
            Button(model.hasBuiltIn ? "Restore…" : "Use automatic…") { confirmRestore = true }
                .buttonStyle(.borderless)
                .controlSize(.small)
                .disabled(model.isAutomatic || model.isBuiltIn || model.cantSave)
                .help(model.hasBuiltIn ? "Put back HoldMenu's original menu for this app"
                                       : "Go back to the menu HoldMenu builds from this app's menu bar")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private func update(_ id: UUID, _ change: (inout ActionConfig) -> Void) {
        var rows = model.rows(model.ring)
        guard let i = rows.firstIndex(where: { $0.id == id }) else { return }
        change(&rows[i].a)
        model.set(model.ring, rows)
    }
}

// MARK: - One action

private struct ActionRowView: View {
    let row: EditRow
    let isRecording: Bool
    let onRename: (String) -> Void
    let onRecord: () -> Void
    let onShortcut: (String, [String]) -> Void
    let onCancel: () -> Void
    let onRemove: () -> Void
    @State private var name = ""

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .medium))
                .frame(width: 22)
                .foregroundStyle(.secondary)
            TextField("Name", text: $name, onCommit: { commit() })
                .textFieldStyle(.plain)
                .onAppear { name = row.a.name }
                .onChange(of: row.a.name) { name = $0 }
                .onDisappear { commit() }
            Spacer(minLength: 6)
            if row.a.key == screenshotKey || row.a.key.hasPrefix(screenshotKey + ":") {
                Badge(text: "Screenshot", dim: true)
            } else if isRecording {
                ShortcutRecorder(onShortcut: onShortcut, onCancel: onCancel)
                    .frame(width: 120, height: 22)
            } else {
                Button(action: onRecord) { Badge(text: shortcutLabel, dim: row.a.key.isEmpty) }
                    .buttonStyle(.plain)
                    .help(row.a.path.map { "Presses \($0.map { AutoMenus.clean($0) }.joined(separator: " › ")) in the menu bar. Click to use a shortcut instead." }
                          ?? "Click, then press the new shortcut")
            }
            Button(action: onRemove) {
                Image(systemName: "minus.circle.fill").foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Remove")
        }
        .padding(.vertical, 3)
    }

    private func commit() {
        let t = name.trimmingCharacters(in: .whitespaces)
        if !t.isEmpty, t != row.a.name { onRename(t) } else if t.isEmpty { name = row.a.name }
    }

    private var symbol: String {
        let resolved = MenuConfigStore.resolve([row.a]).first
            ?? MenuAction(label: row.a.label, name: row.a.name, keyCode: 0, flags: [])
        return MenuIcons.symbolName(for: resolved) ?? "circle.dashed"
    }

    private var shortcutLabel: String {
        if !row.a.key.isEmpty, keyCodeTable[row.a.key.lowercased()] != nil {
            return shortcutText(row.a.key, row.a.modifiers ?? [])
        }
        if let p = row.a.path, let last = p.last { return "Menu: " + AutoMenus.clean(last) }
        return "Set shortcut"
    }
}

private struct Badge: View {
    let text: String
    var dim = false
    var body: some View {
        Text(text)
            .font(.system(size: 11.5, weight: .medium, design: .rounded))
            .lineLimit(1)
            .foregroundStyle(dim ? .secondary : .primary)
            .padding(.horizontal, 8)
            .frame(minWidth: 58)
            .frame(height: 22)
            .frame(maxWidth: 150)
            .fixedSize()
            .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.primary.opacity(0.07)))
    }
}

// "⇧⌘]" from "]" and ["cmd", "shift"], in the order macOS shows them.
func shortcutText(_ key: String, _ mods: [String]) -> String {
    let m = Set(mods.map { $0.lowercased() })
    var s = ""
    if m.contains("ctrl") || m.contains("control") { s += "⌃" }
    if m.contains("option") || m.contains("alt") || m.contains("opt") { s += "⌥" }
    if m.contains("shift") { s += "⇧" }
    if m.contains("cmd") || m.contains("command") { s += "⌘" }
    let names: [String: String] = [
        "return": "↩", "tab": "⇥", "space": "Space", "delete": "⌫", "forwarddelete": "⌦", "escape": "⎋",
        "left": "←", "right": "→", "up": "↑", "down": "↓", "home": "↖", "end": "↘", "pageup": "⇞", "pagedown": "⇟",
    ]
    return s + (names[key.lowercased()] ?? key.uppercased())
}

// Click, then press keys: records one shortcut. Esc on its own cancels.
private struct ShortcutRecorder: NSViewRepresentable {
    let onShortcut: (String, [String]) -> Void
    let onCancel: () -> Void

    func makeNSView(context: Context) -> NSTextField {
        let f = NSTextField(labelWithString: "Type shortcut…")
        f.alignment = .center
        f.font = .systemFont(ofSize: 11.5, weight: .medium)
        f.textColor = Prefs.accent
        f.wantsLayer = true
        f.layer?.cornerRadius = 6
        f.layer?.borderWidth = 1.5
        f.layer?.borderColor = Prefs.accent.cgColor
        context.coordinator.start(onShortcut: onShortcut, onCancel: onCancel)
        return f
    }

    func updateNSView(_ v: NSTextField, context: Context) {}

    static func dismantleNSView(_ v: NSTextField, coordinator: Coordinator) { coordinator.stop() }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        private var monitor: Any?
        func start(onShortcut: @escaping (String, [String]) -> Void, onCancel: @escaping () -> Void) {
            monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown]) { [weak self] e in
                if e.type == .leftMouseDown { self?.stop(); DispatchQueue.main.async(execute: onCancel); return e }
                let f = e.modifierFlags.intersection(.deviceIndependentFlagsMask)
                var mods: [String] = []
                if f.contains(.command) { mods.append("cmd") }
                if f.contains(.shift) { mods.append("shift") }
                if f.contains(.option) { mods.append("option") }
                if f.contains(.control) { mods.append("ctrl") }
                if e.keyCode == 53, mods.isEmpty {
                    self?.stop(); DispatchQueue.main.async(execute: onCancel); return nil
                }
                guard let key = keyCodeTable.first(where: { $0.value == e.keyCode })?.key else { NSSound.beep(); return nil }
                self?.stop()
                DispatchQueue.main.async { onShortcut(key, mods) }
                return nil
            }
        }
        func stop() {
            if let m = monitor { NSEvent.removeMonitor(m) }
            monitor = nil
        }
        deinit { stop() }
    }
}

// MARK: - Preview

// The app's real round menu, with the picked row lit up (outer ring rows show the outer ring).
private struct EditablePreview: NSViewRepresentable {
    let inner: [ActionConfig]
    let outer: [ActionConfig]
    let ring: Ring
    let picked: Int?
    let appID: String
    let appName: String

    func makeNSView(context: Context) -> NSView {
        let v = NSView()
        v.wantsLayer = true
        return v
    }

    func updateNSView(_ host: NSView, context: Context) {
        let token = "\(inner.map(\.name))|\(outer.map(\.name))|\(inner.map(\.key))|\(outer.map(\.key))|\(ring)|\(picked ?? -1)|\(appID)|\(host.bounds.width)"
        guard context.coordinator.token != token else { return }
        let first = context.coordinator.token.isEmpty || !context.coordinator.token.hasSuffix("|\(appID)|\(host.bounds.width)")
        context.coordinator.token = token
        host.subviews.forEach { $0.removeFromSuperview() }
        host.appearance = Prefs.appearance
        let w = max(host.bounds.width, 460), h = max(host.bounds.height, 200)

        let backdrop = makeMenuBackdrop(size: NSSize(width: w, height: h))
        host.addSubview(backdrop)

        let innerActs = MenuConfigStore.resolve(inner)
        let outerActs = MenuConfigStore.resolve(outer)
        let showOuter = ring == .outer
        // Scale the menu down a little so the full outer ring fits the strip.
        let d = RoundMenuDrawView.fullDiameter
        let frame = NSRect(x: (w - d) / 2, y: (h - d) / 2, width: d, height: d)
        let icon = appID == "default" ? nil : NSWorkspace.shared.urlForApplication(withBundleIdentifier: appID)
            .map { NSWorkspace.shared.icon(forFile: $0.path) }
        let menu: RoundMenuDrawView
        if #available(macOS 26.0, *) {
            let gm = GlassMenuView(frame: frame)
            gm.actions = innerActs
            gm.outer = outerActs
            gm.appName = appName
            gm.appIcon = Prefs.showAppIcon ? icon : nil
            gm.build()
            menu = gm
        } else {
            menu = RoundMenuDrawView(frame: frame)
            menu.actions = innerActs
            menu.outer = outerActs
            menu.appName = appName
        }
        menu.outerReveal = showOuter ? 1 : 0
        if showOuter { menu.outerHighlighted = picked } else { menu.highlighted = picked }
        let shown = showOuter ? d : RoundMenuDrawView.diameter
        let k = min(1.15, (h - 16) / shown)
        let t = d / 2 * (1 - k)
        menu.wantsLayer = true
        menu.layer?.transform = CATransform3DScale(CATransform3DMakeTranslation(t, t, 0), k, k, 1)
        host.addSubview(menu)
        if first, Prefs.animate, #available(macOS 26.0, *), let gm = menu as? GlassMenuView { gm.bloomIcons() }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }
    final class Coordinator { var token = "" }
}
