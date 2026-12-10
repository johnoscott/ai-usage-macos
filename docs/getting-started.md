---
title: "Getting started — AI Usage manual"
description: "AI Usage runs in your menu bar and shows how much of your Claude Code plan you have used this week."
url: https://johnoscott.github.io/ai-usage-macos/getting-started
source: "AI Usage manual"
chapter: 1
---
# Getting started

AI Usage runs in your menu bar and shows how much of your Claude Code plan you have used this week. There is no download yet: you build it from source, which takes a minute or two.

## What you need

- A Mac with macOS 14 or later.
- Xcode, or the Xcode command line tools with Swift 6.
- Claude Code, signed in with your Claude account. Run `claude` once and sign in if you have not already.

## Build and run

Clone the repository and run `make dev` in it:

```sh
git clone https://github.com/johnoscott/ai-usage-macos.git
cd ai-usage-macos
make dev
```

`make dev` builds the app, puts it together as `build/AI Usage.app` and opens it. Run it again after you pull new changes: it quits the running copy and opens the new one.

## Where to find it

The app has no window and no Dock icon. Look for a small gauge and a percentage, with the time left in small capitals underneath, near the right-hand end of the menu bar.

![AI Usage in the menu bar, a gauge icon and 64% with 2 DAYS LEFT underneath, shown in a light and a dark menu bar.](https://johnoscott.github.io/ai-usage-macos/images/menu-bar.png)

Click it to open the panel with the details; [The menu bar and panel](https://johnoscott.github.io/ai-usage-macos/the-menu-bar-and-panel.md) explains what each part means.

To quit, open the panel and click **Quit**, or press **Cmd-Q** while it is open.

## Not there yet

- There is no installer, signed download or Homebrew formula.
- The app does not start by itself when you log in. Open `build/AI Usage.app` again after a restart.
