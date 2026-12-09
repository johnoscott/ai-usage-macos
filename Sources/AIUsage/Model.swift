import Foundation

/// One rate-limit window or quota, e.g. "Weekly · all models" at 59%.
struct LimitWindow: Identifiable, Sendable, Equatable {
    var id: String
    var label: String
    /// 0...100
    var percent: Double
    var resetsAt: Date?
    var isActive: Bool = true
}

/// Pay-as-you-go / overage spend, when the vendor reports it.
struct SpendInfo: Sendable, Equatable {
    var used: Double
    var limit: Double?
    var currency: String
    var enabled: Bool
}

/// A labelled share of usage, e.g. "Claude Code 100%".
struct BreakdownRow: Identifiable, Sendable, Equatable {
    var id: String
    var label: String
    var percent: Double
}

struct ProviderSnapshot: Sendable, Equatable {
    var plan: String?
    var limits: [LimitWindow] = []
    var spend: SpendInfo?
    var breakdown: [BreakdownRow] = []
    var fetchedAt: Date = .now

    /// The limit shown in the menu bar: the most-used active window.
    var headlineLimit: LimitWindow? {
        limits.filter(\.isActive).max { $0.percent < $1.percent }
    }
}

/// A vendor whose usage we can read. Each provider owns its auth discovery.
protocol UsageProvider: Sendable {
    var id: String { get }
    var displayName: String { get }
    /// SF Symbol shown next to the provider's name.
    var symbol: String { get }
    func fetch() async throws -> ProviderSnapshot
}

/// Errors carry a user-facing hint for how to fix them.
struct ProviderError: LocalizedError, Sendable {
    var message: String
    var errorDescription: String? { message }
    init(_ message: String) { self.message = message }
}
