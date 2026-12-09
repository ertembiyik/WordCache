# StatsKit

**Purpose:** the statistics sheet: what was added, reviewed and mastered in the selected language.
**Tier:** Feature
**Entry points:** `StatisticsView()`; `StatisticsRequest` reads the dates and all-time counts in one transaction and hands the dates to LearningKit's `Statistics` to count.

## Rules

- Week and Month count per day, Year per month; every period ends today.
- The three tiles (Added · Reviews · Mastered) are the period's totals and pick what the chart shows. They are the Words tab's `CountTile`s, with the stage colours.
- "Mastered" counts `Word.masteredAt`, which the scheduler sets when a word becomes mastered and clears when it's forgotten.
- Deleted words take their reviews with them, so they leave the statistics too.
