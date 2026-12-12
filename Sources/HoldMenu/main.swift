import AppKit
import ApplicationServices
import ServiceManagement

// Touch logger prototype.
// Logs every touch, mouse, scroll, and gesture event this app receives,
// plus (via a global monitor) events that go to OTHER apps.
// Output goes to the window, to stdout, and to ~/touch-log.txt.

// Installed as HoldMenu.app (by install.sh): runs in the menu bar with the hold menu on.
// Run with `swift run`: opens the test window, as before.
let isInstalledApp = Bundle.main.bundlePath.hasSuffix(".app")

let logPath: String = {
    guard isInstalledApp else { return NSHomeDirectory() + "/touch-log.txt" }
    let path = NSHomeDirectory() + "/Library/Logs/HoldMenu.log"
    // Start a fresh log when it gets big, so a menu bar app running for months doesn't fill the disk.
    if let size = (try? FileManager.default.attributesOfItem(atPath: path))?[.size] as? Int, size > 2_000_000 {
        try? FileManager.default.removeItem(atPath: path)
    }
    return path
}()
let timeFormatter: DateFormatter = {
    let f = DateFormatter()
    f.dateFormat = "HH:mm:ss.SSS"
    return f
}()

var logTextView: NSTextView?

func writeLog(_ line: String) {
    let stamped = "\(timeFormatter.string(from: Date())) \(line)"
    print(stamped)
    fflush(stdout)
    if let data = (stamped + "\n").data(using: .utf8) {
        if let handle = FileHandle(forWritingAtPath: logPath) {
            handle.seekToEndOfFile()
            handle.write(data)
            handle.closeFile()
        } else {
            FileManager.default.createFile(atPath: logPath, contents: data)
        }
    }
    DispatchQueue.main.async {
        guard let tv = logTextView else { return }
        tv.textStorage?.append(NSAttributedString(
            string: stamped + "\n",
            attributes: [.font: NSFont.monospacedSystemFont(ofSize: 11, weight: .regular),
                         .foregroundColor: NSColor.labelColor]))
        tv.scrollToEndOfDocument(nil)
    }
}

func describeTouches(_ event: NSEvent) -> String {
    let touches = event.allTouches()
    if touches.isEmpty { return "touches=0" }
    let parts = touches.map { t -> String in
        let kind = t.type == .direct ? "DIRECT" : "indirect"
        let pos = String(format: "(%.3f, %.3f)", t.normalizedPosition.x, t.normalizedPosition.y)
        return "id=\(String(describing: t.identity)) type=\(kind) phase=\(t.phase.rawValue) pos=\(pos) resting=\(t.isResting)"
    }
    return "touches=\(touches.count) " + parts.joined(separator: " | ")
}

func describeEvent(_ event: NSEvent) -> String {
    let type = event.type.rawValue
    var s = "type=\(type) location=\(String(format: "(%.0f, %.0f)", event.locationInWindow.x, event.locationInWindow.y))"
    s += " " + describeTouches(event)
    return s
}

var verboseMoves = false

// The touch box, so any part of the app can show a status line in it.
weak var touchView: TouchView?
func reportStatus(_ s: String) {
    touchView?.showStatus(s)
}

// Browsers we send shortcuts to, in fallback order.
let browserBundleIDs = ["com.apple.Safari", "com.google.Chrome"]
var lastBrowser: NSRunningApplication?

// The browser to send keys to: the one in front, else the last one used, else Safari, else Chrome.
func browserTarget() -> NSRunningApplication? {
    if let front = NSWorkspace.shared.frontmostApplication,
       let id = front.bundleIdentifier, browserBundleIDs.contains(id) {
        return front
    }
    if let last = lastBrowser, !last.isTerminated { return last }
    for id in browserBundleIDs {
        if let app = NSRunningApplication.runningApplications(withBundleIdentifier: id).first { return app }
    }
    return nil
}

// Posts a Cmd (+ optional Shift) key combo to the browser.
// Posting key events needs Accessibility permission (System Settings > Privacy & Security > Accessibility).
func sendBrowserKey(_ keyCode: CGKeyCode, shift: Bool = false, name: String) {
    writeLog("[test] Accessibility trusted: \(AXIsProcessTrusted())")
    guard let target = browserTarget() else {
        writeLog("[test] No Safari or Chrome found. Open one first.")
        return
    }
    target.activate()
    var flags: CGEventFlags = [.maskCommand]
    if shift { flags.insert(.maskShift) }
    guard let down = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: true),
          let up = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: false) else {
        writeLog("[test] could not create key event")
        return
    }
    down.flags = flags
    up.flags = flags
    // Give the browser a moment to become frontmost before the keystroke.
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
        writeLog("[test] sent \(name) to \(target.localizedName ?? "browser")")
        reportStatus("Sent \(name) to \(target.localizedName ?? "browser")")
    }
}

// Key codes: ] = 30, [ = 33, W = 13, T = 17, R = 15.
func switchSafariTab(next: Bool) {
    sendBrowserKey(next ? 30 : 33, shift: true, name: next ? "Cmd+Shift+]" : "Cmd+Shift+[")
}

// The same round menu as Global mode, drawn inside the test box. It takes no clicks itself:
// the touch box underneath tracks the finger and picks by direction.
final class InWindowMenuView: RoundMenuDrawView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

