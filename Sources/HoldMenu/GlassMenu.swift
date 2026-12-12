import AppKit

// The round menu in Apple's Liquid Glass (macOS 26 and later), cut into slices like the logo.
//
// Two layers. The inner disc is a hub (the app's icon, or the picked action's name) with a ring of
// slices around it; the slice you point at turns the accent colour and slides out a little. Slide
// further and a second, bigger glass ring grows out from under the disc with the outer actions,
// sliced the same way.
// Older macOS versions use RoundMenuDrawView (frosted, drawn by hand) instead.
@available(macOS 26.0, *)
final class GlassMenuView: RoundMenuDrawView {
    private let root = NSView()
    private var discContent = NSView()
    private var iconViews: [NSView] = []
    private var innerSlices: [CAShapeLayer] = []
    private let appIconView = NSImageView()
    private let nameLabel = NSTextField(wrappingLabelWithString: "")
    private let shortcutLabel = NSTextField(labelWithString: "")
    private var outerDisc: NSGlassEffectView?
    private let outerHolder = NSView()
    private var outerIcons: [NSView] = []
    private var outerSlices: [CAShapeLayer] = []
    private var built = false

    // Slice rings, as distances from the middle.
    static var hubRadius: CGFloat { 38 * Prefs.scale }
    static var innerEdge: CGFloat { diameter / 2 - 4 * Prefs.scale }
    static var outerStart: CGFloat { diameter / 2 + 8 * Prefs.scale }
    static var outerEdge: CGFloat { outerRadius + 26 * Prefs.scale }
    static var outerDiscRadius: CGFloat { outerEdge + 4 * Prefs.scale }
    private static let push: CGFloat = 4   // how far the picked slice slides out

    override func draw(_ dirtyRect: NSRect) {}   // everything is real views and layers

    override var highlighted: Int? { didSet { if highlighted != oldValue { refresh(animated: true) } } }
    override var outerHighlighted: Int? { didSet { if outerHighlighted != oldValue { refresh(animated: true) } } }
    override var outerReveal: CGFloat { didSet { layoutOuter() } }
    override func unavailableChanged() { if built { refresh(animated: true) } }

    // One slice of a ring: a wedge between two radii, with an even gap to its neighbours.
    static func slicePath(center c: CGPoint, index i: Int, count n: Int, from r0: CGFloat, to r1: CGFloat,
                          gap: CGFloat) -> CGPath {
        let a = angle(i, count: n)
        let half = CGFloat.pi / CGFloat(n)
        let h0 = n == 1 ? .pi * 0.999 : max(0.01, half - gap / (2 * r0))
        let h1 = n == 1 ? .pi * 0.999 : max(0.01, half - gap / (2 * r1))
        let p = CGMutablePath()
        p.addArc(center: c, radius: r1, startAngle: a + h1, endAngle: a - h1, clockwise: true)
        p.addArc(center: c, radius: r0, startAngle: a - h0, endAngle: a + h0, clockwise: false)
        p.closeSubpath()
        return p
    }

    private static func sliceLayer(_ path: CGPath, frame: CGRect) -> CAShapeLayer {
        let l = CAShapeLayer()
        l.frame = frame
        l.path = path
        // A stroke in the fill colour rounds the corners; the gap allows for it.
        l.lineWidth = 4
        l.lineJoin = .round
        l.fillColor = idleFill
        l.strokeColor = idleFill
        return l
    }

    private static var idleFill: CGColor { ink.withAlphaComponent(0.075).cgColor }

