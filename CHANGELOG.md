# Changelog

All notable changes to Expensy are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and this project adheres to
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

**This file is the source of the release notes shown inside the app.** `.github/workflows/publish.yml`
slices the section matching `frontend/pubspec.yaml`'s version and posts it as the GitHub release
body; the app renders that body through `SimpleMarkdown` in the update sheet and the What's New
sheet. A release with no matching section here fails rather than shipping an APK with empty notes.

So the formatting matters. `SimpleMarkdown` renders a deliberate subset:

| Syntax        | Renders as                     |
| ------------- | ------------------------------ |
| `### Added`   | section heading                |
| `- item`      | bullet (`*` and `•` also work) |
| `**bold**`    | bold inline                    |
| `` `code` ``  | inline code                    |
| `[text](url)` | the text (the URL is dropped)  |

Use the standard Keep a Changelog headings — `### Added`, `### Changed`, `### Deprecated`,
`### Removed`, `### Fixed`, `### Security` — and keep every item a single `- ` bullet on one line.
Write for the person tapping "What's new", not for the commit log.

Releases before 1.7.0 predate this file; their notes were generated from commit messages and
remain on the [GitHub releases page](https://github.com/Raderne/Expensy/releases).

## [Unreleased]

## [1.12.0] - 2026-12-13

Scan a receipt instead of typing the expense.

### Added

- **Scan receipt** and **From photos** on New expense: the amount, category, note and date are filled in for you to check. Works with French, Arabic and English receipts.
- If a receipt shows more than one possible total, the app asks which one you paid.
- Receipts in another currency are converted to dirhams at the day's rate.
- Change the **date** of an expense, for something you paid yesterday or last week.

### Fixed

- The note is now cleared when you tap **Add Another** after saving an expense.

## [1.11.0] - 2026-12-12

Amounts in dirhams, and bills priced in dollars, euros or other currencies.

### Added

- Price a recurring bill in **dollars** and the app works out the dirhams for each payment, using Bank Al-Maghrib's daily rate.
- Correct the amount when you confirm a payment, and the next estimate includes what your bank adds.
- New **Currencies** setting in Me: dirham and dollar are always on, and you can add the euro, pound and others.
- Payments and upcoming bills in another currency also show their original price.

### Changed

- Every amount now shows in **DH**, in the app, the widgets and the AI review. Your saved amounts are unchanged.
- The budget pace sets your recurring bills aside, so paying rent early in the month no longer looks like overspending.

### Fixed

- Tapping a widget now opens its own screen instead of always opening Home.

## [1.10.0] - 2026-12-12

Redesigned home-screen widgets, in the same bold blocks as the app.

### Added

- New **Goal** widget: shows progress on the goal furthest from done, in that goal's color.
- Widgets can be made small: the budget shrinks to one line and Add expense to a single plus button.
- The widget picker now shows a proper name and preview for each widget.

### Changed

- The **Budget** widget shows what's left this month, how much you can spend a day, and whether you're on pace, over pace or over budget.
- **Add expense** and **Latest** are redesigned to match the app.
- Widget settings are simpler: pick **Color**, **Dark** or **See-through** for each one, with a preview of your own figures. Looks you already chose carry over.
- Empty widgets now tell you what to do next, like setting a budget.

### Fixed

- Widgets clear your figures when you sign out.

## [1.9.0] - 2026-12-06

A clearer monthly review that finds where you could save.

### Added

- The AI review now shows **Where you could save**: up to three ideas, each with a monthly amount and a button to the expenses or bill behind it.
- Ideas come from your expense notes too, like the same lunch spot three times a month or coffee at different cafés.
- **Your next move** suggests moving this month's leftover budget to a goal, and the button opens Add funds with the amount filled in.
- **Coming up** lists bills and expected income for the next 30 days.

### Changed

- The review opens with a color block verdict and one plain sentence about your month. The full figures and the six-month chart sit under **The numbers**.
- Expense notes are now sent to Google Gemini for the review. Contact names, emails and long numbers are removed first, and the Stats card says so before you start.
- Your goals, Me, Recurring expenses and Income sources screens use the new color block design.
- Messages now drop in from the top of the screen instead of appearing at the bottom.

## [1.8.0] - 2026-12-05

A new look: dark, bold color blocks, and faster ways to add and review spending.

### Changed

- Expensy now has one dark theme with bright color blocks. The light theme and the theme setting are gone.
- Home leads with a violet card showing what you can still spend this month, a daily allowance, a pace bar and an **On pace** / **Over pace** badge.
- Savings goals on Home are color blocks. With three or more goals, the third block opens the full list.
- The bottom bar is a floating bar with labels, and the List tab is now called **Activity**.
- Activity shows the month's spending and income under the title, a row of category chips to filter in one tap, and a total for each day.
- Add Expense uses your phone's number keyboard. The amount block takes the color of the category you pick and shows what the expense leaves in your budget.
- The Save button says what it will do, like **Save $23.40**, and stays just above the keyboard.
- Stats shows your month's total with your budget share, and a block map where each category's size matches its share of spending.
- Category colors are brighter, and Subscriptions is amber.
- The app font is now Plus Jakarta Sans.

### Removed

- The on-screen number pad in Add Expense.
- The Theme setting. **Home screen widgets** settings are now reached directly from Me.

## [1.7.3] - 2026-09-26

A financial review you open from Stats, written from your own totals.

### Added

- **Generate insights** on Stats opens a full report for the month you are viewing, instead of a short note on the same screen.
- The report shows income, spending, what you kept, and budget use, plus a six-month view of your net.
- Findings and next steps stay tied to those figures. A next step can open Transactions, recurring expenses, income sources, goals, or your budget.
- Goals and upcoming bills appear as current context, separate from the month you selected.
- Before the first run, Stats explains that totals, category names, and goal names are sent to Google Gemini, and that notes, contacts, and individual transactions stay in Expensy.

### Changed

- The report says how many months of history it used and when it was written, and labels the commentary as **AI-generated · may contain errors**.
- The calculated figures stay on the report when the written commentary is unavailable.

## [1.7.1] - 2026-08-19

A proper large-screen layout for each tab, instead of two phone screens side by side.

### Changed

- The unfolded layout is no longer two phone screens side by side. Each tab now has one header across the top and two panels below it that are built for the space.
- Home shows your balance and greeting once across the top, your budget, goals and bills on the left, and a clean activity feed on the right.
- Stats states the month once. The donut is bigger, and the Spending Breakdown underneath is now what you tap to filter the transactions beside it.
- The Transactions title, month and filters sit in one header, so the month is never shown twice on the same screen.
- Add Expense as a side panel keeps the numpad and Save fixed at the bottom, so Save is always in reach and no longer floats in empty space.
- The Me screen fills the right-hand side with an at-a-glance summary of your balance, budget, goals and recurring items instead of a "Choose a setting" placeholder.

### Fixed

- The Monthly Budget card no longer overflows in a narrow panel or at a large system font size.

## [1.7.0] - 2026-08-18

Large-screen and foldable support, built around the Galaxy Z Fold 7's inner display.

### Added

- Two-pane layout when the phone is unfolded: Home sits beside your transactions, Stats beside the matching list, and Profile opens each setting next to the list instead of navigating away.
- A navigation rail replaces the bottom bar on the unfolded screen, with the add button kept low so it stays in reach on an 8-inch display.
- Add Expense opens as a side panel when unfolded, so the list stays visible while you enter an expense.
- Tabletop support: half-fold the phone and the panes stack above and below the crease.
- Tapping a category in the Stats legend filters the transactions panel beside it.
- Profile highlights the row whose detail is currently open in the side panel.

### Changed

- Page margins adapt to the space available, and long content is centred rather than stretched edge to edge on wide screens.
- Bottom sheets are capped and centred on wide screens, and tapping the space beside a sheet now closes it.
- The category picker shows four tiles per row wherever there is room, in the Add Expense panel and the full category sheet alike.
- Sign-in, sign-up and password-reset forms are capped to a comfortable reading width on large screens.
- Recent activity is hidden on the Home panel when the full transactions list is already showing beside it.

### Fixed

- Starting an expense unfolded and then folding the phone no longer discards what you had entered — the entry continues full screen.
- The onboarding prompt and the Transactions title no longer overflow in a narrow window or at a large system font size.
- Navigation labels no longer burst out of the bar at the largest system font sizes.
- The category picker no longer flashes one frame at the wrong tile size when the layout changes.
