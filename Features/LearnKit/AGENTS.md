# LearnKit

**Purpose:** the Learn tab.
**Tier:** Feature
**Entry points:** `LearnView(onOpenSettings:)`; `LearnModel` with phases `loading → caughtUp | session → summary`.

## Rules

- The design is the maintainer's original: one full-size card that flips on tap, swipe right = know, left = don't, then a score with a message and Play next game. Keep it that simple.
- While dragging, the card shows Know / Still learning in its top corner, fading in with the drag; a thin bar above shows how much of the round is done.
- The end screen fills a ring to the share remembered around the score, then the message, the two counts, the missed words and the next review, with a success haptic. No XP or confetti.
- Sessions come from `Vocabulary.sessionPlan()` (due words, then new ones); each swipe is an FSRS grade.
- "Say Words Aloud" speaks the top card as it comes up, following the silent switch.
- Nothing due: "All Caught Up" with the next review time; no words at all: "No words yet".
- The title is the language menu (`LanguageTitleMenu`), always large.
