import FactoryKit
public import Foundation
public import Observation
import OSLog
public import WordModelKit

/// One practice round over today's plan: grade each card, then a summary; the database stays the source of truth.
/// Shared across iPhone, iPad, Mac and Apple Watch so session loading, grading, cancellation and replay rules never diverge.
@MainActor
@Observable
public final class PracticeModel {

    public enum Phase {
        case loading
        /// Nothing to practise right now.
        case caughtUp(LearningStats)
        case session(Session)
        case summary(Summary)
        /// The round couldn't be read; `startRound()` tries again.
        case failed
    }

    public struct Card: Equatable {
        public let word: Word
        public let front: String
        public let back: String
        public let isReversed: Bool
        public let example: WordExample?
        /// 1-based position in the round.
        public let position: Int
        public let total: Int

        public var highlightedExample: AttributedString? {
            guard let sentence = self.example?.sentence else {
                return nil
            }
            let code = self.word.sourceLanguage.languageCode?.identifier ?? ""
            return WordMatcher(language: code, term: self.word.term).highlighted(in: sentence)
        }
    }

    public struct Session {
        /// Identifies the round, so a new round with the same words still resets the card stack.
        public let id = UUID()
        public var words: [Word]
        public var examples: [Word.ID: WordExample]
        public let reversedIDs: Set<Word.ID>
        public var score = 0
        public var answered = 0

        public init(plan: SessionPlan) {
            self.words = plan.words
            self.examples = plan.examples
            self.reversedIDs = plan.reversedWordIDs()
        }

        public var currentCard: Card? {
            guard self.words.indices.contains(self.answered) else {
                return nil
            }
            return self.card(at: self.answered)
        }

        public func card(at index: Int) -> Card {
            let word = self.words[index]
            let isReversed = self.reversedIDs.contains(word.id)
            return Card(
                word: word,
                front: isReversed ? word.translation : word.term,
                back: isReversed ? word.term : word.translation,
                isReversed: isReversed,
                example: self.examples[word.id],
                position: index + 1,
                total: self.words.count,
            )
        }
    }

    public enum ScoreTier: Equatable, Sendable {
        case perfect
        case good
        case okay
        case low

        public init(score: Int, total: Int) {
            let ratio = Double(score) / Double(max(total, 1))
            switch ratio {
            case 1:
                self = .perfect
            case 0.7...:
                self = .good
            case 0.4..<0.7:
                self = .okay
            default:
                self = .low
            }
        }
    }

    public struct Summary: Equatable {
        public let score: Int
        public let total: Int
        public let tier: ScoreTier
        public let canReplay: Bool
        public let messageIndex: Int

        public func pickMessage(from options: [String]) -> String {
            guard !options.isEmpty else {
                return ""
            }
            return options[self.messageIndex % options.count]
        }
    }

    public let packID: UUID?
    public var selection = Set<UUID>()
    public private(set) var phase = Phase.loading
    public var error: any Error?

    /// Part of the screen's loading task id, so a round started by a button is loaded once and cancelled with the screen.
    public private(set) var roundRequest = 0

    /// False while a round has answers or its summary is on screen: reloading would discard progress.
    public var canStartOver: Bool {
        switch self.phase {
        case .loading, .caughtUp, .failed:
            true
        case .session(let session):
            session.answered == 0
        case .summary:
            false
        }
    }

    private var packIDs: Set<UUID> {
        if let packID = self.packID {
            return [packID]
        }
        return self.selection
    }

    @ObservationIgnored private var request = UUID()

    /// Answers still being saved; the summary and reloads wait for them so the next plan counts every review.
    @ObservationIgnored private var savingGrades = [Task<Void, Never>]()

    @ObservationIgnored private let onFinish: (@MainActor () async -> Void)?

    @ObservationIgnored private let vocabulary: Vocabulary

    public init(packID: UUID? = nil,
                vocabulary: Vocabulary? = nil,
                onFinish: (@MainActor () async -> Void)? = nil) {
        self.packID = packID
        self.vocabulary = vocabulary ?? Container.shared.vocabulary()
        self.onFinish = onFinish
    }

