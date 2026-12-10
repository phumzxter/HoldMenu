import AppKit
import SwiftUI

// First-launch onboarding (also "Welcome & how to use…" in the menu bar): a short guided flow.
//   1. Welcome   – the real menu playing a looping demo: hold, bloom, slide, let go.
//   2. Allow     – Accessibility (required) and Screen Recording (optional), updating live.
//   3. Try it    – a practice pad where you do a real hold, slide and release. Nothing runs.
//   4. All set   – where HoldMenu lives and how to change it.

// MARK: - Window

final class WelcomeWindowController: NSObject, NSWindowDelegate {
    static let shared = WelcomeWindowController()
    static let shownKey = "welcomeShown"
    private var window: NSWindow?

    var isFirstLaunch: Bool { !UserDefaults.standard.bool(forKey: Self.shownKey) }

    func show() {
        if window == nil {
            let model = WelcomeModel()
            let w = WelcomeWindow.make(model: model, close: { [weak self] in self?.window?.close() })
            w.delegate = self
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        UserDefaults.standard.set(true, forKey: Self.shownKey)
        // Let go of the window, so its demo stops and the next visit starts from the first page.
        DispatchQueue.main.async { [weak self] in
            self?.window?.contentViewController = nil
            self?.window = nil
        }
    }
}

// Escape and ⌘W close it (a menu-bar app has no File menu to do that).
final class WelcomeWindow: NSWindow {
    static func make(model: WelcomeModel, close: @escaping () -> Void) -> WelcomeWindow {
        let host = NSHostingController(rootView: WelcomeView(model: model, close: close))
        host.sizingOptions = []     // the window is one fixed size; the title bar sits over the page
        let w = WelcomeWindow(contentViewController: host)
        w.styleMask = [.titled, .closable, .fullSizeContentView]
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.title = "Welcome to HoldMenu"
        w.isMovableByWindowBackground = true
        w.isReleasedWhenClosed = false
        w.standardWindowButton(.miniaturizeButton)?.isHidden = true
        w.standardWindowButton(.zoomButton)?.isHidden = true
        w.setContentSize(NSSize(width: WelcomeView.width, height: WelcomeView.height))
        return w
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { close() } else { super.keyDown(with: event) }
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command,
           event.charactersIgnoringModifiers == "w" {
            close()
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
}

// MARK: - State

final class WelcomeModel: ObservableObject {
    static let pageCount = 4
    @Published var page: Int
    @Published var forward = true
    @Published var axOK: Bool
    @Published var screenOK: Bool
    @Published var askedAX = false        // "Allow" was clicked; we're waiting for the switch
    @Published var justGranted = false    // Accessibility arrived while this window was open
    @Published var demoPhase: DemoPhase = .rest
    @Published var pad: PadState = .idle
    @Published var practised = false
    let snapshot: Bool                    // still picture for --welcome-snap: no timers, fixed poses
    private var timer: Timer?

    init(page: Int = 0, snapshot: Bool = false, axOK: Bool? = nil) {
        self.page = page
        self.snapshot = snapshot
        self.axOK = axOK ?? AXIsProcessTrusted()
        self.screenOK = axOK ?? CGPreflightScreenCaptureAccess()
        if snapshot {
            demoPhase = .slide
        } else {
            let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.poll() }
            RunLoop.main.add(t, forMode: .common)
            timer = t
        }
    }

    deinit { timer?.invalidate() }

    var animation: Animation {
        Prefs.animate ? .spring(response: 0.44, dampingFraction: 0.86) : .easeInOut(duration: 0.15)
    }

    func go(_ p: Int) {
        guard p != page, (0..<Self.pageCount).contains(p) else { return }
        forward = p > page
        // One beat later, so the page that leaves already knows which way to go.
        DispatchQueue.main.async { withAnimation(self.animation) { self.page = p } }
    }

    private func poll() {
        let ax = AXIsProcessTrusted()
        let screen = CGPreflightScreenCaptureAccess()
        if screen != screenOK { withAnimation(animation) { screenOK = screen } }
        guard ax != axOK else { return }
        withAnimation(animation) {
            axOK = ax
            if ax { justGranted = true }
        }
        guard ax else { return }
        // Come back from System Settings, celebrate for a moment, then move on.
        NSApp.activate(ignoringOtherApps: true)
        Prefs.tick(.levelChange)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { [weak self] in
            guard let self = self, self.page == 1 else { return }
            self.go(2)
        }
    }

    func allowAccessibility() {
        askedAX = true
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
        (NSApp.delegate as? AppDelegate)?.openAccessibilitySettings()
    }

    func allowScreenRecording() {
        _ = CGRequestScreenCaptureAccess()
        (NSApp.delegate as? AppDelegate)?.openScreenRecordingSettings()
    }
}

enum DemoPhase { case rest, hold, slide, release }

enum PadState: Equatable {
    case idle, holding, open
    case picked(String)
    case cancelled, tooShort, moved
}

// MARK: - Root view

struct WelcomeView: View {
    static let width: CGFloat = 560
    static let height: CGFloat = 640

    @ObservedObject var model: WelcomeModel
    var close: () -> Void = {}
    private var accent: Color { Color(nsColor: Prefs.accent) }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ZStack {
                switch model.page {
                case 0: HeroPage(model: model).transition(pageTransition)
                case 1: PermissionPage(model: model).transition(pageTransition)
                case 2: PracticePage(model: model).transition(pageTransition)
                default: DonePage(model: model).transition(pageTransition)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            footer
        }
        .frame(width: Self.width, height: Self.height)
        .background(Backdrop(accent: accent))
        .ignoresSafeArea()
    }

