# CaptureKit

**Purpose:** the New Word sheet.
**Tier:** Feature
**Entry points:** `CaptureView(learnedLanguage:translationLanguage:startsListening:)`; `CaptureModel`.

## Rules

- The design is the maintainer's original: two large centred fields with the swap button between them, the language menu top left, close top right, Add new Word at the bottom. The only addition is the microphone beside Add.
- While listening, the voice bar takes the Add button's place: a dotted line that slides left without a pause from the moment voice mode starts, even in silence or while the speech model downloads. A new level comes in on the right every 150 ms and rises into a bar as tall as the loudest microphone level in its interval; both ends fade; right to left it is mirrored out.
- Hold the microphone to talk and let go to translate; starting never dismisses the keyboard, so the button stays under the finger; slide away to cancel; a quick tap keeps listening until the next tap (and is the VoiceOver action).
- Typing translates on-device (`.translationTask`) once it pauses for 0.4 s, and fails quietly; Return translates at once, and a failure then moves the cursor to the translation field instead of showing an alert.
- Add saves and closes the sheet.
- A long entry shrinks from 44 pt to fit its line, but no further than 24 pt; past that it wraps, up to four lines, and then scrolls. Return still means done, not a new line.
