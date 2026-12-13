# WordsKit

**Purpose:** the Words and Packs tabs.
**Tier:** Feature
**Entry points:** `WordsView(onOpenSettings:)`; `WordsRequest` reads the list, stage counts and archive count in one transaction.

## Rules

- `PackDiscovery` ranks unsaved packs locally by language pair, related topics and practice progress. Previewing a recommendation never adds it. New packs choose their own language pair. My Words lists only matching unassigned active words.
- `PacksView` takes its navigation path and study destination from the app. `PacksRequest` groups stage totals in SQL. `PackRequest` scopes the unfiltered list and next round to one pack. The page shows the mastered count and keeps Study as its primary action. `PackImportView` waits for Add Pack and starts with reminders off. Only owned packs open `PackEditor`. File sharing uses the same document as link sharing.

- A wide All (the label colour when selected, faint grey otherwise) sits over the stage counts (New · Learning · Mastered): the whole first, then its parts. A stage filters the list; All, or the selected stage again, shows every word. One of the four is always filled, so the filter is never ambiguous.
- An empty filter explains itself (`EmptyWordsView`: a `PlaceholderView` with an illustration, title and description per stage, centred between the filters and the tab bar); with no words at all, or no new ones, a hand-drawn arrow points at the + button. A regular-width iPad has its tab bar at the top, so there is no arrow there.
- On iPad the list and its filters keep to the readable width (`readableContentMargins()`); the list still scrolls from the edges.
- The list is plain: a row is the stage glyph (`StageIcon`), the word and its translation, with a dashed hairline under it. No percentages or rings.
- Tapping a row reveals its translation (the context menu pronounces the word); swipe to Archive or Delete; Archived opens `ArchivedWordsView` (Restore starts a word over).
- Turning the phone face down and up toggles the translation spoilers (`onFaceDownAndUp`).
- The title is the language menu (`LanguageTitleMenu`), always large; lists use `softEdges()`.
- Spoiler particles keep a fixed density, so a longer translation gets more of them.
