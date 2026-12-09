import AppKit

// Global mode: press and hold still (0.5 s) anywhere, in any app, and a round menu opens under the pointer.
// Keep holding, slide towards an action, and release to run it in the app in front.
//
// How it works: a system event tap sees every left click before the app does. A press is held back
// for up to 0.5 s. If it is released or dragged before then, the press is replayed to the app as normal,
// so ordinary clicks and drags still work. If it stays still, the app never sees it and the menu opens.
// Needs Accessibility permission for the app that launched it.

// Marks events we replay, so our own tap lets them through.
private let replayMarker: Int64 = 0x5450_4F50

private func globalTapCallback(proxy: CGEventTapProxy, type: CGEventType,
                               event: CGEvent, refcon: UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? {
    GlobalHold.shared.handle(type: type, event: event)
}

// MARK: - Actions

struct MenuAction {
    let label: String       // short text on the button
    let name: String        // longer text shown in the centre and in the log
    let keyCode: CGKeyCode
    let shift: Bool
}

// Key codes: A=0 F=3 Z=6 C=8 V=9 W=13 R=15 T=17 ]=30 [=33
// Six actions, clockwise from the top: top, upper right, lower right, bottom, lower left, upper left.
let browserActions: [MenuAction] = [
    MenuAction(label: "New", name: "New tab", keyCode: 17, shift: false),
    MenuAction(label: "Tab ▶", name: "Next tab", keyCode: 30, shift: true),
    MenuAction(label: "Reload", name: "Reload", keyCode: 15, shift: false),
    MenuAction(label: "Close", name: "Close tab", keyCode: 13, shift: false),
    MenuAction(label: "Reopen", name: "Reopen closed tab", keyCode: 17, shift: true),
    MenuAction(label: "◀ Tab", name: "Previous tab", keyCode: 33, shift: true),
]

let generalActions: [MenuAction] = [
    MenuAction(label: "Copy", name: "Copy", keyCode: 8, shift: false),
    MenuAction(label: "Paste", name: "Paste", keyCode: 9, shift: false),
    MenuAction(label: "Find", name: "Find", keyCode: 3, shift: false),
    MenuAction(label: "Undo", name: "Undo", keyCode: 6, shift: false),
    MenuAction(label: "Redo", name: "Redo", keyCode: 6, shift: true),
    MenuAction(label: "Select all", name: "Select all", keyCode: 0, shift: false),
]

let browserBundleIDsForMenu: Set<String> = [
    "com.apple.Safari", "com.google.Chrome", "company.thebrowser.Browser",
    "org.mozilla.firefox", "com.microsoft.edgemac", "com.brave.Browser",
]

func actionsForFrontApp() -> [MenuAction] {
    let id = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
    return browserBundleIDsForMenu.contains(id) ? browserActions : generalActions
}

// Sends a Cmd (+ Shift) shortcut to whichever app is in front.
func postKeyToFrontApp(_ keyCode: CGKeyCode, shift: Bool) {
    var flags: CGEventFlags = [.maskCommand]
    if shift { flags.insert(.maskShift) }
    guard let down = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: true),
          let up = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: false) else { return }
    down.flags = flags
    up.flags = flags
    down.post(tap: .cghidEventTap)
    up.post(tap: .cghidEventTap)
}

// MARK: - Drawing

// Draws the round menu: dark disc, six round buttons, the selected one in blue, its name in the centre.
final class RoundMenuDrawView: NSView {
    static let diameter: CGFloat = 250
    static let ringRadius: CGFloat = 84
    static let buttonSize: CGFloat = 68

    var actions: [MenuAction] = []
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

        let attrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: NSColor.white,
            .font: NSFont.systemFont(ofSize: 11, weight: .semibold)
        ]
        let s = Self.buttonSize
        for (i, action) in actions.enumerated() {
            let c = buttonCenter(i)
            let selected = (i == highlighted)
            (selected ? NSColor.systemBlue : NSColor(calibratedWhite: 0.26, alpha: 1)).setFill()
            let grow: CGFloat = selected ? 6 : 0   // the selected button grows a little
            NSBezierPath(ovalIn: NSRect(x: c.x - s / 2 - grow / 2, y: c.y - s / 2 - grow / 2,
                                        width: s + grow, height: s + grow)).fill()
            let text = action.label as NSString
            let size = text.size(withAttributes: attrs)
            text.draw(at: NSPoint(x: c.x - size.width / 2, y: c.y - size.height / 2), withAttributes: attrs)
        }

        // Centre: the selected action's name, or a hint.
        let centreText: String
        let centreColor: NSColor
        if let i = highlighted, i < actions.count {
            centreText = actions[i].name
            centreColor = .white
        } else {
            centreText = "slide + lift"
            centreColor = NSColor.white.withAlphaComponent(0.6)
        }
        let centreAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: centreColor,
            .font: NSFont.systemFont(ofSize: 11, weight: .semibold)
        ]
        let ct = centreText as NSString
        let cs = ct.size(withAttributes: centreAttrs)
        ct.draw(at: NSPoint(x: bounds.midX - cs.width / 2, y: bounds.midY - cs.height / 2), withAttributes: centreAttrs)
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

    private let holdDuration: TimeInterval = 0.5
    private let moveTolerance: CGFloat = 30   // movement allowed before the menu opens
    private let deadZone: CGFloat = 28        // lift this close to where you pressed = cancel

    var isRunning: Bool { tap != nil }

    func start() -> Bool {
        guard tap == nil else { return true }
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
        writeLog("[global-hold] ON: press and hold the trackpad still for 0.5 s in any app")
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
            // Clicks on this app's own windows are left alone; the test window has its own hold handling.
            if panel == nil && isOverOwnWindow(event.location) { return pass }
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
        let t = Timer(timeInterval: holdDuration, repeats: false) { [weak self] _ in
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

    private func openMenu(at p: CGPoint) {
        actions = actionsForFrontApp()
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
        writeLog("[global-hold] menu opened over \(NSWorkspace.shared.frontmostApplication?.localizedName ?? "?")")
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
        let app = NSWorkspace.shared.frontmostApplication?.localizedName ?? "?"
        guard let i = index, i < actions.count else {
            writeLog("[global-hold] lifted near the centre: cancelled")
            return
        }
        let action = actions[i]
        postKeyToFrontApp(action.keyCode, shift: action.shift)
        writeLog("[global-hold] \(action.name) -> \(app)")
    }
}
