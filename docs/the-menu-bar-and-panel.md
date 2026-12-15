---
title: "The menu bar and panel — AI Usage manual"
description: "The menu bar shows how much of your limits you have used: each vendor's figure, or one number for all of them."
url: https://johnoscott.github.io/ai-usage-macos/the-menu-bar-and-panel
source: "AI Usage manual"
chapter: 2
---
# The menu bar and panel

The menu bar shows how much of your limits you have used: each vendor's figure, or one number for all of them. Click it to see every limit, its bar and when it resets.

## The menu bar

To start with, it shows each vendor's mark followed by a percentage: the most-used of that vendor's *active* limits, rounded to a whole number. While the app is still fetching, or when no limit could be read, it shows `–` instead.

Under each percentage, in small capitals, is the time left before that limit resets, such as `2 DAYS`. Under a day it counts in hours (`5 HRS`), and under an hour in minutes (`40 MIN`). It shows `RESETTING` once the reset time has passed and the new numbers have not arrived yet.

![The menu bar item: the Claude Code mark with 64% and 2 DAYS underneath, then the Antigravity mark with 41% and 4 DAYS, in a light and a dark menu bar.](https://johnoscott.github.io/ai-usage-macos/images/menu-bar.png)

### Other ways to show it

Choose one under **Menu bar shows** at the bottom of the panel:

| Choice | What it shows |
|---|---|
| One headline | A gauge and the most-used limit across every vendor, with `2 DAYS LEFT` underneath. |
| Each vendor | Each vendor's mark and percentage, with its time left. The one you start with. |
| Bars | A thin bar per vendor, one above the other, each beside its mark. |
| Bars with figures | The same bars, each with its percentage. |
| Most-used vendor | The vendor closest to its limit, with its percentage and time left; the others as small faded marks. |

With only one vendor (for example, when `agy` is not installed), every choice shows the headline.

Tick **Vendor colours in menu bar** to draw the marks and bars in each vendor's own colours. Otherwise they are drawn in the menu bar's colour, like every other item there.

![Every choice in a light and a dark menu bar, in the menu bar's colour and in vendor colours, and Each vendor with an orange dot for a vendor that could not update.](https://johnoscott.github.io/ai-usage-macos/images/menu-bar-styles.png)

An orange dot means the app could not update: the last fetch for that vendor failed, so its numbers may be out of date. It sits after that vendor's figure, or after the percentage in One headline. Open the panel to see why. The dot goes away after the next fetch that works.

To hide the time left, clear **Show time left in menu bar** at the bottom of the panel.

## The panel

Each vendor has its own section. Its heading has the vendor's mark and name and, on the right, your plan when the vendor reports it, such as `Max 20x`.

![The panel. Claude Code on a Max 5x plan: the 5-hour session at 23% with a green bar, the weekly limit for all models at 64% with an orange bar, a faded weekly Fable limit at 12%, the split between Claude Code and chats, and extra usage turned off. Antigravity: Gemini weekly at 41% and Gemini 5-hour at 12%, the Claude & GPT limits faded as not started, and 1,240 AI credits. Below them, the Menu bar shows choice set to Each vendor and the two checkboxes.](https://johnoscott.github.io/ai-usage-macos/images/panel.png)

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

A limit that exists on your plan but is not in effect right now is shown faded. A limit that has not started yet, such as an Antigravity group you have not used, is faded at 0% and says `Not started: begins when you first use it`. If the vendor reports no limits at all, the section says `No active limits reported.`

### Below the limits

- **Where it went.** A line such as `Claude Code 100%` splits this week's usage by where you used it (Claude Code, chats and so on), when the vendor reports it.
- **AI credits.** Antigravity's credits for use past your limits, and **Get more** to buy them.
- **Extra usage.** Pay-as-you-go spending past your plan's limits. It shows the amount used and the monthly cap, or `off` with the amount used when you have not turned it on.
- **Updated.** How long ago these numbers were fetched, as a timer that keeps counting up.
- **Menu bar shows.** How the menu bar shows the vendors (see above).
- **Show time left in menu bar.** Turns the time-left line under the menu bar percentages on or off. It is on to start with.
- **Vendor colours in menu bar.** Draws the marks and bars in each vendor's own colours.

## Refreshing

The app fetches new numbers when it starts and then every 5 minutes. Click **Refresh** at the bottom of the panel to fetch them now.

If a fetch fails, the menu bar shows an orange dot, and the section shows the reason in orange, with the last good numbers faded underneath. [Troubleshooting and FAQ](https://johnoscott.github.io/ai-usage-macos/troubleshooting-and-faq.md) lists the reasons and what to do.
