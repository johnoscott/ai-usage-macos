# ai-usage-macos

A native macOS menu bar app that shows usage and limits for coding-agent
subscriptions in one place.

**Manual:** https://johnoscott.github.io/ai-usage-macos/

<p>
  <img src="manual/images/menu-bar.png" width="360"
       alt="The menu bar item: a gauge, 64% and 2 DAYS LEFT underneath, in a light and a dark menu bar.">
</p>
<p>
  <img src="manual/images/panel.png" width="368"
       alt="The panel for a Max 5x plan: the 5-hour session at 23% with a green bar, the weekly limit at 64% with an orange bar, a faded weekly Fable limit at 12%, the usage split, extra usage, and the Show time left in menu bar checkbox.">
</p>

<sub>Screenshots are drawn by the app from sample data (`make docs-shots`).</sub>

| Vendor | Status |
|---|---|
| Claude Code | ✅ weekly / session limits, plan, extra usage |
| Google Antigravity (`agy`) | planned |
| OpenAI Codex | planned |
| Cursor / Grok Build | planned |
| Grok Bot | planned |

The app reads the credentials each vendor's own tool already stores on your
Mac, read-only. It never refreshes or writes them. See
[`DESIGN.md`](DESIGN.md) for how each vendor is monitored and the
data model behind it.

## Build & run

Requires macOS 14+ and Xcode / Swift 6.

```sh
make dev      # debug build, assemble build/AI Usage.app, relaunch
.build/debug/AIUsage --print   # fetch every provider once and print, no UI
```

## The manual

The manual's source is [`manual/`](manual/); `make docs` builds it into `docs/`, which
GitHub Pages serves. `make docs-preview` shows it locally. Site rules:
[`tools/SITE-DESIGN.md`](tools/SITE-DESIGN.md).
