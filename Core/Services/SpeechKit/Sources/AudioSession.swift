import AVFoundation

/// iOS shares audio between apps through `AVAudioSession`; a Mac has none, and its apps simply play and record.
enum AudioSession {

    static func startRecording() throws {
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
        try session.setActive(true, options: .notifyOthersOnDeactivation)
        #endif
    }

    static func stopRecording() throws {
        #if os(iOS)
        try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        #endif
    }

    static func startSpeaking() throws {
        #if os(iOS) || os(watchOS)
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try session.setActive(true)
        #endif
    }

}

/// Taking and giving back the audio session around one dictation.
struct RecordingSession: Sendable {

    static let system = Self(start: AudioSession.startRecording, stop: AudioSession.stopRecording)

    let start: @MainActor @Sendable () throws -> Void

    let stop: @MainActor @Sendable () throws -> Void

}
