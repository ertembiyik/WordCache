# RemindersKit

**Purpose:** local review reminders.
**Tier:** Services (nonisolated)
**Project deps:** WordModelKit, FactoryKit
**Public Factory keys:** `Container.reminders`
**Entry points:**
- `ReminderPlan` — pure: a reminder per chosen weekday at the chosen minute for the next 7 days, skipping days with no due or new words; each says how many words wait.
- `ReminderTime` — a reminder time as stored (minutes after midnight): to and from a `Date`, formatted in the person's clock style, and the `morning` and `evening` presets.
- `Reminders` — permission (`notAsked/allowed/denied`), `requestPermission()`, `reschedule()` (replaces every pending `review.*` request).

## Rules

- No repeating triggers: counts change with every review, so the week is rescheduled when the app goes to the background and when reminder settings change.
- Reminder identifiers start with `Reminders.identifierPrefix`; the app delegate routes their taps to Learn.
