import AppKit
import SwiftUI
import ServiceManagement

// The Settings window, opened from the menu bar icon (Settings…, ⌘,).
final class SettingsWindowController {
    static let shared = SettingsWindowController()
    private(set) var window: NSWindow?

    // A Mac-style preferences window: a toolbar of tabs with icons, the window named after the tab.
    func show() {
        if window == nil {
            let tabs = NSTabViewController()
            tabs.tabStyle = .toolbar
            // Each tab is as tall as it needs; the window glides between them.
            let pages: [(String, String, CGFloat, AnyView)] = [
                ("Appearance", "paintpalette", 548, AnyView(AppearanceTab())),
                ("Menus", "circle.grid.cross", 620, AnyView(MenusTab())),
                ("Behaviour", "hand.tap", 565, AnyView(BehaviourTab())),
                ("General", "gearshape", 620, AnyView(GeneralTab())),
            ]
            for (title, symbol, height, view) in pages {
                let host = NSHostingController(rootView: view.frame(width: 500, height: height))
                host.sizingOptions = []
                host.preferredContentSize = NSSize(width: 500, height: height)
                host.title = title
                let item = NSTabViewItem(viewController: host)
                item.label = title
                item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: title)
                tabs.addTabViewItem(item)
            }
            let w = NSWindow(contentViewController: tabs)
            w.styleMask = [.titled, .closable, .miniaturizable]
            w.toolbarStyle = .preference
            w.title = "Appearance"
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

struct SettingsView: View {
    var body: some View {
        TabView {
            AppearanceTab().tabItem { Label("Appearance", systemImage: "paintpalette") }
            MenusTab().tabItem { Label("Menus", systemImage: "circle.grid.cross") }
            BehaviourTab().tabItem { Label("Behaviour", systemImage: "hand.tap") }
            GeneralTab().tabItem { Label("General", systemImage: "gearshape") }
        }
        .frame(width: 500, height: 640)
    }
}

// MARK: - Appearance

private struct AppearanceTab: View {
    @AppStorage(Prefs.Key.accent) private var accent = Prefs.defaultAccent
    @AppStorage(Prefs.Key.iconMode) private var iconMode = "auto"
    @AppStorage(Prefs.Key.iconColor) private var iconHex = "FFFFFF"
    @AppStorage(Prefs.Key.theme) private var theme = "system"
    @AppStorage(Prefs.Key.glass) private var glass = "regular"
    @AppStorage(Prefs.Key.size) private var size = "standard"
    @AppStorage(Prefs.Key.showAppIcon) private var showAppIcon = true

    var body: some View {
        Form {
            Section {
                MenuPreview(token: [accent, iconMode, iconHex, theme, glass, size, "\(showAppIcon)"].joined(separator: "|"),
                            width: 468, height: 210)
                    .frame(maxWidth: .infinity)
                    .frame(height: 210)
                    .listRowInsets(EdgeInsets())
            }

            Section {
                LabeledContent("Accent colour") {
                    HStack(spacing: 7) {
                        ForEach(Prefs.accentPresets, id: \.hex) { p in
                            Swatch(hex: p.hex, selected: accent.uppercased() == p.hex) { accent = p.hex }
                                .help(p.name)
                        }
                        CustomSwatch(hex: $accent,
                                     selected: !Prefs.accentPresets.contains { $0.hex == accent.uppercased() })
                            .help("Any colour")
                    }
                }
                Picker("Icon colour", selection: $iconMode) {
                    Text("Automatic (follows light or dark)").tag("auto")
                    Text("Custom").tag("custom")
                }
                if iconMode == "custom" {
                    ColorPicker("Custom icon colour", selection: hexBinding($iconHex), supportsOpacity: false)
                }
            }

            Section {
                Picker("Mode", selection: $theme) {
                    Text("System").tag("system")
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
                .pickerStyle(.segmented)
                Picker("Glass", selection: $glass) {
                    Text("Frosted").tag("regular")
                    Text("Clear").tag("clear")
                }
                .pickerStyle(.segmented)
                Picker("Menu size", selection: $size) {
                    Text("Small").tag("small")
                    Text("Standard").tag("standard")
                    Text("Large").tag("large")
                }
                .pickerStyle(.segmented)
                Toggle("Show the app's icon in the middle", isOn: $showAppIcon)
            }
        }
        .formStyle(.grouped)
    }

    private func hexBinding(_ hex: Binding<String>) -> Binding<Color> {
        Binding(get: { Color(nsColor: NSColor(hex: hex.wrappedValue) ?? petalPink) },
                set: { hex.wrappedValue = NSColor($0).hexString })
    }
}

// A rainbow dot, the same size as the presets, that opens the system colour panel.
private struct CustomSwatch: View {
    @Binding var hex: String
    let selected: Bool
    var body: some View {
        Button {
            ColorPanelBridge.shared.open(start: NSColor(hex: hex) ?? .systemPink) { hex = $0.hexString }
        } label: {
            ZStack {
                Circle().fill(AngularGradient(colors: [.red, .orange, .yellow, .green, .cyan, .blue, .purple, .red],
                                              center: .center))
                if selected {
                    Circle().fill(Color(nsColor: NSColor(hex: hex) ?? .gray)).padding(4)
                }
            }
            .frame(width: 18, height: 18)
            .overlay(Circle().strokeBorder(.primary.opacity(selected ? 0.9 : 0), lineWidth: 2).padding(-3))
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }
}

final class ColorPanelBridge: NSObject {
    static let shared = ColorPanelBridge()
    private var onPick: ((NSColor) -> Void)?
    func open(start: NSColor, onPick: @escaping (NSColor) -> Void) {
        self.onPick = onPick
        let panel = NSColorPanel.shared
        panel.showsAlpha = false
        panel.color = start
        panel.setTarget(self)
        panel.setAction(#selector(changed(_:)))
        panel.orderFront(nil)
    }
    @objc private func changed(_ panel: NSColorPanel) { onPick?(panel.color) }
}

private struct Swatch: View {
    let hex: String
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Circle()
                .fill(Color(nsColor: NSColor(hex: hex) ?? .gray))
                .frame(width: 18, height: 18)
                .overlay(Circle().strokeBorder(.primary.opacity(selected ? 0.9 : 0), lineWidth: 2).padding(-3))
        }
        .buttonStyle(.plain)
    }
}

// A live round menu that redraws whenever a setting changes.
struct MenuPreview: NSViewRepresentable {
    let token: String
    var width: CGFloat = 468
    var height: CGFloat = 230

    func makeNSView(context: Context) -> NSView {
        let v = NSView()
        v.wantsLayer = true
        return v
    }

    func updateNSView(_ host: NSView, context: Context) {
        guard context.coordinator.token != token else { return }
        context.coordinator.token = token
        host.subviews.forEach { $0.removeFromSuperview() }
        host.appearance = Prefs.appearance

        let w = width, h = height
        let backdrop = makeMenuBackdrop(size: NSSize(width: w, height: h))
        host.addSubview(backdrop)

        let actions = MenuConfigStore.shared.actions(for: "com.apple.Safari")
        let d = RoundMenuDrawView.diameter + 20
        let frame = NSRect(x: (w - d) / 2, y: (h - d) / 2, width: d, height: d)
        let icon = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Safari")
            .map { NSWorkspace.shared.icon(forFile: $0.path) }
        if #available(macOS 26.0, *) {
            let menu = GlassMenuView(frame: frame)
            menu.actions = actions
            menu.appName = "Safari"
            menu.appIcon = Prefs.showAppIcon ? icon : nil
            menu.build()
            menu.highlighted = 0
            host.addSubview(menu)
            if Prefs.animate { menu.bloomIcons() }
        } else {
            let menu = RoundMenuDrawView(frame: frame)
            menu.actions = actions
            menu.appName = "Safari"
            menu.highlighted = 0
            host.addSubview(menu)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }
    final class Coordinator { var token = "" }
}

// MARK: - Behaviour

private struct BehaviourTab: View {
    @AppStorage(Prefs.Key.holdSeconds) private var hold = MenuConfigStore.shared.holdSeconds
    @AppStorage(Prefs.Key.flick) private var flick = MenuConfigStore.shared.flickOn
    @AppStorage(Prefs.Key.autoMenus) private var autoMenus = MenuConfigStore.shared.autoMenusOn
    @AppStorage(Prefs.Key.holdRing) private var holdRing = true
    @AppStorage(Prefs.Key.haptics) private var haptics = true
    @AppStorage(Prefs.Key.animations) private var animations = true
    @AppStorage(Prefs.Key.triggerKey) private var triggerKey = "rightOption"
    @AppStorage(Prefs.Key.holdForTools) private var holdForTools = true

    var body: some View {
        Form {
            Section("Keyboard") {
                Picker("Open the menu with", selection: $triggerKey) {
                    ForEach(["rightOption", "rightCommand", "rightControl", "rightShift"], id: \.self) { k in
                        Text(Prefs.triggerKeys[k]?.name ?? k).tag(k)
                    }
                    Divider()
                    Text("Keyboard off").tag("off")
                }
                Text(triggerKey == "off"
                     ? "Only a press and hold on the screen or trackpad opens the menu."
                     : "No touchscreen needed: hold \(Prefs.triggerKeys[triggerKey]?.symbol ?? "the key") on its own, and the menu opens where the pointer is, with that app's actions. Move the mouse towards one, then let go of the key or click. Typing with the key still works as normal.")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section("Hold") {
                LabeledContent("Hold time") {
                    HStack {
                        Slider(value: $hold, in: 0.25...1.0, step: 0.05)
                        Text(String(format: "%.2f s", hold)).monospacedDigit().frame(width: 52, alignment: .trailing)
                    }
                }
                Text("How long to press before the menu appears. Shorter is faster; longer avoids opening it by accident.")
                    .font(.caption).foregroundStyle(.secondary)
                Toggle("Show the hold ring while pressing", isOn: $holdRing)
            }
            Section("Picking") {
                Toggle("Flick to pick without waiting", isOn: $flick)
                Text("Hold, then slide quickly towards an action: it runs before the menu even draws.")
                    .font(.caption).foregroundStyle(.secondary)
                Toggle("Keep holding still for Tools", isOn: $holdForTools)
                Text("Once the menu is open, stay still for 2 seconds and it turns into the Tools ring: colour picker, website and app stack, text from screen, AI checks.")
                    .font(.caption).foregroundStyle(.secondary)
                Toggle("Build menus automatically for each app", isOn: $autoMenus)
                Text("Apps without a menu of their own get one made from their menu bar.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Feel") {
                Toggle("Haptic feedback", isOn: $haptics)
                Toggle("Animations", isOn: $animations)
                Text("Animations are always off when Reduce Motion is on in System Settings.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - General

private struct GeneralTab: View {
    @State private var on = GlobalHold.shared.isRunning
    @State private var login = SMAppService.mainApp.status == .enabled
    @State private var confirmReset = false
    @State private var autoUpdate = Updates.autoCheck
    @State private var checking = false
    @State private var updateStatus: String?
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private var app: AppDelegate? { NSApp.delegate as? AppDelegate }
    @State private var licence = License.shared.state
    @State private var deactivating = false
    @State private var licenceNote: String?

    private var licenceButtons: some View {
        LabeledContent {
            HStack(spacing: 8) {
                Button("Enter key…") { LicenseWindowController.shared.show() }
                Button("Buy for \(License.price)") { NSWorkspace.shared.open(License.buyURL) }
                    .buttonStyle(.borderedProminent)
                    .tint(Color(nsColor: Prefs.accent))
            }
        } label: {
            Text("Pay once, use on \(License.maxMacs) Macs").foregroundStyle(.secondary)
        }
    }

    var body: some View {
        Form {
            if License.enforced {
            Section("Licence") {
                switch licence {
                case .licensed(let key, let email):
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(Color(nsColor: Prefs.accent))
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Activated").font(.system(size: 13, weight: .semibold))
                            Text(email.isEmpty ? key : "\(email)  ·  \(key)")
                                .font(.system(size: 11.5)).foregroundStyle(.secondary).textSelection(.enabled)
                        }
                    }
                    LabeledContent("Moving to a new Mac?") {
                        Button(deactivating ? "Deactivating…" : "Deactivate this Mac") {
                            deactivating = true
                            License.shared.deactivate { r in
                                deactivating = false
                                if case .failure(let f) = r { licenceNote = f.message } else { licenceNote = nil }
                                licence = License.shared.state
                            }
                        }.disabled(deactivating)
                    }
                    Text(licenceNote ?? "Your key works on up to \(License.maxMacs) Macs. Deactivating frees this Mac's place.")
                        .font(.caption).foregroundStyle(.secondary)
                case .trial(let left):
                    VStack(alignment: .leading, spacing: 7) {
                        HStack {
                            Text("Free trial").font(.system(size: 13, weight: .semibold))
                            Spacer()
                            Text("\(License.describe(left)) left").foregroundStyle(.secondary)
                        }
                        ProgressView(value: 1 - left / License.trialLength)
                            .tint(Color(nsColor: Prefs.accent))
                    }
                    licenceButtons
                case .expired:
                    HStack(spacing: 10) {
                        Image(systemName: "hourglass")
                            .font(.system(size: 17))
                            .foregroundStyle(Color(nsColor: Prefs.accent))
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Your free trial has ended").font(.system(size: 13, weight: .semibold))
                            Text("Holds don't open the menu until HoldMenu is activated.")
                                .font(.system(size: 11.5)).foregroundStyle(.secondary)
                        }
                    }
                    licenceButtons
                }
            }
            }
            Section {
                Toggle("Hold menu on", isOn: Binding(get: { on }, set: { _ in
                    app?.menuToggle()
                    on = GlobalHold.shared.isRunning
                }))
                Toggle("Open at login", isOn: Binding(get: { login }, set: { want in
                    do {
                        if want { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                    } catch {
                        SMAppService.openSystemSettingsLoginItems()
                    }
                    login = SMAppService.mainApp.status == .enabled
                }))
            }
            Section("Menus") {
                LabeledContent("Menus file (advanced)") { Button("Open menus.json") { app?.editMenusTapped() } }
                LabeledContent("Automatic menus") { Button("Rebuild") { app?.rebuildAutoMenus() } }
            }
            Section("Updates") {
                Toggle("Check for updates automatically", isOn: Binding(get: { autoUpdate }, set: {
                    autoUpdate = $0
                    Updates.autoCheck = $0
                }))
                LabeledContent("HoldMenu \(Updates.currentVersion ?? "(development build)")") {
                    HStack(spacing: 8) {
                        if let r = Updates.shared.available {
                            Button("Get \(r.version)…") { NSWorkspace.shared.open(r.url) }
                        }
                        Button(checking ? "Checking…" : "Check now") {
                            checking = true
                            Updates.shared.check { result in
                                updateStatus = result
                                checking = false
                            }
                        }
                        .disabled(checking)
                    }
                }
                Text(updateStatus ?? "Once a day, HoldMenu asks GitHub for the latest version number. Nothing about you is sent.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Permissions") {
                LabeledContent("Accessibility (needed)") { Button("Open…") { app?.openAccessibilitySettings() } }
                LabeledContent("Screen Recording (screenshots)") { Button("Open…") { app?.openScreenRecordingSettings() } }
            }
            Section {
                LabeledContent("Log") { Button("Show log") { app?.showLog() } }
                LabeledContent("Settings") {
                    Button("Reset to defaults…") { confirmReset = true }
                }
            }
        }
        .formStyle(.grouped)
        .onReceive(tick) { _ in on = GlobalHold.shared.isRunning; licence = License.shared.state }
        .confirmationDialog("Reset all settings to their defaults?", isPresented: $confirmReset) {
            Button("Reset", role: .destructive) { Prefs.resetAll() }
        } message: {
            Text("Colours, look and behaviour go back to how they started. Your menus are kept.")
        }
    }
}

// Dev helper (--settings-snap <folder>): shows each tab in its own window and saves a picture of it.
enum SettingsSnapshot {
    static func run(into dir: String) {
        let tabs: [(String, AnyView)] = [("appearance", AnyView(AppearanceTab())),
                                         ("menus", AnyView(MenusTab())),
                                         ("behaviour", AnyView(BehaviourTab())),
                                         ("general", AnyView(GeneralTab()))]
        var windows: [NSWindow] = []
        for (i, (_, view)) in tabs.enumerated() {
            let w = NSWindow(contentViewController: NSHostingController(rootView: view.frame(width: 500, height: 620)))
            w.title = "HoldMenu Settings"
            w.styleMask = [.titled, .closable]
            w.setFrameOrigin(NSPoint(x: 80 + i * 30, y: 80 + i * 30))
            w.orderFrontRegardless()
            windows.append(w)
        }
        // The real window too, toolbar and all.
        SettingsWindowController.shared.show()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            if let w = SettingsWindowController.shared.window,
               let img = CGWindowListCreateImage(.null, .optionIncludingWindow, CGWindowID(w.windowNumber), [.boundsIgnoreFraming]) {
                try? NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])?
                    .write(to: URL(fileURLWithPath: dir + "/window.png"))
            }
            for (i, w) in windows.enumerated() {
                if let img = CGWindowListCreateImage(.null, .optionIncludingWindow, CGWindowID(w.windowNumber), [.boundsIgnoreFraming]) {
                    try? NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])?
                        .write(to: URL(fileURLWithPath: dir + "/" + tabs[i].0 + ".png"))
                }
            }
            exit(0)
        }
    }
}
