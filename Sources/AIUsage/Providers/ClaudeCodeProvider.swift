import Foundation

/// Claude Code plan limits, read from Anthropic's OAuth usage endpoint using
/// the OAuth login Claude Code already keeps in the login Keychain.
///
/// The token is read via `/usr/bin/security` because Claude Code writes the
/// item with that tool, so it is already on the item's ACL — no Keychain prompt.
/// We never refresh the token ourselves: refreshing rotates the refresh token
/// and would silently log Claude Code out.
struct ClaudeCodeProvider: UsageProvider {
    let id = "claude-code"
    let displayName = "Claude Code"
    let symbol = "asterisk"

    private static let keychainService = "Claude Code-credentials"
    private static let usageURL = URL(string: "https://api.anthropic.com/api/oauth/usage")!

    func fetch() async throws -> ProviderSnapshot {
        let creds = try Self.readCredentials()
        if let expiresAt = creds.expiresAt, expiresAt < .now {
            throw ProviderError("Claude Code login expired — run `claude` once to refresh it.")
        }

        var request = URLRequest(url: Self.usageURL, timeoutInterval: 20)
        request.setValue("Bearer \(creds.accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("ai-usage-macos", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        switch status {
        case 200: break
        case 401, 403:
            throw ProviderError("Claude Code login rejected (HTTP \(status)) — run `claude` to sign in again.")
        default:
            throw ProviderError("Anthropic usage endpoint returned HTTP \(status).")
        }

        var snapshot = try Self.parse(data)
        snapshot.plan = Self.planName(creds.subscriptionType, tier: creds.rateLimitTier)
        return snapshot
    }

    // MARK: - Credentials

    struct Credentials {
        var accessToken: String
        var expiresAt: Date?
        var subscriptionType: String?
        var rateLimitTier: String?
    }

    /// There can be more than one `Claude Code-credentials` item: current Claude Code keeps its login under
    /// the macOS user name, and an older or signed-out item (account `unknown`) can sit beside it with its
    /// tokens blanked. A lookup by service alone returns whichever comes first, so ask for the user's own
    /// item first, then any, and take the first that holds a token.
    static func readCredentials() throws -> Credentials {
        var found = false
        for account in [NSUserName(), nil] {
            guard let data = try keychainItem(account: account) else { continue }
            found = true
            if let creds = parse(credentials: data) { return creds }
        }
        throw found
            ? ProviderError("Claude Code Keychain entry has no OAuth token (API-key logins have no plan limits).")
            : ProviderError("No Claude Code login in the Keychain — sign in with `claude` first.")
    }

    private static func keychainItem(account: String?) throws -> Data? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/security")
        process.arguments = ["find-generic-password", "-s", keychainService]
            + (account.map { ["-a", $0] } ?? []) + ["-w"]
        let out = Pipe()
        process.standardOutput = out
        process.standardError = Pipe()
        do { try process.run() } catch {
            throw ProviderError("Couldn't run /usr/bin/security: \(error.localizedDescription)")
        }
        let data = out.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return process.terminationStatus == 0 ? data : nil
    }

    private static func parse(credentials data: Data) -> Credentials? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let oauth = root["claudeAiOauth"] as? [String: Any],
              let token = oauth["accessToken"] as? String, !token.isEmpty
        else { return nil }
        let expiresAt = (oauth["expiresAt"] as? NSNumber).map {
            Date(timeIntervalSince1970: $0.doubleValue / 1000)
        }
        return Credentials(
            accessToken: token,
            expiresAt: expiresAt,
            subscriptionType: oauth["subscriptionType"] as? String,
            rateLimitTier: oauth["rateLimitTier"] as? String
        )
    }

    static func planName(_ subscription: String?, tier: String?) -> String? {
        guard let subscription else { return nil }
        var name = subscription.capitalized
        // e.g. "default_claude_max_20x" -> "Max 20x"
        if let tier, let multiplier = tier.split(separator: "_").last, multiplier.hasSuffix("x") {
            name += " \(multiplier)"
        }
        return name
    }

    // MARK: - Parsing

    static func parse(_ data: Data) throws -> ProviderSnapshot {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ProviderError("Unexpected response from Anthropic usage endpoint.")
        }
        var snapshot = ProviderSnapshot()

        if let limits = json["limits"] as? [[String: Any]], !limits.isEmpty {
            snapshot.limits = limits.enumerated().compactMap { index, item in
                guard let percent = number(item["percent_precise"]) ?? number(item["percent"]) else { return nil }
                let kind = item["kind"] as? String ?? "limit"
                let active = item["is_active"] as? Bool ?? true
                // Scoped limits that don't currently apply are noise.
                if !active && percent == 0 { return nil }
                return LimitWindow(
                    id: "\(kind)-\(index)",
                    label: limitLabel(kind: kind, group: item["group"] as? String, scope: item["scope"]),
                    percent: percent,
                    resetsAt: date(item["resets_at"]),
                    isActive: active
                )
            }
        } else {
            // Older shape: named windows at the top level.
            let windows: [(String, String)] = [
                ("five_hour", "5-hour session"),
                ("seven_day", "Weekly · all models"),
                ("seven_day_opus", "Weekly · Opus"),
                ("seven_day_sonnet", "Weekly · Sonnet"),
            ]
            for (key, label) in windows {
                guard let window = json[key] as? [String: Any],
                      let percent = number(window["utilization"]) else { continue }
                snapshot.limits.append(LimitWindow(id: key, label: label, percent: percent,
                                                   resetsAt: date(window["resets_at"])))
            }
        }

        if let extra = json["extra_usage"] as? [String: Any] {
            let places = (extra["decimal_places"] as? Int) ?? 2
            let scale = pow(10, Double(places))
            snapshot.spend = SpendInfo(
                used: (number(extra["used_credits"]) ?? 0) / scale,
                limit: number(extra["monthly_limit"]).map { $0 / scale },
                currency: extra["currency"] as? String ?? "USD",
                enabled: extra["is_enabled"] as? Bool ?? false
            )
        }

        if let breakdown = json["seven_day_breakdown"] as? [String: Any],
           let rows = breakdown["rows"] as? [[String: Any]] {
            snapshot.breakdown = rows.compactMap { row in
                guard let percent = number(row["percent"]), percent > 0 else { return nil }
                return BreakdownRow(id: row["key"] as? String ?? UUID().uuidString,
                                    label: row["display_name"] as? String ?? "Other",
                                    percent: percent)
            }
        }
        return snapshot
    }

    private static func limitLabel(kind: String, group: String?, scope: Any?) -> String {
        let base: String
        switch group ?? kind {
        case "weekly": base = "Weekly"
        case "session", "five_hour": base = "5-hour session"
        case "daily": base = "Daily"
        case "monthly": base = "Monthly"
        default: base = (group ?? kind).replacingOccurrences(of: "_", with: " ").capitalized
        }
        if let scope = scope as? [String: Any] {
            if let model = scope["model"] as? [String: Any], let name = model["display_name"] as? String {
                return "\(base) · \(name)"
            }
            if let surface = scope["surface"] as? [String: Any], let name = surface["display_name"] as? String {
                return "\(base) · \(name)"
            }
        }
        return kind.hasSuffix("_all") ? "\(base) · all models" : base
    }

    private static func number(_ value: Any?) -> Double? {
        (value as? NSNumber)?.doubleValue
    }

    private static func date(_ value: Any?) -> Date? {
        guard let string = value as? String else { return nil }
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return fractional.date(from: string) ?? ISO8601DateFormatter().date(from: string)
    }
}
