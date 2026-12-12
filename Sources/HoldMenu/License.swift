import AppKit
import CryptoKit
import IOKit

// Trial and licence. A 2-day free trial starts on first launch; after it the hold menu stops opening until a
// licence key is activated. Activation asks the licence service (server/license) to add this Mac, which
// answers with a token signed by its private key. The app checks that signature offline with the public key
// below, so a licensed Mac keeps working with no network. Now and then it checks in, so a refunded key stops.
final class License {
    static let shared = License()

    static let trialLength: TimeInterval = 2 * 24 * 3600
    static let maxMacs = 2
    static var trialDays: Int { Int(trialLength / 86400) }
    static let price = "$9.99"
    // Licensing is switched off until the shop and licence service are live: HoldMenu is free, there's
    // no trial clock and nothing about buying is shown. Set to true in the release that starts selling.
    static let enforced = false
    private static let publicKey = "AgeMCLAIyWy7m71KaVtsNyXdDRszVS8X/ssNUa1fECc="
    private static let revalidateEvery: TimeInterval = 7 * 24 * 3600

    // Addresses can be overridden for testing: defaults write HoldMenu licenseAPI http://localhost:8787
    static var apiBase: URL {
        URL(string: UserDefaults.standard.string(forKey: "licenseAPI") ?? "https://holdmenu-license.workers.dev")!
    }
    static var buyURL: URL {
        URL(string: UserDefaults.standard.string(forKey: "buyURL") ?? "https://phumzxter.github.io/HoldMenu/buy/")!
    }

    enum State: Equatable {
        case trial(remaining: TimeInterval)
        case licensed(key: String, email: String)
        case expired
    }

    var onChange: (() -> Void)?
    private let d = UserDefaults.standard
    private var expiryTimer: Timer?

    var state: State {
        if let a = activation { return .licensed(key: a.key, email: a.email) }
        let left = trialEnd.timeIntervalSince(now)
        return left > 0 ? .trial(remaining: left) : .expired
    }
    var allowsUse: Bool { !Self.enforced || state != .expired }
    var isLicensed: Bool { if case .licensed = state { return true } else { return false } }

    func start() {
        guard Self.enforced else { return }   // no trial clock while HoldMenu is free
        _ = trialStart   // starts the clock on first launch
        scheduleExpiryCheck()
        revalidateIfDue()
    }

    // MARK: Trial clock

    // Kept in two places, the earliest wins, so clearing preferences alone doesn't restart the trial.
    private static let markerURL: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("HoldMenu", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent(".install")
    }()

    private lazy var trialStart: Date = computeTrialStart()
    private func computeTrialStart() -> Date {
        var dates: [Date] = []
        if let t = d.object(forKey: "trialStart") as? Date { dates.append(t) }
        if let s = try? String(contentsOf: Self.markerURL, encoding: .utf8), let v = Double(s.trimmingCharacters(in: .whitespacesAndNewlines)) {
            dates.append(Date(timeIntervalSince1970: v))
        }
        let start = dates.min() ?? Date()
        if d.object(forKey: "trialStart") as? Date != start { d.set(start, forKey: "trialStart") }
        try? String(start.timeIntervalSince1970).write(to: Self.markerURL, atomically: true, encoding: .utf8)
        return start
    }
    private var trialEnd: Date { trialStart.addingTimeInterval(Self.trialLength) }

    // Winding the clock back doesn't win more trial: time never runs backwards past the latest seen.
    private var now: Date {
        let real = Date()
        let seen = d.object(forKey: "licenseLastSeen") as? Date ?? .distantPast
        if real > seen { if real.timeIntervalSince(seen) > 60 { d.set(real, forKey: "licenseLastSeen") }; return real }
        return seen
    }