    // Call once the actions are set.
    func build() {
        guard !built else { return }
        built = true
        wantsLayer = true
        let d = Self.diameter
        let c = NSPoint(x: bounds.midX, y: bounds.midY)
        let gap: CGFloat = 8

        // The outer layer: its own glass, under the disc, grown as you reach.
        if !outer.isEmpty {
            let g = NSGlassEffectView(frame: .zero)
            g.style = Prefs.clearGlass ? .clear : .regular
            let content = NSView()
            content.wantsLayer = true
            content.layer?.masksToBounds = true
            let R = Self.outerDiscRadius
            outerHolder.frame = NSRect(x: 0, y: 0, width: 2 * R, height: 2 * R)
            outerHolder.wantsLayer = true
            let hc = CGPoint(x: R, y: R)
            for (i, action) in outer.enumerated() {
                let l = Self.sliceLayer(Self.slicePath(center: hc, index: i, count: outer.count,
                                                       from: Self.outerStart, to: Self.outerEdge, gap: gap),
                                        frame: outerHolder.bounds)
                outerHolder.layer?.addSublayer(l)
                outerSlices.append(l)
                let s = Self.outerButtonSize
                let a = Self.angle(i, count: outer.count)
                let icon = Self.iconView(for: action, box: s, iconSize: 13 * Prefs.scale)
                icon.frame.origin = NSPoint(x: hc.x + Self.outerRadius * cos(a) - s / 2,
                                            y: hc.y + Self.outerRadius * sin(a) - s / 2)
                outerHolder.addSubview(icon)
                outerIcons.append(icon)
            }
            content.addSubview(outerHolder)
            g.contentView = content
            g.isHidden = true
            addSubview(g)
            outerDisc = g
        }

        let container = NSGlassEffectContainerView(frame: bounds)
        container.spacing = 0
        root.frame = bounds
        container.contentView = root
        addSubview(container)

        let disc = NSGlassEffectView(frame: NSRect(x: c.x - d / 2, y: c.y - d / 2, width: d, height: d))
        disc.cornerRadius = d / 2
        disc.style = Prefs.clearGlass ? .clear : .regular
        discContent = NSView(frame: disc.bounds)
        discContent.wantsLayer = true
        disc.contentView = discContent
        root.addSubview(disc)

        let dc = CGPoint(x: d / 2, y: d / 2)
        for i in actions.indices {
            let l = Self.sliceLayer(Self.slicePath(center: dc, index: i, count: actions.count,
                                                   from: Self.hubRadius, to: Self.innerEdge, gap: gap),
                                    frame: discContent.bounds)
            discContent.layer?.addSublayer(l)
            innerSlices.append(l)
        }

        let ds = Self.buttonSize
        for (i, action) in actions.enumerated() {
            let a = Self.angle(i, count: actions.count)
            let p = NSPoint(x: dc.x + Self.ringRadius * cos(a), y: dc.y + Self.ringRadius * sin(a))
            let v = Self.iconView(for: action, box: ds, iconSize: 16 * Prefs.scale)
            v.frame.origin = NSPoint(x: p.x - ds / 2, y: p.y - ds / 2)
            discContent.addSubview(v)
            iconViews.append(v)
        }

        // Middle: the app's icon, or the picked action's name.
        let iconSize: CGFloat = 26 * Prefs.scale
        appIconView.image = appIcon
        appIconView.imageScaling = .scaleProportionallyUpOrDown
        appIconView.frame = NSRect(x: dc.x - iconSize / 2, y: dc.y - iconSize / 2, width: iconSize, height: iconSize)
        discContent.addSubview(appIconView)
        let w = 2 * Self.hubRadius + 6
        nameLabel.frame = NSRect(x: dc.x - w / 2, y: dc.y - 15, width: w, height: 30)
        nameLabel.alignment = .center
        nameLabel.font = .systemFont(ofSize: 11 * Prefs.scale, weight: .semibold)
        nameLabel.textColor = Self.ink
        nameLabel.maximumNumberOfLines = 2
        nameLabel.lineBreakMode = .byTruncatingTail
        nameLabel.allowsDefaultTighteningForTruncation = true
        nameLabel.alphaValue = 0
        discContent.addSubview(nameLabel)
        shortcutLabel.frame = NSRect(x: dc.x - w / 2, y: dc.y - 25 * Prefs.scale, width: w, height: 13)
        shortcutLabel.alignment = .center
        shortcutLabel.font = .monospacedSystemFont(ofSize: 9 * Prefs.scale, weight: .medium)
        shortcutLabel.maximumNumberOfLines = 2
        shortcutLabel.textColor = Self.ink.withAlphaComponent(0.55)
        shortcutLabel.alphaValue = 0
        discContent.addSubview(shortcutLabel)

        layoutOuter()
        refresh(animated: false)
    }

