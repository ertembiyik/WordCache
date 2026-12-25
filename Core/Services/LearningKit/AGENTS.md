# LearningKit

**Purpose:** learning logic and the one writer of words, reviews, examples and settings.
**Tier:** Services (nonisolated)
**Project deps:** WordModelKit, DueForecastKit, SQLiteData, FactoryKit, FSRS (open-spaced-repetition/swift-fsrs, MIT)
**Public Factory keys:** `Container.vocabulary`, `Container.cloudSync`
**Entry points:**
- `Vocabulary` — add, delete, archive/restore (restore starts over as New), `grade(_:_:)` (word + review in one transaction), `sessionPlan()`, `stats()` (word count, next review), `updateSettings(_:)`, `languagesWithWords()` and `selectLanguageWithWords()` (Apple Watch, which adds no words, follows the language of the newest word when its own has none).
- `Vocabulary.addedWordIDs` publishes after commit. A failed generation becomes eligible once after model recovery. A removal clears both texts and records a final attempt in one transaction.
- `OnDeviceTranslator` translates with installed language pairs only, without a download prompt.
- `DueForecastRequest` — the selected language's `DueForecast`, fetched again by `@Fetch` whenever words, reviews or settings change; the Watch app hands it to its complication.
- `CloudSync` — `setEnabled(_:)` saves `AppSettings.iCloudSyncEnabled` and stops or starts the sync engine; off keeps what is on the device and in iCloud, on again uploads and downloads what changed meanwhile. `isAvailable` is false without the iCloud entitlement.
- `PracticeModel` (`@MainActor`) — one practice round for iPhone, iPad, Mac and Apple Watch, phases `loading → caughtUp | session → summary`, or `failed` when a round can't be read: loading (a newer request drops an older one), starting a round from a button (`startRound()`; the screen's loading task id holds `roundRequest`, so the load ends with the screen), grading, examples, removal, and whether another round is available. LearnKit and WatchLearnKit only draw it; platform side effects go through `onFinish`.
- `WordMatcher` — finds a word, inflected or not, in an example sentence; `highlighted(in:)` emphasizes it the same way on every platform.
- `Scheduler` — FSRS-6, default weights, 90% retention, learning steps 1m/10m, relearning 10m, fuzz on. `.remembered` is FSRS Good, `.forgot` is Again. It sets `Word.masteredAt` when a word becomes mastered and clears it when it lapses; `pathToMastered(for:from:)` is when a word comes back if it is remembered every time.
- `Streak.days(reviewedAt:)` — days in a row with a review, counted back from today, or from yesterday while today is still open. `Streak.days(reviewing:in:)` asks the database one day at a time.
- `SessionPlan` — interleaves overdue reviews with new words (about a quarter of a full round), alternating recent personal additions with the oldest unseen words. Daily limits apply to the selected language or explicit pack selection.
- `Statistics` — counts dates per day (week, month) or per month (year) for Added · Reviewed · Mastered; pure, the screen's request hands it the dates.
- `SupportedLanguages.load()` — Apple Translation's languages, sorted by name.

## Rules

- `Vocabulary` imports, edits and deletes packs transactionally. It validates the resulting `PackSnapshot` and queues inserted words after commit. Pass a pack ID to scope a round and its daily allowance. `StarterPack.discover` pairs aligned language arrays by level. `offered` limits onboarding to starter packs. `PackLink` recognizes files and links. `Container.packClient` fetches, publishes and revokes snapshots. Revoke an owned link before deleting its pack.

- Pure planning (`Scheduler`, `SessionPlan`, `Statistics`) stays free of the database so tests cover it directly.
- Two answers only (swipe right/left); FSRS Hard and Easy are deliberately unused.
