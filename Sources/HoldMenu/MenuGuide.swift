import AppKit
import SwiftUI

// "What's in this menu": every action in an app's menu, which way to slide for it, and its shortcut.
// Also the searchable list of every app HoldMenu has a ready-made menu for (Settings → Menus → All apps).

enum MenuGuide {
    static func show(for app: NSRunningApplication?, near point: NSPoint) {
        let app = app ?? NSWorkspace.shared.frontmostApplication
        let store = MenuConfigStore.shared
        let inner = store.actions(for: app)
        let outer = store.outerActions(for: app)
        let name = app?.localizedName ?? "This app"
        _ = ToolPanel.show(near: point, width: 400) { close in
            GuideCard(appName: name, icon: app?.icon, kind: kind(for: app?.bundleIdentifier),
                      inner: inner.map(GuideItem.init), outer: outer.map(GuideItem.init), close: close)
        }
    }

    static func snapView(bundleID: String) -> AnyView {
        let inner = MenuConfigStore.shared.actions(for: bundleID)
        let outer = MenuConfigStore.shared.outerActions(forID: bundleID)
        return AnyView(GuideCard(appName: MenuConfigStore.shared.appConfig(for: bundleID).name ?? bundleID, icon: MenusModel.icon(bundleID),
                                 kind: kind(for: bundleID), inner: inner.map(GuideItem.init), outer: outer.map(GuideItem.init), close: {}))
    }

    static func kind(for id: String?) -> String {
        guard let id = id else { return "" }
        if MenuConfigStore.ownEntries(MenuConfig(holdSeconds: nil, autoMenus: nil, flick: nil,
                                                 apps: [id: MenuConfigStore.shared.config().apps[id] ?? AppConfig()])).apps.isEmpty,
           defaultMenuConfig().apps[id] != nil { return "Made for this app by HoldMenu" }
        if MenuConfigStore.shared.hasOwnMenu(id) { return "Your own menu" }
        return MenuConfigStore.shared.autoMenusOn ? "Built from the app's menu bar" : "The everyday menu"
    }

    // Which way to slide for slice i of n (clockwise from the top).
    static func arrow(_ i: Int, of n: Int) -> String {
        let arrows = ["↑", "↗", "→", "↘", "↓", "↙", "←", "↖"]
        guard n > 0 else { return "•" }
        let deg = Double(i) * 360 / Double(n)
        return arrows[Int((deg / 45).rounded()) % 8]
    }
}


struct GuideItem: Identifiable {
    let id = UUID()
    let name: String
    let shortcut: String?
    let symbol: String?
    let note: String?
    init(_ a: MenuAction) {
        name = a.name
        shortcut = a.shortcutText
        symbol = MenuIcons.symbolName(for: a)
        note = a.kind == .tool ? a.tool?.help : a.kind == .screenshot ? "Drag out an area; it's saved to the Desktop and copied." : nil
    }
    init(_ c: ActionConfig) {
        let resolved = MenuConfigStore.resolve([c]).first
        name = c.name
        shortcut = resolved?.shortcutText
        symbol = resolved.flatMap { MenuIcons.symbolName(for: $0) }
        note = resolved?.kind == .tool ? resolved?.tool?.help : nil
    }
}

private struct GuideCard: View {
    let appName: String
    let icon: NSImage?
    let kind: String
    let inner: [GuideItem]
    let outer: [GuideItem]
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                if let icon = icon { Image(nsImage: icon).resizable().frame(width: 32, height: 32) }
                VStack(alignment: .leading, spacing: 2) {
                    Text("HoldMenu in \(appName)").font(.system(size: 14, weight: .semibold))
                    Text(kind).font(.system(size: 11.5)).foregroundStyle(.secondary)
                }
                Spacer()
                Button(action: close) {
                    Image(systemName: "xmark").font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary)
                        .frame(width: 22, height: 22).background(Color.primary.opacity(0.07), in: Circle())
                }.buttonStyle(.plain)
            }
            GuideList(title: "Slide a little", items: inner)
            if !outer.isEmpty { GuideList(title: "Slide further", items: outer) }
            Text(howToOpen).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }

    private var howToOpen: String {
        let key = Prefs.triggerKey.map { " or hold \($0.symbol)" } ?? ""
        return "Press and hold anywhere\(key), slide the way the arrow points, and let go. Change this menu in Settings → Menus."
    }
}

