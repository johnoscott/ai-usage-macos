---
title: "Google Antigravity — AI Usage manual"
description: "AI Usage shows your Antigravity plan's limits: the 5-hour and weekly limits for each group of models, and your AI credits."
url: https://johnoscott.github.io/ai-usage-macos/google-antigravity
source: "AI Usage manual"
chapter: 7
---
# Google Antigravity

AI Usage shows your Antigravity plan's limits: the 5-hour and weekly limits for each group of models, and your AI credits. It needs the Antigravity command line tool, `agy`, installed and signed in on this Mac.

## Where the numbers come from

AI Usage asks `agy` itself. It runs `agy -p /usage` and `agy -p /credits`, the same commands you can type in `agy`, and reads their answers. Antigravity's server answers both without starting an agent, so asking uses none of your quota. Each takes about a second.

`agy` keeps its own Google sign-in and renews it when it needs to. AI Usage never reads that sign-in, and never talks to Google itself.

The app looks for `agy` in `~/.local/bin`, `/opt/homebrew/bin` and `/usr/local/bin`, then wherever your shell finds it.

## What the panel shows

Antigravity groups its models, and each group has its own two limits:

- **Gemini**: the Gemini models.
- **Claude & GPT**: the Claude and GPT models Antigravity offers.

Each group has a **5-hour** limit and a **weekly** limit. Point at a limit to see which models are in its group.

A limit that has not started yet is shown faded at 0%, with "Not started: begins when you first use it". Antigravity starts a limit's clock the first time you use a model in that group, so until then it has no reset time.

Under the limits, **AI credits** is the number of credits you have left for use past your limits. **Get more** opens Antigravity's page for buying them.

## It never opens a browser

When `agy` is signed out, it opens Google's sign-in page in your browser and waits. AI Usage stops it from doing that: it runs `agy` with its browser opening turned off, notices that it is waiting for a sign-in, and stops it straight away. After that it waits 30 minutes before asking `agy` again.

To sign in, run `agy` yourself in a terminal.

## Messages and what to do

When a fetch fails, the Antigravity section shows one of these messages in orange, with the last numbers it did get faded underneath, and the menu bar shows an orange dot.

- `` Antigravity is signed out — run `agy` once to sign in. ``

  Run `agy` in a terminal and sign in. AI Usage asks again within 30 minutes; quitting and reopening the app asks at once.

- `agy didn't answer within 20 s.`

  `agy` was slow or stuck. Wait for the next refresh. If it keeps happening, check that `agy` works in a terminal.

- `Unexpected answer from agy /usage — agy may have changed.`

  The answer was not in the expected shape. If it keeps happening after updating `agy`, please open an issue on GitHub.

- `` agy /usage returned ERROR: … ``

  `agy` reported a problem of its own. The message after the colon is `agy`'s.

If `agy` is not installed at all, the section says `Antigravity CLI (agy) not found in ~/.local/bin or on your PATH.` in grey. That is not a fault, so there is no orange dot.
