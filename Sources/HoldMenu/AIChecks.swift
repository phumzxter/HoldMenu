import AppKit
import SwiftUI
import UniformTypeIdentifiers

// "Did AI write this?" and "Did AI make this photo?": the windows, and finding what to check.
// The checks themselves are in AIDetect.swift. Everything stays on the Mac.

// MARK: - Text

enum AITextTool {
    static func run(app: NSRunningApplication?, near point: NSPoint) {
        let pid = app?.processIdentifier
        DispatchQueue.global(qos: .userInitiated).async {
            let direct = pid.flatMap { Peek.selectedText(pid: $0) }
            DispatchQueue.main.async {
                if let t = direct { show(t, near: point); return }
                // Not every app says what's selected: copy it instead (the clipboard is put back).
                if let app = app, !app.isActive { app.activate() }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    Peek.copySelection { text in show(text ?? "", near: point) }
                }
            }
        }
    }

    private static func show(_ text: String, near point: NSPoint) {
        _ = ToolPanel.show(near: point, width: 420) { close in AITextCard(text: text, close: close) }
    }
}

private struct AITextCard: View {
    @State var text: String
    let close: () -> Void
    @State var result: AITextCheck.Result? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ToolHeader(symbol: Tool.aiText.symbol, title: "Did AI write this?",
                       subtitle: result == nil ? "Select text in any app and use this tool, or paste it here." : nil, close: close)
            TextEditor(text: $text)
                .font(.system(size: 12))
                .frame(height: result == nil ? 150 : 70)
                .scrollContentBackground(.hidden)
                .padding(6)
                .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 8))
                .onChange(of: text) { _ in if result != nil { result = nil; refitPanels() } }
            if let r = result {
                resultView(r)
            } else {
                HStack {
                    Text("\(wordCount) words").font(.system(size: 11)).foregroundStyle(.secondary)
                    Spacer()
                    Button("Paste") { if let s = NSPasteboard.general.string(forType: .string) { text = s } }.controlSize(.small)
                    Button("Check") { check() }
                        .controlSize(.small)
                        .keyboardShortcut(.defaultAction)
                        .disabled(wordCount < AITextCheck.minimumWords)
                }
                if wordCount > 0 && wordCount < AITextCheck.minimumWords {
                    Text("Needs at least \(AITextCheck.minimumWords) words to say anything useful.")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
            }
        }
        .onAppear { if result == nil && wordCount >= AITextCheck.minimumWords { check() } }
    }

    private var wordCount: Int { text.split { $0.isWhitespace || $0.isNewline }.count }

    private func check() {
        let t = text
        DispatchQueue.global(qos: .userInitiated).async {
            let r = AITextCheck.analyse(t)
            DispatchQueue.main.async { result = r; refitPanels() }
        }
    }

    @ViewBuilder private func resultView(_ r: AITextCheck.Result) -> some View {
        VerdictBadge(text: r.verdict.title, color: r.verdict.color)
        Text(r.verdict.explanation).font(.system(size: 12)).fixedSize(horizontal: false, vertical: true)
        if !r.signals.isEmpty {
            VStack(alignment: .leading, spacing: 5) {
                ForEach(r.signals, id: \.self) { s in
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: s.towardsAI ? "arrow.up.right.circle.fill" : "arrow.down.left.circle.fill")
                            .foregroundStyle(s.towardsAI ? Color.orange : Color.green).font(.system(size: 11))
                        Text(s.text).font(.system(size: 11.5)).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        Text(AITextCheck.disclaimer).font(.system(size: 10.5)).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true)
    }
}

struct ScoreBar: View {
    let value: Double   // 0 = person, 1 = AI
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(LinearGradient(colors: [.green.opacity(0.5), .yellow.opacity(0.5), .orange.opacity(0.6)],
                                              startPoint: .leading, endPoint: .trailing))
                Circle().fill(Color.primary).frame(width: 10, height: 10)
                    .offset(x: max(0, min(g.size.width - 10, g.size.width * value - 5)))
            }
        }
        .frame(height: 10)
        .help("Left: reads like a person. Right: reads like AI.")
    }
}

