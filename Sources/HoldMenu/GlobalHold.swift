import AppKit

// Global mode: press and hold still anywhere, in any app, and a round menu opens under the pointer.
// Keep holding, slide towards an action, and release to run it in the app under your finger.
// Each app gets its own menu from menus.json (see MenuConfig.swift).
//
// How it works: a system event tap sees every left click before the app does. A press is held back
// for up to the hold time. If it is released or dragged before then, the press is replayed to the app
// as normal, so ordinary clicks and drags still work. If it stays still, the app never sees it and the
// menu opens. Needs Accessibility permission for the app that launched it.

// Marks events we replay, so our own tap lets them through.
private let replayMarker: Int64 = 0x5450_4F50

private func globalTapCallback(proxy: CGEventTapProxy, type: CGEventType,
                               event: CGEvent, refcon: UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? {
    GlobalHold.shared.handle(type: type, event: event)
}

// System UI where a long press already means something (Dock menus, menu bar, Control Center): left alone.
let systemUIBundleIDs: Set<String> = [
    "com.apple.dock", "com.apple.systemuiserver", "com.apple.controlcenter",
    "com.apple.notificationcenterui", "com.apple.Spotlight", "com.apple.WindowManager",
]

// Sends a key with modifiers to whichever app is in front.
func postKey(_ keyCode: CGKeyCode, flags: CGEventFlags) {
    guard let down = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: true),
          let up = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: false) else { return }
    down.flags = flags
    up.flags = flags
    down.post(tap: .cghidEventTap)
    up.post(tap: .cghidEventTap)
}

// MARK: - Drawing

// Draws the round menu: dark disc, round buttons, the selected one in blue, its name in the centre.
class RoundMenuDrawView: NSView {
    static let diameter: CGFloat = 250
    static let ringRadius: CGFloat = 84
    static let buttonSize: CGFloat = 68

    var actions: [MenuAction] = []
    var appName = ""
    var highlighted: Int? {
        didSet { if highlighted != oldValue { needsDisplay = true } }
    }

    // Angle of button i, in radians: the first one at the top, then clockwise.
    static func angle(_ i: Int, count: Int) -> CGFloat {
        CGFloat.pi / 2 - CGFloat(i) * (2 * CGFloat.pi / CGFloat(count))
    }

    func buttonCenter(_ i: Int) -> NSPoint {
        let r = Self.diameter / 2
        let a = Self.angle(i, count: actions.count)
        return NSPoint(x: r + Self.ringRadius * cos(a), y: r + Self.ringRadius * sin(a))
    }

    override func draw(_ dirtyRect: NSRect) {
        let disc = NSBezierPath(ovalIn: bounds.insetBy(dx: 1, dy: 1))
        NSColor(calibratedWhite: 0.10, alpha: 0.93).setFill()
        disc.fill()
        NSColor.white.withAlphaComponent(0.22).setStroke()
        disc.lineWidth = 1
        disc.stroke()

        // Fewer buttons get a little more room; eight still fit.
        let s = actions.count > 6 ? Self.buttonSize - 10 : Self.buttonSize
        let para = NSMutableParagraphStyle()
        para.alignment = .center
        para.lineBreakMode = .byWordWrapping
        para.maximumLineHeight = 12
        let attrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: NSColor.white,
            .font: NSFont.systemFont(ofSize: actions.count > 6 ? 10 : 11, weight: .semibold),
            .paragraphStyle: para,
        ]
        for (i, action) in actions.enumerated() {
            let c = buttonCenter(i)
            let selected = (i == highlighted)
            (selected ? NSColor.systemBlue : NSColor(calibratedWhite: 0.26, alpha: 1)).setFill()
            let grow: CGFloat = selected ? 6 : 0   // the selected button grows a little
            NSBezierPath(ovalIn: NSRect(x: c.x - s / 2 - grow / 2, y: c.y - s / 2 - grow / 2,
                                        width: s + grow, height: s + grow)).fill()
            // Up to two lines, centred in the button.
            let text = action.label as NSString
            let w = s - 6
            let box = text.boundingRect(with: NSSize(width: w, height: 40), options: [.usesLineFragmentOrigin],
                                        attributes: attrs)
            text.draw(with: NSRect(x: c.x - w / 2, y: c.y - ceil(box.height) / 2, width: w, height: ceil(box.height)),
                      options: [.usesLineFragmentOrigin], attributes: attrs)
        }

