# ComponentKit

**Purpose:** shared SwiftUI pieces.
**Tier:** UI (MainActor)
**Project deps:** WordModelKit
**Entry points:**
- `PlaceholderView` — what a screen shows in place of content it doesn't have: a 100 pt illustration over a rounded bold title and a secondary description.
- `SettingsIcon` / `Label(_:tile:color:)` — settings icons drawn like app icons (`UIImage.symbolTile`: 29 pt scaled with Dynamic Type, corner radius `side × 0.2237`, sheen and rim). `Label(_:tileArtwork:)` takes artwork that already is a tile (the iCloud icon).
- `PrimaryButtonStyle` (`.primary`), `CardSwipeView` with `FlashcardView` (a card that flips, sized by its container and on iPad held to the readable width), `StageIcon` and `Stage.title` / `Stage.color`, `CountTile`, `DashedDivider`, `spoiler(isOn:)`, `shake(attempts:)`, `LanguageTitleMenu`, `LanguagePicker`, `softEdges()`, `readableWidth(alignment:)` / `readableContentMargins()` (iPad's readable width, 672 pt at the default text size and growing with it; nothing on iPhone), `Haptics`, `errorAlert(_:)`, `onFirstAppear(_:)`.

## Rules

- The flashcard's swipe labels keep their physical corners in right-to-left languages, because the swipe itself is physical.

- `CardSwipeView` keeps each card the same view from joining the visible stack until it has flown off; swipes animate one shared geometry (no transitions, no copies), and the next card is read from state at release so fast swipes never repeat a card. The fly-out starts at the finger's release velocity along the swipe's direction, then eases out; the stack settles with no bounce. The stack's one gesture starts at the first touch and reports small movements as taps (`onTap`), so cards carry no gestures of their own. Cards behind shrink from their bottom edge and each peeks out by the same 16 pt.
- Settings icons must look like app icons, never bare glyphs.
- A stage has one colour and one glyph everywhere: a blue dashed ring (New), an orange ring whose pie fills with `Memory.mastery` (Learning), a green disc with a tick (Mastered).
- Plain lists separate rows with `DashedDivider`; counts that filter or switch something are `CountTile`s.
- No bundled third-party art: the spoiler's speckle is drawn in code.
