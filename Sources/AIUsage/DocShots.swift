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
            ("panel.png", AnyView(panelFrame(UsagePanel(store: UsageStore(fixed: [entry(.loaded(sample))]))))),
            ("panel-error.png", AnyView(panelFrame(UsagePanel(store: UsageStore(fixed: [
                entry(.failed("Claude Code login expired — run `claude` once to refresh it.", last: sample)),
            ]))))),
            ("menu-bar.png", AnyView(menuBars)),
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

    private static func entry(_ state: UsageStore.State) -> UsageStore.Entry {
        UsageStore.Entry(provider: ClaudeCodeProvider(), state: state)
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

    /// The menu bar item in a light and a dark menu bar.
    private static var menuBars: some View {
        VStack(spacing: 0) {
            menuBar(dark: false)
            menuBar(dark: true)
        }
    }

    private static func menuBar(dark: Bool) -> some View {
        HStack(spacing: 18) {
            Spacer()
            Image(systemName: "wifi")
            // The same template image the real status item shows, tinted like the menu bar tints it.
            Image(nsImage: MenuBarLabel.render(
                percent: 64, caption: MenuBarLabel.timeLeftCaption(until: weeklyReset, now: now)))
                .renderingMode(.template)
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
