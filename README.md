# ai-usage-macos

A native macOS menu bar app that shows usage and limits for coding-agent
subscriptions in one place.

**Manual:** https://johnoscott.github.io/ai-usage-macos/

<p>
  <img src="manual/images/menu-bar.png" width="360"
       alt="The menu bar item: the Claude Code mark with 64% and 2 DAYS underneath, then the Antigravity mark with 41% and 4 DAYS, in a light and a dark menu bar.">
</p>
<p>
  <img src="manual/images/panel.png" width="368"
       alt="The panel: Claude Code on a Max 5x plan with its session and weekly limits, then Antigravity with its Gemini and Claude &amp; GPT limits and AI credits, then the menu bar settings.">
</p>

<sub>Screenshots are drawn by the app from sample data (`make docs-shots`).</sub>

| Vendor | Status |
|---|---|
| Claude Code | ✅ weekly / session limits, plan, extra usage |
| Google Antigravity (`agy`) | ✅ 5-hour / weekly limits per model group, AI credits |
| OpenAI Codex | planned |
| Cursor / Grok Build | planned |
| Grok Bot | planned |

The app reads the credentials each vendor's own tool already stores on your
Mac, read-only, or asks that tool itself (Antigravity: `agy -p /usage`). It never refreshes or writes them. See
[`DESIGN.md`](DESIGN.md) for how each vendor is monitored and the
data model behind it.

## Build & run

Requires macOS 14+ and Xcode / Swift 6.

```sh
make dev      # debug build, assemble build/AI Usage.app, relaunch
.build/debug/AIUsage --print   # fetch every provider once and print, no UI
make test     # unit tests (parsers, command runner, store)
make release  # universal build, Developer ID signed, notarized + stapled, DMG in build/release/
```

`make release` needs a `notarytool` credentials profile in your login Keychain
(`xcrun notarytool store-credentials …`); pass its name as `NOTARY_PROFILE=<name>` and your
signing identity as `DEVELOPER_ID="Developer ID Application: …"` if they differ from the defaults.

## The manual

The manual's source is [`manual/`](manual/); `make docs` builds it into `docs/`, which
GitHub Pages serves. `make docs-preview` shows it locally. Site rules:
[`tools/SITE-DESIGN.md`](tools/SITE-DESIGN.md).

## Trademarks

Claude is a trademark of Anthropic PBC; Google Antigravity is a trademark of Google LLC. The vendor marks in the
menu bar only say whose numbers are whose. AI Usage is not affiliated with or endorsed by either.
