import AppKit
import SwiftUI

// HoldMenu's mark: a ring of six slices round an empty middle, one slice pulled out, the same
// shape as the round menu with an action picked. Drawn in code everywhere it appears: the menu
// bar (one colour), the welcome and What's new screens, and the app icon.
enum SliceLogo {
    // Slice i (0 = top, then clockwise), as a path in a square of side s at the origin.
    static func slice(_ i: Int, size s: CGFloat, inner: CGFloat = 0.17, outer: CGFloat = 0.40,
                      gap: CGFloat = 0.05, pull: CGFloat = 0.05) -> CGPath {
        let n = 6
        let a = CGFloat.pi / 2 - CGFloat(i) * 2 * .pi / CGFloat(n)
        let picked = i == pickedIndex
        let c = CGPoint(x: s / 2 + (picked ? cos(a) * s * pull : 0), y: s / 2 + (picked ? sin(a) * s * pull : 0))
        let r0 = s * inner, r1 = s * outer, g = s * gap
        let half = CGFloat.pi / CGFloat(n)
        let h0 = half - g / (2 * r0), h1 = half - g / (2 * r1)
        let p = CGMutablePath()
        p.addArc(center: c, radius: r1, startAngle: a + h1, endAngle: a - h1, clockwise: true)
        p.addArc(center: c, radius: r0, startAngle: a - h0, endAngle: a + h0, clockwise: false)
        p.closeSubpath()
        return p
    }
    static let pickedIndex = 1   // upper right

    // Draws into the current graphics context, in a square of side `size` at the origin.
    static func draw(size s: CGFloat, ink: NSColor, accent: NSColor, inner: CGFloat = 0.17, outer: CGFloat = 0.40,
                     gap: CGFloat = 0.05) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        for i in 0..<6 {
            ctx.addPath(slice(i, size: s, inner: inner, outer: outer, gap: gap))
            ctx.setFillColor((i == pickedIndex ? accent : ink).cgColor)
            ctx.fillPath()
        }
    }

    // The app icon: a dark rounded square with the mark in white and the picked slice in pink.
    static func appIcon(size s: CGFloat) -> NSImage {
        NSImage(size: NSSize(width: s, height: s), flipped: false) { _ in
            let inset = s * 0.1
            let box = NSRect(x: inset, y: inset, width: s - 2 * inset, height: s - 2 * inset)
            let sq = NSBezierPath(roundedRect: box, xRadius: box.width * 0.225, yRadius: box.width * 0.225)
            NSGraphicsContext.saveGraphicsState()
            let sh = NSShadow()
            sh.shadowBlurRadius = s * 0.025
            sh.shadowOffset = NSSize(width: 0, height: -s * 0.01)
            sh.shadowColor = NSColor(white: 0, alpha: 0.3)
            sh.set()
            NSGradient(colors: [NSColor(srgbRed: 0.19, green: 0.18, blue: 0.27, alpha: 1),
                                NSColor(srgbRed: 0.08, green: 0.08, blue: 0.12, alpha: 1)])!.draw(in: sq, angle: -90)
            NSGraphicsContext.restoreGraphicsState()
            let t = NSAffineTransform()
            t.translateX(by: box.minX + box.width * 0.12, yBy: box.minY + box.width * 0.12)
            t.concat()
            draw(size: box.width * 0.76, ink: NSColor(white: 0.95, alpha: 1), accent: petalPinkNS)
            return true
        }
    }

    // Writes a macOS .iconset folder (for iconutil) with every size the app icon needs.
    static func writeIconset(to dir: String) {
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        for base in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let px = base * scale
                let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
                rep.size = NSSize(width: px, height: px)
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
                appIcon(size: CGFloat(px)).draw(in: NSRect(x: 0, y: 0, width: px, height: px))
                NSGraphicsContext.restoreGraphicsState()
                let name = "icon_\(base)x\(base)\(scale == 2 ? "@2x" : "").png"
                try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: dir + "/" + name))
            }
        }
    }

    static let petalPinkNS = NSColor(srgbRed: 1.0, green: 0.31, blue: 0.55, alpha: 1)
}

// The menu bar icon: the same mark in one colour (a template image, so macOS tints it). The
// pulled-out slice still reads by its shape. A little fuller than the big mark, so it holds up at 16 pt.
enum MenuBarIcon {
    static func image(size: CGFloat = 18) -> NSImage {
        let img = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            draw(in: rect)
            return true
        }
        img.isTemplate = true
        img.accessibilityDescription = "HoldMenu"
        return img
    }

    static func draw(in rect: NSRect) {
        let s = min(rect.width, rect.height)
        NSGraphicsContext.saveGraphicsState()
        let t = NSAffineTransform()
        t.translateX(by: rect.midX - s / 2, yBy: rect.midY - s / 2)
        t.concat()
        SliceLogo.draw(size: s, ink: .black, accent: .black, inner: 0.15, outer: 0.43, gap: 0.075)
        NSGraphicsContext.restoreGraphicsState()
    }
}

// The same mark for SwiftUI screens (the welcome page shows where it sits in the menu bar).
struct MenuBarGlyph: View {
    var size: CGFloat = 16
    var body: some View {
        Image(nsImage: MenuBarIcon.image(size: size))
            .renderingMode(.template)
            .frame(width: size, height: size)
    }
}

// The mark in colour, for the welcome and What's new screens.
struct LogoMark: View {
    var accent: Color
    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height)
            for i in 0..<6 {
                let p = Path(SliceLogo.slice(i, size: s))
                    .applying(CGAffineTransform(scaleX: 1, y: -1).translatedBy(x: 0, y: -s))   // flip to SwiftUI's y-down
                ctx.fill(p, with: .color(i == SliceLogo.pickedIndex ? accent : Color.primary.opacity(0.85)))
            }
        }
    }
}
