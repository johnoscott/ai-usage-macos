# Changelog

## 2026-12-15 — 004 Google Antigravity Usage

### Added
- Google Antigravity beside Claude Code. The panel shows its Gemini and Claude & GPT limits, weekly and 5-hour, and its AI credits with a "Get more" link. The numbers come from the `agy` command-line tool, and checking them uses no quota.
- Limits that haven't started yet are faded and read "Not started: begins when you first use it".
- **Menu bar shows**: one headline, each vendor (the default), bars, bars with figures, or the most-used vendor.
- **Vendor colours in menu bar**: shows the Claude and Antigravity marks in colour.
- Each vendor's section in the panel is headed by its mark.
- A Google Antigravity page in the manual.

### Changed
- The headline percentage is the highest active limit across all vendors.
- The orange dot marks the vendor whose update failed.

### Fixed
- The menu bar gauge was drawn black in a dark menu bar when the orange dot showed.
- In "Most-used vendor", the percentage could be cut off as "…".

### Notes
- If agy isn't installed, Antigravity shows one grey "not found" line, with no warning dot.
- If agy is signed out, the panel says so and the app never opens a browser to sign in. It doesn't ask again for 30 minutes.

## 2026-12-15 — 003 Stale Usage Warning

### Added
- An orange dot after the menu bar percentage when a vendor could not be updated, so old numbers no longer look current.

### Fixed
- Claude Code usage stopped updating ("Keychain entry has no OAuth token") when a blank Claude Code login sat in the Keychain beside the real one. The app now finds the real one.
- The time left under the menu bar percentage counts down between updates instead of freezing.
- A reset time that has passed reads "Reset Sat 2:59 AM · waiting for new numbers" instead of looking like time still to go.

## 2026-12-10 — 002 Docs Site

### Added
- A user manual at https://johnoscott.github.io/ai-usage-macos/: getting started, the menu bar and panel, Claude Code, privacy and credentials, vendors, and troubleshooting. It is published with GitHub Pages and built from the Markdown in `manual/`.
- Screenshots in the manual, drawn by the app from its own views with sample data (`make docs-shots`).

### Fixed
- The limit bars in the panel keep their green, orange or red colour when the panel is not the active window.

## 2026-12-10 — 001 Menu Bar Time Left

### Added
- The menu bar shows how long is left before your most-used limit resets, in small capitals under the percentage: `2 DAYS LEFT`, `5 HRS LEFT`, `40 MIN LEFT`.
- The menu bar icon is now a half-circle speedometer gauge that fills as you use your limit.
- **Show time left in menu bar** checkbox in the panel, on to start with.
