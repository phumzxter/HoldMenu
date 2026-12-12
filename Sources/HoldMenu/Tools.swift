import AppKit
import SwiftUI
import Vision

// Tools: things HoldMenu does itself rather than pressing a key in the app.
// In menus.json a tool is the key "tool:<id>", e.g. {"label": "Colour", "name": "Pick a colour", "key": "tool:color"}.
// "tool:tools" opens the Tools ring on the same spot, with every tool in it.

enum Tool: String, CaseIterable {
    case tools, color, stack, ocr, appInfo = "appinfo", aiText = "aitext", aiImage = "aiimage", guide

    var name: String {
        switch self {
        case .tools: return "Tools"
        case .color: return "Pick a colour"
        case .stack: return "Website built with"
        case .ocr: return "Copy text from screen"
        case .appInfo: return "App built with"
        case .aiText: return "Did AI write this?"
        case .aiImage: return "Did AI make this photo?"
        case .guide: return "What's in this menu"
        }
    }
    var label: String {
        switch self {
        case .tools: return "Tools"
        case .color: return "Colour"
        case .stack: return "Stack"
        case .ocr: return "Text"
        case .appInfo: return "App info"
        case .aiText: return "AI text"
        case .aiImage: return "AI photo"
        case .guide: return "Guide"
        }
    }
    var symbol: String {
        switch self {
        case .tools: return "wrench.and.screwdriver"
        case .color: return "eyedropper"
        case .stack: return "square.stack.3d.up"
        case .ocr: return "text.viewfinder"
        case .appInfo: return "info.circle"
        case .aiText: return "text.magnifyingglass"
        case .aiImage: return "photo.badge.checkmark"
        case .guide: return "list.bullet.rectangle"
        }
    }
    // What it does, for Settings and the "what does this do" help.
    var help: String {
        switch self {
        case .tools: return "Opens a second ring with all of HoldMenu's tools."
        case .color: return "Pick any colour on the screen. Its hex is copied, with RGB, HSL, CSS and SwiftUI versions, and a contrast check."
        case .stack: return "In a browser: shows the frameworks, hosting, analytics and more that the website uses."
        case .ocr: return "Drag over any text on the screen, even in pictures and videos, and it's copied. Reads QR codes too."
        case .appInfo: return "Shows how the app under the pointer was made (SwiftUI, Electron, Flutter...), its version, chips and signature."
        case .aiText: return "Select some text, then check it for signs of AI writing. A hint, not proof."
        case .aiImage: return "Checks a photo for AI labels: Content Credentials, AI tags and generator settings."
        case .guide: return "Lists every action in this app's menu, where it is and its shortcut."
        }
    }
    var config: ActionConfig { ActionConfig(label: label, name: name, key: "tool:\(rawValue)", icon: symbol) }

    // The Tools ring, clockwise from the top.
    static let ring: [Tool] = [.color, .stack, .ocr, .appInfo, .aiText, .aiImage, .guide]
}

final class Tools {
    static let shared = Tools()

    // `app` is the app under the pointer when the menu opened; `point` is where (Cocoa coordinates).
    func run(_ tool: Tool, app: NSRunningApplication?, at point: NSPoint) {
        writeLog("[tools] \(tool.name) in \(app?.localizedName ?? "?")")
        switch tool {
        case .tools: break   // opened by GlobalHold
        case .color: ColorTool.pick(near: point)
        case .stack: StackTool.run(app: app, near: point)
        case .ocr: OCRTool.run(near: point)
        case .appInfo: AppInfoTool.run(app: app, near: point)
        case .aiText: AITextTool.run(app: app, near: point)
        case .aiImage: AIImageTool.run(app: app, at: point)
        case .guide: MenuGuide.show(for: app, near: point)
        }
    }
}

// MARK: - Result panel

// A small floating card near the pointer. Esc, the close button or clicking elsewhere closes it.
final class ToolPanel: NSPanel, NSWindowDelegate {
    private static var open: [ToolPanel] = []
    override var canBecomeKey: Bool { true }

    static func show<V: View>(near point: NSPoint, width: CGFloat = 360, @ViewBuilder content: (_ close: @escaping () -> Void) -> V) -> ToolPanel {
        open.forEach { $0.close() }
        let panel = ToolPanel(contentRect: NSRect(x: 0, y: 0, width: width, height: 200),
                              styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView],
                              backing: .buffered, defer: false)
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.appearance = Prefs.appearance
        panel.delegate = panel
        let host = NSHostingView(rootView: ToolCard(content: content { [weak panel] in panel?.close() }).frame(width: width))
        panel.contentView = host
        panel.setContentSize(host.fittingSize)
        panel.place(near: point)
        panel.alphaValue = 0
        panel.makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { $0.duration = 0.14; panel.animator().alphaValue = 1 }
        open.append(panel)
        return panel
    }

    // Grows to fit new content, keeping its top edge.
    func refit() {
        guard let host = contentView else { return }
        let size = host.fittingSize
        var f = frame
        f.origin.y += f.height - size.height
        f.size = size
        setFrame(f, display: true, animate: false)
        keepOnScreen()
    }

    private func place(near p: NSPoint) {
        let size = frame.size
        setFrameOrigin(NSPoint(x: p.x + 24, y: p.y - size.height / 2))
        keepOnScreen()
    }

    private func keepOnScreen() {
        guard let vf = (NSScreen.screens.first { NSMouseInRect(frame.origin, $0.frame, false) } ?? NSScreen.main)?.visibleFrame else { return }
        var o = frame.origin
        if o.x + frame.width > vf.maxX { o.x = vf.maxX - frame.width - 8 }
        o.x = max(o.x, vf.minX + 8)
        o.y = min(max(o.y, vf.minY + 8), vf.maxY - frame.height - 8)
        setFrameOrigin(o)
    }

    override func cancelOperation(_ sender: Any?) { close() }
    override func close() {
        Self.open.removeAll { $0 === self }
        super.close()
    }
    func windowDidResignKey(_ notification: Notification) {
        // Leave it up while a sheet or the colour loupe is in front; otherwise clicking away closes it.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            guard let self = self, !self.isKeyWindow, !self.keepOpen else { return }
            self.close()
        }
    }
    var keepOpen = false
}

