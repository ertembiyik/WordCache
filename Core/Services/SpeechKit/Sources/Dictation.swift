#if !os(watchOS)
import Accelerate
@preconcurrency import AVFoundation
public import Foundation
import OSLog
import Speech
import WordModelKit

/// One press of the microphone: listens on device (`Transcriber` picks Apple's model) and reports the words as they firm up.
@MainActor
public final class Dictation {

    public enum Update: Equatable, Sendable {
        /// The language's speech model is downloading (first use only).
        case preparing
        case listening
        /// Everything heard so far, final and tentative text joined.
        case transcript(String)
        /// The microphone's loudness, 0 (silence) to 1, about every 20 ms while listening.
        case level(Float)
    }

    private let language: Locale.Language

    private let contextualStrings: [String]

    private let session: RecordingSession

    private let engine = AVAudioEngine()

    private var holdsSession = false

    private var analyzer: SpeechAnalyzer?

    private var inputContinuation: AsyncStream<AnalyzerInput>.Continuation?

    private var resultsTask: Task<Void, Never>?

    private var preparation: (task: Task<Void, Never>, updates: AsyncThrowingStream<Update, any Error>.Continuation)?

    /// `contextualStrings` biases recognition toward words the person already saved.
    public convenience init(language: Locale.Language, contextualStrings: [String] = []) {
        self.init(language: language, contextualStrings: contextualStrings, session: .system)
    }

    init(language: Locale.Language, contextualStrings: [String], session: RecordingSession) {
        self.language = language
        self.contextualStrings = contextualStrings
        self.session = session
    }

    /// Starts listening. The stream ends after `finish()` once the last words are final, or with the error that stopped it.
    public func start() -> AsyncThrowingStream<Update, any Error> {
        let (stream, continuation) = AsyncThrowingStream<Update, any Error>.makeStream()
        continuation.onTermination = { [weak self] termination in
            guard case .cancelled = termination else {
                return
            }

            Task { @MainActor in
                await self?.cancel()
            }
        }
        let task = Task {
            do {
                try await self.run(updates: continuation)
            } catch {
                self.preparation = nil
                self.resultsTask?.cancel()
                self.stopAudio()
                continuation.finish(throwing: error)
            }
        }
        self.preparation = (task, continuation)
        return stream
    }

    /// Stops listening and lets the last words finish transcribing.
    public func finish() async {
        guard self.preparation == nil else {
            await self.cancel()
            return
        }
        self.stopAudio()
        do {
            try await self.analyzer?.finalizeAndFinishThroughEndOfInput()
        } catch {
            Logger.speech.notice("Dictation didn't finish cleanly: \(error, privacy: .public)")
        }
    }

    public func cancel() async {
        self.preparation?.task.cancel()
        self.preparation?.updates.finish(throwing: CancellationError())
        self.preparation = nil
        self.stopAudio()
        self.resultsTask?.cancel()
        await self.analyzer?.cancelAndFinishNow()
    }

    // MARK: Running

