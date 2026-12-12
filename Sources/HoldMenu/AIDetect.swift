import AppKit
import ImageIO
import NaturalLanguage
import SwiftUI

// The "Did AI make this?" checks. Everything runs on the Mac; nothing is uploaded.
//
// Photos: we read labels the maker chose to leave in the file — Content Credentials (C2PA), IPTC
// "digital source type" in XMP, settings saved by local generators, and generator names in the
// Software fields. We can't see invisible watermarks (SynthID) and we don't verify signatures, so the
// wording always says the file "says", never that it's proven. No labels means nothing either way.
//
// Text: writing-style signals only (there's no label or watermark for text). A hint, never proof.

// MARK: - Photos

enum AIImageCheck {
    enum Level { case aiMade, aiEdited, camera, credentialsOnly, none, unreadable }

    struct Verdict {
        let level: Level
        var title: String {
            switch level {
            case .aiMade: return "Labelled as AI-made"
            case .aiEdited: return "Labelled as AI-edited"
            case .camera: return "Camera photo with credentials"
            case .credentialsOnly: return "Has Content Credentials"
            case .none: return "No AI labels found"
            case .unreadable: return "Couldn't read this file"
            }
        }
        var color: Color {
            switch level {
            case .aiMade, .aiEdited: return .orange
            case .camera: return .blue
            case .credentialsOnly, .none, .unreadable: return .secondary
            }
        }
    }

    struct Finding {
        let verdict: Verdict
        let summary: String
        let details: [(String, String)]
    }

    static func disclaimer(_ v: Verdict) -> String {
        "HoldMenu reads labels saved inside the file, on your Mac. It doesn't verify signatures, can't see invisible "
            + "watermarks such as Google's SynthID, and can't tell AI images apart just by looking at them."
    }

    private struct Generator: Decodable { let match: String; let display: String; let kind: String }
    private static let generators: [Generator] = (try? JSONDecoder().decode([Generator].self, from: Data(aiGeneratorsJSON.utf8))) ?? []
    private static let sourceTypes: [String: String] = (try? JSONDecoder().decode([String: String].self, from: Data(aiSourceTypesJSON.utf8))) ?? [:]

    // What we pulled out of the file.
    private struct Parts {
        var c2pa: Data?
        var c2paRemote = false
        var xmp: String?
        var pngText: [String: String] = [:]
    }

    static func inspect(_ data: Data, fromWeb: Bool) -> Finding {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil), CGImageSourceGetCount(src) > 0 else {
            return Finding(verdict: Verdict(level: .unreadable), summary: "It isn't an image HoldMenu can open.", details: [])
        }
        var parts = Parts()
        let bytes = [UInt8](data.prefix(64_000_000))
        if bytes.starts(with: [0xFF, 0xD8]) { readJPEG(bytes, &parts) }
        else if bytes.starts(with: [0x89, 0x50, 0x4E, 0x47]) { readPNG(bytes, &parts) }
        else if bytes.count > 12, bytes[0..<4] == [0x52, 0x49, 0x46, 0x46], bytes[8..<12] == [0x57, 0x45, 0x42, 0x50] { readWebP(bytes, &parts) }
        else if bytes.count > 12, bytes[4..<8] == [0x66, 0x74, 0x79, 0x70] { readBMFF(bytes, &parts) }
        if parts.xmp == nil { parts.xmp = findXMP(bytes) }

        let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [String: Any] ?? [:]
        let tiff = props[kCGImagePropertyTIFFDictionary as String] as? [String: Any] ?? [:]
        let exif = props[kCGImagePropertyExifDictionary as String] as? [String: Any] ?? [:]
        let iptc = props[kCGImagePropertyIPTCDictionary as String] as? [String: Any] ?? [:]
        let png = props[kCGImagePropertyPNGDictionary as String] as? [String: Any] ?? [:]

        var details: [(String, String)] = []
        var level: Level = .none
        var summary = ""
        var generatorName: String?

        func raise(_ l: Level, _ s: String) {
            let rank: [Level: Int] = [.aiMade: 5, .aiEdited: 4, .camera: 3, .credentialsOnly: 2, .none: 1, .unreadable: 0]
            if rank[l, default: 0] > rank[level, default: 0] { level = l; summary = s }
        }

