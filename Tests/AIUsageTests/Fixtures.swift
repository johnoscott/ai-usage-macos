import Foundation

/// Fixtures copied from live answers on 2026-12-15 (agy 1.5.30), with nothing personal in them: agy's /usage holds
/// only model groups and limits. The epoch variant is the shape DESIGN.md recorded from an earlier agy build.
enum Fixtures {
    static let agyUsage = Data(##"{"conversation_id":"","status":"SUCCESS","response":"","duration_seconds":0,"num_turns":0,"usage":{"input_tokens":0,"output_tokens":0,"thinking_tokens":0,"cache_read_tokens":0,"total_tokens":0},"command":{"name":"usage","data":{"description":"Within each group, models share a weekly limit and a 5-hour limit. Quota is consumed proportionally to the cost of the tokens. Thus, limits will last longer with shorter tasks or using more cost-effective models. The 5-hour limit smooths out aggregate demand to fairly distribute global capacity across all users, while your weekly limit is tied directly to your individual tier.","groups":[{"name":"Gemini Models","description":"Models within this group: Gemini 4 Neon, Gemini 4 Carbon, Gemini 4 Hydrogen, Orchestrator (Neon), Orchestrator (Carbon), Orchestrator (Argon)","buckets":[{"id":"gemini-weekly","name":"Weekly Limit Remaining","description":"You have used some of your weekly limit, it will fully refresh in 6 days, 4 hours.","window":"weekly","remaining_fraction":0.9700686931610107,"reset_time":"2026-12-21T06:07:39Z"},{"id":"gemini-5h","name":"Five Hour Limit Remaining","description":"You have used some of your 5-hour limit, it will fully refresh in 43 minutes.","window":"5h","remaining_fraction":0.916263997554779,"reset_time":"2026-12-15T02:44:54Z"}]},{"name":"Claude and GPT models","description":"Models within this group: Claude Opus 5.5, Claude Sonnet 5.5","buckets":[{"id":"3p-weekly","name":"Weekly Limit Remaining","window":"weekly","remaining_fraction":1},{"id":"3p-5h","name":"Five Hour Limit Remaining","window":"5h","remaining_fraction":1}]}]}}}"##.utf8)

    static let agyUsageEpoch = Data(##"{"status":"SUCCESS","command":{"name":"usage","data":{"groups":[{"name":"Claude and GPT models","buckets":[{"id":"3p-weekly","window":"weekly","remaining_fraction":1,"reset_time":"1970-01-01T00:00:00Z"}]}]}}}"##.utf8)

    static let agyCredits = Data(##"{"status":"SUCCESS","command":{"name":"credits","data":{"remaining_credits":1240,"upgrade_uri":"https://example.invalid/upgrade"}}}"##.utf8)

    /// What agy prints on standard output when it is stopped while waiting for a sign-in.
    static let agySignedOut = Data(##"{"conversation_id":"","status":"ERROR","response":"","error":"authentication failed or timed out","duration_seconds":0,"num_turns":0,"finished_reason":"error"}"##.utf8)
}
