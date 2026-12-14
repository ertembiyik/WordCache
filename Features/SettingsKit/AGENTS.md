# SettingsKit

**Purpose:** Settings and Reminders.
**Tier:** Feature
**Entry points:** `SettingsView(statisticsPage:)` (a sheet with its own navigation stack; the app hands it the statistics page), `ReminderSettingsView`.

## Rules

- Show pack words in All defaults to on. Its switch writes through `Vocabulary` and affects general practice, the word list, statistics, daily reminders and the Watch forecast.

- Five short groups with no headers: Statistics and the iCloud Sync toggle (`CloudSync`; hidden in a build without the iCloud entitlement; a footer says what syncs and that turning it off deletes nothing); then Translate Into, New Words a Day, Cards per Session, Example Sentences (on by default, visible only while the model is available, switching off keeps saved examples) and Reminders; then Appearance (`AppearanceSettingsView`: System, Light or Dark as three tiles, saved as `AppSettings.appearance` and applied by the app's root; then the app icons as a list, each with a name and a line under it), Replay Introduction (clears `hasSeenOnboarding`; the app closes the sheet and shows the introduction) ; then Support WordCache (`SupportSheet`: TipJarKit's tips, the middle one chosen, one button that buys it, and a thank-you under the row for the rest of the visit; the group is hidden in a build without a RevenueCat key); then Send Feedback (`FeedbackMail`: Mail's sheet addressed to the developer, with the app and device in the body and this launch's log attached; without a Mail account, a `mailto:` link, then the address to copy), Rate and WordCache on GitHub, the last two with an arrow because they leave the app. Privacy Policy is a link in the footer, over the version (the bug report template points there).
- Reminders: denied permission shows Open Settings with a footer; turning the reminder on asks for permission first; the last weekday can't be turned off.
- Every change writes through `Vocabulary.updateSettings` and, for reminders, reschedules; iCloud Sync goes through `CloudSync.setEnabled`.
- A row that works before it opens something (Send Feedback reads the log, Support loads the tips) shows a spinner at its end and takes no second tap meanwhile.
