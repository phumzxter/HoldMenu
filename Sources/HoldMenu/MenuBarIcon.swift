import AppKit
import SwiftUI

// HoldMenu's own menu bar icon: six petals round a centre dot, the same idea as the round menu.
// A template image, so macOS tints it for light, dark and tinted menu bars.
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
        let c = NSPoint(x: rect.midX, y: rect.midY)
        NSColor.black.setFill()

        // Petals: rounded ovals pointing out from the centre, with a small gap between them.
        let petalW = s * 0.23, petalH = s * 0.32, reach = s * 0.30
        for i in 0..<6 {
            let t = NSAffineTransform()
            t.translateX(by: c.x, yBy: c.y)
            t.rotate(byDegrees: CGFloat(i) * 60 + 90)
            let petal = NSBezierPath(ovalIn: NSRect(x: reach - petalH / 2, y: -petalW / 2, width: petalH, height: petalW))
            petal.transform(using: t as AffineTransform)
            petal.fill()
        }
        let r = s * 0.10
        NSBezierPath(ovalIn: NSRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)).fill()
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
