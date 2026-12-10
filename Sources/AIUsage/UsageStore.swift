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
    }

    struct Entry: Identifiable {
        let provider: any UsageProvider
        var state: State = .loading
        var id: String { provider.id }
    }

    private(set) var entries: [Entry]
    private(set) var isRefreshing = false
    private var pollTask: Task<Void, Never>?

    static let pollInterval: Duration = .seconds(300)

    init(providers: [any UsageProvider]) {
        entries = providers.map { Entry(provider: $0) }
        startPolling()
    }

    /// A store with fixed entries that never fetches: for drawing the docs screenshots.
    init(fixed: [Entry]) {
        entries = fixed
    }

    /// The menu bar figure: the highest active usage across all providers.
    var headlinePercent: Double? {
        entries.compactMap { entry -> Double? in
            switch entry.state {
            case .loaded(let snapshot): snapshot.headlinePercent
            case .failed(_, let last): last?.headlinePercent
            case .loading: nil
            }
        }.max()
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
                    log.info("\(self.entries[index].provider.id, privacy: .public): ok, headline \(snapshot.headlinePercent ?? -1, privacy: .public)%")
                    entries[index].state = .loaded(snapshot)
                case .failure(let error):
                    log.error("\(self.entries[index].provider.id, privacy: .public): \(error.localizedDescription, privacy: .public)")
                    entries[index].state = .failed(error.localizedDescription, last: lastSnapshot(index))
                }
            }
        }
    }

    private func lastSnapshot(_ index: Int) -> ProviderSnapshot? {
        switch entries[index].state {
        case .loaded(let snapshot): snapshot
        case .failed(_, let last): last
        case .loading: nil
        }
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
