# OnboardingKit

**Purpose:** the introduction shown until `AppSettings.hasSeenOnboarding` is set: what the app does, the language the person speaks, the language they learn, a starter pack or word to pick, one real review, when that word comes back, and when to be reminded.
**Tier:** Feature
**Entry points:** `OnboardingView()`; `OnboardingModel` with phases `welcome → speak → learn → packs or pick → practice → schedule → remind` (`learn → schedule` when there's no starter word to offer).

## Rules

- `PickPackPage` offers aligned starter packs when both languages are available. Continue imports the entire pack and starts the existing practice step with its first card. The one-word route remains available when there are starter words.

- Nothing is faked: the picked word is saved, the swipe is an FSRS grade, and the schedule is `Scheduler.pathToMastered` for that word.
- Two language steps on `LanguageWheel` (flags, rounded type, the middle row is the selection): the spoken language saves `translationLanguage` and opens on the phone's language; the learned one saves `selectedLanguage`, leaves out the spoken language, and says more languages can be added later. The model loads the languages before the first wheel shows: a wheel whose list grows loses its place. The wheel ignores the middle row until it has opened on its selection.
- `StarterWords` holds six words in every language Apple's translation offers (Chinese in both scripts), so the first word is in the learned language; when no pack is offered, a language outside it or a vocabulary that already has all six skips the pick and the practice.
- The reminder step offers four large tiles, filled when selected like the Words tab's All: morning (9:00), evening (20:00), a time of the person's own, or no reminders; it opens on the saved time when reminders are on and on the evening otherwise; times are shown in the phone's clock style. Start Learning asks for notification permission unless no reminders was chosen, and turns the daily reminder on only when it's given.
- Skip and the last button both set `hasSeenOnboarding`; the app shows the tabs once it's set. Settings clears it to replay the introduction.
- The welcome's rows and the schedule's rows arrive one after another (`staggered` / `staggerTask`).
- On iPad every step is a readable-width column centred on the screen (`OnboardingPage`), Skip included; the practice step leaves its card the whole width, since a swiped card flies off the screen's edges (the card holds itself to the readable width).
- The practice card is the Learn tab's `FlashcardView` in a `CardSwipeView`; rows are plain with `DashedDivider`s, like the Words and Packs tabs.
