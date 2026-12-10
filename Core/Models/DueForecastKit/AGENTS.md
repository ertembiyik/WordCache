# DueForecastKit

**Purpose:** how many words wait for review now and over the coming week, and the file that hands it to a widget.
**Tier:** Models (nonisolated)
**Project deps:** none, so a widget extension links it without the database
**Entry points:**
- `DueForecast` — pure: from the next review dates, the words not yet studied and today's new-word allowance, the count now and each time it changes over the next 7 days; `count(at:)` and `nextReview(after:)` read it.
- `DueForecastStore` — saves and loads the forecast as a file in the app group named by the `AppGroupIdentifier` Info.plist key of the running bundle.

## Rules

- The count is what a reminder promises: reviews due plus the new words today's allowance still has room for.
- The app that owns the database writes the forecast (LearningKit's `DueForecastRequest` builds it); a widget only reads it and never opens the database.
- Changes are rounded up to the quarter hour, so a widget timeline never gets entries minutes apart.