        // 1. Content Credentials.
        if let store = parts.c2pa {
            let m = C2PA.read(store)
            let gen = m.trustedStrings.lazy.compactMap { matchGenerator($0) }.first
            generatorName = gen?.display ?? m.generator
            let named = generatorName.map { " (\($0))" } ?? ""
            details.append(("Credentials", m.generator ?? "Present"))
            if let s = m.signer { details.append(("Signed by", "\(s) — not verified")) }
            let types = m.sourceTypes.map { sourceTypes[$0.lowercased()] ?? "other" }
            if types.contains("aiCreated") {
                raise(.aiMade, "This file's Content Credentials say it was created with generative AI\(named).")
            } else if types.contains("aiEdited") {
                raise(.aiEdited, "This file's Content Credentials say generative AI was used to edit it\(named).")
            } else if m.ingredientAI {
                raise(.aiEdited, "This file's Content Credentials say part of it came from generative AI.")
                generatorName = nil   // the last app isn't the AI that made that part
            } else if types.contains("camera") || gen?.kind == "camera" {
                raise(.camera, "This file's Content Credentials say it was taken with a camera\(named).")
            } else if m.compressed {
                raise(.credentialsOnly, "It has Content Credentials\(named), but they're stored in a form HoldMenu can't read yet.")
            } else {
                raise(.credentialsOnly, "It has Content Credentials\(named), but they don't say whether AI was used.")
            }
            if !m.actions.isEmpty { details.append(("Steps", m.actions.prefix(5).joined(separator: ", "))) }
        } else if parts.c2paRemote {
            details.append(("Credentials", "Stored online — not checked (HoldMenu works offline)"))
        }

        // 2. XMP / IPTC digital source type and AI fields (unsigned).
        if let xmp = parts.xmp {
            for code in matches(#"DigitalSourceType(?:>|=["'])\s*(?:https?://cv\.iptc\.org/newscodes/digitalsourcetype/)?([A-Za-z]+)"#, xmp) {
                switch sourceTypes[code.lowercased()] {
                case "aiCreated": raise(.aiMade, "The file's metadata says it was created with generative AI.")
                case "aiEdited": raise(.aiEdited, "The file's metadata says it was edited with generative AI.")
                default: break
                }
                details.append(("Source type", code))
            }
            if let sys = matches(#"AISystemUsed(?:>|=["'])\s*([^<"']{1,80})"#, xmp).first { details.append(("AI system", sys)); generatorName = generatorName ?? sys }
            if let p = matches(#"AIPromptInformation(?:>|=["'])\s*([^<"']{1,200})"#, xmp).first { details.append(("Prompt", p)) }
            for tool in matches(#"CreatorTool(?:>|=["'])\s*([^<"']{1,80})"#, xmp) {
                if let g = matchGenerator(tool), g.kind.hasPrefix("ai") {
                    raise(g.kind == "aiEditor" ? .aiEdited : .aiMade, "The file's metadata names \(g.display).")
                    generatorName = generatorName ?? g.display
                }
            }
        }

        // 3. Settings saved by local generators (A1111, ComfyUI, InvokeAI, NovelAI, Fooocus).
        let comment = (exif[kCGImagePropertyExifUserComment as String] as? String) ?? ""
        let params = parts.pngText["parameters"] ?? comment
        if params.range(of: #"Steps: \d+, Sampler: "#, options: .regularExpression) != nil {
            raise(.aiMade, "It contains settings saved by Stable Diffusion (AUTOMATIC1111 / Forge), an AI image generator.")
            if let prompt = params.components(separatedBy: "\n").first, !prompt.isEmpty { details.append(("Prompt", String(prompt.prefix(200)))) }
        } else if params.hasPrefix("{"), params.contains("\"prompt\"") {
            raise(.aiMade, "It contains settings saved by Fooocus, an AI image generator.")
        }
        if let p = parts.pngText["prompt"], p.contains("class_type") || parts.pngText["workflow"]?.contains("nodes") == true {
            raise(.aiMade, "It contains a workflow saved by ComfyUI, an AI image generator.")
        }
        if ["invokeai_metadata", "sd-metadata", "Dream"].contains(where: { parts.pngText[$0] != nil }) {
            raise(.aiMade, "It contains settings saved by InvokeAI, an AI image generator.")
        }

        // 4. Generator names in Software / Credit fields (never free-text descriptions).
        let software = [tiff[kCGImagePropertyTIFFSoftware as String] as? String, png[kCGImagePropertyPNGSoftware as String] as? String,
                        parts.pngText["Software"], iptc[kCGImagePropertyIPTCCredit as String] as? String].compactMap { $0 }
        for s in software {
            details.append(("Software", s))
            if let g = matchGenerator(s), g.kind.hasPrefix("ai") {
                raise(g.kind == "aiEditor" ? .aiEdited : .aiMade, "The file's metadata names \(g.display).")
                generatorName = generatorName ?? g.display
            }
        }
        // Midjourney: its documented "Job ID:" description, only alongside its name.
        let desc = (png[kCGImagePropertyPNGDescription as String] as? String ?? "") + (parts.xmp ?? "")
        if desc.contains("Midjourney"), desc.range(of: #"Job ID: [0-9a-f-]{36}"#, options: .regularExpression) != nil {
            raise(.aiMade, "The file's metadata says it was made with Midjourney.")
        }

        // 5. Camera metadata: a detail only, never proof.
        if let make = tiff[kCGImagePropertyTIFFMake as String] as? String {
            let model = tiff[kCGImagePropertyTIFFModel as String] as? String ?? ""
            details.append(("Camera", "\(make) \(model) — metadata can be copied"))
        }

        if let g = generatorName, level == .aiMade || level == .aiEdited { details.insert(("Made with", g), at: 0) }
        if level == .none {
            summary = fromWeb
                ? "No labels found. That doesn't mean a person made it: most websites remove these labels, and many AI tools never add them."
                : "No labels found. That doesn't mean a person made it: apps, websites and screenshots often remove these labels, and many AI tools never add them."
        }
        // Keep the list short and readable.
        var seen = Set<String>()
        details = details.filter { seen.insert($0.0 + $0.1).inserted }.prefix(7).map { $0 }
        return Finding(verdict: Verdict(level: level), summary: summary, details: details)
    }

    private static func matchGenerator(_ s: String) -> Generator? {
        generators.first { g in g.match != "Job ID:" && s.range(of: g.match, options: .caseInsensitive) != nil }
    }

    private static func matches(_ pattern: String, _ s: String) -> [String] {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return [] }
        let ns = s as NSString
        return re.matches(in: s, range: NSRange(location: 0, length: ns.length)).prefix(10).compactMap {
            $0.numberOfRanges > 1 ? ns.substring(with: $0.range(at: 1)).trimmingCharacters(in: .whitespaces) : nil
        }
    }