    // The picked slice pops just before the menu fades.
    func confirmPick() {
        let target: CALayer?
        if let i = highlighted, i < innerSlices.count { target = innerSlices[i] }
        else if let i = outerHighlighted, i < outerSlices.count { target = outerSlices[i] }
        else { target = nil }
        guard let l = target else { return }
        let pop = CASpringAnimation(keyPath: "transform.scale")
        pop.fromValue = 1
        pop.toValue = 1.07
        pop.mass = 0.4
        pop.stiffness = 400
        pop.damping = 14
        pop.duration = 0.25
        pop.fillMode = .forwards
        pop.isRemovedOnCompletion = false
        l.add(pop, forKey: "pop")
    }

    // Icons open outward from the middle one after another, like petals.
    func bloomIcons() {
        let mid = CGPoint(x: Self.diameter / 2, y: Self.diameter / 2)
        let now = CACurrentMediaTime()
        for (i, v) in ([appIconView] + iconViews).enumerated() {
            v.wantsLayer = true
            guard let l = v.layer else { continue }
            let f = v.frame
            let dx = (mid.x - f.midX) * 0.75, dy = (mid.y - f.midY) * 0.75
            let begin = now + 0.02 + Double(i) * 0.014
            let move = CASpringAnimation(keyPath: "transform")
            move.fromValue = CATransform3DMakeTranslation(dx, dy, 0)
            move.toValue = CATransform3DIdentity
            move.mass = 0.5
            move.stiffness = 300
            move.damping = 17
            move.duration = move.settlingDuration
            move.beginTime = begin
            move.fillMode = .backwards
            l.add(move, forKey: "petal")
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 0
            fade.toValue = 1
            fade.duration = 0.14
            fade.beginTime = begin
            fade.fillMode = .backwards
            l.add(fade, forKey: "petalFade")
        }
    }