struct ToolCard<Content: View>: View {
    let content: Content
    var body: some View {
        content
            .padding(16)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.primary.opacity(0.08)))
    }
}

// The header every tool card starts with.
struct ToolHeader: View {
    let symbol: String
    let title: String
    var subtitle: String?
    let close: () -> Void
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color(nsColor: Prefs.accent))
                .frame(width: 30, height: 30)
                .background(Color(nsColor: Prefs.accent).opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14, weight: .semibold))
                if let s = subtitle {
                    Text(s).font(.system(size: 11.5)).foregroundStyle(.secondary).lineLimit(2).textSelection(.enabled)
                }
            }
            Spacer(minLength: 4)
            Button(action: close) {
                Image(systemName: "xmark").font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary)
                    .frame(width: 22, height: 22).background(Color.primary.opacity(0.07), in: Circle())
            }
            .buttonStyle(.plain)
            .help("Close (Esc)")
        }
    }
}

// A "name   value  [copy]" row.
struct CopyRow: View {
    let name: String
    let value: String
    var mono = true
    @State private var copied = false
    var body: some View {
        HStack(spacing: 8) {
            Text(name).font(.system(size: 11.5)).foregroundStyle(.secondary).frame(width: 74, alignment: .leading)
            Text(value).font(mono ? .system(size: 12, design: .monospaced) : .system(size: 12))
                .lineLimit(1).truncationMode(.middle).textSelection(.enabled)
            Spacer(minLength: 4)
            Button {
                copyToClipboard(value)
                copied = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { copied = false }
            } label: {
                Image(systemName: copied ? "checkmark" : "doc.on.doc").font(.system(size: 11))
                    .foregroundStyle(copied ? Color.green : Color.secondary)
                    .frame(width: 22, height: 20)
            }
            .buttonStyle(.plain)
            .help("Copy")
        }
    }
}

func copyToClipboard(_ s: String) {
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(s, forType: .string)
}

// A pill: "Likely AI", "No labels found"...
struct VerdictBadge: View {
    let text: String
    let color: Color
    var body: some View {
        Text(text).font(.system(size: 12, weight: .semibold))
            .padding(.horizontal, 10).padding(.vertical, 4)
            .foregroundStyle(color)
            .background(color.opacity(0.15), in: Capsule())
    }
}

// MARK: - Colour picker

enum ColorTool {
    static func pick(near point: NSPoint) {
        NSApp.activate(ignoringOtherApps: true)
        NSColorSampler().show { color in
            guard let c = color?.usingColorSpace(.sRGB) else { return }
            let hex = c.cssHex
            copyToClipboard(hex)
            remember(hex)
            Prefs.tick(.levelChange)
            let p = NSEvent.mouseLocation
            _ = ToolPanel.show(near: p, width: 380) { close in ColorCard(color: c, close: close) }
            writeLog("[tools] picked \(hex) (copied)")
        }
    }

    static var history: [String] { UserDefaults.standard.stringArray(forKey: "colorHistory") ?? [] }
    static func remember(_ hex: String) {
        var h = history.filter { $0 != hex }
        h.insert(hex, at: 0)
        UserDefaults.standard.set(Array(h.prefix(10)), forKey: "colorHistory")
    }
}

extension NSColor {
    var cssHex: String { "#" + hexString }
    // WCAG relative luminance.
    var luminance: Double {
        guard let c = usingColorSpace(.sRGB) else { return 0 }
        func lin(_ v: CGFloat) -> Double { let v = Double(v); return v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * lin(c.redComponent) + 0.7152 * lin(c.greenComponent) + 0.0722 * lin(c.blueComponent)
    }
    func contrast(with o: NSColor) -> Double {
        let a = luminance, b = o.luminance
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }
}

struct ColorCard: View {
    @State var color: NSColor
    let close: () -> Void
    @State private var other: NSColor?

