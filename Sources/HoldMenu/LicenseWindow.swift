import AppKit
import SwiftUI

// The window for buying and entering a licence key. It opens from the menu bar ("Enter licence key…"),
// from Settings, and by itself when the trial ends.
final class LicenseWindowController {
    static let shared = LicenseWindowController()
    enum Reason { case enterKey, trialEnded }
    private var window: NSWindow?

    func show(reason: Reason = .enterKey) {
        if let w = window, w.isVisible { NSApp.activate(ignoringOtherApps: true); w.makeKeyAndOrderFront(nil); return }
        let view = LicenseView(reason: reason) { [weak self] in self?.window?.close() }
        let w = NSWindow(contentViewController: NSHostingController(rootView: view))
        w.styleMask = [.titled, .closable, .fullSizeContentView]
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.isMovableByWindowBackground = true
        w.isReleasedWhenClosed = false
        w.title = "HoldMenu Licence"
        w.center()
        window = w
        NSApp.activate(ignoringOtherApps: true)
        w.makeKeyAndOrderFront(nil)
    }
}

struct LicenseView: View {
    let reason: LicenseWindowController.Reason
    let close: () -> Void
    var initialMessage: String? = nil
    var initialDone = false
    @State private var key = ""
    @State private var busy = false
    @State private var message: String?
    @State private var done = false
    @State private var pull: CGFloat = 0.02
    @FocusState private var focused: Bool

    private var accent: Color { Color(nsColor: Prefs.accent) }
    private var state: License.State { License.shared.state }
    private var keyComplete: Bool { License.normalize(key) != nil }

    var body: some View {
        VStack(spacing: 0) {
            header
            // Both stay laid out so the window keeps its size; one fades over the other.
            ZStack {
                buyBody.opacity(done ? 0 : 1).allowsHitTesting(!done)
                if done { doneBody.transition(.opacity) }
            }
        }
        .frame(width: 440)
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {
            focused = true
            if let m = initialMessage { message = m }
            if initialDone { done = true; pull = 0.075 }
            // A copied key on the clipboard is filled in for you.
            if !initialDone, let clip = NSPasteboard.general.string(forType: .string), let k = License.normalize(clip) { key = k }
            withAnimation(.spring(response: 0.7, dampingFraction: 0.55).delay(0.25)) { pull = done ? 0.075 : 0.05 }
        }
    }

    // MARK: Header: the mark on the app icon's dark gradient, with a pink glow.

