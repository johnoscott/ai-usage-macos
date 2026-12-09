# ai-usage-macos

A native macOS menu bar app that shows usage and limits for coding-agent
subscriptions in one place.

| Vendor | Status |
|---|---|
| Claude Code | ✅ weekly / session limits, plan, extra usage |
| Google Antigravity (`agy`) | planned |
| OpenAI Codex | planned |
| Cursor / Grok Build | planned |
| Grok Bot | planned |

The app reads the credentials each vendor's own tool already stores on your
Mac, read-only. It never refreshes or writes them. See
[`docs/DESIGN.md`](docs/DESIGN.md) for how each vendor is monitored and the
data model behind it.

## Build & run

Requires macOS 14+ and Xcode / Swift 6.

```sh
make dev      # debug build, assemble build/AI Usage.app, relaunch
.build/debug/AIUsage --print   # fetch every provider once and print, no UI
```
