import AppKit

// Settings chosen in the Settings window, kept in UserDefaults. The round menu reads them each
// time it opens, so a change shows up on the next hold. Behaviour settings left untouched fall
// back to menus.json (and then the built-in defaults).
enum Prefs {
    enum Key {
        static let accent = "accentHex"           // primary: the pick, hold ring and badges
        static let iconMode = "iconColorMode"     // "auto" or "custom"
        static let iconColor = "iconColorHex"     // secondary: icons and names
        static let theme = "theme"                // "system", "light", "dark"
        static let glass = "glassStyle"           // "regular" or "clear"
        static let size = "menuSize"              // "small", "standard", "large"
        static let showAppIcon = "showAppIcon"
        static let holdSeconds = "holdSeconds"
        static let flick = "flick"
        static let autoMenus = "autoMenus"
        static let holdRing = "showHoldRing"
        static let haptics = "haptics"
        static let animations = "animations"
        static let holdForTools = "holdForTools"
        static let triggerKey = "triggerKey"      // "rightOption", "rightCommand", "rightControl", "rightShift", "off"
        static let all = [accent, iconMode, iconColor, theme, glass, size, showAppIcon, holdSeconds,
                          flick, autoMenus, holdRing, haptics, animations, triggerKey, holdForTools]
    }

    static let defaultAccent = "FF4F8B"
    static let accentPresets: [(name: String, hex: String)] = [
        ("Petal", "FF4F8B"), ("Coral", "FF6A3D"), ("Amber", "F5A524"), ("Mint", "2BC48A"),
        ("Sky", "2F9BFF"), ("Indigo", "6366F1"), ("Violet", "A259FF"), ("Graphite", "8E8E93"),
    ]

    private static var d: UserDefaults { .standard }
    private static func bool(_ k: String, _ fallback: Bool) -> Bool { d.object(forKey: k) as? Bool ?? fallback }
    private static func string(_ k: String, _ fallback: String) -> String { d.string(forKey: k) ?? fallback }

    static var accent: NSColor { NSColor(hex: string(Key.accent, defaultAccent)) ?? petalPink }

    // Unpicked icons and labels. nil = follow the light/dark appearance.
    static var iconColor: NSColor? {
        string(Key.iconMode, "auto") == "custom" ? NSColor(hex: string(Key.iconColor, "FFFFFF")) : nil
    }

    static var appearance: NSAppearance? {
        switch string(Key.theme, "system") {
        case "light": return NSAppearance(named: .aqua)
        case "dark": return NSAppearance(named: .darkAqua)
        default: return nil
        }
    }

    static var clearGlass: Bool { string(Key.glass, "regular") == "clear" }

    static var scale: CGFloat {
        switch string(Key.size, "standard") {
        case "small": return 0.85
        case "large": return 1.18
        default: return 1
        }
    }

    static var showAppIcon: Bool { bool(Key.showAppIcon, true) }
    static var holdForTools: Bool { bool(Key.holdForTools, true) }

    // The key you hold to open the menu at the pointer, for people who'd rather not touch the screen.
    struct TriggerKey { let keyCode: Int64; let deviceMask: UInt64; let symbol: String; let name: String }
    static let triggerKeys: [String: TriggerKey] = [
        "rightOption": TriggerKey(keyCode: 61, deviceMask: 0x40, symbol: "Right ⌥", name: "Right Option"),
        "rightCommand": TriggerKey(keyCode: 54, deviceMask: 0x10, symbol: "Right ⌘", name: "Right Command"),
        "rightControl": TriggerKey(keyCode: 62, deviceMask: 0x2000, symbol: "Right ⌃", name: "Right Control"),
        "rightShift": TriggerKey(keyCode: 60, deviceMask: 0x4, symbol: "Right ⇧", name: "Right Shift"),
    ]
    static var triggerKey: TriggerKey? { triggerKeys[string(Key.triggerKey, "rightOption")] }
    static var holdRing: Bool { bool(Key.holdRing, true) }
    static var haptics: Bool { bool(Key.haptics, true) }
    // Off when the user turned animations off here or asked macOS to reduce motion.
    static var animate: Bool {
        bool(Key.animations, true) && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }

    // nil = not set here; use menus.json.
    static var holdSecondsOverride: Double? { d.object(forKey: Key.holdSeconds) as? Double }
    static var flickOverride: Bool? { d.object(forKey: Key.flick) as? Bool }
    static var autoMenusOverride: Bool? { d.object(forKey: Key.autoMenus) as? Bool }

    // Paused from the menu bar until this time (not part of Reset).
    static var pausedUntil: Date? {
        get { (d.object(forKey: "pausedUntil") as? Double).map { Date(timeIntervalSince1970: $0) } }
        set { if let v = newValue { d.set(v.timeIntervalSince1970, forKey: "pausedUntil") } else { d.removeObject(forKey: "pausedUntil") } }
    }
    static var isPaused: Bool { (pausedUntil ?? .distantPast) > Date() }

    static func resetAll() { Key.all.forEach { d.removeObject(forKey: $0) } }

    static func tick(_ pattern: NSHapticFeedbackManager.FeedbackPattern) {
        guard haptics else { return }
        NSHapticFeedbackManager.defaultPerformer.perform(pattern, performanceTime: .now)
    }
}

extension NSColor {
    convenience init?(hex: String) {
        let s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "# "))
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        self.init(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
                  blue: CGFloat(v & 0xFF) / 255, alpha: 1)
    }

    var hexString: String {
        let c = usingColorSpace(.sRGB) ?? self
        return String(format: "%02X%02X%02X", Int(round(c.redComponent * 255)),
                      Int(round(c.greenComponent * 255)), Int(round(c.blueComponent * 255)))
    }
}
