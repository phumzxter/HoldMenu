import AppKit

// An SF Symbol for each action, so the menu can show icons instead of words.
// menus.json can set "icon" per action; otherwise the action's name is matched against this list
// (first match wins, so more specific names come first). No match: the button shows a short word.
enum MenuIcons {
    private static let table: [(String, String)] = [
        ("screenshot", "camera.viewfinder"),
        ("reopen", "arrow.uturn.backward.circle"),
        ("new private", "eyeglasses"), ("private", "eyeglasses"),
        ("new tab", "plus.square.on.square"), ("new window", "macwindow.badge.plus"),
        ("new folder", "folder.badge.plus"), ("new session", "plus.bubble"), ("new", "plus"),
        ("next tab", "arrow.right.square"), ("previous tab", "arrow.left.square"),
        ("close tab", "xmark"), ("close window", "xmark.square"), ("close", "xmark"),
        ("forward", "chevron.right"), ("back", "chevron.left"),
        ("address", "link"), ("reload", "arrow.clockwise"), ("refresh", "arrow.clockwise"),
        ("zoom in", "plus.magnifyingglass"), ("zoom out", "minus.magnifyingglass"),
        ("zoom to fit", "arrow.up.left.and.arrow.down.right"),
        ("find in files", "doc.text.magnifyingglass"), ("find", "magnifyingglass"),
        ("search history", "clock.arrow.circlepath"), ("search", "magnifyingglass"),
        ("undo", "arrow.uturn.backward"), ("redo", "arrow.uturn.forward"),
        ("copy path", "point.topleft.down.to.point.bottomright.curvepath"),
        ("copy", "doc.on.doc"), ("paste", "doc.on.clipboard"), ("cut", "scissors"),
        ("select all", "checkmark.rectangle.stack"), ("selection mode", "cursorarrow"),
        ("save", "square.and.arrow.down"), ("export", "square.and.arrow.up"), ("share", "square.and.arrow.up"),
        ("quick open", "doc.text"), ("open file", "doc"), ("open", "folder"),
        ("duplicate", "plus.square.on.square"),
        ("play forward", "forward.fill"), ("play reverse", "backward.fill"), ("play", "playpause.fill"),
        ("stop", "stop.fill"), ("split", "scissors"), ("blade", "scissors"),
        ("mark in", "arrow.right.to.line"), ("mark out", "arrow.left.to.line"), ("snap", "magnet"),
        ("interrupt", "escape"), ("switch mode", "arrow.triangle.2.circlepath"), ("submit", "return"),
        ("cancel", "xmark.octagon"), ("previous prompt", "arrow.up"), ("complete", "text.append"),
        ("bigger text", "textformat.size.larger"), ("smaller text", "textformat.size.smaller"),
        ("clear", "eraser"), ("command palette", "command"), ("toggle terminal", "terminal"),
        ("sidebar", "sidebar.left"), ("comment", "text.bubble"), ("go to line", "arrow.right.to.line.compact"),
        ("get info", "info.circle"), ("quick look", "eye"), ("hidden", "eye.slash"),
        ("home", "house"), ("downloads", "arrow.down.circle"), ("bold", "bold"), ("italic", "italic"),
        ("underline", "underline"), ("link", "link"), ("attach", "paperclip"), ("print", "printer"),
        ("bookmark", "bookmark"), ("history", "clock"), ("mute", "speaker.slash"), ("record", "record.circle"),
        ("rotate", "rotate.right"), ("crop", "crop"), ("insert", "plus.rectangle"), ("add", "plus.circle"),
        ("run", "play"), ("build", "hammer"), ("settings", "gearshape"), ("actual size", "1.magnifyingglass"),
        ("plain text", "textformat"), ("wrap", "text.alignleft"), ("send", "paperplane"), ("reply", "arrowshape.turn.up.left"),
    ]

    static func symbolName(for action: MenuAction) -> String? {
        if let s = action.icon, NSImage(systemSymbolName: s, accessibilityDescription: nil) != nil { return s }
        if action.kind == .screenshot { return "camera.viewfinder" }
        let name = action.name.lowercased()
        for (word, symbol) in table where name.hasPrefix(word) || name.contains(" " + word) || name == word {
            if NSImage(systemSymbolName: symbol, accessibilityDescription: nil) != nil { return symbol }
        }
        return nil
    }

    static func image(for action: MenuAction, size: CGFloat) -> NSImage? {
        guard let s = symbolName(for: action),
              let img = NSImage(systemSymbolName: s, accessibilityDescription: action.name) else { return nil }
        let cfg = NSImage.SymbolConfiguration(pointSize: size, weight: .semibold)
            .applying(NSImage.SymbolConfiguration(paletteColors: [.white]))
        return img.withSymbolConfiguration(cfg)
    }
}
