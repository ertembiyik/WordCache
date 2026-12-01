# SpeechKit

**Purpose:** hearing and saying words, on device.
**Tier:** Services
**Project deps:** WordModelKit, FactoryKit
**Public Factory keys:** `Container.pronouncer` (`@MainActor`)
**Entry points:**
- `Pronouncer.speak(_:language:isAutomatic:)` — the best installed system voice for the language; automatic speech follows the silent switch (`.ambient`), a tap doesn't (`.playback`).
- `Dictation` — one press of the microphone: `start()` streams `.preparing` (model download, first use) → `.listening` → `.transcript(text)`; `finish()` finalizes, `cancel()` drops it.
- `DictationError` — permission, unsupported language, no input, with localized text.

## Rules

- Speech-to-text is Apple's `SpeechAnalyzer` with `DictationTranscriber` (phrase preset plus volatile results): free, private, no bundled model. A third-party model needs a size, licence and language comparison first.
- Microphone buffers are converted on the audio thread only (`BufferConverter`).