    var body: some View {
        let c = color.usingColorSpace(.sRGB) ?? color
        let r = Int(round(c.redComponent * 255)), g = Int(round(c.greenComponent * 255)), b = Int(round(c.blueComponent * 255))
        var h: CGFloat = 0, s: CGFloat = 0, br: CGFloat = 0, a: CGFloat = 0
        c.getHue(&h, saturation: &s, brightness: &br, alpha: &a)
        let (hh, ss, ll) = hsl(c)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(nsColor: c))
                    .frame(width: 52, height: 52)
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.primary.opacity(0.15)))
                VStack(alignment: .leading, spacing: 3) {
                    Text(c.cssHex).font(.system(size: 20, weight: .semibold, design: .monospaced)).textSelection(.enabled)
                    Text("Copied to the clipboard").font(.system(size: 11)).foregroundStyle(.secondary)
                }
                Spacer()
                Button(action: close) {
                    Image(systemName: "xmark").font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary)
                        .frame(width: 22, height: 22).background(Color.primary.opacity(0.07), in: Circle())
                }.buttonStyle(.plain)
            }
            VStack(spacing: 6) {
                CopyRow(name: "HEX", value: c.cssHex)
                CopyRow(name: "RGB", value: "rgb(\(r), \(g), \(b))")
                CopyRow(name: "HSL", value: "hsl(\(Int(round(hh))), \(Int(round(ss * 100)))%, \(Int(round(ll * 100)))%)")
                CopyRow(name: "SwiftUI", value: String(format: "Color(red: %.3f, green: %.3f, blue: %.3f)", c.redComponent, c.greenComponent, c.blueComponent))
                CopyRow(name: "UIKit", value: String(format: "UIColor(red: %.3f, green: %.3f, blue: %.3f, alpha: 1)", c.redComponent, c.greenComponent, c.blueComponent))
                CopyRow(name: "Tailwind", value: "bg-[\(c.cssHex)]")
            }
            Divider()
            contrast(c)
            let recent = ColorTool.history.filter { $0 != c.cssHex }
            if !recent.isEmpty {
                HStack(spacing: 6) {
                    Text("Recent").font(.system(size: 11)).foregroundStyle(.secondary)
                    ForEach(recent.prefix(8), id: \.self) { hex in
                        Button { if let n = NSColor(hex: hex) { color = n; copyToClipboard(hex) } } label: {
                            Circle().fill(Color(nsColor: NSColor(hex: hex) ?? .gray)).frame(width: 18, height: 18)
                                .overlay(Circle().strokeBorder(Color.primary.opacity(0.15)))
                        }.buttonStyle(.plain).help(hex)
                    }
                }
            }
        }
    }

    // Contrast against white, black, or a second picked colour (WCAG 2).
    @ViewBuilder private func contrast(_ c: NSColor) -> some View {
        let against = other ?? (c.luminance > 0.18 ? NSColor.black : NSColor.white)
        let ratio = c.contrast(with: against)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Text("Aa").font(.system(size: 16, weight: .bold)).foregroundStyle(Color(nsColor: against))
                    .frame(width: 44, height: 30).background(Color(nsColor: c), in: RoundedRectangle(cornerRadius: 6))
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(format: "Contrast %.2f : 1", ratio)).font(.system(size: 12.5, weight: .semibold))
                    Text("with \(other == nil ? (c.luminance > 0.18 ? "black" : "white") : against.cssHex)")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
                Spacer()
                Button(other == nil ? "Compare…" : "Change…") {
                    NSColorSampler().show { picked in if let p = picked?.usingColorSpace(.sRGB) { other = p } }
                }
                .controlSize(.small)
                .help("Pick a second colour to check text contrast")
            }
            HStack(spacing: 6) {
                VerdictBadge(text: "AA \(ratio >= 4.5 ? "✓" : "✗")", color: ratio >= 4.5 ? .green : .orange)
                VerdictBadge(text: "AAA \(ratio >= 7 ? "✓" : "✗")", color: ratio >= 7 ? .green : .orange)
                VerdictBadge(text: "Large text \(ratio >= 3 ? "✓" : "✗")", color: ratio >= 3 ? .green : .orange)
            }
        }
    }

    private func hsl(_ c: NSColor) -> (Double, Double, Double) {
        let r = Double(c.redComponent), g = Double(c.greenComponent), b = Double(c.blueComponent)
        let mx = max(r, g, b), mn = min(r, g, b), l = (mx + mn) / 2
        guard mx != mn else { return (0, 0, l) }
        let d = mx - mn
        let s = l > 0.5 ? d / (2 - mx - mn) : d / (mx + mn)
        var h: Double
        if mx == r { h = (g - b) / d + (g < b ? 6 : 0) } else if mx == g { h = (b - r) / d + 2 } else { h = (r - g) / d + 4 }
        h *= 60
        return (h, s, l)
    }
}

// MARK: - Copy text from screen

enum OCRTool {
    static func run(near point: NSPoint) {
        Screenshotter.shared.begin(at: point, ratio: "Free") { image, rect in
            recognise(image) { text, codes in
                let all = (codes + (text.isEmpty ? [] : [text])).joined(separator: "\n\n")
                if !all.isEmpty { copyToClipboard(all) }
                Prefs.tick(.levelChange)
                _ = ToolPanel.show(near: NSPoint(x: rect.maxX, y: rect.midY), width: 380) { close in
                    OCRCard(text: text, codes: codes, close: close)
                }
            }
        }
    }

    static func recognise(_ image: CGImage, done: @escaping (String, [String]) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let textReq = VNRecognizeTextRequest()
            textReq.recognitionLevel = .accurate
            textReq.usesLanguageCorrection = true
            textReq.automaticallyDetectsLanguage = true
            let codeReq = VNDetectBarcodesRequest()
            try? VNImageRequestHandler(cgImage: image).perform([textReq, codeReq])
            let lines = (textReq.results ?? []).compactMap { $0.topCandidates(1).first?.string }
            let codes = (codeReq.results ?? []).compactMap { $0.payloadStringValue }
            DispatchQueue.main.async { done(lines.joined(separator: "\n"), codes) }
        }
    }
}

