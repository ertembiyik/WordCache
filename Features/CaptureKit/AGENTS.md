# CaptureKit

**Purpose:** the New Word sheet.
**Tier:** Feature
**Entry points:** `CaptureView(learnedLanguage:translationLanguage:startsListening:)`; `CaptureModel`.

## Rules

- The design is the maintainer's original: two large centred fields with the swap button between them, the language menu top left, close top right, Add new Word at the bottom. The only addition is the microphone beside Add.
- While listening, the voice bar takes the Add button's place: bars follow the microphone's loudness (`Dictation.Update.level`) and scroll left; they breathe while the speech model downloads.
- Hold the microphone to talk and let go to translate; slide away to cancel; a quick tap keeps listening until the next tap (and is the VoiceOver action).
- Return in the word field translates on-device (`.translationTask`); a failed translation moves the cursor to the translation field instead of showing an alert.
- Add saves and closes the sheet.
