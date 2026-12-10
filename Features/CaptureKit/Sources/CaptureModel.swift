import ComponentKit
import FactoryKit
import Foundation
import LearningKit
import Observation
import OSLog
import SpeechKit
import Translation
import UIKit
import WordModelKit

/// One capture sheet: a word typed or said in one language, translated on-device into the other, saved on Add.
@MainActor
@Observable
final class CaptureModel {

    enum Listening: Equatable {
        case idle
        case preparing
        case listening
    }

    /// The language of the word being learned and the one it's translated into; `isReversed` types the translation instead.
    private(set) var learnedLanguage: Locale.Language

    private(set) var translationLanguage: Locale.Language

    private(set) var isReversed = false

    var input = ""

    var output = ""

    private(set) var listening = Listening.idle

    /// What the voice bar draws. While listening a new level joins every `VoiceLevels.interval`, loud or silent, so
    /// the bar keeps moving from the moment voice mode starts.
    private(set) var voice = VoiceLevels()

    private(set) var isTranslating = false

    /// Set to ask `.translationTask` for a translation; invalidated to ask again with the same languages.
    var translationRequest: TranslationSession.Configuration?

    private(set) var lastAdded: Word?

    private(set) var failedAttempts = 0

    /// Counts translations that didn't come back, so the view can move to the translation field for typing it in.
    private(set) var failedTranslations = 0

    var error: any Error?

    @ObservationIgnored
    @Injected(\Container.vocabulary) private var vocabulary

    @ObservationIgnored
    @Injected(\Container.pronouncer) private var pronouncer

    @ObservationIgnored private var dictation: Dictation?

    @ObservationIgnored private var dictationTask: Task<Void, Never>?

    @ObservationIgnored private var levelTask: Task<Void, Never>?

    @ObservationIgnored private var loudestSinceTick: Float = 0

    /// The input the current translation belongs to, so typing only translates text that changed.
    @ObservationIgnored private var translatedInput = ""

    /// Whether the translation under way was asked for by typing; those fail quietly.
    @ObservationIgnored private var isTranslatingTypedText = false

    init(learnedLanguage: Locale.Language, translationLanguage: Locale.Language) {
        self.learnedLanguage = learnedLanguage
        self.translationLanguage = translationLanguage
    }

    var inputLanguage: Locale.Language {
        self.isReversed ? self.translationLanguage : self.learnedLanguage
    }

    var outputLanguage: Locale.Language {
        self.isReversed ? self.learnedLanguage : self.translationLanguage
    }

    var canAdd: Bool {
        !self.input.trimmed.isEmpty && !self.output.trimmed.isEmpty && !self.isTranslating && self.listening == .idle
    }

    // MARK: Languages

    func selectInputLanguage(_ language: Locale.Language) {
        if self.isReversed {
            self.translationLanguage = language
        } else {
            self.learnedLanguage = language
        }
        if !self.input.trimmed.isEmpty {
            self.requestTranslation()
        }
    }

    func swapDirection() {
        Haptics.selection()
        self.isReversed.toggle()
        swap(&self.input, &self.output)
        self.translatedInput = self.input.trimmed
    }

    // MARK: Listening

    func startListening() {
        guard self.listening == .idle else {
            return
        }

        Haptics.impact(.light)
        self.pronouncer.stop()
        self.input = ""
        self.output = ""
        self.listening = .listening
        self.startLevels()

        let dictation = Dictation(language: self.inputLanguage)
        self.dictation = dictation
        self.dictationTask = Task {
            do {
                for try await update in dictation.start() {
                    switch update {
                    case .preparing:
                        self.listening = .preparing
                    case .listening:
                        self.listening = .listening
                    case .transcript(let text):
                        self.input = text.trimmed.trimmingCharacters(in: .punctuationCharacters)
                    case .level(let level):
                        self.loudestSinceTick = max(self.loudestSinceTick, level)
                    }
                }
            } catch is CancellationError {
                return
            } catch {
                self.error = error
                Haptics.error()
            }
            self.listening = .idle
            self.levelTask?.cancel()
            self.dictation = nil
            if !self.input.trimmed.isEmpty {
                self.requestTranslation()
            }
        }
    }

