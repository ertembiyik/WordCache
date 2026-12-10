# WatchLearnKit

**Purpose:** the Apple Watch app's screens: today's practice on the wrist.
**Tier:** Feature (watchOS only)
**Entry points:** `WatchLearnView()`; `WatchLearnModel` with phases `loading → caughtUp | session → summary`.

## Rules

- The same session as iPhone: `Vocabulary.sessionPlan()` (due words, then new ones), every answer through `Vocabulary.grade`, about half of the studied words shown translation first.
- One card fills the screen and turns on a tap. Once turned, two equal buttons answer it: still learning (orange, leading) and know (green, trailing). No swipes: on a watch they belong to the system (back, pages).
- Double Tap is the scene's primary action: it turns the card, then answers "know", the usual answer. The card screen never scrolls, or Double Tap would scroll instead.
- The Digital Crown only scrolls (the summary, the language list); it answers nothing.
- The screen's background takes the card's stage colour (blue new, orange learning, green mastered); type is rounded.
- The end is the score, the message and Play next game, as on iPhone. Nothing due: "All Caught Up" with the next review time; no words: where to add them.
- The Watch adds no words. `AppSettings` doesn't sync, so the Watch keeps its own selected language: `Vocabulary.selectLanguageWithWords()` moves it to the language of the newest word when the selected one has none, and with words in several languages the toolbar's flag opens a picker.
- The view hands every new `DueForecastRequest` value to `DueForecastStore` and reloads the complication.
- Not ComponentKit: its views are UIKit-flavoured. The stage colours and the strings shared by meaning with LearnKit and ComponentKit are copied here.