final class TouchView: NSView {
    override init(frame: NSRect) {
        super.init(frame: frame)
        allowedTouchTypes = [.direct, .indirect]  // raw NSTouch delivery for this view
        wantsRestingTouches = true
        // Redraw 30 times a second so the hold ring and fading dots animate.
        // Added in .common mode so it keeps running while touches or clicks are being tracked.
        let redraw = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            self?.needsDisplay = true
        }
        RunLoop.main.add(redraw, forMode: .common)
    }
    required init?(coder: NSCoder) { fatalError("not used") }

    override var acceptsFirstResponder: Bool { true }

    // MARK: Hold-to-show pop-up state
    // A hold is one finger (or one mouse button) that stays still. The pop-up opens when it lifts,
    // if it lasted at least holdDuration seconds without moving more than holdMoveTolerance points.
    private var holdOrigin: NSPoint?
    private var holdStart = Date()
    private var holdValid = false
    private var holdTimer: Timer?
    private var popup: InWindowMenuView?
    private var popupCenter = NSPoint.zero        // selection is by direction from here
    private var popupActions: [MenuAction] = []
    private var popupTarget: NSRunningApplication?
    private let holdDuration: TimeInterval = 0.5   // how long to keep still
    private let holdMoveTolerance: CGFloat = 30    // finger may drift this many points and still count

    // MARK: Two-finger horizontal scroll state
    private var scrollAccumX: CGFloat = 0
    private var scrollSwitched = false

    // MARK: Visual feedback state
    private var dots: [(point: NSPoint, time: Date, direct: Bool)] = []   // fading touch dots
    private var statusText = "Touch, click, or swipe in this box"
    private var statusReset: DispatchWorkItem?

    func showStatus(_ s: String) {
        statusText = s
        statusReset?.cancel()
        let reset = DispatchWorkItem { [weak self] in
            self?.statusText = "Touch, click, or swipe in this box"
        }
        statusReset = reset
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0, execute: reset)
    }

    private func addDot(_ p: NSPoint, direct: Bool) {
        let now = Date()
        dots.append((point: p, time: now, direct: direct))
        dots.removeAll { now.timeIntervalSince($0.time) > 1.0 }
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let now = Date()

        // Touch dots: green = finger on the screen (direct), blue = trackpad or mouse (indirect).
        for d in dots {
            let alpha = max(0, 1 - now.timeIntervalSince(d.time))
            (d.direct ? NSColor.systemGreen : NSColor.systemBlue).withAlphaComponent(alpha * 0.8).setFill()
            NSBezierPath(ovalIn: NSRect(x: d.point.x - 14, y: d.point.y - 14, width: 28, height: 28)).fill()
        }

        // Hold ring: fills up while you keep still. When it's full, lifting opens the pop-up.
        if let origin = holdOrigin, holdValid, popup == nil {
            let fraction = min(1, now.timeIntervalSince(holdStart) / holdDuration)
            let ring = NSBezierPath()
            ring.appendArc(withCenter: origin, radius: 34, startAngle: 90, endAngle: 90 - CGFloat(360 * fraction), clockwise: true)
            ring.lineWidth = 5
            NSColor.systemOrange.setStroke()
            ring.stroke()
        }

        // Status line.
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 18, weight: .bold),
            .foregroundColor: NSColor.labelColor
        ]
        (statusText as NSString).draw(at: NSPoint(x: 14, y: bounds.height - 36), withAttributes: attrs)
    }

    private func touchPoint(_ event: NSEvent) -> NSPoint? {
        // Use the event's window location instead of NSTouch.location(in:), which fails silently here.
        convert(event.locationInWindow, from: nil)
    }

    // MARK: Hold handling (the pop-up opens on release, after a still press)

    private func beginHold(at point: NSPoint) {
        cancelHold()
        holdOrigin = point
        holdStart = Date()
        holdValid = true
        writeLog(String(format: "[hold] press started at (%.0f, %.0f)", point.x, point.y))
        // Open the pop-up while the finger is still down, once it has been still long enough.
        let timer = Timer(timeInterval: holdDuration, repeats: false) { [weak self] _ in
            guard let self = self, self.holdValid, let origin = self.holdOrigin else { return }
            self.holdTimer = nil
            writeLog(String(format: "[hold] held long enough at (%.0f, %.0f) -> pop-up", origin.x, origin.y))
            self.showStatus("Slide onto an action, then lift")
            self.showPopup(at: origin)
        }
        RunLoop.main.add(timer, forMode: .common)
        holdTimer = timer
    }

    private func moveHold(to point: NSPoint) {
        // Once the menu is open, sliding picks an action instead of cancelling.
        if let menu = popup {
            let i = selectionIndex(at: point)
            if i != menu.highlighted {
                menu.highlighted = i
                if i != nil { NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now) }
            }
            return
        }
        guard holdValid, let origin = holdOrigin else { return }
        let moved = hypot(point.x - origin.x, point.y - origin.y)
        if moved > holdMoveTolerance {
            writeLog(String(format: "[hold] not a hold: moved %.0f points", moved))
            cancelHold()
        }
    }

    // Same rule as Global mode: the button in the direction you slid; near the centre = nothing.
    private func selectionIndex(at p: NSPoint) -> Int? {
        guard !popupActions.isEmpty else { return nil }
        let dx = p.x - popupCenter.x, dy = p.y - popupCenter.y
        if hypot(dx, dy) < 28 { return nil }
        let a = atan2(dy, dx)
        var best = 0
        var bestDiff = CGFloat.greatestFiniteMagnitude
        for i in popupActions.indices {
            var d = abs(a - RoundMenuDrawView.angle(i, count: popupActions.count)).truncatingRemainder(dividingBy: 2 * .pi)
            if d > .pi { d = 2 * .pi - d }
            if d < bestDiff { bestDiff = d; best = i }
        }
        return best
    }

    private func cancelHold() {
        holdTimer?.invalidate()
        holdTimer = nil
        holdValid = false
        holdOrigin = nil
    }

    // Called when the finger or mouse button lifts.
    private func endHold(at point: NSPoint?) {
        holdTimer?.invalidate()
        holdTimer = nil
        holdValid = false
        holdOrigin = nil

        // Lifted with the menu open: run the action in the direction of the slide, or cancel.
        if let menu = popup {
            let i = point.map { selectionIndex(at: $0) } ?? menu.highlighted
            dismissPopup()
            runAction(i)
            return
        }
        writeLog("[hold] lifted before the pop-up opened")
    }

    // Closes the menu when a touch lands outside its circle.
    private func dismissPopupIfTouched(at point: NSPoint?) {
        guard let pop = popup, let p = point else { return }
        let c = NSPoint(x: pop.frame.midX, y: pop.frame.midY)
        if hypot(p.x - c.x, p.y - c.y) > pop.frame.width / 2 { dismissPopup() }
    }

    // The same round menu as Global mode, with the browser's actions (Screenshot included).
    private func showPopup(at point: NSPoint) {
        dismissPopup()
        popupTarget = browserTarget()
        popupActions = MenuConfigStore.shared.actions(for: popupTarget?.bundleIdentifier ?? "com.apple.Safari")
        let d = RoundMenuDrawView.diameter
        // Keep the whole disc inside the touch box.
        let x = min(max(point.x - d / 2, 4), max(4, bounds.width - d - 4))
        let y = min(max(point.y - d / 2, 4), max(4, bounds.height - d - 4))
        let menu = InWindowMenuView(frame: NSRect(x: x, y: y, width: d, height: d))
        menu.actions = popupActions
        menu.appName = popupTarget?.localizedName ?? "Safari"
        addSubview(menu)
        popup = menu
        popupCenter = point
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        writeLog("[popup] menu shown for \(menu.appName): " + popupActions.map { $0.name }.joined(separator: ", "))
    }

    // Opens the menu in the middle of the box, without a hold (for testing the menu itself).
    func openPopupForTest() {
        writeLog("[popup] Show pop-up button pressed")
        showStatus("Click towards an action")
        showPopup(at: NSPoint(x: bounds.midX, y: bounds.midY))
    }

    private func dismissPopup() {
        popup?.removeFromSuperview()
        popup = nil
    }

    private func runAction(_ index: Int?) {
        guard let i = index, i < popupActions.count else {
            writeLog("[popup] lifted near the centre: cancelled")
            showStatus("Cancelled")
            return
        }
        let action = popupActions[i]
        writeLog("[popup] \(action.name)")
        showStatus(action.name)
        if action.kind == .screenshot {
            Screenshotter.shared.begin(at: NSEvent.mouseLocation)
            return
        }
        guard let target = popupTarget ?? browserTarget() else {
            writeLog("[popup] no browser open: open Safari or Chrome first")
            showStatus("Open Safari or Chrome first")
            return
        }
        target.activate()
        // Give the browser a moment to come to the front before the keystroke.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            postKey(action.keyCode, flags: action.flags)
            writeLog("[popup] sent \(action.name) to \(target.localizedName ?? "browser")")
        }
    }

    // MARK: Touch input

    override func touchesBegan(with event: NSEvent) {
        writeLog("[view] touchesBegan  " + describeEvent(event))
        let p = touchPoint(event)
        dismissPopupIfTouched(at: p)
        for t in event.allTouches() { addDot(convert(event.locationInWindow, from: nil), direct: t.type == .direct) }
        let count = event.allTouches().count
        showStatus(count == 1 ? "1 finger down: keep still, then lift" : "\(count) fingers down")
        if count == 1, let p = p {
            beginHold(at: p)
        } else {
            cancelHold()   // two or more fingers: not a hold
        }
    }

    override func touchesMoved(with event: NSEvent) {
        if verboseMoves { writeLog("[view] touchesMoved  " + describeEvent(event)) }
        for t in event.allTouches() { addDot(convert(event.locationInWindow, from: nil), direct: t.type == .direct) }
        if event.allTouches().count > 1 { cancelHold() }
        else if let p = touchPoint(event) { moveHold(to: p) }
    }

    override func touchesEnded(with event: NSEvent) {
        writeLog("[view] touchesEnded  " + describeEvent(event))
        endHold(at: convert(event.locationInWindow, from: nil))
    }

    override func touchesCancelled(with event: NSEvent) {
        writeLog("[view] touchesCancelled " + describeEvent(event))
        cancelHold()
    }

    override func mouseDown(with event: NSEvent) {
        writeLog("[view] mouseDown  " + describeEvent(event))
        let p = convert(event.locationInWindow, from: nil)
        dismissPopupIfTouched(at: p)
        addDot(p, direct: false)
        showStatus("Click: keep still, then release")
        beginHold(at: p)
    }

    override func mouseUp(with event: NSEvent) {
        writeLog("[view] mouseUp  " + describeEvent(event))
        endHold(at: convert(event.locationInWindow, from: nil))
    }

    override func mouseDragged(with event: NSEvent) {
        if verboseMoves { writeLog("[view] mouseDragged  " + describeEvent(event)) }
        let p = convert(event.locationInWindow, from: nil)
        addDot(p, direct: false)
        moveHold(to: p)
    }

    override func rightMouseDown(with event: NSEvent) { writeLog("[view] rightMouseDown  " + describeEvent(event)) }

    // MARK: Two-finger swipes and gestures

    override func scrollWheel(with event: NSEvent) {
        writeLog(String(format: "[view] scrollWheel phase=%lu dy=%.2f dx=%.2f momentum=%lu",
                        event.phase.rawValue, event.scrollingDeltaY, event.scrollingDeltaX, event.momentumPhase.rawValue))

        // Only trackpad two-finger gestures have phases. Mouse wheels and momentum events are ignored here.
        guard !event.phase.isEmpty else { return }

        if event.phase.contains(.began) || event.phase.contains(.mayBegin) {
            scrollAccumX = 0
            scrollSwitched = false
        }
        // Accumulate only horizontal movement, so vertical scrolling never switches tabs.
        if abs(event.scrollingDeltaX) > abs(event.scrollingDeltaY) {
            scrollAccumX += event.scrollingDeltaX
        }
        // One tab switch per gesture once the horizontal distance passes the threshold.
        if !scrollSwitched && abs(scrollAccumX) > 80 {
            scrollSwitched = true
            writeLog(String(format: "[scroll] two-finger horizontal swipe, accum dx=%.1f -> tab switch", scrollAccumX))
            showStatus(scrollAccumX < 0 ? "Two-finger swipe: Next tab" : "Two-finger swipe: Previous tab")
            switchSafariTab(next: scrollAccumX < 0)
        }
        if event.phase.contains(.ended) || event.phase.contains(.cancelled) {
            scrollAccumX = 0
            scrollSwitched = false
        }
    }

    override func swipe(with event: NSEvent) {
        writeLog("[view] swipe dx=\(event.deltaX) dy=\(event.deltaY)")
        // Horizontal swipe switches tabs (direction sign is logged so we can check it on the Mac).
        if event.deltaX != 0 {
            showStatus(event.deltaX < 0 ? "Swipe: Next tab" : "Swipe: Previous tab")
            switchSafariTab(next: event.deltaX < 0)
        }
    }

    override func magnify(with event: NSEvent) { writeLog("[view] magnify \(event.magnification)") }
    override func rotate(with event: NSEvent) { writeLog("[view] rotate \(event.rotation)") }
    override func beginGesture(with event: NSEvent) { writeLog("[view] beginGesture") }
    override func endGesture(with event: NSEvent) { writeLog("[view] endGesture") }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    var window: NSWindow!
    var monitor: Any?
    var globalBox: NSButton?
    var statusItem: NSStatusItem?
    var toggleItem: NSMenuItem?
    var perAppItem: NSMenuItem?
    var licenseItem: NSMenuItem?
    var enterKeyItem: NSMenuItem?
    var pauseMenuItem: NSMenuItem?
    var resumeItem: NSMenuItem?
    var pauseTimer: Timer?
    var updateItem: NSMenuItem?
    var perAppTarget: NSRunningApplication?
    var permissionTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Used by package.sh to make the app icon from the same drawing as everything else.
        if let i = cliArgs.firstIndex(of: "--make-iconset"), i + 1 < cliArgs.count {
            SliceLogo.writeIconset(to: cliArgs[i + 1])
            exit(0)
        }
        NSApp.applicationIconImage = SliceLogo.appIcon(size: 512)
        License.shared.start()
        if LicenseCLI.run(cliArgs) { return }
        if cliArgs.contains("--check-menus") { MenuCheck.run() }
        if ToolsCLI.run(cliArgs) { exit(0) }
        if let i = cliArgs.firstIndex(of: "--tools-snap"), i + 1 < cliArgs.count { ToolsSnapshot.run(into: cliArgs[i + 1]) }
        License.shared.onChange = { [weak self] in self?.refreshLicenseItems?() }
        if cliArgs.contains("--license") { LicenseWindowController.shared.show() }
        if let i = cliArgs.firstIndex(of: "--settings-snap"), i + 1 < cliArgs.count {
            SettingsSnapshot.run(into: cliArgs[i + 1])
            return
        }
        if cliArgs.contains("--settings") { SettingsWindowController.shared.show() }
        if let i = cliArgs.firstIndex(of: "--welcome-snap"), i + 1 < cliArgs.count {
            WelcomeSnapshot.run(into: cliArgs[i + 1])
            return
        }
        if cliArgs.contains("--welcome") { WelcomeWindowController.shared.show() }
        if isInstalledApp {
            startMenuBarMode()
        } else {
            // Global mode remembers being on (it's on by default), so a restart doesn't switch it off.
            let wantGlobal = UserDefaults.standard.object(forKey: "devGlobalOn") as? Bool ?? true
            if wantGlobal, AXIsProcessTrusted() { _ = GlobalHold.shared.start() }
            buildWindow()
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            // Global monitor: logs clicks and gestures that go to OTHER apps (test window only).
            let mask: NSEvent.EventTypeMask = [.directTouch, .leftMouseDown, .leftMouseUp, .leftMouseDragged,
                                               .swipe, .magnify, .rotate, .beginGesture, .endGesture, .gesture]
            monitor = NSEvent.addGlobalMonitorForEvents(matching: mask) { event in
                writeLog("[global] " + describeEvent(event))
            }
        }
    }

    // MARK: Menu bar mode (installed app)

    func startMenuBarMode() {
        // Only one copy at a time: two would both catch every hold.
        let me = ProcessInfo.processInfo.processIdentifier
        if let id = Bundle.main.bundleIdentifier,
           NSRunningApplication.runningApplications(withBundleIdentifier: id).contains(where: { $0.processIdentifier != me }) {
            writeLog("HoldMenu is already running; this copy quits")
            NSApp.terminate(nil)
            return
        }
        writeLog("HoldMenu started from \(Bundle.main.bundlePath). Log: \(logPath)")
        MenuConfigStore.shared.ensureFile()

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            button.image = MenuBarIcon.image()
            button.toolTip = "HoldMenu"
        }
        let menu = NSMenu()
        // Trial and licence: shown until a key is activated.
        let lic = NSMenuItem(title: "", action: #selector(openBuy), keyEquivalent: "")
        lic.target = self
        menu.addItem(lic)
        licenseItem = lic
        let enter = NSMenuItem(title: "Enter licence key…", action: #selector(openLicense), keyEquivalent: "")
        enter.target = self
        menu.addItem(enter)
        enterKeyItem = enter
        let licSep = NSMenuItem.separator()
        menu.addItem(licSep)
        refreshLicenseItems = { [weak self, weak licSep] in
            let title = License.shared.menuTitle
            self?.licenseItem?.title = title ?? ""
            self?.licenseItem?.isHidden = title == nil
            self?.enterKeyItem?.isHidden = title == nil
            licSep?.isHidden = title == nil
        }
        refreshLicenseItems?()
        let update = NSMenuItem(title: "Update available", action: #selector(openUpdate), keyEquivalent: "")
        update.target = self
        update.isHidden = true
        menu.addItem(update)
        updateItem = update
        let toggle = NSMenuItem(title: "Hold menu on", action: #selector(menuToggle), keyEquivalent: "")
        toggle.target = self
        menu.addItem(toggle)
        // "Use in Safari": switch HoldMenu off just for the app you were using.
        let perApp = NSMenuItem(title: "Use in this app", action: #selector(toggleThisApp), keyEquivalent: "")
        perApp.target = self
        menu.addItem(perApp)
        perAppItem = perApp
        let pause = NSMenu()
        for (title, sel) in [("For 1 hour", #selector(pauseHour)), ("Until tomorrow", #selector(pauseTomorrow))] {
            let mi = NSMenuItem(title: title, action: sel, keyEquivalent: "")
            mi.target = self
            pause.addItem(mi)
        }
        let pauseItem = NSMenuItem(title: "Pause", action: nil, keyEquivalent: "")
        pauseItem.submenu = pause
        menu.addItem(pauseItem)
        let resume = NSMenuItem(title: "Resume", action: #selector(resumeNow), keyEquivalent: "")
        resume.target = self
        menu.addItem(resume)
        pauseMenuItem = pauseItem
        resumeItem = resume
        menu.delegate = self
        schedulePauseEnd()
        menu.addItem(.separator())
        let settings = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)
        let welcome = NSMenuItem(title: "Welcome & how to use…", action: #selector(openWelcome), keyEquivalent: "")
        welcome.target = self
        menu.addItem(welcome)
        menu.addItem(.separator())
        let shot = NSMenuItem(title: "Take screenshot…", action: #selector(takeScreenshot), keyEquivalent: "")
        shot.target = self
        menu.addItem(shot)
        // Tools: also in the Tools ring of every menu.
        let tools = NSMenu()
        for tool in Tool.ring {
            let mi = NSMenuItem(title: tool.name, action: #selector(runToolItem(_:)), keyEquivalent: "")
            mi.target = self
            mi.representedObject = tool.rawValue
            mi.image = NSImage(systemSymbolName: tool.symbol, accessibilityDescription: nil)
            mi.toolTip = tool.help
            tools.addItem(mi)
        }
        let toolsItem = NSMenuItem(title: "Tools", action: nil, keyEquivalent: "")
        toolsItem.submenu = tools
        menu.addItem(toolsItem)
        // Tools for when something isn't working, kept out of the way.
        let help = NSMenu()
        for (title, sel) in [("Edit menus…", #selector(editMenusTapped)),
                             ("Rebuild automatic menus", #selector(rebuildAutoMenus)),
                             ("Open test window", #selector(openTestWindow)),
                             ("Show log", #selector(showLog)),
                             ("-", nil),
                             ("Accessibility settings…", #selector(openAccessibilitySettings)),
                             ("Screen Recording settings…", #selector(openScreenRecordingSettings))] as [(String, Selector?)] {
            if title == "-" { help.addItem(.separator()); continue }
            let mi = NSMenuItem(title: title, action: sel, keyEquivalent: "")
            mi.target = self
            help.addItem(mi)
        }
        let helpItem = NSMenuItem(title: "Troubleshooting", action: nil, keyEquivalent: "")
        helpItem.submenu = help
        menu.addItem(helpItem)
        // Downloaded copies set "open at login" here; install.sh already adds a login item of its own.
        if !FileManager.default.fileExists(atPath: NSHomeDirectory() + "/Library/LaunchAgents/com.phumzxter.HoldMenu.plist") {
            menu.addItem(.separator())
            let login = NSMenuItem(title: "Open at login", action: #selector(toggleLoginItem(_:)), keyEquivalent: "")
            login.target = self
            login.state = SMAppService.mainApp.status == .enabled ? .on : .off
            menu.addItem(login)
        }
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit HoldMenu", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)
        item.menu = menu
        statusItem = item
        toggleItem = toggle

        // Respect the last on/off choice (on by default).
        let wantOn = UserDefaults.standard.object(forKey: "holdMenuOn") as? Bool ?? true
        let firstLaunch = WelcomeWindowController.shared.isFirstLaunch
        if wantOn { turnOnWhenAllowed(prompt: !firstLaunch) } else { updateToggle() }
        // First launch: say hello and explain the permission, rather than a bare system prompt.
        if firstLaunch { WelcomeWindowController.shared.show() }
        WhatsNew.showIfUpdated()   // after an update: a short card of what changed
        Updates.shared.onChange = { [weak self] in self?.refreshUpdateItem() }
        Updates.shared.start()
    }

    // Starts the hold menu, asking for Accessibility first if needed and waiting until it's granted.
    func turnOnWhenAllowed(prompt: Bool = true) {
        let promptKey = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        if AXIsProcessTrustedWithOptions([promptKey: prompt] as CFDictionary), GlobalHold.shared.start() {
            updateToggle()
            return
        }
        writeLog("Waiting for Accessibility permission (System Settings → Privacy & Security → Accessibility → HoldMenu)")
        updateToggle(waiting: true)
        permissionTimer?.invalidate()
        let t = Timer(timeInterval: 2, repeats: true) { [weak self] timer in
            guard AXIsProcessTrusted() else { return }
            timer.invalidate()
            if GlobalHold.shared.start() { writeLog("Accessibility granted: hold menu on") }
            self?.updateToggle()
        }
        RunLoop.main.add(t, forMode: .common)
        permissionTimer = t
    }

    func updateToggle(waiting: Bool = false) {
        let on = GlobalHold.shared.isRunning
        toggleItem?.state = on ? .on : .off
        toggleItem?.title = waiting ? "Hold menu (waiting for Accessibility)" : "Hold menu on"
        statusItem?.button?.appearsDisabled = !on || Prefs.isPaused
        globalBox?.state = on ? .on : .off
    }

    // The menu bar menu is opening: name the app that was in front.
    func menuWillOpen(_ menu: NSMenu) {
        guard menu === statusItem?.menu, let item = perAppItem else { return }
        refreshLicenseItems?()
        let paused = Prefs.isPaused
        pauseMenuItem?.isHidden = paused || !GlobalHold.shared.isRunning
        resumeItem?.isHidden = !paused
        if paused, let until = Prefs.pausedUntil {
            let f = DateFormatter()
            f.dateStyle = Calendar.current.isDateInToday(until) ? .none : .short
            f.timeStyle = .short
            resumeItem?.title = "Resume (paused until \(f.string(from: until)))"
        }
        let front = NSWorkspace.shared.frontmostApplication
        if let app = front, let id = app.bundleIdentifier, id != Bundle.main.bundleIdentifier,
           app.activationPolicy == .regular, !systemUIBundleIDs.contains(id) {
            perAppTarget = app
            let name = app.localizedName ?? "this app"
            item.title = "Use in \(name)"
            item.state = MenuConfigStore.shared.isEnabled(id) ? .on : .off
            item.isHidden = false
            item.isEnabled = !MenuConfigStore.shared.loadFailed
        } else {
            perAppTarget = nil
            item.isHidden = true
        }
    }

    // Pause: holds pass straight through until the time is up (it survives a restart).
    @objc func pauseHour() { pause(until: Date().addingTimeInterval(3600)) }
    @objc func pauseTomorrow() {
        let cal = Calendar.current
        let morning = cal.date(bySettingHour: 6, minute: 0, second: 0, of: cal.date(byAdding: .day, value: 1, to: Date())!)!
        pause(until: morning)
    }
    @objc func resumeNow() {
        Prefs.pausedUntil = nil
        writeLog("Resumed")
        schedulePauseEnd()
    }
    func pause(until date: Date) {
        Prefs.pausedUntil = date
        writeLog("Paused until \(date)")
        schedulePauseEnd()
    }
    func schedulePauseEnd() {
        pauseTimer?.invalidate()
        pauseTimer = nil
        if let until = Prefs.pausedUntil, until > Date() {
            let t = Timer(fire: until, interval: 0, repeats: false) { [weak self] _ in
                Prefs.pausedUntil = nil
                writeLog("Pause over: hold menu back on")
                self?.updateToggle()
            }
            RunLoop.main.add(t, forMode: .common)
            pauseTimer = t
        } else if Prefs.pausedUntil != nil {
            Prefs.pausedUntil = nil
        }
        updateToggle()
    }

    func refreshUpdateItem() {
        guard let item = updateItem else { return }
        if let r = Updates.shared.available {
            item.title = "Update available: HoldMenu \(r.version)…"
            item.image = NSImage(systemSymbolName: "arrow.down.circle.fill", accessibilityDescription: nil)
            item.isHidden = false
        } else {
            item.isHidden = true
        }
    }

    var refreshLicenseItems: (() -> Void)?
    @objc func openBuy() {
        if License.shared.state == .expired { LicenseWindowController.shared.show(reason: .trialEnded) }
        else { NSWorkspace.shared.open(License.buyURL) }
    }
    @objc func openLicense() { LicenseWindowController.shared.show() }

    @objc func openUpdate() {
        if let r = Updates.shared.available { NSWorkspace.shared.open(r.url) }
    }

    @objc func toggleThisApp() {
        guard let app = perAppTarget, let id = app.bundleIdentifier else { return }
        let on = !MenuConfigStore.shared.isEnabled(id)
        MenuConfigStore.shared.setEnabled(on, for: id, name: app.localizedName ?? id)
    }

    @objc func menuToggle() {
        if GlobalHold.shared.isRunning {
            GlobalHold.shared.stop()
            UserDefaults.standard.set(false, forKey: "holdMenuOn")
            updateToggle()
        } else {
            UserDefaults.standard.set(true, forKey: "holdMenuOn")
            turnOnWhenAllowed()
        }
    }

    @objc func openTestWindow() {
        if window == nil { buildWindow() }
        updateToggle()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func openWelcome() {
        WelcomeWindowController.shared.show()
    }

    @objc func openSettings() {
        SettingsWindowController.shared.show()
    }

    @objc func showLog() {
        NSWorkspace.shared.open(URL(fileURLWithPath: logPath))
    }

    @objc func toggleLoginItem(_ sender: NSMenuItem) {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            writeLog("Open at login could not be changed: \(error.localizedDescription)")
            SMAppService.openSystemSettingsLoginItems()
        }
        sender.state = SMAppService.mainApp.status == .enabled ? .on : .off
        writeLog("Open at login: \(sender.state == .on ? "on" : "off")")
    }

    // Runs a tool on the app you were using before opening this menu.
    @objc func runToolItem(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let tool = Tool(rawValue: raw) else { return }
        let app = perAppTarget ?? NSWorkspace.shared.frontmostApplication
        let p = NSEvent.mouseLocation
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { Tools.shared.run(tool, app: app, at: p) }
    }

    @objc func takeScreenshot() {
        // Let the menu close first so it isn't in the picture.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { Screenshotter.shared.begin(at: NSEvent.mouseLocation) }
    }

    @objc func openScreenRecordingSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: Test window

    func buildWindow() {
        window = NSWindow(contentRect: NSRect(x: 200, y: 200, width: 720, height: 520),
                          styleMask: [.titled, .closable, .resizable, .miniaturizable],
                          backing: .buffered, defer: false)
        window.title = "HoldMenu – test window"
        window.isReleasedWhenClosed = false   // the menu bar app reopens it later

        let content = window.contentView!
        let touchArea = TouchView(frame: NSRect(x: 0, y: 260, width: 720, height: 260))
        touchArea.autoresizingMask = [.width, .minYMargin]
        touchView = touchArea
        touchArea.wantsLayer = true
        touchArea.layer?.backgroundColor = NSColor.systemGray.withAlphaComponent(0.15).cgColor
        content.addSubview(touchArea)

        let label = NSTextField(labelWithString: "Touch / drag / two-finger swipe / hold here. Log below.")
        label.frame = NSRect(x: 12, y: 500, width: 420, height: 18)
        label.autoresizingMask = [.width, .minYMargin]
        content.addSubview(label)

        // Global mode: the hold menu works on top of any app (Safari, Chrome, Finder...).
        let globalBox = NSButton(checkboxWithTitle: "Global mode (works in Safari & other apps)",
                                 target: self, action: #selector(globalToggled(_:)))
        globalBox.frame = NSRect(x: 440, y: 497, width: 270, height: 22)
        globalBox.autoresizingMask = [.minXMargin, .minYMargin]
        content.addSubview(globalBox)
        self.globalBox = globalBox
        globalBox.state = GlobalHold.shared.isRunning ? .on : .off

        let testButton = NSButton(title: "Test next tab", target: self, action: #selector(testButtonTapped))
        testButton.frame = NSRect(x: 12, y: 470, width: 140, height: 24)
        testButton.autoresizingMask = [.minYMargin]
        content.addSubview(testButton)

        // Opens menus.json, where each app's round menu is set.
        let editButton = NSButton(title: "Edit menus…", target: self, action: #selector(editMenusTapped))
        editButton.frame = NSRect(x: 160, y: 470, width: 140, height: 24)
        editButton.autoresizingMask = [.minYMargin]
        content.addSubview(editButton)

        let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 720, height: 250))
        scroll.autoresizingMask = [.width, .height]
        scroll.hasVerticalScroller = true
        let tv = NSTextView(frame: scroll.bounds)
        tv.isEditable = false
        tv.autoresizingMask = [.width]
        tv.textContainer?.widthTracksTextView = true
        scroll.documentView = tv
        content.addSubview(scroll)
        logTextView = tv

        // Controls: verbose-move checkbox, clear button, and a pop-up test button.
        let verboseBox = NSButton(checkboxWithTitle: "Verbose moves", target: self, action: #selector(verboseToggled(_:)))
        verboseBox.frame = NSRect(x: 330, y: 470, width: 140, height: 24)
        verboseBox.autoresizingMask = [.minYMargin]
        content.addSubview(verboseBox)

        let clearButton = NSButton(title: "Clear log", target: self, action: #selector(clearLogTapped))
        clearButton.frame = NSRect(x: 480, y: 470, width: 100, height: 24)
        clearButton.autoresizingMask = [.minYMargin]
        content.addSubview(clearButton)

        let popupButton = NSButton(title: "Show pop-up", target: self, action: #selector(showPopupTapped))
        popupButton.frame = NSRect(x: 590, y: 470, width: 118, height: 24)
        popupButton.autoresizingMask = [.minXMargin, .minYMargin]
        content.addSubview(popupButton)

        // Remember the last browser the user was in, so shortcuts still go there when the logger is in front.
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { note in
            if let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
               let id = app.bundleIdentifier, browserBundleIDs.contains(id) {
                lastBrowser = app
            }
        }

        writeLog("Test window open. Log file: \(logPath)")
        MenuConfigStore.shared.ensureFile()
        writeLog("Menus: \(MenuConfigStore.shared.url.path)")
    }

    @objc func testButtonTapped() {
        switchSafariTab(next: true)
    }

    @objc func verboseToggled(_ sender: NSButton) {
        verboseMoves = (sender.state == .on)
        writeLog("[ui] verbose moves \(verboseMoves ? "on" : "off")")
    }

    @objc func globalToggled(_ sender: NSButton) {
        if sender.state == .on {
            if !GlobalHold.shared.start() { sender.state = .off }
        } else {
            GlobalHold.shared.stop()
        }
        if isInstalledApp {
            UserDefaults.standard.set(GlobalHold.shared.isRunning, forKey: "holdMenuOn")
            updateToggle()
        } else {
            UserDefaults.standard.set(GlobalHold.shared.isRunning, forKey: "devGlobalOn")
        }
    }

    @objc func editMenusTapped() {
        MenuConfigStore.shared.ensureFile()
        let url = MenuConfigStore.shared.url
        // Open in TextEdit so it opens as text even without a JSON editor installed.
        if let textEdit = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.TextEdit") {
            NSWorkspace.shared.open([url], withApplicationAt: textEdit, configuration: NSWorkspace.OpenConfiguration())
        } else {
            NSWorkspace.shared.open(url)
        }
        writeLog("[ui] opened \(url.path)")
    }

    @objc func rebuildAutoMenus() {
        AutoMenus.shared.rebuildAll()
    }

    @objc func showPopupTapped() {
        touchView?.openPopupForTest()
    }

    @objc func clearLogTapped() {
        logTextView?.string = ""
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let m = monitor { NSEvent.removeMonitor(m) }
        if GlobalHold.shared.isRunning { GlobalHold.shared.stop() }
    }
}

// Test helper: `HoldMenu --auto-menu <app name or bundle id>` prints the menu HoldMenu would build
// for a running app, without saving it. `--press "<Menu>" "<Item>" --in <app>` presses a menu item.
let cliArgs = CommandLine.arguments
func findRunningApp(_ q: String) -> NSRunningApplication? {
    NSWorkspace.shared.runningApplications.first {
        $0.bundleIdentifier?.lowercased() == q.lowercased() || $0.localizedName?.lowercased() == q.lowercased()
    }
}
if let i = cliArgs.firstIndex(of: "--auto-menu"), i + 1 < cliArgs.count {
    guard AXIsProcessTrusted() else { print("Accessibility is not allowed for this process."); exit(2) }
    guard let target = findRunningApp(cliArgs[i + 1]) else { print("No running app called \(cliArgs[i + 1])"); exit(1) }
    let start = Date()
    let built = AutoMenus.build(pid: target.processIdentifier)
    print("\(target.localizedName ?? "?") (\(target.bundleIdentifier ?? "?")), \(Int(Date().timeIntervalSince(start) * 1000)) ms")
    for (n, a) in built.enumerated() {
        let sc = a.key.map { ((a.modifiers ?? []).joined(separator: "+") + "+" + $0) } ?? "no shortcut"
        print("  \(n + 1). [\(a.label)] \(a.name)  —  \(a.path.joined(separator: " > "))  (\(sc))")
    }
    exit(0)
}
// `HoldMenu --render-menu out.png [bundle id]` draws the menu (outer ring showing) to an image, for checking the layout.
if let i = cliArgs.firstIndex(of: "--render-menu"), i + 1 < cliArgs.count {
    let id = i + 2 < cliArgs.count ? cliArgs[i + 2] : "com.apple.Safari"
    let app = NSWorkspace.shared.runningApplications.first { $0.bundleIdentifier == id }
    let d = RoundMenuDrawView.fullDiameter
    let v = RoundMenuDrawView(frame: NSRect(x: 0, y: 0, width: d, height: d))
    v.actions = app.map { MenuConfigStore.shared.actions(for: $0) } ?? MenuConfigStore.shared.actions(for: id)
    v.outer = app.map { MenuConfigStore.shared.outerActions(for: $0) }
        ?? MenuConfigStore.shared.outerActions(forID: id)
    v.appName = MenuConfigStore.shared.appConfig(for: id).name ?? id
    // Two pictures: the menu as it opens (an inner button picked), and with the outer ring out.
    func write(_ path: String) {
        let size = v.bounds.size
        let img = NSImage(size: size)
        img.lockFocus()
        NSColor(calibratedRed: 0.93, green: 0.94, blue: 0.96, alpha: 1).setFill()   // a light window behind it
        NSRect(origin: .zero, size: size).fill()
        if let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) {
            v.cacheDisplay(in: v.bounds, to: rep)
            rep.draw(in: NSRect(origin: .zero, size: size))
        }
        img.unlockFocus()
        if let tiff = img.tiffRepresentation, let bmp = NSBitmapImageRep(data: tiff) {
            try? bmp.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
        }
        print("wrote \(path)")
    }
    let base = cliArgs[i + 1]
    v.highlighted = 2
    write(base.replacingOccurrences(of: ".png", with: "-open.png"))
    v.highlighted = nil
    v.outerReveal = 1
    v.outerHighlighted = 1
    write(base.replacingOccurrences(of: ".png", with: "-outer.png"))
    exit(0)
}
if let i = cliArgs.firstIndex(of: "--press"), let j = cliArgs.firstIndex(of: "--in"), j + 1 < cliArgs.count, j > i + 2 {
    guard let target = findRunningApp(cliArgs[j + 1]) else { print("No running app called \(cliArgs[j + 1])"); exit(1) }
    let ok = AutoMenus.press(path: Array(cliArgs[(i + 1)..<j]), pid: target.processIdentifier)
    print(ok ? "pressed" : "not found or disabled")
    exit(ok ? 0 : 1)
}

let app = NSApplication.shared
// Installed: menu bar only, no Dock icon. Test window build: a normal app.
app.setActivationPolicy(isInstalledApp ? .accessory : .regular)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
