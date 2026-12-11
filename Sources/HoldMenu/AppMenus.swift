// Generated from research into each app's most-used actions (keyboard-shortcut pages from Apple and
// each app's maker). Order is clockwise from the top. Entries in menus.json always win over these.

let researchedMenus: [String: AppConfig] = {
    var m: [String: AppConfig] = [:]
    // Mail
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New", name: "New Message", key: "n", modifiers: ["cmd"], icon: "square.and.pencil", path: ["File", "New Message"]),
            ActionConfig(label: "Reply All", name: "Reply All", key: "r", modifiers: ["cmd", "shift"], icon: "arrowshape.turn.up.left.2", path: ["Message", "Reply All"]),
            ActionConfig(label: "Forward", name: "Forward", key: "f", modifiers: ["cmd", "shift"], icon: "arrowshape.turn.up.right", path: ["Message", "Forward"]),
            ActionConfig(label: "Archive", name: "Archive", key: "a", modifiers: ["cmd", "ctrl"], icon: "archivebox", path: ["Message", "Archive"]),
            ActionConfig(label: "Delete", name: "Delete", key: "delete", modifiers: ["cmd"], icon: "trash", path: ["Edit", "Delete"]),
            ActionConfig(label: "Flag", name: "Toggle Flag", key: "l", modifiers: ["cmd", "shift"], icon: "flag", path: ["Message", "Flag", "Toggle Flag"]),
            ActionConfig(label: "Reply", name: "Reply", key: "r", modifiers: ["cmd"], icon: "arrowshape.turn.up.left", path: ["Message", "Reply"]),
            ActionConfig(label: "Get Mail", name: "Get New Mail", key: "n", modifiers: ["cmd", "shift"], icon: "tray.and.arrow.down", path: ["Mailbox", "Get New Mail"]),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Send", name: "Send", key: "d", modifiers: ["cmd", "shift"], icon: "paperplane", path: ["Message", "Send"]),
            ActionConfig(label: "Attach", name: "Attach Files", key: "a", modifiers: ["cmd", "shift"], icon: "paperclip", path: ["File", "Attach Files…"]),
            ActionConfig(label: "Inbox", name: "Go to Inbox", key: "1", modifiers: ["cmd"], icon: "tray", path: ["Mailbox", "Go to Favorite Mailbox", "Inbox"]),
            ActionConfig(label: "Junk", name: "Move to Junk", key: "j", modifiers: ["cmd", "shift"], icon: "xmark.bin", path: ["Message", "Move to Junk"]),
            ActionConfig(label: "Search", name: "Mailbox Search", key: "f", modifiers: ["cmd", "option"], icon: "magnifyingglass", path: ["Edit", "Find", "Mailbox Search"]),
            ActionConfig(label: "Read", name: "Mark as Read/Unread", key: "u", modifiers: ["cmd", "shift"], icon: "envelope.open", path: nil),
            ActionConfig(label: "Unread", name: "Unread Filter", key: "l", modifiers: ["cmd"], icon: "line.3.horizontal.decrease.circle", path: nil),
            ActionConfig(label: "Remind", name: "Remind Me Tomorrow", key: "", modifiers: nil, icon: "clock", path: ["Message", "Remind Me", "Remind Me Tomorrow"]),
        ]
        m["com.apple.mail"] = AppConfig(name: "Mail", enabled: true, actions: inner, more: outer)
    }
    // Messages
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New", name: "New Message", key: "n", modifiers: ["cmd"], icon: "square.and.pencil", path: ["File", "New Message"]),
            ActionConfig(label: "Reply", name: "Reply to Message", key: "r", modifiers: ["cmd"], icon: "arrowshape.turn.up.left", path: ["Edit", "Reply to Message…"]),
            ActionConfig(label: "Next", name: "Next Conversation", key: "tab", modifiers: ["ctrl"], icon: "chevron.down", path: ["Window", "Go to Next Conversation"]),
            ActionConfig(label: "Tapback", name: "Tapback", key: "t", modifiers: ["cmd"], icon: "hand.thumbsup", path: ["Edit", "Tapback Message…"]),
            ActionConfig(label: "Delete", name: "Delete Conversation", key: "", modifiers: nil, icon: "trash", path: ["Conversation", "Delete Conversation…"]),
            ActionConfig(label: "Edit", name: "Edit Last Message", key: "e", modifiers: ["cmd"], icon: "pencil", path: ["Edit", "Edit Last Message…"]),
            ActionConfig(label: "Previous", name: "Previous Conversation", key: "tab", modifiers: ["ctrl", "shift"], icon: "chevron.up", path: ["Window", "Go to Previous Conversation"]),
            ActionConfig(label: "Find", name: "Find", key: "f", modifiers: ["cmd"], icon: "magnifyingglass", path: ["Edit", "Find", "Find…"]),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Later", name: "Send Later", key: "l", modifiers: ["cmd"], icon: "clock", path: ["Edit", "Send Later…"]),
            ActionConfig(label: "Details", name: "Show Details", key: "i", modifiers: ["cmd", "option"], icon: "info.circle", path: ["Conversation", "Show Details"]),
            ActionConfig(label: "Unread", name: "Mark as Unread", key: "u", modifiers: ["cmd", "shift"], icon: "envelope.badge", path: ["Conversation", "Mark as Unread"]),
            ActionConfig(label: "Emoji", name: "Emoji & Symbols", key: "", modifiers: nil, icon: "face.smiling", path: ["Edit", "Emoji & Symbols"]),
            ActionConfig(label: "Read All", name: "Mark All as Read", key: "u", modifiers: ["cmd", "option", "shift"], icon: "envelope.open", path: ["Conversation", "Mark All as Read"]),
            ActionConfig(label: "Send File", name: "Send File", key: "", modifiers: nil, icon: "paperclip", path: ["Conversation", "Send File…"]),
            ActionConfig(label: "FaceTime", name: "FaceTime Video", key: "", modifiers: nil, icon: "video", path: ["Conversation", "FaceTime Video"]),
            ActionConfig(label: "Mute", name: "Hide Alerts", key: "m", modifiers: ["cmd", "option"], icon: "bell.slash", path: nil),
        ]
        m["com.apple.MobileSMS"] = AppConfig(name: "Messages", enabled: true, actions: inner, more: outer)
    }
    // Notes
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New", name: "New Note", key: "n", modifiers: ["cmd"], icon: "square.and.pencil", path: ["File", "New Note"]),
            ActionConfig(label: "Checklist", name: "Checklist", key: "l", modifiers: ["cmd", "shift"], icon: "checklist", path: ["Format", "Checklist"]),
            ActionConfig(label: "Heading", name: "Heading", key: "h", modifiers: ["cmd", "shift"], icon: "textformat.size.larger", path: ["Format", "Heading"]),
            ActionConfig(label: "Bullets", name: "Bulleted List", key: "7", modifiers: ["cmd", "shift"], icon: "list.bullet", path: ["Format", "Bulleted List"]),
            ActionConfig(label: "Delete", name: "Delete", key: "delete", modifiers: nil, icon: "trash", path: ["Edit", "Delete"]),
            ActionConfig(label: "Table", name: "Table", key: "t", modifiers: ["cmd", "option"], icon: "tablecells", path: ["Format", "Table"]),
            ActionConfig(label: "Body", name: "Body", key: "b", modifiers: ["cmd", "shift"], icon: "textformat", path: ["Format", "Body"]),
            ActionConfig(label: "Search", name: "Note List Search", key: "f", modifiers: ["cmd", "option"], icon: "magnifyingglass", path: ["Edit", "Find", "Note List Search…"]),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Folder", name: "New Folder", key: "n", modifiers: ["cmd", "shift"], icon: "folder.badge.plus", path: ["File", "New Folder"]),
            ActionConfig(label: "Bold", name: "Bold", key: "b", modifiers: ["cmd"], icon: "bold", path: ["Format", "Font", "Bold"]),
            ActionConfig(label: "Numbered", name: "Numbered List", key: "9", modifiers: ["cmd", "shift"], icon: "list.number", path: ["Format", "Numbered List"]),
            ActionConfig(label: "Link", name: "Add Link", key: "k", modifiers: ["cmd"], icon: "link", path: ["Edit", "Add Link…"]),
            ActionConfig(label: "Attach", name: "Attach File", key: "a", modifiers: ["cmd", "shift"], icon: "paperclip", path: ["Edit", "Attach File…"]),
            ActionConfig(label: "Check", name: "Mark as Checked", key: "u", modifiers: ["cmd", "shift"], icon: "checkmark.circle", path: nil),
            ActionConfig(label: "Title", name: "Title", key: "t", modifiers: ["cmd", "shift"], icon: "textformat.size", path: ["Format", "Title"]),
            ActionConfig(label: "Pin", name: "Pin Note", key: "", modifiers: nil, icon: "pin", path: ["File", "Pin Note"]),
        ]
        m["com.apple.Notes"] = AppConfig(name: "Notes", enabled: true, actions: inner, more: outer)
    }
    // Calendar
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New", name: "New Event", key: "n", modifiers: ["cmd"], icon: "calendar.badge.plus", path: ["File", "New Event or Reminder"]),
            ActionConfig(label: "Today", name: "Go to Today", key: "t", modifiers: ["cmd"], icon: "smallcircle.filled.circle", path: ["View", "Go to Today"]),
            ActionConfig(label: "Next", name: "Next", key: "right", modifiers: ["cmd"], icon: "chevron.right", path: ["View", "Next"]),
            ActionConfig(label: "Week", name: "Week View", key: "2", modifiers: ["cmd"], icon: "calendar", path: ["View", "By Week"]),
            ActionConfig(label: "Delete", name: "Delete", key: "delete", modifiers: nil, icon: "trash", path: ["Edit", "Delete"]),
            ActionConfig(label: "Month", name: "Month View", key: "3", modifiers: ["cmd"], icon: "calendar", path: ["View", "By Month"]),
            ActionConfig(label: "Previous", name: "Previous", key: "left", modifiers: ["cmd"], icon: "chevron.left", path: ["View", "Previous"]),
            ActionConfig(label: "Day", name: "Day View", key: "1", modifiers: ["cmd"], icon: "calendar.day.timeline.left", path: ["View", "By Day"]),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Edit", name: "Edit Event", key: "e", modifiers: ["cmd"], icon: "pencil", path: ["Edit", "Edit Event"]),
            ActionConfig(label: "Go to", name: "Go to Date", key: "t", modifiers: ["cmd", "shift"], icon: "calendar.circle", path: ["View", "Go to Date…"]),
            ActionConfig(label: "Year", name: "Year View", key: "4", modifiers: ["cmd"], icon: "calendar", path: ["View", "By Year"]),
            ActionConfig(label: "Info", name: "Get Info", key: "i", modifiers: ["cmd"], icon: "info.circle", path: ["Edit", "Get Info"]),
            ActionConfig(label: "Refresh", name: "Refresh Calendars", key: "r", modifiers: ["cmd"], icon: "arrow.clockwise", path: ["View", "Refresh Calendars"]),
            ActionConfig(label: "Find", name: "Find", key: "f", modifiers: ["cmd"], icon: "magnifyingglass", path: ["Edit", "Find"]),
            ActionConfig(label: "Duplicate", name: "Duplicate", key: "d", modifiers: ["cmd"], icon: "plus.square.on.square", path: ["Edit", "Duplicate"]),
            ActionConfig(label: "Calendar", name: "New Calendar", key: "n", modifiers: ["cmd", "option"], icon: "plus.circle", path: ["File", "New Calendar"]),
        ]
        m["com.apple.iCal"] = AppConfig(name: "Calendar", enabled: true, actions: inner, more: outer)
    }
    // Reminders
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New", name: "New Reminder", key: "n", modifiers: ["cmd"], icon: "plus.circle", path: ["File", "New Reminder"]),
            ActionConfig(label: "Done", name: "Mark as Completed", key: "c", modifiers: ["cmd", "shift"], icon: "checkmark.circle", path: ["Edit", "Mark as Completed"]),
            ActionConfig(label: "Indent", name: "Indent Reminder", key: "]", modifiers: ["cmd"], icon: "increase.indent", path: ["Edit", "Indent Reminder"]),
            ActionConfig(label: "Today", name: "Due Today", key: "t", modifiers: ["cmd"], icon: "calendar", path: ["Edit", "Mark Due Date As", "Today"]),
            ActionConfig(label: "Delete", name: "Delete", key: "delete", modifiers: nil, icon: "trash", path: ["Edit", "Delete"]),
            ActionConfig(label: "Flag", name: "Flag", key: "f", modifiers: ["cmd", "shift"], icon: "flag", path: ["Edit", "Flag"]),
            ActionConfig(label: "Outdent", name: "Outdent Reminder", key: "[", modifiers: ["cmd"], icon: "decrease.indent", path: ["Edit", "Outdent Reminder"]),
            ActionConfig(label: "Tomorrow", name: "Due Tomorrow", key: "t", modifiers: ["cmd", "option"], icon: "sunrise", path: ["Edit", "Mark Due Date As", "Tomorrow"]),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "New List", name: "New List", key: "n", modifiers: ["cmd", "shift"], icon: "list.bullet", path: ["File", "New List"]),
            ActionConfig(label: "Info", name: "Show Info", key: "i", modifiers: ["cmd"], icon: "info.circle", path: ["File", "Show Info"]),
            ActionConfig(label: "Weekend", name: "Due This Weekend", key: "k", modifiers: ["cmd"], icon: "sun.max", path: ["Edit", "Mark Due Date As", "This Weekend"]),
            ActionConfig(label: "Today", name: "Go to Today List", key: "1", modifiers: ["cmd"], icon: "star", path: ["View", "Go To", "Today"]),
            ActionConfig(label: "Find", name: "Find", key: "f", modifiers: ["cmd"], icon: "magnifyingglass", path: ["Edit", "Find"]),
            ActionConfig(label: "Urgent", name: "Mark as Urgent", key: "u", modifiers: ["cmd", "shift"], icon: "exclamationmark.circle", path: ["Edit", "Mark as Urgent"]),
            ActionConfig(label: "Next Week", name: "Due Next Week", key: "k", modifiers: ["cmd", "option"], icon: "calendar.badge.clock", path: ["Edit", "Mark Due Date As", "Next Week"]),
            ActionConfig(label: "Completed", name: "Show Completed", key: "h", modifiers: ["cmd", "shift"], icon: "eye", path: nil),
        ]
        m["com.apple.reminders"] = AppConfig(name: "Reminders", enabled: true, actions: inner, more: outer)
    }
    // Photos
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Import", name: "Import", key: "i", modifiers: ["cmd", "shift"], icon: "square.and.arrow.down", path: ["File", "Import…"]),
            ActionConfig(label: "Favorite", name: "Favorite", key: ".", modifiers: nil, icon: "heart", path: nil),
            ActionConfig(label: "Rotate →", name: "Rotate Clockwise", key: "r", modifiers: ["cmd", "option"], icon: "rotate.right", path: ["Image", "Rotate Clockwise"]),
            ActionConfig(label: "Edit", name: "Edit Photo", key: "return", modifiers: nil, icon: "slider.horizontal.3", path: nil),
            ActionConfig(label: "Delete", name: "Delete Photo", key: "delete", modifiers: nil, icon: "trash", path: ["Image", "Delete Photo"]),
            ActionConfig(label: "Enhance", name: "Auto Enhance", key: "e", modifiers: ["cmd"], icon: "wand.and.stars", path: ["Image", "Auto Enhance"]),
            ActionConfig(label: "← Rotate", name: "Rotate Counterclockwise", key: "r", modifiers: ["cmd"], icon: "rotate.left", path: ["Image", "Rotate Counterclockwise"]),
            ActionConfig(label: "Export", name: "Export Photos", key: "e", modifiers: ["cmd", "shift"], icon: "square.and.arrow.up", path: ["File", "Export", "Export Photos…"]),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Album", name: "New Album", key: "n", modifiers: ["cmd"], icon: "rectangle.stack.badge.plus", path: ["File", "New Album"]),
            ActionConfig(label: "Duplicate", name: "Duplicate", key: "d", modifiers: ["cmd"], icon: "plus.square.on.square", path: ["Image", "Duplicate"]),
            ActionConfig(label: "Zoom In", name: "Zoom In", key: "=", modifiers: ["cmd", "shift"], icon: "plus.magnifyingglass", path: ["View", "Zoom In"]),
            ActionConfig(label: "Hide", name: "Hide Photo", key: "l", modifiers: ["cmd"], icon: "eye.slash", path: nil),
            ActionConfig(label: "Copy Edit", name: "Copy Edits", key: "c", modifiers: ["cmd", "shift"], icon: "doc.on.doc", path: ["Image", "Copy Edits"]),
            ActionConfig(label: "Paste Ed", name: "Paste Edits", key: "v", modifiers: ["cmd", "shift"], icon: "doc.on.clipboard", path: ["Image", "Paste Edits"]),
            ActionConfig(label: "Zoom Out", name: "Zoom Out", key: "-", modifiers: ["cmd"], icon: "minus.magnifyingglass", path: ["View", "Zoom Out"]),
            ActionConfig(label: "Shot", name: "Screenshot", key: "screenshot", modifiers: nil, icon: nil, path: nil),
        ]
        m["com.apple.Photos"] = AppConfig(name: "Photos", enabled: true, actions: inner, more: outer)
    }
    // Preview
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Open", name: "Open", key: "o", modifiers: ["cmd"], icon: "folder", path: ["File", "Open…"]),
            ActionConfig(label: "Markup", name: "Markup Toolbar", key: "a", modifiers: ["cmd", "shift"], icon: "pencil.tip.crop.circle", path: nil),
            ActionConfig(label: "Next", name: "Next Page", key: "pagedown", modifiers: nil, icon: "chevron.down", path: ["Go", "Down"]),
            ActionConfig(label: "Rotate →", name: "Rotate Right", key: "r", modifiers: ["cmd"], icon: "rotate.right", path: ["Tools", "Rotate Right"]),
            ActionConfig(label: "Trash", name: "Move to Trash", key: "delete", modifiers: ["cmd"], icon: "trash", path: ["Edit", "Move to Trash"]),
            ActionConfig(label: "Crop", name: "Crop", key: "k", modifiers: ["cmd"], icon: "crop", path: ["Tools", "Crop"]),
            ActionConfig(label: "Previous", name: "Previous Page", key: "pageup", modifiers: nil, icon: "chevron.up", path: ["Go", "Up"]),
            ActionConfig(label: "PDF", name: "Export as PDF", key: "", modifiers: nil, icon: "doc.richtext", path: ["File", "Export as PDF…"]),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Zoom In", name: "Zoom In", key: "=", modifiers: ["cmd", "shift"], icon: "plus.magnifyingglass", path: ["View", "Zoom In"]),
            ActionConfig(label: "Highlight", name: "Highlight Text", key: "h", modifiers: ["cmd", "ctrl"], icon: "highlighter", path: ["Tools", "Annotate", "Highlight Text"]),
            ActionConfig(label: "Fit", name: "Zoom to Fit", key: "9", modifiers: ["cmd"], icon: "arrow.up.left.and.arrow.down.right", path: ["View", "Zoom to Fit"]),
            ActionConfig(label: "← Rotate", name: "Rotate Left", key: "l", modifiers: ["cmd"], icon: "rotate.left", path: ["Tools", "Rotate Left"]),
            ActionConfig(label: "Zoom Out", name: "Zoom Out", key: "-", modifiers: ["cmd"], icon: "minus.magnifyingglass", path: ["View", "Zoom Out"]),
            ActionConfig(label: "Save", name: "Save", key: "s", modifiers: ["cmd"], icon: "square.and.arrow.down", path: ["File", "Save"]),
            ActionConfig(label: "Actual", name: "Actual Size", key: "0", modifiers: ["cmd"], icon: "1.magnifyingglass", path: ["View", "Actual Size"]),
            ActionConfig(label: "Text", name: "Add Text", key: "t", modifiers: ["cmd", "ctrl"], icon: "textformat", path: ["Tools", "Annotate", "Text"]),
        ]
        m["com.apple.Preview"] = AppConfig(name: "Preview", enabled: true, actions: inner, more: outer)
    }
    // Music
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Play", name: "Play/Pause", key: "space", modifiers: nil, icon: "playpause.fill", path: nil),
            ActionConfig(label: "Current", name: "Go to Current Song", key: "l", modifiers: ["cmd"], icon: "music.note", path: ["Controls", "Go to Current Song"]),
            ActionConfig(label: "Next", name: "Next Track", key: "right", modifiers: ["cmd"], icon: "forward.fill", path: ["Controls", "Next Track"]),
            ActionConfig(label: "Vol +", name: "Increase Volume", key: "up", modifiers: ["cmd"], icon: "speaker.wave.3", path: ["Controls", "Increase Volume"]),
            ActionConfig(label: "Stop", name: "Stop", key: ".", modifiers: ["cmd"], icon: "stop.fill", path: ["Controls", "Stop"]),
            ActionConfig(label: "Vol -", name: "Decrease Volume", key: "down", modifiers: ["cmd"], icon: "speaker.wave.1", path: ["Controls", "Decrease Volume"]),
            ActionConfig(label: "Previous", name: "Previous Track", key: "left", modifiers: ["cmd"], icon: "backward.fill", path: ["Controls", "Previous Track"]),
            ActionConfig(label: "Lyrics", name: "Show Lyrics", key: "u", modifiers: ["cmd", "ctrl"], icon: "quote.bubble", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Playlist", name: "New Playlist", key: "n", modifiers: ["cmd"], icon: "music.note.list", path: ["File", "New", "Playlist"]),
            ActionConfig(label: "Up Next", name: "Playing Next", key: "u", modifiers: ["cmd", "option"], icon: "list.bullet", path: nil),
            ActionConfig(label: "Shuffle", name: "Shuffle On", key: "", modifiers: nil, icon: "shuffle", path: ["Controls", "Shuffle", "On"]),
            ActionConfig(label: "Info", name: "Get Info", key: "i", modifiers: ["cmd"], icon: "info.circle", path: ["Song", "Get Info…"]),
            ActionConfig(label: "Delete", name: "Delete from Library", key: "", modifiers: nil, icon: "trash", path: ["Song", "Delete from Library"]),
            ActionConfig(label: "Queue", name: "Add to Queue", key: "", modifiers: nil, icon: "text.append", path: ["Song", "Add to Queue"]),
            ActionConfig(label: "Play Next", name: "Play Next", key: "", modifiers: nil, icon: "text.insert", path: ["Song", "Play Next"]),
            ActionConfig(label: "Filter", name: "Show Filter Field", key: "f", modifiers: ["cmd", "option"], icon: "line.3.horizontal.decrease.circle", path: nil),
        ]
        m["com.apple.Music"] = AppConfig(name: "Music", enabled: true, actions: inner, more: outer)
    }
    // Pages
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New", name: "New Document", key: "n", modifiers: ["cmd"], icon: "doc.badge.plus", path: ["File", "New…"]),
            ActionConfig(label: "Bold", name: "Bold", key: "b", modifiers: ["cmd"], icon: "bold", path: ["Format", "Font", "Bold"]),
            ActionConfig(label: "Indent", name: "Increase Indent", key: "]", modifiers: ["cmd"], icon: "increase.indent", path: ["Format", "Text", "Increase Indent Level"]),
            ActionConfig(label: "Comment", name: "Comment", key: "k", modifiers: ["cmd", "shift"], icon: "text.bubble", path: ["Insert", "Comment"]),
            ActionConfig(label: "PDF", name: "Export to PDF", key: "", modifiers: nil, icon: "doc.richtext", path: ["File", "Export To", "PDF…"]),
            ActionConfig(label: "Italic", name: "Italic", key: "i", modifiers: ["cmd"], icon: "italic", path: ["Format", "Font", "Italic"]),
            ActionConfig(label: "Outdent", name: "Decrease Indent", key: "[", modifiers: ["cmd"], icon: "decrease.indent", path: ["Format", "Text", "Decrease Indent Level"]),
            ActionConfig(label: "Find", name: "Find", key: "f", modifiers: ["cmd"], icon: "magnifyingglass", path: ["Edit", "Find", "Find…"]),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Text Box", name: "Text Box", key: "", modifiers: nil, icon: "character.textbox", path: ["Insert", "Text Box"]),
            ActionConfig(label: "Underline", name: "Underline", key: "u", modifiers: ["cmd"], icon: "underline", path: ["Format", "Font", "Underline"]),
            ActionConfig(label: "Zoom In", name: "Zoom In", key: ".", modifiers: ["cmd", "shift"], icon: "plus.magnifyingglass", path: ["View", "Zoom", "Zoom In"]),
            ActionConfig(label: "Words", name: "Word Count", key: "w", modifiers: ["cmd", "shift"], icon: "number", path: nil),
            ActionConfig(label: "Break", name: "Page Break", key: "", modifiers: nil, icon: "arrow.down.doc", path: ["Insert", "Page Break"]),
            ActionConfig(label: "Inspector", name: "Inspector", key: "i", modifiers: ["cmd", "option"], icon: "sidebar.right", path: nil),
            ActionConfig(label: "Zoom Out", name: "Zoom Out", key: ",", modifiers: ["cmd", "shift"], icon: "minus.magnifyingglass", path: ["View", "Zoom", "Zoom Out"]),
            ActionConfig(label: "Highlight", name: "Highlight", key: "h", modifiers: ["cmd", "shift"], icon: "highlighter", path: ["Insert", "Highlight"]),
        ]
        m["com.apple.iWork.Pages"] = AppConfig(name: "Pages", enabled: true, actions: inner, more: outer)
    }
    // Keynote
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New Slide", name: "New Slide", key: "n", modifiers: ["cmd", "shift"], icon: "plus.rectangle", path: ["Slide", "New Slide"]),
            ActionConfig(label: "Play", name: "Play Slideshow", key: "p", modifiers: ["cmd", "option"], icon: "play.rectangle", path: ["Play", "Play Slideshow"]),
            ActionConfig(label: "Front", name: "Bring to Front", key: "f", modifiers: ["cmd", "shift"], icon: "square.3.layers.3d.top.filled", path: ["Arrange", "Bring to Front"]),
            ActionConfig(label: "Text Box", name: "Text Box", key: "", modifiers: nil, icon: "character.textbox", path: ["Insert", "Text Box"]),
            ActionConfig(label: "Skip", name: "Skip Slide", key: "h", modifiers: ["cmd", "shift"], icon: "eye.slash", path: nil),
            ActionConfig(label: "Duplicate", name: "Duplicate Selection", key: "d", modifiers: ["cmd"], icon: "plus.square.on.square", path: ["Edit", "Duplicate Selection"]),
            ActionConfig(label: "Back", name: "Send to Back", key: "b", modifiers: ["cmd", "shift"], icon: "square.3.layers.3d.bottom.filled", path: ["Arrange", "Send to Back"]),
            ActionConfig(label: "Notes", name: "Presenter Notes", key: "p", modifiers: ["cmd", "shift"], icon: "note.text", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Comment", name: "Comment", key: "k", modifiers: ["cmd", "shift"], icon: "text.bubble", path: ["Insert", "Comment"]),
            ActionConfig(label: "PDF", name: "Export to PDF", key: "", modifiers: nil, icon: "doc.richtext", path: ["File", "Export To", "PDF…"]),
            ActionConfig(label: "Zoom In", name: "Zoom In", key: ".", modifiers: ["cmd", "shift"], icon: "plus.magnifyingglass", path: ["View", "Zoom", "Zoom In"]),
            ActionConfig(label: "Group", name: "Group", key: "g", modifiers: ["cmd", "option"], icon: "square.on.square", path: ["Arrange", "Group"]),
            ActionConfig(label: "Ungroup", name: "Ungroup", key: "g", modifiers: ["cmd", "option", "shift"], icon: "square.on.square.dashed", path: ["Arrange", "Ungroup"]),
            ActionConfig(label: "Inspector", name: "Inspector", key: "i", modifiers: ["cmd", "option"], icon: "sidebar.right", path: nil),
            ActionConfig(label: "Zoom Out", name: "Zoom Out", key: ",", modifiers: ["cmd", "shift"], icon: "minus.magnifyingglass", path: ["View", "Zoom", "Zoom Out"]),
            ActionConfig(label: "Go to", name: "Go to Slide", key: "g", modifiers: ["cmd", "ctrl"], icon: "arrow.right.square", path: ["Slide", "Go To", "Slide…"]),
        ]
        m["com.apple.iWork.Keynote"] = AppConfig(name: "Keynote", enabled: true, actions: inner, more: outer)
    }
    // Numbers
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Sheet", name: "New Sheet", key: "n", modifiers: ["cmd", "shift"], icon: "plus.rectangle.on.rectangle", path: ["Insert", "Sheet"]),
            ActionConfig(label: "Row ↓", name: "Add Row Below", key: "", modifiers: nil, icon: "arrow.down.to.line", path: ["Table", "Add Row Below"]),
            ActionConfig(label: "Col →", name: "Add Column After", key: "", modifiers: nil, icon: "arrow.right.to.line", path: ["Table", "Add Column After"]),
            ActionConfig(label: "Formula", name: "Edit as Formula", key: "=", modifiers: ["ctrl"], icon: "function", path: ["Edit", "Edit Cell as Formula"]),
            ActionConfig(label: "Del Row", name: "Delete Row", key: "delete", modifiers: ["cmd", "option"], icon: "trash", path: ["Table", "Delete Row"]),
            ActionConfig(label: "Merge", name: "Merge Cells", key: "m", modifiers: ["cmd", "ctrl"], icon: "rectangle.compress.vertical", path: ["Table", "Merge Cells"]),
            ActionConfig(label: "← Col", name: "Add Column Before", key: "", modifiers: nil, icon: "arrow.left.to.line", path: ["Table", "Add Column Before"]),
            ActionConfig(label: "Row ↑", name: "Add Row Above", key: "", modifiers: nil, icon: "arrow.up.to.line", path: ["Table", "Add Row Above"]),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Filter", name: "Filters On/Off", key: "f", modifiers: ["cmd", "option"], icon: "line.3.horizontal.decrease.circle", path: nil),
            ActionConfig(label: "Autofill", name: "Autofill", key: "\\", modifiers: ["cmd"], icon: "arrow.down.square", path: ["Table", "Autofill Cells", "Autofill…"]),
            ActionConfig(label: "Values", name: "Paste Formula Results", key: "v", modifiers: ["cmd", "shift"], icon: "doc.on.clipboard", path: ["Edit", "Paste Formula Results"]),
            ActionConfig(label: "Date", name: "Insert Current Date", key: "d", modifiers: ["cmd", "ctrl", "shift"], icon: "calendar", path: ["Table", "Insert Current Date"]),
            ActionConfig(label: "Del Col", name: "Delete Column", key: "delete", modifiers: ["cmd", "ctrl"], icon: "trash", path: ["Table", "Delete Column"]),
            ActionConfig(label: "Comment", name: "Comment", key: "k", modifiers: ["cmd", "shift"], icon: "text.bubble", path: ["Insert", "Comment"]),
            ActionConfig(label: "Fit Col", name: "Fit Column to Content", key: "", modifiers: nil, icon: "arrow.left.and.right", path: ["Table", "Resize Column to Fit Content"]),
            ActionConfig(label: "Excel", name: "Export to Excel", key: "", modifiers: nil, icon: "tablecells", path: ["File", "Export To", "Excel…"]),
        ]
        m["com.apple.iWork.Numbers"] = AppConfig(name: "Numbers", enabled: true, actions: inner, more: outer)
    }
    // Xcode
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Build", name: "Build", key: "b", modifiers: ["cmd"], icon: "hammer", path: ["Product", "Build"]),
            ActionConfig(label: "Run", name: "Run", key: "r", modifiers: ["cmd"], icon: "play.fill", path: ["Product", "Run"]),
            ActionConfig(label: "Forward", name: "Go Forward", key: "right", modifiers: ["cmd", "ctrl"], icon: "chevron.right", path: nil),
            ActionConfig(label: "Test", name: "Test", key: "u", modifiers: ["cmd"], icon: "checkmark.diamond", path: ["Product", "Test"]),
            ActionConfig(label: "Stop", name: "Stop", key: ".", modifiers: ["cmd"], icon: "stop.fill", path: ["Product", "Stop"]),
            ActionConfig(label: "Open", name: "Open Quickly", key: "o", modifiers: ["cmd", "shift"], icon: "magnifyingglass", path: ["File", "Open Quickly…"]),
            ActionConfig(label: "Back", name: "Go Back", key: "left", modifiers: ["cmd", "ctrl"], icon: "chevron.left", path: nil),
            ActionConfig(label: "Comment", name: "Comment Selection", key: "/", modifiers: ["cmd"], icon: "text.bubble", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Clean", name: "Clean Build Folder", key: "k", modifiers: ["cmd", "shift"], icon: "trash", path: ["Product", "Clean Build Folder…"]),
            ActionConfig(label: "Navigator", name: "Show/Hide Navigator", key: "0", modifiers: ["cmd"], icon: "sidebar.left", path: nil),
            ActionConfig(label: "Find All", name: "Find in Project", key: "f", modifiers: ["cmd", "shift"], icon: "text.magnifyingglass", path: nil),
            ActionConfig(label: "Inspector", name: "Show/Hide Inspector", key: "0", modifiers: ["cmd", "option"], icon: "sidebar.right", path: nil),
            ActionConfig(label: "Debug", name: "Show/Hide Debug Area", key: "y", modifiers: ["cmd", "shift"], icon: "rectangle.bottomthird.inset.filled", path: nil),
            ActionConfig(label: "Canvas", name: "Show Preview Canvas", key: "return", modifiers: ["cmd", "option"], icon: "rectangle.split.2x1", path: nil),
            ActionConfig(label: "Definition", name: "Jump to Definition", key: "j", modifiers: ["cmd", "ctrl"], icon: "arrow.turn.down.right", path: nil),
            ActionConfig(label: "Re-Indent", name: "Re-Indent", key: "i", modifiers: ["ctrl"], icon: "increase.indent", path: nil),
        ]
        m["com.apple.dt.Xcode"] = AppConfig(name: "Xcode", enabled: true, actions: inner, more: outer)
    }
    // Maps
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Directions", name: "Show Directions", key: "r", modifiers: ["cmd"], icon: "arrow.triangle.turn.up.right.diamond", path: ["View", "Show Directions"]),
            ActionConfig(label: "Location", name: "Current Location", key: "l", modifiers: ["cmd"], icon: "location", path: ["View", "Go to Current Location"]),
            ActionConfig(label: "Zoom In", name: "Zoom In", key: "=", modifiers: ["cmd", "shift"], icon: "plus.magnifyingglass", path: ["View", "Zoom In"]),
            ActionConfig(label: "3D", name: "Toggle 3D Map", key: "d", modifiers: ["cmd"], icon: "view.3d", path: nil),
            ActionConfig(label: "Search", name: "Search", key: "f", modifiers: ["cmd"], icon: "magnifyingglass", path: ["Edit", "Find"]),
            ActionConfig(label: "Look", name: "Look Around", key: "k", modifiers: ["cmd"], icon: "binoculars", path: nil),
            ActionConfig(label: "Zoom Out", name: "Zoom Out", key: "-", modifiers: ["cmd"], icon: "minus.magnifyingglass", path: ["View", "Zoom Out"]),
            ActionConfig(label: "Satellite", name: "Satellite", key: "4", modifiers: ["cmd"], icon: "globe.americas", path: ["View", "Satellite"]),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Explore", name: "Explore Map", key: "1", modifiers: ["cmd"], icon: "map", path: ["View", "Explore"]),
            ActionConfig(label: "Driving", name: "Driving Map", key: "2", modifiers: ["cmd"], icon: "car", path: ["View", "Driving"]),
            ActionConfig(label: "North", name: "Snap to North", key: "up", modifiers: ["cmd", "shift"], icon: "location.north", path: ["View", "Snap to North"]),
            ActionConfig(label: "Transit", name: "Transit Map", key: "3", modifiers: ["cmd"], icon: "tram", path: ["View", "Transit"]),
            ActionConfig(label: "Mark", name: "Mark Location", key: "d", modifiers: ["cmd", "shift"], icon: "mappin", path: ["Edit", "Mark Location"]),
            ActionConfig(label: "Link", name: "Copy Link", key: "c", modifiers: ["cmd"], icon: "link", path: ["Edit", "Copy Link"]),
            ActionConfig(label: "Reset", name: "Default Zoom", key: "0", modifiers: ["cmd"], icon: "scope", path: ["View", "Default Zoom"]),
            ActionConfig(label: "Shot", name: "Screenshot", key: "screenshot", modifiers: nil, icon: nil, path: nil),
        ]
        m["com.apple.Maps"] = AppConfig(name: "Maps", enabled: true, actions: inner, more: outer)
    }
    // Freeform
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Sticky", name: "Sticky Note", key: "", modifiers: nil, icon: "note.text", path: ["Insert", "Sticky Note"]),
            ActionConfig(label: "Text", name: "Text Box", key: "", modifiers: nil, icon: "textformat", path: ["Insert", "Text Box"]),
            ActionConfig(label: "Zoom In", name: "Zoom In", key: "=", modifiers: ["cmd", "shift"], icon: "plus.magnifyingglass", path: ["View", "Zoom", "Zoom In"]),
            ActionConfig(label: "Duplicate", name: "Duplicate Selection", key: "d", modifiers: ["cmd"], icon: "plus.square.on.square", path: ["Edit", "Duplicate Selection"]),
            ActionConfig(label: "Delete", name: "Delete", key: "delete", modifiers: nil, icon: "trash", path: ["Edit", "Delete"]),
            ActionConfig(label: "Group", name: "Group", key: "g", modifiers: ["cmd", "option"], icon: "square.on.square", path: ["Arrange", "Group"]),
            ActionConfig(label: "Zoom Out", name: "Zoom Out", key: "-", modifiers: ["cmd"], icon: "minus.magnifyingglass", path: ["View", "Zoom", "Zoom Out"]),
            ActionConfig(label: "Fit", name: "Zoom to Fit Content", key: "0", modifiers: ["cmd", "option", "shift"], icon: "arrow.up.left.and.arrow.down.right", path: ["View", "Zoom", "Zoom to Fit Content"]),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Board", name: "New Board", key: "n", modifiers: ["cmd"], icon: "plus.rectangle.on.rectangle", path: ["File", "New Board"]),
            ActionConfig(label: "Photo", name: "Photo or Video", key: "", modifiers: nil, icon: "photo", path: ["Insert", "Choose Photo or Video"]),
            ActionConfig(label: "Scene →", name: "Next Scene", key: "]", modifiers: ["cmd", "option"], icon: "chevron.right", path: ["View", "Scenes", "Show Next Scene"]),
            ActionConfig(label: "Front", name: "Bring to Front", key: "f", modifiers: ["cmd", "shift"], icon: "square.3.layers.3d.top.filled", path: ["Arrange", "Bring to Front"]),
            ActionConfig(label: "Back", name: "Send to Back", key: "b", modifiers: ["cmd", "shift"], icon: "square.3.layers.3d.bottom.filled", path: ["Arrange", "Send to Back"]),
            ActionConfig(label: "Lock", name: "Lock", key: "l", modifiers: ["cmd"], icon: "lock", path: ["Arrange", "Lock"]),
            ActionConfig(label: "← Scene", name: "Previous Scene", key: "[", modifiers: ["cmd", "option"], icon: "chevron.left", path: ["View", "Scenes", "Show Previous Scene"]),
            ActionConfig(label: "Connect", name: "Connection Line", key: "", modifiers: nil, icon: "line.diagonal.arrow", path: ["Insert", "Connection Line"]),
        ]
        m["com.apple.freeform"] = AppConfig(name: "Freeform", enabled: true, actions: inner, more: outer)
    }
    // Podcasts
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Play", name: "Play/Pause", key: "space", modifiers: nil, icon: "playpause.fill", path: nil),
            ActionConfig(label: "Show", name: "Go to Show", key: "l", modifiers: ["cmd"], icon: "music.mic", path: ["Controls", "Go to Show"]),
            ActionConfig(label: "+30s", name: "Skip 30 Seconds", key: "right", modifiers: ["cmd", "shift"], icon: "goforward.30", path: ["Controls", "Skip 30 sec"]),
            ActionConfig(label: "Faster", name: "Faster", key: "up", modifiers: ["cmd", "option"], icon: "hare", path: ["Controls", "Playback Speed", "Faster"]),
            ActionConfig(label: "Refresh", name: "Refresh Feeds", key: "r", modifiers: ["cmd"], icon: "arrow.clockwise", path: ["File", "Refresh Feeds"]),
            ActionConfig(label: "Slower", name: "Slower", key: "down", modifiers: ["cmd", "option"], icon: "tortoise", path: ["Controls", "Playback Speed", "Slower"]),
            ActionConfig(label: "-15s", name: "Rewind 15 Seconds", key: "left", modifiers: ["cmd", "shift"], icon: "gobackward.15", path: ["Controls", "Rewind 15 sec"]),
            ActionConfig(label: "Find", name: "Find", key: "f", modifiers: ["cmd"], icon: "magnifyingglass", path: ["Edit", "Find"]),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Follow", name: "Follow Show by URL", key: "n", modifiers: ["cmd", "shift"], icon: "plus.circle", path: ["File", "Follow a Show by URL…"]),
            ActionConfig(label: "Vol +", name: "Increase Volume", key: "up", modifiers: ["cmd"], icon: "speaker.wave.3", path: ["Controls", "Increase Volume"]),
            ActionConfig(label: "Next", name: "Next", key: "right", modifiers: ["cmd"], icon: "forward.end.fill", path: ["Controls", "Next"]),
            ActionConfig(label: "2×", name: "Speed 2×", key: "5", modifiers: ["option"], icon: "gauge.with.dots.needle.67percent", path: ["Controls", "Playback Speed", "2×"]),
            ActionConfig(label: "1×", name: "Speed 1×", key: "1", modifiers: ["option"], icon: "gauge.with.dots.needle.33percent", path: ["Controls", "Playback Speed", "1×"]),
            ActionConfig(label: "Vol -", name: "Decrease Volume", key: "down", modifiers: ["cmd"], icon: "speaker.wave.1", path: ["Controls", "Decrease Volume"]),
            ActionConfig(label: "Previous", name: "Previous", key: "left", modifiers: ["cmd"], icon: "backward.end.fill", path: ["Controls", "Previous"]),
            ActionConfig(label: "1.5×", name: "Speed 1.5×", key: "3", modifiers: ["option"], icon: "gauge.with.dots.needle.50percent", path: ["Controls", "Playback Speed", "1.5×"]),
        ]
        m["com.apple.podcasts"] = AppConfig(name: "Podcasts", enabled: true, actions: inner, more: outer)
    }
    // TV
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Play", name: "Play/Pause", key: "space", modifiers: nil, icon: "playpause.fill", path: nil),
            ActionConfig(label: "Vol +", name: "Increase Volume", key: "up", modifiers: ["cmd"], icon: "speaker.wave.3", path: ["Controls", "Increase Volume"]),
            ActionConfig(label: "Next", name: "Next", key: "right", modifiers: ["cmd"], icon: "forward.end.fill", path: ["Controls", "Next"]),
            ActionConfig(label: "Info", name: "Get Info", key: "i", modifiers: ["cmd"], icon: "info.circle", path: ["Actions", "Get Info…"]),
            ActionConfig(label: "Back", name: "Back", key: "[", modifiers: ["cmd"], icon: "chevron.backward", path: ["Controls", "Back"]),
            ActionConfig(label: "Vol -", name: "Decrease Volume", key: "down", modifiers: ["cmd"], icon: "speaker.wave.1", path: ["Controls", "Decrease Volume"]),
            ActionConfig(label: "Previous", name: "Previous", key: "left", modifiers: ["cmd"], icon: "backward.end.fill", path: ["Controls", "Previous"]),
            ActionConfig(label: "Watched", name: "Mark as Watched", key: "", modifiers: nil, icon: "checkmark.circle", path: ["Actions", "Mark as Watched"]),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Playlist", name: "New Playlist", key: "n", modifiers: ["cmd"], icon: "music.note.list", path: ["File", "New", "Playlist"]),
            ActionConfig(label: "Download", name: "Download", key: "", modifiers: nil, icon: "arrow.down.circle", path: ["Actions", "Download"]),
            ActionConfig(label: "Filter", name: "Show Filter Field", key: "f", modifiers: ["cmd", "option"], icon: "line.3.horizontal.decrease.circle", path: nil),
            ActionConfig(label: "Unwatched", name: "Mark as Unwatched", key: "", modifiers: nil, icon: "circle", path: ["Actions", "Mark as Unwatched"]),
            ActionConfig(label: "Delete", name: "Delete from Library", key: "", modifiers: nil, icon: "trash", path: ["Actions", "Delete from Library"]),
            ActionConfig(label: "Remove DL", name: "Remove Download", key: "", modifiers: nil, icon: "icloud.slash", path: ["Actions", "Remove Download"]),
            ActionConfig(label: "Options", name: "View Options", key: "j", modifiers: ["cmd"], icon: "slider.horizontal.3", path: nil),
            ActionConfig(label: "Import", name: "Import", key: "o", modifiers: ["cmd"], icon: "square.and.arrow.down", path: ["File", "Import…"]),
        ]
        m["com.apple.TV"] = AppConfig(name: "TV", enabled: true, actions: inner, more: outer)
    }
    // iMovie
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Play", name: "Play/Pause", key: "space", modifiers: nil, icon: "playpause.fill", path: nil),
            ActionConfig(label: "Split", name: "Split Clip", key: "b", modifiers: ["cmd"], icon: "scissors", path: nil),
            ActionConfig(label: "Frame →", name: "Next Frame", key: "right", modifiers: nil, icon: "forward.frame.fill", path: nil),
            ActionConfig(label: "Import", name: "Import Media", key: "i", modifiers: ["cmd"], icon: "square.and.arrow.down", path: nil),
            ActionConfig(label: "Delete", name: "Delete / Reject", key: "delete", modifiers: nil, icon: "trash", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "← Frame", name: "Previous Frame", key: "left", modifiers: nil, icon: "backward.frame.fill", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "z", modifiers: ["cmd", "shift"], icon: "arrow.uturn.forward", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "New", name: "New Movie", key: "n", modifiers: ["cmd"], icon: "plus", path: nil),
            ActionConfig(label: "Detach", name: "Detach Audio", key: "b", modifiers: ["cmd", "option"], icon: "waveform", path: nil),
            ActionConfig(label: "Full", name: "Play Full Screen", key: "f", modifiers: ["cmd", "shift"], icon: "arrow.up.left.and.arrow.down.right", path: nil),
            ActionConfig(label: "Enhance", name: "Auto Enhance", key: "e", modifiers: ["cmd", "shift"], icon: "wand.and.stars", path: nil),
            ActionConfig(label: "Voiceover", name: "Record Voiceover", key: "v", modifiers: nil, icon: "mic", path: nil),
            ActionConfig(label: "Favorite", name: "Mark as Favorite", key: "f", modifiers: nil, icon: "star", path: nil),
            ActionConfig(label: "Insert", name: "Insert at Playhead", key: "w", modifiers: nil, icon: "arrow.down.to.line", path: nil),
            ActionConfig(label: "Append", name: "Append to Movie", key: "e", modifiers: nil, icon: "text.append", path: nil),
        ]
        m["com.apple.iMovieApp"] = AppConfig(name: "iMovie", enabled: true, actions: inner, more: outer)
    }
    // Final Cut Pro
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Play", name: "Play/Pause", key: "space", modifiers: nil, icon: "playpause.fill", path: nil),
            ActionConfig(label: "Blade", name: "Blade", key: "b", modifiers: ["cmd"], icon: "scissors", path: nil),
            ActionConfig(label: "Next Edit", name: "Go to Next Edit", key: "'", modifiers: nil, icon: "forward.end.fill", path: nil),
            ActionConfig(label: "Import", name: "Import Media", key: "i", modifiers: ["cmd"], icon: "square.and.arrow.down", path: nil),
            ActionConfig(label: "Delete", name: "Delete", key: "delete", modifiers: nil, icon: "trash", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "Prev Edit", name: "Go to Previous Edit", key: ";", modifiers: nil, icon: "backward.end.fill", path: nil),
            ActionConfig(label: "Marker", name: "Add Marker", key: "m", modifiers: nil, icon: "bookmark", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Share", name: "Share to Default", key: "e", modifiers: ["cmd"], icon: "square.and.arrow.up", path: nil),
            ActionConfig(label: "Zoom In", name: "Zoom In", key: "=", modifiers: ["cmd"], icon: "plus.magnifyingglass", path: nil),
            ActionConfig(label: "Snapping", name: "Snapping", key: "n", modifiers: nil, icon: "arrow.right.and.line.vertical.and.arrow.left", path: nil),
            ActionConfig(label: "Fit", name: "Zoom to Fit", key: "z", modifiers: ["shift"], icon: "arrow.up.left.and.arrow.down.right", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "z", modifiers: ["cmd", "shift"], icon: "arrow.uturn.forward", path: nil),
            ActionConfig(label: "Detach", name: "Detach Audio", key: "s", modifiers: ["ctrl", "shift"], icon: "waveform", path: nil),
            ActionConfig(label: "Zoom Out", name: "Zoom Out", key: "-", modifiers: ["cmd"], icon: "minus.magnifyingglass", path: nil),
            ActionConfig(label: "Inspector", name: "Show/Hide Inspector", key: "4", modifiers: ["cmd"], icon: "sidebar.right", path: nil),
        ]
        m["com.apple.FinalCut"] = AppConfig(name: "Final Cut Pro", enabled: true, actions: inner, more: outer)
        m["com.apple.FinalCutApp"] = AppConfig(name: "Final Cut Pro (Creator Studio)", enabled: true, actions: inner, more: outer)
    }
    // Logic Pro
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Play", name: "Play or Stop", key: "space", modifiers: nil, icon: "playpause.fill", path: nil),
            ActionConfig(label: "Record", name: "Record", key: "r", modifiers: nil, icon: "record.circle", path: nil),
            ActionConfig(label: "Forward", name: "Forward", key: ".", modifiers: nil, icon: "forward.fill", path: nil),
            ActionConfig(label: "Cycle", name: "Toggle Cycle Mode", key: "c", modifiers: nil, icon: "repeat", path: nil),
            ActionConfig(label: "Start", name: "Go to Beginning", key: "return", modifiers: nil, icon: "backward.end.fill", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "Rewind", name: "Rewind", key: ",", modifiers: nil, icon: "backward.fill", path: nil),
            ActionConfig(label: "Click", name: "Toggle Metronome", key: "k", modifiers: nil, icon: "metronome", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "New Track", name: "New Tracks", key: "n", modifiers: ["cmd", "option"], icon: "plus", path: nil),
            ActionConfig(label: "Split", name: "Split at Playhead", key: "t", modifiers: ["cmd"], icon: "scissors", path: nil),
            ActionConfig(label: "Mixer", name: "Show/Hide Mixer", key: "x", modifiers: nil, icon: "slider.vertical.3", path: nil),
            ActionConfig(label: "Editor", name: "Show/Hide Editor", key: "e", modifiers: nil, icon: "pianokeys", path: nil),
            ActionConfig(label: "Bounce", name: "Bounce", key: "b", modifiers: ["cmd"], icon: "square.and.arrow.up", path: nil),
            ActionConfig(label: "Join", name: "Join Regions", key: "j", modifiers: ["cmd"], icon: "arrow.triangle.merge", path: nil),
            ActionConfig(label: "Quantize", name: "Quantize", key: "q", modifiers: nil, icon: "squareshape.split.3x3", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "z", modifiers: ["cmd", "shift"], icon: "arrow.uturn.forward", path: nil),
        ]
        m["com.apple.logic10"] = AppConfig(name: "Logic Pro", enabled: true, actions: inner, more: outer)
        m["com.apple.mobilelogic"] = AppConfig(name: "Logic Pro (Creator Studio)", enabled: true, actions: inner, more: outer)
    }
    // GarageBand
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Play", name: "Play/Stop", key: "space", modifiers: nil, icon: "playpause.fill", path: nil),
            ActionConfig(label: "Record", name: "Record", key: "r", modifiers: nil, icon: "record.circle", path: nil),
            ActionConfig(label: "Bar →", name: "Forward One Bar", key: ".", modifiers: nil, icon: "forward.fill", path: nil),
            ActionConfig(label: "Cycle", name: "Toggle Cycle", key: "c", modifiers: nil, icon: "repeat", path: nil),
            ActionConfig(label: "Start", name: "Go to Beginning", key: "return", modifiers: nil, icon: "backward.end.fill", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "← Bar", name: "Back One Bar", key: ",", modifiers: nil, icon: "backward.fill", path: nil),
            ActionConfig(label: "Click", name: "Toggle Metronome", key: "k", modifiers: nil, icon: "metronome", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "New Track", name: "New Track", key: "n", modifiers: ["cmd", "option"], icon: "plus", path: nil),
            ActionConfig(label: "Split", name: "Split at Playhead", key: "t", modifiers: ["cmd"], icon: "scissors", path: nil),
            ActionConfig(label: "Library", name: "Show/Hide Library", key: "y", modifiers: nil, icon: "books.vertical", path: nil),
            ActionConfig(label: "Loops", name: "Loop Browser", key: "o", modifiers: nil, icon: "music.note.list", path: nil),
            ActionConfig(label: "Smart", name: "Smart Controls", key: "b", modifiers: nil, icon: "slider.horizontal.3", path: nil),
            ActionConfig(label: "Join", name: "Join Regions", key: "j", modifiers: ["cmd"], icon: "arrow.triangle.merge", path: nil),
            ActionConfig(label: "Editor", name: "Show/Hide Editor", key: "e", modifiers: nil, icon: "pianokeys", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "z", modifiers: ["cmd", "shift"], icon: "arrow.uturn.forward", path: nil),
        ]
        m["com.apple.garageband10"] = AppConfig(name: "GarageBand", enabled: true, actions: inner, more: outer)
    }
    // Figma
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Frame", name: "Frame tool (F)", key: "f", modifiers: nil, icon: "number.square", path: nil),
            ActionConfig(label: "Move", name: "Move tool (V)", key: "v", modifiers: nil, icon: "cursorarrow", path: nil),
            ActionConfig(label: "Zoom +", name: "Zoom in", key: "=", modifiers: ["cmd"], icon: "plus.magnifyingglass", path: nil),
            ActionConfig(label: "Rectangle", name: "Rectangle tool (R)", key: "r", modifiers: nil, icon: "rectangle", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "Pen", name: "Pen tool (P)", key: "p", modifiers: nil, icon: "pencil.tip", path: nil),
            ActionConfig(label: "Zoom −", name: "Zoom out", key: "-", modifiers: ["cmd"], icon: "minus.magnifyingglass", path: nil),
            ActionConfig(label: "Text", name: "Text tool (T)", key: "t", modifiers: nil, icon: "textformat", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Component", name: "Create component", key: "k", modifiers: ["cmd", "option"], icon: "square.on.circle", path: nil),
            ActionConfig(label: "Group", name: "Group selection", key: "g", modifiers: ["cmd"], icon: "rectangle.3.group", path: nil),
            ActionConfig(label: "Zoom sel", name: "Zoom to selection", key: "2", modifiers: ["shift"], icon: "viewfinder", path: nil),
            ActionConfig(label: "Auto lay", name: "Add auto layout", key: "a", modifiers: ["shift"], icon: "rectangle.split.3x1", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "z", modifiers: ["cmd", "shift"], icon: "arrow.uturn.forward", path: nil),
            ActionConfig(label: "Export", name: "Export", key: "e", modifiers: ["cmd", "shift"], icon: "square.and.arrow.up", path: nil),
            ActionConfig(label: "Zoom fit", name: "Zoom to fit", key: "1", modifiers: ["shift"], icon: "arrow.up.left.and.arrow.down.right", path: nil),
            ActionConfig(label: "Ungroup", name: "Ungroup selection", key: "g", modifiers: ["cmd", "shift"], icon: "square.dashed", path: nil),
        ]
        m["com.figma.Desktop"] = AppConfig(name: "Figma", enabled: true, actions: inner, more: outer)
    }
    // Adobe Photoshop
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New layer", name: "New layer", key: "n", modifiers: ["cmd", "shift"], icon: "plus.square", path: ["Layer", "New", "Layer…"]),
            ActionConfig(label: "Move", name: "Move tool (V)", key: "v", modifiers: nil, icon: "cursorarrow", path: nil),
            ActionConfig(label: "Zoom +", name: "Zoom in", key: "=", modifiers: ["cmd"], icon: "plus.magnifyingglass", path: ["View", "Zoom In"]),
            ActionConfig(label: "Brush", name: "Brush tool (B)", key: "b", modifiers: nil, icon: "paintbrush", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "Eraser", name: "Eraser tool (E)", key: "e", modifiers: nil, icon: "eraser", path: nil),
            ActionConfig(label: "Zoom −", name: "Zoom out", key: "-", modifiers: ["cmd"], icon: "minus.magnifyingglass", path: ["View", "Zoom Out"]),
            ActionConfig(label: "Transform", name: "Free Transform", key: "t", modifiers: ["cmd"], icon: "arrow.up.left.and.arrow.down.right", path: ["Edit", "Free Transform"]),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Dup layer", name: "Layer via Copy", key: "j", modifiers: ["cmd"], icon: "square.on.square", path: ["Layer", "New", "Layer via Copy"]),
            ActionConfig(label: "Select", name: "Quick/Object Select (W)", key: "w", modifiers: nil, icon: "wand.and.stars", path: nil),
            ActionConfig(label: "Brush +", name: "Bigger brush", key: "]", modifiers: nil, icon: "plus.circle", path: nil),
            ActionConfig(label: "Crop", name: "Crop tool (C)", key: "c", modifiers: nil, icon: "crop", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "z", modifiers: ["cmd", "shift"], icon: "arrow.uturn.forward", path: nil),
            ActionConfig(label: "Deselect", name: "Deselect", key: "d", modifiers: ["cmd"], icon: "square.dashed", path: ["Select", "Deselect"]),
            ActionConfig(label: "Brush −", name: "Smaller brush", key: "[", modifiers: nil, icon: "minus.circle", path: nil),
            ActionConfig(label: "Fit", name: "Fit on Screen", key: "0", modifiers: ["cmd"], icon: "arrow.up.left.and.arrow.down.right", path: ["View", "Fit on Screen"]),
        ]
        m["com.adobe.Photoshop"] = AppConfig(name: "Photoshop", enabled: true, actions: inner, more: outer)
    }
    // Adobe Illustrator
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Pen", name: "Pen tool (P)", key: "p", modifiers: nil, icon: "pencil.tip", path: nil),
            ActionConfig(label: "Select", name: "Selection tool (V)", key: "v", modifiers: nil, icon: "cursorarrow", path: nil),
            ActionConfig(label: "Zoom +", name: "Zoom in", key: "=", modifiers: ["cmd"], icon: "plus.magnifyingglass", path: ["View", "Zoom In"]),
            ActionConfig(label: "Direct", name: "Direct Selection (A)", key: "a", modifiers: nil, icon: "cursorarrow.rays", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "Type", name: "Type tool (T)", key: "t", modifiers: nil, icon: "textformat", path: nil),
            ActionConfig(label: "Zoom −", name: "Zoom out", key: "-", modifiers: ["cmd"], icon: "minus.magnifyingglass", path: ["View", "Zoom Out"]),
            ActionConfig(label: "Rectangle", name: "Rectangle tool (M)", key: "m", modifiers: nil, icon: "rectangle", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Group", name: "Group", key: "g", modifiers: ["cmd"], icon: "rectangle.3.group", path: ["Object", "Group"]),
            ActionConfig(label: "Builder", name: "Shape Builder (Shift+M)", key: "m", modifiers: ["shift"], icon: "square.on.circle", path: nil),
            ActionConfig(label: "Forward", name: "Bring Forward", key: "]", modifiers: ["cmd"], icon: "square.2.layers.3d.top.filled", path: ["Object", "Arrange", "Bring Forward"]),
            ActionConfig(label: "Eyedrop", name: "Eyedropper tool (I)", key: "i", modifiers: nil, icon: "eyedropper", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "z", modifiers: ["cmd", "shift"], icon: "arrow.uturn.forward", path: nil),
            ActionConfig(label: "Export", name: "Export for Screens", key: "e", modifiers: ["cmd", "option"], icon: "square.and.arrow.up", path: ["File", "Export", "Export for Screens…"]),
            ActionConfig(label: "Backward", name: "Send Backward", key: "[", modifiers: ["cmd"], icon: "square.2.layers.3d.bottom.filled", path: ["Object", "Arrange", "Send Backward"]),
            ActionConfig(label: "Ungroup", name: "Ungroup", key: "g", modifiers: ["cmd", "shift"], icon: "square.dashed", path: ["Object", "Ungroup"]),
        ]
        m["com.adobe.illustrator"] = AppConfig(name: "Illustrator", enabled: true, actions: inner, more: outer)
    }
    // Adobe Premiere Pro
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Add edit", name: "Add Edit (cut)", key: "k", modifiers: ["cmd"], icon: "scissors", path: ["Sequence", "Add Edit"]),
            ActionConfig(label: "Select", name: "Selection tool (V)", key: "v", modifiers: nil, icon: "cursorarrow", path: nil),
            ActionConfig(label: "Zoom +", name: "Zoom in timeline", key: "=", modifiers: nil, icon: "plus.magnifyingglass", path: ["Sequence", "Zoom In"]),
            ActionConfig(label: "Razor", name: "Razor tool (C)", key: "c", modifiers: nil, icon: "scissors", path: nil),
            ActionConfig(label: "Play", name: "Play / Stop", key: "space", modifiers: nil, icon: "playpause.fill", path: nil),
            ActionConfig(label: "Mark in", name: "Mark In", key: "i", modifiers: nil, icon: "arrow.down.to.line", path: ["Markers", "Mark In"]),
            ActionConfig(label: "Zoom −", name: "Zoom out timeline", key: "-", modifiers: nil, icon: "minus.magnifyingglass", path: ["Sequence", "Zoom Out"]),
            ActionConfig(label: "Mark out", name: "Mark Out", key: "o", modifiers: nil, icon: "arrow.up.to.line", path: ["Markers", "Mark Out"]),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Marker", name: "Add Marker", key: "m", modifiers: nil, icon: "bookmark", path: ["Markers", "Add Marker"]),
            ActionConfig(label: "Ripple", name: "Ripple Delete", key: "forwarddelete", modifiers: ["shift"], icon: "delete.left", path: ["Edit", "Ripple Delete"]),
            ActionConfig(label: "Redo", name: "Redo", key: "z", modifiers: ["cmd", "shift"], icon: "arrow.uturn.forward", path: nil),
            ActionConfig(label: "Snap", name: "Snap in Timeline", key: "s", modifiers: nil, icon: "link", path: ["Sequence", "Snap in Timeline"]),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "Export", name: "Export Media", key: "m", modifiers: ["cmd"], icon: "square.and.arrow.up", path: nil),
            ActionConfig(label: "Speed", name: "Speed/Duration", key: "r", modifiers: ["cmd"], icon: "speedometer", path: ["Clip", "Speed/Duration..."]),
            ActionConfig(label: "Match", name: "Match Frame", key: "f", modifiers: nil, icon: "rectangle.on.rectangle", path: ["Sequence", "Match Frame"]),
        ]
        m["com.adobe.PremierePro.26"] = AppConfig(name: "Premiere 2026", enabled: true, actions: inner, more: outer)
        m["com.adobe.PremierePro.25"] = AppConfig(name: "Premiere Pro 2025", enabled: true, actions: inner, more: outer)
        m["com.adobe.PremierePro.24"] = AppConfig(name: "Premiere Pro 2024", enabled: true, actions: inner, more: outer)
        m["com.adobe.PremierePro.23"] = AppConfig(name: "Premiere Pro 2023", enabled: true, actions: inner, more: outer)
    }
    // Adobe Lightroom Classic
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Pick", name: "Flag as Pick (P)", key: "p", modifiers: nil, icon: "flag.fill", path: nil),
            ActionConfig(label: "Develop", name: "Develop module (D)", key: "d", modifiers: nil, icon: "slider.horizontal.3", path: nil),
            ActionConfig(label: "Next", name: "Next photo", key: "right", modifiers: nil, icon: "chevron.right", path: nil),
            ActionConfig(label: "Crop", name: "Crop tool (R)", key: "r", modifiers: nil, icon: "crop", path: nil),
            ActionConfig(label: "Reject", name: "Flag as Reject (X)", key: "x", modifiers: nil, icon: "xmark", path: nil),
            ActionConfig(label: "Grid", name: "Library Grid (G)", key: "g", modifiers: nil, icon: "square.grid.2x2", path: nil),
            ActionConfig(label: "Previous", name: "Previous photo", key: "left", modifiers: nil, icon: "chevron.left", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Import", name: "Import photos", key: "i", modifiers: ["cmd", "shift"], icon: "square.and.arrow.down", path: nil),
            ActionConfig(label: "Copy set", name: "Copy Develop settings", key: "c", modifiers: ["cmd", "shift"], icon: "doc.on.doc", path: nil),
            ActionConfig(label: "Rotate R", name: "Rotate right", key: "]", modifiers: ["cmd"], icon: "rotate.right", path: nil),
            ActionConfig(label: "Paste set", name: "Paste Develop settings", key: "v", modifiers: ["cmd", "shift"], icon: "doc.on.clipboard", path: nil),
            ActionConfig(label: "Export", name: "Export photos", key: "e", modifiers: ["cmd", "shift"], icon: "square.and.arrow.up", path: nil),
            ActionConfig(label: "Auto tone", name: "Auto Tone", key: "u", modifiers: ["cmd"], icon: "wand.and.stars", path: nil),
            ActionConfig(label: "Rotate L", name: "Rotate left", key: "[", modifiers: ["cmd"], icon: "rotate.left", path: nil),
            ActionConfig(label: "Masking", name: "Open/close Masking", key: "w", modifiers: ["shift"], icon: "circle.lefthalf.filled", path: nil),
        ]
        m["com.adobe.LightroomClassicCC7"] = AppConfig(name: "Lightroom Classic", enabled: true, actions: inner, more: outer)
    }
    // Adobe After Effects
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New comp", name: "New Composition", key: "n", modifiers: ["cmd"], icon: "plus.rectangle", path: nil),
            ActionConfig(label: "Select", name: "Selection tool (V)", key: "v", modifiers: nil, icon: "cursorarrow", path: nil),
            ActionConfig(label: "Zoom +", name: "Zoom in time", key: "=", modifiers: nil, icon: "plus.magnifyingglass", path: nil),
            ActionConfig(label: "Split", name: "Split Layer", key: "d", modifiers: ["cmd", "shift"], icon: "scissors", path: ["Edit", "Split Layer"]),
            ActionConfig(label: "Preview", name: "Play / Stop preview", key: "space", modifiers: nil, icon: "playpause.fill", path: nil),
            ActionConfig(label: "Pen", name: "Pen tool (G)", key: "g", modifiers: nil, icon: "pencil.tip", path: nil),
            ActionConfig(label: "Zoom −", name: "Zoom out time", key: "-", modifiers: nil, icon: "minus.magnifyingglass", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Solid", name: "New Solid layer", key: "y", modifiers: ["cmd"], icon: "square.fill", path: nil),
            ActionConfig(label: "Easy ease", name: "Easy Ease keyframes", key: "f9", modifiers: nil, icon: "point.topleft.down.curvedto.point.bottomright.up", path: nil),
            ActionConfig(label: "Next key", name: "Next keyframe (K)", key: "k", modifiers: nil, icon: "chevron.right", path: nil),
            ActionConfig(label: "Precomp", name: "Pre-compose", key: "c", modifiers: ["cmd", "shift"], icon: "rectangle.stack", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "z", modifiers: ["cmd", "shift"], icon: "arrow.uturn.forward", path: nil),
            ActionConfig(label: "Duplicate", name: "Duplicate", key: "d", modifiers: ["cmd"], icon: "square.on.square", path: ["Edit", "Duplicate"]),
            ActionConfig(label: "Prev key", name: "Previous keyframe (J)", key: "j", modifiers: nil, icon: "chevron.left", path: nil),
            ActionConfig(label: "Encoder", name: "Add to Media Encoder", key: "m", modifiers: ["cmd", "option"], icon: "square.and.arrow.up", path: nil),
        ]
        m["com.adobe.AfterEffects"] = AppConfig(name: "After Effects", enabled: true, actions: inner, more: outer)
    }
    // Sketch
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Frame", name: "Insert Frame (F)", key: "f", modifiers: nil, icon: "number.square", path: nil),
            ActionConfig(label: "Rectangle", name: "Rectangle (R)", key: "r", modifiers: nil, icon: "rectangle", path: nil),
            ActionConfig(label: "Zoom +", name: "Zoom in", key: "=", modifiers: ["cmd", "shift"], icon: "plus.magnifyingglass", path: nil),
            ActionConfig(label: "Text", name: "Text (T)", key: "t", modifiers: nil, icon: "textformat", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "Vector", name: "Vector / Pen (V)", key: "v", modifiers: nil, icon: "pencil.tip", path: nil),
            ActionConfig(label: "Zoom −", name: "Zoom out", key: "-", modifiers: ["cmd"], icon: "minus.magnifyingglass", path: nil),
            ActionConfig(label: "Oval", name: "Oval (O)", key: "o", modifiers: nil, icon: "circle", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Component", name: "Create component", key: "y", modifiers: ["cmd"], icon: "square.on.circle", path: nil),
            ActionConfig(label: "Group", name: "Group", key: "g", modifiers: ["cmd"], icon: "rectangle.3.group", path: nil),
            ActionConfig(label: "Zoom sel", name: "Zoom to selection", key: "2", modifiers: ["cmd"], icon: "viewfinder", path: nil),
            ActionConfig(label: "Duplicate", name: "Duplicate", key: "d", modifiers: ["cmd"], icon: "square.on.square", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "z", modifiers: ["cmd", "shift"], icon: "arrow.uturn.forward", path: nil),
            ActionConfig(label: "Export", name: "Export selection", key: "e", modifiers: ["cmd"], icon: "square.and.arrow.up", path: nil),
            ActionConfig(label: "Zoom fit", name: "Zoom to fit canvas", key: "1", modifiers: ["cmd"], icon: "arrow.up.left.and.arrow.down.right", path: nil),
            ActionConfig(label: "Ungroup", name: "Ungroup", key: "g", modifiers: ["cmd", "shift"], icon: "square.dashed", path: nil),
        ]
        m["com.bohemiancoding.sketch3"] = AppConfig(name: "Sketch", enabled: true, actions: inner, more: outer)
    }
    // Affinity Designer 2
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Pen", name: "Pen tool (P)", key: "p", modifiers: nil, icon: "pencil.tip", path: nil),
            ActionConfig(label: "Move", name: "Move tool (V)", key: "v", modifiers: nil, icon: "cursorarrow", path: nil),
            ActionConfig(label: "Zoom +", name: "Zoom in", key: "=", modifiers: ["cmd", "shift"], icon: "plus.magnifyingglass", path: nil),
            ActionConfig(label: "Node", name: "Node tool (A)", key: "a", modifiers: nil, icon: "cursorarrow.rays", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "Text", name: "Text tools (T)", key: "t", modifiers: nil, icon: "textformat", path: nil),
            ActionConfig(label: "Zoom −", name: "Zoom out", key: "-", modifiers: ["cmd"], icon: "minus.magnifyingglass", path: nil),
            ActionConfig(label: "Shape", name: "Rectangle/Ellipse (M)", key: "m", modifiers: nil, icon: "square.on.circle", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Symbol", name: "Create symbol", key: "k", modifiers: ["cmd", "shift"], icon: "star", path: nil),
            ActionConfig(label: "Group", name: "Group", key: "g", modifiers: ["cmd"], icon: "rectangle.3.group", path: nil),
            ActionConfig(label: "Forward", name: "Move Forward One", key: "]", modifiers: ["cmd"], icon: "square.2.layers.3d.top.filled", path: nil),
            ActionConfig(label: "Duplicate", name: "Duplicate", key: "j", modifiers: ["cmd"], icon: "square.on.square", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "z", modifiers: ["cmd", "shift"], icon: "arrow.uturn.forward", path: nil),
            ActionConfig(label: "Export", name: "Export", key: "s", modifiers: ["cmd", "option", "shift"], icon: "square.and.arrow.up", path: nil),
            ActionConfig(label: "Back one", name: "Move Back One", key: "[", modifiers: ["cmd"], icon: "square.2.layers.3d.bottom.filled", path: nil),
            ActionConfig(label: "Zoom fit", name: "Zoom to Fit", key: "0", modifiers: ["cmd"], icon: "arrow.up.left.and.arrow.down.right", path: nil),
        ]
        m["com.seriflabs.affinitydesigner2"] = AppConfig(name: "Affinity Designer 2", enabled: true, actions: inner, more: outer)
    }
    // Affinity Photo 2
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New layer", name: "New Pixel Layer", key: "n", modifiers: ["cmd", "shift"], icon: "plus.square", path: nil),
            ActionConfig(label: "Move", name: "Move tool (V)", key: "v", modifiers: nil, icon: "cursorarrow", path: nil),
            ActionConfig(label: "Zoom +", name: "Zoom in", key: "=", modifiers: ["cmd", "shift"], icon: "plus.magnifyingglass", path: nil),
            ActionConfig(label: "Brush", name: "Paint Brush (B)", key: "b", modifiers: nil, icon: "paintbrush", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "Erase", name: "Erase tools (E)", key: "e", modifiers: nil, icon: "eraser", path: nil),
            ActionConfig(label: "Zoom −", name: "Zoom out", key: "-", modifiers: ["cmd"], icon: "minus.magnifyingglass", path: nil),
            ActionConfig(label: "Select", name: "Selection Brush (W)", key: "w", modifiers: nil, icon: "lasso", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Duplicate", name: "Duplicate layer", key: "j", modifiers: ["cmd"], icon: "square.on.square", path: nil),
            ActionConfig(label: "Crop", name: "Crop tool (C)", key: "c", modifiers: nil, icon: "crop", path: nil),
            ActionConfig(label: "Brush +", name: "Bigger brush", key: "]", modifiers: nil, icon: "plus.circle", path: nil),
            ActionConfig(label: "Retouch", name: "Retouch tools (J)", key: "j", modifiers: nil, icon: "bandage", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "z", modifiers: ["cmd", "shift"], icon: "arrow.uturn.forward", path: nil),
            ActionConfig(label: "Deselect", name: "Deselect", key: "d", modifiers: ["cmd"], icon: "square.dashed", path: nil),
            ActionConfig(label: "Brush −", name: "Smaller brush", key: "[", modifiers: nil, icon: "minus.circle", path: nil),
            ActionConfig(label: "Zoom fit", name: "Zoom to Fit", key: "0", modifiers: ["cmd"], icon: "arrow.up.left.and.arrow.down.right", path: nil),
        ]
        m["com.seriflabs.affinityphoto2"] = AppConfig(name: "Affinity Photo 2", enabled: true, actions: inner, more: outer)
    }
    // Blender
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Add", name: "Add menu", key: "a", modifiers: ["shift"], icon: "plus", path: nil),
            ActionConfig(label: "Move", name: "Grab / Move (G)", key: "g", modifiers: nil, icon: "move.3d", path: nil),
            ActionConfig(label: "Rotate", name: "Rotate (R)", key: "r", modifiers: nil, icon: "rotate.3d", path: nil),
            ActionConfig(label: "Scale", name: "Scale (S)", key: "s", modifiers: nil, icon: "scale.3d", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "Duplicate", name: "Duplicate (Shift+D)", key: "d", modifiers: ["shift"], icon: "square.on.square", path: nil),
            ActionConfig(label: "Edit mode", name: "Toggle Edit Mode", key: "tab", modifiers: nil, icon: "cube", path: nil),
            ActionConfig(label: "Delete", name: "Delete (X)", key: "x", modifiers: nil, icon: "trash", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Search", name: "Menu Search (F3)", key: "f3", modifiers: nil, icon: "magnifyingglass", path: nil),
            ActionConfig(label: "Frame all", name: "Frame All (Home)", key: "home", modifiers: nil, icon: "arrow.up.left.and.arrow.down.right", path: nil),
            ActionConfig(label: "Sidebar", name: "Toggle Sidebar (N)", key: "n", modifiers: nil, icon: "sidebar.right", path: nil),
            ActionConfig(label: "Hide", name: "Hide selected (H)", key: "h", modifiers: nil, icon: "eye.slash", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "z", modifiers: ["cmd", "shift"], icon: "arrow.uturn.forward", path: nil),
            ActionConfig(label: "Unhide", name: "Reveal hidden", key: "h", modifiers: ["option"], icon: "eye", path: nil),
            ActionConfig(label: "Toolbar", name: "Toggle Toolbar (T)", key: "t", modifiers: nil, icon: "sidebar.left", path: nil),
            ActionConfig(label: "Render", name: "Render frame (F12)", key: "f12", modifiers: nil, icon: "camera", path: nil),
        ]
        m["org.blenderfoundation.blender"] = AppConfig(name: "Blender", enabled: true, actions: inner, more: outer)
    }
    // CapCut
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Split", name: "Split at playhead", key: "b", modifiers: ["cmd"], icon: "scissors", path: nil),
            ActionConfig(label: "Select", name: "Select mode (A)", key: "a", modifiers: nil, icon: "cursorarrow", path: nil),
            ActionConfig(label: "Next", name: "Next frame", key: "right", modifiers: nil, icon: "chevron.right", path: nil),
            ActionConfig(label: "Mark in", name: "Mark In", key: "i", modifiers: nil, icon: "arrow.down.to.line", path: nil),
            ActionConfig(label: "Play", name: "Play / Pause", key: "space", modifiers: nil, icon: "playpause.fill", path: nil),
            ActionConfig(label: "Mark out", name: "Mark Out", key: "o", modifiers: nil, icon: "arrow.up.to.line", path: nil),
            ActionConfig(label: "Previous", name: "Previous frame", key: "left", modifiers: nil, icon: "chevron.left", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Import", name: "Import media", key: "i", modifiers: ["cmd"], icon: "square.and.arrow.down", path: nil),
            ActionConfig(label: "Blade", name: "Split mode (B)", key: "b", modifiers: nil, icon: "scissors", path: nil),
            ActionConfig(label: "Zoom +", name: "Zoom in", key: "=", modifiers: ["cmd"], icon: "plus.magnifyingglass", path: nil),
            ActionConfig(label: "Marker", name: "Add marker", key: "m", modifiers: nil, icon: "bookmark", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "z", modifiers: ["cmd", "shift"], icon: "arrow.uturn.forward", path: nil),
            ActionConfig(label: "Export", name: "Export", key: "e", modifiers: ["cmd"], icon: "square.and.arrow.up", path: nil),
            ActionConfig(label: "Zoom −", name: "Zoom out", key: "-", modifiers: ["cmd"], icon: "minus.magnifyingglass", path: nil),
            ActionConfig(label: "Delete", name: "Delete", key: "delete", modifiers: nil, icon: "trash", path: nil),
        ]
        m["com.lemon.lvoverseas"] = AppConfig(name: "CapCut", enabled: true, actions: inner, more: outer)
    }
    // Canva
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New page", name: "Add empty page", key: "return", modifiers: ["cmd"], icon: "doc.badge.plus", path: nil),
            ActionConfig(label: "Text", name: "Add text (T)", key: "t", modifiers: nil, icon: "textformat", path: nil),
            ActionConfig(label: "Zoom +", name: "Zoom in", key: "=", modifiers: ["cmd"], icon: "plus.magnifyingglass", path: nil),
            ActionConfig(label: "Rectangle", name: "Add rectangle (R)", key: "r", modifiers: nil, icon: "rectangle", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "Duplicate", name: "Duplicate", key: "d", modifiers: ["cmd"], icon: "square.on.square", path: nil),
            ActionConfig(label: "Zoom −", name: "Zoom out", key: "-", modifiers: ["cmd"], icon: "minus.magnifyingglass", path: nil),
            ActionConfig(label: "Actions", name: "Quick actions", key: "e", modifiers: ["cmd"], icon: "sparkles", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "New", name: "Create new design", key: "t", modifiers: ["cmd"], icon: "plus.square", path: nil),
            ActionConfig(label: "Group", name: "Group elements", key: "g", modifiers: ["cmd"], icon: "rectangle.3.group", path: nil),
            ActionConfig(label: "Forward", name: "Arrange forward", key: "]", modifiers: ["cmd"], icon: "square.2.layers.3d.top.filled", path: nil),
            ActionConfig(label: "Zoom fit", name: "Zoom to fit", key: "0", modifiers: ["cmd", "option"], icon: "arrow.up.left.and.arrow.down.right", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "z", modifiers: ["cmd", "shift"], icon: "arrow.uturn.forward", path: nil),
            ActionConfig(label: "Present", name: "Presentation mode", key: "p", modifiers: ["cmd", "option"], icon: "play.rectangle", path: nil),
            ActionConfig(label: "Backward", name: "Arrange backward", key: "[", modifiers: ["cmd"], icon: "square.2.layers.3d.bottom.filled", path: nil),
            ActionConfig(label: "Ungroup", name: "Ungroup elements", key: "g", modifiers: ["cmd", "shift"], icon: "square.dashed", path: nil),
        ]
        m["com.canva.CanvaDesktop"] = AppConfig(name: "Canva", enabled: true, actions: inner, more: outer)
    }
    // Framer
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Frame", name: "Frame tool (F)", key: "f", modifiers: nil, icon: "number.square", path: nil),
            ActionConfig(label: "Insert", name: "Insert menu (I)", key: "i", modifiers: nil, icon: "plus.rectangle.on.rectangle", path: nil),
            ActionConfig(label: "Zoom +", name: "Zoom in", key: "=", modifiers: ["cmd"], icon: "plus.magnifyingglass", path: nil),
            ActionConfig(label: "Text", name: "Text tool (T)", key: "t", modifiers: nil, icon: "textformat", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "Stack", name: "Stack tool (S)", key: "s", modifiers: nil, icon: "rectangle.split.1x2", path: nil),
            ActionConfig(label: "Zoom −", name: "Zoom out", key: "-", modifiers: ["cmd"], icon: "minus.magnifyingglass", path: nil),
            ActionConfig(label: "Preview", name: "Open Preview", key: "p", modifiers: ["cmd"], icon: "play.rectangle", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Component", name: "Create Component", key: "k", modifiers: ["cmd", "option"], icon: "square.on.circle", path: nil),
            ActionConfig(label: "Actions", name: "Quick Actions", key: "k", modifiers: ["cmd"], icon: "command", path: nil),
            ActionConfig(label: "Zoom sel", name: "Zoom to Selection", key: "2", modifiers: ["cmd"], icon: "viewfinder", path: nil),
            ActionConfig(label: "Duplicate", name: "Duplicate", key: "d", modifiers: ["cmd"], icon: "square.on.square", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "z", modifiers: ["cmd", "shift"], icon: "arrow.uturn.forward", path: nil),
            ActionConfig(label: "Publish", name: "Publish Site", key: "p", modifiers: ["cmd", "shift"], icon: "paperplane", path: nil),
            ActionConfig(label: "Zoom fit", name: "Zoom to Fit", key: "1", modifiers: ["cmd"], icon: "arrow.up.left.and.arrow.down.right", path: nil),
            ActionConfig(label: "Group", name: "Group", key: "g", modifiers: ["cmd"], icon: "rectangle.3.group", path: nil),
        ]
        m["com.framer.electron"] = AppConfig(name: "Framer", enabled: true, actions: inner, more: outer)
    }
    // JetBrains IDEs (IntelliJ IDEA, PyCharm, WebStorm)
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Action", name: "Find Action", key: "a", modifiers: ["cmd", "shift"], icon: "command", path: nil),
            ActionConfig(label: "File", name: "Go to File", key: "o", modifiers: ["cmd", "shift"], icon: "doc.text.magnifyingglass", path: nil),
            ActionConfig(label: "Forward", name: "Navigate forward", key: "]", modifiers: ["cmd"], icon: "chevron.right", path: ["Navigate", "Forward"]),
            ActionConfig(label: "Run", name: "Run", key: "r", modifiers: ["ctrl"], icon: "play.fill", path: nil),
            ActionConfig(label: "Fix", name: "Show Context Actions", key: "return", modifiers: ["option"], icon: "lightbulb", path: nil),
            ActionConfig(label: "Comment", name: "Line comment", key: "/", modifiers: ["cmd"], icon: "text.bubble", path: ["Code", "Comment with Line Comment"]),
            ActionConfig(label: "Back", name: "Navigate back", key: "[", modifiers: ["cmd"], icon: "chevron.left", path: ["Navigate", "Back"]),
            ActionConfig(label: "Recent", name: "Recent Files", key: "e", modifiers: ["cmd"], icon: "clock", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Generate", name: "Generate…", key: "n", modifiers: ["cmd"], icon: "plus.square", path: nil),
            ActionConfig(label: "Declare", name: "Go to Declaration", key: "b", modifiers: ["cmd"], icon: "arrow.right.square", path: nil),
            ActionConfig(label: "Usages", name: "Find Usages", key: "f7", modifiers: ["option"], icon: "magnifyingglass", path: nil),
            ActionConfig(label: "Rename", name: "Rename", key: "f6", modifiers: ["shift"], icon: "pencil", path: nil),
            ActionConfig(label: "Reformat", name: "Reformat Code", key: "l", modifiers: ["cmd", "option"], icon: "text.alignleft", path: ["Code", "Reformat Code"]),
            ActionConfig(label: "Terminal", name: "Terminal", key: "f12", modifiers: ["option"], icon: "terminal", path: nil),
            ActionConfig(label: "Find all", name: "Find in Files", key: "f", modifiers: ["cmd", "shift"], icon: "doc.text.magnifyingglass", path: nil),
            ActionConfig(label: "Debug", name: "Debug", key: "d", modifiers: ["ctrl"], icon: "ladybug", path: nil),
        ]
        m["com.jetbrains.intellij"] = AppConfig(name: "IntelliJ IDEA", enabled: true, actions: inner, more: outer)
        m["com.jetbrains.intellij.ce"] = AppConfig(name: "IntelliJ IDEA CE", enabled: true, actions: inner, more: outer)
        m["com.jetbrains.pycharm"] = AppConfig(name: "PyCharm", enabled: true, actions: inner, more: outer)
        m["com.jetbrains.pycharm.ce"] = AppConfig(name: "PyCharm CE", enabled: true, actions: inner, more: outer)
        m["com.jetbrains.WebStorm"] = AppConfig(name: "WebStorm", enabled: true, actions: inner, more: outer)
    }
    // Android Studio
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Action", name: "Find Action", key: "a", modifiers: ["cmd", "shift"], icon: "command", path: nil),
            ActionConfig(label: "File", name: "Go to File", key: "o", modifiers: ["cmd", "shift"], icon: "doc.text.magnifyingglass", path: nil),
            ActionConfig(label: "Forward", name: "Navigate forward", key: "]", modifiers: ["cmd"], icon: "chevron.right", path: ["Navigate", "Forward"]),
            ActionConfig(label: "Run", name: "Run", key: "r", modifiers: ["ctrl"], icon: "play.fill", path: nil),
            ActionConfig(label: "Fix", name: "Show Context Actions", key: "return", modifiers: ["option"], icon: "lightbulb", path: nil),
            ActionConfig(label: "Comment", name: "Line comment", key: "/", modifiers: ["cmd"], icon: "text.bubble", path: ["Code", "Comment with Line Comment"]),
            ActionConfig(label: "Back", name: "Navigate back", key: "[", modifiers: ["cmd"], icon: "chevron.left", path: ["Navigate", "Back"]),
            ActionConfig(label: "Recent", name: "Recent Files", key: "e", modifiers: ["cmd"], icon: "clock", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Generate", name: "Generate code", key: "n", modifiers: ["cmd"], icon: "plus.square", path: nil),
            ActionConfig(label: "Declare", name: "Go to Declaration", key: "b", modifiers: ["cmd"], icon: "arrow.right.square", path: nil),
            ActionConfig(label: "Apply", name: "Apply Changes", key: "r", modifiers: ["ctrl", "cmd"], icon: "bolt", path: nil),
            ActionConfig(label: "Rename", name: "Rename", key: "f6", modifiers: ["shift"], icon: "pencil", path: nil),
            ActionConfig(label: "Reformat", name: "Reformat Code", key: "l", modifiers: ["cmd", "option"], icon: "text.alignleft", path: ["Code", "Reformat Code"]),
            ActionConfig(label: "Logcat", name: "Logcat window", key: "6", modifiers: ["cmd"], icon: "list.bullet.rectangle", path: nil),
            ActionConfig(label: "Gradle", name: "Sync Gradle files", key: "", modifiers: nil, icon: "arrow.triangle.2.circlepath", path: ["File", "Sync Project with Gradle Files"]),
            ActionConfig(label: "Debug", name: "Debug", key: "d", modifiers: ["ctrl"], icon: "ladybug", path: nil),
        ]
        m["com.google.android.studio"] = AppConfig(name: "Android Studio", enabled: true, actions: inner, more: outer)
    }
    // Sublime Text
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Commands", name: "Command Palette", key: "p", modifiers: ["cmd", "shift"], icon: "command", path: nil),
            ActionConfig(label: "Goto", name: "Goto Anything", key: "p", modifiers: ["cmd"], icon: "doc.text.magnifyingglass", path: nil),
            ActionConfig(label: "Forward", name: "Jump Forward", key: "-", modifiers: ["ctrl", "shift"], icon: "chevron.right", path: ["Goto", "Jump Forward"]),
            ActionConfig(label: "Symbol", name: "Goto Symbol", key: "r", modifiers: ["cmd"], icon: "number", path: nil),
            ActionConfig(label: "Find all", name: "Find in Files", key: "f", modifiers: ["cmd", "shift"], icon: "magnifyingglass", path: nil),
            ActionConfig(label: "Comment", name: "Toggle Comment", key: "/", modifiers: ["cmd"], icon: "text.bubble", path: ["Edit", "Comment", "Toggle Comment"]),
            ActionConfig(label: "Back", name: "Jump Back", key: "-", modifiers: ["ctrl"], icon: "chevron.left", path: ["Goto", "Jump Back"]),
            ActionConfig(label: "Line", name: "Goto Line", key: "g", modifiers: ["ctrl"], icon: "text.line.first.and.arrowtriangle.forward", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "New", name: "New File", key: "n", modifiers: ["cmd"], icon: "doc.badge.plus", path: ["File", "New File"]),
            ActionConfig(label: "Add next", name: "Quick Add Next", key: "d", modifiers: ["cmd"], icon: "plus.rectangle.on.rectangle", path: ["Find", "Quick Add Next"]),
            ActionConfig(label: "Next tab", name: "Next tab", key: "]", modifiers: ["cmd", "shift"], icon: "arrow.right.square", path: nil),
            ActionConfig(label: "Lines", name: "Split into Lines", key: "l", modifiers: ["cmd", "shift"], icon: "list.bullet", path: ["Selection", "Split into Lines"]),
            ActionConfig(label: "Dup line", name: "Duplicate Line", key: "d", modifiers: ["cmd", "shift"], icon: "square.on.square", path: ["Edit", "Line", "Duplicate Line"]),
            ActionConfig(label: "Console", name: "Show Console", key: "`", modifiers: ["ctrl"], icon: "terminal", path: nil),
            ActionConfig(label: "Prev tab", name: "Previous tab", key: "[", modifiers: ["cmd", "shift"], icon: "arrow.left.square", path: nil),
            ActionConfig(label: "Sel line", name: "Expand to Line", key: "l", modifiers: ["cmd"], icon: "text.cursor", path: nil),
        ]
        m["com.sublimetext.4"] = AppConfig(name: "Sublime Text", enabled: true, actions: inner, more: outer)
        m["com.sublimetext.3"] = AppConfig(name: "Sublime Text 3", enabled: true, actions: inner, more: outer)
    }
    // Visual Studio Code
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Commands", name: "Command Palette", key: "p", modifiers: ["cmd", "shift"], icon: "command", path: nil),
            ActionConfig(label: "Open", name: "Quick Open file", key: "p", modifiers: ["cmd"], icon: "doc.text.magnifyingglass", path: nil),
            ActionConfig(label: "Forward", name: "Go forward", key: "-", modifiers: ["ctrl", "shift"], icon: "chevron.right", path: ["Go", "Forward"]),
            ActionConfig(label: "Terminal", name: "Toggle terminal", key: "`", modifiers: ["ctrl"], icon: "terminal", path: ["View", "Terminal"]),
            ActionConfig(label: "Search", name: "Search in files", key: "f", modifiers: ["cmd", "shift"], icon: "magnifyingglass", path: ["View", "Search"]),
            ActionConfig(label: "Comment", name: "Toggle line comment", key: "/", modifiers: ["cmd"], icon: "text.bubble", path: ["Edit", "Toggle Line Comment"]),
            ActionConfig(label: "Back", name: "Go back", key: "-", modifiers: ["ctrl"], icon: "chevron.left", path: ["Go", "Back"]),
            ActionConfig(label: "Sidebar", name: "Toggle sidebar", key: "b", modifiers: ["cmd"], icon: "sidebar.left", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "New file", name: "New File", key: "n", modifiers: ["cmd"], icon: "doc.badge.plus", path: nil),
            ActionConfig(label: "Definition", name: "Go to Definition", key: "f12", modifiers: nil, icon: "arrow.right.square", path: ["Go", "Go to Definition"]),
            ActionConfig(label: "Next err", name: "Next problem", key: "f8", modifiers: nil, icon: "exclamationmark.triangle", path: nil),
            ActionConfig(label: "Rename", name: "Rename Symbol", key: "f2", modifiers: nil, icon: "pencil", path: nil),
            ActionConfig(label: "Format", name: "Format Document", key: "f", modifiers: ["shift", "option"], icon: "text.alignleft", path: nil),
            ActionConfig(label: "Split", name: "Split editor", key: "\\", modifiers: ["cmd"], icon: "rectangle.split.2x1", path: nil),
            ActionConfig(label: "Prev err", name: "Previous problem", key: "f8", modifiers: ["shift"], icon: "exclamationmark.triangle", path: nil),
            ActionConfig(label: "Git", name: "Source Control", key: "g", modifiers: ["ctrl", "shift"], icon: "arrow.triangle.branch", path: ["View", "Source Control"]),
        ]
        m["com.microsoft.VSCode"] = AppConfig(name: "VS Code", enabled: true, actions: inner, more: outer)
        m["com.microsoft.VSCodeInsiders"] = AppConfig(name: "VS Code Insiders", enabled: true, actions: inner, more: outer)
    }
    // Cursor (now Grok Build)
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Agent", name: "Toggle agent panel", key: "i", modifiers: ["cmd"], icon: "sparkles", path: nil),
            ActionConfig(label: "Open", name: "Quick Open file", key: "p", modifiers: ["cmd"], icon: "doc.text.magnifyingglass", path: nil),
            ActionConfig(label: "Forward", name: "Go forward", key: "-", modifiers: ["ctrl", "shift"], icon: "chevron.right", path: ["Go", "Forward"]),
            ActionConfig(label: "Terminal", name: "Toggle terminal", key: "`", modifiers: ["ctrl"], icon: "terminal", path: ["View", "Terminal"]),
            ActionConfig(label: "Inline", name: "Inline edit", key: "k", modifiers: ["cmd"], icon: "wand.and.stars", path: nil),
            ActionConfig(label: "Comment", name: "Toggle line comment", key: "/", modifiers: ["cmd"], icon: "text.bubble", path: ["Edit", "Toggle Line Comment"]),
            ActionConfig(label: "Back", name: "Go back", key: "-", modifiers: ["ctrl"], icon: "chevron.left", path: ["Go", "Back"]),
            ActionConfig(label: "Commands", name: "Command Palette", key: "p", modifiers: ["cmd", "shift"], icon: "command", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "To chat", name: "Add selection to chat", key: "l", modifiers: ["cmd", "shift"], icon: "plus.bubble", path: nil),
            ActionConfig(label: "Definition", name: "Go to Definition", key: "f12", modifiers: nil, icon: "arrow.right.square", path: ["Go", "Go to Definition"]),
            ActionConfig(label: "Next err", name: "Next problem", key: "f8", modifiers: nil, icon: "exclamationmark.triangle", path: nil),
            ActionConfig(label: "Rename", name: "Rename Symbol", key: "f2", modifiers: nil, icon: "pencil", path: nil),
            ActionConfig(label: "Search", name: "Search in files", key: "f", modifiers: ["cmd", "shift"], icon: "magnifyingglass", path: ["View", "Search"]),
            ActionConfig(label: "Format", name: "Format Document", key: "f", modifiers: ["shift", "option"], icon: "text.alignleft", path: nil),
            ActionConfig(label: "Prev err", name: "Previous problem", key: "f8", modifiers: ["shift"], icon: "exclamationmark.triangle", path: nil),
            ActionConfig(label: "Sidebar", name: "Toggle sidebar", key: "b", modifiers: ["cmd"], icon: "sidebar.left", path: nil),
        ]
        m["com.todesktop.230313mzl4w4u92"] = AppConfig(name: "Cursor", enabled: true, actions: inner, more: outer)
    }
    // Zed
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Commands", name: "Command palette", key: "p", modifiers: ["cmd", "shift"], icon: "command", path: nil),
            ActionConfig(label: "Files", name: "File finder", key: "p", modifiers: ["cmd"], icon: "doc.text.magnifyingglass", path: nil),
            ActionConfig(label: "Forward", name: "Go forward", key: "-", modifiers: ["ctrl", "shift"], icon: "chevron.right", path: nil),
            ActionConfig(label: "Terminal", name: "Toggle terminal", key: "`", modifiers: ["ctrl"], icon: "terminal", path: nil),
            ActionConfig(label: "Search", name: "Project search", key: "f", modifiers: ["cmd", "shift"], icon: "magnifyingglass", path: nil),
            ActionConfig(label: "Comment", name: "Toggle comments", key: "/", modifiers: ["cmd"], icon: "text.bubble", path: nil),
            ActionConfig(label: "Back", name: "Go back", key: "-", modifiers: ["ctrl"], icon: "chevron.left", path: nil),
            ActionConfig(label: "Left dock", name: "Toggle left dock", key: "b", modifiers: ["cmd"], icon: "sidebar.left", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Agent", name: "Agent panel", key: "/", modifiers: ["cmd", "shift"], icon: "sparkles", path: nil),
            ActionConfig(label: "Definition", name: "Go to definition", key: "f12", modifiers: nil, icon: "arrow.right.square", path: nil),
            ActionConfig(label: "Next diag", name: "Next diagnostic", key: "f8", modifiers: nil, icon: "exclamationmark.triangle", path: nil),
            ActionConfig(label: "Rename", name: "Rename symbol", key: "f2", modifiers: nil, icon: "pencil", path: nil),
            ActionConfig(label: "Format", name: "Format", key: "i", modifiers: ["cmd", "shift"], icon: "text.alignleft", path: nil),
            ActionConfig(label: "Split", name: "Split right", key: "\\", modifiers: ["cmd"], icon: "rectangle.split.2x1", path: nil),
            ActionConfig(label: "Prev diag", name: "Previous diagnostic", key: "f8", modifiers: ["shift"], icon: "exclamationmark.triangle", path: nil),
            ActionConfig(label: "Git", name: "Git panel", key: "g", modifiers: ["ctrl", "shift"], icon: "arrow.triangle.branch", path: nil),
        ]
        m["dev.zed.Zed"] = AppConfig(name: "Zed", enabled: true, actions: inner, more: outer)
        m["dev.zed.Zed-Preview"] = AppConfig(name: "Zed Preview", enabled: true, actions: inner, more: outer)
    }
    // DaVinci Resolve
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Split", name: "Split clip at playhead", key: "\\", modifiers: ["cmd"], icon: "scissors", path: nil),
            ActionConfig(label: "Select", name: "Selection mode (A)", key: "a", modifiers: nil, icon: "cursorarrow", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "z", modifiers: ["cmd", "shift"], icon: "arrow.uturn.forward", path: nil),
            ActionConfig(label: "Blade", name: "Blade mode (B)", key: "b", modifiers: nil, icon: "scissors", path: nil),
            ActionConfig(label: "Play", name: "Play / Stop", key: "space", modifiers: nil, icon: "playpause.fill", path: nil),
            ActionConfig(label: "Mark in", name: "Mark In (I)", key: "i", modifiers: nil, icon: "arrow.down.to.line", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "Mark out", name: "Mark Out (O)", key: "o", modifiers: nil, icon: "arrow.up.to.line", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Marker", name: "Add Marker (M)", key: "m", modifiers: nil, icon: "bookmark", path: nil),
            ActionConfig(label: "Zoom +", name: "Zoom in", key: "=", modifiers: ["cmd"], icon: "plus.magnifyingglass", path: nil),
            ActionConfig(label: "Play ▶▶", name: "Play forward (L)", key: "l", modifiers: nil, icon: "forward.fill", path: nil),
            ActionConfig(label: "Snap", name: "Toggle snapping (N)", key: "n", modifiers: nil, icon: "link", path: nil),
            ActionConfig(label: "Stop", name: "Stop (K)", key: "k", modifiers: nil, icon: "stop.fill", path: nil),
            ActionConfig(label: "Zoom fit", name: "Zoom to fit (Shift+Z)", key: "z", modifiers: ["shift"], icon: "arrow.up.left.and.arrow.down.right", path: nil),
            ActionConfig(label: "◀◀ Play", name: "Play reverse (J)", key: "j", modifiers: nil, icon: "backward.fill", path: nil),
            ActionConfig(label: "Zoom −", name: "Zoom out", key: "-", modifiers: ["cmd"], icon: "minus.magnifyingglass", path: nil),
        ]
        m["com.blackmagic-design.DaVinciResolve"] = AppConfig(name: "DaVinci Resolve", enabled: true, actions: inner, more: outer)
        m["com.blackmagic-design.DaVinciResolveLite"] = AppConfig(name: "DaVinci Resolve", enabled: true, actions: inner, more: outer)
    }
    // Slack
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New Msg", name: "New Message", key: "n", modifiers: ["cmd"], icon: "square.and.pencil", path: nil),
            ActionConfig(label: "Search", name: "Search", key: "k", modifiers: ["cmd"], icon: "magnifyingglass", path: nil),
            ActionConfig(label: "Next Unrd", name: "Next Unread Channel", key: "down", modifiers: ["option", "shift"], icon: "arrow.down.circle", path: nil),
            ActionConfig(label: "Threads", name: "Threads", key: "t", modifiers: ["cmd", "shift"], icon: "bubble.left.and.bubble.right", path: nil),
            ActionConfig(label: "Activity", name: "Activity", key: "m", modifiers: ["cmd", "shift"], icon: "bell", path: nil),
            ActionConfig(label: "Huddle", name: "Start/Leave Huddle", key: "h", modifiers: ["cmd", "shift"], icon: "headphones", path: nil),
            ActionConfig(label: "Prev Unrd", name: "Previous Unread Channel", key: "up", modifiers: ["option", "shift"], icon: "arrow.up.circle", path: nil),
            ActionConfig(label: "DMs", name: "Direct Messages", key: "k", modifiers: ["cmd", "shift"], icon: "person.2", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Canvas", name: "New Canvas", key: "n", modifiers: ["cmd", "shift"], icon: "doc.richtext", path: nil),
            ActionConfig(label: "Upload", name: "Upload a File", key: "o", modifiers: ["cmd"], icon: "paperclip", path: nil),
            ActionConfig(label: "Forward", name: "Forward in History", key: "]", modifiers: ["cmd"], icon: "chevron.right", path: nil),
            ActionConfig(label: "Mute Hdl", name: "Toggle Huddle Mute", key: "space", modifiers: ["cmd", "shift"], icon: "mic.slash", path: nil),
            ActionConfig(label: "Shot", name: "Screenshot", key: "screenshot", modifiers: nil, icon: "camera.viewfinder", path: nil),
            ActionConfig(label: "Status", name: "Set Status", key: "y", modifiers: ["cmd", "shift"], icon: "face.smiling", path: nil),
            ActionConfig(label: "Back", name: "Back in History", key: "[", modifiers: ["cmd"], icon: "chevron.left", path: nil),
            ActionConfig(label: "Channels", name: "Browse Channels", key: "l", modifiers: ["cmd", "shift"], icon: "number", path: nil),
        ]
        m["com.tinyspeck.slackmacgap"] = AppConfig(name: "Slack", enabled: true, actions: inner, more: outer)
    }
    // Discord
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Switcher", name: "Quick Switcher", key: "k", modifiers: ["cmd"], icon: "magnifyingglass", path: nil),
            ActionConfig(label: "Mute", name: "Toggle Mute", key: "m", modifiers: ["cmd", "shift"], icon: "mic.slash", path: nil),
            ActionConfig(label: "Next Chan", name: "Next Channel", key: "down", modifiers: ["option"], icon: "chevron.down", path: nil),
            ActionConfig(label: "Deafen", name: "Toggle Deafen", key: "d", modifiers: ["cmd", "shift"], icon: "speaker.slash", path: nil),
            ActionConfig(label: "Search", name: "Search", key: "f", modifiers: ["cmd"], icon: "text.magnifyingglass", path: nil),
            ActionConfig(label: "Emoji", name: "Emoji Picker", key: "e", modifiers: ["cmd"], icon: "face.smiling", path: nil),
            ActionConfig(label: "Prev Chan", name: "Previous Channel", key: "up", modifiers: ["option"], icon: "chevron.up", path: nil),
            ActionConfig(label: "Upload", name: "Upload a File", key: "u", modifiers: ["cmd", "shift"], icon: "paperclip", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Server", name: "Create or Join Server", key: "n", modifiers: ["cmd", "shift"], icon: "plus.circle", path: nil),
            ActionConfig(label: "GIF", name: "GIF Picker", key: "g", modifiers: ["cmd"], icon: "photo", path: nil),
            ActionConfig(label: "Next Unrd", name: "Next Unread Channel", key: "down", modifiers: ["option", "shift"], icon: "arrow.down.circle", path: nil),
            ActionConfig(label: "Sounds", name: "Soundboard", key: "b", modifiers: ["cmd", "shift"], icon: "speaker.wave.2", path: nil),
            ActionConfig(label: "Shot", name: "Screenshot", key: "screenshot", modifiers: nil, icon: "camera.viewfinder", path: nil),
            ActionConfig(label: "Inbox", name: "Inbox", key: "i", modifiers: ["cmd"], icon: "tray", path: nil),
            ActionConfig(label: "Prev Unrd", name: "Previous Unread Channel", key: "up", modifiers: ["option", "shift"], icon: "arrow.up.circle", path: nil),
            ActionConfig(label: "Pins", name: "Pinned Messages", key: "p", modifiers: ["cmd"], icon: "pin", path: nil),
        ]
        m["com.hnc.Discord"] = AppConfig(name: "Discord", enabled: true, actions: inner, more: outer)
    }
    // Zoom
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Mute", name: "Mute/Unmute Audio", key: "a", modifiers: ["cmd", "shift"], icon: "mic.slash", path: nil),
            ActionConfig(label: "Video", name: "Start/Stop Video", key: "v", modifiers: ["cmd", "shift"], icon: "video.slash", path: nil),
            ActionConfig(label: "Share", name: "Start/Stop Share Screen", key: "s", modifiers: ["cmd", "shift"], icon: "rectangle.on.rectangle", path: nil),
            ActionConfig(label: "Hand", name: "Raise/Lower Hand", key: "y", modifiers: ["option"], icon: "hand.raised", path: nil),
            ActionConfig(label: "Leave", name: "Leave/End Meeting", key: "w", modifiers: ["cmd"], icon: "phone.down", path: nil),
            ActionConfig(label: "Chat", name: "Show/Hide Meeting Chat", key: "h", modifiers: ["cmd", "shift"], icon: "bubble.left", path: nil),
            ActionConfig(label: "People", name: "Show/Hide Participants", key: "u", modifiers: ["cmd"], icon: "person.2", path: nil),
            ActionConfig(label: "React", name: "Reactions Panel", key: "y", modifiers: ["cmd", "shift"], icon: "face.smiling", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Start", name: "Start Meeting", key: "v", modifiers: ["cmd", "ctrl"], icon: "video.badge.plus", path: nil),
            ActionConfig(label: "Join", name: "Join Meeting", key: "j", modifiers: ["cmd"], icon: "link", path: nil),
            ActionConfig(label: "Next Page", name: "Next Gallery Page", key: "n", modifiers: ["ctrl"], icon: "chevron.right", path: nil),
            ActionConfig(label: "Record", name: "Start/Stop Recording", key: "r", modifiers: ["cmd", "shift"], icon: "record.circle", path: nil),
            ActionConfig(label: "Pause Shr", name: "Pause/Resume Share", key: "t", modifiers: ["cmd", "shift"], icon: "pause.rectangle", path: nil),
            ActionConfig(label: "Invite", name: "Invite People", key: "i", modifiers: ["cmd"], icon: "person.badge.plus", path: nil),
            ActionConfig(label: "Prev Page", name: "Previous Gallery Page", key: "p", modifiers: ["ctrl"], icon: "chevron.left", path: nil),
            ActionConfig(label: "View", name: "Switch Meeting View", key: "w", modifiers: ["cmd", "shift"], icon: "square.grid.2x2", path: nil),
        ]
        m["us.zoom.xos"] = AppConfig(name: "Zoom", enabled: true, actions: inner, more: outer)
    }
    // Microsoft Teams
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New Chat", name: "New Chat", key: "n", modifiers: ["cmd"], icon: "square.and.pencil", path: nil),
            ActionConfig(label: "Mute", name: "Toggle Mute", key: "m", modifiers: ["cmd", "shift"], icon: "mic.slash", path: nil),
            ActionConfig(label: "Forward", name: "Go Forward", key: "]", modifiers: ["cmd"], icon: "chevron.right", path: nil),
            ActionConfig(label: "Video", name: "Toggle Video", key: "o", modifiers: ["cmd", "shift"], icon: "video.slash", path: nil),
            ActionConfig(label: "Leave", name: "End Call / Leave", key: "h", modifiers: ["cmd", "shift"], icon: "phone.down", path: nil),
            ActionConfig(label: "Hand", name: "Raise/Lower Hand", key: "k", modifiers: ["cmd", "shift"], icon: "hand.raised", path: nil),
            ActionConfig(label: "Back", name: "Go Back", key: "[", modifiers: ["cmd"], icon: "chevron.left", path: nil),
            ActionConfig(label: "Share", name: "Share Content", key: "e", modifiers: ["cmd", "shift"], icon: "rectangle.on.rectangle", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Search", name: "Search", key: "e", modifiers: ["cmd"], icon: "magnifyingglass", path: nil),
            ActionConfig(label: "Go To", name: "Go to Chat or Channel", key: "g", modifiers: ["cmd"], icon: "arrow.right.square", path: nil),
            ActionConfig(label: "Unread", name: "Unread Items", key: "u", modifiers: ["cmd", "option"], icon: "envelope.badge", path: nil),
            ActionConfig(label: "Details", name: "Toggle Details Pane", key: "d", modifiers: ["cmd"], icon: "sidebar.right", path: nil),
            ActionConfig(label: "Mark Read", name: "Mark All as Read", key: "escape", modifiers: ["shift"], icon: "checkmark.circle", path: nil),
            ActionConfig(label: "Reply", name: "Reply to Last Message", key: "r", modifiers: ["cmd", "shift"], icon: "arrowshape.turn.up.left", path: nil),
            ActionConfig(label: "Mentions", name: "Mentions", key: "m", modifiers: ["cmd", "option"], icon: "at", path: nil),
            ActionConfig(label: "Settings", name: "Settings", key: ",", modifiers: ["cmd"], icon: "gearshape", path: nil),
        ]
        m["com.microsoft.teams2"] = AppConfig(name: "Microsoft Teams", enabled: true, actions: inner, more: outer)
    }
    // WhatsApp
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New Chat", name: "New Chat", key: "n", modifiers: ["cmd"], icon: "square.and.pencil", path: ["File", "‎New Chat"]),
            ActionConfig(label: "Search", name: "Search Chats", key: "f", modifiers: ["cmd"], icon: "magnifyingglass", path: ["File", "‎Search"]),
            ActionConfig(label: "Next", name: "Next Chat", key: "]", modifiers: ["cmd", "shift"], icon: "chevron.right", path: ["View", "‎Next Chat"]),
            ActionConfig(label: "Find", name: "Search in Chat", key: "f", modifiers: ["cmd", "option"], icon: "text.magnifyingglass", path: ["‎Chat", "‎Search Chat"]),
            ActionConfig(label: "Close", name: "Close Chat", key: "w", modifiers: ["cmd", "shift"], icon: "xmark", path: ["‎Chat", "‎Close Chat"]),
            ActionConfig(label: "Info", name: "Contact Info", key: "i", modifiers: ["cmd", "shift"], icon: "person.crop.circle", path: ["‎Chat", "‎Contact Info"]),
            ActionConfig(label: "Previous", name: "Previous Chat", key: "[", modifiers: ["cmd", "shift"], icon: "chevron.left", path: ["View", "‎Previous Chat"]),
            ActionConfig(label: "Shot", name: "Screenshot", key: "screenshot", modifiers: nil, icon: "camera.viewfinder", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "New Group", name: "New Group", key: "n", modifiers: ["cmd", "shift"], icon: "person.3", path: ["File", "‎New group"]),
            ActionConfig(label: "Voice", name: "Voice Call", key: "", modifiers: nil, icon: "phone", path: ["‎Chat", "‎Voice Call"]),
            ActionConfig(label: "Calls", name: "Calls Tab", key: "4", modifiers: ["ctrl"], icon: "phone.badge.waveform", path: ["View", "‎Calls"]),
            ActionConfig(label: "Mute Mic", name: "Mute Microphone", key: "m", modifiers: ["cmd", "ctrl"], icon: "mic.slash", path: ["‎Call", "‎Mute Microphone"]),
            ActionConfig(label: "End Call", name: "End Call", key: "w", modifiers: ["cmd", "ctrl"], icon: "phone.down", path: ["‎Call", "‎End Call"]),
            ActionConfig(label: "Camera", name: "Turn Off Camera", key: "v", modifiers: ["cmd", "ctrl"], icon: "video.slash", path: ["‎Call", "‎Turn Off Camera"]),
            ActionConfig(label: "Chats", name: "Chats Tab", key: "1", modifiers: ["ctrl"], icon: "bubble.left.and.bubble.right", path: ["View", "‎Chats"]),
            ActionConfig(label: "Video", name: "Video Call", key: "", modifiers: nil, icon: "video", path: ["‎Chat", "‎Video Call"]),
        ]
        m["net.whatsapp.WhatsApp"] = AppConfig(name: "WhatsApp", enabled: true, actions: inner, more: outer)
    }
    // Telegram
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Search", name: "Quick Search", key: "k", modifiers: ["cmd"], icon: "magnifyingglass", path: ["Telegram", "Quick Search"]),
            ActionConfig(label: "Global", name: "Global Search", key: "f", modifiers: ["cmd", "shift"], icon: "globe", path: ["Edit", "Global Search"]),
            ActionConfig(label: "Find", name: "Search Messages", key: "f", modifiers: ["cmd"], icon: "text.magnifyingglass", path: nil),
            ActionConfig(label: "Emoji", name: "Emoji & Symbols", key: "", modifiers: nil, icon: "face.smiling", path: ["Edit", "Emoji & Symbols"]),
            ActionConfig(label: "Hide", name: "Hide Window", key: "w", modifiers: ["cmd"], icon: "eye.slash", path: ["Telegram", "Hide"]),
            ActionConfig(label: "Lock", name: "Lock by Passcode", key: "l", modifiers: ["cmd"], icon: "lock", path: nil),
            ActionConfig(label: "Settings", name: "Settings", key: ",", modifiers: ["cmd"], icon: "gearshape", path: ["Telegram", "Settings…"]),
            ActionConfig(label: "Shot", name: "Screenshot", key: "screenshot", modifiers: nil, icon: "camera.viewfinder", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Bold", name: "Bold", key: "b", modifiers: ["cmd"], icon: "bold", path: nil),
            ActionConfig(label: "Italic", name: "Italic", key: "i", modifiers: ["cmd"], icon: "italic", path: nil),
            ActionConfig(label: "Mono", name: "Monospace", key: "k", modifiers: ["cmd", "shift"], icon: "chevron.left.forwardslash.chevron.right", path: nil),
            ActionConfig(label: "Link", name: "Hyperlink", key: "u", modifiers: ["cmd"], icon: "link", path: nil),
            ActionConfig(label: "Minimize", name: "Minimize Window", key: "m", modifiers: ["cmd"], icon: "minus.square", path: ["Window", "Minimize"]),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: ["Edit", "Undo"]),
            ActionConfig(label: "Redo", name: "Redo", key: "z", modifiers: ["cmd", "shift"], icon: "arrow.uturn.forward", path: ["Edit", "Redo"]),
            ActionConfig(label: "Full Scrn", name: "Enter Full Screen", key: "", modifiers: nil, icon: "arrow.up.left.and.arrow.down.right", path: ["View", "Enter Full Screen"]),
        ]
        m["ru.keepcoder.Telegram"] = AppConfig(name: "Telegram", enabled: true, actions: inner, more: outer)
    }
    // Notion
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New Page", name: "New Page", key: "n", modifiers: ["cmd"], icon: "doc.badge.plus", path: nil),
            ActionConfig(label: "Search", name: "Search", key: "p", modifiers: ["cmd"], icon: "magnifyingglass", path: nil),
            ActionConfig(label: "Forward", name: "Go Forward", key: "]", modifiers: ["cmd"], icon: "chevron.right", path: nil),
            ActionConfig(label: "Copy Link", name: "Copy Page Link", key: "l", modifiers: ["cmd"], icon: "link", path: nil),
            ActionConfig(label: "Comment", name: "Add Comment", key: "m", modifiers: ["cmd", "shift"], icon: "text.bubble", path: nil),
            ActionConfig(label: "New Tab", name: "New Tab", key: "t", modifiers: ["cmd"], icon: "plus.square.on.square", path: nil),
            ActionConfig(label: "Back", name: "Go Back", key: "[", modifiers: ["cmd"], icon: "chevron.left", path: nil),
            ActionConfig(label: "Sidebar", name: "Toggle Sidebar", key: "\\", modifiers: ["cmd"], icon: "sidebar.left", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "New Win", name: "New Window", key: "n", modifiers: ["cmd", "shift"], icon: "macwindow.badge.plus", path: nil),
            ActionConfig(label: "Find", name: "Find in Page", key: "f", modifiers: ["cmd"], icon: "text.magnifyingglass", path: nil),
            ActionConfig(label: "Next WS", name: "Next Workspace", key: "]", modifiers: ["ctrl", "shift"], icon: "arrow.right.circle", path: nil),
            ActionConfig(label: "Dark Mode", name: "Toggle Dark Mode", key: "l", modifiers: ["cmd", "shift"], icon: "circle.lefthalf.filled", path: nil),
            ActionConfig(label: "Shot", name: "Screenshot", key: "screenshot", modifiers: nil, icon: "camera.viewfinder", path: nil),
            ActionConfig(label: "Reopen", name: "Reopen Closed Tab", key: "t", modifiers: ["cmd", "shift"], icon: "arrow.uturn.backward.square", path: nil),
            ActionConfig(label: "Prev WS", name: "Previous Workspace", key: "[", modifiers: ["ctrl", "shift"], icon: "arrow.left.circle", path: nil),
            ActionConfig(label: "Up Level", name: "Go to Parent Page", key: "u", modifiers: ["cmd", "shift"], icon: "arrow.up.doc", path: nil),
        ]
        m["notion.id"] = AppConfig(name: "Notion", enabled: true, actions: inner, more: outer)
    }
    // Obsidian
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New Note", name: "New Note", key: "n", modifiers: ["cmd"], icon: "square.and.pencil", path: nil),
            ActionConfig(label: "Switcher", name: "Quick Switcher", key: "o", modifiers: ["cmd"], icon: "magnifyingglass", path: nil),
            ActionConfig(label: "Forward", name: "Navigate Forward", key: "right", modifiers: ["cmd", "option"], icon: "chevron.right", path: nil),
            ActionConfig(label: "Commands", name: "Command Palette", key: "p", modifiers: ["cmd"], icon: "command", path: nil),
            ActionConfig(label: "Read/Edit", name: "Toggle Reading View", key: "e", modifiers: ["cmd"], icon: "book", path: nil),
            ActionConfig(label: "Search", name: "Search Vault", key: "f", modifiers: ["cmd", "shift"], icon: "text.magnifyingglass", path: nil),
            ActionConfig(label: "Back", name: "Navigate Back", key: "left", modifiers: ["cmd", "option"], icon: "chevron.left", path: nil),
            ActionConfig(label: "New Tab", name: "New Tab", key: "t", modifiers: ["cmd"], icon: "plus.square.on.square", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Reopen", name: "Reopen Closed Tab", key: "t", modifiers: ["cmd", "shift"], icon: "arrow.uturn.backward.square", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "Next Tab", name: "Next Tab", key: "tab", modifiers: ["ctrl"], icon: "arrow.right.to.line", path: nil),
            ActionConfig(label: "Bold", name: "Bold", key: "b", modifiers: ["cmd"], icon: "bold", path: nil),
            ActionConfig(label: "Del Line", name: "Delete Line", key: "k", modifiers: ["cmd", "shift"], icon: "delete.left", path: nil),
            ActionConfig(label: "Italic", name: "Italic", key: "i", modifiers: ["cmd"], icon: "italic", path: nil),
            ActionConfig(label: "Prev Tab", name: "Previous Tab", key: "tab", modifiers: ["ctrl", "shift"], icon: "arrow.left.to.line", path: nil),
            ActionConfig(label: "Plain", name: "Paste as Plain Text", key: "v", modifiers: ["cmd", "shift"], icon: "doc.on.clipboard", path: nil),
        ]
        m["md.obsidian"] = AppConfig(name: "Obsidian", enabled: true, actions: inner, more: outer)
    }
    // Microsoft Word
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New", name: "New Document", key: "n", modifiers: ["cmd"], icon: "doc.badge.plus", path: nil),
            ActionConfig(label: "Save", name: "Save", key: "s", modifiers: ["cmd"], icon: "square.and.arrow.down", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "y", modifiers: ["cmd"], icon: "arrow.uturn.forward", path: nil),
            ActionConfig(label: "Find", name: "Find", key: "f", modifiers: ["cmd"], icon: "magnifyingglass", path: nil),
            ActionConfig(label: "Print", name: "Print", key: "p", modifiers: ["cmd"], icon: "printer", path: nil),
            ActionConfig(label: "Comment", name: "Insert Comment", key: "a", modifiers: ["cmd", "option"], icon: "text.bubble", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "Track", name: "Track Changes", key: "e", modifiers: ["cmd", "shift"], icon: "pencil.and.list.clipboard", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Page Brk", name: "Insert Page Break", key: "return", modifiers: ["cmd"], icon: "doc.append", path: nil),
            ActionConfig(label: "Replace", name: "Find and Replace", key: "h", modifiers: ["ctrl"], icon: "arrow.left.arrow.right", path: nil),
            ActionConfig(label: "Font +", name: "Increase Font Size", key: ".", modifiers: ["cmd", "shift"], icon: "textformat.size.larger", path: nil),
            ActionConfig(label: "Center", name: "Center Align", key: "e", modifiers: ["cmd"], icon: "text.aligncenter", path: nil),
            ActionConfig(label: "Save As", name: "Save As", key: "s", modifiers: ["cmd", "shift"], icon: "square.and.arrow.down.on.square", path: nil),
            ActionConfig(label: "Go To", name: "Go To", key: "g", modifiers: ["cmd", "option"], icon: "arrow.right.to.line", path: nil),
            ActionConfig(label: "Font -", name: "Decrease Font Size", key: ",", modifiers: ["cmd", "shift"], icon: "textformat.size.smaller", path: nil),
            ActionConfig(label: "Spelling", name: "Spelling and Grammar", key: "l", modifiers: ["cmd", "option"], icon: "textformat.abc", path: nil),
        ]
        m["com.microsoft.Word"] = AppConfig(name: "Microsoft Word", enabled: true, actions: inner, more: outer)
    }
    // Microsoft Excel
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New", name: "New Workbook", key: "n", modifiers: ["cmd"], icon: "doc.badge.plus", path: nil),
            ActionConfig(label: "Save", name: "Save", key: "s", modifiers: ["cmd"], icon: "square.and.arrow.down", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "y", modifiers: ["cmd"], icon: "arrow.uturn.forward", path: nil),
            ActionConfig(label: "AutoSum", name: "AutoSum", key: "t", modifiers: ["cmd", "shift"], icon: "sum", path: nil),
            ActionConfig(label: "Print", name: "Print", key: "p", modifiers: ["cmd"], icon: "printer", path: nil),
            ActionConfig(label: "Filter", name: "Toggle AutoFilter", key: "f", modifiers: ["cmd", "shift"], icon: "line.3.horizontal.decrease.circle", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "Format", name: "Format Cells", key: "1", modifiers: ["cmd"], icon: "tablecells", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Insert", name: "Insert Cells", key: "=", modifiers: ["ctrl", "shift"], icon: "plus.rectangle", path: nil),
            ActionConfig(label: "Fill Down", name: "Fill Down", key: "d", modifiers: ["cmd"], icon: "arrow.down.to.line", path: nil),
            ActionConfig(label: "Next Sht", name: "Next Sheet", key: "right", modifiers: ["option"], icon: "chevron.right", path: nil),
            ActionConfig(label: "Paste Spl", name: "Paste Special", key: "v", modifiers: ["cmd", "ctrl"], icon: "doc.on.clipboard", path: nil),
            ActionConfig(label: "Delete", name: "Delete Cells", key: "-", modifiers: ["cmd"], icon: "minus.rectangle", path: nil),
            ActionConfig(label: "Fill Rght", name: "Fill Right", key: "r", modifiers: ["cmd"], icon: "arrow.right.to.line", path: nil),
            ActionConfig(label: "Prev Sht", name: "Previous Sheet", key: "left", modifiers: ["option"], icon: "chevron.left", path: nil),
            ActionConfig(label: "Find", name: "Find", key: "f", modifiers: ["ctrl"], icon: "magnifyingglass", path: nil),
        ]
        m["com.microsoft.Excel"] = AppConfig(name: "Microsoft Excel", enabled: true, actions: inner, more: outer)
    }
    // Microsoft PowerPoint
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New Slide", name: "New Slide", key: "n", modifiers: ["cmd", "shift"], icon: "plus.rectangle.on.rectangle", path: nil),
            ActionConfig(label: "Save", name: "Save", key: "s", modifiers: ["cmd"], icon: "square.and.arrow.down", path: nil),
            ActionConfig(label: "Redo", name: "Redo", key: "y", modifiers: ["cmd"], icon: "arrow.uturn.forward", path: nil),
            ActionConfig(label: "Present", name: "Start Slide Show", key: "return", modifiers: ["cmd", "shift"], icon: "play.rectangle", path: nil),
            ActionConfig(label: "Duplicate", name: "Duplicate Slide", key: "d", modifiers: ["cmd", "shift"], icon: "plus.square.on.square", path: nil),
            ActionConfig(label: "Comment", name: "New Comment", key: "m", modifiers: ["cmd", "shift"], icon: "text.bubble", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "Link", name: "Insert Hyperlink", key: "k", modifiers: ["cmd"], icon: "link", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "New", name: "New Presentation", key: "n", modifiers: ["cmd"], icon: "doc.badge.plus", path: nil),
            ActionConfig(label: "Find", name: "Find", key: "f", modifiers: ["cmd"], icon: "magnifyingglass", path: nil),
            ActionConfig(label: "Next", name: "Next Slide (Show)", key: "pagedown", modifiers: nil, icon: "chevron.right", path: nil),
            ActionConfig(label: "Group", name: "Group", key: "g", modifiers: ["cmd", "option"], icon: "square.on.square", path: nil),
            ActionConfig(label: "End Show", name: "End Slide Show", key: "escape", modifiers: nil, icon: "stop.circle", path: nil),
            ActionConfig(label: "Ungroup", name: "Ungroup", key: "g", modifiers: ["cmd", "shift", "option"], icon: "square.on.square.dashed", path: nil),
            ActionConfig(label: "Previous", name: "Previous Slide (Show)", key: "pageup", modifiers: nil, icon: "chevron.left", path: nil),
            ActionConfig(label: "Sorter", name: "Slide Sorter View", key: "2", modifiers: ["cmd"], icon: "square.grid.2x2", path: nil),
        ]
        m["com.microsoft.Powerpoint"] = AppConfig(name: "Microsoft PowerPoint", enabled: true, actions: inner, more: outer)
    }
    // Microsoft Outlook
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New", name: "New Message", key: "n", modifiers: ["cmd"], icon: "square.and.pencil", path: nil),
            ActionConfig(label: "Reply", name: "Reply", key: "r", modifiers: ["cmd"], icon: "arrowshape.turn.up.left", path: nil),
            ActionConfig(label: "Next", name: "Next Message", key: "]", modifiers: ["ctrl"], icon: "chevron.right", path: nil),
            ActionConfig(label: "Forward", name: "Forward", key: "j", modifiers: ["cmd"], icon: "arrowshape.turn.up.right", path: nil),
            ActionConfig(label: "Delete", name: "Delete", key: "delete", modifiers: nil, icon: "trash", path: nil),
            ActionConfig(label: "Reply All", name: "Reply All", key: "r", modifiers: ["cmd", "shift"], icon: "arrowshape.turn.up.left.2", path: nil),
            ActionConfig(label: "Previous", name: "Previous Message", key: "[", modifiers: ["ctrl"], icon: "chevron.left", path: nil),
            ActionConfig(label: "Archive", name: "Archive", key: "e", modifiers: ["ctrl"], icon: "archivebox", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Send", name: "Send Message", key: "return", modifiers: ["cmd"], icon: "paperplane", path: nil),
            ActionConfig(label: "Search", name: "Search Folder", key: "f", modifiers: ["cmd", "option"], icon: "magnifyingglass", path: nil),
            ActionConfig(label: "Calendar", name: "Switch to Calendar", key: "2", modifiers: ["cmd"], icon: "calendar", path: nil),
            ActionConfig(label: "Flag", name: "Flag for Today", key: "1", modifiers: ["ctrl"], icon: "flag", path: nil),
            ActionConfig(label: "Junk", name: "Mark as Junk", key: "j", modifiers: ["cmd", "shift"], icon: "xmark.bin", path: nil),
            ActionConfig(label: "Unread", name: "Mark as Unread", key: "t", modifiers: ["cmd", "shift"], icon: "envelope.badge", path: nil),
            ActionConfig(label: "Mail", name: "Switch to Mail", key: "1", modifiers: ["cmd"], icon: "envelope", path: nil),
            ActionConfig(label: "Move", name: "Move to Folder", key: "m", modifiers: ["cmd", "shift"], icon: "folder", path: nil),
        ]
        m["com.microsoft.Outlook"] = AppConfig(name: "Microsoft Outlook", enabled: true, actions: inner, more: outer)
    }
    // Spotify
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Play", name: "Play / Pause", key: "space", modifiers: nil, icon: "playpause", path: nil),
            ActionConfig(label: "Like", name: "Like / Unlike Song", key: "b", modifiers: ["option", "shift"], icon: "heart", path: nil),
            ActionConfig(label: "Next", name: "Next Track", key: "right", modifiers: ["cmd"], icon: "forward.end", path: nil),
            ActionConfig(label: "Shuffle", name: "Shuffle", key: "s", modifiers: ["option"], icon: "shuffle", path: nil),
            ActionConfig(label: "Search", name: "Search", key: "k", modifiers: ["cmd"], icon: "magnifyingglass", path: nil),
            ActionConfig(label: "Repeat", name: "Repeat", key: "r", modifiers: ["option"], icon: "repeat", path: nil),
            ActionConfig(label: "Previous", name: "Previous Track", key: "left", modifiers: ["cmd"], icon: "backward.end", path: nil),
            ActionConfig(label: "Queue", name: "Queue", key: "q", modifiers: ["option", "shift"], icon: "list.bullet", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Home", name: "Home", key: "h", modifiers: ["option", "shift"], icon: "house", path: nil),
            ActionConfig(label: "Liked", name: "Liked Songs", key: "s", modifiers: ["option", "shift"], icon: "heart.text.square", path: nil),
            ActionConfig(label: "Vol Up", name: "Volume Up", key: "up", modifiers: ["cmd"], icon: "speaker.wave.3", path: nil),
            ActionConfig(label: "Library", name: "Your Library", key: "0", modifiers: ["option", "shift"], icon: "books.vertical", path: nil),
            ActionConfig(label: "Mute", name: "Mute / Unmute", key: "m", modifiers: nil, icon: "speaker.slash", path: nil),
            ActionConfig(label: "NP View", name: "Now Playing View", key: "r", modifiers: ["option", "shift"], icon: "sidebar.right", path: nil),
            ActionConfig(label: "Vol Down", name: "Volume Down", key: "down", modifiers: ["cmd"], icon: "speaker.wave.1", path: nil),
            ActionConfig(label: "Now Play", name: "Go to Now Playing", key: "j", modifiers: ["option", "shift"], icon: "music.note", path: nil),
        ]
        m["com.spotify.client"] = AppConfig(name: "Spotify", enabled: true, actions: inner, more: outer)
    }
    // Linear
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New Issue", name: "Create Issue", key: "c", modifiers: nil, icon: "square.and.pencil", path: nil),
            ActionConfig(label: "Command", name: "Command Menu", key: "k", modifiers: ["cmd"], icon: "command", path: nil),
            ActionConfig(label: "Status", name: "Change Status", key: "s", modifiers: nil, icon: "circle.dashed", path: nil),
            ActionConfig(label: "Assign", name: "Assign to…", key: "a", modifiers: nil, icon: "person.crop.circle.badge.plus", path: nil),
            ActionConfig(label: "Search", name: "Search", key: "/", modifiers: nil, icon: "magnifyingglass", path: nil),
            ActionConfig(label: "Priority", name: "Set Priority", key: "p", modifiers: nil, icon: "exclamationmark.circle", path: nil),
            ActionConfig(label: "Assign Me", name: "Assign to Me", key: "i", modifiers: nil, icon: "person.crop.circle", path: nil),
            ActionConfig(label: "Labels", name: "Add Labels", key: "l", modifiers: nil, icon: "tag", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Template", name: "Issue from Template", key: "c", modifiers: ["option"], icon: "doc.on.doc", path: nil),
            ActionConfig(label: "Copy ID", name: "Copy Issue ID", key: ".", modifiers: ["cmd"], icon: "number", path: nil),
            ActionConfig(label: "Due Date", name: "Set Due Date", key: "d", modifiers: ["shift"], icon: "calendar", path: nil),
            ActionConfig(label: "Estimate", name: "Set Estimate", key: "e", modifiers: ["shift"], icon: "chart.bar", path: nil),
            ActionConfig(label: "Shot", name: "Screenshot", key: "screenshot", modifiers: nil, icon: "camera.viewfinder", path: nil),
            ActionConfig(label: "Copy URL", name: "Copy Issue URL", key: ",", modifiers: ["cmd", "shift"], icon: "link", path: nil),
            ActionConfig(label: "Move Team", name: "Move to Another Team", key: "m", modifiers: ["cmd", "shift"], icon: "arrow.right.square", path: nil),
            ActionConfig(label: "Submit", name: "Save / Submit", key: "return", modifiers: ["cmd"], icon: "paperplane", path: nil),
        ]
        m["com.linear"] = AppConfig(name: "Linear", enabled: true, actions: inner, more: outer)
    }
    // Things 3
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New To-Do", name: "New To-Do", key: "n", modifiers: ["cmd"], icon: "plus.circle", path: nil),
            ActionConfig(label: "Search", name: "Quick Find", key: "f", modifiers: ["cmd"], icon: "magnifyingglass", path: nil),
            ActionConfig(label: "Do Today", name: "Start Today", key: "t", modifiers: ["cmd"], icon: "star", path: nil),
            ActionConfig(label: "Complete", name: "Complete", key: "k", modifiers: ["cmd"], icon: "checkmark.circle", path: nil),
            ActionConfig(label: "When", name: "When…", key: "s", modifiers: ["cmd"], icon: "calendar", path: nil),
            ActionConfig(label: "Deadline", name: "Add Deadline", key: "d", modifiers: ["cmd", "shift"], icon: "flag", path: nil),
            ActionConfig(label: "Someday", name: "Start Someday", key: "o", modifiers: ["cmd"], icon: "archivebox", path: nil),
            ActionConfig(label: "Move", name: "Move to List", key: "m", modifiers: ["cmd", "shift"], icon: "arrow.right.square", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Project", name: "New Project", key: "n", modifiers: ["cmd", "option"], icon: "folder.badge.plus", path: nil),
            ActionConfig(label: "Inbox", name: "Go to Inbox", key: "1", modifiers: ["cmd"], icon: "tray", path: nil),
            ActionConfig(label: "Today View", name: "Go to Today", key: "2", modifiers: ["cmd"], icon: "star.circle", path: nil),
            ActionConfig(label: "Upcoming", name: "Go to Upcoming", key: "3", modifiers: ["cmd"], icon: "calendar.badge.clock", path: nil),
            ActionConfig(label: "Cancel", name: "Cancel Item", key: "k", modifiers: ["cmd", "option"], icon: "xmark.circle", path: nil),
            ActionConfig(label: "Tags", name: "Edit Tags", key: "t", modifiers: ["cmd", "shift"], icon: "tag", path: nil),
            ActionConfig(label: "Evening", name: "Start This Evening", key: "e", modifiers: ["cmd"], icon: "moon", path: nil),
            ActionConfig(label: "Sidebar", name: "Show/Hide Sidebar", key: "/", modifiers: ["cmd"], icon: "sidebar.left", path: nil),
        ]
        m["com.culturedcode.ThingsMac"] = AppConfig(name: "Things 3", enabled: true, actions: inner, more: outer)
    }
    // Todoist
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "Add Task", name: "Quick Add Task", key: "n", modifiers: ["cmd"], icon: "plus.circle", path: nil),
            ActionConfig(label: "Search", name: "Search", key: "f", modifiers: ["cmd"], icon: "magnifyingglass", path: nil),
            ActionConfig(label: "Today", name: "Open Today", key: "2", modifiers: ["cmd"], icon: "star", path: nil),
            ActionConfig(label: "Complete", name: "Complete Task", key: "e", modifiers: nil, icon: "checkmark.circle", path: nil),
            ActionConfig(label: "Edit", name: "Edit Task", key: "e", modifiers: ["cmd"], icon: "pencil", path: nil),
            ActionConfig(label: "Schedule", name: "Set Date", key: "t", modifiers: nil, icon: "calendar", path: nil),
            ActionConfig(label: "Inbox", name: "Open Inbox", key: "1", modifiers: ["cmd"], icon: "tray", path: nil),
            ActionConfig(label: "Priority", name: "Change Priority", key: "y", modifiers: nil, icon: "flag", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Add Here", name: "Add Task to List", key: "a", modifiers: nil, icon: "plus.square", path: nil),
            ActionConfig(label: "Find", name: "Quick Find", key: "k", modifiers: ["cmd"], icon: "text.magnifyingglass", path: nil),
            ActionConfig(label: "Upcoming", name: "Open Upcoming", key: "3", modifiers: ["cmd"], icon: "calendar.badge.clock", path: nil),
            ActionConfig(label: "P1", name: "Priority 1", key: "1", modifiers: nil, icon: "exclamationmark.3", path: nil),
            ActionConfig(label: "Undo", name: "Undo", key: "z", modifiers: ["cmd"], icon: "arrow.uturn.backward", path: nil),
            ActionConfig(label: "No Date", name: "Remove Date", key: "t", modifiers: ["shift"], icon: "calendar.badge.minus", path: nil),
            ActionConfig(label: "Sidebar", name: "Open/Close Sidebar", key: "m", modifiers: nil, icon: "sidebar.left", path: nil),
            ActionConfig(label: "Settings", name: "Settings", key: ",", modifiers: ["cmd"], icon: "gearshape", path: nil),
        ]
        m["com.todoist.mac.Todoist"] = AppConfig(name: "Todoist", enabled: true, actions: inner, more: outer)
    }
    // ChatGPT
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New Chat", name: "New Chat", key: "n", modifiers: ["cmd"], icon: "square.and.pencil", path: nil),
            ActionConfig(label: "Search", name: "Search Chats", key: "k", modifiers: ["cmd"], icon: "magnifyingglass", path: nil),
            ActionConfig(label: "Next", name: "Next Sidebar Item", key: "]", modifiers: ["cmd", "option"], icon: "chevron.right", path: nil),
            ActionConfig(label: "Temp Chat", name: "New Temporary Chat", key: "n", modifiers: ["cmd", "shift"], icon: "clock.arrow.circlepath", path: nil),
            ActionConfig(label: "Shot", name: "Screenshot", key: "screenshot", modifiers: nil, icon: "camera.viewfinder", path: nil),
            ActionConfig(label: "Sidebar", name: "Toggle Sidebar", key: "s", modifiers: ["cmd", "shift"], icon: "sidebar.left", path: nil),
            ActionConfig(label: "Previous", name: "Previous Sidebar Item", key: "[", modifiers: ["cmd", "option"], icon: "chevron.left", path: nil),
            ActionConfig(label: "Copy Code", name: "Copy Last Code Block", key: ";", modifiers: ["cmd", "shift"], icon: "doc.on.doc", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "New Tab", name: "New Tab", key: "t", modifiers: ["cmd"], icon: "plus.square.on.square", path: nil),
            ActionConfig(label: "Rename", name: "Rename Chat", key: "r", modifiers: ["cmd", "option"], icon: "pencil", path: nil),
            ActionConfig(label: "Forward", name: "Forward", key: "]", modifiers: ["cmd"], icon: "arrow.right", path: nil),
            ActionConfig(label: "Pin", name: "Pin/Unpin Chat", key: "p", modifiers: ["cmd", "option"], icon: "pin", path: nil),
            ActionConfig(label: "Close", name: "Close Tab", key: "w", modifiers: ["cmd"], icon: "xmark", path: nil),
            ActionConfig(label: "Archive", name: "Archive Chat", key: "a", modifiers: ["cmd", "shift"], icon: "archivebox", path: nil),
            ActionConfig(label: "Back", name: "Back", key: "[", modifiers: ["cmd"], icon: "arrow.left", path: nil),
            ActionConfig(label: "Settings", name: "Settings", key: ",", modifiers: ["cmd"], icon: "gearshape", path: nil),
        ]
        m["com.openai.codex"] = AppConfig(name: "ChatGPT", enabled: true, actions: inner, more: outer)
    }
    // Claude
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New", name: "New Session", key: "n", modifiers: ["cmd"], icon: "square.and.pencil", path: ["File", "New Session"]),
            ActionConfig(label: "Search", name: "Search", key: "k", modifiers: ["cmd", "shift"], icon: "magnifyingglass", path: ["Go", "Search…"]),
            ActionConfig(label: "Next", name: "Next Session", key: "]", modifiers: ["cmd", "shift"], icon: "chevron.right", path: ["Go", "Next Session"]),
            ActionConfig(label: "Palette", name: "Command Palette", key: "k", modifiers: ["cmd"], icon: "command", path: ["View", "Command Palette…"]),
            ActionConfig(label: "Close", name: "Close Session", key: "w", modifiers: ["cmd"], icon: "xmark", path: ["File", "Close Session"]),
            ActionConfig(label: "Sidebar", name: "Toggle Sidebar", key: "b", modifiers: ["cmd"], icon: "sidebar.left", path: ["View", "Hide Sidebar"]),
            ActionConfig(label: "Previous", name: "Previous Session", key: "[", modifiers: ["cmd", "shift"], icon: "chevron.left", path: ["Go", "Previous Session"]),
            ActionConfig(label: "Shot", name: "Screenshot", key: "screenshot", modifiers: nil, icon: "camera.viewfinder", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "New Win", name: "New Window", key: "n", modifiers: ["cmd", "option"], icon: "macwindow.badge.plus", path: ["File", "New Window"]),
            ActionConfig(label: "Side Chat", name: "Show Side Chat", key: ";", modifiers: ["cmd"], icon: "bubble.left.and.bubble.right", path: ["View", "Show Side Chat"]),
            ActionConfig(label: "Forward", name: "Forward", key: "]", modifiers: ["cmd"], icon: "arrow.right", path: ["Go", "Forward"]),
            ActionConfig(label: "Waiting", name: "Next Waiting Session", key: "j", modifiers: ["cmd", "shift"], icon: "hourglass", path: ["Go", "Next Waiting Session"]),
            ActionConfig(label: "Reopen", name: "Reopen Closed Session", key: "t", modifiers: ["cmd", "shift"], icon: "arrow.uturn.backward.square", path: ["File", "Reopen Closed Session"]),
            ActionConfig(label: "Settings", name: "Settings", key: ",", modifiers: ["cmd"], icon: "gearshape", path: ["Claude", "Settings…"]),
            ActionConfig(label: "Back", name: "Back", key: "[", modifiers: ["cmd"], icon: "arrow.left", path: ["Go", "Back"]),
            ActionConfig(label: "Shortcuts", name: "Keyboard Shortcuts", key: "/", modifiers: ["cmd"], icon: "keyboard", path: ["Help", "Keyboard Shortcuts"]),
        ]
        m["com.anthropic.claudefordesktop"] = AppConfig(name: "Claude", enabled: true, actions: inner, more: outer)
    }
    // 1Password
    do {
        let inner: [ActionConfig] = [
            ActionConfig(label: "New Item", name: "New Item", key: "n", modifiers: ["cmd"], icon: "plus.circle", path: nil),
            ActionConfig(label: "Search", name: "Search Items", key: "f", modifiers: ["cmd"], icon: "magnifyingglass", path: nil),
            ActionConfig(label: "Forward", name: "Go Forward", key: "]", modifiers: ["cmd"], icon: "chevron.right", path: nil),
            ActionConfig(label: "Copy Pass", name: "Copy Password", key: "c", modifiers: ["cmd", "shift"], icon: "key", path: nil),
            ActionConfig(label: "Edit", name: "Edit Item", key: "e", modifiers: ["cmd"], icon: "pencil", path: nil),
            ActionConfig(label: "Copy User", name: "Copy Username", key: "c", modifiers: ["cmd"], icon: "person", path: nil),
            ActionConfig(label: "Back", name: "Go Back", key: "[", modifiers: ["cmd"], icon: "chevron.left", path: nil),
            ActionConfig(label: "Copy OTP", name: "Copy One-Time Password", key: "c", modifiers: ["cmd", "option"], icon: "lock.rotation", path: nil),
        ]
        let outer: [ActionConfig] = [
            ActionConfig(label: "Open&Fill", name: "Open Website and Fill", key: "f", modifiers: ["cmd", "shift"], icon: "safari", path: nil),
            ActionConfig(label: "Reveal", name: "Reveal/Conceal Fields", key: "r", modifiers: ["cmd"], icon: "eye", path: nil),
            ActionConfig(label: "All Accts", name: "All Accounts", key: "1", modifiers: ["cmd"], icon: "person.2", path: nil),
            ActionConfig(label: "Save", name: "Save Changes", key: "s", modifiers: ["cmd"], icon: "square.and.arrow.down", path: nil),
            ActionConfig(label: "Close", name: "Close Window", key: "w", modifiers: ["cmd"], icon: "xmark", path: nil),
            ActionConfig(label: "New Win", name: "Open in New Window", key: "o", modifiers: ["cmd"], icon: "macwindow", path: nil),
            ActionConfig(label: "Sidebar", name: "Collapse/Expand Sidebar", key: "d", modifiers: ["cmd", "shift"], icon: "sidebar.left", path: nil),
            ActionConfig(label: "Lock", name: "Lock 1Password", key: "l", modifiers: ["cmd", "shift"], icon: "lock", path: nil),
        ]
        m["com.1password.1password"] = AppConfig(name: "1Password", enabled: true, actions: inner, more: outer)
    }
    return m
}()
