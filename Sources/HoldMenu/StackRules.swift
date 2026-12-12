import Foundation

// Matches a fetched page against the technology rules in StackRulesData.swift.
// A rule is a case-insensitive regex; any one matching detects the technology, and "implies" adds others
// (Next.js implies React).
enum StackRules {
    static let categoryOrder = [
        "Framework", "UI library", "CSS framework", "Static site generator", "CMS", "Site builder", "Ecommerce",
        "Language", "Web server", "Hosting / CDN", "Security", "Analytics", "Tag manager", "Monitoring", "Ads",
        "Payments", "Auth", "Chat / support", "Search", "Fonts", "Video", "Maps",
    ]

    private struct File: Decodable { let technologies: [Rule] }
    private struct Rule: Decodable {
        let name: String
        let category: String
        let website: String?
        let rules: Rules
        let implies: [String]?
        let versionFrom: String?
        let htmlLiterals: [String]?
    }
    private struct Rules: Decodable {
        let headers: [String: String]?
        let cookies: [String]?
        let meta: [String: String]?
        let html: [String]?
        let scriptSrc: [String]?
        let url: [String]?
    }

    private struct Compiled {
        let rule: Rule
        let headers: [(String, NSRegularExpression)]
        let cookies: [NSRegularExpression]
        let meta: [(String, NSRegularExpression)]
        let html: [(String?, NSRegularExpression)]
        let scriptSrc: [NSRegularExpression]
        let url: [NSRegularExpression]
    }

    private static let compiled: [Compiled] = {
        guard let data = stackRulesJSON.data(using: .utf8),
              let file = try? JSONDecoder().decode(File.self, from: data) else {
            writeLog("[stack] rules didn't load")
            return []
        }
        func re(_ p: String) -> NSRegularExpression? { try? NSRegularExpression(pattern: p, options: [.caseInsensitive]) }
        return file.technologies.map { t in
            Compiled(rule: t,
                     headers: (t.rules.headers ?? [:]).compactMap { k, v in re(v.isEmpty ? "." : v).map { (k.lowercased(), $0) } },
                     cookies: (t.rules.cookies ?? []).compactMap(re),
                     meta: (t.rules.meta ?? [:]).compactMap { k, v in re(v.isEmpty ? "." : v).map { (k.lowercased(), $0) } },
                     html: (t.rules.html ?? []).enumerated().compactMap { i, p in
                         re(p).map { (t.htmlLiterals.flatMap { i < $0.count ? $0[i].lowercased() : nil }, $0) } },
                     scriptSrc: (t.rules.scriptSrc ?? []).compactMap(re),
                     url: (t.rules.url ?? []).compactMap(re))
        }
    }()

    private static func find(_ re: NSRegularExpression, _ s: String) -> (hit: Bool, version: String?) {
        guard let m = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) else { return (false, nil) }
        if m.numberOfRanges > 1, m.range(at: 1).location != NSNotFound, let r = Range(m.range(at: 1), in: s) {
            let v = String(s[r])
            return (true, v.range(of: #"^\d+(\.\d+){0,3}"#, options: .regularExpression).map { String(v[$0]) })
        }
        return (true, nil)
    }

    static func match(headers: [String: String], cookies: [String], html: String, url: String) -> [StackTool.Tech] {
        // Pull out the parts once.
        // Only the first 1.5 MB, and a lower-case copy for the quick literal check before any regex runs.
        let html = String(html.prefix(1_500_000))
        let lower = html.lowercased()
        let metas = metaTags(html)
        let scripts = scriptSources(html)
        var found: [String: StackTool.Tech] = [:]
        var byName: [String: Rule] = [:]
        for c in compiled {
            byName[c.rule.name] = c.rule
            var hit = false, version: String?
            func take(_ r: (hit: Bool, version: String?), _ key: String) {
                guard r.hit else { return }
                hit = true
                if version == nil, c.rule.versionFrom == nil || c.rule.versionFrom == key { version = r.version }
            }
            for (k, re) in c.headers { if let v = headers[k] { take(find(re, v), "headers") } }
            for re in c.cookies where cookies.contains(where: { find(re, $0).hit }) { hit = true }
            for (k, re) in c.meta { for v in metas[k] ?? [] { take(find(re, v), "meta") } }
            for re in c.scriptSrc { for src in scripts { let r = find(re, src); if r.hit { take(r, "scriptSrc"); break } } }
            for re in c.url { take(find(re, url), "url") }
            if !hit || (version == nil && c.rule.versionFrom == "html") {
                for (literal, re) in c.html {
                    if let l = literal, !l.isEmpty, !lower.contains(l) { continue }
                    take(find(re, html), "html")
                    if hit && (version != nil || c.rule.versionFrom != "html") { break }
                }
            }
            if hit { found[c.rule.name] = StackTool.Tech(name: c.rule.name, category: c.rule.category, version: version, website: c.rule.website) }
        }
        // Add what the found ones imply (one level is enough in practice; loop twice for chains).
        for _ in 0..<2 {
            for t in Array(found.values) {
                for name in byName[t.name]?.implies ?? [] where found[name] == nil {
                    if let r = byName[name] { found[name] = StackTool.Tech(name: name, category: r.category, version: nil, website: r.website) }
                }
            }
        }
        return found.values.sorted { $0.name.lowercased() < $1.name.lowercased() }
    }

    private static let metaRE = try! NSRegularExpression(pattern: #"<meta\b[^>]*>"#, options: [.caseInsensitive])
    private static let attrRE = try! NSRegularExpression(pattern: #"([a-zA-Z:-]+)\s*=\s*("([^"]*)"|'([^']*)')"#)
    private static let scriptRE = try! NSRegularExpression(pattern: #"<script\b[^>]*\bsrc\s*=\s*["']([^"']+)["']"#, options: [.caseInsensitive])

    private static func metaTags(_ html: String) -> [String: [String]] {
        var out: [String: [String]] = [:]
        let ns = html as NSString
        for m in metaRE.matches(in: html, range: NSRange(location: 0, length: ns.length)).prefix(400) {
            let tag = ns.substring(with: m.range)
            var attrs: [String: String] = [:]
            let tn = tag as NSString
            for a in attrRE.matches(in: tag, range: NSRange(location: 0, length: tn.length)) {
                let k = tn.substring(with: a.range(at: 1)).lowercased()
                let v = a.range(at: 3).location != NSNotFound ? tn.substring(with: a.range(at: 3)) : tn.substring(with: a.range(at: 4))
                attrs[k] = v
            }
            if let name = attrs["name"] ?? attrs["property"] ?? attrs["http-equiv"], let content = attrs["content"] {
                out[name.lowercased(), default: []].append(content)
            }
        }
        return out
    }

    private static func scriptSources(_ html: String) -> [String] {
        let ns = html as NSString
        return scriptRE.matches(in: html, range: NSRange(location: 0, length: ns.length)).prefix(500).map { ns.substring(with: $0.range(at: 1)) }
    }
}
