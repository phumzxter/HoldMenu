import AppKit

// Screenshot of an area, with an optional fixed shape (1:1, 16:9 ...).
// The screen dims, a row of shape buttons sits at the top, and you drag over the area you want.
// On release it's saved to the Desktop and copied to the clipboard. Esc, or a tap without dragging, cancels.
// Needs Screen Recording permission (System Settings → Privacy & Security → Screen Recording).

struct ShotRatio {
    let label: String
    let value: CGFloat?   // width / height; nil = any shape
}

let shotRatios: [ShotRatio] = [
    ShotRatio(label: "Free", value: nil),
    ShotRatio(label: "1:1", value: 1),
    ShotRatio(label: "4:3", value: 4.0 / 3.0),
    ShotRatio(label: "3:2", value: 3.0 / 2.0),
    ShotRatio(label: "16:9", value: 16.0 / 9.0),
    ShotRatio(label: "9:16", value: 9.0 / 16.0),
    ShotRatio(label: "4:5", value: 4.0 / 5.0),
]

// A borderless full-screen window that can take key presses (for Esc).
private final class ShotWindow: NSWindow {
    override var canBecomeKey: Bool { true }
}

private final class ShotView: NSView {
    var ratioIndex = 0 { didSet { needsDisplay = true } }
    var start: NSPoint?
    var selection: NSRect?
    var onDone: ((NSRect) -> Void)?
    var onCancel: (() -> Void)?

    private let chipW: CGFloat = 64, chipH: CGFloat = 36, chipGap: CGFloat = 8

    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    // The shape buttons, centred near the top of the screen (below the menu bar).
    func chipRect(_ i: Int) -> NSRect {
        let total = CGFloat(shotRatios.count) * chipW + CGFloat(shotRatios.count - 1) * chipGap
        let x0 = bounds.midX - total / 2
        return NSRect(x: x0 + CGFloat(i) * (chipW + chipGap), y: bounds.maxY - 60 - chipH, width: chipW, height: chipH)
    }

    override func draw(_ dirtyRect: NSRect) {
        // Dim everything except the selection.
        let dim = NSBezierPath(rect: bounds)
        if let s = selection { dim.append(NSBezierPath(rect: s)); dim.windingRule = .evenOdd }
        NSColor.black.withAlphaComponent(0.38).setFill()
        dim.fill()

        if let s = selection {
            NSColor.white.setStroke()
            let border = NSBezierPath(rect: s.insetBy(dx: -0.5, dy: -0.5))
            border.lineWidth = 1.5
            border.stroke()
            let label = "\(Int(s.width)) × \(Int(s.height))" as NSString
            let attrs: [NSAttributedString.Key: Any] = [.foregroundColor: NSColor.white,
                                                         .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold)]
            let size = label.size(withAttributes: attrs)
            let box = NSRect(x: s.maxX - size.width - 14, y: max(s.minY - size.height - 12, 4), width: size.width + 12, height: size.height + 6)
            NSColor.black.withAlphaComponent(0.7).setFill()
            NSBezierPath(roundedRect: box, xRadius: 6, yRadius: 6).fill()
            label.draw(at: NSPoint(x: box.minX + 6, y: box.minY + 3), withAttributes: attrs)
        }