    // MARK: File formats

    private static func be16(_ b: [UInt8], _ o: Int) -> Int { Int(b[o]) << 8 | Int(b[o + 1]) }
    private static func be32(_ b: [UInt8], _ o: Int) -> Int { Int(b[o]) << 24 | Int(b[o + 1]) << 16 | Int(b[o + 2]) << 8 | Int(b[o + 3]) }
    private static func le32(_ b: [UInt8], _ o: Int) -> Int { Int(b[o + 3]) << 24 | Int(b[o + 2]) << 16 | Int(b[o + 1]) << 8 | Int(b[o]) }

    // JPEG: APP11 segments carry C2PA (reassembled in order); APP1 carries XMP.
    private static func readJPEG(_ b: [UInt8], _ p: inout Parts) {
        var o = 2
        var store: [UInt8] = []
        while o + 4 <= b.count, b[o] == 0xFF {
            let marker = b[o + 1]
            if marker == 0xD8 || (0xD0...0xD7).contains(marker) || marker == 0x01 { o += 2; continue }
            if marker == 0xDA || marker == 0xD9 { break }   // image data starts: no more metadata
            let len = be16(b, o + 2)
            guard len >= 2, o + 2 + len <= b.count else { break }
            let seg = Array(b[(o + 4)..<(o + 2 + len)])
            if marker == 0xEB, seg.count > 16, seg[0] == 0x4A, seg[1] == 0x50 {   // "JP"
                if store.isEmpty {
                    if seg.count >= 28, Array(seg[24..<28]) == Array("c2pa".utf8) { store = Array(seg[8...]) }
                } else {
                    store += seg[16...]   // continuation: skip the repeated box header
                }
            } else if marker == 0xE1, p.xmp == nil {
                let ns = Array("http://ns.adobe.com/xap/1.0/\0".utf8)
                if seg.starts(with: ns) { p.xmp = String(decoding: seg[ns.count...], as: UTF8.self) }
            }
            o += 2 + len
        }
        if !store.isEmpty { p.c2pa = Data(store) }
    }

