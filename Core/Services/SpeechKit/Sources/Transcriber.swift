#if !os(watchOS)
import Foundation
import OSLog
import Speech
import WordModelKit

/// The speech-to-text model for one dictation: Apple's newer `SpeechTranscriber` where the device and language have it,
/// otherwise `DictationTranscriber`, which covers more languages and older devices. Both run on device.
struct Transcriber {

    struct Piece: Sendable {
        let text: String
        let isFinal: Bool
    }

    let module: any SpeechModule

    let locale: Locale

    let results: any AsyncSequence<Piece, any Error> & Sendable

    static func make(for language: Locale.Language) async throws -> Transcriber {
        if SpeechTranscriber.isAvailable, let locale = await SpeechTranscriber.supportedLocale(equivalentTo: language.locale) {
            let transcriber = SpeechTranscriber(locale: locale, preset: .progressiveTranscription)
            Logger.speech.notice("Dictating \(locale.identifier, privacy: .public) with SpeechTranscriber")
            return Transcriber(
                module: transcriber,
                locale: locale,
                results: transcriber.results.map { Piece(text: String($0.text.characters), isFinal: $0.isFinal) },
            )
        }

        guard let locale = await DictationTranscriber.supportedLocale(equivalentTo: language.locale) else {
            throw DictationError.unsupportedLanguage(language)
        }

        let preset = DictationTranscriber.Preset.phrase
        let transcriber = DictationTranscriber(
            locale: locale,
            contentHints: preset.contentHints,
            transcriptionOptions: [],
            reportingOptions: [.volatileResults],
            attributeOptions: preset.attributeOptions,
        )
        Logger.speech.notice("Dictating \(locale.identifier, privacy: .public) with DictationTranscriber")
        return Transcriber(
            module: transcriber,
            locale: locale,
            results: transcriber.results.map { Piece(text: String($0.text.characters), isFinal: $0.isFinal) },
        )
    }

}
#endif
