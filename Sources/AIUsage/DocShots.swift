import AppKit
import SwiftUI

/// `AIUsage --doc-shots DIR`: draw the manual's screenshots from the real views, with fixed sample data, into DIR
/// (manual/images). Offscreen, so it needs no Screen Recording permission, shows no one's real account, and gives
/// the same pictures every run. `make docs-shots` runs it.
@MainActor
enum DocShots {
    static func run(to dir: String) {
        _ = NSApplication.shared
        let out = URL(fileURLWithPath: dir, isDirectory: true)
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

        let shots: [(String, AnyView)] = [
            ("panel.png", AnyView(panelFrame(UsagePanel(store: UsageStore(fixed: [
                entry(.loaded(sample)), agyEntry(.loaded(agySample)),
            ]))))),
            ("panel-error.png", AnyView(panelFrame(UsagePanel(store: UsageStore(fixed: [
                entry(.failed("Claude Code login expired — run `claude` once to refresh it.", last: sample)),
                agyEntry(.loaded(agySample)),
            ]))))),
            ("menu-bar.png", AnyView(menuBars)),
            ("menu-bar-styles.png", AnyView(styleSheet)),
        ]
        for (name, view) in shots {
            let png = snapshot(view)
            try? png.write(to: out.appendingPathComponent(name))
            print("wrote \(name) (\(png.count / 1024) KB)")
        }
    }

    // MARK: - Sample data (a Max plan two days before its weekly reset)

    private static let now = Date()
    private static let weeklyReset = now.addingTimeInterval(2 * 86_400 + 5 * 3600)
    private static var sample: ProviderSnapshot {
        ProviderSnapshot(
            plan: "Max 5x",
            limits: [
                LimitWindow(id: "session", label: "5-hour session", percent: 23,
                            resetsAt: now.addingTimeInterval(3 * 3600 + 20 * 60)),
                LimitWindow(id: "weekly", label: "Weekly · all models", percent: 64,
                            resetsAt: weeklyReset),
                LimitWindow(id: "weekly-fable", label: "Weekly · Fable", percent: 12,
                            resetsAt: weeklyReset, isActive: false),
            ],
            spend: SpendInfo(used: 0, limit: 50, currency: "USD", enabled: false),
            breakdown: [
                BreakdownRow(id: "claude_code", label: "Claude Code", percent: 88),
                BreakdownRow(id: "chat", label: "Chats", percent: 12),
            ],
            fetchedAt: now.addingTimeInterval(-90)
        )
    }

    /// Antigravity two days into its week: Gemini in use, the Claude & GPT group not started.
    private static var agySample: ProviderSnapshot {
        let group = "Models within this group: Gemini models."
        return ProviderSnapshot(
            limits: [
                LimitWindow(id: "gemini-weekly", label: "Gemini · weekly", percent: 41,
                            resetsAt: now.addingTimeInterval(4 * 86_400 + 7 * 3600), detail: group),
                LimitWindow(id: "gemini-5h", label: "Gemini · 5-hour", percent: 12,
                            resetsAt: now.addingTimeInterval(2 * 3600 + 10 * 60), detail: group),
                LimitWindow(id: "3p-weekly", label: "Claude & GPT · weekly", percent: 0, resetsAt: nil, isActive: false),
                LimitWindow(id: "3p-5h", label: "Claude & GPT · 5-hour", percent: 0, resetsAt: nil, isActive: false),
            ],
            credits: Credits(remaining: 1240, upgradeURL: URL(string: "https://example.invalid/upgrade")),
            fetchedAt: now.addingTimeInterval(-90)
        )
    }

    private static func entry(_ state: UsageStore.State) -> UsageStore.Entry {
        UsageStore.Entry(provider: ClaudeCodeProvider(), state: state)
    }

    private static func agyEntry(_ state: UsageStore.State) -> UsageStore.Entry {
        UsageStore.Entry(provider: AntigravityProvider(), state: state)
    }

    private static func label(_ style: MenuBarStyle, colours: Bool = false, warning: Bool = false) -> LabelModel {
        let claude = sample.headlineLimit, agy = agySample.headlineLimit
        return LabelModel(
            style: style, headline: [claude, agy].compactMap { $0 }.max { $0.percent < $1.percent },
            vendors: [.init(id: "claude-code", limit: claude, failed: false),
                      .init(id: "antigravity", limit: agy, failed: warning)],
            showTimeLeft: true, brandColours: colours, warning: warning, now: now)
    }

    // MARK: - Frames

    /// The panel as it appears under the menu bar: rounded, on the window background, on a grey backdrop.
    private static func panelFrame<V: View>(_ panel: V) -> some View {
        panel
            .background(Color(nsColor: .windowBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.black.opacity(0.15)))
            .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
            .padding(24)
            .background(Color(white: 0.9))
    }

    /// The menu bar item, as it starts, in a light and a dark menu bar.
    private static var menuBars: some View {
        VStack(spacing: 0) {
            menuBar(label(Settings.defaultStyle), dark: false)
            menuBar(label(Settings.defaultStyle), dark: true)
        }
    }

    /// Every menu bar style, one colour and in vendor colours, light and dark.
    private static var styleSheet: some View {
        let rows: [(String, LabelModel)] = MenuBarStyle.allCases.flatMap { style -> [(String, LabelModel)] in
            style == .headline
                ? [(style.title, label(style))]
                : [(style.title, label(style)), ("\(style.title), vendor colours", label(style, colours: true))]
        } + [("Each vendor, Antigravity not updating", label(.icons, warning: true))]
        return VStack(alignment: .leading, spacing: 10) {
            ForEach(rows.indices, id: \.self) { i in
                VStack(alignment: .leading, spacing: 3) {
                    Text(rows[i].0).font(.system(size: 12, weight: .semibold)).foregroundStyle(.black)
                    HStack(spacing: 8) {
                        menuBar(rows[i].1, dark: false)
                        menuBar(rows[i].1, dark: true)
                    }
                }
            }
        }
        .padding(16)
        .background(Color.white)
    }

    private static func menuBar(_ model: LabelModel, dark: Bool) -> some View {
        // The same image the real status item shows: a template tinted like the menu bar tints it, or a
        // full-colour image drawn in the menu bar's ink.
        let image = MenuBarLabel.render(model, ink: dark ? .white : .black)
        return HStack(spacing: 18) {
            Spacer()
            Image(systemName: "wifi")
            Image(nsImage: image).renderingMode(image.isTemplate ? .template : .original)
            Text(now.formatted(.dateTime.weekday(.abbreviated).hour().minute()))
        }
        .font(.system(size: 13))
        .padding(.horizontal, 16)
        .frame(width: 360, height: 26)
        .background(dark ? Color(white: 0.16) : Color(white: 0.96))
        .environment(\.colorScheme, dark ? .dark : .light)
        .foregroundStyle(dark ? .white : .black)
    }

    // MARK: - Drawing

    private static func snapshot(_ view: some View) -> Data {
        let host = NSHostingView(rootView: view.fixedSize())
        host.appearance = NSAppearance(named: .aqua)
        host.frame = CGRect(origin: .zero, size: host.fittingSize)
        let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
        host.cacheDisplay(in: host.bounds, to: rep)
        return rep.representation(using: .png, properties: [:]) ?? Data()
    }
}