        // Shape buttons.
        let barRect = chipRect(0).union(chipRect(shotRatios.count - 1)).insetBy(dx: -8, dy: -8)
        NSColor(calibratedWhite: 0.1, alpha: 0.9).setFill()
        NSBezierPath(roundedRect: barRect, xRadius: 14, yRadius: 14).fill()
        for (i, r) in shotRatios.enumerated() {
            let c = chipRect(i)
            (i == ratioIndex ? NSColor.systemBlue : NSColor(calibratedWhite: 0.25, alpha: 1)).setFill()
            NSBezierPath(roundedRect: c, xRadius: 9, yRadius: 9).fill()
            let attrs: [NSAttributedString.Key: Any] = [.foregroundColor: NSColor.white,
                                                         .font: NSFont.systemFont(ofSize: 13, weight: .semibold)]
            let t = r.label as NSString
            let ts = t.size(withAttributes: attrs)
            t.draw(at: NSPoint(x: c.midX - ts.width / 2, y: c.midY - ts.height / 2), withAttributes: attrs)
        }
        let hint = "Pick a shape, then drag over the area.  Esc cancels." as NSString
        let hAttrs: [NSAttributedString.Key: Any] = [.foregroundColor: NSColor.white.withAlphaComponent(0.85),
                                                      .font: NSFont.systemFont(ofSize: 12, weight: .medium)]
        let hs = hint.size(withAttributes: hAttrs)
        hint.draw(at: NSPoint(x: bounds.midX - hs.width / 2, y: barRect.minY - hs.height - 8), withAttributes: hAttrs)
    }

    override func mouseDown(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        if let i = shotRatios.indices.first(where: { chipRect($0).insetBy(dx: -4, dy: -4).contains(p) }) {
            ratioIndex = i
            UserDefaults.standard.set(i, forKey: "shotRatio")
            start = nil
            return
        }
        start = p
        selection = nil
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        guard let s = start else { return }
        var p = convert(event.locationInWindow, from: nil)
        p.x = min(max(p.x, bounds.minX), bounds.maxX)
        p.y = min(max(p.y, bounds.minY), bounds.maxY)
        var w = abs(p.x - s.x), h = abs(p.y - s.y)
        // Keep the chosen shape: shrink the longer side to match.
        if let r = shotRatios[ratioIndex].value, w > 0, h > 0 {
            if w / h > r { w = h * r } else { h = w / r }
        }
        let x = p.x >= s.x ? s.x : s.x - w
        let y = p.y >= s.y ? s.y : s.y - h
        selection = NSRect(x: x, y: y, width: w, height: h).integral
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        guard start != nil else { return }
        start = nil
        if let s = selection, s.width >= 8, s.height >= 8 {
            onDone?(s)
        } else {
            selection = nil
            needsDisplay = true
        }
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { onCancel?(); return }               // Esc
        if let n = Int(event.charactersIgnoringModifiers ?? ""), n >= 1, n <= shotRatios.count {
            ratioIndex = n - 1                                          // 1-7 pick a shape
            UserDefaults.standard.set(ratioIndex, forKey: "shotRatio")
            return
        }
        super.keyDown(with: event)
    }
}

final class Screenshotter {
    static let shared = Screenshotter()
    private var window: ShotWindow?
    private var thumb: NSPanel?
    private var previousApp: NSRunningApplication?
    // Set by tools (Copy text from screen): the picked area goes to them instead of a saved screenshot.
    private var onCapture: ((CGImage, NSRect) -> Void)?

    var isActive: Bool { window != nil }

    // Starts on the screen containing `point` (Cocoa coordinates), or the main screen.
    // `ratio` ("1:1", "9:16" ...) picks that shape up front; otherwise the last shape used.
    func begin(at point: NSPoint? = nil, ratio: String? = nil, capture handler: ((CGImage, NSRect) -> Void)? = nil) {
        guard window == nil else { return }
        onCapture = handler
        if !CGPreflightScreenCaptureAccess() {
            writeLog("[shot] asking for Screen Recording permission (needed to capture other apps' windows)")
            CGRequestScreenCaptureAccess()
        }
        let screen = point.flatMap { p in NSScreen.screens.first { NSMouseInRect(p, $0.frame, false) } }
            ?? NSScreen.main ?? NSScreen.screens[0]
        let w = ShotWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.level = .screenSaver
        w.isReleasedWhenClosed = false
        w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        w.setFrame(screen.frame, display: false)
        let v = ShotView(frame: NSRect(origin: .zero, size: screen.frame.size))
        if let r = ratio, let i = shotRatios.firstIndex(where: { $0.label.lowercased() == r.lowercased() }) {
            v.ratioIndex = i
        } else {
            v.ratioIndex = min(UserDefaults.standard.integer(forKey: "shotRatio"), shotRatios.count - 1)
        }
        v.onCancel = { [weak self] in self?.onCapture = nil; self?.finish(); writeLog("[shot] cancelled") }
        v.onDone = { [weak self, weak w, weak v] r in
            guard let self = self, let w = w, let v = v else { return }
            self.capture(viewRect: r, screenFrame: w.frame, ratio: shotRatios[v.ratioIndex].label)
        }
        w.contentView = v
        previousApp = NSWorkspace.shared.frontmostApplication
        NSCursor.crosshair.push()
        w.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        w.makeFirstResponder(v)
        window = w
        writeLog("[shot] pick a shape and drag (shape: \(shotRatios[v.ratioIndex].label))")
    }

    private func finish() {
        NSCursor.pop()
        window?.orderOut(nil)
        window = nil
        // Give focus back to the app you were in.
        if let app = previousApp, app.processIdentifier != ProcessInfo.processInfo.processIdentifier { app.activate() }
        previousApp = nil
    }

