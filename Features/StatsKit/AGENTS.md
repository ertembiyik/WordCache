# StatsKit

**Purpose:** the statistics page, pushed from Settings: what was added, reviewed and mastered in the selected language.
**Tier:** Feature
**Entry points:** `StatisticsView()` (a page for a navigation stack, with no stack of its own); `StatisticsRequest` reads the dates and all-time counts in one transaction and hands the dates to LearningKit's `Statistics` to count.

## Rules

- Week and Month count per day, Year per month; every period ends today.
- The three tiles (Added · Reviews · Mastered) are the period's totals and pick what the chart shows. They are the Words tab's `CountTile`s, with the stage colours.
- "Mastered" counts `Word.masteredAt`, which the scheduler sets when a word becomes mastered and clears when it's forgotten.
- Deleted words take their reviews with them, so they leave the statistics too.
- Share (the toolbar button) opens `StatsShareView`: the period on show as a card in three designs to swipe through (`StatsCard.Style`: an index card on a desk, the stage tiles on black, a receipt), each drawn at 360 by 640 and rendered at three times that. Under them: Story, Message, Copy, Save, More.
- Cards use fixed colours, not the system's, so they look the same in light and dark and wherever they're posted; their words come from the statistics strings, never from new sentences with values in them.
- Story needs a Meta app id in the build setting `INSTAGRAM_APP_ID`, which Instagram requires of the sending app; without one, or without Instagram installed, the option isn't shown. Message is shown only where messages can carry attachments.
- Save asks for permission to add to Photos only; nothing is read from the library.
