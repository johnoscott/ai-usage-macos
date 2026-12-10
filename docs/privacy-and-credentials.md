---
title: "Privacy and credentials — AI Usage manual"
description: "AI Usage only reads. It reads the login your coding agent's own tool keeps on your Mac, sends it to that vendor and nowhere else, and never changes or saves it."
url: https://johnoscott.github.io/ai-usage-macos/privacy-and-credentials
source: "AI Usage manual"
chapter: 4
---
# Privacy and credentials

AI Usage only reads. It reads the login your coding agent's own tool keeps on your Mac, sends it to that vendor and nowhere else, and never changes or saves it.

## What it reads

- **Claude Code:** the `Claude Code-credentials` item in your login keychain, read with macOS's `security` tool each time it fetches. [Claude Code](https://johnoscott.github.io/ai-usage-macos/claude-code.md) has the details.

It keeps the login in memory only for the length of one request.

## What it sends, and where

- To Anthropic, at `api.anthropic.com`: your Claude Code login, to ask for your usage.

That is the only network traffic. There are no analytics, no crash reports and no update checks, and nothing is sent to the app's author.

## What it never does

- It never renews, rotates, changes or deletes a login. Renewing would sign your agent's own tool out.
- It never writes to your keychain, to Claude Code's files or to any other app's files.
- It never stores your usage history. The numbers live in memory and are fetched again after a restart.

## What it writes to the system log

Each refresh writes one line to the macOS system log: the vendor's name and either the headline percentage or the error message. Never a login or a token. To see these lines, see [Troubleshooting and FAQ](https://johnoscott.github.io/ai-usage-macos/troubleshooting-and-faq.md#watch-the-apps-log).