struct OCRCard: View {
    let text: String
    let codes: [String]
    let close: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ToolHeader(symbol: Tool.ocr.symbol, title: text.isEmpty && codes.isEmpty ? "No text found" : "Copied",
                       subtitle: text.isEmpty && codes.isEmpty ? "Try a bigger area, or text with more contrast."
                       : "\(text.split(separator: "\n").count) lines\(codes.isEmpty ? "" : ", \(codes.count) code\(codes.count == 1 ? "" : "s")")",
                       close: close)
            ForEach(codes, id: \.self) { code in
                HStack {
                    Image(systemName: "qrcode").foregroundStyle(.secondary)
                    Text(code).font(.system(size: 12, design: .monospaced)).lineLimit(2).textSelection(.enabled)
                    Spacer()
                    if let url = URL(string: code), url.scheme?.hasPrefix("http") == true {
                        Button("Open") { NSWorkspace.shared.open(url) }.controlSize(.small)
                    }
                }
            }
            if !text.isEmpty {
                ScrollView {
                    Text(text).font(.system(size: 12)).frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled)
                }
                .frame(maxHeight: 220)
                .padding(8)
                .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 8))
            }
        }
    }
}

// MARK: - Reading what's under the pointer

enum Peek {
    // Turns on the web page accessibility tree in Chromium and Electron apps (off until something asks).
    static func wakeAccessibility(_ pid: pid_t) {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetAttributeValue(app, "AXManualAccessibility" as CFString, kCFBooleanTrue)
        AXUIElementSetAttributeValue(app, "AXEnhancedUserInterface" as CFString, kCFBooleanTrue)
    }

    static func value(_ el: AXUIElement, _ name: String) -> AnyObject? {
        var v: AnyObject?
        return AXUIElementCopyAttributeValue(el, name as CFString, &v) == .success ? v : nil
    }

    // The address of the page in the app's front window: the web area's AXURL (Safari, Chrome, Arc, Edge...).
    static func pageURL(pid: pid_t) -> URL? {
        wakeAccessibility(pid)
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 1.0)
        guard let win = value(app, kAXFocusedWindowAttribute) ?? value(app, kAXMainWindowAttribute) else { return nil }
        var queue: [AXUIElement] = [win as! AXUIElement]
        var seen = 0
        while !queue.isEmpty, seen < 4000 {
            let el = queue.removeFirst()
            seen += 1
            if (value(el, kAXRoleAttribute) as? String) == "AXWebArea" {
                if let u = value(el, kAXURLAttribute) {
                    if let url = u as? URL, url.scheme?.hasPrefix("http") == true { return url }
                    if let s = u as? String, let url = URL(string: s), url.scheme?.hasPrefix("http") == true { return url }
                }
            }
            if let kids = value(el, kAXChildrenAttribute) as? [AXUIElement] { queue.append(contentsOf: kids) }
        }
        // Fall back to the address field's text.
        return nil
    }

    // The text selected in the app's focused field, if it says.
    static func selectedText(pid: pid_t) -> String? {
        wakeAccessibility(pid)
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 1.0)
        guard let focused = value(app, kAXFocusedUIElementAttribute) else { return nil }
        let s = value(focused as! AXUIElement, kAXSelectedTextAttribute) as? String
        return (s?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true) ? nil : s
    }

    // Copies the selection with ⌘C and reads it, putting the clipboard back afterwards.
    static func copySelection(done: @escaping (String?) -> Void) {
        let pb = NSPasteboard.general
        let saved = pb.pasteboardItems?.map { item -> NSPasteboardItem in
            let copy = NSPasteboardItem()
            for t in item.types { if let d = item.data(forType: t) { copy.setData(d, forType: t) } }
            return copy
        } ?? []
        let before = pb.changeCount
        postKey(8, flags: .maskCommand)   // C
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            let text = pb.changeCount != before ? pb.string(forType: .string) : nil
            if pb.changeCount != before {
                pb.clearContents()
                if !saved.isEmpty { pb.writeObjects(saved) }
            }
            done(text)
        }
    }

    // The accessibility element at a screen point (Cocoa coordinates).
    static func element(at p: NSPoint) -> AXUIElement? {
        let h = NSScreen.screens.first?.frame.height ?? 0
        var el: AXUIElement?
        let sys = AXUIElementCreateSystemWide()
        guard AXUIElementCopyElementAtPosition(sys, Float(p.x), Float(h - p.y), &el) == .success else { return nil }
        return el
    }
}

// MARK: - App built with

enum AppInfoTool {
    static func run(app: NSRunningApplication?, near point: NSPoint) {
        guard let app = app ?? NSWorkspace.shared.frontmostApplication, let url = app.bundleURL else { return }
        let panel = ToolPanel.show(near: point, width: 380) { close in AppInfoCard(app: app, url: url, close: close) }
        _ = panel
    }

    struct Info {
        var builtWith: [String] = []
        var uses: [String] = []
        var archs: [String] = []
        var team: String?
        var signer: String?
        var sandboxed = false
        var appStore = false
        var byApple = false
        var minOS: String?
        var sizeMB: Double?
    }