    private var header: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.19, green: 0.18, blue: 0.27), Color(red: 0.08, green: 0.08, blue: 0.125)],
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [accent.opacity(0.32), .clear], center: UnitPoint(x: 0.6, y: 0.32), startRadius: 0, endRadius: 170)
            VStack(spacing: 0) {
                PulledMark(pull: pull, accent: accent)
                    .frame(width: 92, height: 92)
                    .shadow(color: accent.opacity(0.45), radius: 18, y: 6)
                    .padding(.top, 40)
                Text(title)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.top, 18)
                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.66))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 6)
                    .padding(.horizontal, 40)
                if !done, case .trial(let left) = state {
                    TrialBar(fraction: 1 - left / License.trialLength, accent: accent)
                        .frame(width: 220)
                        .padding(.top, 16)
                }
            }
            .padding(.bottom, 30)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var title: String {
        if done { return "You're all set" }
        switch state {
        case .expired: return "Your free trial has ended"
        case .licensed: return "HoldMenu is activated"
        case .trial: return reason == .trialEnded ? "Your free trial has ended" : "Get HoldMenu"
        }
    }

    private var subtitle: String {
        if done { return "HoldMenu is activated on this Mac. Hold anywhere to open your menu." }
        switch state {
        case .expired: return "Thanks for trying it. Buy once to keep holding."
        case .trial(let left): return "\(License.describe(left).capitalizedFirst) left in your free trial."
        case .licensed: return "This Mac is already activated."
        }
    }

    // MARK: Buying and entering a key

    private var buyBody: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Perk(symbol: "checkmark.seal", text: "Pay once", accent: accent)
                Perk(symbol: "laptopcomputer", text: "\(License.maxMacs) Macs", accent: accent)
                Perk(symbol: "wifi.slash", text: "Works offline", accent: accent)
            }
            .padding(.top, 22)

            Button { NSWorkspace.shared.open(License.buyURL) } label: {
                HStack(spacing: 8) {
                    Text("Buy HoldMenu")
                    Text(License.price).opacity(0.75)
                }
                .font(.system(size: 15, weight: .semibold))
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .foregroundStyle(.white)
                .background(Capsule().fill(LinearGradient(colors: [accent.opacity(0.85), accent], startPoint: .top, endPoint: .bottom)))
                .shadow(color: accent.opacity(0.3), radius: 10, y: 4)
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .focusable(false)
            .padding(.top, 18)

            HStack(spacing: 10) {
                Rectangle().fill(Color.primary.opacity(0.12)).frame(height: 1)
                Text("Already bought it?").font(.system(size: 11.5)).foregroundStyle(.secondary).fixedSize()
                Rectangle().fill(Color.primary.opacity(0.12)).frame(height: 1)
            }
            .padding(.top, 22)

            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "key.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(.tertiary)
                    TextField("HM-XXXXX-XXXXX-XXXXX-XXXXX", text: $key)
                        .textFieldStyle(.plain)
                        .font(.system(size: 14, weight: .medium, design: .monospaced))
                        .focused($focused)
                        .onSubmit(activate)
                        .disabled(busy)
                        .onChange(of: key) { v in
                            let f = Self.format(v)
                            if f != v { key = f }
                            message = nil
                        }
                    if keyComplete {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(accent)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .padding(.horizontal, 12)
                .frame(height: 38)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.05)))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(message != nil ? Color(nsColor: .systemRed).opacity(0.6) : focused ? accent.opacity(0.6) : Color.primary.opacity(0.1), lineWidth: 1))
                .animation(.easeOut(duration: 0.15), value: keyComplete)

                Button(action: activate) {
                    Group {
                        if busy { ProgressView().controlSize(.small) } else { Text("Activate") }
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 84, height: 38)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(keyComplete ? 0.12 : 0.06)))
                    .foregroundStyle(keyComplete ? Color.primary : Color.secondary)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.defaultAction)
                .disabled(busy || key.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.top, 14)

            Group {
                if let message {
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "exclamationmark.circle.fill")
                        Text(message).fixedSize(horizontal: false, vertical: true)
                    }
                    .foregroundStyle(Color(nsColor: .systemRed))
                } else {
                    Text("Your key is in your purchase email.").foregroundStyle(.tertiary)
                }
            }
            .font(.system(size: 11.5))
            .frame(maxWidth: .infinity, minHeight: 30, alignment: .topLeading)
            .padding(.top, 10)
        }
        .padding(.horizontal, 32)
        .padding(.bottom, 20)
    }

    private var doneBody: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 0)
            HStack(spacing: 8) {
                Image(systemName: "checkmark.seal.fill").foregroundStyle(accent)
                Text("Thanks for supporting HoldMenu.").font(.system(size: 13, weight: .medium))
            }
            Text("Settings → General shows your licence, and lets you move it to another Mac.")
                .font(.system(size: 12)).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            startButton
        }
        .padding(.horizontal, 32)
        .padding(.top, 26)
        .padding(.bottom, 24)
    }

    private var startButton: some View {
        Button(action: close) {
            Text("Start holding")
                .font(.system(size: 15, weight: .semibold))
                .frame(maxWidth: .infinity).frame(height: 44)
                .foregroundStyle(.white)
                .background(Capsule().fill(accent))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .keyboardShortcut(.defaultAction)
    }

    // Types the dashes for you: "aty9ymwwft" becomes "HM-ATY9Y-MWWFT".
    static func format(_ raw: String) -> String {
        var s = raw.uppercased().filter { $0.isLetter || $0.isNumber }
        if s.hasPrefix("HM") { s.removeFirst(2) }
        if s.isEmpty { return raw.uppercased() }
        s = String(s.prefix(20))
        var out = "HM"
        for (i, c) in s.enumerated() { if i % 5 == 0 { out += "-" }; out.append(c) }
        return out
    }

    private func activate() {
        guard !busy else { return }
        busy = true; message = nil
        License.shared.activate(key) { result in
            busy = false
            switch result {
            case .success:
                withAnimation(.easeInOut(duration: 0.25)) { done = true }
                withAnimation(.spring(response: 0.5, dampingFraction: 0.45).delay(0.1)) { pull = 0.075 }
            case .failure(let f):
                withAnimation(.easeOut(duration: 0.15)) { message = f.message }
            }
        }
    }
}