        // Centre: the selected action's name, or the app's name and a hint.
        let main: String
        let sub: String?
        if let i = highlighted, i < actions.count {
            main = actions[i].name
            sub = nil
        } else {
            main = appName
            sub = "slide + lift"
        }
        let mainAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: NSColor.white,
            .font: NSFont.systemFont(ofSize: 11, weight: .semibold)
        ]
        let subAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: NSColor.white.withAlphaComponent(0.55),
            .font: NSFont.systemFont(ofSize: 10, weight: .regular)
        ]
        let m = main as NSString
        let ms = m.size(withAttributes: mainAttrs)
        if let sub = sub {
            let sb = sub as NSString
            let ss = sb.size(withAttributes: subAttrs)
            m.draw(at: NSPoint(x: bounds.midX - ms.width / 2, y: bounds.midY + 1), withAttributes: mainAttrs)
            sb.draw(at: NSPoint(x: bounds.midX - ss.width / 2, y: bounds.midY - ss.height - 1), withAttributes: subAttrs)
        } else {
            m.draw(at: NSPoint(x: bounds.midX - ms.width / 2, y: bounds.midY - ms.height / 2), withAttributes: mainAttrs)
        }
    }
}

// MARK: - Global hold

final class GlobalHold {
    static let shared = GlobalHold()

    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var pendingDown: CGEvent?        // the held-back press, replayed if it turns out to be a normal click
    private var downPoint = CGPoint.zero     // where the press started (Quartz coordinates, origin top-left)
    private var holdTimer: Timer?
    private var panel: NSPanel?
    private var drawView: RoundMenuDrawView?
    private var actions: [MenuAction] = []
    private var targetApp: NSRunningApplication?   // the app under the finger when the press started

    private let moveTolerance: CGFloat = 30   // movement allowed before the menu opens
    private let deadZone: CGFloat = 28        // lift this close to where you pressed = cancel

    var isRunning: Bool { tap != nil }