    // PNG: caBX holds C2PA; tEXt/zTXt/iTXt hold generator settings and XMP.
    private static func readPNG(_ b: [UInt8], _ p: inout Parts) {
        var o = 8
        while o + 12 <= b.count {
            let len = be32(b, o)
            let type = String(decoding: b[(o + 4)..<(o + 8)], as: UTF8.self)
            guard len >= 0, o + 12 + len <= b.count else { break }
            let data = Array(b[(o + 8)..<(o + 8 + len)])
            switch type {
            case "caBX": p.c2pa = Data(data)
            case "tEXt":
                if let z = data.firstIndex(of: 0) {
                    p.pngText[String(decoding: data[..<z], as: UTF8.self)] = String(decoding: data[(z + 1)...], as: UTF8.self)
                }
            case "zTXt":
                if let z = data.firstIndex(of: 0), z + 2 <= data.count, let text = inflate(Array(data[(z + 2)...])) {
                    p.pngText[String(decoding: data[..<z], as: UTF8.self)] = text
                }
            case "iTXt":
                if let z = data.firstIndex(of: 0), z + 3 < data.count {
                    let key = String(decoding: data[..<z], as: UTF8.self)
                    let compressed = data[z + 1] == 1
                    var i = z + 3
                    for _ in 0..<2 { if let n = data[i...].firstIndex(of: 0) { i = n + 1 } }   // language, translated keyword
                    guard i <= data.count else { break }
                    let raw = Array(data[i...])
                    let text = compressed ? inflate(raw) : String(decoding: raw, as: UTF8.self)
                    if key == "XML:com.adobe.xmp" { p.xmp = text } else if let t = text { p.pngText[key] = t }
                }
            case "IEND": return
            default: break
            }
            o += 12 + len
        }
    }

    // WebP (RIFF): "C2PA" and "XMP " chunks.
    private static func readWebP(_ b: [UInt8], _ p: inout Parts) {
        var o = 12
        while o + 8 <= b.count {
            let id = String(decoding: b[o..<(o + 4)], as: UTF8.self)
            let size = le32(b, o + 4)
            guard size >= 0, o + 8 + size <= b.count else { break }
            if id == "C2PA" { p.c2pa = Data(b[(o + 8)..<(o + 8 + size)]) }
            if id == "XMP " { p.xmp = String(decoding: b[(o + 8)..<(o + 8 + size)], as: UTF8.self) }
            o += 8 + size + (size & 1)
        }
    }

    // HEIC / AVIF: a top-level uuid box holds the C2PA store.
    private static func readBMFF(_ b: [UInt8], _ p: inout Parts) {
        let c2paUUID: [UInt8] = [0xD8, 0xFE, 0xC3, 0xD6, 0x1B, 0x0E, 0x48, 0x3C, 0x92, 0x97, 0x58, 0x28, 0x87, 0x7E, 0xC4, 0x81]
        var o = 0
        while o + 8 <= b.count {
            var size = be32(b, o)
            let type = String(decoding: b[(o + 4)..<(o + 8)], as: UTF8.self)
            var header = 8
            if size == 1, o + 16 <= b.count { size = be32(b, o + 12); header = 16 }   // large size (low 32 bits)
            if size == 0 { size = b.count - o }
            guard size >= header, o + size <= b.count else { break }
            if type == "uuid", o + header + 16 <= b.count, Array(b[(o + header)..<(o + header + 16)]) == c2paUUID {
                var i = o + header + 16 + 4   // version + flags
                if let z = b[i..<(o + size)].firstIndex(of: 0) {
                    let purpose = String(decoding: b[i..<z], as: UTF8.self)
                    i = z + 1
                    if purpose == "manifest" { i += 8 }   // offset to the merkle data
                    if purpose == "manifest", i < o + size { p.c2pa = Data(b[i..<(o + size)]) }
                }
            }
            o += size
        }
    }

    private static func findXMP(_ b: [UInt8]) -> String? {
        let start = Array("<x:xmpmeta".utf8), end = Array("</x:xmpmeta>".utf8)
        guard let s = search(b, start, from: 0, limit: 16_000_000), let e = search(b, end, from: s, limit: s + 2_000_000) else { return nil }
        return String(decoding: b[s..<(e + end.count)], as: UTF8.self)
    }

    static func search(_ b: [UInt8], _ needle: [UInt8], from: Int, limit: Int) -> Int? {
        guard !needle.isEmpty, b.count >= needle.count else { return nil }
        let last = min(b.count - needle.count, limit)
        guard from <= last else { return nil }
        var i = from
        while i <= last {
            if b[i] == needle[0], Array(b[i..<(i + needle.count)]) == needle { return i }
            i += 1
        }
        return nil
    }

    private static func inflate(_ zlib: [UInt8]) -> String? {
        guard zlib.count > 2 else { return nil }
        let src = Array(zlib.dropFirst(2))   // zlib header
        var cap = max(4096, src.count * 8)
        for _ in 0..<4 {
            var dst = [UInt8](repeating: 0, count: cap)
            let n = compression_decode_buffer(&dst, cap, src, src.count, nil, COMPRESSION_ZLIB)
            if n > 0 && n < cap { return String(decoding: dst[..<n], as: UTF8.self) }
            cap *= 4
            if cap > 32_000_000 { break }
        }
        return nil
    }
}

