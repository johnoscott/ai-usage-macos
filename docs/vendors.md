---
title: "Vendors — AI Usage manual"
description: "AI Usage supports Claude Code and Google Antigravity today."
url: https://johnoscott.github.io/ai-usage-macos/vendors
source: "AI Usage manual"
chapter: 5
---
# Vendors

AI Usage supports Claude Code and Google Antigravity today. The other coding agents below are planned, in this order.

| Vendor | Status | What it will show |
|---|---|---|
| Claude Code | Available | Session and weekly limits, per-model weekly limits, extra usage, where the usage went |
| Google Antigravity | Available | 5-hour and weekly limits for Gemini models and for Claude and GPT models, AI credits |
| OpenAI Codex | Planned | 5-hour and weekly limits, credits |
| Grok Build (formerly Cursor) | Planned | The weekly usage pool and the monthly billing cycle, on-demand spending |
| Grok Bot | Planned | The weekly usage pool it shares with Grok Build |

> **Not yet available.** OpenAI Codex, Grok Build and Grok Bot do not work in the app yet. They are described here so you know what is coming; installing them changes nothing in AI Usage yet.

## How each one will work

Every vendor follows the same rules as Claude Code and Antigravity: AI Usage reads the login that vendor's own tool already keeps on your Mac, sends it only to that vendor, and never renews or changes it. Where the vendor's own command line tool can report usage, AI Usage asks that tool instead of using the login itself, as it does with `agy` for [Google Antigravity](https://johnoscott.github.io/ai-usage-macos/google-antigravity.md).

Grok Build and Grok Bot draw on one shared usage pool. AI Usage will show that pool once, not twice.

The research behind these plans, with each vendor's sources and the data model, is in [DESIGN.md](https://github.com/johnoscott/ai-usage-macos/blob/main/DESIGN.md) on GitHub.
