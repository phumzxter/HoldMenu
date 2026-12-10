import AppKit

// A thin pink ring that fills under the finger while you hold, so you know the menu is coming.
// It waits a moment before showing, so ordinary clicks never see it.
final class HoldRing {
    static let shared = HoldRing()
    private let size: CGFloat = 46
    private var panel: NSPanel?
    private var pending: DispatchWorkItem?

    // `at` is in Cocoa screen coordinates; the ring completes after `duration` seconds from now.
    func start(at p: NSPoint, duration: TimeInterval) {
        stop()
        guard Prefs.holdRing else { return }
        let delay = min(0.2, duration * 0.4)
        let work = DispatchWorkItem { [weak self] in self?.show(at: p, fill: duration - delay) }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    func stop() {
        pending?.cancel()
        pending = nil
        guard let panel = panel else { return }
        self.panel = nil
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.1
            panel.animator().alphaValue = 0
        }, completionHandler: { panel.orderOut(nil) })
    }

    private func show(at p: NSPoint, fill: TimeInterval) {
        let frame = NSRect(x: p.x - size / 2, y: p.y - size / 2, width: size, height: size)
        let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .popUpMenu
        panel.ignoresMouseEvents = true
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let v = NSView(frame: NSRect(origin: .zero, size: frame.size))
        v.wantsLayer = true
        let r = size / 2 - 5
        let path = CGPath(ellipseIn: CGRect(x: size / 2 - r, y: size / 2 - r, width: 2 * r, height: 2 * r), transform: nil)

        let track = CAShapeLayer()
        track.path = path
        track.fillColor = nil
        track.strokeColor = NSColor(white: 0.5, alpha: 0.3).cgColor
        track.lineWidth = 3
        track.shadowColor = NSColor.black.cgColor
        track.shadowOpacity = 0.0
        track.shadowRadius = 2
        track.shadowOffset = .zero

        let arc = CAShapeLayer()
        arc.path = path
        arc.fillColor = nil
        arc.strokeColor = Prefs.accent.cgColor
        arc.lineWidth = 3
        arc.lineCap = .round
        // Start at the top and run clockwise.
        arc.frame = v.bounds
        arc.transform = CATransform3DConcat(CATransform3DMakeScale(-1, 1, 1), CATransform3DMakeRotation(-.pi / 2, 0, 0, 1))
        arc.strokeEnd = 1
        let a = CABasicAnimation(keyPath: "strokeEnd")
        a.fromValue = 0
        a.toValue = 1
        a.duration = max(0.05, fill)
        a.timingFunction = CAMediaTimingFunction(name: .easeIn)
        arc.add(a, forKey: "fill")

        v.layer?.addSublayer(track)
        v.layer?.addSublayer(arc)
        panel.contentView = v
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.08
            panel.animator().alphaValue = 1
        }
        self.panel = panel
    }
}