import Compression

// Reads the parts of a C2PA manifest store we need, without a CBOR library or crypto:
// walk the JUMBF boxes, take the active (last) manifest, and read text values out of its CBOR.
enum C2PA {
    struct Manifest {
        var generator: String?
        var trustedStrings: [String] = []   // claim generator, software agents, action descriptions, signer
        var sourceTypes: [String] = []
        var actions: [String] = []
        var ingredientAI = false
        var compressed = false
        var signer: String?
    }

    private struct Box {
        let type: String
        var label = ""
        var uuidType = ""
        var content: Range<Int>
        var children: [Box] = []
    }

    static func read(_ data: Data) -> Manifest {
        let b = [UInt8](data)
        var m = Manifest()
        let top = boxes(b, 0..<b.count, depth: 0)
        guard let store = top.first(where: { $0.type == "jumb" && $0.label == "c2pa" }) ?? top.first(where: { $0.type == "jumb" }) else { return m }
        let manifests = store.children.filter { $0.type == "jumb" }
        guard let active = manifests.last else { return m }
        if active.uuidType == "c2cm" { m.compressed = true }

        func all(_ box: Box) -> [Box] { [box] + box.children.flatMap(all) }
        func cbor(_ box: Box) -> [UInt8] {
            box.children.filter { $0.type == "cbor" || $0.type == "json" }.flatMap { Array(b[$0.content]) }
        }

        for box in all(active) {
            if box.label.hasPrefix("c2pa.claim") {
                let c = cbor(box)
                if let g = CBORText.value(after: "claim_generator", in: c) { m.generator = cleanGenerator(g); m.trustedStrings.append(g) }
                if let g = CBORText.mapName(after: "claim_generator_info", in: c) {
                    m.generator = m.generator ?? g
                    m.trustedStrings.append(g)
                }
            }
            if box.label.hasPrefix("c2pa.actions") {
                let c = cbor(box)
                m.sourceTypes += CBORText.sourceTypes(in: c)
                m.actions += CBORText.values(after: "action", in: c).map { $0.replacingOccurrences(of: "c2pa.", with: "") }
                m.trustedStrings += CBORText.values(after: "description", in: c)
                m.trustedStrings += CBORText.values(after: "softwareAgent", in: c)
                m.trustedStrings += CBORText.mapNames(after: "softwareAgent", in: c)
            }
            if box.label.hasPrefix("c2pa.signature") {
                m.signer = signer(cbor(box))
                if let s = m.signer { m.trustedStrings.append(s) }
            }
        }
        // Earlier manifests are ingredients (history): only to say part of it was AI-made.
        for ing in manifests.dropLast() {
            for box in all(ing) where box.label.hasPrefix("c2pa.actions") {
                let types = CBORText.sourceTypes(in: cbor(box)).map { $0.lowercased() }
                if types.contains(where: { $0.hasPrefix("trainedalgorithmic") || $0.contains("compositewithtrained") }) { m.ingredientAI = true }
            }
        }
        return m
    }

    private static func cleanGenerator(_ g: String) -> String {
        // "Adobe Photoshop/25.7.0 adobe_c2pa/0.7.6 c2pa-rs/0.25.2" → "Adobe Photoshop 25.7.0"
        let first = g.components(separatedBy: " c2pa-rs").first ?? g
        return first.components(separatedBy: " adobe_c2pa").first?.replacingOccurrences(of: "/", with: " ") ?? first
    }

    // The leaf certificate's name from the COSE signature (display only: not verified).
    private static func signer(_ c: [UInt8]) -> String? {
        var i = 0
        while i + 4 < c.count {
            if c[i] == 0x30, c[i + 1] == 0x82 {
                let len = Int(c[i + 2]) << 8 | Int(c[i + 3])
                if len > 200, i + 4 + len <= c.count,
                   let cert = SecCertificateCreateWithData(nil, Data(c[i..<(i + 4 + len)]) as CFData) {
                    return SecCertificateCopySubjectSummary(cert) as String?
                }
            }
            i += 1
        }
        return nil
    }

    private static func be32(_ b: [UInt8], _ o: Int) -> Int { Int(b[o]) << 24 | Int(b[o + 1]) << 16 | Int(b[o + 2]) << 8 | Int(b[o + 3]) }

