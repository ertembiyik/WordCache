# CaptureKit

**Purpose:** the Add Word sheet.
**Tier:** Feature
**Entry points:** `CaptureView(learnedLanguage:translationLanguage:startsListening:)`; `CaptureModel`.

## Rules

- Hold the microphone to talk and let go to translate; slide away to cancel; a quick tap keeps listening until the next tap (and is the VoiceOver action).
- Return or the end of dictation translates on-device (`.translationTask`); the translation stays editable.
- Add saves, clears and keeps the sheet open for the next word, with an "Added" toast.
- ⇄ swaps which side is typed; the word is always saved in the learned language.
