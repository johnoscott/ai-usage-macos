---
title: "Claude Code — AI Usage manual"
description: "AI Usage shows your Claude plan's usage limits: the same numbers as the usage page on claude.ai and the /usage command in Claude Code."
url: https://johnoscott.github.io/ai-usage-macos/claude-code
source: "AI Usage manual"
chapter: 3
---
# Claude Code

AI Usage shows your Claude plan's usage limits: the same numbers as the usage page on claude.ai and the `/usage` command in Claude Code. It needs Claude Code to be signed in with a Claude account (Pro, Max, Team or Enterprise).

## Where the numbers come from

When you sign in, Claude Code stores its login in your login keychain, in an item called `Claude Code-credentials`. AI Usage reads that item with macOS's own `security` tool. Claude Code saves the item with that same tool, so macOS does not ask you for permission.

It then asks Anthropic for your usage at `https://api.anthropic.com/api/oauth/usage`, with that login. The answer lists each limit on your plan, how much of it is used and when it resets, plus your extra usage.

## It never refreshes your login

Claude Code's login expires every few hours, and Claude Code renews it when you use it. AI Usage never renews it itself. Renewing replaces the login, and Claude Code would be left holding an old one: you would be signed out of Claude Code.

So if the login has expired and you have not used Claude Code since, AI Usage asks you to run `claude`, which renews it. The numbers come back at the next refresh.

## Messages and what to do

When a fetch fails, the Claude Code section of the panel shows one of these messages in orange, with the last numbers it did get faded underneath.

![The Claude Code section with the orange message "Claude Code login expired — run claude once to refresh it." above the last numbers, faded.](https://johnoscott.github.io/ai-usage-macos/images/panel-error.png)

- `` Claude Code login expired — run `claude` once to refresh it. ``

  Run `claude` in a terminal; you can quit it straight away. Then click **Refresh**.

- `` Claude Code login rejected (HTTP 401) — run `claude` to sign in again. ``

  The login is no longer valid. Run `claude` and sign in again if it asks. The number may be 401 or 403.

- `` No Claude Code login in the Keychain — sign in with `claude` first. ``

  Claude Code has never been signed in on this Mac, or was signed out. Run `claude` and sign in.

- `Claude Code Keychain entry has no OAuth token (API-key logins have no plan limits).`

  Claude Code is set up with an API key, not a Claude account. API keys are billed per token and have no plan limits to show. If you do sign in with a Claude account, run `claude` once and click **Refresh**.

- `Anthropic usage endpoint returned HTTP 500.`

  Anthropic's side had a problem (the number varies). Wait for the next refresh.

- `Unexpected response from Anthropic usage endpoint.`

  The answer was not in the expected shape. If it keeps happening, the endpoint may have changed: please open an issue on GitHub.
