import AppKit

// The round menu in Apple's Liquid Glass (macOS 26 and later).
//
// One small glass disc with plain icons on it. A pink dot glides to the icon you point at, the
// app's own icon sits in the middle and turns into the action's name as you point. Outer-ring
// actions are small glass bubbles that pull out of the disc's edge as you reach for them; a glass
// container merges glass that's close together, so they bead off the disc like drops.
// Older macOS versions use RoundMenuDrawView (frosted, drawn by hand) instead.
@available(macOS 26.0, *)
final class GlassMenuView: RoundMenuDrawView {
    private let root = NSView()
    private var discContent = NSView()
    private var iconViews: [NSView] = []
    private let dot = CALayer()
    private let appIconView = NSImageView()
    private let nameLabel = NSTextField(wrappingLabelWithString: "")
    private var outerBubbles: [NSGlassEffectView] = []
    private var outerIcons: [NSView] = []
    private var outerDots: [CALayer] = []
    private var built = false

    override func draw(_ dirtyRect: NSRect) {}   // everything is real views and layers

    override var highlighted: Int? { didSet { if highlighted != oldValue { refresh(animated: true) } } }
    override var outerHighlighted: Int? { didSet { if outerHighlighted != oldValue { refresh(animated: true) } } }
    override var outerReveal: CGFloat { didSet { layoutOuter() } }
    override func unavailableChanged() { if built { refresh(animated: true) } }

