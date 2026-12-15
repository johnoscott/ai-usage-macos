---
title: "Troubleshooting and FAQ — AI Usage manual"
description: "Most problems show up as – in the menu bar or an orange message in the panel."
url: https://johnoscott.github.io/ai-usage-macos/troubleshooting-and-faq
source: "AI Usage manual"
chapter: 6
---
# Troubleshooting and FAQ

Most problems show up as `–` in the menu bar or an orange message in the panel. This page covers both, and how to look closer.

## The menu bar shows –

- **It has just started.** The first fetch takes a second or two.
- **No vendor could be read.** Open the panel: each vendor's section says why. [Claude Code](https://johnoscott.github.io/ai-usage-macos/claude-code.md#messages-and-what-to-do) and [Google Antigravity](https://johnoscott.github.io/ai-usage-macos/google-antigravity.md#messages-and-what-to-do) list every message and what to do.

## The numbers look out of date

The app refreshes every 5 minutes. The `Updated` line in the panel says when the numbers were fetched; click **Refresh** to fetch them now. If a refresh fails, the panel keeps the last good numbers, faded, under the error.

## Antigravity is missing

If the Antigravity section says `Antigravity CLI (agy) not found`, the app could not find `agy`. Install it, or check that `agy` runs in a terminal. If it is signed out, run `agy` and sign in: the app never opens the sign-in page for you.

## The percentage is lower than the one on claude.ai

The menu bar shows the highest of your *active* limits. A limit that is not in effect right now, such as a per-model weekly limit you have not used, is left out. Open the panel to see every limit.

## Check it from the terminal

The app can fetch every vendor once and print the result, without its menu bar. From the repository folder:

```sh
.build/debug/AIUsage --print
```

It prints each vendor's plan, limits, extra usage, AI credits and any error, in plain text.

## Watch the app's log

Each refresh writes one line to the system log. To watch them as they happen:

```sh
log stream --predicate 'subsystem == "com.roundrect.aiusage"'
```

Leave it running and click **Refresh** in the panel to see a line for each vendor.

## Is my login safe?

AI Usage only reads it, sends it only to the vendor it belongs to, and never renews or saves it. [Privacy and credentials](https://johnoscott.github.io/ai-usage-macos/privacy-and-credentials.md) has the details.

## How do I report a problem?

Open an issue at https://github.com/johnoscott/ai-usage-macos/issues with what the panel shows and the output of `.build/debug/AIUsage --print`. Leave out anything that looks like a token.