    private var pageTransition: AnyTransition {
        let dx: CGFloat = Prefs.animate ? 44 : 0
        let sign: CGFloat = model.forward ? 1 : -1
        return .asymmetric(
            insertion: .modifier(active: SlideFade(x: sign * dx, opacity: 0), identity: SlideFade(x: 0, opacity: 1)),
            removal: .modifier(active: SlideFade(x: -sign * dx, opacity: 0), identity: SlideFade(x: 0, opacity: 1)))
    }

    private var topBar: some View {
        HStack {
            Spacer()
            if model.page < WelcomeModel.pageCount - 1 {
                Button("Skip") { model.go(WelcomeModel.pageCount - 1) }
                    .buttonStyle(.plain)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .contentShape(Rectangle())
                    .help("Skip to the end")
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 44)
    }

    private var footer: some View {
        ZStack {
            PageDots(count: WelcomeModel.pageCount, current: model.page, accent: accent)
            HStack {
                if model.page > 0 {
                    Button { model.go(model.page - 1) } label: {
                        Label("Back", systemImage: "chevron.left").padding(.horizontal, 2)
                    }
                    .controlSize(.large)
                    .transition(.opacity)
                }
                Spacer()
                primaryButton
            }
        }
        .padding(.horizontal, 28)
        .frame(height: 84)
    }

    @ViewBuilder private var primaryButton: some View {
        switch model.page {
        case 0:
            PrimaryButton(title: "Get started", accent: accent) { model.go(1) }
        case 1:
            if model.axOK {
                PrimaryButton(title: "Continue", accent: accent) { model.go(2) }
            } else {
                Button { model.go(2) } label: { Text("Not now").frame(minWidth: 84) }
                    .controlSize(.large)
            }
        case 2:
            PrimaryButton(title: "Continue", accent: accent) { model.go(3) }
        default:
            PrimaryButton(title: "Start using HoldMenu", accent: accent, action: close)
        }
    }
}

private struct SlideFade: ViewModifier {
    let x: CGFloat
    let opacity: Double
    func body(content: Content) -> some View { content.offset(x: x).opacity(opacity) }
}

private struct PrimaryButton: View {
    let title: String
    let accent: Color
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).fontWeight(.semibold).frame(minWidth: 96)
        }
        .buttonStyle(.borderedProminent)
        .tint(accent)
        .controlSize(.large)
        .keyboardShortcut(.defaultAction)
    }
}

private struct PageDots: View {
    let count: Int
    let current: Int
    let accent: Color
    var body: some View {
        HStack(spacing: 7) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(i == current ? AnyShapeStyle(accent) : AnyShapeStyle(Color.primary.opacity(0.16)))
                    .frame(width: i == current ? 20 : 7, height: 7)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Page \(current + 1) of \(count)")
    }
}

// The window's background: the usual window colour with a soft glow of the accent from the top.
private struct Backdrop: View {
    let accent: Color
    var body: some View {
        ZStack {
            Color(nsColor: .windowBackgroundColor)
            RadialGradient(colors: [accent.opacity(0.22), accent.opacity(0)],
                           center: UnitPoint(x: 0.5, y: -0.08), startRadius: 0, endRadius: 430)
            RadialGradient(colors: [Color.indigo.opacity(0.10), Color.indigo.opacity(0)],
                           center: UnitPoint(x: 1.05, y: 1.05), startRadius: 0, endRadius: 360)
        }
    }
}

// A page's heading: big rounded title, one or two quiet lines under it.
private struct PageHeader: View {
    let title: String
    let subtitle: String
    var body: some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Text(subtitle)
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 420)
        }
    }
}

private let stageWidth: CGFloat = 488
private let stageRadius: CGFloat = 22

private extension View {
    // The frame around the demo and the practice pad.
    func stageFrame(height: CGFloat) -> some View {
        frame(width: stageWidth, height: height)
            .clipShape(RoundedRectangle(cornerRadius: stageRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: stageRadius, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
                .allowsHitTesting(false))
            .shadow(color: .black.opacity(0.14), radius: 18, y: 8)
    }
}

// MARK: - Page 1: welcome

private struct HeroPage: View {
    @ObservedObject var model: WelcomeModel
    private var accent: Color { Color(nsColor: Prefs.accent) }

    var body: some View {
        VStack(spacing: 0) {
            PetalMark(accent: accent).frame(width: 46, height: 46)
            PageHeader(title: "Welcome to HoldMenu",
                       subtitle: "Press and hold anywhere, and a little menu of that app's best actions opens right under your finger.")
                .padding(.top, 12)

            DemoStage(height: 250, still: model.snapshot) { phase in
                if model.demoPhase != phase { withAnimation(.easeOut(duration: 0.2)) { model.demoPhase = phase } }
            }
            .stageFrame(height: 250)
            .padding(.top, 22)

            HStack(spacing: 10) {
                StepChip(number: 1, title: "Hold", text: "Keep still for a moment", active: model.demoPhase == .hold, accent: accent)
                StepChip(number: 2, title: "Slide", text: "Towards what you want", active: model.demoPhase == .slide, accent: accent)
                StepChip(number: 3, title: "Let go", text: "And it's done", active: model.demoPhase == .release, accent: accent)
            }
            .frame(width: stageWidth)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 16)
            Spacer(minLength: 0)
        }
        .padding(.top, 2)
    }
}

private struct StepChip: View {
    let number: Int
    let title: String
    let text: String
    let active: Bool
    let accent: Color
    var body: some View {
        HStack(spacing: 10) {
            Text("\(number)")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(active ? Color.white : Color.secondary)
                .frame(width: 24, height: 24)
                .background(Circle().fill(active ? AnyShapeStyle(accent) : AnyShapeStyle(Color.primary.opacity(0.08))))
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 13, weight: .semibold))
                Text(text)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(active ? AnyShapeStyle(accent.opacity(0.13)) : AnyShapeStyle(Color.primary.opacity(0.045))))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(active ? accent.opacity(0.45) : Color.primary.opacity(0.06), lineWidth: 1))
    }
}

