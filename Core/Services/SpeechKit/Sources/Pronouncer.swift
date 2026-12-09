import AVFoundation
public import Foundation
import OSLog

/// Reads words aloud with the best installed system voice for their language.
@MainActor
public final class Pronouncer {

    private let synthesizer = AVSpeechSynthesizer()

    private var preparing: Task<Void, Never>?

    public init() { }

    /// Speaks even with the silent switch on: the person asked to hear it.
    /// The audio session and voice lookup block for a moment, so they run off the main actor: a card swipe never waits for them.
    public func speak(_ text: String, language: Locale.Language) {
        self.stop()
        self.preparing = Task {
            let voiceIdentifier = await Self.prepare(language: language)
            guard !Task.isCancelled else {
                return
            }

            let utterance = AVSpeechUtterance(string: text)
            utterance.voice = voiceIdentifier.flatMap(AVSpeechSynthesisVoice.init(identifier:))
            self.synthesizer.speak(utterance)
        }
    }

    public func stop() {
        self.preparing?.cancel()
        self.synthesizer.stopSpeaking(at: .immediate)
    }

    @concurrent
    private static func prepare(language: Locale.Language) async -> String? {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true)
        } catch {
            Logger.speech.notice("Couldn't set up audio for speaking: \(error, privacy: .public)")
        }
        return Self.voice(for: language)?.identifier
    }

    private nonisolated static func voice(for language: Locale.Language) -> AVSpeechSynthesisVoice? {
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