    static func inspect(_ url: URL) -> Info {
        var info = Info()
        let fm = FileManager.default
        let bundle = Bundle(url: url)
        let frameworks = (try? fm.contentsOfDirectory(atPath: url.appendingPathComponent("Contents/Frameworks").path)) ?? []
        let fw = Set(frameworks.map { ($0 as NSString).deletingPathExtension.lowercased() })
        var dylibs: [String] = []
        if let exe = bundle?.executableURL { (dylibs, info.archs) = MachO.read(exe) }
        // Many apps keep their code in their own frameworks (@rpath/X.framework/X): read those too.
        for lib in dylibs where lib.hasPrefix("@rpath/") || lib.hasPrefix("@executable_path/") {
            let name = lib.components(separatedBy: "/").last ?? ""
            for fwName in frameworks where (fwName as NSString).deletingPathExtension == name {
                let bin = url.appendingPathComponent("Contents/Frameworks/\(fwName)/\(name)")
                dylibs += MachO.read(bin).dylibs
            }
        }
        let libs = dylibs.map { $0.lowercased() }
        func links(_ s: String) -> Bool { libs.contains { $0.contains(s) } }

        if fw.contains("electron framework") {
            var v = ""
            if let p = Bundle(url: url.appendingPathComponent("Contents/Frameworks/Electron Framework.framework"))?
                .infoDictionary?["CFBundleVersion"] as? String { v = " \(p)" }
            info.builtWith.append("Electron\(v) (web: HTML, CSS, JavaScript)")
        }
        if fw.contains("chromium embedded framework") { info.builtWith.append("Chromium Embedded Framework (web)") }
        if fw.contains(where: { ["google chrome framework", "chromium framework", "microsoft edge framework",
                                 "brave browser framework", "opera framework", "vivaldi framework"].contains($0) }) {
            info.builtWith.append("Chromium (C++)")
        }
        // A renamed Chromium/Electron shell: a bundled framework versioned like Chrome (159.0.8154.59).
        if info.builtWith.isEmpty, frameworks.contains(where: { f in
            let d = Bundle(url: url.appendingPathComponent("Contents/Frameworks/\(f)"))?.infoDictionary
            guard let v = d?["CFBundleShortVersionString"] as? String else { return false }
            return v.range(of: #"^1[0-9]{2}\.0\.[0-9]{4}\.[0-9]+$"#, options: .regularExpression) != nil
        }) {
            info.builtWith.append("Chromium-based (web: HTML, CSS, JavaScript)")
        }
        // Started by a script: say what it runs.
        if dylibs.isEmpty, let exe = bundle?.executableURL, let head = try? FileHandle(forReadingFrom: exe).read(upToCount: 2),
           head == Data("#!".utf8) {
            let res = url.appendingPathComponent("Contents/Resources")
            let items = ((try? fm.contentsOfDirectory(atPath: res.path)) ?? []).map { $0.lowercased() }
            if items.contains(where: { $0.hasPrefix("python") || $0.hasSuffix(".py") }) { info.builtWith.append("Python") }
            else if items.contains(where: { $0.hasPrefix("node") || $0.hasSuffix(".js") }) { info.builtWith.append("Node.js") }
            info.builtWith.append("Started by a shell script")
        }
        if fw.contains("fluttermacos") { info.builtWith.append("Flutter (Dart)") }
        if fw.contains("qtcore") || links("qtcore") { info.builtWith.append("Qt (C++)") }
        if fw.contains("python") || links("libpython") { info.builtWith.append("Python") }
        if fw.contains("unityplayer") || frameworks.contains(where: { $0.lowercased().contains("unityplayer") }) { info.builtWith.append("Unity (game engine)") }
        if links("libcoreclr") || links("libmonosgen") || frameworks.contains(where: { $0.lowercased().contains("libcoreclr") }) { info.builtWith.append(".NET") }
        if links("libjli") || fm.fileExists(atPath: url.appendingPathComponent("Contents/runtime").path)
            || fm.fileExists(atPath: url.appendingPathComponent("Contents/PlugIns/jdk").path) { info.builtWith.append("Java / JVM") }
        if fw.contains("react") || fw.contains("hermes") { info.builtWith.append("React Native") }
        if fm.fileExists(atPath: url.appendingPathComponent("Wrapper").path) || fm.fileExists(atPath: url.appendingPathComponent("WrappedBundle").path) {
            info.builtWith.append("iPhone / iPad app running on the Mac")
        }
        if links("/system/iossupport/") { info.builtWith.append("Mac Catalyst (UIKit from iPad)") }
        // Web-view apps with a Rust or Go core: look for their names in the (small) executable.
        if info.builtWith.isEmpty, links("webkit.framework"), let exe = bundle?.executableURL,
           let sz = (try? exe.resourceValues(forKeys: [.fileSizeKey]))?.fileSize, sz < 80_000_000,
           let data = try? Data(contentsOf: exe, options: .alwaysMapped) {
            if data.range(of: Data("tauri".utf8)) != nil { info.builtWith.append("Tauri (Rust + web)") }
            else if data.range(of: Data("wailsapp".utf8)) != nil { info.builtWith.append("Wails (Go + web)") }
        }
        let native = info.builtWith.isEmpty
        if links("swiftui.framework") { info.builtWith.append("SwiftUI") }
        if links("appkit.framework") && native { info.builtWith.append("AppKit") }
        if links("libswiftcore") || links("swift") { if native { info.builtWith.append("Swift") } }
        else if native && !libs.isEmpty { info.builtWith.append("Objective-C / C") }
        if links("webkit.framework") && native { info.uses.append("WebKit (web views)") }

        if fw.contains("sparkle") { info.uses.append("Sparkle (updates)") }
        if fw.contains("squirrel") { info.uses.append("Squirrel (updates)") }
        if links("metal.framework") { info.uses.append("Metal") }
        if links("realitykit") || links("scenekit") { info.uses.append("3D (RealityKit / SceneKit)") }
        if links("coreml") { info.uses.append("Core ML") }
        if links("foundationmodels") { info.uses.append("Apple Intelligence (Foundation Models)") }
        if fw.contains(where: { $0.contains("sentry") }) { info.uses.append("Sentry (crash reports)") }
        if fw.contains(where: { $0.contains("firebase") }) { info.uses.append("Firebase") }

        info.appStore = fm.fileExists(atPath: url.appendingPathComponent("Contents/_MASReceipt").path)
        info.byApple = url.path.hasPrefix("/System/") || (bundle?.bundleIdentifier?.hasPrefix("com.apple.") ?? false)
        info.minOS = bundle?.infoDictionary?["LSMinimumSystemVersion"] as? String

        var code: SecStaticCode?
        if SecStaticCodeCreateWithPath(url as CFURL, [], &code) == errSecSuccess, let code = code {
            var dict: CFDictionary?
            let flags = SecCSFlags(rawValue: kSecCSSigningInformation)
            if SecCodeCopySigningInformation(code, flags, &dict) == errSecSuccess, let d = dict as? [String: Any] {
                info.team = d[kSecCodeInfoTeamIdentifier as String] as? String
                if let certs = d[kSecCodeInfoCertificates as String] as? [SecCertificate], let leaf = certs.first {
                    var name = SecCertificateCopySubjectSummary(leaf) as String? ?? ""
                    for p in ["Developer ID Application: ", "Apple Distribution: ", "Apple Development: ",
                              "3rd Party Mac Developer Application: ", "Mac Developer: "] where name.hasPrefix(p) {
                        name = String(name.dropFirst(p.count))
                    }
                    if name.hasPrefix("Software Signing") || name.hasPrefix("Apple Mac OS Application Signing") { name = "Apple" }
                    info.signer = name.isEmpty ? nil : name
                }
                if let ent = d[kSecCodeInfoEntitlementsDict as String] as? [String: Any] {
                    info.sandboxed = ent["com.apple.security.app-sandbox"] as? Bool ?? false
                }
            }
        }
        return info
    }

    static func size(of url: URL) -> Double {
        var total: Int64 = 0
        if let e = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.totalFileAllocatedSizeKey]) {
            for case let f as URL in e {
                total += Int64((try? f.resourceValues(forKeys: [.totalFileAllocatedSizeKey]))?.totalFileAllocatedSize ?? 0)
            }
        }
        return Double(total) / 1_000_000
    }
}