// MARK: - Page 2: permissions

private struct PermissionPage: View {
    @ObservedObject var model: WelcomeModel
    private var accent: Color { Color(nsColor: Prefs.accent) }

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            ZStack {
                Circle().fill(model.axOK ? Color.green.opacity(0.16) : accent.opacity(0.14))
                Image(systemName: model.axOK ? "checkmark" : "hand.tap.fill")
                    .font(.system(size: model.axOK ? 26 : 28, weight: model.axOK ? .bold : .regular))
                    .foregroundStyle(model.axOK ? Color.green : accent)
                    .id(model.axOK)
                    .transition(.scale(scale: 0.4).combined(with: .opacity))
            }
            .frame(width: 68, height: 68)
            .scaleEffect(model.justGranted ? 1.08 : 1)

            PageHeader(title: model.axOK ? "Thank you, that's it" : "One switch to flip",
                       subtitle: model.axOK
                           ? "HoldMenu can now notice your hold. Everything it does stays on your Mac."
                           : "macOS asks you before an app may respond to presses in other apps. Turn HoldMenu on and you're ready.")
                .padding(.top, 16)

            VStack(spacing: 12) {
                PermissionCard(symbol: "accessibility", title: "Accessibility", required: true,
                               detail: "So HoldMenu can notice a hold and press the app's menu items for you.",
                               granted: model.axOK, prominent: true, accent: accent,
                               waiting: model.askedAX && !model.axOK,
                               waitingText: "Waiting… turn on HoldMenu in the list that opened.",
                               allow: model.allowAccessibility)
                PermissionCard(symbol: "camera.viewfinder", title: "Screen Recording", required: false,
                               detail: "Only for the screenshot action. You can allow it any time later.",
                               granted: model.screenOK, prominent: false, accent: accent,
                               waiting: false, waitingText: "",
                               allow: model.allowScreenRecording)
            }
            .frame(width: stageWidth)
            .padding(.top, 26)

            Label("Nothing you do is recorded or sent anywhere.", systemImage: "lock.fill")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .padding(.top, 18)
            Spacer(minLength: 0)
            Spacer(minLength: 0)
        }
    }
}

private struct PermissionCard: View {
    let symbol: String
    let title: String
    let required: Bool
    let detail: String
    let granted: Bool
    let prominent: Bool
    let accent: Color
    let waiting: Bool
    let waitingText: String
    let allow: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(prominent ? Color.white : Color.primary.opacity(0.75))
                    .frame(width: 42, height: 42)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(prominent ? AnyShapeStyle(accent.gradient) : AnyShapeStyle(Color.primary.opacity(0.08))))
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 7) {
                        Text(title).font(.system(size: 14, weight: .semibold))
                        Text(required ? "Required" : "Optional")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(required ? accent : Color.secondary)
                            .padding(.horizontal, 7).padding(.vertical, 2)
                            .background(Capsule().fill(required ? AnyShapeStyle(accent.opacity(0.14))
                                                                : AnyShapeStyle(Color.primary.opacity(0.07))))
                    }
                    Text(detail)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .lineSpacing(1.5)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 6)
                if granted {
                    Label("Allowed", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.green)
                        .fixedSize()
                        .transition(.scale(scale: 0.6).combined(with: .opacity))
                } else if prominent {
                    Button(action: allow) { Text("Allow").fontWeight(.semibold).frame(minWidth: 52) }
                        .buttonStyle(.borderedProminent)
                        .tint(accent)
                        .controlSize(.large)
                } else {
                    Button(action: allow) { Text("Allow").frame(minWidth: 52) }
                        .controlSize(.large)
                }
            }
            if waiting {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text(waitingText).font(.system(size: 12)).foregroundStyle(.secondary)
                }
                .padding(.top, 12)
                .padding(.leading, 56)
                .transition(.opacity)
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.primary.opacity(0.05)))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
            .strokeBorder(granted ? Color.green.opacity(0.45) : Color.primary.opacity(0.08), lineWidth: 1))
    }
}

// MARK: - Page 3: try it

private struct PracticePage: View {
    @ObservedObject var model: WelcomeModel
    private var accent: Color { Color(nsColor: Prefs.accent) }
    private let padHeight: CGFloat = 336

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(title: "Try it here",
                       subtitle: "Press and hold on the pad, slide to an action, then let go. It's only practice, so nothing will really run.")
            ZStack {
                PracticePad(height: padHeight, pose: model.snapshot && model.practised) { state in
                    withAnimation(model.animation) {
                        model.pad = state
                        if case .picked = state { model.practised = true }
                    }
                }
                if showHint {
                    VStack(spacing: 8) {
                        Image(systemName: "hand.tap.fill").font(.system(size: 30))
                        Text("Press and hold anywhere here").font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.25), radius: 6, y: 1)
                    .allowsHitTesting(false)
                    .transition(.opacity)
                }
            }
            .stageFrame(height: padHeight)
            .padding(.top, 20)

            PadStatus(state: model.pad, accent: accent)
                .frame(width: stageWidth, height: 46)
                .padding(.top, 12)
            Spacer(minLength: 0)
        }
        .padding(.top, 4)
    }

    private var showHint: Bool {
        if model.snapshot && model.practised { return false }
        switch model.pad {
        case .holding, .open: return false
        default: return true
        }
    }
}

private struct PadStatus: View {
    let state: PadState
    let accent: Color

