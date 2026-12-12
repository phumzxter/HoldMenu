import AppKit
import SwiftUI

// "Website built with": reads the address of the page in the browser under the pointer, fetches that
// page once (no cookies, no JavaScript), and matches it against StackRules (see StackRules.swift).

enum StackTool {
    static func run(app: NSRunningApplication?, near point: NSPoint) {
        guard let app = app ?? NSWorkspace.shared.frontmostApplication else { return }
        let panel = ToolPanel.show(near: point, width: 400) { close in StackCard(app: app, close: close) }
        _ = panel
    }

    struct Tech: Identifiable, Hashable {
        var id: String { name }
        let name: String
        let category: String
        let version: String?
        let website: String?
    }

    struct Report {
        var url: URL
        var finalURL: URL?
        var status: Int = 0
        var title: String?
        var techs: [Tech] = []
        var server: String?
        var http: String?
        var ms: Int?
        var bytes: Int = 0
        var security: [(name: String, on: Bool)] = []
    }

    // Reads the page and finds what it's made with.
    static func analyse(_ url: URL, done: @escaping (Result<Report, Error>) -> Void) {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 12
        config.httpCookieAcceptPolicy = .never
        config.httpShouldSetCookies = false
        var req = URLRequest(url: url)
        req.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15",
                     forHTTPHeaderField: "User-Agent")
        req.setValue("text/html,application/xhtml+xml;q=0.9,*/*;q=0.8", forHTTPHeaderField: "Accept")
        req.setValue("en", forHTTPHeaderField: "Accept-Language")
        let delegate = MetricsDelegate()
        let session = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)
        let start = Date()
        session.dataTask(with: req) { data, response, error in
            defer { session.finishTasksAndInvalidate() }
            guard let http = response as? HTTPURLResponse else {
                DispatchQueue.main.async { done(.failure(error ?? URLError(.badServerResponse))) }
                return
            }
            let body = data.map { $0.prefix(4_000_000) } ?? Data()
            let html = String(decoding: body, as: UTF8.self)
            var r = Report(url: url)
            r.finalURL = http.url
            r.status = http.statusCode
            r.bytes = data?.count ?? 0
            r.ms = Int(Date().timeIntervalSince(start) * 1000)
            r.http = delegate.protocolName
            var headers: [String: String] = [:]
            for (k, v) in http.allHeaderFields { if let k = k as? String { headers[k.lowercased()] = "\(v)" } }
            r.server = headers["server"]
            let cookieNames = HTTPCookie.cookies(withResponseHeaderFields: http.allHeaderFields as? [String: String] ?? [:],
                                                 for: http.url ?? url).map(\.name)
            r.title = firstMatch(#"<title[^>]*>([^<]{1,200})</title>"#, in: html)?.trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "&amp;", with: "&")
            r.techs = StackRules.match(headers: headers, cookies: cookieNames, html: html, url: (http.url ?? url).absoluteString)
            r.security = [
                ("HTTPS", (http.url ?? url).scheme == "https"),
                ("HSTS", headers["strict-transport-security"] != nil),
                ("Content Security Policy", headers["content-security-policy"] != nil),
                ("Clickjacking guard", headers["x-frame-options"] != nil || (headers["content-security-policy"] ?? "").contains("frame-ancestors")),
                ("Referrer policy", headers["referrer-policy"] != nil),
                ("Permissions policy", headers["permissions-policy"] != nil),
            ]
            DispatchQueue.main.async { done(.success(r)) }
        }.resume()
    }

    static func firstMatch(_ pattern: String, in s: String) -> String? {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let m = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)), m.numberOfRanges > 1,
              let r = Range(m.range(at: 1), in: s) else { return nil }
        return String(s[r])
    }

    private final class MetricsDelegate: NSObject, URLSessionTaskDelegate {
        var protocolName: String?
        func urlSession(_ session: URLSession, task: URLSessionTask, didFinishCollecting metrics: URLSessionTaskMetrics) {
            if let p = metrics.transactionMetrics.last?.networkProtocolName {
                protocolName = ["h2": "HTTP/2", "h3": "HTTP/3", "http/1.1": "HTTP/1.1"][p] ?? p
            }
        }
    }
}

private struct StackCard: View {
    let app: NSRunningApplication
    let close: () -> Void
    @State var phase: Phase = .reading

