# SettingsKit

**Purpose:** Settings and Reminders.
**Tier:** Feature
**Entry points:** `SettingsView(statisticsPage:)` (a sheet with its own navigation stack; the app hands it the statistics page), `ReminderSettingsView`.

## Rules

- Three short groups with no headers: Statistics and the iCloud Sync toggle (`CloudSync`; hidden in a build without the iCloud entitlement; a footer says what syncs and that turning it off deletes nothing); then Translate Into, New Words a Day, Cards per Session and Reminders; then App Icon (`AppIcon`: the card sleeve, or the drawer or speech card as alternates; the row shows the one in use), Replay Introduction (clears `hasSeenOnboarding`; the app closes the sheet and shows the introduction) and Rate. Privacy Policy · Source Code are links in the footer, over the version (the bug report template points there).
- Reminders: denied permission shows Open Settings with a footer; turning the reminder on asks for permission first; the last weekday can't be turned off.
- Every change writes through `Vocabulary.updateSettings` and, for reminders, reschedules; iCloud Sync goes through `CloudSync.setEnabled`.