    private var content: (symbol: String, text: String, good: Bool) {
        switch state {
        case .idle: return ("hand.point.up.left", "Use your finger, trackpad or mouse.", false)
        case .holding: return ("circle.dotted", "Keep holding…", false)
        case .open: return ("arrow.up.left.and.arrow.down.right", "Now slide to an action and let go. Slide further for more.", false)
        case .picked(let name): return ("checkmark.circle.fill", "Nice! That would run \(name).", true)
        case .cancelled: return ("arrow.uturn.backward.circle", "Cancelled. Letting go in the middle does nothing. Try sliding out.", false)
        case .tooShort: return ("timer", "A little longer. Hold until the ring fills.", false)
        case .moved: return ("hand.raised", "Keep still while the ring fills, then slide.", false)
        }
    }

    var body: some View {
        let c = content
        HStack(spacing: 8) {
            Image(systemName: c.symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(c.good ? Color.green : accent)
            Text(c.text)
                .font(.system(size: 13, weight: c.good ? .semibold : .regular))
                .foregroundStyle(c.good ? Color.primary : Color.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, minHeight: 40)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(c.good ? AnyShapeStyle(Color.green.opacity(0.13)) : AnyShapeStyle(Color.primary.opacity(0.045))))
        .id(c.text)
        .transition(.opacity.combined(with: .scale(scale: 0.97)))
    }
}

// MARK: - Page 4: all set

private struct DonePage: View {
    @ObservedObject var model: WelcomeModel
    private var accent: Color { Color(nsColor: Prefs.accent) }
    @State private var bloomed = false

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Circle().fill(accent.opacity(0.13)).frame(width: 84, height: 84)
                PetalMark(accent: accent).frame(width: 52, height: 52)
            }
            .scaleEffect(bloomed ? 1 : 0.7)
            .opacity(bloomed ? 1 : 0)

            PageHeader(title: model.axOK ? "You're all set" : "Almost there",
                       subtitle: model.axOK ? "HoldMenu is ready. Press and hold in any app to use it."
                                            : "One thing left: allow Accessibility so the menu can open.")
                .padding(.top, 14)

            MenuBarMock(accent: accent)
                .frame(width: stageWidth)
                .padding(.top, 22)

            VStack(spacing: 12) {
                TipRow(symbol: "petal", accent: accent, title: "It lives in your menu bar",
                       text: "Click the petal icon to pause it or open Settings (⌘,).")
                TipRow(symbol: "wind", accent: accent, title: "Flick when you know the way",
                       text: "Hold, then flick towards an action. It runs before the menu even draws.")
                if !model.axOK {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                        Text("Accessibility is still off, so the menu can't open yet.")
                            .font(.system(size: 12.5))
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 4)
                        Button("Allow…") { model.go(1) }
                    }
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.orange.opacity(0.12)))
                } else {
                    TipRow(symbol: "paintpalette", accent: accent, title: "Make it yours",
                           text: "Pick the colour, the size and each app's actions in Settings.")
                }
            }
            .frame(width: stageWidth)
            .padding(.top, 18)

            Button("Open Settings…") { SettingsWindowController.shared.show() }
                .buttonStyle(.plain)
                .foregroundStyle(accent)
                .font(.system(size: 13, weight: .medium))
                .padding(.top, 14)
            Spacer(minLength: 0)
        }
        .onAppear {
            if model.snapshot || !Prefs.animate { bloomed = true } else {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.6).delay(0.12)) { bloomed = true }
            }
        }
    }
}

private struct TipRow: View {
    let symbol: String
    let accent: Color
    let title: String
    let text: String
    var body: some View {
        HStack(spacing: 13) {
            Group {
                if symbol == "petal" { MenuBarGlyph(size: 17) } else { Image(systemName: symbol) }
            }
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(accent)
                .frame(width: 34, height: 34)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(accent.opacity(0.13)))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13, weight: .semibold))
                Text(text)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}

// A little picture of the right end of the menu bar, with HoldMenu's icon ringed and its menu open.
private struct MenuBarMock: View {
    let accent: Color
    var body: some View {
        VStack(alignment: .trailing, spacing: 6) {
            HStack(spacing: 15) {
                Spacer()
                MenuBarGlyph(size: 16)
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 22)
                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(accent))
                Image(systemName: "wifi")
                Image(systemName: "battery.75percent")
                Image(systemName: "switch.2")
                Text("9:41").font(.system(size: 12.5, weight: .medium)).monospacedDigit()
            }
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Color.primary.opacity(0.7))
            .padding(.horizontal, 14)
            .frame(height: 34)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.primary.opacity(0.07)))

            VStack(alignment: .leading, spacing: 0) {
                mockItem("Hold menu on", trailing: "", tick: true)
                mockItem("Settings…", trailing: "⌘ ,", tick: false, highlighted: true)
                mockItem("Welcome & how to use…", trailing: "", tick: false)
            }
            .padding(6)
            .frame(width: 236)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.regularMaterial))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.1), lineWidth: 1))
            .shadow(color: .black.opacity(0.16), radius: 12, y: 5)
            .padding(.trailing, 92)
        }
        .accessibilityElement()
        .accessibilityLabel("HoldMenu's icon in the menu bar, with Settings in its menu")
    }

    private func mockItem(_ title: String, trailing: String, tick: Bool, highlighted: Bool = false) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "checkmark")
                .font(.system(size: 9, weight: .bold))
                .opacity(tick ? 1 : 0)
            Text(title).font(.system(size: 12.5))
            Spacer(minLength: 8)
            Text(trailing).font(.system(size: 12)).opacity(highlighted ? 0.9 : 0.5)
        }
        .foregroundStyle(highlighted ? Color.white : Color.primary)
        .padding(.horizontal, 8)
        .frame(height: 24)
        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(highlighted ? accent : Color.clear))
    }
}

