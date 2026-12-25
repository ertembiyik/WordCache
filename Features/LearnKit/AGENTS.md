# LearnKit

**Purpose:** the Learn tab.
**Tier:** Feature
**Entry points:** `LearnView(onOpenSettings:)`; LearningKit's `PracticeModel`, made with `PracticeModel.app(packID:)`, which reschedules reminders after a round. `PracticeModel+LearnKit.swift` adds only this module's strings and flashcard examples.

## Rules

- The app embeds `LearnView(packID:summaryAccessory:)` in the pack stack. Keep that ID through every round, including the summary and caught-up state. General practice reloads on visibility changes.

- The design is the maintainer's original: one full-size card that flips on tap, swipe right = know, left = don't, then a score with a message and Play next game. Keep it that simple.
- The card is ComponentKit's `FlashcardView`, shared with the introduction.
- New words show the word first; about half of the words already studied show the translation first (`Session.reversedIDs`, drawn once per round).
- The round reads examples with its words, so a generation finishing mid-round never shifts an open card. Only the back shows an example. Remove Example leaves the card in play.
- A long press on a card offers Archive and Delete; the card leaves the round and the rest carry on.
- While dragging, the card shows Know / Still learning in its top corner, fading in with the drag. No progress bar.
- The end screen shows the score and message. In a pack, offer another round only if one is available and show the suggested pack below the score once every active card has been practiced.
- Sessions come from `Vocabulary.sessionPlan()` (due words, then new ones); each swipe is an FSRS grade.
- Nothing due: "All Caught Up" with the next review time; no words at all: "No words yet".
- A round that can't be read, the first or a later one, shows `LoadFailedView`; Try Again shows the spinner and loads once.
- The title is the language menu (`LanguageTitleMenu`), always large.
- A round and its summary fade into each other (blur-replace, 0.3 s). After Play next game the next round's cards deal in from below; the first round of a visit is simply there.
- The general practice summary shows whatever the app hands `LearnView` as `summaryAccessory` beside its button, or under it when the two don't fit in a row (the app gives it StatsKit's share offer).
