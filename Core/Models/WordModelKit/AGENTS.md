# WordModelKit

**Purpose:** the database: tables, migrations, shared queries.
**Tier:** Models (nonisolated)
**Project deps:** SQLiteData, FactoryKit
**Public Factory keys:** `Container.database` (singleton)
**Entry points:**
- `WordDatabase.make(path:)` — opens (in memory under tests and previews), migrates, inserts the settings row.
- `Word` — a saved word; `memory: Memory` is its FSRS state stored inline (`@Selection` column group); `stage` derives New / Learning / Mastered.
- `Review` — one answer; streaks and today's new-word count read these.
- `AppSettings` — the single settings row (`AppSettings.find()`), always present.
- `Word.active/archived/due/unstudied(in:)`, `Review.introductions(since:)` — the shared queries.
- `Locale.Language` — `displayName`, `titleWithFlag`, `flag` (from the likely region), `QueryBindable` as its minimal identifier.

## Rules

- Dates are stored as REAL seconds (`Date.SecondsRepresentation`), as WordCache always has; SQLiteData's `UnixTimeRepresentation` reads only integers.
- "Mastered" is FSRS stability ≥ 21 days (`Memory.masteredStability`), Anki's "mature".
- Never edit an applied migration; the spaced-repetition migration starts old words over as New.
- Only LearningKit's `Vocabulary` writes; RemindersKit and screens only read.
