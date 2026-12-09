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

// Which button is picked: one on the inner ring, or one on the outer ring.
enum RingPick: Equatable {
    case inner(Int)
    case outer(Int)
}

// Draws the round menu: dark disc, round buttons, the selected one in blue, its name in the centre.
// With an outer ring, a few faint dots outside the disc show it's there; it fades in fully as your
// finger slides past the inner buttons.
class RoundMenuDrawView: NSView {
    static let diameter: CGFloat = 250          // the inner disc
    static let ringRadius: CGFloat = 84
    static let buttonSize: CGFloat = 68
    static let outerRadius: CGFloat = 156
    static let outerButtonSize: CGFloat = 54
    static let fullDiameter: CGFloat = 2 * (outerRadius + outerButtonSize / 2 + 8)
    // How far from the press a slide reaches the outer ring, and where it starts fading in.
    static let outerReach: CGFloat = 132
    static let outerRevealStart: CGFloat = 70

    var actions: [MenuAction] = []
    var outer: [MenuAction] = []
    var appName = ""
    var highlighted: Int? {
        didSet { if highlighted != oldValue { needsDisplay = true } }
    }
    var outerHighlighted: Int? {
        didSet { if outerHighlighted != oldValue { needsDisplay = true } }
    }
    var outerReveal: CGFloat = 0 {   // 0 = hinted, 1 = fully shown
        didSet { if abs(outerReveal - oldValue) > 0.02 { needsDisplay = true } }
    }

    // Angle of button i, in radians: the first one at the top, then clockwise.
    static func angle(_ i: Int, count: Int) -> CGFloat {
        CGFloat.pi / 2 - CGFloat(i) * (2 * CGFloat.pi / CGFloat(count))
    }

    // The nearest of `count` buttons to an angle.
    static func nearest(_ angle: CGFloat, count: Int) -> Int {
        var best = 0
        var bestDiff = CGFloat.greatestFiniteMagnitude
        for i in 0..<count {
            var diff = abs(angle - Self.angle(i, count: count)).truncatingRemainder(dividingBy: 2 * .pi)
            if diff > .pi { diff = 2 * .pi - diff }
            if diff < bestDiff { bestDiff = diff; best = i }
        }
        return best
    }

    // Picks by direction and distance from the press. Too close = nothing (cancel).
    static func pick(dx: CGFloat, dy: CGFloat, inner: Int, outer: Int, deadZone: CGFloat) -> RingPick? {
        let d = hypot(dx, dy)
        if d < deadZone || inner == 0 { return nil }
        let a = atan2(dy, dx)
        if outer > 0 && d >= outerReach { return .outer(nearest(a, count: outer)) }
        return .inner(nearest(a, count: inner))
    }

    var center: NSPoint { NSPoint(x: bounds.midX, y: bounds.midY) }

    func buttonCenter(_ i: Int) -> NSPoint {
        let a = Self.angle(i, count: actions.count)
        return NSPoint(x: center.x + Self.ringRadius * cos(a), y: center.y + Self.ringRadius * sin(a))
    }

    func outerCenter(_ i: Int) -> NSPoint {
        let a = Self.angle(i, count: outer.count)
        return NSPoint(x: center.x + Self.outerRadius * cos(a), y: center.y + Self.outerRadius * sin(a))
    }

    private func labelAttrs(size: CGFloat, alpha: CGFloat = 1) -> [NSAttributedString.Key: Any] {
        let para = NSMutableParagraphStyle()
        para.alignment = .center
        para.lineBreakMode = .byWordWrapping
        para.maximumLineHeight = size + 2
        return [.foregroundColor: NSColor.white.withAlphaComponent(alpha),
                .font: NSFont.systemFont(ofSize: size, weight: .semibold),
                .paragraphStyle: para]
    }

