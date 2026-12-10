import AppKit

// The scene every menu preview sits on (Settings, the Menus tab, the welcome): a calm desktop,
// with a couple of soft app windows behind, so the glass has something to blur. Deliberately
// free of the accent colour, so pink only ever means "the thing you're picking".
func makeMenuBackdrop(size: NSSize) -> NSView {
    let appearance = Prefs.appearance ?? NSApp.effectiveAppearance
    let dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    let v = NSView(frame: NSRect(origin: .zero, size: size))
    v.wantsLayer = true
    let w = size.width, h = size.height

    let g = CAGradientLayer()
    g.frame = v.bounds
    g.colors = dark
        ? [NSColor(srgbRed: 0.16, green: 0.20, blue: 0.30, alpha: 1).cgColor,
           NSColor(srgbRed: 0.20, green: 0.30, blue: 0.40, alpha: 1).cgColor,
           NSColor(srgbRed: 0.22, green: 0.38, blue: 0.42, alpha: 1).cgColor]
        : [NSColor(srgbRed: 0.72, green: 0.80, blue: 0.90, alpha: 1).cgColor,
           NSColor(srgbRed: 0.82, green: 0.87, blue: 0.93, alpha: 1).cgColor,
           NSColor(srgbRed: 0.76, green: 0.86, blue: 0.85, alpha: 1).cgColor]
    g.locations = [0, 0.55, 1]
    g.startPoint = CGPoint(x: 0, y: 1)
    g.endPoint = CGPoint(x: 1, y: 0)
    v.layer?.addSublayer(g)

    // Two soft light pools.
    for (x, y, r, a) in [(0.18, 0.80, 0.42, 0.16), (0.88, 0.12, 0.36, 0.12)] {
        let rad = h * r
        let glow = CAGradientLayer()
        glow.type = .radial
        glow.frame = CGRect(x: w * x - rad, y: h * y - rad, width: 2 * rad, height: 2 * rad)
        glow.colors = [NSColor.white.withAlphaComponent(a).cgColor, NSColor.white.withAlphaComponent(0).cgColor]
        glow.startPoint = CGPoint(x: 0.5, y: 0.5)
        glow.endPoint = CGPoint(x: 1, y: 1)
        g.addSublayer(glow)
    }

    // App windows behind the menu: a title bar and a few lines of "content".
    func window(_ r: CGRect, alpha: CGFloat) {
        let win = CALayer()
        win.frame = r
        win.cornerRadius = 10
        win.backgroundColor = (dark ? NSColor(white: 0.13, alpha: alpha) : NSColor(white: 1, alpha: alpha + 0.15)).cgColor
        win.borderWidth = 0.5
        win.borderColor = NSColor.white.withAlphaComponent(dark ? 0.12 : 0.5).cgColor
        win.shadowColor = NSColor.black.cgColor
        win.shadowOpacity = dark ? 0.35 : 0.12
        win.shadowRadius = 12
        win.shadowOffset = CGSize(width: 0, height: -4)
        let bar = CALayer()
        bar.frame = CGRect(x: 0, y: r.height - 22, width: r.width, height: 22)
        bar.backgroundColor = NSColor.white.withAlphaComponent(dark ? 0.05 : 0.35).cgColor
        win.addSublayer(bar)
        for (i, c) in [NSColor.systemRed, .systemYellow, .systemGreen].enumerated() {
            let dot = CALayer()
            dot.frame = CGRect(x: 10 + CGFloat(i) * 13, y: r.height - 15, width: 8, height: 8)
            dot.cornerRadius = 4
            dot.backgroundColor = c.withAlphaComponent(0.8).cgColor
            win.addSublayer(dot)
        }
        let ink = dark ? NSColor.white : NSColor.black
        var y = r.height - 44
        for (i, f) in [0.62, 0.84, 0.48, 0.74, 0.55].enumerated() where y > 14 {
            let line = CALayer()
            line.frame = CGRect(x: 16, y: y, width: (r.width - 32) * f, height: i == 0 ? 9 : 6)
            line.cornerRadius = 3
            line.backgroundColor = ink.withAlphaComponent(i == 0 ? 0.22 : 0.1).cgColor
            win.addSublayer(line)
            y -= i == 0 ? 22 : 15
        }
        g.addSublayer(win)
    }
    window(CGRect(x: w * 0.06, y: h * 0.16, width: w * 0.46, height: h * 0.70), alpha: 0.82)
    window(CGRect(x: w * 0.56, y: h * 0.30, width: w * 0.38, height: h * 0.60), alpha: 0.7)
    return v
}
