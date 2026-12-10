# StatsKit

**Purpose:** the statistics page, pushed from Settings: what was added, reviewed and mastered in the selected language.
**Tier:** Feature
**Entry points:** `ShareProgressButton()`; `StatisticsView()` (a page for a navigation stack, with no stack of its own); `StatisticsRequest` reads the dates and all-time counts in one transaction and hands the dates to LearningKit's `Statistics` to count.

## Rules

- Week and Month count per day, Year per month; every period ends today.
- The three tiles (Added · Reviews · Mastered) are the period's totals and pick what the chart shows. They are the Words tab's `CountTile`s, with the stage colours.
- "Mastered" counts `Word.masteredAt`, which the scheduler sets when a word becomes mastered and clears when it's forgotten.
- Deleted words take their reviews with them, so they leave the statistics too.
- Share (the toolbar button) opens `StatsShareView` with the cards the period has earned (`StatsCard.cards`), each drawn at 360 by 640 and rendered at three times that. Under them: Story, Message, Copy, Save, More.
- A card says one thing and never carries a zero: the period's newest words (new, or mastered) on an index card or as a receipt's line items, offered from three words up; and one milestone number, the first of a streak of 5 days, 10 mastered, 20 reviews or 25 words. With no card earned the button stays, dimmed, and a tap says what it's waiting for.
- `ShareProgressButton` is the same offer for the practice summary (the app hands it to `LearnView`): this week's cards, on one session a day at most.
- Cards use fixed colours, not the system's, so they look the same in light and dark and wherever they're posted; their text is the words themselves and the statistics strings, never sentences with values in them.
- Story needs a Meta app id in the build setting `INSTAGRAM_APP_ID`, which Instagram requires of the sending app; without one, or without Instagram installed, the option isn't shown. Message is shown only where messages can carry attachments.
- Save asks for permission to add to Photos only; nothing is read from the library.