    // Up to two lines, centred on a point.
    private func drawLabel(_ s: String, at c: NSPoint, width w: CGFloat, attrs: [NSAttributedString.Key: Any]) {
        let text = s as NSString
        let box = text.boundingRect(with: NSSize(width: w, height: 40), options: [.usesLineFragmentOrigin], attributes: attrs)
        text.draw(with: NSRect(x: c.x - w / 2, y: c.y - ceil(box.height) / 2, width: w, height: ceil(box.height)),
                  options: [.usesLineFragmentOrigin], attributes: attrs)
    }

    override func draw(_ dirtyRect: NSRect) {
        // Outer ring first, so the inner disc sits on top of it.
        if !outer.isEmpty {
            let r = outerReveal
            if r > 0.01 {
                let band = NSBezierPath(ovalIn: NSRect(x: center.x - Self.fullDiameter / 2 + 2, y: center.y - Self.fullDiameter / 2 + 2,
                                                       width: Self.fullDiameter - 4, height: Self.fullDiameter - 4))
                NSColor(calibratedWhite: 0.08, alpha: 0.86 * r).setFill()
                band.fill()
                NSColor.white.withAlphaComponent(0.18 * r).setStroke()
                band.lineWidth = 1
                band.stroke()
            }
            let s = Self.outerButtonSize
            let attrs = labelAttrs(size: 9.5, alpha: r)
            for i in outer.indices {
                let c = outerCenter(i)
                let selected = (i == outerHighlighted)
                if r <= 0.01 {
                    // Hint: a small dot where each outer button will appear.
                    NSColor(calibratedWhite: 0.15, alpha: 0.55).setFill()
                    NSBezierPath(ovalIn: NSRect(x: c.x - 3.5, y: c.y - 3.5, width: 7, height: 7)).fill()
                    continue
                }
                (selected ? NSColor.systemBlue : NSColor(calibratedWhite: 0.24, alpha: r)).setFill()
                let grow: CGFloat = selected ? 6 : 0
                NSBezierPath(ovalIn: NSRect(x: c.x - s / 2 - grow / 2, y: c.y - s / 2 - grow / 2, width: s + grow, height: s + grow)).fill()
                drawLabel(outer[i].label, at: c, width: s - 4, attrs: attrs)
            }
        }

        let d = Self.diameter
        let disc = NSBezierPath(ovalIn: NSRect(x: center.x - d / 2 + 1, y: center.y - d / 2 + 1, width: d - 2, height: d - 2))
        NSColor(calibratedWhite: 0.10, alpha: 0.93).setFill()
        disc.fill()
        NSColor.white.withAlphaComponent(0.22).setStroke()
        disc.lineWidth = 1
        disc.stroke()

        // Fewer buttons get a little more room; eight still fit.
        let s = actions.count > 6 ? Self.buttonSize - 10 : Self.buttonSize
        let attrs = labelAttrs(size: actions.count > 6 ? 10 : 11)
        for (i, action) in actions.enumerated() {
            let c = buttonCenter(i)
            let selected = (i == highlighted)
            (selected ? NSColor.systemBlue : NSColor(calibratedWhite: 0.26, alpha: 1)).setFill()
            let grow: CGFloat = selected ? 6 : 0   // the selected button grows a little
            NSBezierPath(ovalIn: NSRect(x: c.x - s / 2 - grow / 2, y: c.y - s / 2 - grow / 2,
                                        width: s + grow, height: s + grow)).fill()
            drawLabel(action.label, at: c, width: s - 6, attrs: attrs)
        }

        // Centre: the selected action's name, or the app's name and a hint.
        let main: String
        let sub: String?
        if let i = highlighted, i < actions.count {
            main = actions[i].name
            sub = nil
        } else if let i = outerHighlighted, i < outer.count {
            main = outer[i].name
            sub = nil
        } else {
            main = appName
            sub = outer.isEmpty ? "slide + lift" : "slide further for more"
        }
        let mainAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: NSColor.white,
            .font: NSFont.systemFont(ofSize: 11, weight: .semibold)
        ]
        let subAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: NSColor.white.withAlphaComponent(0.55),
            .font: NSFont.systemFont(ofSize: 9.5, weight: .regular)
        ]
        let m = main as NSString
        let ms = m.size(withAttributes: mainAttrs)
        if let sub = sub {
            let sb = sub as NSString
            let ss = sb.size(withAttributes: subAttrs)
            m.draw(at: NSPoint(x: center.x - ms.width / 2, y: center.y + 1), withAttributes: mainAttrs)
            sb.draw(at: NSPoint(x: center.x - ss.width / 2, y: center.y - ss.height - 1), withAttributes: subAttrs)
        } else {
            m.draw(at: NSPoint(x: center.x - ms.width / 2, y: center.y - ms.height / 2), withAttributes: mainAttrs)
        }
    }
}