    private func refresh(animated: Bool) {
        guard built else { return }
        let anyPick = highlighted != nil || outerHighlighted != nil
        CATransaction.begin()
        CATransaction.setAnimationDuration(animated ? 0.14 : 0)
        CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeOut))
        func style(_ l: CAShapeLayer, index i: Int, count n: Int, on: Bool, off: Bool) {
            let fill = on ? (off ? NSColor.systemGray.withAlphaComponent(0.6).cgColor : Prefs.accent.cgColor) : Self.idleFill
            l.fillColor = fill
            l.strokeColor = fill
            let a = Self.angle(i, count: n)
            l.setAffineTransform(on ? CGAffineTransform(translationX: Self.push * cos(a), y: Self.push * sin(a)) : .identity)
            l.shadowColor = Prefs.accent.cgColor
            l.shadowRadius = 8
            l.shadowOffset = .zero
            l.shadowOpacity = on && !off ? 0.35 : 0
        }
        for (i, l) in innerSlices.enumerated() {
            style(l, index: i, count: innerSlices.count, on: i == highlighted, off: unavailable.contains(i))
        }
        for (i, l) in outerSlices.enumerated() {
            style(l, index: i, count: outerSlices.count, on: i == outerHighlighted, off: outerUnavailable.contains(i))
        }
        CATransaction.commit()
        // While you point at something, the rest step back a little.
        for (i, v) in iconViews.enumerated() {
            Self.tint(v, selected: i == highlighted)
            v.alphaValue = (!anyPick || i == highlighted ? 1 : 0.55) * (unavailable.contains(i) ? 0.35 : 1)
            v.layer?.setAffineTransform(i == highlighted
                ? CGAffineTransform(translationX: Self.push * cos(Self.angle(i, count: iconViews.count)),
                                    y: Self.push * sin(Self.angle(i, count: iconViews.count))) : .identity)
        }
        for (i, v) in outerIcons.enumerated() {
            Self.tint(v, selected: i == outerHighlighted)
            v.alphaValue = (!anyPick || i == outerHighlighted ? 1 : 0.6) * (outerUnavailable.contains(i) ? 0.4 : 1)
            let a = Self.angle(i, count: outerIcons.count)
            v.layer?.setAffineTransform(i == outerHighlighted
                ? CGAffineTransform(translationX: Self.push * cos(a), y: Self.push * sin(a)) : .identity)
        }
        let pickedOff = (highlighted.map { unavailable.contains($0) } ?? false)
            || (outerHighlighted.map { outerUnavailable.contains($0) } ?? false)
        let picked: MenuAction? = highlighted.flatMap { $0 < actions.count ? actions[$0] : nil }
            ?? outerHighlighted.flatMap { $0 < outer.count ? outer[$0] : nil }
        let name: String? = picked.map { pickedOff ? "\($0.name)\nnot available" : $0.name }
        // The shortcut under the name, so it's learnt along the way (not for greyed-out picks).
        let shortcut = pickedOff ? nil : picked?.shortcutText ?? (picked == nil ? hubHint : nil)
        if let sc = shortcut { shortcutLabel.stringValue = sc }
        let w = 2 * Self.hubRadius + 6, mid = Self.diameter / 2
        nameLabel.frame = NSRect(x: mid - w / 2, y: mid - 15 + (shortcut != nil ? 5 * Prefs.scale : 0), width: w, height: 30)
        // With no app icon, the middle shows the app's name until you point at something.
        let restName: String? = appIcon == nil && !appName.isEmpty ? appName : nil
        if let n = name ?? restName { nameLabel.stringValue = n }
        // The app icon gives way at once, so it never shows through the name.
        if name != nil { appIconView.alphaValue = 0 }
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = animated ? 0.12 : 0
            nameLabel.animator().alphaValue = name != nil ? (pickedOff ? 0.6 : 1) : (restName != nil ? 0.6 : 0)
            shortcutLabel.animator().alphaValue = shortcut != nil ? 1 : 0
            appIconView.animator().alphaValue = name == nil ? 1 : 0
        }
    }

    // The outer layer grows out from under the disc as you reach, its slices uncovered as it goes.
    private func layoutOuter() {
        guard built, let g = outerDisc else { return }
        let r = max(0, min(1, outerReveal))
        let c = NSPoint(x: bounds.midX, y: bounds.midY)
        let start = Self.diameter / 2
        let rad = start + (Self.outerDiscRadius - start) * (1 - pow(1 - r, 2))
        g.isHidden = r < 0.02
        g.frame = NSRect(x: c.x - rad, y: c.y - rad, width: 2 * rad, height: 2 * rad)
        g.cornerRadius = rad
        g.contentView?.frame = g.bounds
        let R = Self.outerDiscRadius
        outerHolder.frame = NSRect(x: rad - R, y: rad - R, width: 2 * R, height: 2 * R)
        g.alphaValue = min(1, r * 1.6)
    }

    // An icon (with the shape under it for shaped screenshots), or a short word if there's no icon.
    private static func iconView(for action: MenuAction, box: CGFloat, iconSize: CGFloat) -> NSView {
        let v = NSView(frame: NSRect(x: 0, y: 0, width: box, height: box))
        v.wantsLayer = true
        let ratio = action.kind == .screenshot ? action.shotRatio : nil
        if let name = MenuIcons.symbolName(for: action),
           let img = NSImage(systemSymbolName: name, accessibilityDescription: action.name)?
            .withSymbolConfiguration(.init(pointSize: ratio == nil ? iconSize : iconSize - 2.5, weight: .semibold)) {
            let iv = NSImageView(image: img)
            iv.contentTintColor = Self.ink
            let sz = img.size
            iv.frame = NSRect(x: (box - sz.width) / 2, y: (box - sz.height) / 2 + (ratio == nil ? 0 : 4),
                              width: sz.width, height: sz.height)
            v.addSubview(iv)
            if let ratio = ratio {
                let t = NSTextField(labelWithString: ratio)
                t.font = .systemFont(ofSize: 7.5, weight: .heavy)
                t.textColor = Self.ink
                t.alignment = .center
                t.frame = NSRect(x: 0, y: box / 2 - 13, width: box, height: 10)
                v.addSubview(t)
            }
        } else {
            let word = action.label.split(separator: " ").first.map(String.init) ?? action.label
            let t = NSTextField(labelWithString: String(word.prefix(6)))
            t.font = .systemFont(ofSize: 8.5, weight: .semibold)
            t.textColor = Self.ink
            t.alignment = .center
            t.frame = NSRect(x: 0, y: (box - 12) / 2, width: box, height: 12)
            v.addSubview(t)
        }
        return v
    }

    // Unpicked icons and names: the Icon colour setting, or the appearance's own label colour.
    private static var ink: NSColor { Prefs.iconColor ?? .labelColor }

    private static func tint(_ v: NSView, selected: Bool) {
        for sub in v.subviews {
            if let iv = sub as? NSImageView { iv.contentTintColor = selected ? .white : Self.ink }
            if let t = sub as? NSTextField { t.textColor = selected ? .white : Self.ink }
        }
    }
}
