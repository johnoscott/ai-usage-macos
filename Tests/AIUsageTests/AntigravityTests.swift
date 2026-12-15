import Foundation
import Testing
@testable import AIUsage

@Suite struct AntigravityParsing {
    @Test func limitsFromLiveShape() throws {
        let limits = try AntigravityProvider.parse(usage: Fixtures.agyUsage)
        #expect(limits.map(\.label) == ["Gemini · weekly", "Gemini · 5-hour", "Claude & GPT · weekly", "Claude & GPT · 5-hour"])
        #expect(limits.map(\.id) == ["gemini-weekly", "gemini-5h", "3p-weekly", "3p-5h"])
        let weekly = try #require(limits.first)
        #expect(abs(weekly.percent - 2.99) < 0.01)       // remaining 0.97006… → used ~3%
        #expect(weekly.isActive)
        #expect(weekly.resetsAt == (try Date("2026-12-21T06:07:39Z", strategy: .iso8601)))
        #expect(weekly.detail?.hasPrefix("Models within this group:") == true)
    }

    @Test func windowsNotStartedAreInactive() throws {
        let limits = try AntigravityProvider.parse(usage: Fixtures.agyUsage)
        let claudeGPT = limits.filter { $0.label.hasPrefix("Claude & GPT") }
        #expect(claudeGPT.count == 2)
        #expect(claudeGPT.allSatisfy { !$0.isActive && $0.notStarted && $0.percent == 0 })
    }

    @Test func epochResetMeansNotStarted() throws {
        let limit = try #require(try AntigravityProvider.parse(usage: Fixtures.agyUsageEpoch).first)
        #expect(limit.resetsAt == nil)
        #expect(limit.notStarted)
    }

    @Test func signedOutAnswerSaysSo() {
        #expect(throws: ProviderError.self) { try AntigravityProvider.parse(usage: Fixtures.agySignedOut) }
        do { _ = try AntigravityProvider.parse(usage: Fixtures.agySignedOut) } catch {
            #expect(error.localizedDescription.contains("signed out"))
        }
        #expect(AntigravityProvider.waitingForSignIn("Authentication required. Please visit the URL to log in:"))
    }

    @Test func missingGroupsIsAnError() {
        let changed = Data(#"{"status":"SUCCESS","command":{"name":"usage","data":{}}}"#.utf8)
        #expect(throws: ProviderError.self) { try AntigravityProvider.parse(usage: changed) }
    }

    @Test func unknownFieldsAreIgnored() throws {
        let extra = Data(#"{"status":"SUCCESS","new":1,"command":{"data":{"groups":[{"name":"Gemini Models","x":2,"buckets":[{"id":"g","window":"5h","remaining_fraction":0.25,"reset_time":"2026-12-15T02:44:54Z","y":3}]}]}}}"#.utf8)
        let limit = try #require(try AntigravityProvider.parse(usage: extra).first)
        #expect(limit.label == "Gemini · 5-hour")
        #expect(limit.percent == 75)
    }

    @Test func credits() {
        let credits = AntigravityProvider.parse(credits: Fixtures.agyCredits)
        #expect(credits?.remaining == 1240)
        #expect(credits?.upgradeURL?.host == "example.invalid")
        #expect(AntigravityProvider.parse(credits: Data("nonsense".utf8)) == nil)
    }

    @Test func labels() {
        #expect(AntigravityProvider.groupLabel("Gemini Models") == "Gemini")
        #expect(AntigravityProvider.groupLabel("Claude and GPT models") == "Claude & GPT")
        #expect(AntigravityProvider.groupLabel("Experimental") == "Experimental")
        #expect(AntigravityProvider.windowLabel("weekly") == "weekly")
        #expect(AntigravityProvider.windowLabel("5h") == "5-hour")
        #expect(AntigravityProvider.windowLabel("30d") == "30d")
    }

    @Test func bannerBeforeJSONIsSkipped() {
        let printed = Data("agy 1.5.30 update available\n".utf8) + Fixtures.agyCredits
        #expect(AntigravityProvider.jsonObject(in: printed) == Fixtures.agyCredits)
        #expect(AntigravityProvider.jsonObject(in: Data("{\"half\":".utf8)) == nil)
    }
}

@Suite struct CommandRunnerTests {
    @Test func timesOut() async {
        await #expect(throws: CommandRunner.Failure.timedOut) {
            _ = try await CommandRunner.run(URL(fileURLWithPath: "/bin/sleep"), arguments: ["5"], timeout: .milliseconds(500))
        }
    }

    @Test func stopsOnceFinished() async throws {
        let start = Date()
        let output = try await CommandRunner.run(
            URL(fileURLWithPath: "/bin/sh"), arguments: ["-c", "echo '{\"a\":1}'; sleep 5"], timeout: .seconds(10),
            finishedWhen: { out, _ in AntigravityProvider.jsonObject(in: out) != nil })
        #expect(output.stoppedEarly)
        #expect(Date().timeIntervalSince(start) < 3)
    }

    @Test func collectsOutput() async throws {
        let output = try await CommandRunner.run(URL(fileURLWithPath: "/bin/echo"), arguments: ["hello"], timeout: .seconds(5))
        #expect(output.status == 0)
        #expect(String(decoding: output.stdout, as: UTF8.self) == "hello\n")
    }
}

@MainActor @Suite struct StoreAcrossVendors {
    struct Stub: UsageProvider {
        var id: String
        var displayName: String { id }
        var symbol: String { "circle" }
        func fetch() async throws -> ProviderSnapshot { ProviderSnapshot() }
    }

    @Test func headlineIgnoresInactiveLimits() {
        let claude = ProviderSnapshot(limits: [LimitWindow(id: "w", label: "Weekly", percent: 35, resetsAt: .now)])
        let agy = ProviderSnapshot(limits: [
            LimitWindow(id: "g", label: "Gemini · weekly", percent: 3, resetsAt: .now),
            LimitWindow(id: "x", label: "Claude & GPT · weekly", percent: 90, resetsAt: nil, isActive: false),
        ])
        let store = UsageStore(fixed: [.init(provider: Stub(id: "claude-code"), state: .loaded(claude)),
                                       .init(provider: Stub(id: "antigravity"), state: .loaded(agy))])
        #expect(store.headlineLimit?.percent == 35)
        #expect(store.vendorHeadlines.map(\.limit?.percent) == [35, 3])
    }

    @Test func notInstalledIsQuiet() {
        let store = UsageStore(fixed: [
            .init(provider: Stub(id: "claude-code"), state: .loaded(ProviderSnapshot())),
            .init(provider: Stub(id: "antigravity"), state: .unavailable("agy not found")),
        ])
        #expect(!store.hasFailure)
        #expect(store.vendorHeadlines.map(\.id) == ["claude-code"])
    }

    @Test func timeLeftWording() {
        let now = Date()
        #expect(MenuBarLabel.timeLeftCaption(until: now.addingTimeInterval(3 * 86_400 + 60), now: now) == "3 DAYS LEFT")
        #expect(MenuBarLabel.timeLeft(until: now.addingTimeInterval(41 * 60), now: now) == "41 MIN")
        #expect(MenuBarLabel.timeLeftCaption(until: now.addingTimeInterval(-5), now: now) == "RESETTING")
    }
}