    private static func boxes(_ b: [UInt8], _ range: Range<Int>, depth: Int) -> [Box] {
        guard depth < 8 else { return [] }
        var out: [Box] = []
        var o = range.lowerBound
        while o + 8 <= range.upperBound, out.count < 500 {
            var size = be32(b, o)
            let type = String(decoding: b[(o + 4)..<(o + 8)], as: UTF8.self)
            var header = 8
            if size == 1 {
                guard o + 16 <= range.upperBound else { break }
                size = be32(b, o + 12); header = 16
            }
            if size == 0 { size = range.upperBound - o }
            guard size >= header, o + size <= range.upperBound else { break }
            var box = Box(type: type, content: (o + header)..<(o + size))
            if type == "jumb" {
                box.children = boxes(b, box.content, depth: depth + 1)
                if let d = box.children.first, d.type == "jumd", d.content.count >= 17 {
                    let c = d.content.lowerBound
                    box.uuidType = String(decoding: b[c..<(c + 4)], as: UTF8.self)
                    let toggles = b[c + 16]
                    if toggles & 0x02 != 0, let z = b[(c + 17)..<d.content.upperBound].firstIndex(of: 0) {
                        box.label = String(decoding: b[(c + 17)..<z], as: UTF8.self)
                    }
                }
            }
            out.append(box)
            o += size
        }
        return out
    }
}

// Just enough CBOR to read text values next to known keys.
enum CBORText {
    // A text string item starting at i: (string, index after it).
    static func text(at i: Int, _ c: [UInt8]) -> (String, Int)? {
        guard i < c.count, c[i] >> 5 == 3 else { return nil }
        let info = Int(c[i] & 0x1F)
        var len = 0, start = i + 1
        switch info {
        case 0..<24: len = info
        case 24: guard i + 1 < c.count else { return nil }; len = Int(c[i + 1]); start = i + 2
        case 25: guard i + 2 < c.count else { return nil }; len = Int(c[i + 1]) << 8 | Int(c[i + 2]); start = i + 3
        case 26: guard i + 4 < c.count else { return nil }
            len = Int(c[i + 1]) << 24 | Int(c[i + 2]) << 16 | Int(c[i + 3]) << 8 | Int(c[i + 4]); start = i + 5
        default: return nil
        }
        guard len < 100_000, start + len <= c.count else { return nil }
        return (String(decoding: c[start..<(start + len)], as: UTF8.self), start + len)
    }

    private static func encoded(_ key: String) -> [UInt8] {
        let k = Array(key.utf8)
        return (k.count < 24 ? [UInt8(0x60 + k.count)] : [0x78, UInt8(k.count)]) + k
    }

    private static func keyPositions(_ key: String, _ c: [UInt8]) -> [Int] {
        let needle = encoded(key)
        var out: [Int] = []
        var i = 0
        while let p = AIImageCheck.search(c, needle, from: i, limit: c.count), out.count < 50 { out.append(p + needle.count); i = p + 1 }
        return out
    }

    static func values(after key: String, in c: [UInt8]) -> [String] {
        keyPositions(key, c).compactMap { text(at: $0, c)?.0 }
    }
    static func value(after key: String, in c: [UInt8]) -> String? { values(after: key, in: c).first }

    // For a key whose value is a map (or list of maps): the first "name" inside it.
    static func mapNames(after key: String, in c: [UInt8]) -> [String] {
        keyPositions(key, c).compactMap { p in
            guard p < c.count, (c[p] >> 5 == 5 || c[p] >> 5 == 4) else { return nil }
            let end = min(c.count, p + 240)
            let window = Array(c[p..<end])
            return values(after: "name", in: window).first
        }
    }
    static func mapName(after key: String, in c: [UInt8]) -> String? { mapNames(after: key, in: c).first }

    // Every digital source type mentioned (the last part of the IPTC or C2PA address).
    static func sourceTypes(in c: [UInt8]) -> [String] {
        values(after: "digitalSourceType", in: c).compactMap { $0.split(separator: "/").last.map(String.init) }
            .map { $0.replacingOccurrences(of: "c2pa.", with: "") }
    }
}

// MARK: - Text

enum AITextCheck {
    static let minimumWords = 40          // the Check button needs this much
    static let judgeWords = 120           // below this, only chatbot leftovers count
    static let disclaimer = "Checked on your Mac using writing-style patterns. There's no reliable way to tell AI text for sure, and fluent formal or non-native writing can be flagged wrongly. Please don't use this to accuse anyone."

    struct Signal: Hashable { let text: String; let towardsAI: Bool }
    struct Verdict {
        let title: String
        let color: Color
        let explanation: String
    }
    struct Result { let verdict: Verdict; let score: Double; let signals: [Signal] }

