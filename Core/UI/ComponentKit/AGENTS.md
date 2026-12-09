# ComponentKit

**Purpose:** shared SwiftUI pieces.
**Tier:** UI (MainActor)
**Project deps:** WordModelKit
**Entry points:**
- `SettingsIcon` / `Label(_:tile:color:)` — settings icons drawn like app icons (`UIImage.symbolTile`: 29 pt scaled with Dynamic Type, corner radius `side × 0.2237`, sheen and rim).
- `PrimaryButtonStyle` (`.primary`), `CardSwipeView`, `ProgressRingView`, `spoiler(isOn:)`, `shake(attempts:)`, `LanguageTitleMenu`, `LanguagePicker`, `softEdges()`, `Haptics`, `errorAlert(_:)`, `onFirstAppear(_:)`.

## Rules

- `CardSwipeView` keeps each card the same view from joining the visible stack until it has flown off; swipes animate one shared geometry (no transitions, no copies), and the next card is read from state at release so fast swipes never repeat a card. The fly-out starts at the finger's release velocity along the swipe's direction, then eases out; the stack settles with no bounce. The stack's one gesture starts at the first touch and reports small movements as taps (`onTap`), so cards carry no gestures of their own. Cards behind shrink from their bottom edge and each peeks out by the same 16 pt.
- Settings icons must look like app icons, never bare glyphs.
- No bundled third-party art: the spoiler's speckle is drawn in code.