    private func scheduleExpiryCheck() {
        expiryTimer?.invalidate()
        guard case .trial(let left) = state else { return }
        let t = Timer(timeInterval: min(left + 1, 3600), repeats: false) { [weak self] _ in
            guard let self else { return }
            if self.state == .expired {
                writeLog("Trial ended")
                self.onChange?()
                LicenseWindowController.shared.show(reason: .trialEnded)
            } else { self.scheduleExpiryCheck() }
        }
        RunLoop.main.add(t, forMode: .common)
        expiryTimer = t
    }

    // A hold while expired: let the click through, and now and then show how to buy.
    private var lastNag = Date.distantPast
    func blockedHold() {
        guard Date().timeIntervalSince(lastNag) > 15 * 60 else { return }
        lastNag = Date()
        DispatchQueue.main.async { LicenseWindowController.shared.show(reason: .trialEnded) }
    }

    // MARK: Activation

    struct Activation { let key: String; let email: String; let token: String }

    private var cachedActivation: Activation??
    private var activation: Activation? {
        if let c = cachedActivation { return c }
        var a: Activation?
        if let token = d.string(forKey: "licenseToken"), let p = Self.verify(token), p.m == Self.machineID {
            a = Activation(key: p.k, email: p.e, token: token)
        }
        cachedActivation = .some(a)
        return a
    }

    private struct Payload: Decodable { let k: String; let m: String; let e: String; let t: Int }

    private static func verify(_ token: String) -> Payload? {
        let parts = token.split(separator: ".")
        guard parts.count == 2, let keyData = Data(base64Encoded: publicKey),
              let pub = try? Curve25519.Signing.PublicKey(rawRepresentation: keyData),
              let sig = Data(base64URL: String(parts[1])), let body = Data(base64URL: String(parts[0])),
              pub.isValidSignature(sig, for: Data(parts[0].utf8)) else { return nil }
        return try? JSONDecoder().decode(Payload.self, from: body)
    }

