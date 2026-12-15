import SwiftUI

struct UsagePanel: View {
    var store: UsageStore
    @AppStorage(Settings.showTimeLeft) private var showTimeLeft = true
    @AppStorage(Settings.menuBarStyle) private var style = Settings.defaultStyle
    @AppStorage(Settings.brandColours) private var brandColours = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(store.entries) { entry in
                ProviderSection(entry: entry)
                    .padding(14)
                Divider()
            }
            VStack(alignment: .leading, spacing: 6) {
                Picker("Menu bar shows", selection: $style) {
                    ForEach(MenuBarStyle.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.menu)
                .fixedSize()
                Toggle("Show time left in menu bar", isOn: $showTimeLeft)
                    .toggleStyle(.checkbox)
                Toggle("Vendor colours in menu bar", isOn: $brandColours)
                    .toggleStyle(.checkbox)
                    .disabled(style == .headline)
            }
            .font(.callout)
            .padding(.horizontal, 14)
            .padding(.top, 10)
            footer
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
        }
        .frame(width: 320)
    }

    private var footer: some View {
        HStack {
            Button {
                Task { await store.refresh() }
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .disabled(store.isRefreshing)
            if store.isRefreshing {
                ProgressView().controlSize(.small)
            }
            Spacer()
            Button("Quit") { NSApplication.shared.terminate(nil) }
                .keyboardShortcut("q")
        }
        .buttonStyle(.borderless)
        .font(.callout)
    }
}

private struct ProviderSection: View {
    var entry: UsageStore.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Label {
                    Text(entry.provider.displayName)
                } icon: {
                    if let mark = BrandIcon.image(for: entry.provider.id) {
                        Image(nsImage: mark).interpolation(.none).resizable().frame(width: 15, height: 15)
                    } else {
                        Image(systemName: entry.provider.symbol)
                    }
                }
                .font(.headline)
                Spacer()
                if let plan = snapshot?.plan {
                    Text(plan)
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(.quaternary, in: Capsule())
                }
            }

            switch entry.state {
            case .loading:
                ProgressView().controlSize(.small)
            case .loaded(let snapshot):
                SnapshotView(snapshot: snapshot)
            case .failed(let message, let last):
                Label(message, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
                if let last { SnapshotView(snapshot: last).opacity(0.6) }
            case .unavailable(let message):
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var snapshot: ProviderSnapshot? { entry.snapshot }
}

private struct SnapshotView: View {
    var snapshot: ProviderSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if snapshot.limits.isEmpty {
                Text("No active limits reported.").font(.caption).foregroundStyle(.secondary)
            }
            ForEach(snapshot.limits) { LimitRow(limit: $0) }

            if !snapshot.breakdown.isEmpty {
                Text(snapshot.breakdown
                        .map { "\($0.label) \(Int($0.percent))%" }
                        .joined(separator: " · "))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            if let credits = snapshot.credits {
                HStack {
                    Text("AI credits").foregroundStyle(.secondary)
                    Spacer()
                    Text(credits.remaining.formatted()).monospacedDigit()
                    if let url = credits.upgradeURL {
                        Link("Get more", destination: url)
                    }
                }
                .font(.caption)
            }

            if let spend = snapshot.spend {
                HStack {
                    Text("Extra usage").foregroundStyle(.secondary)
                    Spacer()
                    Text(spendText(spend)).monospacedDigit()
                }
                .font(.caption)
            }

            Text("Updated \(snapshot.fetchedAt, style: .relative) ago")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }

    private func spendText(_ spend: SpendInfo) -> String {
        let used = spend.used.formatted(.currency(code: spend.currency))
        guard spend.enabled else { return "off (\(used) used)" }
        if let limit = spend.limit {
            return "\(used) / \(limit.formatted(.currency(code: spend.currency)))"
        }
        return used
    }
}

private struct LimitRow: View {
    var limit: LimitWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(limit.label).font(.callout)
                Spacer()
                Text("\(Int(limit.percent.rounded()))%")
                    .font(.callout.weight(.semibold))
                    .monospacedDigit()
            }
            UsageBar(fraction: limit.percent / 100, color: tint)
            if limit.notStarted {
                Text("Not started: begins when you first use it")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else if let resetsAt = limit.resetsAt {
                TimelineView(.periodic(from: .now, by: 30)) { context in
                    let when = resetsAt.formatted(.dateTime.weekday(.abbreviated).hour().minute())
                    // A relative time in the past reads like one in the future ("2 days, 5 hr"), so say it.
                    Text(resetsAt > context.date
                         ? "Resets \(resetsAt, style: .relative) · \(when)"
                         : "Reset \(when) · waiting for new numbers")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .opacity(limit.isActive ? 1 : 0.55)
        .help(limit.detail ?? "")
    }

    private var tint: Color {
        switch limit.percent {
        case ..<60: .green
        case ..<85: .orange
        default: .red
        }
    }
}

/// A drawn bar rather than a native ProgressView: a native bar turns grey whenever its window is not active (the
/// panel often is not), which hides the green / orange / red the bar exists to show.
private struct UsageBar: View {
    var fraction: Double
    var color: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(.quaternary)
                Capsule().fill(color)
                    .frame(width: max(fraction > 0 ? 6 : 0, geo.size.width * min(max(fraction, 0), 1)))
            }
        }
        .frame(height: 6)
        .accessibilityElement()
        .accessibilityLabel("\(Int((fraction * 100).rounded())) percent used")
    }
}
