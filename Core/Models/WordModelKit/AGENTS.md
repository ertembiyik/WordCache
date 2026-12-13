# WordModelKit

**Purpose:** the database: tables, migrations, shared queries.
**Tier:** Models (nonisolated)
**Project deps:** SQLiteData, FactoryKit
**Public Factory keys:** `Container.database` (reads `@Dependency(\.defaultDatabase)`: the one owner is SQLiteData), `Container.syncEngine` (the engine `bootstrapDatabase()` made, nil without the iCloud entitlement)
**Entry points:**
- `DependencyValues.bootstrapDatabase()` — opens SQLiteData's `defaultDatabase` (in memory under tests and previews), migrates (`Schema`), inserts the settings row, traces queries in DEBUG, and sets `defaultSyncEngine` (`Schema.syncEngine`: `WordPack`, `PackVisibility`, `Word`, `WordExample` and `Review`; without the iCloud entitlement it logs and runs unsynced; with iCloud Sync off in Settings the engine is made but not started). The app calls it in `prepareDependencies`; tests use the `.dependencies { try $0.bootstrapDatabase() }` trait.
- `Word` — a saved word; `memory: Memory` is its FSRS state stored inline (`@Selection` column group); `stage` derives New / Learning / Mastered; `masteredAt` is when it last became mastered (`nil` otherwise), for statistics.
- `WordExample` — the word ID is the primary key and cascades on deletion. Clearing its text syncs removal. `ExampleAttempt` and the generation setting stay local.
- `Review` — one answer; streaks and today's new-word count read these.
- `AppSettings` — the single settings row (`AppSettings.find()`), always present; `hasSeenOnboarding` decides whether the app shows the introduction; `appearance` is the colour scheme the app forces, or the device's; `iCloudSyncEnabled` (on by default) decides whether `bootstrapDatabase()` starts the sync engine.
- `Word.active/archived/due/unstudied(in:)`, `Review.introductions(since:)` — the shared queries.
- `Locale.Language` — `displayName`, `titleWithFlag`, `flag` (from the likely region), `QueryBindable` as its minimal identifier.

## Rules

- `WordPackDocument.decode` bounds UTF-8 input at 256 KiB before parsing. A word belongs to at most one pack through nullable `packID`. Use `Word.library` for All and `Word.practice` for active words in a language or an explicit pack. The Watch reads the synced visibility choice, written only on an explicit change.

- Dates are stored as REAL seconds (`Date.SecondsRepresentation`), as WordCache always has; SQLiteData's `UnixTimeRepresentation` reads only integers.
- "Mastered" is FSRS stability ≥ 21 days (`Memory.masteredStability`), Anki's "mature".
- The first version stored language names ("English", "Russian"); a migration turns them into codes, or those words match no language.
- Never edit an applied migration; the spaced-repetition migration starts old words over as New.
- Only LearningKit's `Vocabulary` writes; RemindersKit and screens only read. The sync engine also writes rows arriving from other devices; `@FetchAll` observers pick them up.
- `AppSettings` never syncs: a new install's default row would be the newest edit and overwrite the person's settings on every device.
- Synced tables follow SQLiteData's CloudKit rules (UUID primary keys, no unique indexes, cascade foreign keys, additive migrations only); a test builds the engine to check them.
- Filter and count in SQL (`Word.active(in:stage:)`), not in memory; a screen whose queries change together reads them in one `FetchKeyRequest`.