    private struct Markers: Decodable {
        struct Word: Decodable { let forms: [String]; let weight: Double; let family: String }
        struct Phrase: Decodable { let text: String; let weight: Double; let artifact: Bool }
        struct Pattern: Decodable { let name: String; let pattern: String; let weight: Double }
        let words: [Word]
        let phrases: [Phrase]
        let regexes: [Pattern]
    }
    private static let markers: Markers? = try? JSONDecoder().decode(Markers.self, from: Data(aiTextMarkersJSON.utf8))
    private static let wordREs: [(String, Double, NSRegularExpression)] = (markers?.words ?? []).compactMap { w in
        let alt = w.forms.map(NSRegularExpression.escapedPattern(for:)).joined(separator: "|")
        return (try? NSRegularExpression(pattern: "\\b(?:\(alt))\\b", options: [.caseInsensitive])).map { (w.family, w.weight, $0) }
    }
    private static let phraseREs: [(String, Double, Bool, NSRegularExpression)] = (markers?.phrases ?? []).compactMap { p in
        (try? NSRegularExpression(pattern: "\\b" + NSRegularExpression.escapedPattern(for: p.text) + "\\b", options: [.caseInsensitive]))
            .map { (p.text, p.weight, p.artifact, $0) }
    }
    private static let patternREs: [String: NSRegularExpression] = Dictionary(uniqueKeysWithValues: (markers?.regexes ?? []).compactMap { r in
        (try? NSRegularExpression(pattern: r.pattern, options: [.caseInsensitive])).map { (r.name, $0) }
    })

    private static func count(_ re: NSRegularExpression, _ s: String) -> Int {
        re.numberOfMatches(in: s, range: NSRange(location: 0, length: (s as NSString).length))
    }