private struct AppInfoCard: View {
    let app: NSRunningApplication
    let url: URL
    let close: () -> Void
    @State private var info: AppInfoTool.Info?
    @State private var size: Double?

    var body: some View {
        let b = Bundle(url: url)
        let version = b?.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let build = b?.infoDictionary?["CFBundleVersion"] as? String
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                Image(nsImage: app.icon ?? NSImage()).resizable().frame(width: 36, height: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(app.localizedName ?? url.lastPathComponent).font(.system(size: 14, weight: .semibold))
                    Text("Version \(version)\(build.map { $0 != version ? " (\($0))" : "" } ?? "")")
                        .font(.system(size: 11.5)).foregroundStyle(.secondary)
                }
                Spacer()
                Button(action: close) {
                    Image(systemName: "xmark").font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary)
                        .frame(width: 22, height: 22).background(Color.primary.opacity(0.07), in: Circle())
                }.buttonStyle(.plain)
            }
            if let info = info {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Built with").font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                    FlowChips(items: info.builtWith.isEmpty ? ["Couldn't tell"] : info.builtWith, strong: true)
                    if !info.uses.isEmpty {
                        Text("Also uses").font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary).padding(.top, 4)
                        FlowChips(items: info.uses, strong: false)
                    }
                }
                VStack(spacing: 6) {
                    CopyRow(name: "Bundle ID", value: app.bundleIdentifier ?? "?")
                    CopyRow(name: "Chips", value: info.archs.isEmpty ? "?" : (Set(info.archs).isSuperset(of: ["arm64", "x86_64"])
                        ? "Universal (Apple silicon + Intel)" : info.archs.contains("arm64") ? "Apple silicon" : "Intel only (runs in Rosetta)"), mono: false)
                    CopyRow(name: "Signed by", value: info.signer.map { s in s.contains("(") ? s : info.team.map { "\(s) (\($0))" } ?? s } ?? "Not signed", mono: false)
                    CopyRow(name: "From", value: info.byApple && !info.appStore ? "Apple (comes with macOS)" : info.appStore ? "Mac App Store" : "Downloaded from the web", mono: false)
                    CopyRow(name: "Sandboxed", value: info.sandboxed ? "Yes" : "No", mono: false)
                    if let m = info.minOS { CopyRow(name: "Needs", value: "macOS \(m) or later", mono: false) }
                    CopyRow(name: "Size", value: size.map { String(format: $0 >= 1000 ? "%.1f GB" : "%.0f MB", $0 >= 1000 ? $0 / 1000 : $0) } ?? "…", mono: false)
                    CopyRow(name: "Path", value: url.path)
                }
                HStack {
                    Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }.controlSize(.small)
                    Spacer()
                }
            } else {
                ProgressView().controlSize(.small).frame(maxWidth: .infinity)
            }
        }
        .onAppear {
            DispatchQueue.global(qos: .userInitiated).async {
                let i = AppInfoTool.inspect(url)
                DispatchQueue.main.async { info = i; refitPanels() }
                let s = AppInfoTool.size(of: url)
                DispatchQueue.main.async { size = s }
            }
        }
    }
}

