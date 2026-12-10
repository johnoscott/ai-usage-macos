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
        if args.contains("--print") {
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

    var body: some Scene {
        MenuBarExtra {
            UsagePanel(store: store)
        } label: {
            MenuBarLabel(percent: store.headlinePercent)
        }
        .menuBarExtraStyle(.window)
    }
}

struct MenuBarLabel: View {
    var percent: Double?

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "gauge.with.dots.needle.33percent")
            Text(percent.map { "\(Int($0.rounded()))%" } ?? "–")
                .monospacedDigit()
        }
    }
}
