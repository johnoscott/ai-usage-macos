import Foundation

/// Google Antigravity's limits, read by asking the `agy` command-line tool for its `/usage` and `/credits`.
///
/// Those two commands are answered by Antigravity's server without an agent turn, so they use no quota. agy keeps
/// and refreshes its own Google sign-in; this app never reads it, and never calls Google's internal APIs with
/// Antigravity's sign-in (doing so is reported to breach Google's terms).
struct AntigravityProvider: UsageProvider {
    let id = "antigravity"
    let displayName = "Antigravity"
    let symbol = "sparkles"

    static let timeout: Duration = .seconds(20)

    func fetch() async throws -> ProviderSnapshot {
        // Signed out, agy would ask for a browser sign-in each time: don't ask again for a while.
        if let since = await Self.signedOutGate.since(), Date().timeIntervalSince(since) < Self.signedOutBackoff {
            throw Self.signedOut
        }
        guard let agy = await Self.locator.find() else {
            throw ProviderError("Antigravity CLI (agy) not found in ~/.local/bin or on your PATH.", kind: .notInstalled)
        }
        async let usage = Self.ask(agy, "/usage")
        async let credits = try? Self.ask(agy, "/credits")

        var snapshot = ProviderSnapshot()
        do {
            snapshot.limits = try Self.parse(usage: try await usage)
        } catch let error as ProviderError where error.message == Self.signedOut.message {
            await Self.signedOutGate.mark()
            throw error
        }
        await Self.signedOutGate.clear()
        snapshot.credits = await credits.flatMap(Self.parse(credits:))
        return snapshot
    }

    // MARK: - Running agy

    /// How long to wait after a signed-out answer before running agy again.
    static let signedOutBackoff: TimeInterval = 30 * 60
    static let signedOutGate = SignedOutGate()

    actor SignedOutGate {
        private var at: Date?
        func since() -> Date? { at }
        func mark() { at = Date() }
        func clear() { at = nil }
    }

