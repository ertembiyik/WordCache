# CaptureKit

**Purpose:** the New Word sheet.
**Tier:** Feature
**Entry points:** `CaptureView(learnedLanguage:translationLanguage:startsListening:)`; `CaptureModel`.

## Rules

- The design is the maintainer's original: two large centred fields with the swap button between them, the language menu top left, close top right, Add new Word at the bottom. The only addition is the microphone beside Add.
- While listening, the voice bar takes the Add button's place: a new bar joins on the right every 80 ms and the rest march left from the moment voice mode starts, even in silence or while the speech model downloads; each bar's height is the loudest microphone level in its interval.
- Hold the microphone to talk and let go to translate; slide away to cancel; a quick tap keeps listening until the next tap (and is the VoiceOver action).
- Typing translates on-device (`.translationTask`) once it pauses for 0.4 s, and fails quietly; Return translates at once, and a failure then moves the cursor to the translation field instead of showing an alert.
- Add saves and closes the sheet.
