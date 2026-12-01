# LearnKit

**Purpose:** the Learn tab.
**Tier:** Feature
**Entry points:** `LearnView(onOpenSettings:)`; `LearnModel` with phases `loading → caughtUp | session → summary`.

## Rules

- The design is the maintainer's original: one full-size card that flips on tap, swipe right = know, left = don't, then a score with a message and Play next game. Keep it that simple.
- While dragging, the card shows Know / Still learning in its top corner, fading in with the drag. No progress bar.
- The end screen is the score, the message and Play next game, nothing more.
- Sessions come from `Vocabulary.sessionPlan()` (due words, then new ones); each swipe is an FSRS grade.
- "Say Words Aloud" speaks the top card as it comes up, following the silent switch.
- Nothing due: "All Caught Up" with the next review time; no words at all: "No words yet".
- The title is the language menu (`LanguageTitleMenu`), always large.