    static func analyse(_ raw: String) -> Result {
        let text = raw.replacingOccurrences(of: "’", with: "'").replacingOccurrences(of: "‘", with: "'")
            .replacingOccurrences(of: "“", with: "\"").replacingOccurrences(of: "”", with: "\"")
        let tok = NLTokenizer(unit: .word)
        tok.string = text
        let words = tok.tokens(for: text.startIndex..<text.endIndex).count
        let lang = NLLanguageRecognizer.dominantLanguage(for: text)
        var signals: [(Signal, Double)] = []   // with a weight, to show the strongest first

        // A. Chatbot leftovers.
        let artifacts = phraseREs.filter { $0.2 && count($0.3, text) > 0 }.map(\.0)
        if let a = artifacts.first {
            return Result(verdict: strong, score: 1, signals: [Signal(text: "Contains phrasing chatbots add to their replies: “\(a)”", towardsAI: true)])
        }
        guard words >= judgeWords else {
            return Result(verdict: Verdict(title: "Too short to judge", color: .secondary,
                                           explanation: "Needs about \(judgeWords) words or more. Short texts don't have enough patterns to go on."),
                          score: 0.5, signals: [])
        }
        guard lang == .english else {
            return Result(verdict: Verdict(title: "English only for now", color: .secondary,
                                           explanation: "The writing-style check only works on English text so far."),
                          score: 0.5, signals: [])
        }
        let per1000 = 1000 / Double(max(words, 1))
        var score = 0.0

        // B1. Words and phrases chatbots overuse.
        var density = 0.0, distinct: [String] = []
        for (family, weight, re) in wordREs {
            let n = min(count(re, text), 3)
            if n > 0 { density += Double(n) * weight; distinct.append(family) }
        }
        for (phrase, weight, artifact, re) in phraseREs where !artifact {
            let n = min(count(re, text), 3)
            if n > 0 { density += Double(n) * weight; distinct.append(phrase) }
        }
        density *= per1000
        let examples = distinct.prefix(4).joined(separator: ", ")
        if density >= 12 && distinct.count >= 4 {
            score += 2; signals.append((Signal(text: "Uses many words chatbots overuse: \(examples)", towardsAI: true), 2))
        } else if density >= 6 && distinct.count >= 3 {
            score += 1; signals.append((Signal(text: "Uses some words chatbots overuse: \(examples)", towardsAI: true), 1))
        } else if density < 2 {
            score -= 1; signals.append((Signal(text: "Hardly any of the words chatbots overuse", towardsAI: false), 1))
        }

        // B2. "Not just X, but Y" and "serves as".
        let templates = ["negative_parallelism", "its_not_just", "serves_as_copula"].compactMap { patternREs[$0] }.reduce(0) { $0 + count($1, text) }
        if Double(templates) * per1000 >= 3 {
            score += 1; signals.append((Signal(text: "Leans on set phrases like “not just… but…” and “serves as”", towardsAI: true), 1))
        }

        // Sentences.
        let st = NLTokenizer(unit: .sentence)
        st.string = text
        let sentences = st.tokens(for: text.startIndex..<text.endIndex).map { String(text[$0]) }
            .filter { s in !s.trimmingCharacters(in: .whitespaces).hasPrefix("-") && !s.trimmingCharacters(in: .whitespaces).hasPrefix("•") }
        let lengths = sentences.map { $0.split { $0.isWhitespace }.count }.filter { $0 >= 3 }

        // B3. ", highlighting…" style endings.
        if let tail = patternREs["participle_tail"], !sentences.isEmpty, Double(count(tail, text)) / Double(sentences.count) >= 0.12 {
            score += 1; signals.append((Signal(text: "Many sentences end with “, highlighting…” style clauses", towardsAI: true), 1))
        }

        // B4. How even the sentence lengths are.
        if lengths.count >= 8 {
            let mean = Double(lengths.reduce(0, +)) / Double(lengths.count)
            let sd = sqrt(lengths.map { pow(Double($0) - mean, 2) }.reduce(0, +) / Double(lengths.count))
            let cv = sd / max(mean, 1)
            if cv < 0.30 { score += 1; signals.append((Signal(text: "Sentences are very even in length", towardsAI: true), 1)) }
            else if cv > 0.65 { score -= 1; signals.append((Signal(text: "Sentence lengths vary a lot, as people's often do", towardsAI: false), 1)) }
        }

        // B5. Leftover Markdown.
        let lines = text.components(separatedBy: .newlines)
        let md = lines.filter {
            $0.range(of: #"^\s{0,3}#{1,4}\s"#, options: .regularExpression) != nil
                || $0.range(of: #"\*\*[^*]{2,40}\*\*:?"#, options: .regularExpression) != nil
        }.count
        if md >= 2 { score += 1; signals.append((Signal(text: "Has leftover Markdown formatting (**bold**, # headings)", towardsAI: true), 1)) }

        // B6. Em dashes (weak).
        let dashes = text.components(separatedBy: "—").count - 1 + text.components(separatedBy: " – ").count - 1
        if Double(dashes) * per1000 >= 5 { score += 0.5; signals.append((Signal(text: "Uses a lot of em dashes (a weak sign)", towardsAI: true), 0.5)) }

        // B7. Typos lean human.
        let typos = Thread.isMainThread ? misspellings(text) : DispatchQueue.main.sync { misspellings(text) }
        if Double(typos) * per1000 >= 4 { score -= 1; signals.append((Signal(text: "Has several typos, which leans human", towardsAI: false), 1)) }

        // B8. Informal writing.
        var informal = 0
        if sentences.filter({ $0.first?.isLowercase == true }).count >= 3 { informal += 1 }
        if text.contains("!!") || text.contains("??") { informal += 1 }
        if text.range(of: #"\b(lol|tbh|idk|imo|gonna|wanna)\b"#, options: [.regularExpression, .caseInsensitive]) != nil { informal += 1 }
        if text.range(of: #"(^|\s)i(\s|')"#, options: .regularExpression) != nil { informal += 1 }
        if informal >= 2 { score -= 1; signals.append((Signal(text: "Casual writing style, which leans human", towardsAI: false), 1)) }

        if words < 250 { signals.append((Signal(text: "Short sample (\(words) words): treat this as a rough hint", towardsAI: false), 0)) }

        let verdict = score >= 3 ? strong : score >= 1 ? some : few
        let shown = signals.sorted { $0.1 > $1.1 }.map(\.0).prefix(4)
        return Result(verdict: verdict, score: max(0, min(1, (score + 2) / 6)), signals: Array(shown))
    }

    private static let strong = Verdict(title: "Strong AI signs", color: .orange,
                                        explanation: "This text has several patterns common in AI chatbot writing. A hint, not proof.")
    private static let some = Verdict(title: "Some AI signs", color: .yellow,
                                      explanation: "Mixed signals: a few patterns common in AI writing. A hint, not proof.")
    private static let few = Verdict(title: "Few AI signs", color: .green,
                                     explanation: "Few patterns typical of AI writing. That doesn't prove a person wrote it: edited or prompted AI text can look like this.")

    private static func misspellings(_ text: String) -> Int {
        let checker = NSSpellChecker.shared
        var n = 0, i = 0
        let ns = text as NSString
        while i < ns.length, n < 200 {
            let r = checker.checkSpelling(of: text, startingAt: i, language: "en", wrap: false, inSpellDocumentWithTag: 0, wordCount: nil)
            if r.location == NSNotFound { break }
            let w = ns.substring(with: r)
            if w.count >= 3, w.first?.isUppercase == false, !w.contains(where: \.isNumber) { n += 1 }
            i = r.location + max(r.length, 1)
        }
        return n
    }
}
