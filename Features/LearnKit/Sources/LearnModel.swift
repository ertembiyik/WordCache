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
        let words: [Word]
        var score = 0
    }

    struct Summary {
        let score: Int
        let total: Int
        let message: String
    }

    private(set) var phase = Phase.loading

    var error: any Error?

    /// Answers still being saved; the summary waits for them so reminders count every review.
    @ObservationIgnored private var savingGrades = [Task<Void, Never>]()

    @ObservationIgnored
    @Injected(\Container.vocabulary) private var vocabulary

    @ObservationIgnored
    @Injected(\Container.reminders) private var reminders

    func load() async {
        do {
            let plan = try await self.vocabulary.sessionPlan()
            if plan.isEmpty {
                self.phase = .caughtUp(try await self.vocabulary.stats())
            } else {
                self.phase = .session(Session(words: plan.words))
            }
        } catch {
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
        self.phase = .session(session)

        self.savingGrades.append(Task {
            do {
                try await self.vocabulary.grade(word, grade)
            } catch {
                self.error = error
            }
        })
    }

    func finish() async {
        guard case .session(let session) = self.phase else {
            return
        }

        for task in self.savingGrades {
            await task.value
        }
        self.savingGrades = []

        self.phase = .summary(Summary(
            score: session.score,
            total: session.words.count,
            message: Self.message(score: session.score, total: session.words.count),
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
