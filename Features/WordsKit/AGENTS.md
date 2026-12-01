# WordsKit

**Purpose:** the Words tab.
**Tier:** Feature
**Entry points:** `WordsView(onAddWord:onOpenSettings:)`.

## Rules

- Stage counts (New · Learning · Mastered) filter the list; tapping the selected stage shows all again.
- Tapping a row pronounces the word; swipe to Archive or Delete; Archived opens `ArchivedWordsView` (Restore starts a word over).
- Turning the phone face down and up toggles the translation spoilers (`onFaceDownAndUp`).