// The brand mark: eight petals in a ring, one picked.
struct PetalMark: View {
    var accent: Color
    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            ZStack {
                ForEach(0..<8) { i in
                    Ellipse()
                        .fill(i == 1 ? accent : Color.primary.opacity(0.85))
                        .frame(width: s * 0.19, height: s * 0.32)
                        .offset(y: -s * 0.26)
                        .rotationEffect(.degrees(Double(i) * 45))
                }
                Circle().fill(accent).frame(width: s * 0.15, height: s * 0.15)
            }
            .frame(width: s, height: s)
        }
    }
}

// MARK: - The real menu, on a stage (AppKit)

// A colourful backdrop, so the glass has something to bend and blur.
private func makeStageBackdrop(size: NSSize) -> NSView {
    let v = NSView(frame: NSRect(origin: .zero, size: size))
    v.wantsLayer = true
    let g = CAGradientLayer()
    g.frame = v.bounds
    g.colors = [Prefs.accent.withAlphaComponent(0.85).cgColor,
                NSColor.systemIndigo.withAlphaComponent(0.8).cgColor,
                NSColor.systemTeal.withAlphaComponent(0.75).cgColor]
    g.locations = [0, 0.55, 1]
    g.startPoint = CGPoint(x: 0, y: 1)
    g.endPoint = CGPoint(x: 1, y: 0)
    v.layer?.backgroundColor = NSColor(white: 0.12, alpha: 1).cgColor
    v.layer?.addSublayer(g)
    let w = size.width, h = size.height
    for (x, y, r, a) in [(0.14, 0.72, 58.0, 0.22), (0.86, 0.24, 76.0, 0.18), (0.70, 0.86, 30.0, 0.26), (0.30, 0.16, 22.0, 0.2)] {
        let blob = CALayer()
        blob.frame = CGRect(x: w * x - r, y: h * y - r, width: 2 * r, height: 2 * r)
        blob.cornerRadius = r
        blob.backgroundColor = NSColor.white.withAlphaComponent(a).cgColor
        g.addSublayer(blob)
    }
    return v
}

private func samePick(_ a: RingPick?, _ b: RingPick?) -> Bool {
    switch (a, b) {
    case (nil, nil): return true
    case let (.inner(x)?, .inner(y)?): return x == y
    case let (.outer(x)?, .outer(y)?): return x == y
    default: return false
    }
}

// One showing of the round menu inside a stage: the same views the live menu uses, with the same
// picking by direction and distance from its middle.
private final class StageMenu {
    static let bundleID = "com.apple.Safari"
    let container: NSView
    let view: RoundMenuDrawView
    let center: NSPoint
    private let actions: [MenuAction]
    private let outer: [MenuAction]
    private(set) var pick: RingPick?
    private var deadZone: CGFloat { 28 * Prefs.scale }

    var innerCount: Int { actions.count }
    var outerCount: Int { outer.count }

    init(center: NSPoint, in parent: NSView) {
        self.center = center
        actions = MenuConfigStore.shared.actions(for: Self.bundleID)
        outer = MenuConfigStore.shared.outerActions(forID: Self.bundleID)
        let d = RoundMenuDrawView.fullDiameter
        container = NSView(frame: NSRect(x: center.x - d / 2, y: center.y - d / 2, width: d, height: d))
        container.wantsLayer = true
        container.appearance = Prefs.appearance
        let icon = NSWorkspace.shared.urlForApplication(withBundleIdentifier: Self.bundleID)
            .map { NSWorkspace.shared.icon(forFile: $0.path) }
        if #available(macOS 26.0, *) {
            let glass = GlassMenuView(frame: container.bounds)
            glass.actions = actions
            glass.outer = outer
            glass.appName = "Safari"
            glass.appIcon = Prefs.showAppIcon ? icon : nil
            glass.build()
            view = glass
        } else {
            view = RoundMenuDrawView(frame: container.bounds)
            view.actions = actions
            view.outer = outer
            view.appName = "Safari"
        }
        container.addSubview(view)
        parent.addSubview(container)
    }

    // Fade in with a quick spring from slightly smaller, the icons opening like petals.
    func bloom() {
        guard Prefs.animate, let layer = container.layer else { return }
        container.alphaValue = 0
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.1
            container.animator().alphaValue = 1
        }
        let spring = CASpringAnimation(keyPath: "transform")
        spring.fromValue = scaledAboutCentre(0.82)
        spring.toValue = CATransform3DIdentity
        spring.mass = 0.6
        spring.stiffness = 320
        spring.damping = 18
        spring.duration = spring.settlingDuration
        layer.add(spring, forKey: "bloom")
        if #available(macOS 26.0, *) { (view as? GlassMenuView)?.bloomIcons() }
    }

    private func scaledAboutCentre(_ k: CGFloat) -> CATransform3D {
        let h = container.bounds.width / 2
        var t = CATransform3DMakeTranslation(h, h, 0)
        t = CATransform3DScale(t, k, k, 1)
        return CATransform3DTranslate(t, -h, -h, 0)
    }

    // Point at whatever lies towards p. True when the pick changed.
    @discardableResult func track(_ p: NSPoint) -> Bool {
        let dx = p.x - center.x, dy = p.y - center.y
        let d = hypot(dx, dy)
        let start = RoundMenuDrawView.outerRevealStart, reach = RoundMenuDrawView.outerReach
        view.outerReveal = outer.isEmpty ? 0 : max(0, min(1, (d - start) / max(1, reach - start)))
        let new = RoundMenuDrawView.pick(dx: dx, dy: dy, inner: actions.count, outer: outer.count, deadZone: deadZone)
        guard !samePick(new, pick) else { return false }
        pick = new
        switch new {
        case .inner(let i)?: view.outerHighlighted = nil; view.highlighted = i
        case .outer(let i)?: view.highlighted = nil; view.outerHighlighted = i
        case nil: view.highlighted = nil; view.outerHighlighted = nil
        }
        return true
    }

    var pickedName: String? {
        switch pick {
        case .inner(let i)?: return i < actions.count ? actions[i].name : nil
        case .outer(let i)?: return i < outer.count ? outer[i].name : nil
        case nil: return nil
        }
    }

    // Where a pick sits; `past` goes that much further out (a finger shown beside it, not on it).
    func point(for pick: RingPick, past: CGFloat = 0) -> NSPoint {
        let a: CGFloat, r: CGFloat
        switch pick {
        case .inner(let i):
            a = RoundMenuDrawView.angle(i, count: max(1, actions.count))
            r = RoundMenuDrawView.ringRadius
        case .outer(let i):
            a = RoundMenuDrawView.angle(i, count: max(1, outer.count))
            r = RoundMenuDrawView.outerRadius
        }
        return NSPoint(x: center.x + (r + past) * cos(a), y: center.y + (r + past) * sin(a))
    }

    // Let go: the pick pops, then the menu fades away.
    func dismiss() {
        let picked = pick != nil
        if picked, Prefs.animate, #available(macOS 26.0, *) { (view as? GlassMenuView)?.confirmPick() }
        let container = self.container
        DispatchQueue.main.asyncAfter(deadline: .now() + (picked && Prefs.animate ? 0.24 : 0)) {
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = Prefs.animate ? 0.18 : 0.01
                container.animator().alphaValue = 0
            }, completionHandler: { container.removeFromSuperview() })
        }
    }

    func remove() { container.removeFromSuperview() }
}