    private func run(updates: AsyncThrowingStream<Update, any Error>.Continuation) async throws {
        try Task.checkCancellation()
        try await Self.requestPermissions()
        try Task.checkCancellation()
        let transcriber = try await Transcriber.make(for: self.language)

        if let request = try await AssetInventory.assetInstallationRequest(supporting: [transcriber.module]) {
            try Task.checkCancellation()
            updates.yield(.preparing)
            try await request.downloadAndInstall()
        }

        try Task.checkCancellation()
        let context = AnalysisContext()
        context.contextualStrings[.general] = self.contextualStrings
        let analyzer = SpeechAnalyzer(modules: [transcriber.module], options: nil)
        try await analyzer.setContext(context)
        self.analyzer = analyzer

        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber.module]) else {
            Logger.speech.notice("No analyzer audio format for \(transcriber.locale.identifier, privacy: .public)")
            throw DictationError.noAudioInput
        }

        try await analyzer.prepareToAnalyze(in: format)
        try Task.checkCancellation()
        self.preparation = nil

        self.resultsTask = Task {
            var finalText = ""
            do {
                for try await piece in transcriber.results {
                    if piece.isFinal {
                        finalText += piece.text
                        updates.yield(.transcript(finalText))
                    } else {
                        updates.yield(.transcript(finalText + piece.text))
                    }
                }
                updates.finish()
            } catch {
                updates.finish(throwing: error)
            }
        }

        let (inputs, inputContinuation) = AsyncStream<AnalyzerInput>.makeStream()
        self.inputContinuation = inputContinuation
        try self.startAudio(format: format, inputs: inputContinuation) { level in
            updates.yield(.level(level))
        }
        try await analyzer.start(inputSequence: inputs)
        updates.yield(.listening)
    }

    func startAudio(format: AVAudioFormat,
                    inputs: AsyncStream<AnalyzerInput>.Continuation,
                    levels: @escaping @Sendable (Float) -> Void) throws {
        try self.session.start()
        self.holdsSession = true

        let input = self.engine.inputNode
        let inputFormat = input.outputFormat(forBus: 0)
        guard inputFormat.sampleRate > 0, let converter = BufferConverter(from: inputFormat, to: format) else {
            Logger.speech.notice("No usable microphone input: \(inputFormat, privacy: .public) → \(format, privacy: .public)")
            throw DictationError.noAudioInput
        }

        Self.installTap(on: input, format: inputFormat, converter: converter, inputs: inputs, levels: levels)
        self.engine.prepare()
        try self.engine.start()
    }

    /// Nonisolated so the tap block isn't main-actor: it runs on the audio thread.
    private nonisolated static func installTap(on input: AVAudioInputNode,
                                               format: AVAudioFormat,
                                               converter: BufferConverter,
                                               inputs: AsyncStream<AnalyzerInput>.Continuation,
                                               levels: @escaping @Sendable (Float) -> Void) {
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            levels(Self.level(of: buffer))
            guard let converted = converter.convert(buffer) else {
                return
            }

            inputs.yield(AnalyzerInput(buffer: converted))
        }
    }

    /// Loudness as the ear hears it: the buffer's RMS in decibels, with -50 dB (a quiet room) as 0 and -10 dB (speech up close) as 1.
    private nonisolated static func level(of buffer: AVAudioPCMBuffer) -> Float {
        guard let samples = buffer.floatChannelData?[0], buffer.frameLength > 0 else {
            return 0
        }

        let rms = vDSP.rootMeanSquare(UnsafeBufferPointer(start: samples, count: Int(buffer.frameLength)))
        let decibels = 20 * log10(max(rms, 0.000_01))
        return min(max((decibels + 50) / 40, 0), 1)
    }

    func stopAudio() {
        defer { self.inputContinuation?.finish() }
        // Held from before the engine starts, so a start that fails halfway is undone too.
        guard self.holdsSession else {
            return
        }

        self.holdsSession = false
        self.engine.inputNode.removeTap(onBus: 0)
        self.engine.stop()
        do {
            try self.session.stop()
        } catch {
            Logger.speech.notice("Couldn't release the audio session: \(error, privacy: .public)")
        }
    }

    private static func requestPermissions() async throws {
        guard await AVAudioApplication.requestRecordPermission() else {
            throw DictationError.microphoneDenied
        }

        try Task.checkCancellation()
        guard await Self.speechRecognitionAuthorization() == .authorized else {
            throw DictationError.speechRecognitionDenied
        }
    }

    /// Off the main actor: TCC answers on a background queue, and a main-actor callback would trap there.
    @concurrent
    private nonisolated static func speechRecognitionAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }

}

/// Converts microphone buffers to the analyzer's format on the audio thread, the only place it's used.
private final class BufferConverter: @unchecked Sendable {

    private let converter: AVAudioConverter

    private let format: AVAudioFormat

    init?(from source: AVAudioFormat, to format: AVAudioFormat) {
        guard let converter = AVAudioConverter(from: source, to: format) else {
            return nil
        }

        converter.primeMethod = .none
        self.converter = converter
        self.format = format
    }

    func convert(_ buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer? {
        let ratio = self.format.sampleRate / buffer.format.sampleRate
        let capacity = AVAudioFrameCount((Double(buffer.frameLength) * ratio).rounded(.up))
        guard let output = AVAudioPCMBuffer(pcmFormat: self.format, frameCapacity: capacity) else {
            return nil
        }

        var consumed = false
        var error: NSError?
        let status = self.converter.convert(to: output, error: &error) { _, inputStatus in
            if consumed {
                inputStatus.pointee = .noDataNow
                return nil
            }
            consumed = true
            inputStatus.pointee = .haveData
            return buffer
        }
        guard status != .error, error == nil else {
            return nil
        }

        return output
    }

}
#endif
