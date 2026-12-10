# Localization

Every string a person sees goes through the accessors Tuist generates from each module's English file. Nothing is
looked up by a name in code, with one exception: App Intents (below).

## Languages

`appLanguages` (`Tuist/ProjectDescriptionHelpers/Resources.swift`): en (the source), ar, de, es, fr, hi, it, ja, pl,
pt, ru, tr, uk, zh-Hans, zh-Hant. The Settings app's Acknowledgements (`WordCache/Resources/Settings.bundle`) ship
the same set. These are the languages of the interface; the words a person saves can be in any language Apple's
on-device translation offers.

## Strings

- Each module keeps its own strings in `Resources/<language>.lproj/Localizable.strings`. English is written by hand;
  the other languages are translations of it, with the same keys and translator comments. A new or changed English
  string ships with all 14 translations: `mise run ios:check-translations` (also a pre-commit hook) fails on a missing
  key, a format specifier that differs from English, or a plural without `other`.
- The system's permission prompts are in the app's `Resources/<language>.lproj/InfoPlist.strings`, keyed by the
  Info.plist key.
- Tuist generates `<Module>Strings` from the English file, nested by the key's dots. Keys start with the screen or
  component, then the element (`onboarding.remind.title`).
- Text with values in it is one key with format specifiers, never concatenation; use positional specifiers
  (`%1$@`, `%2$@`) when there are two or more, so translations can reorder them.
- Anything with a count is a plural in `Localizable.stringsdict`, with the categories each language has (Arabic has
  all six; Japanese and Chinese only `other`).
- A comment above an entry tells translators what it is when the key doesn't.
- Dates, times and numbers are formatted by the system (`formatted()`, `Text(_:format:)`), so they follow the
  person's region, clock style and numerals. Never build them from strings.
- Not localized: log messages, identifiers, SF Symbol names, the name WordCache, and DEBUG-only text.

## App Intents

App Intents reads its text by key from the app's own tables, not through the generated accessors:

- The action's title and description are `intent.*` keys in `WordCache/Resources/<language>.lproj/Localizable.strings`.
- The phrases said to Siri are in `AppShortcuts.strings`, keyed by the English phrase in `WordCacheShortcuts`; every
  translation keeps `${applicationName}`.

## Right to left

Arabic lays the whole interface out right to left. SwiftUI does this on its own for stacks, lists, alignment
(`leading`/`trailing`), navigation, transitions (`.move(edge:)`) and shapes, so the rules are about the exceptions:

- Use `leading`/`trailing`, never `left`/`right`, unless the placement is physical.
- **Physical stays physical.** A swipe to the right means the same in every language, so `CardSwipeView` works in
  screen coordinates and the flashcard's swipe labels pin their corners with
  `.environment(\.layoutDirection, .leftToRight)`.
- **A `Canvas` doesn't mirror.** One that shows direction or the passage of time adds
  `.flipsForRightToLeftLayoutDirection(true)` (the voice bar).
- **A `Shape` mirrors by default**, which is what something pointing at a mirrored control needs (the hand-drawn arrow
  at the + button). A shape that must not mirror sets `layoutDirectionBehavior` to `.fixed`.
- Swift Charts moves the value axis to the other side and keeps time running left to right; leave that as it is.
- An Arabic string must not start with a Latin word or an inserted value: the line would then run left to right.
  Reword it, or start it with a right-to-left mark (`\U200F`).
- Check a changed screen in Arabic: `mise run ios:run -- -AppleLanguages "(ar)" -AppleLocale ar_SA`.