// MARK: - Photos

enum AIImageTool {
    static func run(app: NSRunningApplication?, at point: NSPoint) {
        AIImageModel.shared.phase = .finding
        let panel = ToolPanel.show(near: point, width: 400) { close in AIImageCard(close: close) }
        panel.keepOpen = true   // the open/choose dialog takes focus
        DispatchQueue.global(qos: .userInitiated).async {
            let found = locate(app: app, at: point)
            DispatchQueue.main.async { AIImageCard.load(found) }
        }
    }

    enum Source { case file(URL), web(URL), none }

    // The photo to check: the image under the pointer in a browser or app, the file selected in Finder,
    // or the document open in the app (Preview...).
    static func locate(app: NSRunningApplication?, at point: NSPoint) -> Source {
        if let pid = app?.processIdentifier { Peek.wakeAccessibility(pid) }
        if var el = Peek.element(at: point) {
            for _ in 0..<6 {
                let role = Peek.value(el, kAXRoleAttribute) as? String
                if role == kAXImageRole || role == "AXImage" {
                    if let u = Peek.value(el, kAXURLAttribute), let url = (u as? URL) ?? (u as? String).flatMap(URL.init(string:)) {
                        return url.isFileURL ? .file(url) : .web(url)
                    }
                }
                guard let parent = Peek.value(el, kAXParentAttribute) else { break }
                el = parent as! AXUIElement
            }
        }
        if app?.bundleIdentifier == "com.apple.finder", let url = finderSelection(), isImage(url) { return .file(url) }
        if let pid = app?.processIdentifier {
            let a = AXUIElementCreateApplication(pid)
            if let win = Peek.value(a, kAXFocusedWindowAttribute), let doc = Peek.value(win as! AXUIElement, kAXDocumentAttribute) as? String,
               let url = URL(string: doc), url.isFileURL, isImage(url) { return .file(url) }
        }
        return .none
    }

    static func isImage(_ url: URL) -> Bool {
        guard let t = UTType(filenameExtension: url.pathExtension.lowercased()) else { return false }
        return t.conforms(to: .image)
    }

    private static func finderSelection() -> URL? {
        let script = NSAppleScript(source: """
        tell application "Finder"
            set s to selection
            if (count of s) is 0 then return ""
            return POSIX path of (item 1 of s as alias)
        end tell
        """)
        var err: NSDictionary?
        guard let path = script?.executeAndReturnError(&err).stringValue, !path.isEmpty else { return nil }
        return URL(fileURLWithPath: path)
    }
}

final class AIImageModel: ObservableObject {
    static let shared = AIImageModel()
    @Published var phase: Phase = .finding
    enum Phase { case finding, empty, loading(String), done(name: String, image: NSImage?, finding: AIImageCheck.Finding), failed(String) }

    func check(file url: URL) {
        phase = .loading(url.lastPathComponent)
        DispatchQueue.global(qos: .userInitiated).async {
            guard let data = try? Data(contentsOf: url) else {
                DispatchQueue.main.async { self.phase = .failed("Couldn't open \(url.lastPathComponent).") }
                return
            }
            self.finish(name: url.lastPathComponent, data: data)
        }
    }

    func check(web url: URL) {
        phase = .loading(url.host ?? "the web")
        var req = URLRequest(url: url, timeoutInterval: 15)
        req.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15",
                     forHTTPHeaderField: "User-Agent")
        URLSession(configuration: .ephemeral).dataTask(with: req) { data, _, error in
            guard let data = data, !data.isEmpty else {
                DispatchQueue.main.async { self.phase = .failed(error?.localizedDescription ?? "Couldn't download the image.") }
                return
            }
            self.finish(name: url.lastPathComponent.isEmpty ? (url.host ?? "image") : url.lastPathComponent, data: data, fromWeb: true)
        }.resume()
    }

    private func finish(name: String, data: Data, fromWeb: Bool = false) {
        let finding = AIImageCheck.inspect(data, fromWeb: fromWeb)
        let image = NSImage(data: data)
        DispatchQueue.main.async {
            self.phase = .done(name: name, image: image, finding: finding)
            refitPanels()
        }
    }
}

