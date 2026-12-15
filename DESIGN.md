# AI Usage — analysis & design

Menu bar app showing usage and limits for coding-agent vendors, in this order:
Claude Code → Google Antigravity (`agy`) → OpenAI Codex → Cursor (now **Grok Build**) → Grok Bot.

Status: research done 2026-12-04, every primary source probed live on this Mac
except Codex (its saved login had expired). A Claude Code adapter already exists
(`Sources/AIUsage/Providers/ClaudeCodeProvider.swift`); this doc changes its shape.

---

## 1. Two jobs: *monitor* limits and *measure* consumption

| | Monitor (limits) | Measure (consumption) |
|---|---|---|
| Question | "How close am I to being cut off, and when does it reset?" | "How many tokens / how much money did I burn, by day and model?" |
| Source | Vendor server (only the vendor knows the quota) | Local session logs written by the agent |
| Freshness | Poll every few minutes | Incremental file scan |
| Availability | All 5 vendors | Claude Code, Codex, Antigravity only — Cursor and Grok Bot meter purely server-side |

Monitoring is the menu bar's headline; measurement is the secondary
"Today / this week" panel. They have different sources and failure modes, so
they are separate parts of the model.

---

## 2. Findings per vendor

### 2.1 Claude Code — verified live ✅

- **Limits:** `GET https://api.anthropic.com/api/oauth/usage`
  - Headers: `Authorization: Bearer <token>`, `anthropic-beta: oauth-2025-04-20`
  - Token: Keychain item `Claude Code-credentials`, read with `/usr/bin/security`
    (already on the item's access list, so no prompt). JSON:
    `claudeAiOauth.{accessToken, expiresAt, subscriptionType, rateLimitTier}`
- **Response:** a generic `limits[]` list. Each entry has `kind`, `group`
  (session/weekly), `percent_precise`, `resets_at`, `scope.model.display_name`
  and `is_active`.
  - Older named windows (`five_hour`, `seven_day`, `seven_day_opus` …) are also present.
  - `extra_usage` / `spend` hold overage money (minor units plus exponent).
  - `seven_day_breakdown.rows` splits usage by surface (Claude Code / Chat / Cowork).
- **Measure:** `~/.claude/projects/**/*.jsonl`, the `type:"assistant"` records.
  - Fields: `message.model`, `message.usage.{input_tokens, output_tokens,
    cache_creation_input_tokens, cache_read_input_tokens}`, `timestamp`, `requestId`.
  - Deduplicate on `requestId`, because one response can be written more than once.
  - 5.6 GB, 824 files → scan incrementally (remember a byte offset per file).
  - `~/.claude/stats-cache.json` is stale (last updated Feb 2026); don't use it.
- **Risk:** the token expires roughly every 8 h, and Claude Code refreshes it.
  We must **never** refresh it ourselves: rotating the refresh token logs Claude Code out.

### 2.2 Google Antigravity — verified live ✅ (internal APIs, no official quota API)

| Rank | Source | Notes |
|---|---|---|
| 1 | `agy -p "/usage" --output-format json` (+ `/credits`) | Answered by the server: no agent turn, no quota used, ~1 s. agy handles its own sign-in. Set `AGY_CLI_DISABLE_AUTO_UPDATE=true`. |
| 2 | Local language server (Connect RPC on `127.0.0.1:<port>`, CSRF token from `ps`) | `RetrieveUserQuotaSummary`, `GetUserStatus`. Only while the IDE or agy is running. Not tested. |
| 3 | Cloud Code API direct (`v1internal:retrieveUserQuotaSummary`, `retrieveUserQuota`, `loadCodeAssist`) | Works, but needs Antigravity's client identity and a Google token that lasts about 1 h. Reusing Antigravity's OAuth client is reported to breach Google's ToS and risk suspension. **Don't.** |

- **Response shape:** `groups[] {name, buckets[] {id, window: "weekly"|"5h", remaining_fraction, reset_time}}`
  - **2026-12-15 (agy 1.5.30):** `reset_time` is **omitted** for a window that hasn't started; treat both that and
    epoch 1970 as "not started". Signed out, agy prints `Authentication required` on stderr, **opens Google's
    sign-in page with `open <url>` (found on PATH)** and waits; its JSON error only comes when it is killed. The app
    puts a no-op `open` first on agy's PATH, stops agy on that stderr line, and backs off 30 min.
  - There are two groups: **Gemini models** and **Claude + GPT models**,
    each with a weekly and a 5-hour bucket.
  - `reset_time` = Unix epoch (1970) means "window not started" → inactive.
  - Remaining → used: `percent = (1 - remaining_fraction) * 100`.
- **Credits:** `/credits` → `{remaining_credits, upgrade_uri}`.
- **Plan:** tier name only via `loadCodeAssist` (avoid) — leave nil, or parse it from `/usage` if the CLI starts reporting it.
- **Measure:** `~/.gemini/antigravity-cli/conversations/*.db`, table `gen_metadata`.
  - The rows are protobuf blobs. Field 2 = input, 5 = cache read, 9 = reasoning, 10 = output tokens.
  - The files are locked while in use: copy to a temp file before opening (read-only open fails with SQLite error 14).
- **Risk:** each `agy` launch may refresh *its own* token. That is normal agy behaviour, not something we do.

### 2.3 OpenAI Codex — source and auth verified, success body not verified ⚠️

- **Status on this Mac:** `~/.codex/auth.json` (ChatGPT login, plan `plus`)
  holds an access token that **expired on 2026-11-30**. The direct endpoint
  returned `401 token_expired`. The success response shape comes from Codex's
  source code and CodexBar's docs.

| Rank | Source | Notes |
|---|---|---|
| 1 | `codex -s read-only -a never app-server` JSON-RPC over stdio | Calls: `initialize` → `account/read` (plan) → `account/rateLimits/read`. **Codex refreshes its own token and writes `auth.json` itself**, so it is safe even when the token has expired. There is also `account/usage/read` for daily token buckets. |
| 2 | `GET https://chatgpt.com/backend-api/wham/usage` | Headers: `Authorization: Bearer tokens.access_token`, `ChatGPT-Account-Id: tokens.account_id`, `User-Agent: codex-cli`. Only while the token is valid (check the JWT `exp` first). |
| 3 | Last `token_count` event in `~/.codex/sessions/**/rollout-*.jsonl` | Offline. Has `rate_limits.{primary,secondary}.{used_percent, window_minutes, resets_at}`, `credits` and `plan_type`. Only as fresh as the last Codex turn. |

- **Windows:** primary = 5 h (300 min), secondary = weekly (10080 min). Values are percentages, not absolute counts.
  - `additional_rate_limits[]` can add named windows (e.g. 30-day).
  - `credits {has_credits, unlimited, balance}` covers credits that extend usage past the limits.
- **Measure:** `token_count.info.total_token_usage` is a **running total per session**.
  - Take the last value per session, or sum `last_token_usage`.
  - The model comes from `turn_context` events.
- **Data move:** the desktop app may now keep newer history in
  `~/.codex/thread_history_1.sqlite` (276 MB). The newest rollout file is from 2026-10-06.
  Needs a follow-up look.

### 2.4 Cursor → Grok Build — verified live ✅

- **Rename:** Cursor became **Grok Build** on 2026-11-30, after SpaceX
  acquired Anysphere (not "Grok Code"). The app bundle, `cursor.com` and its
  APIs are unchanged so far. Expect churn.
- **Token:** `~/Library/Application Support/Cursor/User/globalStorage/state.vscdb`
  (SQLite, `ItemTable`).
  - Key `cursorAuth/accessToken` is a JWT that lasts about 60 days; `sub` = `<provider>|user_…`.
  - `cursorAuth/stripeMembershipType` gives the plan.
  - Fallback: Keychain item `cursor-access-token` (the CLI's token; it reads without a prompt).
- **Primary — weekly unified pool:** `POST https://cursor.com/api/dashboard/get-sand-usage-status`
  - Headers: `Cookie: WorkosCursorSessionToken=<userId>%3A%3A<accessToken>`, `Origin: https://cursor.com`. Body `{}`.
  - Response: `usagePercent`, `nextResetTimestampUtc`, `currentPeriodStart`, `isUnified`, `cursorPlanName`, `grokPlanLabel`, `billingBrand`.
  - The same call also works as `POST https://api2.cursor.sh/aiserver.v1.DashboardService/GetSandUsageStatus` with a Bearer token.
- **Secondary — billing cycle (money):** `GET https://cursor.com/api/usage-summary` (same cookie)
  - Response fields:
    - `billingCycleStart` / `billingCycleEnd`
    - `individualUsage.plan.{used, limit, remaining, totalPercentUsed}` (in **cents**)
    - `individualUsage.onDemand.{enabled, used, limit}` and `teamUsage.*`
- **Plan:** `GET https://api2.cursor.sh/auth/full_stripe_profile` (Bearer) → `membershipType`, `isTeamMember` …
- **Measure:** none locally; metered on the server.
  - `GetGrokBotUsageBreakdown` (see 2.5) and `get-aggregated-usage-events` may give per-model or daily server-side usage. Not yet confirmed.
- **Risks:**
  - These are undocumented dashboard endpoints, and the Grok rebrand may move them.
  - On 401/403, show "open Grok Build to sign in". Never refresh.

### 2.5 Grok Bot — verified live ✅

- **What it is:** an Anysphere/Cursor-built Electron agent (bundle id `com.anysphere.sand`), sold under xAI's brand.
  - It runs on **Cursor's backend and Cursor accounts**, not the xAI API.
  - Usage comes from **one weekly pool shared by Grok Bot, Grok Build (Cursor) and the Grok apps**.
  - grok.com rate limits and xAI API keys are the wrong sources.
- **Primary:** `POST https://api2.cursor.sh/aiserver.v1.DashboardService/GetSandUsageStatus`
  - Headers: `Connect-Protocol-Version: 1`, `Authorization: Bearer <cursor token>`. Body `{}`.
  - This is the **same pool** as 2.4's primary, and returned the same value live (1.64%).
  - Team seats may need an `x-cursor-team-id` header.
- **Extra (same service, read from the app's code, not called):**
  - `GetCurrentPeriodUsage`: billing cycle and spend limits.
  - `GetGrokBotUsageBreakdown`: daily share by source and by bot, plus billed cents. This is how we'd separate "Grok Bot" from "Grok Build" within the shared pool.
- **Token:** Grok Bot's own tokens are encrypted with Electron safeStorage
  (`Grok Bot/sand-secrets.json`, key in the Keychain item `Grok Bot Safe Storage`, prompts).
  - On this Mac the Cursor IDE token is for the same account, so use that.
  - Fallback if no Cursor IDE: decrypt safeStorage (one Keychain prompt), or a user-supplied Cursor API key.
- **Offline fallback with no auth:**
  `~/Library/Application Support/Grok Bot/sand-client-persistence/` has a file whose
  base32 name decodes to `sand.client.slice.account.<id>.weekly-usage.cache`.
  - Plain JSON: `percentUsed`, `nextResetMs`, `grokPlanLabel`, `readAtMs`, `expiresAtMs`.
  - Only refreshed while the app runs; expires after 24 h.
- **Measure:** none locally.

### 2.6 Summary

| Vendor | Best limits source | Auth we touch | Windows | Money | Local tokens | Live-verified |
|---|---|---|---|---|---|---|
| Claude Code | OAuth usage API | Keychain token, read-only | session 5 h*, weekly, weekly-per-model | extra-usage $ | ✅ jsonl | ✅ |
| Antigravity | `agy /usage` CLI | none (agy owns it) | 5 h + weekly × {Gemini, 3rd-party} | credits | ✅ sqlite (protobuf) | ✅ |
| Codex | `codex app-server` RPC | none (codex owns it) | 5 h + weekly (+ extra) | credits | ✅ jsonl | ⚠️ (token expired) |
| Grok Build (Cursor) | sand usage status + usage-summary | IDE token, read-only | weekly pool + monthly billing cycle | plan $, on-demand $ | ❌ | ✅ |
| Grok Bot | sand usage status | IDE token, read-only | weekly pool (shared) | via billing cycle | ❌ | ✅ |

\* Claude's Max plan currently reports no 5-hour window (`five_hour: null`).

---

## 3. What the findings mean for the design

1. **Every vendor reports "percent of a window + reset time".**
   - Antigravity reports remaining instead of used; normalise to *used*.
   - Cursor adds a money-denominated billing cycle.
   - So the model's core is a **quota window**: `used`/`limit` in some unit, `percent`, a period (rolling/fixed), `resetsAt`, and an optional scope (model / model group / surface).
2. **Quota pools are separate from apps.** Grok Build and Grok Bot share one
   pool on one account. Claude also splits one pool across Claude Code, Chat
   and Cowork.
   - So: **Account** (who is billed) → **Pools** (what runs out) → **Surface shares** (which app used it).
   - Apps are just views onto an account.
   - Dedupe by `AccountKey`, so one HTTP call serves both Cursor adapters and the menu bar never counts the pool twice.
3. **Credentials belong to the vendor's tool.** Rules for every adapter:
   - **Never** refresh, rotate or write vendor credentials.
   - Prefer the vendor's own CLI or RPC (agy, codex app-server), which refreshes itself safely.
   - Read static tokens fresh on each poll, read-only.
   - On 401/403, show a "sign in with X" action. Never retry-loop.
4. **Every reading carries its source and age.** Codex's rollout files and
   Grok Bot's cache can be hours old, so the UI must show "as of 3 h ago"
   rather than present them as live.
5. **Measurement is local, incremental and optional.** Large logs plus three
   different formats (jsonl, jsonl running totals, protobuf-in-SQLite) call for a
   ledger with a per-file cursor. Cost is *estimated* from a price table and
   labelled as such.

---

## 4. Data model

```swift
// MARK: Identity

enum Vendor: String, Codable, CaseIterable {           // who bills you
    case anthropic, google, openai, anysphere           // Grok Build + Grok Bot = anysphere/cursor account
}

/// An app/CLI the user runs. Several surfaces can draw on one account.
enum Surface: String, Codable, CaseIterable {
    case claudeCode, antigravity, codex, grokBuild, grokBot
    var vendor: Vendor { ... }
}

/// Stable identity of a billed account, used to dedupe shared pools.
/// e.g. "anysphere:user_01ABC…", "anthropic:<accountUuid>", "openai:<chatgpt_account_id>"
struct AccountKey: Hashable, Codable { let vendor: Vendor; let id: String }

// MARK: Monitoring (server truth)

struct AccountSnapshot: Codable, Equatable {
    var account: AccountKey
    var plan: PlanInfo?                      // "Max 20x", "Ultra · Grok Bot Plan", "plus"
    var pools: [QuotaPool]                   // what can run out
    var money: [MoneyBalance]                // overage spend, credits, plan $ (zero or more)
    var surfaceShares: [SurfaceShare]        // who used the pool (Claude breakdown, Grok Bot breakdown)
    var provenance: Provenance               // where + when this came from
}

struct PlanInfo: Codable, Equatable { var name: String; var detail: String? }

/// One thing that can run out, e.g. "weekly · all models", "5h · Gemini models",
/// "billing cycle · included usage".
struct QuotaPool: Identifiable, Codable, Equatable {
    var id: String                           // stable within the account: "weekly_all", "gemini-5h"
    var label: String
    var scope: QuotaScope?                   // nil = whole account
    var period: QuotaPeriod
    var usedPercent: Double                  // 0…100+, normalised to *used*
    var used: Amount?                        // when absolute values are known (Cursor cents)
    var limit: Amount?
    var resetsAt: Date?
    var isActive: Bool                       // false = window not started / scope not applicable
    var severity: Severity { ... }           // derived: ok < 60 ≤ warn < 85 ≤ critical; ≥ 100 exhausted
}

enum QuotaScope: Codable, Equatable {
    case model(String)                       // "Fable", "gemini-3-pro"
    case modelGroup(String)                  // "Gemini models", "Claude + GPT models"
    case surface(Surface)
}

enum QuotaPeriod: Codable, Equatable {
    case rolling(seconds: Int)               // 5h = 18000, weekly = 604800
    case billingCycle(start: Date, end: Date)
    case unknown
}

struct Amount: Codable, Equatable {
    enum Unit: Codable, Equatable { case money(currency: String), credits, requests, tokens }
    var value: Double; var unit: Unit
}

struct MoneyBalance: Codable, Equatable {
    enum Kind: String, Codable { case overageSpend, prepaidCredits, planIncluded, onDemand }
    var kind: Kind
    var used: Amount?; var limit: Amount?; var remaining: Amount?
    var enabled: Bool
}

struct SurfaceShare: Codable, Equatable { var label: String; var surface: Surface?; var percent: Double }

struct Provenance: Codable, Equatable {
    enum Kind: String, Codable { case liveAPI, vendorCLI, localRPC, localCache, sessionLog }
    var kind: Kind
    var observedAt: Date                     // when the *vendor* produced it (cache/rollout age!)
    var fetchedAt: Date                      // when we read it
}

// MARK: Measurement (local truth)

/// One aggregated bucket of local consumption. Ledger rows, not raw events.
struct UsageBucket: Codable, Hashable {
    var surface: Surface
    var day: DateComponents                  // local calendar day
    var model: String
    var tokens: TokenCounts
    var requests: Int
}

struct TokenCounts: Codable, Hashable {
    var input = 0, output = 0, cacheRead = 0, cacheWrite = 0, reasoning = 0
}
// Estimated cost = TokenCounts × PriceTable[model]; always shown as "≈ $x (est.)".
```

**Status per surface (what the UI reads):**

```swift
struct SurfaceStatus {
    var surface: Surface
    var installed: Bool                      // adapter's detect() result
    var account: AccountKey?                 // resolves to a shared AccountSnapshot
    var state: State                         // .loading | .ok | .stale(reason) | .needsSignIn(hint) | .failed(msg)
}
```

- The menu bar headline is the highest `usedPercent` across **active pools of
  distinct accounts**, so the shared Cursor pool counts once.
- The panel lists surfaces in the user's order. Grok Bot under a shared account
  shows "shared with Grok Build" instead of repeating the bars.

---

## 5. Adapter architecture

```
UsageStore (@MainActor, @Observable)
 ├─ Scheduler: per-adapter cadence, backoff on error, refresh on wake / panel open
 ├─ AccountCache: AccountKey → AccountSnapshot (dedupes shared pools)
 ├─ SurfaceAdapter ×5 ──▶ [LimitSource] (ordered fallback chain)
 │                        └▶ [MeterSource] (optional)
 └─ UsageLedger (local SQLite/JSON in ~/Library/Application Support/AIUsage)
       per-file cursors + aggregated UsageBuckets
```

```swift
protocol SurfaceAdapter: Sendable {
    var surface: Surface { get }
    /// Cheap, offline: is the app/CLI installed and signed in at all?
    func detect() async -> Detection          // .absent | .present(accountHint: AccountKey?)
    /// Ordered sources; the store tries each until one succeeds, keeping the error list.
    var limitSources: [any LimitSource] { get }
    var meterSource: (any MeterSource)? { get }
}

protocol LimitSource: Sendable {
    var kind: Provenance.Kind { get }
    var minInterval: Duration { get }         // e.g. API 5 min, CLI 10 min, cache 1 min
    func fetch() async throws(SourceError) -> AccountSnapshot
}

protocol MeterSource: Sendable {
    /// Read new events since `cursor`; return buckets to merge + the new cursor.
    func scan(since cursor: MeterCursor) async throws -> (buckets: [UsageBucket], cursor: MeterCursor)
}

enum SourceError: Error {
    case notInstalled, notSignedIn(hint: String), authExpired(hint: String),
         rateLimited(retryAfter: Duration?), schemaChanged(String), transport(String)
}
```

**Shared infrastructure** (written once, used by every adapter):

| Helper | Used by |
|---|---|
| `KeychainReader`: `/usr/bin/security find-generic-password -w` (no prompt for CLI-written items) | Claude, Cursor fallback |
| `SQLiteSnapshotReader`: copy the db (+ `-wal`) to a temp dir, then open read-only | Cursor token, Antigravity meter, Codex thread history |
| `CommandRunner`: subprocess with timeout, env overrides, JSON decode, kill on timeout | Antigravity |
| `JSONRPCStdioClient`: long-lived child process, request ids, notifications | Codex app-server |
| `HTTPClient`: timeouts, status → `SourceError` mapping, never logs auth headers | Claude, Codex, Cursor, Grok Bot |
| `JWT.claims(_:)`: decode the payload only (exp, sub); no verification needed | Codex, Cursor |
| `JSONLTailer`: byte-offset cursor per file, handles truncation and rotation | Claude, Codex meters |

### Adapter specs

| Adapter | Limit sources (in order) | Account key | Meter |
|---|---|---|---|
| `ClaudeCodeAdapter` | ① OAuth usage API | `anthropic:<accountUuid>` from the Keychain JSON | JSONL tailer over `~/.claude/projects`, dedupe on `requestId` |
| `AntigravityAdapter` | ① `agy -p /usage` + `/credits` ② local language server RPC (if running) | `google:<id_token_email hash>` | Antigravity `conversations/*.db` `gen_metadata` protobuf |
| `CodexAdapter` | ① `codex app-server` `account/rateLimits/read` ② `wham/usage` if the JWT is unexpired ③ last rollout `token_count` (stale) | `openai:<chatgpt_account_id>` | rollout `token_count` (+ `thread_history` sqlite, TBD) |
| `GrokBuildAdapter` | ① `GetSandUsageStatus` (weekly pool) + `usage-summary` (billing cycle) | `anysphere:<userId>` from the JWT `sub` | — (server breakdown later) |
| `GrokBotAdapter` | ① `GetSandUsageStatus` via the Cursor token ② `weekly-usage.cache` file | same `anysphere:<userId>`, so it shares the snapshot | — |

The shared Cursor account works like this:
- Both Grok adapters resolve to the same `AccountKey`, and `AccountCache` coalesces simultaneous fetches.
- `GetGrokBotUsageBreakdown` (phase 2) fills `surfaceShares`, so the panel can say "Grok Bot 70% · Grok Build 30% of the pool".

### Polling policy

- Default every 5 min per account. Refresh immediately when the panel opens, if the data is older than 60 s.
- Refresh on wake from sleep.
- Exponential backoff on `transport` / `rateLimited` errors, up to 30 min.
- `notSignedIn` / `authExpired`: stop polling that account until the user clicks retry, or until the vendor's credential file or Keychain item changes.
- `CommandRunner` sources (agy) run no more than every 10 min, since each run spawns a process.

---

## 6. UI implications

- **Menu bar:** the highest active pool as a percentage, plus a severity colour.
  An optional setting shows the single most important pool per vendor instead.
- **Panel, one section per installed surface:**
  - Plan badge, and pool bars with reset countdowns.
  - Money line (overage, credits or on-demand).
  - Age line, e.g. "as of 3 h ago · from Codex session log".
  - Sign-in hint button when needed.
- **"Today" footer** from the ledger: tokens and estimated $ per surface.
- **Settings:** enable or disable surfaces, poll interval, headline mode, launch at login.

---

## 7. Risks and open questions

1. **Undocumented endpoints everywhere.** Only the Claude endpoint is
   first-party-ish, and even it is an OAuth beta.
   - Mitigation: tolerant decoding that ignores unknown fields.
   - `schemaChanged` errors surface clearly instead of showing zeros.
   - Each adapter has a fixture-based parser test built from the live responses captured during this research.
2. **Google ToS:** avoid the direct Cloud Code API using Antigravity's OAuth client. Stick to `agy` / the local language server.
3. **Cursor → Grok Build migration** may move `cursor.com` endpoints to a Grok domain. Keep the base URL configurable.
4. **Codex:** confirm the `app-server` response live once you've run `codex` and signed in again. Also decide whether the meter should read `thread_history_1.sqlite`.
5. **Team seats** (Cursor `x-cursor-team-id`): your account is `enterprise`/team-scoped. Confirm whether the bare call returns your personal or the team pool.
6. **Price table** for estimated cost needs upkeep. Ship it as an editable JSON resource.
7. **Distribution:** the app reads other apps' credentials, so it can't be sandboxed (no App Store). A Developer ID + notarised DMG is fine.

---

## 8. Implementation plan

1. **Refactor core** to this model:
   - `AccountSnapshot`, `QuotaPool`, `SurfaceAdapter`, the `LimitSource` chain, `Provenance`.
   - Shared helpers: KeychainReader, HTTPClient, CommandRunner, SQLiteSnapshotReader, JWT.
   - Port Claude Code onto it.
   - Add fixture tests from the captured responses.
2. **Antigravity** adapter (`agy /usage` + `/credits`).
3. **Codex** adapter (app-server RPC → wham → rollout fallback).
4. **Grok Build** adapter (sand status + usage-summary), plus the shared `AccountCache`.
5. **Grok Bot** adapter (shares the Grok Build account; cache-file fallback).
6. **Ledger / measurement:** Claude JSONL first, then Codex and Antigravity; the "Today" footer.
7. Settings, launch at login, notifications (e.g. 80% / 95% / reset).
