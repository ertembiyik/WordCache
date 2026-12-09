# SettingsKit

**Purpose:** Settings and Reminders.
**Tier:** Feature
**Entry points:** `SettingsView()` (a sheet with its own navigation stack), `ReminderSettingsView`.

## Rules

- Sections: Learning (Translate Into, New Words a Day, Cards per Session), then Reminders, then Replay Introduction (clears `hasSeenOnboarding`; the app closes the sheet and shows the introduction), Rate, Source Code ↗, Privacy Policy ↗; the version sits under the last section (the bug report template points there).
- Reminders: denied permission shows Open Settings with a footer; turning the reminder on asks for permission first; the last weekday can't be turned off.
- Every change writes through `Vocabulary.updateSettings` and, for reminders, reschedules.
