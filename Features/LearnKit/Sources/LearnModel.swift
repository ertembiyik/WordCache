import ComponentKit
import ExamplesKit
import FactoryKit
import Foundation
import LearningKit
import Observation
import RemindersKit
import WordModelKit

/// One practice round over today's plan: grade each card, then a summary; the database stays the source of truth.
@MainActor
@Observable
final class LearnModel {

    enum Phase {
        case loading
        /// Nothing to practise right now.
        case caughtUp(LearningStats)
        case session(Session)
        case summary(Summary)
    }

    struct Session {
        /// Identifies the round, so a new round with the same words still resets the card stack.
        let id = UUID()
        var words: [Word] {
            didSet {
                // Archiving or deleting a card can bring two matching tints together.
                self.tints = CardTint.spread(over: self.words.map(\.id))
            }
        }

        var examples: [Word.ID: FlashcardExample]

        let reversedIDs: Set<Word.ID>
        private(set) var tints: [Word.ID: CardTint]
        var score = 0
        var answered = 0

        init(plan: SessionPlan) {
            self.words = plan.words
            self.examples = [:]
            for word in plan.words {
                self.examples[word.id] = Self.example(for: word, from: plan.examples[word.id])
            }
            self.reversedIDs = plan.reversedWordIDs()
            self.tints = CardTint.spread(over: plan.words.map(\.id))
        }

        static func example(for word: Word, from example: WordExample?) -> FlashcardExample? {
            guard let example, let sentence = example.sentence else {
                return nil
            }
            let matcher = WordMatcher(language: word.sourceLanguage.languageCode?.identifier ?? "", term: word.term)
            var text = AttributedString(sentence)
            if let match = matcher.range(in: sentence), let range = Range(match, in: text) {
                text[range].inlinePresentationIntent = .stronglyEmphasized
            }
            return FlashcardExample(
                text: text,
                translation: example.translation,
            )
        }

    }

    struct Summary {
        let score: Int
        let total: Int
        let message: String
        let canReplay: Bool
    }

    let packID: UUID?
    var selection = Set<UUID>()
    private var packIDs: Set<UUID> {
        if let packID = self.packID {
            return [packID]
        }
        return self.selection
    }

    @ObservationIgnored private var request = UUID()

    init(packID: UUID? = nil) {
        self.packID = packID
    }

    private(set) var phase = Phase.loading

    var error: any Error?

    /// Answers still being saved; the summary waits for them so reminders count every review.
    @ObservationIgnored private var savingGrades = [Task<Void, Never>]()

    @ObservationIgnored
    @Injected(\Container.vocabulary) private var vocabulary

    @ObservationIgnored
    @Injected(\Container.reminders) private var reminders

    @ObservationIgnored
    @Injected(\Container.exampleQueue) private var exampleQueue

    func prioritizeExamples() {
        guard case .session(let session) = self.phase else {
            return
        }
        let upcoming = session.words.dropFirst(session.answered).prefix(3)
        self.exampleQueue.prioritize(upcoming.filter { session.examples[$0.id] == nil }.map(\.id))
    }

    func load() async {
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
        } catch {
            guard self.request == request, !Task.isCancelled else {
                return
            }
            self.error = error
        }
    }

    /// Counts the answer at once and saves it off the main actor, so the next card never waits for the database.
    func grade(_ word: Word, _ grade: Grade) {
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

    func refreshExamples(_ examples: [WordExample], round: UUID) {
        guard case .session(var session) = self.phase, session.id == round else {
            return
        }
        let byID = Dictionary(uniqueKeysWithValues: examples.map { ($0.wordID, $0) })
        for word in session.words {
            session.examples[word.id] = Session.example(for: word, from: byID[word.id])
        }
        self.phase = .session(session)
    }

    func removeExample(for word: Word) {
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
    func remove(_ word: Word, deleting: Bool) async {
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
        } else if session.answered == session.words.count {
            await self.finish()
        }
    }

    func finish() async {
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
        if !self.packIDs.isEmpty {
            do {
                canReplay = try await !self.vocabulary.sessionPlan(packIDs: self.packIDs).isEmpty
            } catch { self.error = error }
        }
        guard self.request == request else {
            return
        }
        self.phase = .summary(Summary(
            score: session.score,
            total: session.words.count,
            message: Self.message(score: session.score, total: session.words.count),
            canReplay: canReplay,
        ))
        await self.reminders.reschedule()
    }

    private static func message(score: Int, total: Int) -> String {
        let ratio = Double(score) / Double(max(total, 1))
        let messages: [String] =
            switch ratio {
            case 1:
                [
                    LearnKitStrings.Learn.Message.perfect1,
                    LearnKitStrings.Learn.Message.perfect2,
                    LearnKitStrings.Learn.Message.perfect3,
                ]

            case 0.7...:
                [LearnKitStrings.Learn.Message.good1, LearnKitStrings.Learn.Message.good2, LearnKitStrings.Learn.Message.good3]

            case 0.4..<0.7:
                [LearnKitStrings.Learn.Message.okay1, LearnKitStrings.Learn.Message.okay2, LearnKitStrings.Learn.Message.okay3]

            default:
                [LearnKitStrings.Learn.Message.low1, LearnKitStrings.Learn.Message.low2, LearnKitStrings.Learn.Message.low3]
            }
        return messages.randomElement() ?? LearnKitStrings.Learn.Message.good1
    }

}