// The thin ring that fills while you hold (the live one is HoldRing, in its own panel).
private final class StageRing {
    private let layer = CALayer()
    private let size: CGFloat = 46

    func show(at p: NSPoint, in parent: CALayer, duration: TimeInterval) {
        hide()
        layer.sublayers?.forEach { $0.removeFromSuperlayer() }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.frame = CGRect(x: p.x - size / 2, y: p.y - size / 2, width: size, height: size)
        layer.opacity = 1
        CATransaction.commit()
        let r = size / 2 - 5
        let path = CGPath(ellipseIn: CGRect(x: size / 2 - r, y: size / 2 - r, width: 2 * r, height: 2 * r), transform: nil)
        let track = CAShapeLayer()
        track.path = path
        track.fillColor = nil
        track.strokeColor = NSColor(white: 1, alpha: 0.35).cgColor
        track.lineWidth = 3
        let arc = CAShapeLayer()
        arc.path = path
        arc.fillColor = nil
        arc.strokeColor = Prefs.accent.cgColor
        arc.lineWidth = 3
        arc.lineCap = .round
        arc.shadowColor = NSColor.black.cgColor
        arc.shadowOpacity = 0.25
        arc.shadowRadius = 3
        arc.shadowOffset = .zero
        // Start at the top and run clockwise.
        arc.frame = layer.bounds
        arc.transform = CATransform3DConcat(CATransform3DMakeScale(-1, 1, 1), CATransform3DMakeRotation(-.pi / 2, 0, 0, 1))
        let fill = CABasicAnimation(keyPath: "strokeEnd")
        fill.fromValue = 0
        fill.toValue = 1
        fill.duration = max(0.05, duration)
        fill.timingFunction = CAMediaTimingFunction(name: .easeIn)
        arc.add(fill, forKey: "fill")
        layer.addSublayer(track)
        layer.addSublayer(arc)
        parent.addSublayer(layer)
    }

    func hide() { layer.removeFromSuperlayer() }
}

// MARK: Demo (page 1)

// Plays the gesture on a loop with a pretend finger: press, the ring fills, the menu blooms, the
// finger slides to an action, lets go, and the pick pops.
private final class DemoStageView: NSView {
    var onPhase: ((DemoPhase) -> Void)?
    private let finger = CALayer()
    private let ring = StageRing()
    private var shown: StageMenu?
    private var slideTimer: Timer?
    private var generation = 0
    private var round = 0
    private var menuCenter: NSPoint { NSPoint(x: bounds.midX, y: bounds.midY) }
    private let fingerPast: CGFloat = 5     // the finger stops a touch past the icon; the pick shows through it