    private func startLevels() {
        self.loudestSinceTick = 0
        self.voice = VoiceLevels()
        self.levelTask?.cancel()
        self.levelTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(VoiceLevels.interval))
                guard !Task.isCancelled else {
                    return
                }

                self.voice.append(self.loudestSinceTick)
                self.loudestSinceTick = 0
            }
        }
    }

    func stopListening() {
        guard let dictation = self.dictation else {
            return
        }

        Haptics.impact(.light)
        Task {
            await dictation.finish()
        }
    }

    func cancelListening() {
        guard let dictation = self.dictation else {
            return
        }

        self.dictationTask?.cancel()
        self.levelTask?.cancel()
        self.dictation = nil
        self.listening = .idle
        self.input = ""
        Task {
            await dictation.cancel()
        }
    }

    // MARK: Translating

    /// Typing paused: translates what's there now, without complaints when it's empty or the translation fails.
    func translateTypedText() {
        let text = self.input.trimmed
        guard self.listening == .idle, text != self.translatedInput else {
            return
        }
        guard !text.isEmpty else {
            self.translatedInput = ""
            self.output = ""
            return
        }

        self.requestTranslation(isTyped: true)
    }

    func requestTranslation(isTyped: Bool = false) {
        guard !self.input.trimmed.isEmpty else {
            self.failedAttempts += 1
            Haptics.error()
            return
        }

        self.isTranslatingTypedText = isTyped

        let configuration = TranslationSession.Configuration(source: self.inputLanguage, target: self.outputLanguage)
        if self.translationRequest?.source == configuration.source, self.translationRequest?.target == configuration.target {
            self.translationRequest?.invalidate()
        } else {
            self.translationRequest = configuration
        }
    }

    func translate(using session: sending TranslationSession) async {
        let text = self.input.trimmed
        guard !text.isEmpty else {
            return
        }

        self.isTranslating = true
        defer {
            self.isTranslating = false
        }

        do {
            let response = try await session.translate(text)
            guard text == self.input.trimmed else {
                return
            }

            self.output = response.targetText
            self.translatedInput = text
        } catch is CancellationError {
            return
        } catch {
            guard !self.isTranslatingTypedText else {
                Logger.capture.notice("Translation while typing failed: \(error, privacy: .public)")
                return
            }

            // The system's own sheet already explained why (no download, unsupported pair); typing it in is the way on.
            Logger.capture.notice("Translation failed: \(error, privacy: .public)")
            self.failedTranslations += 1
            Haptics.error()
        }
    }

    /// Return in the translation field: shakes when it's empty.
    func commitOutput() {
        guard self.output.trimmed.isEmpty else {
            return
        }

        self.failedAttempts += 1
        Haptics.error()
    }

    // MARK: Saving

    func add() {
        guard self.canAdd else {
            self.failedAttempts += 1
            Haptics.error()
            return
        }

        let term = self.isReversed ? self.output : self.input
        let translation = self.isReversed ? self.input : self.output
        do {
            self.lastAdded = try self.vocabulary.add(
                term: term,
                translation: translation,
                sourceLanguage: self.learnedLanguage,
                targetLanguage: self.translationLanguage,
            )
            Haptics.success()
        } catch {
            self.error = error
            Haptics.error()
        }
    }

}

struct VoiceLevels: Equatable {

    static let interval: TimeInterval = 0.15

    /// More than the widest voice bar shows.
    private static let capacity = 160

    /// Loudness, 0 (silence) to 1, oldest first.
    private(set) var values = [Float]()

    /// When the newest level joined; the bar slides one step over the `interval` after it.
    private(set) var updatedAt = Date.now

    mutating func append(_ value: Float) {
        self.values.append(value)
        if self.values.count > Self.capacity {
            self.values.removeFirst()
        }
        self.updatedAt = .now
    }

}

extension String {

    var trimmed: String {
        self.trimmingCharacters(in: .whitespacesAndNewlines)
    }

}

extension Logger {

    static let capture = Logger(subsystem: "com.ertembiyik.WordCache", category: "capture")

}