    // Call once the actions are set.
    func build() {
        guard !built else { return }
        built = true
        wantsLayer = true
        let d = Self.diameter
        let c = NSPoint(x: bounds.midX, y: bounds.midY)

        let container = NSGlassEffectContainerView(frame: bounds)
        container.spacing = 0    // each piece of glass stays its own shape
        root.frame = bounds
        container.contentView = root
        addSubview(container)

        // Outer bubbles first, so the disc sits above them.
        for (i, action) in outer.enumerated() {
            let s = Self.outerButtonSize
            let g = NSGlassEffectView(frame: NSRect(x: 0, y: 0, width: s, height: s))
            g.cornerRadius = s / 2
            g.style = Prefs.clearGlass ? .clear : .regular
            let content = NSView(frame: g.bounds)
            content.wantsLayer = true
            let pick = CALayer()
            pick.frame = content.bounds.insetBy(dx: 2, dy: 2)
            pick.cornerRadius = (s - 4) / 2
            pick.backgroundColor = Prefs.accent.cgColor
            pick.opacity = 0
            pick.shadowColor = Prefs.accent.cgColor
            pick.shadowOpacity = 0.35
            pick.shadowRadius = 6
            pick.shadowOffset = .zero
            content.layer?.addSublayer(pick)
            outerDots.append(pick)
            let icon = Self.iconView(for: action, box: s, iconSize: 12.5 * Prefs.scale)
            content.addSubview(icon)
            g.contentView = content
            g.isHidden = true
            root.addSubview(g)
            outerBubbles.append(g)
            outerIcons.append(icon)
            _ = i
        }

        let disc = NSGlassEffectView(frame: NSRect(x: c.x - d / 2, y: c.y - d / 2, width: d, height: d))
        disc.cornerRadius = d / 2
        disc.style = Prefs.clearGlass ? .clear : .regular
        discContent = NSView(frame: disc.bounds)
        discContent.wantsLayer = true
        disc.contentView = discContent
        root.addSubview(disc)

        // The pink dot that follows your pick.
        let ds = Self.buttonSize
        let dotSize = ds - 2
        dot.bounds = CGRect(x: 0, y: 0, width: dotSize, height: dotSize)
        dot.cornerRadius = dotSize / 2
        dot.backgroundColor = Prefs.accent.cgColor
        dot.shadowColor = Prefs.accent.cgColor
        dot.shadowOpacity = 0.35
        dot.shadowRadius = 8
        dot.shadowOffset = .zero
        dot.opacity = 0
        discContent.layer?.addSublayer(dot)

        let dc = NSPoint(x: d / 2, y: d / 2)
        for (i, action) in actions.enumerated() {
            let a = Self.angle(i, count: actions.count)
            let p = NSPoint(x: dc.x + Self.ringRadius * cos(a), y: dc.y + Self.ringRadius * sin(a))
            let v = Self.iconView(for: action, box: ds, iconSize: 16.5 * Prefs.scale)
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
        let w = 2 * (Self.ringRadius - ds / 2) + 8
        nameLabel.frame = NSRect(x: dc.x - w / 2, y: dc.y - 15, width: w, height: 30)
        nameLabel.alignment = .center
        nameLabel.font = .systemFont(ofSize: 12 * Prefs.scale, weight: .semibold)
        nameLabel.textColor = Self.ink
        nameLabel.maximumNumberOfLines = 2
        nameLabel.lineBreakMode = .byTruncatingTail
        nameLabel.allowsDefaultTighteningForTruncation = true
        nameLabel.alphaValue = 0
        discContent.addSubview(nameLabel)

        layoutOuter()
        refresh(animated: false)
    }

    // The picked action pops (grows and glows) just before the menu fades.
    func confirmPick() {
        let target: CALayer?
        if highlighted != nil { target = dot }
        else if let i = outerHighlighted, i < outerDots.count { target = outerDots[i] }
        else { target = nil }
        guard let l = target else { return }
        let pop = CASpringAnimation(keyPath: "transform.scale")
        pop.fromValue = 1
        pop.toValue = 1.28
        pop.mass = 0.4
        pop.stiffness = 400
        pop.damping = 14
        pop.duration = 0.25
        pop.fillMode = .forwards
        pop.isRemovedOnCompletion = false
        l.add(pop, forKey: "pop")
        let glow = CABasicAnimation(keyPath: "shadowRadius")
        glow.toValue = 14
        glow.duration = 0.2
        glow.fillMode = .forwards
        glow.isRemovedOnCompletion = false
        l.add(glow, forKey: "glow")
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
        if let i = highlighted, i < iconViews.count {
            let f = iconViews[i].frame
            let target = CGPoint(x: f.midX, y: f.midY)
            if dot.opacity == 0 {
                // Appearing: put it in place first, then fade in (no slide from elsewhere).
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                dot.position = target
                dot.transform = CATransform3DMakeScale(0.6, 0.6, 1)
                CATransaction.commit()
            }
            CATransaction.begin()
            CATransaction.setAnimationDuration(animated ? 0.14 : 0)
            CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeOut))
            dot.position = target
            dot.transform = CATransform3DIdentity
            dot.opacity = 1
            // Grey, not pink, when it can't run right now.
            dot.backgroundColor = (highlighted.map { unavailable.contains($0) } ?? false)
                ? NSColor.systemGray.withAlphaComponent(0.6).cgColor : Prefs.accent.cgColor
            CATransaction.commit()
        } else {
            CATransaction.begin()
            CATransaction.setAnimationDuration(animated ? 0.1 : 0)
            dot.opacity = 0
            CATransaction.commit()
        }
        // While you point at something, the rest step back a little.
        let anyPick = highlighted != nil || outerHighlighted != nil
        for (i, v) in iconViews.enumerated() {
            Self.tint(v, selected: i == highlighted)
            v.alphaValue = (!anyPick || i == highlighted ? 1 : 0.55) * (unavailable.contains(i) ? 0.35 : 1)
        }
        for (i, g) in outerBubbles.enumerated() {
            let on = i == outerHighlighted
            CATransaction.begin()
            CATransaction.setAnimationDuration(animated ? 0.12 : 0)
            outerDots[i].opacity = on ? 1 : 0
            outerDots[i].backgroundColor = outerUnavailable.contains(i)
                ? NSColor.systemGray.withAlphaComponent(0.6).cgColor : Prefs.accent.cgColor
            CATransaction.commit()
            Self.tint(outerIcons[i], selected: on)
            g.alphaValue = outerAlpha(i)
        }
        let pickedOff = (highlighted.map { unavailable.contains($0) } ?? false)
            || (outerHighlighted.map { outerUnavailable.contains($0) } ?? false)
        let name: String? = (highlighted.flatMap { $0 < actions.count ? actions[$0].name : nil }
            ?? outerHighlighted.flatMap { $0 < outer.count ? outer[$0].name : nil })
            .map { pickedOff ? "\($0)\nnot available" : $0 }
        // With no app icon, the middle shows the app's name until you point at something.
        let restName: String? = appIcon == nil && !appName.isEmpty ? appName : nil
        if let n = name ?? restName { nameLabel.stringValue = n }
        // The app icon gives way at once, so it never shows through the name.
        if name != nil { appIconView.alphaValue = 0 }
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = animated ? 0.12 : 0
            nameLabel.animator().alphaValue = name != nil ? (pickedOff ? 0.6 : 1) : (restName != nil ? 0.6 : 0)
            appIconView.animator().alphaValue = name == nil ? 1 : 0
        }
    }

    // Outer bubbles fade in as they slide out; while you point at something, the others dim.
    private func outerAlpha(_ i: Int) -> CGFloat {
        let reveal = min(1, max(0, outerReveal) * 1.6)
        let anyPick = highlighted != nil || outerHighlighted != nil
        return reveal * (!anyPick || i == outerHighlighted ? 1 : 0.7) * (outerUnavailable.contains(i) ? 0.4 : 1)
    }

    // Outer bubbles slide out from the disc edge to their place as you reach.
    private func layoutOuter() {
        guard built else { return }
        let r = max(0, min(1, outerReveal))
        let c = NSPoint(x: bounds.midX, y: bounds.midY)
        let start = Self.diameter / 2 + Self.outerButtonSize / 2 + 2   // just outside the disc: no blobs
        for (i, g) in outerBubbles.enumerated() {
            let a = Self.angle(i, count: outer.count)
            let dist = start + r * (Self.outerRadius - start)
            let s = Self.outerButtonSize
            g.frame = NSRect(x: c.x + dist * cos(a) - s / 2, y: c.y + dist * sin(a) - s / 2, width: s, height: s)
            g.isHidden = r < 0.02
            g.alphaValue = outerAlpha(i)
        }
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
