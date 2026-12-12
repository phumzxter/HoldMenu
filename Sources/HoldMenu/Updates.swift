import AppKit
import SwiftUI

// Update check: once a day, asks GitHub for the number of the latest release. Nothing about you
// or what you do is sent; it's a plain request for public release info. Settings → General can
// switch it off. When a newer version exists, the menu bar menu shows "Update available".
final class Updates {
    static let shared = Updates()
    static let repo = "phumzxter/HoldMenu"
    static let autoKey = "checkForUpdates"

    struct Release { let version: String; let url: URL; let notes: String }

    private(set) var available: Release?
    private(set) var lastChecked: Date?
    private(set) var checking = false
    private var timer: Timer?
    var onChange: (() -> Void)?

    // The running version ("1.1"), or nil for a development build.
    static var currentVersion: String? {
        guard isInstalledApp else { return nil }
        return Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }

    static var autoCheck: Bool {
        get { UserDefaults.standard.object(forKey: autoKey) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: autoKey) }
    }

    func start() {
        guard Self.currentVersion != nil else { return }
        // A short wait after launch, then once a day.
        DispatchQueue.main.asyncAfter(deadline: .now() + 20) { [weak self] in
            if Self.autoCheck { self?.check() }
        }
        let t = Timer(timeInterval: 24 * 3600, repeats: true) { [weak self] _ in
            if Self.autoCheck { self?.check() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func check(done: ((String) -> Void)? = nil) {
        guard let current = Self.currentVersion ?? ProcessInfo.processInfo.environment["HOLDMENU_FAKE_VERSION"] else {
            done?("Development build: no update check.")
            return
        }
        guard !checking else { return }
        checking = true
        var req = URLRequest(url: URL(string: "https://api.github.com/repos/\(Self.repo)/releases/latest")!)
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        req.setValue("HoldMenu", forHTTPHeaderField: "User-Agent")
        req.timeoutInterval = 15
        req.cachePolicy = .reloadIgnoringLocalCacheData
        URLSession.shared.dataTask(with: req) { [weak self] data, _, error in
            let parsed = data.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.checking = false
                self.lastChecked = Date()
                guard let json = parsed, let tag = json["tag_name"] as? String,
                      let page = (json["html_url"] as? String).flatMap(URL.init(string:)) else {
                    writeLog("[updates] check failed: \(error?.localizedDescription ?? "no release info")")
                    done?("Couldn't check right now. Try again later.")
                    return
                }
                let latest = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
                if Self.isNewer(latest, than: current) {
                    self.available = Release(version: latest, url: page, notes: json["body"] as? String ?? "")
                    writeLog("[updates] HoldMenu \(latest) is available (this is \(current))")
                    done?("HoldMenu \(latest) is available.")
                } else {
                    self.available = nil
                    done?("You have the latest version (\(current)).")
                }
                self.onChange?()
            }
        }.resume()
    }

    // "1.10" > "1.9", "1.1" > "1.0.3", "1.1" == "1.1.0".
    static func isNewer(_ a: String, than b: String) -> Bool {
        let x = a.split(separator: ".").map { Int($0) ?? 0 }, y = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(x.count, y.count) {
            let p = i < x.count ? x[i] : 0, q = i < y.count ? y[i] : 0
            if p != q { return p > q }
        }
        return false
    }
}

// MARK: - What's new

// Shown once, the first time a new version runs after an update (not on a first install).
enum WhatsNew {
    static let lastRunKey = "lastRunVersion"

    static let notes: [String: [(symbol: String, title: String, text: String)]] = [
        "1.1": [
            ("keyboard", "No touchscreen? Hold right ⌥", "The menu opens at the pointer, with the actions for the app under it. Move towards one and let go."),
            ("wrench.and.screwdriver", "Tools", "Keep holding still for a colour picker, a website's tech stack, text from the screen and what an app is built with."),
            ("sparkle.magnifyingglass", "Did AI make this?", "Check a photo's AI labels or get hints about selected text, all on your Mac."),
            ("circle.hexagongrid", "A new round menu", "Liquid Glass, menus made for 59 popular apps, an outer ring and flick, and Settings for every app's actions."),
        ],
    ]

    // Call at launch, after the welcome check. Returns true if it showed the card.
    @discardableResult
    static func showIfUpdated() -> Bool {
        guard let current = Updates.currentVersion else { return false }
        let d = UserDefaults.standard
        let last = d.string(forKey: lastRunKey)
        d.set(current, forKey: lastRunKey)
        // No record of an earlier run means a first install (the welcome covers that), unless the
        // welcome was already shown before this key existed: then it's an update from 1.0.
        let updated = last.map { Updates.isNewer(current, than: $0) }
            ?? (d.bool(forKey: WelcomeWindowController.shownKey))
        guard updated, let items = notes[current] ?? notes[majorMinor(current)] else { return false }
        WhatsNewWindow.shared.show(version: current, items: items)
        return true
    }

    private static func majorMinor(_ v: String) -> String { v.split(separator: ".").prefix(2).joined(separator: ".") }
}

final class WhatsNewWindow {
    static let shared = WhatsNewWindow()
    private var window: NSWindow?

    func show(version: String, items: [(symbol: String, title: String, text: String)]) {
        let view = WhatsNewView(version: version, items: items) { [weak self] in self?.window?.close() }
        let w = NSWindow(contentViewController: NSHostingController(rootView: view))
        w.styleMask = [.titled, .closable, .fullSizeContentView]
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.isMovableByWindowBackground = true
        w.isReleasedWhenClosed = false
        w.center()
        window = w
        NSApp.activate(ignoringOtherApps: true)
        w.makeKeyAndOrderFront(nil)
    }
}

struct WhatsNewView: View {
    let version: String
    let items: [(symbol: String, title: String, text: String)]
    let close: () -> Void
    private var accent: Color { Color(nsColor: Prefs.accent) }

    var body: some View {
        VStack(spacing: 0) {
            LogoMark(accent: accent).frame(width: 40, height: 40).padding(.top, 30)
            Text("What's new in HoldMenu \(version)")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .padding(.top, 14)
            VStack(alignment: .leading, spacing: 16) {
                ForEach(items.indices, id: \.self) { i in
                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: items[i].symbol)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(accent)
                            .frame(width: 34, height: 34)
                            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.06)))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(items[i].title).font(.system(size: 13.5, weight: .semibold))
                            Text(items[i].text).font(.system(size: 12.5)).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .padding(.horizontal, 34)
            .padding(.top, 24)
            HStack(spacing: 10) {
                Button("Open Settings…") { close(); SettingsWindowController.shared.show() }
                    .controlSize(.large)
                Button("Continue", action: close)
                    .controlSize(.large)
                    .keyboardShortcut(.defaultAction)
                    .tint(accent)
                    .buttonStyle(.borderedProminent)
            }
            .padding(.top, 28)
            .padding(.bottom, 26)
        }
        .frame(width: 440)
    }
}
