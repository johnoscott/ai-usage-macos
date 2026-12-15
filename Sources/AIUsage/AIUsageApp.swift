import SwiftUI

/// Providers in display order. Add new vendors here.
let allProviders: [any UsageProvider] = [
    ClaudeCodeProvider(),
    AntigravityProvider(),
]

// Synchronous entry point on purpose: an `async` main keeps the main queue
// busy, so @MainActor work (the store's refresh) would never get scheduled.
@main
enum Entry {
    static func main() {
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--doc-shots"), i + 1 < args.count {
            MainActor.assumeIsolated { DocShots.run(to: args[i + 1]) }
            exit(0)
        }
        if let i = CommandLine.arguments.firstIndex(of: "--render-label"), i + 1 < CommandLine.arguments.count {
            // Debug: draw sample menu bar labels to a PNG (black on white) to check layout.
            MainActor.assumeIsolated { DebugPrint.renderLabels(to: CommandLine.arguments[i + 1]) }
            exit(0)
        }
        if CommandLine.arguments.contains("--print") {
            Task {
                await DebugPrint.run(allProviders)
                exit(0)
            }
            dispatchMain()
        } else {
            AIUsageApp.main()
        }
    }
}

struct AIUsageApp: App {
    @State private var store = UsageStore(providers: allProviders)
    @AppStorage(Settings.showTimeLeft) private var showTimeLeft = true
    @AppStorage(Settings.menuBarStyle) private var style = Settings.defaultStyle
    @AppStorage(Settings.brandColours) private var brandColours = false

    var body: some Scene {
        MenuBarExtra {
            UsagePanel(store: store)
        } label: {
            MenuBarLabel(model: LabelModel(
                style: style, headline: store.headlineLimit, vendors: store.vendorHeadlines,
                showTimeLeft: showTimeLeft, brandColours: brandColours,
                warning: store.hasFailure, now: store.now))
        }
        .menuBarExtraStyle(.window)
    }
}

enum Settings {
    /// Show "1 DAY LEFT" under the menu bar percentage.
    static let showTimeLeft = "showTimeLeft"
    /// How the menu bar shows the vendors: a `MenuBarStyle` raw value.
    static let menuBarStyle = "menuBarStyle"
    /// Vendor marks and bars in their own colours in the menu bar.
    static let brandColours = "brandColours"
    /// Each vendor's mark in the menu bar's own colour (mockup option C).
    static let defaultStyle = MenuBarStyle.icons
}
