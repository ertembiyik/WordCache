# OnboardingKit

**Purpose:** the introduction shown until `AppSettings.hasSeenOnboarding` is set: what the app does, a first word to pick, one real review, and when that word comes back.
**Tier:** Feature
**Entry points:** `OnboardingView()`; `OnboardingModel` with phases `welcome → pick → practice → schedule` (`welcome → schedule` when there's no starter word to offer).

## Rules

- Nothing is faked: the picked word is saved, the swipe is an FSRS grade, and the schedule is `Scheduler.pathToMastered` for that word.
- `StarterWords` holds six words in eight languages; a language pair outside it, or a vocabulary that already has all six, skips the pick and the practice.
- Skip and the last button both set `hasSeenOnboarding`; the app shows the tabs once it's set. Settings clears it to replay the introduction.
- The welcome's rows and the schedule's rows arrive one after another (`staggered` / `staggerTask`).
- The practice card is the Learn tab's `FlashcardView` in a `CardSwipeView`; rows are plain with `DashedDivider`s, like the Words tab.