struct GuideList: View {
    let title: String
    let items: [GuideItem]
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
            ForEach(Array(items.enumerated()), id: \.element.id) { i, item in
                HStack(spacing: 8) {
                    Text(MenuGuide.arrow(i, of: items.count)).font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color(nsColor: Prefs.accent)).frame(width: 16)
                    Image(systemName: item.symbol ?? "circle").font(.system(size: 11)).foregroundStyle(.secondary).frame(width: 16)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(item.name).font(.system(size: 12.5))
                        if let note = item.note {
                            Text(note).font(.system(size: 10.5)).foregroundStyle(.secondary).lineLimit(2)
                        }
                    }
                    Spacer(minLength: 4)
                    if let s = item.shortcut {
                        Text(s).font(.system(size: 11, design: .monospaced)).foregroundStyle(.secondary)
                            .padding(.horizontal, 6).padding(.vertical, 1)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 4))
                    }
                }
                .padding(.vertical, 1)
            }
        }
    }
}

// MARK: - Every app with a ready-made menu

struct AppLibraryView: View {
    let done: () -> Void
    @State private var search = ""
    @State private var selected: String?

    private struct Entry: Identifiable { let id: String; let name: String; let ids: [String]; let app: AppConfig; let installed: Bool }

    private var entries: [Entry] {
        var byName: [String: Entry] = [:]
        for (id, app) in defaultMenuConfig().apps where id != "default" {
            let name = app.name ?? id
            let installed = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) != nil
            if let e = byName[name] {
                byName[name] = Entry(id: e.id, name: name, ids: e.ids + [id], app: e.app, installed: e.installed || installed)
            } else {
                byName[name] = Entry(id: name, name: name, ids: [id], app: app, installed: installed)
            }
        }
        return byName.values
            .filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search)
                || ($0.app.actions ?? []).contains { $0.name.localizedCaseInsensitiveContains(search) } }
            .sorted { ($0.installed ? 0 : 1, $0.name.lowercased()) < ($1.installed ? 0 : 1, $1.name.lowercased()) }
    }

    var body: some View {
        let list = entries
        let current = list.first { $0.id == selected } ?? list.first
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ready-made menus").font(.system(size: 15, weight: .semibold))
                    Text("\(list.count) apps. Apps you have come first. Search by app or action.")
                        .font(.system(size: 11.5)).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Done", action: done).keyboardShortcut(.defaultAction)
            }
            .padding(16)
            Divider()
            HStack(spacing: 0) {
                VStack(spacing: 8) {
                    TextField("Search", text: $search).textFieldStyle(.roundedBorder)
                    List(list, selection: $selected) { e in
                        HStack(spacing: 8) {
                            Image(nsImage: MenusModel.icon(e.ids[0])).resizable().frame(width: 18, height: 18)
                            Text(e.name).lineLimit(1)
                            Spacer()
                            if e.installed { Image(systemName: "checkmark.circle.fill").foregroundStyle(.green).font(.system(size: 10)) }
                        }
                        .tag(e.id)
                    }
                    .listStyle(.sidebar)
                }
                .frame(width: 210)
                .padding(10)
                Divider()
                ScrollView {
                    if let e = current {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(spacing: 10) {
                                Image(nsImage: MenusModel.icon(e.ids[0])).resizable().frame(width: 32, height: 32)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(e.name).font(.system(size: 14, weight: .semibold))
                                    Text(e.installed ? "Installed: ready to use" : "Not installed. The menu is ready when you get it.")
                                        .font(.system(size: 11.5)).foregroundStyle(.secondary)
                                }
                            }
                            GuideList(title: "Slide a little", items: (e.app.actions ?? []).map(GuideItem.init))
                            if let more = e.app.more, !more.isEmpty {
                                GuideList(title: "Slide further", items: more.map(GuideItem.init))
                            }
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
        }
        .frame(width: 640, height: 520)
    }
}