    /// Asks for another round from the summary or after a failure. Further taps find it loading and do nothing.
    public func startRound() {
        switch self.phase {
        case .summary, .failed:
            self.phase = .loading
            self.roundRequest += 1

        case .loading, .caughtUp, .session:
            break
        }
    }

    public func load() async {
        let request = UUID()
        self.request = request
        let ids = self.packIDs
        self.phase = .loading
        for task in self.savingGrades {
            await task.value
        }
        guard self.request == request, !Task.isCancelled else {
            return
        }
        self.savingGrades = []
        do {
            let plan = try await self.vocabulary.sessionPlan(packIDs: ids)
            let phase: Phase =
                if plan.isEmpty {
                    .caughtUp(try await self.vocabulary.stats(packIDs: ids))
                } else {
                    .session(Session(plan: plan))
                }
            guard self.request == request, !Task.isCancelled else {
                return
            }
            self.phase = phase
        } catch is CancellationError {
            return
        } catch {
            guard self.request == request, !Task.isCancelled else {
                return
            }
            Logger.practice.error("Couldn't load a round: \(error, privacy: .public)")
            self.phase = .failed
        }
    }

    /// Counts the answer at once and saves it off the main actor, so the next card never waits for the database.
    public func grade(_ word: Word, _ grade: Grade) {
        guard case .session(var session) = self.phase else {
            return
        }

        if grade == .remembered {
            session.score += 1
        }
        session.answered += 1
        self.phase = .session(session)

        self.savingGrades.append(Task {
            do {
                try await self.vocabulary.grade(word, grade)
            } catch {
                self.error = error
            }
        })
    }

    /// Grades the active card for one-card-at-a-time layouts (such as Apple Watch) and finishes once the last card is answered.
    public func gradeCurrent(_ grade: Grade) async {
        guard case .session(let session) = self.phase, let card = session.currentCard else {
            return
        }
        self.grade(card.word, grade)
        if case .session(let updated) = self.phase, updated.currentCard == nil {
            await self.finish()
        }
    }

    public func refreshExamples(_ examples: [WordExample], round: UUID) {
        guard case .session(var session) = self.phase, session.id == round else {
            return
        }
        let byID = Dictionary(uniqueKeysWithValues: examples.map { ($0.wordID, $0) })
        for word in session.words {
            session.examples[word.id] = byID[word.id]
        }
        self.phase = .session(session)
    }

    public func removeExample(for word: Word) {
        guard case .session(var session) = self.phase else {
            return
        }
        do {
            try self.vocabulary.removeExample(for: word.id)
            session.examples[word.id] = nil
            self.phase = .session(session)
        } catch {
            self.error = error
        }
    }

    /// Takes the card out of the round and the word out of practice: archived, or deleted for good.
    public func remove(_ word: Word, deleting: Bool) async {
        guard case .session(var session) = self.phase else {
            return
        }

        do {
            if deleting {
                try self.vocabulary.delete([word.id])
            } else {
                try self.vocabulary.setArchived(true, ids: [word.id])
            }
        } catch {
            self.error = error
            return
        }

        session.words.removeAll { $0.id == word.id }
        self.phase = .session(session)
        if session.words.isEmpty {
            await self.load()
        } else if session.answered >= session.words.count {
            await self.finish()
        }
    }

    public func finish() async {
        guard case .session(let session) = self.phase else {
            return
        }

        let request = self.request
        for task in self.savingGrades {
            await task.value
        }
        guard self.request == request else {
            return
        }
        self.savingGrades = []

        var canReplay = true
        do {
            canReplay = try await !self.vocabulary.sessionPlan(packIDs: self.packIDs).isEmpty
        } catch {
            self.error = error
        }
        guard self.request == request else {
            return
        }
        self.phase = .summary(Summary(
            score: session.score,
            total: session.words.count,
            tier: ScoreTier(score: session.score, total: session.words.count),
            canReplay: canReplay,
            messageIndex: Int.random(in: 0..<1000),
        ))
        await self.onFinish?()
    }

}

extension Logger {

    fileprivate static let practice = Logger(subsystem: "com.ertembiyik.WordCache", category: "practice")

}
