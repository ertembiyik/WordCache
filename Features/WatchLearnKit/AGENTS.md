# WatchLearnKit

**Purpose:** the Apple Watch app's screens: today's practice on the wrist.
**Tier:** Feature (watchOS only)
**Entry points:** `WatchLearnView()` (the list); `WatchSessionView` with `WatchLearnModel`, phases `loading → caughtUp | session → summary`.

## Rules

- Home is the selected language's words, newest first, under the stage filter (New · Learning · Mastered as on iPhone, each its glyph over its count with the name read by VoiceOver, since three words side by side don't fit a watch: a tap filters, a second tap shows all), with Start Training in the bottom bar while words wait; with none waiting, a row says when the next review is. Start Training pushes a round.
- A first launch has no words until iCloud brings them: the empty screen shows a spinner and "Loading your words from iCloud…" while the sync engine fetches, and for 15 seconds before it has fetched once; only then "No words yet".
- The same session as iPhone: `Vocabulary.sessionPlan()` (due words, then new ones), every answer through `Vocabulary.grade`, about half of the studied words shown translation first.
- One card turns on a tap. Two equal buttons under it answer it, there from the start: still learning (cross, orange, leading) and know (tick, green, trailing). No swipes: on a watch they belong to the system (back, pages).
- Double Tap is the scene's primary action: it turns the card, then answers "know", the usual answer. The card screen never scrolls, or Double Tap would scroll instead; the list has no primary action for the same reason.
- The Digital Crown only scrolls (the list, the summary); it answers nothing.
- The card screen's background takes the card's stage colour (blue new, orange learning, green mastered); type is rounded.
- The end is the score, the message and Play next game, as on iPhone; back returns to the list.
- The Watch adds no words. `AppSettings` doesn't sync, so the Watch keeps its own selected language: `Vocabulary.selectLanguageWithWords()` moves it to the language of the newest word when the selected one has none, and with words in several languages the list starts with a language picker.
- A request replaced by a newer one (`.task(id:)`) ends in `CancellationError`, which is never shown.
- The home view hands every new `DueForecastRequest` value to `DueForecastStore` and reloads the complication.
- Not ComponentKit: its views are UIKit-flavoured. The stage colours and the strings shared by meaning with LearnKit and ComponentKit are copied here.
