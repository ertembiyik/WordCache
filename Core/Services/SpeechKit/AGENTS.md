# SpeechKit

**Purpose:** hearing and saying words, on device.
**Tier:** Services. `Pronouncer` builds for every platform; dictation (`Transcriber`, `Dictation`) is left out on Apple Watch.
**Project deps:** WordModelKit, FactoryKit
**Public Factory keys:** `Container.pronouncer` (`@MainActor`)
**Entry points:**
- `Pronouncer.speak(_:language:)` — the best installed system voice for the language, on the person's request, so it plays even with the silent switch on.
- `Transcriber` — picks the model per dictation: `SpeechTranscriber` (progressive preset) when the device and language support it, else `DictationTranscriber` (phrase preset plus volatile results); logs which at `.notice`.
- `Dictation` — one press of the microphone: `start()` streams `.preparing` (model download, first use) → `.listening` → `.transcript(text)`, with `.level(0...1)` from the microphone about every 20 ms; `finish()` finalizes, `cancel()` drops it.
- `DictationError` — permission, unsupported language, no input, with localized text.

## Rules

- Speech-to-text is Apple's `SpeechAnalyzer`: `SpeechTranscriber` first, `DictationTranscriber` where it isn't available. Free, private, no bundled model; Apple downloads the language's assets on first use. A third-party model needs a size, licence and language comparison first.
- Microphone buffers are converted on the audio thread only (`BufferConverter`).
- Audio-session setup and voice lookup run off the main actor before speaking; they block for a moment, and a card swipe must never wait for them.
