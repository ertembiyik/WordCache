# WatchLearnKit

**Purpose:** the Apple Watch app's screens: today's practice on the wrist.
**Tier:** Feature (watchOS only)
**Entry points:** `WatchLearnView(navigation:)` (the three pages in one navigation stack, and the owner of the words request); `WatchRingsView` (statistics: the stage ring), `WatchSessionView` (the game), `WatchWordsView` (the words); `WatchNavigation` (the page on screen). The round is LearningKit's `PracticeModel`, shared with LearnKit.

## Rules

- The Watch has no pack browser. Lists, practice, statistics and the complication include active pack words for the selected language. The phone’s source filter only affects its own list.

- Three vertical pages the Digital Crown moves between, as in the system's own apps, each with its title in the top leading corner (`WatchPageTitle`, a toolbar text: the system's own title for such a page sits under the time, on the trailing side): Statistics, Learn, Words. One `NavigationStack` wraps the `TabView`, and each page gives it its title, corner buttons and background (`.tabView`); a stack inside a page crashes the navigation bar. No Start button: three text buttons in a row don't fit a watch, and a bottom bar covers the list.
- Statistics: one ring split between the stages by their share of the language's words (New, Learning, Mastered, clockwise from the top, a gap between them), around the number of words, over each stage's glyph and count. One segmented ring, not three concentric ones: the guidelines keep that look for Move, Exercise and Stand. Once each time the app is opened, when its words have been read, the arcs sweep round from the top to their places and the number counts up; `WatchLearnView` owns that flag and clears it when the app goes to the background, so neither turning back to the page nor raising the wrist draws it again. The top trailing corner shows the words due, a button to the game, or the streak when nothing is due.
- Words: the selected language's words, newest first, under the stage filter (New · Learning · Mastered as on iPhone, each its glyph over its count with the name read by VoiceOver, under a wide All, coloured as the iPhone's count tiles are, filled when selected: a tap filters; All, or a second tap, shows all). A word's translation hides under speckles (`WatchSpoiler`, drawn in a canvas at the iPhone spoiler's density, still under Reduce Motion and Always On) until a tap, which also brings its pronounce button. Swiping a row archives the word.
- The complication (`wordcache://learn`) and a tapped reminder open the game page through `WatchNavigation`.
- Game: turning to it starts from today's plan, unless a round is under way or its score is up; a change of the selected language always starts a new round; with nothing waiting it says when the next game is.
- A first launch has no words until iCloud brings them: the empty screen shows a spinner and "Loading your words from iCloud…" while the sync engine fetches, and for 15 seconds before it has fetched once; only then "No words yet".
- The same session as iPhone: `Vocabulary.sessionPlan()` (recent and older new words mixed into due reviews within the daily allowance), every answer through `Vocabulary.grade`, about half of the studied words shown translation first.
- One card turns on a tap. It shows its place in the round (`3/10`) and, once turned, its synced example; the speaker in the top trailing corner says the word, only while the word is showing. Two equal buttons under it answer it, there from the start: still learning (cross, orange, leading) and know (tick, green, trailing). No swipes: on a watch they belong to the system (back, pages).
- Double Tap is the scene's primary action while the game page is on screen: it turns the card, then answers "know", the usual answer. The card screen never scrolls, or Double Tap would scroll instead; the list has no primary action for the same reason.
- The Digital Crown scrolls (the list, the summary) and turns the pages; it answers nothing.
- The card screen's background takes the card's stage colour (blue new, orange learning, green mastered); type is rounded.
- The end is the score, the message and, when another round is available, a blue Play next game, as on iPhone.
- A round that can't be read shows `LoadFailedView` with Try Again, as on iPhone.
- The Watch adds no words. `AppSettings` doesn't sync, so the Watch keeps its own selected language: `Vocabulary.selectLanguageWithWords()` moves it to the language of the newest word when the selected one has none, and with words in several languages the Words page has the selected language's flag as a button in the top trailing corner, which opens the list of languages.
- A request replaced by a newer one (`.task(id:)`) ends in `CancellationError`, which is never shown.
- The home view hands every new `DueForecastRequest` value to `DueForecastStore` and reloads the complication.
- Not ComponentKit: its views are UIKit-flavoured. The stage colours and the strings shared by meaning with LearnKit and ComponentKit are copied here.
