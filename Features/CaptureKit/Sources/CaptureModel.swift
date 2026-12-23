import ComponentKit
import FactoryKit
import Foundation
import LearningKit
import Observation
import OSLog
import SpeechKit
import Translation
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

    private(set) var draft: CaptureDraft

    private var transcript: (field: CaptureField, text: String)?

    private(set) var listening = Listening.idle

    /// What the voice bar draws. While listening a new level joins every `VoiceLevels.interval`, loud or silent, so
    /// the bar keeps moving from the moment voice mode starts.
    private(set) var voice = VoiceLevels()

    private(set) var lastAdded: Word?

    private(set) var failedAttempts = 0

    var error: any Error?

    @ObservationIgnored
    @Injected(\Container.vocabulary) private var vocabulary

    @ObservationIgnored
    @Injected(\Container.pronouncer) private var pronouncer

    @ObservationIgnored private var dictation: Dictation?

    @ObservationIgnored private var dictationTask: Task<Void, Never>?

    @ObservationIgnored private var levelTask: Task<Void, Never>?

    @ObservationIgnored private var loudestSinceTick: Float = 0

    init(learnedLanguage: Locale.Language, translationLanguage: Locale.Language) {
        self.draft = CaptureDraft(learnedLanguage: learnedLanguage, translationLanguage: translationLanguage)
    }

    var primaryAction: CaptureDraft.PrimaryAction {
        guard self.listening == .idle else {
            return .add(enabled: false)
        }
        return self.draft.primaryAction
    }

    var canAdd: Bool {
        self.draft.canAdd && self.listening == .idle
    }

    var suggestion: CaptureDraft.Suggestion? {
        self.listening == .idle ? self.draft.suggestion : nil
    }

    func text(in field: CaptureField) -> String {
        guard let transcript = self.transcript else {
            return self.draft[field]
        }

        return transcript.field == field ? transcript.text : ""
    }

    func edit(_ text: String, in field: CaptureField) {
        self.cancelListening()
        self.draft.edit(text, in: field)
    }

    func selectInputLanguage(_ language: Locale.Language) {
        self.cancelListening()
        self.draft.selectInputLanguage(language)
    }

    func swapDirection() {
        self.cancelListening()
        Haptics.selection()
        self.draft.swapDirection()
    }

    // MARK: Listening

    func startListening(in field: CaptureField = .input) {
        guard self.listening == .idle else {
            return
        }

        Haptics.impact(.light)
        self.pronouncer.stop()
        self.listening = .listening
        self.startLevels()

        let dictation = Dictation(language: self.draft.language(for: field))
        self.dictation = dictation
        let updates = dictation.start()
        self.dictationTask = Task {
            guard !Task.isCancelled else {
                return
            }

            defer {
                if self.dictation === dictation {
                    self.clearListening()
                }
            }
            do {
                for try await update in updates {
                    try Task.checkCancellation()
                    switch update {
                    case .preparing:
                        self.listening = .preparing
                    case .listening:
                        self.listening = .listening
                    case .transcript(let text):
                        self.transcript = (field, text.trimmed.trimmingCharacters(in: .punctuationCharacters))
                    case .level(let level):
                        self.loudestSinceTick = max(self.loudestSinceTick, level)
                    }
                }
                try Task.checkCancellation()
                if let transcript = self.transcript, !transcript.text.isEmpty {
                    self.draft.edit(transcript.text, in: field, automatic: false)
                }
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else {
                    return
                }
                self.error = error
                Haptics.error()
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
        self.clearListening()
        Task {
            await dictation.cancel()
        }
    }

    private func clearListening() {
        self.levelTask?.cancel()
        self.dictationTask = nil
        self.dictation = nil
        self.transcript = nil
        self.listening = .idle
    }

    // MARK: Translating

    func commit(_ field: CaptureField) {
        self.cancelListening()
        guard !self.draft[field].trimmed.isEmpty else {
            self.failedAttempts += 1
            Haptics.error()
            return
        }
        if self.draft.canAdd {
            self.add()
        } else {
            self.draft.translate(from: field)
        }
    }

    func performPrimaryAction() {
        switch self.primaryAction {
        case .add(enabled: true):
            self.add()

        case .translate(let field):
            self.cancelListening()
            Haptics.selection()
            self.draft.translate(from: field)

        case .add(enabled: false), .translating:
            self.failedAttempts += 1
            Haptics.error()
        }
    }

    func applySuggestion() {
        self.cancelListening()
        guard self.draft.applySuggestion() else {
            return
        }
        Haptics.selection()
    }

    func typingPaused(id: UUID) {
        self.draft.typingPaused(id: id)
    }

    func translate(_ request: CaptureDraft.Request, using session: sending TranslationSession) async -> CaptureField? {
        guard self.draft.request?.id == request.id else {
            return nil
        }
        do {
            let response = try await session.translate(request.text)
            try Task.checkCancellation()
            self.draft.finish(request, translation: response.targetText)
        } catch {
            guard self.draft.request?.id == request.id else {
                return nil
            }
            self.draft.finish(request, translation: nil)
            guard !Task.isCancelled, !(error is CancellationError) else {
                return nil
            }
            Logger.capture.notice("Translation failed: \(error, privacy: .public)")
            if request.mode == .fill, !request.isAutomatic, self.listening == .idle {
                Haptics.error()
                return request.field.other
            }
        }
        return nil
    }

    // MARK: Saving

    func add() {
        guard self.canAdd else {
            self.failedAttempts += 1
            Haptics.error()
            return
        }

        do {
            self.lastAdded = try self.vocabulary.add(
                term: self.draft.term,
                translation: self.draft.translation,
                sourceLanguage: self.draft.learnedLanguage,
                targetLanguage: self.draft.translationLanguage,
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
