# StatsKit

**Purpose:** the statistics page, pushed from Settings: what was added, reviewed and mastered in the selected language.
**Tier:** Feature
**Entry points:** `ShareProgressButton()`; `StatisticsView()` (a page for a navigation stack, with no stack of its own); `StatisticsRequest` reads the dates and all-time counts in one transaction and hands the dates to LearningKit's `Statistics` to count.

## Rules

- Include all words in the selected language in totals, charts, streaks and share cards, independent of practice filters.

- Week and Month count per day, Year per month; every period ends today.
- The three tiles (Added · Reviews · Mastered) are the period's totals and pick what the chart shows. They are the Words tab's `CountTile`s, with the stage colours.
- "Mastered" counts `Word.masteredAt`, which the scheduler sets when a word becomes mastered and clears when it's forgotten.
- Deleted words take their reviews with them, so they leave the statistics too.
- Share (the toolbar button) opens `StatsShareView` with the cards the period has earned (`StatsCard.cards`), each drawn at 360 by 640 and rendered at three times that. Under them: Story, Message, Copy, Save, More.
- A card says one thing and never carries a zero. Words carry it: the period's newest words (or, when the period added fewer than three, the newest of all under the all-time total) on an index card and as a receipt's line items, and the period's mastered words; each from three words up. The only bare number is a streak of 5 days or more, which explains itself. With no card earned the button stays, dimmed, and a tap says what it's waiting for.
- `ShareProgressButton` is the same offer for the practice summary (the app hands it to `LearnView`): this week's cards, on one session a day at most.
- Cards use fixed colours, not the system's, so they look the same in light and dark and wherever they're posted; their text is the words themselves and the statistics strings, never sentences with values in them.
- Story needs a Meta app id in the build setting `INSTAGRAM_APP_ID`, which Instagram requires of the sending app; without one, or without Instagram installed, the option isn't shown. Message is shown only where messages can carry attachments.
- Save asks for permission to add to Photos only; nothing is read from the library.
