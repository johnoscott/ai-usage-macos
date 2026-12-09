import Foundation

/// `AIUsage --print`: fetch every provider once and print the result, no UI.
enum DebugPrint {
    static func run(_ providers: [any UsageProvider]) async {
        for provider in providers {
            print("== \(provider.displayName)")
            do {
                let s = try await provider.fetch()
                print("  plan: \(s.plan ?? "-")")
                for l in s.limits {
                    let reset = l.resetsAt.map { " resets \($0.formatted(.iso8601))" } ?? ""
                    print("  \(l.label): \(String(format: "%.1f", l.percent))%\(l.isActive ? "" : " (inactive)")\(reset)")
                }
                if let sp = s.spend {
                    print("  extra usage: \(sp.used) / \(sp.limit.map { "\($0)" } ?? "-") \(sp.currency) enabled=\(sp.enabled)")
                }
                for b in s.breakdown { print("  share: \(b.label) \(b.percent)%") }
            } catch {
                print("  error: \(error.localizedDescription)")
            }
        }
    }
}
