# LearnKit

**Purpose:** the Learn tab.
**Tier:** Feature
**Entry points:** `LearnView(onAddWord:onOpenSettings:)`; `LearnModel` with phases `loading → caughtUp | session → summary`.

## Rules

- Swipe right (or ✓) = Know, left (or ✕) = Still Learning; the card tints and labels itself while dragging; tap flips it.
- "Say Words Aloud" speaks each card as it comes up, following the silent switch.
- The summary lists Needs Review and Got It, the streak and the next review; Review Again replays only the forgotten words.
- Reminders are offered once, in the summary, while permission was never asked; never at launch.
