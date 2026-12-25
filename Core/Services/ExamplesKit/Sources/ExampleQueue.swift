public import Foundation
import FoundationModels
import LearningKit
import OSLog
import WordModelKit

@MainActor
public final class ExampleQueue {
    public enum State: Equatable, Sendable {
        case paused
        case unavailable
        case active
    }

    public nonisolated static var isAvailable: Bool {
        // A simulator reports the Mac's model as available, then refuses every request.
        #if targetEnvironment(simulator)
        false
        #else
        SystemLanguageModel.default.isAvailable
        #endif
    }

    private static let logger = Logger(subsystem: "com.ertembiyik.WordCache", category: "Examples")
    private let vocabulary: Vocabulary
    private let supportedCodes: () -> Set<String>
    private let generate: @Sendable (Word) async throws -> String?
    private var state = State.paused
    private var pending = [Word.ID]()
    private var needsBackfill = false
    private var additions: Task<Void, Never>?
    private var worker: Task<Void, Never>?

    init(vocabulary: Vocabulary,
         supportedCodes: @escaping () -> Set<String> = { ExampleGenerator.supportedCodes },
         generate: @escaping @Sendable (Word) async throws -> String? = { word in
             try await ExampleGenerator(
                 code: word.sourceLanguage.languageCode?.identifier ?? "",
                 term: word.term,
                 gloss: word.translation,
                 glossCode: word.targetLanguage.languageCode?.identifier ?? "",
             ).generate()
         }) {
        self.vocabulary = vocabulary
        self.supportedCodes = supportedCodes
        self.generate = generate
        self.additions = Task { [weak self] in
            for await id in vocabulary.addedWordIDs {
                self?.enqueue(id)
            }
        }
    }

    deinit {
        self.additions?.cancel()
        self.worker?.cancel()
    }

    public func setState(_ state: State) {
        guard self.state != state else {
            return
        }
        self.state = state
        self.needsBackfill = state == .active
        if state == .active {
            self.startIfNeeded()
            return
        }
        self.worker?.cancel()
        self.pending.removeAll()
        if state == .unavailable {
            do {
                try self.vocabulary.modelBecameUnavailable()
            } catch {
                Self.logger.error("Could not schedule retries: \(error, privacy: .private)")
            }
        }
    }

    func enqueue(_ id: Word.ID) {
        guard self.state == .active, !self.pending.contains(id) else {
            return
        }
        self.pending.insert(id, at: 0)
        self.startIfNeeded()
    }

    public func prioritize(_ ids: [UUID]) {
        guard self.state == .active, !ids.isEmpty else {
            return
        }
        let priority = Set(ids)
        self.pending.removeAll { priority.contains($0) }
        self.pending.insert(contentsOf: ids, at: 0)
        self.startIfNeeded()
    }

    private func startIfNeeded() {
        guard self.worker == nil, self.needsBackfill || !self.pending.isEmpty else {
            return
        }
        self.worker = Task(priority: .utility) {
            // A cancelled model session must finish before its replacement starts.
            defer {
                self.worker = nil
                self.startIfNeeded()
            }
            while !Task.isCancelled {
                do {
                    if self.needsBackfill {
                        self.needsBackfill = false
                        let ids = try await self.vocabulary.missingExamples(supportedCodes: self.supportedCodes(), limit: 5)
                        try Task.checkCancellation()
                        self.pending += ids.filter { !self.pending.contains($0) }
                    }
                    guard let id = self.pending.first else {
                        return
                    }
                    self.pending.removeFirst()
                    try await self.process(id)
                } catch {
                    if Task.isCancelled {
                        return
                    }
                    Self.logger.error("Example queue failed: \(error, privacy: .private)")
                }
            }
        }
    }

    private func process(_ id: Word.ID) async throws {
        guard let word = try await self.vocabulary.pendingExample(for: id),
              let code = word.sourceLanguage.languageCode?.identifier,
              self.supportedCodes().contains(code) else {
            return
        }
        try Task.checkCancellation()
        let sentence: String?
        do {
            sentence = try await self.generate(word)
        } catch {
            try Task.checkCancellation()
            Self.logger.notice("Generation failed: \(error, privacy: .private)")
            sentence = nil
        }
        try Task.checkCancellation()
        var translation: String?
        if let sentence {
            do {
                translation = try await ExampleGenerator.checkedTranslation(
                    sentence,
                    from: word.sourceLanguage,
                    to: word.targetLanguage,
                )
            } catch {
                try Task.checkCancellation()
                Self.logger.notice("Example translation unavailable: \(error, privacy: .private)")
            }
        }
        try Task.checkCancellation()
        try await self.vocabulary.saveExample(for: word, sentence: sentence, translation: translation)
    }
}
