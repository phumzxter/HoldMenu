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

// Mouse moves and keystrokes, only while the key's menu or the Tools ring needs them (listen-only).
private func watchTapCallback(proxy: CGEventTapProxy, type: CGEventType,
                              event: CGEvent, refcon: UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? {
    GlobalHold.shared.handleWatched(type: type, event: event)
    return Unmanaged.passUnretained(event)
}

// Esc while the menu is up: cancel, and keep the key from the app.
private func escTapCallback(proxy: CGEventTapProxy, type: CGEventType,
                            event: CGEvent, refcon: UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? {
    if type == .keyDown, event.getIntegerValueField(.keyboardEventKeycode) == 53, GlobalHold.shared.cancelFromKeyboard() {
        return nil
    }
    return Unmanaged.passUnretained(event)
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

// The brand pink used for the picked button.
let petalPink = NSColor(srgbRed: 1.0, green: 0.31, blue: 0.545, alpha: 1)

// Draws the round menu: a small frosted disc with icon buttons, the picked one in pink, and its
// name in the middle. The outer ring stays out of the way: a few faint dots hint at it, and its
// buttons float in only as your finger slides past the inner ring.
class RoundMenuDrawView: NSView {
    // Sizes follow the Menu size setting.
    static var diameter: CGFloat { 156 * Prefs.scale }          // the inner disc
    static var ringRadius: CGFloat { 54 * Prefs.scale }
    static var buttonSize: CGFloat { 34 * Prefs.scale }
    static var outerRadius: CGFloat { 112 * Prefs.scale }
    static var outerButtonSize: CGFloat { 28 * Prefs.scale }
    static var fullDiameter: CGFloat { 2 * (outerRadius + 40 * Prefs.scale) }
    // How far from the press a slide reaches the outer ring, and where it starts fading in.
    static var outerReach: CGFloat { 90 * Prefs.scale }
    static var outerRevealStart: CGFloat { 60 * Prefs.scale }
    // Slide this far past the menu and letting go cancels: a hold that turns into a drag never runs anything.
    static var cancelReach: CGFloat { outerRadius + outerButtonSize / 2 + 48 * Prefs.scale }

    var actions: [MenuAction] = []
    var outer: [MenuAction] = []
    var appName = ""
    var appIcon: NSImage?
    // Actions whose menu item is greyed out in the app right now: drawn faint.
    var unavailable: Set<Int> = [] { didSet { unavailableChanged() } }
    var outerUnavailable: Set<Int> = [] { didSet { unavailableChanged() } }
    func unavailableChanged() {}
    // A word in the middle while nothing is picked ("Keep holding for Tools").
    var hubHint: String? { didSet { if hubHint != oldValue { unavailableChanged() } } }
    // False when a blurred glass view sits behind this one (the live menu); true for the test window.
    var drawsOwnBackground = true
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
        if d < deadZone || inner == 0 || d > cancelReach { return nil }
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

    private func textAttrs(_ size: CGFloat, _ weight: NSFont.Weight, _ alpha: CGFloat) -> [NSAttributedString.Key: Any] {
        let para = NSMutableParagraphStyle()
        para.alignment = .center
        para.lineBreakMode = .byWordWrapping
        para.maximumLineHeight = size + 2
        return [.foregroundColor: NSColor.white.withAlphaComponent(alpha),
                .font: NSFont.systemFont(ofSize: size, weight: weight), .paragraphStyle: para]
    }

    private func drawText(_ s: String, at c: NSPoint, width w: CGFloat, _ attrs: [NSAttributedString.Key: Any]) {
        let t = s as NSString
        let box = t.boundingRect(with: NSSize(width: w, height: 60), options: [.usesLineFragmentOrigin], attributes: attrs)
        let h = min(ceil(box.height), 40)
        t.draw(with: NSRect(x: c.x - w / 2, y: c.y - h / 2, width: w, height: h),
               options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], attributes: attrs)
    }

    // One round button: an icon (with the shape under it for screenshots), or a short word.
    private func drawButton(_ action: MenuAction, at c: NSPoint, size s: CGFloat, selected: Bool,
                            alpha: CGFloat, filled: NSColor, iconSize: CGFloat) {
        let grow: CGFloat = selected ? 5 : 0
        let r = NSRect(x: c.x - (s + grow) / 2, y: c.y - (s + grow) / 2, width: s + grow, height: s + grow)
        let circle = NSBezierPath(ovalIn: r)
        (selected ? Prefs.accent : filled).withAlphaComponent((selected ? 1 : filled.alphaComponent) * alpha).setFill()
        circle.fill()
        if selected {
            // A soft glow around the picked button.
            NSGraphicsContext.saveGraphicsState()
            let glow = NSShadow()
            glow.shadowColor = Prefs.accent.withAlphaComponent(0.55 * alpha)
            glow.shadowBlurRadius = 10
            glow.set()
            circle.fill()
            NSGraphicsContext.restoreGraphicsState()
        }
        if let img = MenuIcons.image(for: action, size: iconSize) {
            let ratio = action.kind == .screenshot ? action.shotRatio : nil
            let isz = img.size
            let lift: CGFloat = ratio == nil ? 0 : 5
            img.draw(in: NSRect(x: c.x - isz.width / 2, y: c.y - isz.height / 2 + lift, width: isz.width, height: isz.height),
                     from: .zero, operation: .sourceOver, fraction: (selected ? 1 : 0.88) * alpha)
            if let ratio = ratio {
                drawText(ratio, at: NSPoint(x: c.x, y: c.y - 9), width: s, textAttrs(7.5, .bold, 0.85 * alpha))
            }
        } else {
            let word = action.label.split(separator: " ").first.map(String.init) ?? action.label
            drawText(String(word.prefix(7)), at: c, width: s - 4, textAttrs(8.5, .semibold, 0.92 * alpha))
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        let d = Self.diameter
        let discRect = NSRect(x: center.x - d / 2, y: center.y - d / 2, width: d, height: d)

        // Outer ring: floating buttons that fade and grow in as you slide out; faint dots until then.
        if !outer.isEmpty {
            let r = outerReveal
            for i in outer.indices {
                let c = outerCenter(i)
                if r < 0.05 {
                    let dot = NSPoint(x: center.x + (d / 2 + 7) * cos(Self.angle(i, count: outer.count)),
                                      y: center.y + (d / 2 + 7) * sin(Self.angle(i, count: outer.count)))
                    NSColor(calibratedWhite: 0.08, alpha: 0.5).setFill()
                    NSBezierPath(ovalIn: NSRect(x: dot.x - 2.5, y: dot.y - 2.5, width: 5, height: 5)).fill()
                    continue
                }
                let s = Self.outerButtonSize * (0.7 + 0.3 * r)
                // Slide the button out from the disc edge to its place.
                let pull = (1 - r) * (Self.outerRadius - d / 2)
                let a = Self.angle(i, count: outer.count)
                let pc = NSPoint(x: c.x - pull * cos(a), y: c.y - pull * sin(a))
                NSGraphicsContext.saveGraphicsState()
                let sh = NSShadow()
                sh.shadowColor = NSColor.black.withAlphaComponent(0.3 * r)
                sh.shadowBlurRadius = 6
                sh.shadowOffset = NSSize(width: 0, height: -2)
                sh.set()
                NSColor(calibratedWhite: 0.13, alpha: 0.94 * r).setFill()
                NSBezierPath(ovalIn: NSRect(x: pc.x - s / 2, y: pc.y - s / 2, width: s, height: s)).fill()
                NSGraphicsContext.restoreGraphicsState()
                drawButton(outer[i], at: pc, size: s, selected: i == outerHighlighted, alpha: r,
                           filled: NSColor(calibratedWhite: 0.13, alpha: 0.94), iconSize: 13)
            }
        }

        // The disc: frosted glass behind (live menu) or a dark fill (test window), with a fine edge.
        let disc = NSBezierPath(ovalIn: discRect.insetBy(dx: 0.5, dy: 0.5))
        NSColor(calibratedWhite: 0.06, alpha: drawsOwnBackground ? 0.86 : 0.5).setFill()
        disc.fill()
        NSColor.white.withAlphaComponent(0.14).setStroke()
        disc.lineWidth = 1
        disc.stroke()

        let s = actions.count > 6 ? Self.buttonSize : Self.buttonSize + 2
        for (i, action) in actions.enumerated() {
            drawButton(action, at: buttonCenter(i), size: s, selected: i == highlighted, alpha: 1,
                       filled: NSColor.white.withAlphaComponent(0.09), iconSize: 13)
        }

        // Middle: the picked action's name, or the app's name.
        let w = 2 * (Self.ringRadius - s / 2) - 8
        if let i = highlighted, i < actions.count {
            drawText(actions[i].name, at: center, width: w, textAttrs(10.5, .semibold, 1))
        } else if let i = outerHighlighted, i < outer.count {
            drawText(outer[i].name, at: center, width: w, textAttrs(10.5, .semibold, 1))
        } else {
            drawText(appName, at: center, width: w, textAttrs(10, .medium, 0.7))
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
            Prefs.accent.setFill()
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
    // Near a screen edge the cursor stops, but a mouse or trackpad keeps reporting movement. That extra
    // movement is added here, so a slice pointing off the screen can still be reached.
    private var edgeOffset = CGPoint.zero
    private var lastLocation = CGPoint.zero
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
    private var swallowUntilUp = false   // cancelled with Esc: eat the rest of this press
    private var escTap: CFMachPort?          // a keyboard tap that only exists while a hold is armed
    private var escSource: CFRunLoopSource?
    private var beyond = false               // slid far past the menu: letting go cancels
    private var holdID = 0                   // which hold an availability check belongs to
    private var unavailable: (inner: Set<Int>, outer: Set<Int>) = ([], [])
    // Keyboard: hold the trigger key (right ⌥ by default) still for a moment and the menu opens at the
    // pointer; move the mouse towards an action and let go of the key (or click) to run it.
    private var keyMode = false { didSet { updateWatching() } }   // the open menu came from the key, not a press
    // The Tools ring stays open after you let go: click (or tap) a tool, Esc or click away to close.
    private var clickMode = false { didSet { updateWatching() } }
    private var menuCentre = NSPoint.zero    // where the open menu's middle really is (it moves away from edges)
    // Keep holding still once the menu is open and it turns into the Tools ring.
    private var stillTimer: Timer?
    private var inTools = false
    private var keyTimer: Timer? { didSet { updateWatching() } }
    // Mouse moves and keystrokes come through a second, listen-only tap that is switched on only while
    // they're needed, so ordinary typing and pointing never pass through HoldMenu.
    private var watchTap: CFMachPort?
    private var watchSource: CFRunLoopSource?
    private var watching = false
    private static let keyHoldSeconds: TimeInterval = 0.3

    private let moveTolerance: CGFloat = 30   // movement allowed before the menu opens
    private var deadZone: CGFloat { 28 * Prefs.scale }   // lift this close to where you pressed = cancel
    private let menuDelay: TimeInterval = 0.18
    private let flickDistance: CGFloat = 34   // moving this far before the menu draws = a flick

    var isRunning: Bool { tap != nil }

    func start() -> Bool {
        guard tap == nil else { return true }
        MenuConfigStore.shared.ensureFile()
        let mask = (CGEventMask(1) << CGEventMask(CGEventType.leftMouseDown.rawValue))
                 | (CGEventMask(1) << CGEventMask(CGEventType.leftMouseUp.rawValue))
                 | (CGEventMask(1) << CGEventMask(CGEventType.leftMouseDragged.rawValue))
                 | (CGEventMask(1) << CGEventMask(CGEventType.flagsChanged.rawValue))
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
        let watchMask = (CGEventMask(1) << CGEventMask(CGEventType.mouseMoved.rawValue))
                      | (CGEventMask(1) << CGEventMask(CGEventType.keyDown.rawValue))
        if let w = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .tailAppendEventTap, options: .listenOnly,
                                     eventsOfInterest: watchMask, callback: watchTapCallback, userInfo: nil) {
            let ws = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, w, 0)
            CFRunLoopAddSource(CFRunLoopGetMain(), ws, .commonModes)
            CGEvent.tapEnable(tap: w, enable: false)
            watchTap = w
            watchSource = ws
        }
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
        if let w = watchTap { CGEvent.tapEnable(tap: w, enable: false); CFMachPortInvalidate(w) }
        if let ws = watchSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), ws, .commonModes) }
        watchTap = nil
        watchSource = nil
        watching = false
        writeLog("[global-hold] OFF")
    }

    private func updateWatching() {
        let need = keyTimer != nil || keyMode || clickMode
        guard need != watching, let w = watchTap else { return }
        watching = need
        CGEvent.tapEnable(tap: w, enable: need)
    }

    func handleWatched(type: CGEventType, event: CGEvent) {
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            if watching, let w = watchTap { CGEvent.tapEnable(tap: w, enable: true) }
        case .keyDown:
            // Another key while the trigger key is down: it's a shortcut being typed (⌥E...), not a hold.
            if keyTimer != nil { cancelKeyTimer() }
        case .mouseMoved:
            if clickMode, panel != nil { lastLocation = event.location; track(event.location) }
            else if keyMode, armed || panel != nil { track(reachPoint(event)) }
        default: break
        }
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

        if swallowUntilUp {
            if type == .leftMouseUp { swallowUntilUp = false; return nil }
            if type == .leftMouseDragged { return nil }
            swallowUntilUp = false   // a new press: the old one's release was lost
        }

        switch type {
        case .flagsChanged:
            triggerKeyChanged(event)
            return pass

        case .leftMouseDown where (keyMode || clickMode) && (armed || panel != nil):
            // A click while the key's menu (or the Tools ring) is open picks.
            if clickMode { lastLocation = event.location; edgeOffset = .zero } else { _ = reachPoint(event) }
            finishKeyMenu()
            swallowUntilUp = true
            return nil

        case .leftMouseDown:
            guard panel == nil, !armed else { return nil }
            cancelKeyTimer()
            if Screenshotter.shared.isActive { return pass }   // dragging out a screenshot area
            if Prefs.isPaused { return pass }
            if !License.shared.allowsUse { License.shared.blockedHold(); return pass }   // trial over: clicks are untouched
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
            edgeOffset = .zero
            lastLocation = event.location
            startTimer()
            return nil   // hold the press back for now

        case .leftMouseDragged:
            let reach = reachPoint(event)
            if panel != nil {
                track(reach)
                return nil
            }
            if armed {
                // Moving off straight after the tick is a flick: the menu never draws.
                if !flicking && distance(reach) > flickDistance {
                    flicking = true
                    drawTimer?.invalidate()
                    drawTimer = nil
                }
                if flicking { track(reach) }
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
            if panel != nil || armed { _ = reachPoint(event) }
            if panel != nil {
                let pick = usable(selection(lastLocation.offset(by: edgeOffset)))
                closeMenu(picked: pick != nil)
                disarm()
                run(pick)
                return nil
            }
            if armed {
                // Lifted before the menu drew: run whatever the slide points at (a flick), or cancel.
                let pick = usable(selection(lastLocation.offset(by: edgeOffset)))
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

    // MARK: Tools ring

    private func startStillTimer() {
        stopStillTimer()
        let started = Date()
        let t = Timer(timeInterval: 0.1, repeats: true) { [weak self] timer in
            guard let self = self, self.panel != nil, self.armed else { timer.invalidate(); return }
            let held = Date().timeIntervalSince(started)
            if held > 0.9 { self.drawView?.hubHint = "Hold for Tools" }
            if held > 2.0 { self.stopStillTimer(); self.swapToTools() }
        }
        RunLoop.main.add(t, forMode: .common)
        stillTimer = t
    }

    private func stopStillTimer() {
        stillTimer?.invalidate()
        stillTimer = nil
        drawView?.hubHint = nil
    }

    // Swaps the open menu for the Tools ring in the same place; the hold (or key) carries on.
    private func swapToTools() {
        guard panel != nil, armed else { return }
        closeMenu()
        actions = MenuConfigStore.resolve(Tool.ring.map(\.config))
        outer = []
        appName = "Tools"
        unavailable = ([], [])
        lastPick = nil
        inTools = true
        Prefs.tick(.levelChange)
        openMenu(at: downPoint)
        writeLog("[global-hold] held still: Tools ring")
    }

    // Opens the Tools ring where the last menu was, once that one has faded.
    private func openToolsRing() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak self] in
            guard let self = self, self.panel == nil, !self.armed else { return }
            self.actions = MenuConfigStore.resolve(Tool.ring.map(\.config))
            self.outer = []
            self.appName = "Tools"
            self.unavailable = ([], [])
            self.armed = true
            self.clickMode = true
            self.lastPick = nil
            self.edgeOffset = .zero
            self.startEscTap()
            self.openMenu(at: self.downPoint)
            writeLog("[global-hold] Tools ring open: click a tool, or Esc")
        }
    }

    // MARK: Keyboard trigger

    private func triggerKeyChanged(_ event: CGEvent) {
        guard let key = Prefs.triggerKey, event.getIntegerValueField(.keyboardEventKeycode) == key.keyCode else {
            // Any other modifier joining in means a shortcut, not a hold.
            if keyTimer != nil { cancelKeyTimer() }
            return
        }
        let isDown = event.flags.rawValue & key.deviceMask != 0
        if isDown {
            guard keyTimer == nil, !keyMode, panel == nil, !armed, pendingDown == nil, tap != nil,
                  !Prefs.isPaused, !Screenshotter.shared.isActive else { return }
            // Only the trigger key on its own.
            let others: CGEventFlags = [.maskCommand, .maskControl, .maskShift, .maskAlternate]
            let held = event.flags.intersection(others)
            let own: CGEventFlags = key.keyCode == 61 ? .maskAlternate : key.keyCode == 54 ? .maskCommand
                : key.keyCode == 62 ? .maskControl : .maskShift
            guard held.subtracting(own).isEmpty else { return }
            let p = CGEvent(source: nil)?.location ?? event.location
            let t = Timer(timeInterval: Self.keyHoldSeconds, repeats: false) { [weak self] _ in
                self?.keyTimer = nil
                self?.armFromKey(at: p)
            }
            RunLoop.main.add(t, forMode: .common)
            keyTimer = t
        } else {
            if keyTimer != nil { cancelKeyTimer(); return }   // just a tap
            if keyMode { finishKeyMenu() }
        }
    }

    private func cancelKeyTimer() {
        keyTimer?.invalidate()
        keyTimer = nil
    }

    private func armFromKey(at start: CGPoint) {
        guard panel == nil, !armed, pendingDown == nil else { return }
        if !License.shared.allowsUse { License.shared.blockedHold(); return }
        // Start where the pointer is now (it may have moved during the short hold).
        let p = CGEvent(source: nil)?.location ?? start
        if isOverOwnWindow(p) { return }
        let app = appUnder(p)
        if let id = app?.bundleIdentifier, systemUIBundleIDs.contains(id) { return }
        if MenuConfigStore.shared.appConfig(for: app?.bundleIdentifier).enabled == false { return }
        targetApp = app
        if let app = app { AutoMenus.shared.prepare(app) }
        downPoint = p
        edgeOffset = .zero
        lastLocation = p
        keyMode = true
        writeLog("[global-hold] opened from the keyboard")
        arm()
    }

    // The key was let go (or the mouse clicked): run what the pointer points at, or cancel near the middle.
    private func finishKeyMenu() {
        var pick = usable(selection(lastLocation.offset(by: edgeOffset)))
        // In the Tools ring, a click well away from the ring closes it.
        if clickMode {
            let p = toCocoa(lastLocation)
            if hypot(p.x - menuCentre.x, p.y - menuCentre.y) > RoundMenuDrawView.diameter / 2 + 30 { pick = nil }
        }
        closeMenu(picked: pick != nil)
        disarm()
        run(pick)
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
        HoldRing.shared.start(at: toCocoa(downPoint), duration: MenuConfigStore.shared.holdSeconds)
    }

    private func cancelTimer() {
        holdTimer?.invalidate()
        holdTimer = nil
        HoldRing.shared.stop()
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
        beyond = false
        startEscTap()
        checkAvailability()
        HoldRing.shared.stop()
        Prefs.tick(.generic)
        guard MenuConfigStore.shared.flickOn, !keyMode else {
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
        stopEscTap()
        stopStillTimer()
        inTools = false
        keyMode = false
        clickMode = false
        beyond = false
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

    // Where the finger would be if the screen had no edge (see edgeOffset).
    private func reachPoint(_ event: CGEvent) -> CGPoint {
        let loc = event.location
        let dx = event.getDoubleValueField(.mouseEventDeltaX), dy = event.getDoubleValueField(.mouseEventDeltaY)
        let movedX = loc.x - lastLocation.x, movedY = loc.y - lastLocation.y
        // The cursor sits on a screen edge and moved less than the device did: it's pinned there.
        let edge = Self.screenEdges(at: loc)
        if edge.x, abs(dx) > abs(movedX) + 0.5, dx * movedX >= 0 { edgeOffset.x += dx - movedX }
        if edge.y, abs(dy) > abs(movedY) + 0.5, dy * movedY >= 0 { edgeOffset.y += dy - movedY }
        lastLocation = loc
        return loc.offset(by: edgeOffset)
    }

    // Whether a point (Quartz coordinates) is on the left/right or top/bottom edge of the screen it's on.
    private static func screenEdges(at p: CGPoint) -> (x: Bool, y: Bool) {
        var count: UInt32 = 0
        var id = CGDirectDisplayID()
        guard CGGetDisplaysWithPoint(p, 1, &id, &count) == .success, count > 0 else { return (true, true) }
        let b = CGDisplayBounds(id)
        return (p.x <= b.minX + 1 || p.x >= b.maxX - 2, p.y <= b.minY + 1 || p.y >= b.maxY - 2)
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
        menuCentre = NSPoint(x: frame.midX, y: frame.midY)

        let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .popUpMenu
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.appearance = Prefs.appearance
        let container = NSView(frame: NSRect(origin: .zero, size: frame.size))
        container.wantsLayer = true
        let view: RoundMenuDrawView
        if #available(macOS 26.0, *) {
            // Liquid Glass.
            let glassView = GlassMenuView(frame: container.bounds)
            glassView.actions = actions
            glassView.outer = outer
            glassView.appName = appName
            glassView.appIcon = Prefs.showAppIcon ? targetApp?.icon : nil
            glassView.build()
            glassView.unavailable = unavailable.inner
            glassView.outerUnavailable = unavailable.outer
            view = glassView
            panel.hasShadow = false   // the glass has its own edge and depth
        } else {
            // Frosted glass behind the disc, the drawing on top.
            let disc = RoundMenuDrawView.diameter
            let glass = NSVisualEffectView(frame: NSRect(x: (d - disc) / 2, y: (d - disc) / 2, width: disc, height: disc))
            glass.material = .hudWindow
            glass.blendingMode = .behindWindow
            glass.state = .active
            glass.appearance = NSAppearance(named: .darkAqua)
            glass.maskImage = NSImage(size: NSSize(width: disc, height: disc), flipped: false) { r in
                NSColor.black.setFill()
                NSBezierPath(ovalIn: r).fill()
                return true
            }
            container.addSubview(glass)
            view = RoundMenuDrawView(frame: container.bounds)
            view.drawsOwnBackground = false
            view.actions = actions
            view.outer = outer
            view.appName = appName
        }
        container.addSubview(view)
        panel.contentView = container
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.1
            panel.animator().alphaValue = 1
        }
        // Bloom: a quick spring from slightly smaller, around the centre.
        if let layer = container.layer, Prefs.animate {
            // Scale about the centre (AppKit keeps a view layer's anchor at its corner).
            let spring = CASpringAnimation(keyPath: "transform")
            spring.fromValue = scaledAboutCentre(0.82, size: d)
            spring.toValue = CATransform3DIdentity
            spring.mass = 0.6
            spring.stiffness = 320
            spring.damping = 18
            spring.duration = spring.settlingDuration
            layer.add(spring, forKey: "bloom")
            if #available(macOS 26.0, *) { (view as? GlassMenuView)?.bloomIcons() }
        }
        self.panel = panel
        drawView = view
        if !clickMode && !inTools && Prefs.holdForTools { startStillTimer() }
        writeLog("[global-hold] menu opened over \(targetApp?.localizedName ?? "?") (\(targetApp?.bundleIdentifier ?? "no bundle id")): "
                 + actions.map { $0.name }.joined(separator: ", ")
                 + (outer.isEmpty ? "" : " | outer: " + outer.map { $0.name }.joined(separator: ", ")))
    }

    private func scaledAboutCentre(_ k: CGFloat, size: CGFloat) -> CATransform3D {
        let t = size / 2 * (1 - k)
        return CATransform3DScale(CATransform3DMakeTranslation(t, t, 0), k, k, 1)
    }

    // A quick fade and shrink rather than vanishing. After a pick, the picked action pops first.
    private func closeMenu(picked: Bool = false) {
        guard let panel = panel else { return }
        let view = drawView
        self.panel = nil
        drawView = nil
        if !Prefs.animate {
            panel.orderOut(nil)
            return
        }
        if picked, #available(macOS 26.0, *), let glass = view as? GlassMenuView {
            glass.confirmPick()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) { [weak self] in self?.fadeOut(panel) }
        } else {
            fadeOut(panel)
        }
    }

    private func fadeOut(_ panel: NSPanel) {
        if let layer = panel.contentView?.layer {
            let size = panel.frame.width
            let shrink = CABasicAnimation(keyPath: "transform")
            shrink.fromValue = CATransform3DIdentity
            shrink.toValue = scaledAboutCentre(0.9, size: size)
            shrink.duration = 0.16
            shrink.timingFunction = CAMediaTimingFunction(name: .easeIn)
            shrink.fillMode = .forwards
            shrink.isRemovedOnCompletion = false
            layer.add(shrink, forKey: "exit")
        }
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.16
            ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
            panel.animator().alphaValue = 0
        }, completionHandler: { panel.orderOut(nil) })
    }

    // Follows the finger: highlights the picked button, fades the outer ring in, ticks on each change.
    private func track(_ p: CGPoint) {
        if stillTimer != nil, distance(p) > deadZone * 0.6 { stopStillTimer() }
        let pick = selection(p)
        if let view = drawView {
            let d = distance(p)
            view.outerReveal = max(0, min(1, (d - RoundMenuDrawView.outerRevealStart)
                                            / (RoundMenuDrawView.outerReach - RoundMenuDrawView.outerRevealStart)))
            if case .inner(let i)? = pick { view.highlighted = i } else { view.highlighted = nil }
            if case .outer(let i)? = pick { view.outerHighlighted = i } else { view.outerHighlighted = nil }
        }
        let isBeyond = hypot(toCocoa(p).x - toCocoa(downPoint).x, toCocoa(p).y - toCocoa(downPoint).y) > RoundMenuDrawView.cancelReach
        if isBeyond != beyond {
            beyond = isBeyond
            if let panel = panel {
                NSAnimationContext.runAnimationGroup { ctx in
                    ctx.duration = 0.15
                    panel.animator().alphaValue = isBeyond ? 0.35 : 1
                }
            }
        }
        if pick != lastPick {
            lastPick = pick
            if pick != nil { Prefs.tick(.alignment) }
        }
    }

    // Asks the app which of the menu's items are greyed out right now (Undo with nothing to undo...),
    // off the main thread; the menu dims them when the answer arrives, usually before it has bloomed.
    private func checkAvailability() {
        holdID += 1
        let id = holdID
        unavailable = ([], [])
        guard let pid = targetApp?.processIdentifier else { return }
        let inner = actions.map { $0.kind == .menuItem ? $0.menuPath : [] }
        let outerPaths = outer.map { $0.kind == .menuItem ? $0.menuPath : [] }
        DispatchQueue.global(qos: .userInteractive).async {
            func greyed(_ paths: [[String]]) -> Set<Int> {
                Set(paths.enumerated().compactMap { i, path in
                    !path.isEmpty && AutoMenus.isEnabled(path: path, pid: pid) == false ? i : nil
                })
            }
            let a = greyed(inner), b = greyed(outerPaths)
            DispatchQueue.main.async { [weak self] in
                guard let self = self, self.holdID == id, self.armed || self.panel != nil else { return }
                self.unavailable = (a, b)
                self.drawView?.unavailable = a
                self.drawView?.outerUnavailable = b
                if !a.isEmpty || !b.isEmpty {
                    writeLog("[global-hold] greyed out right now: " + (a.sorted().map { self.actions[$0].name } + b.sorted().map { self.outer[$0].name }).joined(separator: ", "))
                }
            }
        }
    }

    // Esc pressed while a hold is armed or the menu is up: close it and run nothing.
    func cancelFromKeyboard() -> Bool {
        guard armed || panel != nil else { return false }
        let fromKey = keyMode
        closeMenu()
        disarm()
        swallowUntilUp = !fromKey   // a key menu has no press to swallow
        writeLog("[global-hold] cancelled with Esc")
        return true
    }

    private func startEscTap() {
        guard escTap == nil else { return }
        let mask = CGEventMask(1) << CGEventMask(CGEventType.keyDown.rawValue)
        guard let t = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                        eventsOfInterest: mask, callback: escTapCallback, userInfo: nil) else { return }
        let src = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, t, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), src, .commonModes)
        CGEvent.tapEnable(tap: t, enable: true)
        escTap = t
        escSource = src
    }

    private func stopEscTap() {
        if let t = escTap {
            CGEvent.tapEnable(tap: t, enable: false)
            CFMachPortInvalidate(t)
        }
        if let src = escSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), src, .commonModes) }
        escTap = nil
        escSource = nil
    }

    // Picks a button by direction (and, for the outer ring, distance) from where you pressed,
    // so you only need to slide towards it. Within the dead zone nothing is picked (cancel).
    private func selection(_ p: CGPoint) -> RingPick? {
        let start = clickMode ? menuCentre : toCocoa(downPoint)
        let now = toCocoa(p)
        return RoundMenuDrawView.pick(dx: now.x - start.x, dy: now.y - start.y,
                                      inner: actions.count, outer: outer.count, deadZone: deadZone)
    }

    // A pick on something greyed out in the app runs nothing.
    private func usable(_ pick: RingPick?) -> RingPick? {
        switch pick {
        case .inner(let i)? where unavailable.inner.contains(i):
            writeLog("[global-hold] \(actions[i].name) is greyed out right now: nothing run"); return nil
        case .outer(let i)? where unavailable.outer.contains(i):
            writeLog("[global-hold] \(outer[i].name) is greyed out right now: nothing run"); return nil
        default: return pick
        }
    }

    private func action(for pick: RingPick) -> MenuAction? {
        switch pick {
        case .inner(let i): return i < actions.count ? actions[i] : nil
        case .outer(let i): return i < outer.count ? outer[i] : nil
        }
    }

    private func run(_ pick: RingPick?) {
        guard let pick = pick, let action = action(for: pick) else {
            writeLog("[global-hold] lifted near the centre or far past the menu: cancelled")
            return
        }
        if action.kind == .tool, let tool = action.tool {
            if tool == .tools { openToolsRing(); return }
            let app = targetApp, at = toCocoa(downPoint)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { Tools.shared.run(tool, app: app, at: at) }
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

private extension CGPoint {
    func offset(by o: CGPoint) -> CGPoint { CGPoint(x: x + o.x, y: y + o.y) }
}