    func start() -> Bool {
        guard tap == nil else { return true }
        MenuConfigStore.shared.ensureFile()
        let mask = (CGEventMask(1) << CGEventMask(CGEventType.leftMouseDown.rawValue))
                 | (CGEventMask(1) << CGEventMask(CGEventType.leftMouseUp.rawValue))
                 | (CGEventMask(1) << CGEventMask(CGEventType.leftMouseDragged.rawValue))
        guard let t = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                        options: .defaultTap, eventsOfInterest: mask,
                                        callback: globalTapCallback, userInfo: nil) else {
            writeLog("[global-hold] could not start: allow Accessibility (and Input Monitoring) for the app that launched this")
            return false
        }
        let src = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, t, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), src, .commonModes)
        CGEvent.tapEnable(tap: t, enable: true)
        tap = t
        source = src
        AutoMenus.shared.startWatching()
        writeLog("[global-hold] ON: press and hold still in any app. Menus: \(MenuConfigStore.shared.url.path)")
        return true
    }

    func stop() {
        cancelTimer()
        if let down = pendingDown {
            pendingDown = nil
            replay(down)
        }
        closeMenu()
        if let t = tap {
            CGEvent.tapEnable(tap: t, enable: false)
            CFMachPortInvalidate(t)
        }
        if let src = source { CFRunLoopRemoveSource(CFRunLoopGetMain(), src, .commonModes) }
        tap = nil
        source = nil
        writeLog("[global-hold] OFF")
    }

    func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        let pass = Unmanaged.passUnretained(event)

        // macOS switches a slow tap off; switch it straight back on.
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let t = tap { CGEvent.tapEnable(tap: t, enable: true) }
            return pass
        }
        // Our own replayed events go straight through.
        if event.getIntegerValueField(.eventSourceUserData) == replayMarker { return pass }

        switch type {
        case .leftMouseDown:
            guard panel == nil else { return nil }
            if Screenshotter.shared.isActive { return pass }   // dragging out a screenshot area
            // Clicks on this app's own windows are left alone; the test window has its own hold handling.
            if isOverOwnWindow(event.location) { return pass }
            let app = appUnder(event.location)
            let id = app?.bundleIdentifier
            if let id = id, systemUIBundleIDs.contains(id) { return pass }
            if MenuConfigStore.shared.appConfig(for: id).enabled == false { return pass }
            targetApp = app
            if let app = app { AutoMenus.shared.prepare(app) }   // no-op when already built
            pendingDown = event.copy()
            downPoint = event.location
            startTimer()
            return nil   // hold the press back for now

        case .leftMouseDragged:
            if panel != nil {
                select(selectionIndex(event.location))
                return nil
            }
            if let down = pendingDown {
                let moved = hypot(event.location.x - downPoint.x, event.location.y - downPoint.y)
                if moved > moveTolerance {
                    // A real drag: give the app its press back, then this drag.
                    cancelTimer()
                    pendingDown = nil
                    replay(down)
                    if let drag = event.copy() { replay(drag) }
                }
                return nil
            }
            return pass

        case .leftMouseUp:
            if panel != nil {
                let index = selectionIndex(event.location)
                closeMenu()
                run(index)
                return nil
            }
            if let down = pendingDown {
                // A normal click: replay the press, then this release, in order.
                cancelTimer()
                pendingDown = nil
                replay(down)
                if let up = event.copy() { replay(up) }
                return nil
            }
            return pass

        default:
            return pass
        }
    }

    // MARK: Helpers

    private func startTimer() {
        cancelTimer()
        let t = Timer(timeInterval: MenuConfigStore.shared.holdSeconds, repeats: false) { [weak self] _ in
            guard let self = self, self.pendingDown != nil else { return }
            self.pendingDown = nil   // the app never sees this press
            self.openMenu(at: self.downPoint)
        }
        RunLoop.main.add(t, forMode: .common)
        holdTimer = t
    }

    private func cancelTimer() {
        holdTimer?.invalidate()
        holdTimer = nil
    }

    private func replay(_ e: CGEvent) {
        e.setIntegerValueField(.eventSourceUserData, value: replayMarker)
        e.post(tap: .cgSessionEventTap)
    }

    // Quartz (top-left origin) to Cocoa (bottom-left origin) screen coordinates.
    private func toCocoa(_ p: CGPoint) -> NSPoint {
        let h = NSScreen.screens.first?.frame.height ?? 0
        return NSPoint(x: p.x, y: h - p.y)
    }

    private func isOverOwnWindow(_ p: CGPoint) -> Bool {
        let n = NSWindow.windowNumber(at: toCocoa(p), belowWindowWithWindowNumber: 0)
        return NSApp.window(withWindowNumber: n) != nil
    }

    // The app that owns the window under the pointer (falls back to the app in front).
    private func appUnder(_ p: CGPoint) -> NSRunningApplication? {
        let n = NSWindow.windowNumber(at: toCocoa(p), belowWindowWithWindowNumber: 0)
        if n > 0,
           let info = CGWindowListCopyWindowInfo([.optionIncludingWindow], CGWindowID(n)) as? [[String: Any]],
           let pid = info.first?[kCGWindowOwnerPID as String] as? pid_t,
           let app = NSRunningApplication(processIdentifier: pid) {
            return app
        }
        return NSWorkspace.shared.frontmostApplication
    }

    private func openMenu(at p: CGPoint) {
        let id = targetApp?.bundleIdentifier
        actions = MenuConfigStore.shared.actions(for: targetApp)
        let appName = MenuConfigStore.shared.appConfig(for: id).name.flatMap { $0 == "Any other app" ? nil : $0 }
            ?? targetApp?.localizedName ?? ""
        let c = toCocoa(p)
        let d = RoundMenuDrawView.diameter

        // Centre the menu on the press, but keep it fully on the screen.
        let screen = NSScreen.screens.first { NSMouseInRect(c, $0.frame, false) } ?? NSScreen.main
        var x = c.x - d / 2
        var y = c.y - d / 2
        if let vf = screen?.visibleFrame {
            x = min(max(x, vf.minX), vf.maxX - d)
            y = min(max(y, vf.minY), vf.maxY - d)
        }
        let frame = NSRect(x: x, y: y, width: d, height: d)

        let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .popUpMenu
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let view = RoundMenuDrawView(frame: NSRect(origin: .zero, size: frame.size))
        view.actions = actions
        view.appName = appName
        panel.contentView = view
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.12
            panel.animator().alphaValue = 1
        }
        self.panel = panel
        drawView = view
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        writeLog("[global-hold] menu opened over \(targetApp?.localizedName ?? "?") (\(id ?? "no bundle id")): "
                 + actions.map { $0.name }.joined(separator: ", "))
    }

    private func closeMenu() {
        panel?.orderOut(nil)
        panel = nil
        drawView = nil
    }

    private func select(_ index: Int?) {
        guard let view = drawView, view.highlighted != index else { return }
        view.highlighted = index
        // A small trackpad click each time the selection moves to a new button.
        if index != nil {
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        }
    }

    // Picks a button by direction from where you pressed, so you only need to slide towards it.
    // Staying within the dead zone around the press point means nothing is selected (cancel).
    private func selectionIndex(_ p: CGPoint) -> Int? {
        guard !actions.isEmpty else { return nil }
        let start = toCocoa(downPoint)
        let now = toCocoa(p)
        let dx = now.x - start.x
        let dy = now.y - start.y
        if hypot(dx, dy) < deadZone { return nil }
        let angle = atan2(dy, dx)
        var best = 0
        var bestDiff = CGFloat.greatestFiniteMagnitude
        for i in actions.indices {
            var diff = abs(angle - RoundMenuDrawView.angle(i, count: actions.count))
            diff = diff.truncatingRemainder(dividingBy: 2 * .pi)
            if diff > .pi { diff = 2 * .pi - diff }
            if diff < bestDiff {
                bestDiff = diff
                best = i
            }
        }
        return best
    }

    private func run(_ index: Int?) {
        guard let i = index, i < actions.count else {
            writeLog("[global-hold] lifted near the centre: cancelled")
            return
        }
        let action = actions[i]
        if action.kind == .screenshot {
            writeLog("[global-hold] Screenshot")
            Screenshotter.shared.begin(at: toCocoa(downPoint))
            return
        }
        let app = targetApp
        // The app under the finger may not be in front (the press never reached it), so bring it forward first.
        let needsActivate = app.map { !$0.isActive } ?? false
        if needsActivate { app?.activate() }
        let delay: TimeInterval = needsActivate ? 0.15 : 0
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            if action.kind == .menuItem, let pid = app?.processIdentifier {
                // Press the real menu item; if it can't be found, fall back to its shortcut.
                DispatchQueue.global(qos: .userInitiated).async {
                    let ok = AutoMenus.press(path: action.menuPath, pid: pid)
                    DispatchQueue.main.async {
                        if ok {
                            writeLog("[global-hold] pressed menu item \(action.menuPath.joined(separator: " > "))")
                        } else if action.hasShortcut {
                            writeLog("[global-hold] menu item not found, sending its shortcut instead")
                            postKey(action.keyCode, flags: action.flags)
                        } else {
                            writeLog("[global-hold] menu item \(action.menuPath.joined(separator: " > ")) not available right now")
                            NSSound.beep()
                        }
                    }
                }
            } else {
                postKey(action.keyCode, flags: action.flags)
            }
        }
        writeLog("[global-hold] \(action.name) -> \(app?.localizedName ?? "front app")")
    }
}