    init(size: NSSize) {
        super.init(frame: NSRect(origin: .zero, size: size))
        wantsLayer = true
        layer?.masksToBounds = true
        addSubview(makeStageBackdrop(size: size))
        finger.bounds = CGRect(x: 0, y: 0, width: 26, height: 26)
        finger.cornerRadius = 13
        finger.backgroundColor = NSColor.white.withAlphaComponent(0.3).cgColor
        finger.borderColor = NSColor.white.withAlphaComponent(0.95).cgColor
        finger.borderWidth = 2
        finger.shadowColor = NSColor.black.cgColor
        finger.shadowOpacity = 0.3
        finger.shadowRadius = 6
        finger.shadowOffset = CGSize(width: 0, height: -2)
        finger.opacity = 0
        finger.zPosition = 10
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override var mouseDownCanMoveWindow: Bool { true }

    // A still frame: the menu open, the finger on an action.
    func showStill() {
        stop()
        let m = StageMenu(center: menuCenter, in: self)
        shown = m
        let p = m.point(for: .inner(min(1, m.innerCount - 1)), past: fingerPast)
        m.track(p)
        placeFinger(at: p, opacity: 1)
        onPhase?(.slide)
    }

    func start() {
        stop()
        guard Prefs.animate else { showStill(); return }
        runRound()
    }

    func stop() {
        generation += 1
        slideTimer?.invalidate()
        slideTimer = nil
        ring.hide()
        shown?.remove()
        shown = nil
        finger.removeFromSuperlayer()
    }

    private func after(_ t: TimeInterval, _ work: @escaping () -> Void) {
        let g = generation
        DispatchQueue.main.asyncAfter(deadline: .now() + t) { [weak self] in
            guard let self = self, self.generation == g else { return }
            work()
        }
    }

    private func placeFinger(at p: NSPoint, opacity: Float? = nil) {
        if finger.superlayer == nil { layer?.addSublayer(finger) }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        finger.position = p
        if let o = opacity { finger.opacity = o }
        CATransaction.commit()
    }

    private func animateFinger(opacity: Float, scale: CGFloat, duration: CFTimeInterval) {
        CATransaction.begin()
        CATransaction.setAnimationDuration(duration)
        CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeOut))
        finger.opacity = opacity
        finger.transform = CATransform3DMakeScale(scale, scale, 1)
        CATransaction.commit()
    }

    // Which action each round goes for: mostly the inner ring, now and then the outer one.
    private func target(for m: StageMenu) -> RingPick {
        let inner = [1, 5, 3, 6, 2, 7].map { $0 % max(1, m.innerCount) }
        if m.outerCount > 0, round % 3 == 2 {
            // An outer bubble off to the side, so it stays inside the stage.
            let best = (0..<m.outerCount).max { a, b in
                abs(cos(RoundMenuDrawView.angle(a, count: m.outerCount))) < abs(cos(RoundMenuDrawView.angle(b, count: m.outerCount)))
            } ?? 0
            let side = (round / 3) % 2 == 0 ? best : (best + m.outerCount / 2) % m.outerCount
            return .outer(side)
        }
        return .inner(inner[round % inner.count])
    }

    private func runRound() {
        let c = menuCenter
        let hold = 0.7
        onPhase?(.rest)
        placeFinger(at: c, opacity: 0)
        finger.transform = CATransform3DMakeScale(1.35, 1.35, 1)
        CATransaction.flush()
        animateFinger(opacity: 1, scale: 1, duration: 0.3)

        after(0.55) { [weak self] in
            guard let self = self, let layer = self.layer else { return }
            self.onPhase?(.hold)
            self.animateFinger(opacity: 1, scale: 0.84, duration: 0.14)
            self.ring.show(at: c, in: layer, duration: hold)
        }
        after(0.55 + hold + 0.05) { [weak self] in
            guard let self = self else { return }
            self.ring.hide()
            let m = StageMenu(center: c, in: self)
            self.shown = m
            m.bloom()
        }
        after(0.55 + hold + 0.65) { [weak self] in
            guard let self = self, let m = self.shown else { return }
            self.onPhase?(.slide)
            let pick = self.target(for: m)
            let far: Bool = { if case .outer = pick { return true } else { return false } }()
            self.slide(from: c, to: m.point(for: pick, past: far ? 0 : self.fingerPast), duration: far ? 0.75 : 0.5) { [weak self] in
                self?.after(0.6) { [weak self] in self?.letGo() }
            }
        }
    }

    private func slide(from a: NSPoint, to b: NSPoint, duration: TimeInterval, then: @escaping () -> Void) {
        let t0 = CACurrentMediaTime()
        let g = generation
        let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] t in
            guard let self = self, self.generation == g else { t.invalidate(); return }
            let u = min(1, (CACurrentMediaTime() - t0) / duration)
            let e = CGFloat(u * u * (3 - 2 * u))
            let p = NSPoint(x: a.x + (b.x - a.x) * e, y: a.y + (b.y - a.y) * e)
            self.placeFinger(at: p)
            self.shown?.track(p)
            if u >= 1 {
                t.invalidate()
                then()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        slideTimer = timer
    }

    private func letGo() {
        onPhase?(.release)
        animateFinger(opacity: 0, scale: 1.3, duration: 0.25)
        shown?.dismiss()
        shown = nil
        round += 1
        after(1.15) { [weak self] in self?.runRound() }
    }
}

private struct DemoStage: NSViewRepresentable {
    let height: CGFloat
    let still: Bool
    let onPhase: (DemoPhase) -> Void

    func makeNSView(context: Context) -> DemoStageView {
        let v = DemoStageView(size: NSSize(width: stageWidth, height: height))
        v.onPhase = onPhase
        if still {
            v.showStill()
        } else {
            // After this view update, as the demo reports its phase back into SwiftUI state.
            DispatchQueue.main.async { [weak v] in
                guard let v = v, v.onPhase != nil else { return }
                v.start()
            }
        }
        return v
    }

    func updateNSView(_ v: DemoStageView, context: Context) { v.onPhase = onPhase }

    static func dismantleNSView(_ v: DemoStageView, coordinator: ()) {
        v.onPhase = nil
        v.stop()
    }
}

// MARK: Practice pad (page 3)

// A surface for a real go: press, hold still until the ring fills, slide, let go. The global hold
// ignores HoldMenu's own windows, so the pad follows the mouse itself. Nothing is ever run.
private final class PracticePadView: NSView {
    var onState: ((PadState) -> Void)?
    private let ring = StageRing()
    private var shown: StageMenu?
    private var holdTimer: Timer?
    private var down: NSPoint?
    private var gaveUp = false
    private let wobble: CGFloat = 9     // moving further than this before the menu opens = not a hold

