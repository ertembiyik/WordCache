# WatchLearnKit

**Purpose:** the Apple Watch app's screens: today's practice on the wrist.
**Tier:** Feature (watchOS only)
**Entry points:** `WatchLearnView()` (the two pages); `WatchWordsView` (the words), `WatchSessionView` (the game) with `WatchLearnModel`, phases `loading → caughtUp | session → summary`.

## Rules

- Two pages to swipe between, words first, then the game: no Start button. Three text buttons in a row don't fit a watch, and a bottom bar covers the list.
- Words: the selected language's words, newest first, under the stage filter (New · Learning · Mastered as on iPhone, each its glyph over its count with the name read by VoiceOver, over a wide All: a tap filters; All, or a second tap, shows all). A word's translation hides under speckles (`WatchSpoiler`, drawn in a canvas at the iPhone spoiler's density, still under Reduce Motion and Always On) until a tap.
- Game: swiping to it starts from today's plan, unless a round is under way or its score is up; with nothing waiting it says when the next game is.
- A first launch has no words until iCloud brings them: the empty screen shows a spinner and "Loading your words from iCloud…" while the sync engine fetches, and for 15 seconds before it has fetched once; only then "No words yet".
- The same session as iPhone: `Vocabulary.sessionPlan()` (due words, then new ones), every answer through `Vocabulary.grade`, about half of the studied words shown translation first.
- One card turns on a tap. Two equal buttons under it answer it, there from the start: still learning (cross, orange, leading) and know (tick, green, trailing). No swipes: on a watch they belong to the system (back, pages).
- Double Tap is the scene's primary action while the game page is on screen: it turns the card, then answers "know", the usual answer. The card screen never scrolls, or Double Tap would scroll instead; the list has no primary action for the same reason.
- The Digital Crown only scrolls (the list, the summary); it answers nothing.
- The card screen's background takes the card's stage colour (blue new, orange learning, green mastered); type is rounded.
- The end is the score, the message and Play next game, as on iPhone.
- The Watch adds no words. `AppSettings` doesn't sync, so the Watch keeps its own selected language: `Vocabulary.selectLanguageWithWords()` moves it to the language of the newest word when the selected one has none, and with words in several languages the list starts with a language picker.
- A request replaced by a newer one (`.task(id:)`) ends in `CancellationError`, which is never shown.
- The home view hands every new `DueForecastRequest` value to `DueForecastStore` and reloads the complication.
- Not ComponentKit: its views are UIKit-flavoured. The stage colours and the strings shared by meaning with LearnKit and ComponentKit are copied here.
