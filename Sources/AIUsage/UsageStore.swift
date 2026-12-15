import Foundation
import Observation
import os

private let log = Logger(subsystem: "com.roundrect.aiusage", category: "store")

@MainActor
@Observable
final class UsageStore {
    enum State: Equatable {
        case loading
        case loaded(ProviderSnapshot)
        case failed(String, last: ProviderSnapshot?)
        /// The vendor's tool isn't on this Mac: shown as one quiet line, never as a warning.
        case unavailable(String)
    }

    struct Entry: Identifiable {
        let provider: any UsageProvider
        var state: State = .loading
        var id: String { provider.id }

        /// The newest numbers this vendor has given, even if the latest fetch failed.
        var snapshot: ProviderSnapshot? {
            switch state {
            case .loaded(let s): s
            case .failed(_, let last): last
            case .loading, .unavailable: nil
            }
        }

        var isFailing: Bool { if case .failed = state { true } else { false } }
    }

    /// One vendor's part of the menu bar label.
    struct VendorHeadline: Identifiable, Sendable {
        var id: String
        var limit: LimitWindow?
        var failed: Bool
    }

    private(set) var entries: [Entry]
    private(set) var isRefreshing = false
    private var pollTask: Task<Void, Never>?
    private var clockTask: Task<Void, Never>?

    /// The time, a minute at a time, so "N HRS LEFT" in the menu bar counts down between fetches.
    private(set) var now = Date()

    static let pollInterval: Duration = .seconds(300)

    init(providers: [any UsageProvider]) {
        entries = providers.map { Entry(provider: $0) }
        startPolling()
        clockTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                self?.now = Date()
            }
        }
    }

    /// A store with fixed entries that never fetches: for drawing the docs screenshots.
    init(fixed: [Entry]) {
        entries = fixed
    }

    /// The menu bar figure: the most-used active limit across all providers.
    /// Its reset time drives the "1 DAY LEFT" caption.
    var headlineLimit: LimitWindow? {
        entries.compactMap { $0.snapshot?.headlineLimit }.max { $0.percent < $1.percent }
    }

    /// Each vendor that could be shown in the menu bar (not the ones whose tool isn't installed), in order.
    var vendorHeadlines: [VendorHeadline] {
        entries.compactMap { entry in
            if case .unavailable = entry.state { return nil }
            return VendorHeadline(id: entry.id, limit: entry.snapshot?.headlineLimit, failed: entry.isFailing)
        }
    }

    /// True when any vendor's last fetch failed: the menu bar shows an orange dot.
    var hasFailure: Bool {
        entries.contains(where: \.isFailing)
    }

    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        await withTaskGroup(of: (Int, Result<ProviderSnapshot, Error>).self) { group in
            for (index, entry) in entries.enumerated() {
                let provider = entry.provider
                group.addTask {
                    do { return (index, .success(try await provider.fetch())) }
                    catch { return (index, .failure(error)) }
                }
            }
            for await (index, result) in group {
                switch result {
                case .success(let snapshot):
                    log.info("\(self.entries[index].provider.id, privacy: .public): ok, headline \(snapshot.headlineLimit?.percent ?? -1, privacy: .public)%")
                    entries[index].state = .loaded(snapshot)
                case .failure(let error as ProviderError) where error.kind == .notInstalled:
                    log.info("\(self.entries[index].provider.id, privacy: .public): not installed")
                    entries[index].state = .unavailable(error.message)
                case .failure(let error):
                    log.error("\(self.entries[index].provider.id, privacy: .public): \(error.localizedDescription, privacy: .public)")
                    entries[index].state = .failed(error.localizedDescription, last: lastSnapshot(index))
                }
            }
        }
    }

    private func lastSnapshot(_ index: Int) -> ProviderSnapshot? {
        entries[index].snapshot
    }

    private func startPolling() {
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refresh()
                try? await Task.sleep(for: Self.pollInterval)
            }
        }
    }
}