func refitPanels() {
    DispatchQueue.main.async { NSApp.windows.compactMap { $0 as? ToolPanel }.forEach { $0.refit() } }
}

// Chips that wrap onto new lines.
struct FlowChips: View {
    let items: [String]
    let strong: Bool
    var body: some View {
        WrapLayout(spacing: 6) {
            ForEach(items, id: \.self) { item in
                Text(item).font(.system(size: 11.5, weight: strong ? .semibold : .regular))
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background((strong ? Color(nsColor: Prefs.accent).opacity(0.16) : Color.primary.opacity(0.07)), in: Capsule())
            }
        }
    }
}

struct WrapLayout: Layout {
    var spacing: CGFloat = 6
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? 340
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x + sz.width > w, x > 0 { x = 0; y += row + spacing; row = 0 }
            x += sz.width + spacing
            row = max(row, sz.height)
        }
        return CGSize(width: w, height: y + row)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, row: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x + sz.width > bounds.maxX, x > bounds.minX { x = bounds.minX; y += row + spacing; row = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(sz))
            x += sz.width + spacing
            row = max(row, sz.height)
        }
    }
}

// Reads the libraries an app's executable loads, and which chips it's built for.
enum MachO {
    static func read(_ url: URL) -> (dylibs: [String], archs: [String]) {
        guard let h = try? FileHandle(forReadingFrom: url) else { return ([], []) }
        defer { try? h.close() }
        guard let head = try? h.read(upToCount: 4096), head.count >= 8 else { return ([], []) }
        func be32(_ d: Data, _ o: Int) -> UInt32 { d.subdata(in: o..<o + 4).withUnsafeBytes { UInt32(bigEndian: $0.loadUnaligned(as: UInt32.self)) } }
        let magic = be32(head, 0)
        var slices: [(cpu: UInt32, offset: UInt64)] = []
        if magic == 0xCAFEBABE || magic == 0xCAFEBABF {
            let n = Int(be32(head, 4))
            let is64 = magic == 0xCAFEBABF
            let entry = is64 ? 32 : 20
            for i in 0..<min(n, 8) {
                let o = 8 + i * entry
                guard o + entry <= head.count else { break }
                let cpu = be32(head, o)
                let off: UInt64 = is64
                    ? head.subdata(in: o + 8..<o + 16).withUnsafeBytes { UInt64(bigEndian: $0.loadUnaligned(as: UInt64.self)) }
                    : UInt64(be32(head, o + 8))
                slices.append((cpu, off))
            }
        } else {
            slices = [(0, 0)]
        }
        var archs: [String] = []
        var dylibs: [String] = []
        for (i, s) in slices.enumerated() {
            try? h.seek(toOffset: s.offset)
            guard let hdr = try? h.read(upToCount: 32), hdr.count == 32 else { continue }
            let le: (Data, Int) -> UInt32 = { d, o in d.subdata(in: o..<o + 4).withUnsafeBytes { UInt32(littleEndian: $0.loadUnaligned(as: UInt32.self)) } }
            guard le(hdr, 0) == 0xFEEDFACF else { continue }
            let cpu = le(hdr, 4)
            archs.append(cpu == 0x0100000C ? "arm64" : cpu == 0x01000007 ? "x86_64" : "other")
            // Libraries from the first (or arm64) slice are enough.
            guard dylibs.isEmpty, (cpu == 0x0100000C || i == slices.count - 1) else { continue }
            let size = Int(le(hdr, 20))
            guard size < 4_000_000, let cmds = try? h.read(upToCount: size), cmds.count == size else { continue }
            var o = 0
            for _ in 0..<Int(le(hdr, 16)) {
                guard o + 8 <= cmds.count else { break }
                let cmd = le(cmds, o), len = Int(le(cmds, o + 4))
                guard len > 0, o + len <= cmds.count else { break }
                if cmd == 0xC || cmd == 0x80000018 || cmd == 0x8000001F {
                    let nameOff = Int(le(cmds, o + 8))
                    if nameOff < len {
                        let raw = cmds.subdata(in: o + nameOff..<o + len)
                        if let s = String(data: raw.prefix { $0 != 0 }, encoding: .utf8) { dylibs.append(s) }
                    }
                }
                o += len
            }
        }
        return (dylibs, archs)
    }
}