    /// A folder holding an `open` that does nothing, put first on agy's PATH. Signed out, agy opens Google's sign-in
    /// page with `open <url>`; this app must never do that behind the user's back (seen on 2026-12-15: two tabs).
    static let noBrowserFolder: URL? = {
        let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("com.roundrect.aiusage/agy-no-browser", isDirectory: true)
        let open = folder.appendingPathComponent("open")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data("#!/bin/sh\n# AI Usage: agy may not open a browser from here.\nexit 0\n".utf8).write(to: open)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: open.path)
            return folder
        } catch {
            return nil
        }
    }()

    private static func ask(_ agy: URL, _ command: String) async throws -> Data {
        guard let noBrowser = noBrowserFolder else {
            throw ProviderError("Couldn't prepare to run agy safely (no Caches folder).")
        }
        var env = ProcessInfo.processInfo.environment
        env["AGY_CLI_DISABLE_AUTO_UPDATE"] = "true"
        env["BROWSER"] = "/usr/bin/true"
        env["PATH"] = [noBrowser.path, agy.deletingLastPathComponent().path, env["PATH"] ?? "/usr/bin:/bin"]
            .joined(separator: ":")
        let output: CommandRunner.Output
        do {
            output = try await CommandRunner.run(
                agy, arguments: ["-p", command, "--output-format", "json", "--print-timeout", "15s"],
                environment: env, directory: FileManager.default.temporaryDirectory, timeout: timeout,
                finishedWhen: { out, err in
                    jsonObject(in: out) != nil || waitingForSignIn(String(decoding: err, as: UTF8.self))
                })
        } catch CommandRunner.Failure.timedOut {
            throw ProviderError("agy didn't answer within \(Int(timeout.components.seconds)) s.")
        } catch CommandRunner.Failure.couldNotStart(let reason) {
            await locator.forget()
            throw ProviderError("Couldn't run agy: \(reason)")
        }
        if waitingForSignIn(String(decoding: output.stderr, as: UTF8.self)) { throw signedOut }
        guard let json = jsonObject(in: output.stdout) else {
            if output.status != 0, looksSignedOut(String(decoding: output.stderr, as: UTF8.self)) {
                throw signedOut
            }
            throw ProviderError("Unexpected answer from agy \(command) — agy may have changed.")
        }
        return json
    }

    static let signedOut = ProviderError("Antigravity is signed out — run `agy` once to sign in.")

    /// agy, signed out, asks for a browser sign-in and waits for it.
    static func waitingForSignIn(_ stderr: String) -> Bool {
        stderr.localizedCaseInsensitiveContains("authentication required")
    }

    static func looksSignedOut(_ text: String) -> Bool {
        let t = text.lowercased()
        return t.contains("authentication") || t.contains("sign in") || t.contains("log in") || t.contains("login")
    }

    /// The first complete JSON object in what agy printed, skipping anything before it (a banner line).
    static func jsonObject(in data: Data) -> Data? {
        guard let start = data.firstIndex(of: UInt8(ascii: "{")),
              let end = data.lastIndex(of: UInt8(ascii: "}")), end > start else { return nil }
        let slice = Data(data[start...end])
        return (try? JSONSerialization.jsonObject(with: slice)) is [String: Any] ? slice : nil
    }

    // MARK: - Parsing

    /// `/usage` → one limit per bucket, in agy's order: "Gemini · weekly", "Claude & GPT · 5-hour", …
    static func parse(usage data: Data) throws -> [LimitWindow] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ProviderError("Unexpected answer from agy /usage — agy may have changed.")
        }
        if let status = root["status"] as? String, status != "SUCCESS" {
            let message = root["error"] as? String ?? ""
            if looksSignedOut(message) { throw signedOut }
            throw ProviderError("agy /usage returned \(status)\(message.isEmpty ? "" : ": \(message)").")
        }
        guard let groups = (root["command"] as? [String: Any])?["data"]
                .flatMap({ $0 as? [String: Any] })?["groups"] as? [[String: Any]] else {
            throw ProviderError("Unexpected answer from agy /usage — agy may have changed.")
        }
        return groups.flatMap { group -> [LimitWindow] in
            let name = groupLabel(group["name"] as? String ?? "Models")
            let detail = group["description"] as? String
            let buckets = group["buckets"] as? [[String: Any]] ?? []
            return buckets.enumerated().map { index, bucket in
                let remaining = (bucket["remaining_fraction"] as? NSNumber)?.doubleValue ?? 1
                let reset = resetDate(bucket["reset_time"])
                return LimitWindow(
                    id: bucket["id"] as? String ?? "\(name)-\(index)",
                    label: "\(name) · \(windowLabel(bucket["window"] as? String))",
                    percent: min(max((1 - remaining) * 100, 0), 100),
                    resetsAt: reset,
                    isActive: reset != nil,
                    detail: detail
                )
            }
        }
    }

    /// `/credits` → remaining AI credits and where to get more.
    static func parse(credits data: Data) -> Credits? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let payload = (root["command"] as? [String: Any])?["data"] as? [String: Any],
              let remaining = (payload["remaining_credits"] as? NSNumber)?.doubleValue else { return nil }
        return Credits(remaining: remaining, upgradeURL: (payload["upgrade_uri"] as? String).flatMap(URL.init(string:)))
    }

    /// "Gemini Models" → "Gemini", "Claude and GPT models" → "Claude & GPT".
    static func groupLabel(_ name: String) -> String {
        var label = name
        if label.lowercased().hasSuffix(" models") { label = String(label.dropLast(" models".count)) }
        return label.replacingOccurrences(of: " and ", with: " & ")
    }

    static func windowLabel(_ window: String?) -> String {
        switch window {
        case "weekly": "weekly"
        case "5h": "5-hour"
        case let other?: other
        case nil: "limit"
        }
    }

    /// A window that hasn't started has no reset time (agy 1.5) or the Unix epoch (earlier builds).
    static func resetDate(_ value: Any?) -> Date? {
        guard let text = value as? String else { return nil }
        let date = (try? Date(text, strategy: .iso8601))
            ?? ISO8601DateFormatter.fractional.date(from: text)
        guard let date, date > Date(timeIntervalSince1970: 946_684_800) else { return nil }   // after 2000-01-01
        return date
    }

    // MARK: - Finding agy

    static let locator = Locator()

    /// A menu bar app doesn't get the shell's PATH, so look in the usual places first, then ask a login shell.
    actor Locator {
        private var found: URL?

        func find() async -> URL? {
            if let found { return found }
            let home = FileManager.default.homeDirectoryForCurrentUser.path
            let candidates = ["\(home)/.local/bin/agy", "/opt/homebrew/bin/agy", "/usr/local/bin/agy"]
            if let path = candidates.first(where: FileManager.default.isExecutableFile(atPath:)) {
                found = URL(fileURLWithPath: path)
            } else if let shell = try? await CommandRunner.run(
                URL(fileURLWithPath: "/bin/zsh"), arguments: ["-lc", "command -v agy"], timeout: .seconds(3)) {
                let path = String(decoding: shell.stdout, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
                if path.hasPrefix("/"), FileManager.default.isExecutableFile(atPath: path) {
                    found = URL(fileURLWithPath: path)
                }
            }
            return found
        }

        func forget() { found = nil }
    }
}

private extension ISO8601DateFormatter {
    nonisolated(unsafe) static let fractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
}