    init(size: NSSize) {
        super.init(frame: NSRect(origin: .zero, size: size))
        wantsLayer = true
        layer?.masksToBounds = true
        addSubview(makeStageBackdrop(size: size))
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { super.hitTest(point) == nil ? nil : self }

    // A still frame for the snapshot: the menu open with the outer ring out.
    func showPose() {
        let m = StageMenu(center: NSPoint(x: bounds.midX, y: bounds.midY), in: self)
        shown = m
        m.track(m.point(for: .outer(min(2, max(0, m.outerCount - 1)))))
    }

    func reset() {
        holdTimer?.invalidate()
        holdTimer = nil
        ring.hide()
        shown?.remove()
        shown = nil
        down = nil
    }

    override func mouseDown(with event: NSEvent) {
        reset()
        gaveUp = false
        let p = convert(event.locationInWindow, from: nil)
        down = p
        let hold = MenuConfigStore.shared.holdSeconds
        if Prefs.holdRing, let layer = layer { ring.show(at: p, in: layer, duration: hold) }
        let t = Timer(timeInterval: hold, repeats: false) { [weak self] _ in self?.open() }
        RunLoop.main.add(t, forMode: .common)
        holdTimer = t
        onState?(.holding)
    }

    private func open() {
        guard let p = down, shown == nil else { return }
        ring.hide()
        // Keep the whole disc on the pad.
        let inset = RoundMenuDrawView.diameter / 2 + 10
        let c = NSPoint(x: min(max(p.x, inset), bounds.width - inset), y: min(max(p.y, inset), bounds.height - inset))
        let m = StageMenu(center: c, in: self)
        shown = m
        m.bloom()
        Prefs.tick(.generic)
        if let now = window?.mouseLocationOutsideOfEventStream { m.track(convert(now, from: nil)) }
        onState?(.open)
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start = down, !gaveUp else { return }
        let p = convert(event.locationInWindow, from: nil)
        if let m = shown {
            if m.track(p), m.pick != nil { Prefs.tick(.alignment) }
        } else if hypot(p.x - start.x, p.y - start.y) > wobble {
            gaveUp = true
            reset()
            onState?(.moved)
        }
    }

    override func mouseUp(with event: NSEvent) {
        guard !gaveUp, down != nil else { return }
        guard let m = shown else {
            reset()
            onState?(.tooShort)
            return
        }
        m.track(convert(event.locationInWindow, from: nil))
        if let name = m.pickedName, let pick = m.pick {
            Prefs.tick(.levelChange)
            if Prefs.animate { ripple(at: m.point(for: pick)) }
            onState?(.picked(name))
        } else {
            onState?(.cancelled)
        }
        m.dismiss()
        shown = nil
        down = nil
    }

    // A ring of the accent colour spreading out from the pick.
    private func ripple(at p: NSPoint) {
        guard let layer = layer else { return }
        let s: CGFloat = 44
        let r = CAShapeLayer()
        r.frame = CGRect(x: p.x - s / 2, y: p.y - s / 2, width: s, height: s)
        r.path = CGPath(ellipseIn: r.bounds, transform: nil)
        r.fillColor = nil
        r.strokeColor = NSColor.white.withAlphaComponent(0.9).cgColor
        r.lineWidth = 2.5
        r.opacity = 0
        layer.addSublayer(r)
        let grow = CABasicAnimation(keyPath: "transform.scale")
        grow.fromValue = 0.7
        grow.toValue = 3.4
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0.9
        fade.toValue = 0
        let group = CAAnimationGroup()
        group.animations = [grow, fade]
        group.duration = 0.6
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        r.add(group, forKey: "ripple")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) { r.removeFromSuperlayer() }
    }
}

private struct PracticePad: NSViewRepresentable {
    let height: CGFloat
    let pose: Bool
    let onState: (PadState) -> Void

    func makeNSView(context: Context) -> PracticePadView {
        let v = PracticePadView(size: NSSize(width: stageWidth, height: height))
        v.onState = onState
        if pose { v.showPose() }
        return v
    }

    func updateNSView(_ v: PracticePadView, context: Context) { v.onState = onState }

    static func dismantleNSView(_ v: PracticePadView, coordinator: ()) {
        v.onState = nil
        v.reset()
    }
}

// MARK: - Snapshots

// Dev helper (--welcome-snap <folder>): draws every page, dark and light, and saves a picture of
// each: page1.png … page4.png, plus -light versions and a few extra states.
enum WelcomeSnapshot {
    private struct Shot {
        let name: String
        let page: Int
        var light = false
        var granted: Bool? = nil
        var practised = false
    }

    static func run(into path: String) {
        var dir = URL(fileURLWithPath: path)
        if dir.pathExtension.lowercased() == "png" { dir = dir.deletingLastPathComponent() }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        var shots: [Shot] = []
        for light in [false, true] {
            let tail = light ? "-light" : ""
            shots.append(Shot(name: "page1\(tail)", page: 0, light: light))
            shots.append(Shot(name: "page2\(tail)", page: 1, light: light, granted: false))
            shots.append(Shot(name: "page2-allowed\(tail)", page: 1, light: light, granted: true))
            shots.append(Shot(name: "page3\(tail)", page: 2, light: light))
            shots.append(Shot(name: "page3-menu\(tail)", page: 2, light: light, practised: true))
            shots.append(Shot(name: "page4\(tail)", page: 3, light: light, granted: true))
            shots.append(Shot(name: "page4-not-allowed\(tail)", page: 3, light: light, granted: false))
        }
        take(shots, into: dir)
    }

    private static func take(_ shots: [Shot], into dir: URL) {
        guard let shot = shots.first else { exit(0) }
        let model = WelcomeModel(page: shot.page, snapshot: true, axOK: shot.granted)
        if shot.practised {
            model.practised = true
            model.pad = .open
        }
        let w = WelcomeWindow.make(model: model, close: {})
        w.appearance = NSAppearance(named: shot.light ? .aqua : .darkAqua)
        w.setFrameOrigin(NSPoint(x: 120, y: 120))
        w.orderFrontRegardless()
        w.makeKey()
        NSApp.activate(ignoringOtherApps: true)   // so buttons draw in their active colours
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            if let img = CGWindowListCreateImage(.null, .optionIncludingWindow, CGWindowID(w.windowNumber), [.boundsIgnoreFraming]) {
                try? NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])?
                    .write(to: dir.appendingPathComponent(shot.name + ".png"))
            }
            w.orderOut(nil)
            take(Array(shots.dropFirst()), into: dir)
        }
    }
}