    private func capture(viewRect r: NSRect, screenFrame: NSRect, ratio: String) {
        finish()
        // Cocoa (bottom-left) to the top-left coordinates screencapture uses.
        let primaryH = NSScreen.screens.first?.frame.height ?? screenFrame.height
        let x = screenFrame.minX + r.minX
        let yTop = primaryH - (screenFrame.minY + r.maxY)
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
        let handler = onCapture
        onCapture = nil
        let url = handler != nil
            ? FileManager.default.temporaryDirectory.appendingPathComponent("holdmenu-capture-\(UUID().uuidString).png")
            : FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("HoldMenu Screenshot \(f.string(from: Date())).png")
        let screenRect = NSRect(x: screenFrame.minX + r.minX, y: screenFrame.minY + r.minY, width: r.width, height: r.height)

        // Wait for the dimmed overlay to leave the screen before capturing.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            p.arguments = ["-x", "-R\(Int(x)),\(Int(yTop)),\(Int(r.width)),\(Int(r.height))", url.path]
            p.terminationHandler = { proc in
                DispatchQueue.main.async {
                    guard proc.terminationStatus == 0, let image = NSImage(contentsOf: url) else {
                        writeLog("[shot] capture failed (status \(proc.terminationStatus)). Check Screen Recording permission.")
                        self.explainPermission()
                        return
                    }
                    if let handler = handler {
                        let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil)
                        try? FileManager.default.removeItem(at: url)
                        if let cg = cg { handler(cg, screenRect) }
                        return
                    }
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.writeObjects([image])
                    NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
                    writeLog("[shot] \(ratio) \(Int(r.width))×\(Int(r.height)) saved to \(url.path) and copied")
                    self.showThumbnail(image, url: url)
                }
            }
            do { try p.run() } catch { writeLog("[shot] could not run screencapture: \(error.localizedDescription)") }
        }
    }

    // Says why the screenshot didn't work, instead of failing silently.
    private func explainPermission() {
        let who = isInstalledApp ? "HoldMenu" : "the app you started HoldMenu from (for example Terminal)"
        let alert = NSAlert()
        alert.messageText = "Screenshot needs Screen Recording permission"
        alert.informativeText = "macOS blocked the screenshot. In System Settings → Privacy & Security → Screen Recording, turn on \(who). macOS may ask you to quit and reopen it; then take the screenshot again."
        alert.addButton(withTitle: "Open Screen Recording Settings")
        alert.addButton(withTitle: "Not now")
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn,
           let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }

    // A small preview in the bottom-right corner, like macOS's own. Click it to open the file.
    private func showThumbnail(_ image: NSImage, url: URL) {
        thumb?.orderOut(nil)
        guard let screen = NSScreen.main else { return }
        let maxSide: CGFloat = 180
        let scale = min(maxSide / max(image.size.width, 1), maxSide / max(image.size.height, 1), 1)
        let size = NSSize(width: max(image.size.width * scale, 60), height: max(image.size.height * scale, 40))
        let vf = screen.visibleFrame
        let frame = NSRect(x: vf.maxX - size.width - 20, y: vf.minY + 20, width: size.width, height: size.height)
        let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .popUpMenu
        panel.isReleasedWhenClosed = false
        panel.hasShadow = true
        panel.backgroundColor = .clear
        panel.isOpaque = false
        let button = NSButton(frame: NSRect(origin: .zero, size: size))
        button.image = image
        button.imageScaling = .scaleProportionallyUpOrDown
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.cornerRadius = 8
        button.layer?.masksToBounds = true
        button.layer?.borderWidth = 2
        button.layer?.borderColor = NSColor.white.cgColor
        button.target = ThumbTarget.shared
        button.action = #selector(ThumbTarget.open(_:))
        ThumbTarget.shared.url = url
        panel.contentView = button
        panel.orderFrontRegardless()
        thumb = panel
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self, weak panel] in
            guard let panel = panel, self?.thumb === panel else { return }
            NSAnimationContext.runAnimationGroup({ $0.duration = 0.3; panel.animator().alphaValue = 0 },
                                                 completionHandler: { panel.orderOut(nil) })
            self?.thumb = nil
        }
    }
}

private final class ThumbTarget: NSObject {
    static let shared = ThumbTarget()
    var url: URL?
    @objc func open(_ sender: Any?) {
        if let url = url { NSWorkspace.shared.open(url) }
    }
}
