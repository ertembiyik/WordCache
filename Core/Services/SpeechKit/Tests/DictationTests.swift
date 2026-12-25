import AVFoundation
import Foundation
import Speech
import Testing
@testable import SpeechKit

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct DictationTests {

    @Test
    func `Dictation that can't start gives the audio session back`() throws {
        var active = false
        let dictation = Dictation(
            language: Locale.Language(identifier: "en"),
            contextualStrings: [],
            session: RecordingSession(start: { active = true }, stop: { active = false }),
        )
        let format = try #require(AVAudioFormat(settings: [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: 1,
            AVNumberOfChannelsKey: 1,
        ]))
        let (_, inputs) = AsyncStream.makeStream(of: AnalyzerInput.self)
        #expect(throws: (any Error).self) {
            try dictation.startAudio(format: format, inputs: inputs) { _ in }
        }
        #expect(active)
        dictation.stopAudio()
        #expect(!active)
    }

}
