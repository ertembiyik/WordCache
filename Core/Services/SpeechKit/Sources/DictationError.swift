#if !os(watchOS)
public import Foundation
import WordModelKit

public enum DictationError: LocalizedError, Equatable {
    case microphoneDenied
    case speechRecognitionDenied
    case unsupportedLanguage(Locale.Language)
    case noAudioInput

    public var errorDescription: String? {
        switch self {
        case .microphoneDenied:
            SpeechKitStrings.Dictation.Error.microphoneDenied
        case .speechRecognitionDenied:
            SpeechKitStrings.Dictation.Error.speechRecognitionDenied
        case .unsupportedLanguage(let language):
            SpeechKitStrings.Dictation.Error.unsupportedLanguage(language.displayName)
        case .noAudioInput:
            SpeechKitStrings.Dictation.Error.noAudioInput
        }
    }

    /// Whether Settings is where to fix it.
    public var opensSettings: Bool {
        self == .microphoneDenied || self == .speechRecognitionDenied
    }

}
#endif