// The Slice mark with its picked slice pulled out by `pull`, animatable.
private struct PulledMark: View, Animatable {
    var pull: CGFloat
    var accent: Color
    var animatableData: CGFloat { get { pull } set { pull = newValue } }
    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height)
            let flip = CGAffineTransform(scaleX: 1, y: -1).translatedBy(x: 0, y: -s)
            for i in 0..<6 {
                let p = Path(SliceLogo.slice(i, size: s, pull: pull)).applying(flip)
                ctx.fill(p, with: .color(i == SliceLogo.pickedIndex ? accent : Color.white.opacity(0.92)))
            }
        }
    }
}

private struct TrialBar: View {
    var fraction: Double
    var accent: Color
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.14))
                Capsule().fill(accent).frame(width: max(6, g.size.width * min(1, max(0, fraction))))
            }
        }
        .frame(height: 5)
    }
}

private struct Perk: View {
    var symbol: String
    var text: String
    var accent: Color
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: symbol).font(.system(size: 11, weight: .semibold)).foregroundStyle(accent)
            Text(text).font(.system(size: 12, weight: .medium))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 30)
        .background(Capsule().fill(Color.primary.opacity(0.05)))
    }
}

private extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}

// Dev helpers, for testing without clicking:
//   --license-state                 prints the trial or licence state
//   --license-activate <key>        activates this Mac and prints the result
//   --license-deactivate            frees this Mac's place
//   --license-snap <file.png>       draws the licence window offscreen (with --license-message "text" to show an error)
enum LicenseCLI {
    static func run(_ args: [String]) -> Bool {
        func arg(_ name: String) -> String? { args.firstIndex(of: name).flatMap { $0 + 1 < args.count ? args[$0 + 1] : nil } }
        if args.contains("--license-state") { print(describe()); exit(0) }
        if let key = arg("--license-activate") {
            License.shared.activate(key) { r in
                switch r { case .success: print("activated: " + describe()); exit(0)
                           case .failure(let f): print("failed: " + f.message); exit(1) }
            }
            return true
        }
        if args.contains("--license-deactivate") {
            License.shared.deactivate { r in
                if case .failure(let f) = r { print("failed: " + f.message); exit(1) }
                print("deactivated: " + describe()); exit(0)
            }
            return true
        }
        if let file = arg("--license-snap") {
            let view = LicenseView(reason: .enterKey, close: {}, initialMessage: arg("--license-message"), initialDone: args.contains("--license-done"))
            let host = NSHostingView(rootView: view.background(Color(nsColor: .windowBackgroundColor)))
            host.frame = NSRect(origin: .zero, size: host.fittingSize)
            host.layoutSubtreeIfNeeded()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                if let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
                    host.cacheDisplay(in: host.bounds, to: rep)
                    try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: file))
                }
                exit(0)
            }
            return true
        }
        return false
    }
    static func describe() -> String {
        switch License.shared.state {
        case .trial(let left): return "trial, \(License.describe(left)) left"
        case .expired: return "trial ended"
        case .licensed(let key, let email): return "licensed \(key) \(email)"
        }
    }
}
