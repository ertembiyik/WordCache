# LearningKit

**Purpose:** learning logic and the one writer of words, reviews and settings.
**Tier:** Services (nonisolated)
**Project deps:** WordModelKit, SQLiteData, FactoryKit, FSRS (open-spaced-repetition/swift-fsrs, MIT)
**Public Factory keys:** `Container.vocabulary`
**Entry points:**
- `Vocabulary` — add, delete, archive/restore (restore starts over as New), `grade(_:_:)` (word + review in one transaction), `sessionPlan()`, `stats()`, `updateSettings(_:)`.
- `Scheduler` — FSRS-6, default weights, 90% retention, learning steps 1m/10m, relearning 10m, fuzz on. `.remembered` is FSRS Good, `.forgot` is Again.
- `SessionPlan` — due words (most overdue first), then unstudied words while today's `newWordsPerDay` lasts, capped at `cardsPerSession`.
- `Streak.days` — consecutive review days ending today or yesterday.
- `SupportedLanguages.load()` — Apple Translation's languages, sorted by name.

## Rules

- Pure planning (`Scheduler`, `SessionPlan`, `Streak`) stays free of the database so tests cover it directly.
- Two answers only (swipe right/left); FSRS Hard and Easy are deliberately unused.
