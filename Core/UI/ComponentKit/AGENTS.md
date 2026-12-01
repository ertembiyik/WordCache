# ComponentKit

**Purpose:** shared SwiftUI pieces.
**Tier:** UI (MainActor)
**Project deps:** WordModelKit
**Entry points:**
- `SettingsIcon` / `Label(_:tile:color:)` — settings icons drawn like app icons (`UIImage.symbolTile`: 29 pt scaled with Dynamic Type, corner radius `side × 0.2237`, sheen and rim).
- `PrimaryButtonStyle` (`.primary`), `CardSwipeView`, `ProgressRingView`, `spoiler(isOn:)`, `shake(attempts:)`, `LanguageTitleMenu`, `LanguagePicker`, `softEdges()`, `Haptics`, `errorAlert(_:)`, `onFirstAppear(_:)`.

## Rules

- Settings icons must look like app icons, never bare glyphs.
- No bundled third-party art: the spoiler's speckle is drawn in code.