private struct AIImageCard: View {
    let close: () -> Void
    @ObservedObject private var model = AIImageModel.shared
    @State private var dropping = false

    static func load(_ source: AIImageTool.Source) {
        switch source {
        case .file(let u): AIImageModel.shared.check(file: u)
        case .web(let u): AIImageModel.shared.check(web: u)
        case .none: AIImageModel.shared.phase = .empty
        }
        refitPanels()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            switch model.phase {
            case .finding, .loading:
                ToolHeader(symbol: Tool.aiImage.symbol, title: "Did AI make this photo?", subtitle: loadingText, close: close)
                ProgressView().controlSize(.small).frame(maxWidth: .infinity)
            case .empty:
                ToolHeader(symbol: Tool.aiImage.symbol, title: "Did AI make this photo?",
                           subtitle: "Hold on a picture in your browser, select one in Finder, or drop one here.", close: close)
                dropZone
            case .failed(let why):
                ToolHeader(symbol: Tool.aiImage.symbol, title: "Couldn't check it", subtitle: why, close: close)
                dropZone
            case .done(let name, let image, let f):
                ToolHeader(symbol: Tool.aiImage.symbol, title: "Did AI make this photo?", subtitle: name, close: close)
                HStack(alignment: .top, spacing: 12) {
                    if let image = image {
                        Image(nsImage: image).resizable().aspectRatio(contentMode: .fill)
                            .frame(width: 84, height: 84).clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        VerdictBadge(text: f.verdict.title, color: f.verdict.color)
                        Text(f.summary).font(.system(size: 12)).fixedSize(horizontal: false, vertical: true)
                    }
                }
                if !f.details.isEmpty {
                    VStack(spacing: 5) {
                        ForEach(f.details, id: \.0) { d in CopyRow(name: d.0, value: d.1, mono: false) }
                    }
                }
                Text(AIImageCheck.disclaimer(f.verdict)).font(.system(size: 10.5)).foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack { Spacer(); Button("Check another…") { choose() }.controlSize(.small) }
            }
        }
        .onDrop(of: [.fileURL], isTargeted: $dropping) { providers in
            providers.first?.loadItem(forTypeIdentifier: UTType.fileURL.identifier) { item, _ in
                guard let d = item as? Data, let url = URL(dataRepresentation: d, relativeTo: nil) else { return }
                DispatchQueue.main.async { model.check(file: url) }
            }
            return true
        }
    }

    private var loadingText: String {
        if case .loading(let what) = model.phase { return "Reading \(what)…" }
        return "Finding the photo…"
    }

    private var dropZone: some View {
        VStack(spacing: 8) {
            Image(systemName: "photo.on.rectangle.angled").font(.system(size: 24)).foregroundStyle(.secondary)
            Text("Drop a photo here").font(.system(size: 12, weight: .medium))
            Button("Choose…") { choose() }.controlSize(.small)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(RoundedRectangle(cornerRadius: 10).strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [5]))
            .foregroundStyle(dropping ? Color(nsColor: Prefs.accent) : Color.secondary.opacity(0.4)))
    }

    private func choose() {
        let p = NSOpenPanel()
        p.allowedContentTypes = [.image]
        p.allowsMultipleSelection = false
        NSApp.activate(ignoringOtherApps: true)
        if p.runModal() == .OK, let url = p.url { model.check(file: url) }
    }
}

// Dev helper for --tools-snap: the AI cards with results already filled in.
enum AISnap {
    static func text(_ t: String) -> AnyView {
        AnyView(AITextCard(text: t, close: {}, result: AITextCheck.analyse(t)))
    }
    static func image(_ path: String) -> AnyView {
        let url = URL(fileURLWithPath: path)
        if let d = try? Data(contentsOf: url) {
            AIImageModel.shared.phase = .done(name: url.lastPathComponent, image: NSImage(contentsOf: url),
                                              finding: AIImageCheck.inspect(d, fromWeb: false))
        }
        return AnyView(AIImageCard(close: {}))
    }
}
