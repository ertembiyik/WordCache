# WordsKit

**Purpose:** the Words tab.
**Tier:** Feature
**Entry points:** `WordsView(onOpenSettings:)`; `WordsRequest` reads the list, stage counts and archive count in one transaction.

## Rules

- Stage counts (New · Learning · Mastered) filter the list; tapping the selected stage shows all again.
- Tapping a row pronounces the word; swipe to Archive or Delete; Archived opens `ArchivedWordsView` (Restore starts a word over).
- Turning the phone face down and up toggles the translation spoilers (`onFaceDownAndUp`).
- The title is the language menu (`LanguageTitleMenu`), always large; lists use `softEdges()`.
- Spoiler particles keep a fixed density, so a longer translation gets more of them.
