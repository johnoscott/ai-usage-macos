---
title: "The menu bar and panel — AI Usage manual"
description: "The menu bar shows one number: the highest usage across every limit the app knows about."
url: https://johnoscott.github.io/ai-usage-macos/the-menu-bar-and-panel
source: "AI Usage manual"
chapter: 2
---
# The menu bar and panel

The menu bar shows one number: the highest usage across every limit the app knows about. Click it to see every limit, its bar and when it resets.

## The menu bar

A gauge icon followed by a percentage, for example `58%`. It is the most-used of your *active* limits, rounded to a whole number. While the app is still fetching, or when no limit could be read, it shows `–` instead.

Under the percentage, in small capitals, is the time left before that limit resets, such as `2 DAYS LEFT`. Under a day it counts in hours (`5 HRS LEFT`), and under an hour in minutes (`40 MIN LEFT`). It shows `RESETTING` once the reset time has passed and the new numbers have not arrived yet.

![The menu bar item, a gauge and 64% with 2 DAYS LEFT underneath, in a light and a dark menu bar.](https://johnoscott.github.io/ai-usage-macos/images/menu-bar.png)

An orange dot after the percentage means the app could not update: the last fetch for at least one vendor failed, so the numbers may be out of date. Open the panel to see why. The dot goes away after the next fetch that works.

To hide the time left and show the percentage on its own, clear **Show time left in menu bar** at the bottom of the panel.

## The panel

Each vendor has its own section. Its heading has the vendor's name and, on the right, your plan, such as `Max 20x`.

![The panel for a Max 5x plan: the 5-hour session at 23% with a green bar, the weekly limit for all models at 64% with an orange bar, and a faded weekly Fable limit at 12% that is not in effect. Below them, the split between Claude Code and chats, extra usage turned off, when the numbers were updated, and the Show time left in menu bar checkbox, ticked.](https://johnoscott.github.io/ai-usage-macos/images/panel.png)

### Limits

Each limit has a row:

- **Its name**, such as `Weekly · all models` or `5-hour session`. A limit that applies to one model names it, such as `Weekly · Fable`.
- **The percentage used**, and a bar showing the same.
- **When it resets**: a line starting `Resets`, with the time left as a countdown and then the day and time it resets. Once that time has passed, the line reads `Reset` followed by the day and time, and then `waiting for new numbers`, until the next fetch brings the new limit.

The bar's colour tells you how close you are:

| Colour | Used |
|---|---|
| Green | under 60% |
| Orange | 60% to 84% |
| Red | 85% or more |

A limit that exists on your plan but is not in effect right now is shown faded. If the vendor reports no limits at all, the section says `No active limits reported.`

### Below the limits

- **Where it went.** A line such as `Claude Code 100%` splits this week's usage by where you used it (Claude Code, chats and so on), when the vendor reports it.
- **Extra usage.** Pay-as-you-go spending past your plan's limits. It shows the amount used and the monthly cap, or `off` with the amount used when you have not turned it on.
- **Updated.** How long ago these numbers were fetched, as a timer that keeps counting up.
- **Show time left in menu bar.** Turns the time-left line under the menu bar percentage on or off. It is on to start with.

## Refreshing

The app fetches new numbers when it starts and then every 5 minutes. Click **Refresh** at the bottom of the panel to fetch them now.

If a fetch fails, the menu bar shows an orange dot, and the section shows the reason in orange, with the last good numbers faded underneath. [Troubleshooting and FAQ](https://johnoscott.github.io/ai-usage-macos/troubleshooting-and-faq.md) lists the reasons and what to do.