// A small label that shows which action a flick ran, then fades.
final class FlickBadge {
    static let shared = FlickBadge()
    private var panel: NSPanel?
    private var hide: DispatchWorkItem?

    func show(_ text: String, near p: NSPoint) {
        hide?.cancel()
        panel?.orderOut(nil)
        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 13, weight: .semibold),
                                                    .foregroundColor: NSColor.white]
        let size = (text as NSString).size(withAttributes: attrs)
        let frame = NSRect(x: p.x - size.width / 2 - 14, y: p.y + 26, width: size.width + 28, height: size.height + 12)
        let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.level = .popUpMenu
        panel.ignoresMouseEvents = true
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let v = BadgeView(frame: NSRect(origin: .zero, size: frame.size))
        v.text = text
        v.attrs = attrs
        panel.contentView = v
        panel.orderFrontRegardless()
        self.panel = panel
        let work = DispatchWorkItem { [weak self, weak panel] in
            guard let panel = panel else { return }
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.25
                panel.animator().alphaValue = 0
            }, completionHandler: {
                panel.orderOut(nil)
                if self?.panel === panel { self?.panel = nil }
            })
        }
        hide = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7, execute: work)
    }

    private final class BadgeView: NSView {
        var text = ""
        var attrs: [NSAttributedString.Key: Any] = [:]
        override func draw(_ dirtyRect: NSRect) {
            NSColor.systemBlue.setFill()
            NSBezierPath(roundedRect: bounds, xRadius: bounds.height / 2, yRadius: bounds.height / 2).fill()
            let size = (text as NSString).size(withAttributes: attrs)
            (text as NSString).draw(at: NSPoint(x: (bounds.width - size.width) / 2, y: (bounds.height - size.height) / 2),
                                    withAttributes: attrs)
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
    private var drawTimer: Timer?            // draws the menu a moment after the tick, unless you flick first
    private var armed = false                // held long enough: the app never gets this press
    private var flicking = false             // moved off straight after the tick, so the menu isn't drawn
    private var lastPick: RingPick?
    private var panel: NSPanel?
    private var drawView: RoundMenuDrawView?
    private var actions: [MenuAction] = []
    private var outer: [MenuAction] = []
    private var appName = ""
    private var targetApp: NSRunningApplication?   // the app under the finger when the press started

    private let moveTolerance: CGFloat = 30   // movement allowed before the menu opens
    private let deadZone: CGFloat = 28        // lift this close to where you pressed = cancel
    private let menuDelay: TimeInterval = 0.18
    private let flickDistance: CGFloat = 34   // moving this far before the menu draws = a flick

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
        disarm()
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
            guard panel == nil, !armed else { return nil }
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
                track(event.location)
                return nil
            }
            if armed {
                // Moving off straight after the tick is a flick: the menu never draws.
                if !flicking && distance(event.location) > flickDistance {
                    flicking = true
                    drawTimer?.invalidate()
                    drawTimer = nil
                }
                if flicking { track(event.location) }
                return nil
            }
            if let down = pendingDown {
                if distance(event.location) > moveTolerance {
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
                let pick = selection(event.location)
                closeMenu()
                disarm()
                run(pick)
                return nil
            }
            if armed {
                // Lifted before the menu drew: run whatever the slide points at (a flick), or cancel.
                let pick = selection(event.location)
                let wasFlick = flicking
                disarm()
                if let pick = pick, let action = action(for: pick) {
                    FlickBadge.shared.show(action.name, near: toCocoa(event.location))
                    writeLog("[global-hold] flick\(wasFlick ? "" : " (short)")")
                }
                run(pick)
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
            self.arm()
        }
        RunLoop.main.add(t, forMode: .common)
        holdTimer = t
    }

    private func cancelTimer() {
        holdTimer?.invalidate()
        holdTimer = nil
    }

    // Held long enough: pick the menus, tick, and draw the menu a moment later unless you flick first.
    private func arm() {
        let id = targetApp?.bundleIdentifier
        actions = MenuConfigStore.shared.actions(for: targetApp)
        outer = MenuConfigStore.shared.outerActions(for: targetApp)
        appName = MenuConfigStore.shared.appConfig(for: id).name.flatMap { $0 == "Any other app" ? nil : $0 }
            ?? targetApp?.localizedName ?? ""
        armed = true
        flicking = false
        lastPick = nil
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        guard MenuConfigStore.shared.flickOn else {
            openMenu(at: downPoint)
            return
        }
        let t = Timer(timeInterval: menuDelay, repeats: false) { [weak self] _ in
            guard let self = self, self.armed, !self.flicking, self.panel == nil else { return }
            self.openMenu(at: self.downPoint)
        }
        RunLoop.main.add(t, forMode: .common)
        drawTimer = t
    }

    private func disarm() {
        armed = false
        flicking = false
        lastPick = nil
        drawTimer?.invalidate()
        drawTimer = nil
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

    private func distance(_ p: CGPoint) -> CGFloat {
        hypot(p.x - downPoint.x, p.y - downPoint.y)
    }

    private func openMenu(at p: CGPoint) {
        let c = toCocoa(p)
        let d = outer.isEmpty ? RoundMenuDrawView.diameter : RoundMenuDrawView.fullDiameter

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
        view.outer = outer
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
        writeLog("[global-hold] menu opened over \(targetApp?.localizedName ?? "?") (\(targetApp?.bundleIdentifier ?? "no bundle id")): "
                 + actions.map { $0.name }.joined(separator: ", ")
                 + (outer.isEmpty ? "" : " | outer: " + outer.map { $0.name }.joined(separator: ", ")))
    }

    private func closeMenu() {
        panel?.orderOut(nil)
        panel = nil
        drawView = nil
    }

    // Follows the finger: highlights the picked button, fades the outer ring in, ticks on each change.
    private func track(_ p: CGPoint) {
        let pick = selection(p)
        if let view = drawView {
            let d = distance(p)
            view.outerReveal = max(0, min(1, (d - RoundMenuDrawView.outerRevealStart)
                                            / (RoundMenuDrawView.outerReach - RoundMenuDrawView.outerRevealStart)))
            if case .inner(let i)? = pick { view.highlighted = i } else { view.highlighted = nil }
            if case .outer(let i)? = pick { view.outerHighlighted = i } else { view.outerHighlighted = nil }
        }
        if pick != lastPick {
            lastPick = pick
            if pick != nil { NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now) }
        }
    }

    // Picks a button by direction (and, for the outer ring, distance) from where you pressed,
    // so you only need to slide towards it. Within the dead zone nothing is picked (cancel).
    private func selection(_ p: CGPoint) -> RingPick? {
        let start = toCocoa(downPoint)
        let now = toCocoa(p)
        return RoundMenuDrawView.pick(dx: now.x - start.x, dy: now.y - start.y,
                                      inner: actions.count, outer: outer.count, deadZone: deadZone)
    }

    private func action(for pick: RingPick) -> MenuAction? {
        switch pick {
        case .inner(let i): return i < actions.count ? actions[i] : nil
        case .outer(let i): return i < outer.count ? outer[i] : nil
        }
    }

    private func run(_ pick: RingPick?) {
        guard let pick = pick, let action = action(for: pick) else {
            writeLog("[global-hold] lifted near the centre: cancelled")
            return
        }
        if action.kind == .screenshot {
            writeLog("[global-hold] \(action.name)")
            Screenshotter.shared.begin(at: toCocoa(downPoint), ratio: action.shotRatio)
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