// Dev helpers: --inspect-app <path> prints what App info would say.
enum ToolsCLI {
    static func run(_ args: [String]) -> Bool {
        if let i = args.firstIndex(of: "--inspect-app"), i + 1 < args.count {
            for path in args[(i + 1)...] where !path.hasPrefix("--") {
                let info = AppInfoTool.inspect(URL(fileURLWithPath: path))
                print("\((path as NSString).lastPathComponent): built with \(info.builtWith) | uses \(info.uses) | \(info.archs) | team \(info.team ?? "-") | sandbox \(info.sandboxed) | store \(info.appStore)")
            }
            return true
        }
        if let i = args.firstIndex(of: "--ai-image"), i + 1 < args.count {
            for path in args[(i + 1)...] where !path.hasPrefix("--") {
                guard let d = FileManager.default.contents(atPath: path) else { print("\(path): can't read"); continue }
                let f = AIImageCheck.inspect(d, fromWeb: false)
                print("\((path as NSString).lastPathComponent): \(f.verdict.title) — \(f.summary)")
                for (k, v) in f.details { print("    \(k): \(v)") }
            }
            return true
        }
        if let i = args.firstIndex(of: "--ai-text"), i + 1 < args.count {
            for path in args[(i + 1)...] where !path.hasPrefix("--") {
                guard let t = try? String(contentsOfFile: path) else { continue }
                var r: AITextCheck.Result?
                DispatchQueue.global().async { r = AITextCheck.analyse(t); DispatchQueue.main.async { CFRunLoopStop(CFRunLoopGetMain()) } }
                CFRunLoopRun()
                print("\((path as NSString).lastPathComponent): \(r!.verdict.title)")
                for sig in r!.signals { print("    \(sig.towardsAI ? "+" : "-") \(sig.text)") }
            }
            return true
        }
        if let i = args.firstIndex(of: "--stack"), i + 1 < args.count {
            let urls = args[(i + 1)...].filter { !$0.hasPrefix("--") }.compactMap(URL.init(string:))
            let group = DispatchGroup()
            for u in urls {
                group.enter()
                StackTool.analyse(u) { r in
                    switch r {
                    case .success(let rep):
                        print("\(u.host ?? "?") [\(rep.status), \(rep.server ?? "-")]: " + rep.techs.map { "\($0.name)\($0.version.map { " " + $0 } ?? "")" }.joined(separator: ", "))
                    case .failure(let e): print("\(u): \(e.localizedDescription)")
                    }
                    group.leave()
                }
            }
            group.notify(queue: .main) { exit(0) }
            RunLoop.main.run()
        }
        return false
    }
}

// Dev helper (--tools-snap <dir>): renders each tool card to a PNG, in light and dark.
enum ToolsSnapshot {
    static func write<V: View>(_ view: V, width: CGFloat, to path: String, dark: Bool) {
        let host = NSHostingView(rootView: ToolCardSnap(content: view).frame(width: width).padding(20)
            .background(Color(nsColor: dark ? NSColor(white: 0.12, alpha: 1) : NSColor(white: 0.9, alpha: 1))))
        host.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        host.frame.size = host.fittingSize
        host.layoutSubtreeIfNeeded()
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return }
        host.cacheDisplay(in: host.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
        print("wrote \(path)")
    }

    static func run(into dir: String) {
        let c = NSColor(srgbRed: 1, green: 0.31, blue: 0.545, alpha: 1)
        ColorTool.remember("#3B82F6"); ColorTool.remember("#10B981")
        let me = NSRunningApplication.current
        let cards: [(String, CGFloat, AnyView)] = [
            ("color", 340, AnyView(ColorCard(color: c, close: {}))),
            ("ocr", 380, AnyView(OCRCard(text: "Hold. Slide. Done.\nA round menu for your Mac.", codes: ["https://example.com"], close: {}))),
            ("appinfo", 380, AnyView(AppInfoSnap(url: URL(fileURLWithPath: "/Applications/Claude.app")))),
            ("guide", 400, MenuGuide.snapView(bundleID: "com.apple.mail")),
        ]
        var extra: [(String, CGFloat, AnyView)] = []
        let env = ProcessInfo.processInfo.environment
        if let t = env["SNAP_AI_TEXT"], let s = try? String(contentsOfFile: t) { extra.append(("aitext", 380, AISnap.text(s))) }
        if let p = env["SNAP_AI_IMAGE"] { extra.append(("aiimage", 380, AISnap.image(p))) }
        if let u = env["SNAP_STACK"].flatMap(URL.init(string:)), let v = StackSnap.card(u) { extra.append(("stack", 400, v)) }
        let all = env["SNAP_ONLY_EXTRA"] != nil ? extra : cards + extra
        _ = me
        for (name, w, v) in all {
            write(v, width: w, to: "\(dir)/\(name)-dark.png", dark: true)
            write(v, width: w, to: "\(dir)/\(name)-light.png", dark: false)
        }
        exit(0)
    }
}

private struct ToolCardSnap<Content: View>: View {
    let content: Content
    var body: some View { ToolCard(content: content) }
}

// App info card with its data loaded up front (the real one loads in the background).
private struct AppInfoSnap: View {
    let url: URL
    var body: some View {
        let info = AppInfoTool.inspect(url)
        return VStack(alignment: .leading, spacing: 6) {
            Text(url.lastPathComponent).font(.system(size: 14, weight: .semibold))
            Text("Built with").font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
            FlowChips(items: info.builtWith, strong: true)
            FlowChips(items: info.uses, strong: false)
            CopyRow(name: "Signed by", value: info.signer ?? "-", mono: false)
        }
    }
}
