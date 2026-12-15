import SwiftUI

/// Providers in display order. Add new vendors here.
let allProviders: [any UsageProvider] = [
    ClaudeCodeProvider(),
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

    var body: some Scene {
        MenuBarExtra {
            UsagePanel(store: store)
        } label: {
            MenuBarLabel(percent: store.headlineLimit?.percent,
                         resetsAt: store.headlineLimit?.resetsAt,
                         showCaption: showTimeLeft,
                         warning: store.hasFailure,
                         now: store.now)
        }
        .menuBarExtraStyle(.window)
    }
}

enum Settings {
    /// Show "1 DAY LEFT" under the menu bar percentage.
    static let showTimeLeft = "showTimeLeft"
}