    enum Phase {
        case reading
        case noPage
        case failed(URL, String)
        case done(StackTool.Report)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            switch phase {
            case .reading:
                ToolHeader(symbol: Tool.stack.symbol, title: "Looking at the page…", subtitle: app.localizedName, close: close)
                ProgressView().controlSize(.small).frame(maxWidth: .infinity)
            case .noPage:
                ToolHeader(symbol: Tool.stack.symbol, title: "No website here",
                           subtitle: "Open a page in Safari, Chrome, Arc, Edge or Brave, then try again.", close: close)
            case .failed(let url, let why):
                ToolHeader(symbol: Tool.stack.symbol, title: "Couldn't read the page", subtitle: url.host ?? url.absoluteString, close: close)
                Text(why).font(.system(size: 12)).foregroundStyle(.secondary)
            case .done(let r):
                done(r)
            }
        }
        .onAppear(perform: start)
    }

    @ViewBuilder private func done(_ r: StackTool.Report) -> some View {
        let shown = r.finalURL ?? r.url
        ToolHeader(symbol: Tool.stack.symbol, title: shown.host ?? shown.absoluteString,
                   subtitle: r.title ?? shown.absoluteString, close: close)
        if r.techs.isEmpty {
            Text("Nothing recognised. The site may build its page with JavaScript after it loads, or hide what it uses.")
                .font(.system(size: 12)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        } else {
            let groups = Dictionary(grouping: r.techs, by: \.category)
            let order = StackRules.categoryOrder.filter { groups[$0] != nil }
                + groups.keys.filter { !StackRules.categoryOrder.contains($0) }.sorted()
            VStack(alignment: .leading, spacing: 8) {
                ForEach(order, id: \.self) { cat in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(cat).font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                            .frame(width: 96, alignment: .leading)
                        FlowChips(items: (groups[cat] ?? []).map { t in t.version.map { "\(t.name) \($0)" } ?? t.name },
                                  strong: ["Framework", "CMS", "Site builder", "Ecommerce", "Static site generator"].contains(cat))
                    }
                }
            }
        }
        Divider()
        VStack(spacing: 6) {
            CopyRow(name: "Server", value: [r.server, r.http].compactMap { $0 }.joined(separator: " · ").isEmpty ? "Not shown"
                    : [r.server, r.http].compactMap { $0 }.joined(separator: " · "), mono: false)
            CopyRow(name: "Response", value: "\(r.status) · \(r.ms.map { "\($0) ms" } ?? "?") · \(ByteCountFormatter.string(fromByteCount: Int64(r.bytes), countStyle: .file))", mono: false)
            CopyRow(name: "URL", value: shown.absoluteString)
        }
        HStack(spacing: 6) {
            ForEach(r.security, id: \.name) { s in
                Image(systemName: s.on ? "checkmark.shield.fill" : "shield.slash")
                    .foregroundStyle(s.on ? Color.green : Color.orange)
                    .help("\(s.name): \(s.on ? "yes" : "no")")
            }
            Text("Security headers: \(r.security.filter(\.on).count) of \(r.security.count)")
                .font(.system(size: 11)).foregroundStyle(.secondary)
            Spacer()
            Button("Copy report") { copyToClipboard(report(r)) }.controlSize(.small)
        }
        Text("Read from the public page, without your cookies, so pages behind a login may differ.")
            .font(.system(size: 10.5)).foregroundStyle(.tertiary)
    }

    private func report(_ r: StackTool.Report) -> String {
        var lines = ["\((r.finalURL ?? r.url).absoluteString)"]
        let groups = Dictionary(grouping: r.techs, by: \.category)
        for cat in StackRules.categoryOrder where groups[cat] != nil {
            lines.append("\(cat): " + (groups[cat] ?? []).map { t in t.version.map { "\(t.name) \($0)" } ?? t.name }.joined(separator: ", "))
        }
        if let s = r.server { lines.append("Server: \(s)") }
        lines.append("Security headers: " + r.security.map { "\($0.name) \($0.on ? "✓" : "✗")" }.joined(separator: ", "))
        return lines.joined(separator: "\n")
    }

    private func start() {
        if case .done = phase { return }   // already filled in (snapshots)
        let pid = app.processIdentifier
        DispatchQueue.global(qos: .userInitiated).async {
            let url = Peek.pageURL(pid: pid)
            DispatchQueue.main.async {
                guard let url = url else { phase = .noPage; refitPanels(); return }
                StackTool.analyse(url) { result in
                    switch result {
                    case .success(let r): phase = .done(r)
                    case .failure(let e): phase = .failed(url, e.localizedDescription)
                    }
                    refitPanels()
                }
            }
        }
    }
}

// Dev helper for --tools-snap: reads a real page, then shows the finished card.
enum StackSnap {
    static func card(_ url: URL) -> AnyView? {
        var report: StackTool.Report?
        StackTool.analyse(url) { if case .success(let r) = $0 { report = r }; CFRunLoopStop(CFRunLoopGetMain()) }
        CFRunLoopRunInMode(.defaultMode, 20, false)
        guard let r = report else { return nil }
        return AnyView(StackCard(app: .current, close: {}, phase: .done(r)))
    }
}
