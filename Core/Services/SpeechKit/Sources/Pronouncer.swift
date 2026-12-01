import AVFoundation
public import Foundation
import OSLog

/// Reads words aloud with the best installed system voice for their language.
@MainActor
public final class Pronouncer {

    private let synthesizer = AVSpeechSynthesizer()

    public init() { }

    /// `isAutomatic` speeches follow the silent switch and mix with other audio; a tap on a speaker button doesn't.
    public func speak(_ text: String, language: Locale.Language, isAutomatic: Bool = false) {
        let session = AVAudioSession.sharedInstance()
        do {
            if isAutomatic {
                try session.setCategory(.ambient, mode: .spokenAudio, options: [.mixWithOthers])
            } else {
                try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            }
            try session.setActive(true)
        } catch {
            Logger.speech.notice("Couldn't set up audio for speaking: \(error, privacy: .public)")
        }

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = Self.voice(for: language)
        self.synthesizer.stopSpeaking(at: .immediate)
        self.synthesizer.speak(utterance)
    }

    public func stop() {
        self.synthesizer.stopSpeaking(at: .immediate)
    }

    private static func voice(for language: Locale.Language) -> AVSpeechSynthesisVoice? {
        let tag = language.speechTag
        let matching = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == tag }
        if let best = matching.max(by: { $0.quality.rawValue < $1.quality.rawValue }) {
            return best
        }
        let code = language.languageCode?.identifier ?? tag
        return AVSpeechSynthesisVoice.speechVoices().first { $0.language.hasPrefix(code) }
    }

}

extension Locale.Language {

    /// "en-US": the language with the region it's most likely spoken in, as speech APIs name voices.
    var speechTag: String {
        let maximal = Locale.Language(identifier: self.maximalIdentifier)
        let code = maximal.languageCode?.identifier ?? self.minimalIdentifier
        guard let region = maximal.region?.identifier else {
            return code
        }

        return "\(code)-\(region)"
    }

}
