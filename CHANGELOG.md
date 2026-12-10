# Changelog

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