    // A stable, private id for this Mac: a hash of its hardware UUID, never the UUID itself.
    static let machineID: String = {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPlatformExpertDevice"))
        defer { IOObjectRelease(service) }
        let uuid = (IORegistryEntryCreateCFProperty(service, "IOPlatformUUID" as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue() as? String) ?? Host.current().localizedName ?? "unknown"
        let digest = SHA256.hash(data: Data(("HoldMenu:" + uuid).utf8))
        return digest.map { String(format: "%02x", $0) }.joined().prefix(32).lowercased()
    }()

    enum Failure: Error {
        case unknownKey, revoked, limit(macs: [String]), badKey, network(String), server(String)
        var message: String {
            switch self {
            case .badKey: return "That doesn't look like a HoldMenu key. It starts with HM- and has four groups of five."
            case .unknownKey: return "That key wasn't found. Check it against your purchase email."
            case .revoked: return "This key was refunded, so it no longer works."
            case .limit(let macs):
                let list = macs.isEmpty ? "" : " (\(macs.joined(separator: ", ")))"
                return "This key is already on \(License.maxMacs) Macs\(list). On one of them, open Settings → General → Deactivate this Mac, then try again."
            case .network: return "Couldn't reach the licence server. Check your internet connection and try again."
            case .server(let s): return "Something went wrong on the licence server (\(s)). Please try again later."
            }
        }
    }

    static func normalize(_ raw: String) -> String? {
        var s = raw.uppercased().filter { $0.isLetter || $0.isNumber }
        if s.hasPrefix("HM") { s.removeFirst(2) }
        s = String(s.map { $0 == "I" || $0 == "L" ? "1" : $0 == "O" ? "0" : $0 })
        guard s.count == 20 else { return nil }
        let groups = stride(from: 0, to: 20, by: 5).map { i -> String in
            let a = s.index(s.startIndex, offsetBy: i); return String(s[a..<s.index(a, offsetBy: 5)])
        }
        return "HM-" + groups.joined(separator: "-")
    }

    func activate(_ raw: String, done: @escaping (Result<Void, Failure>) -> Void) {
        guard let key = Self.normalize(raw) else { done(.failure(.badKey)); return }
        post("activate", ["key": key, "machine": Self.machineID, "name": Host.current().localizedName ?? "Mac"]) { [weak self] result in
            switch result {
            case .failure(let f): done(.failure(f))
            case .success(let json):
                guard let token = json["token"] as? String, let p = Self.verify(token), p.m == Self.machineID else {
                    done(.failure(.server("bad token"))); return
                }
                self?.d.set(token, forKey: "licenseToken")
                self?.cachedActivation = nil
                self?.d.set(Date(), forKey: "licenseChecked")
                writeLog("Licence activated on this Mac")
                self?.expiryTimer?.invalidate()
                self?.onChange?()
                done(.success(()))
            }
        }
    }

    func deactivate(done: @escaping (Result<Void, Failure>) -> Void) {
        guard let a = activation else { done(.success(())); return }
        post("deactivate", ["key": a.key, "machine": Self.machineID]) { [weak self] result in
            switch result {
            case .failure(.network(let s)): done(.failure(.network(s)))   // keep the licence if the server didn't hear
            default:
                self?.clearLicence()
                done(.success(()))
            }
        }
    }

    private func clearLicence() {
        d.removeObject(forKey: "licenseToken")
        d.removeObject(forKey: "licenseChecked")
        cachedActivation = nil
        writeLog("Licence removed from this Mac")
        scheduleExpiryCheck()
        onChange?()
    }

    // Weekly check-in. Offline is fine: only a definite "refunded" or "unknown" from the server removes it.
    func revalidateIfDue() {
        guard let a = activation else { return }
        let last = d.object(forKey: "licenseChecked") as? Date ?? .distantPast
        guard Date().timeIntervalSince(last) > Self.revalidateEvery else { return }
        post("validate", ["key": a.key, "machine": Self.machineID]) { [weak self] result in
            switch result {
            case .success: self?.d.set(Date(), forKey: "licenseChecked")
            case .failure(.revoked), .failure(.unknownKey): self?.clearLicence()
            case .failure(.limit):   // this Mac was deactivated from elsewhere
                self?.clearLicence()
            default: break
            }
        }
    }

    private func post(_ path: String, _ body: [String: String], done: @escaping (Result<[String: Any], Failure>) -> Void) {
        var req = URLRequest(url: Self.apiBase.appendingPathComponent(path), timeoutInterval: 20)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        URLSession.shared.dataTask(with: req) { data, resp, error in
            let finish = { (r: Result<[String: Any], Failure>) in DispatchQueue.main.async { done(r) } }
            if let error { finish(.failure(.network(error.localizedDescription))); return }
            let status = (resp as? HTTPURLResponse)?.statusCode ?? 0
            let json = (data.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]) ?? [:]
            switch status {
            case 200: finish(.success(json))
            case 404: finish(.failure(.unknownKey))
            case 403: finish(.failure(.revoked))
            case 409: finish(.failure(.limit(macs: json["macs"] as? [String] ?? [])))
            case 400: finish(.failure(.badKey))
            default: finish(.failure(.server("HTTP \(status)")))
            }
        }.resume()
    }

    // MARK: Words

    var menuTitle: String? {
        guard Self.enforced else { return nil }
        switch state {
        case .licensed: return nil
        case .expired: return "Trial ended: Buy HoldMenu…"
        case .trial(let left): return "Free trial: \(Self.describe(left)) left. Buy…"
        }
    }

    static func describe(_ t: TimeInterval) -> String {
        let h = Int(ceil(t / 3600))
        if h > 36 { let days = Int(ceil(t / 86400)); return "\(days) days" }
        if h > 1 { return "\(h) hours" }
        let m = max(1, Int(ceil(t / 60)))
        return m == 1 ? "1 minute" : "\(m) minutes"
    }
}

private extension Data {
    init?(base64URL s: String) {
        var b = s.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while b.count % 4 != 0 { b += "=" }
        self.init(base64Encoded: b)
    }
}
