public import Foundation
import FSRS
public import WordModelKit

/// FSRS-6 with its default weights and short-term steps: a forgotten word comes back in a minute, then in ten.
public struct Scheduler: Sendable {

    private let fsrs = FSRS(parameters: FSRSParameters(
        requestRetention: 0.9,
        w: FSRSDefaults.defaultWv6,
        enableFuzz: true,
        enableShortTerm: true,
        learningSteps: ["1m", "10m"],
        relearningSteps: ["10m"],
    ))

    public init() { }

    /// The word after the answer and the review that records it.
    public func grade(_ word: Word, _ grade: Grade, at date: Date) throws -> (word: Word, review: Review) {
        let rating: Rating =
            switch grade {
            case .forgot:
                .again
            case .remembered:
                .good
            }
        let result = try self.fsrs.next(card: Card(memory: word.memory), now: date, grade: rating)

        var graded = word
        graded.memory = Memory(card: result.card)
        graded.updatedAt = date

        let review = Review(
            wordID: word.id,
            grade: grade,
            stateBefore: word.memory.state,
            reviewedAt: date,
            elapsedDays: result.log.elapsedDays,
            scheduledDays: result.card.scheduledDays,
        )
        return (graded, review)
    }

}

extension Card {

    init(memory: Memory) {
        self.init(
            due: memory.dueAt,
            stability: memory.stability,
            difficulty: memory.difficulty,
            elapsedDays: memory.elapsedDays,
            scheduledDays: memory.scheduledDays,
            learningSteps: memory.learningSteps,
            reps: memory.reps,
            lapses: memory.lapses,
            state: CardState(rawValue: memory.state.rawValue) ?? .new,
            lastReview: memory.lastReviewedAt,
        )
    }

}

extension Memory {

    init(card: Card) {
        self.init(
            state: MemoryState(rawValue: card.state.rawValue) ?? .new,
            dueAt: card.due,
            stability: card.stability,
            difficulty: card.difficulty,
            elapsedDays: card.elapsedDays,
            scheduledDays: card.scheduledDays,
            learningSteps: card.learningSteps,
            reps: card.reps,
            lapses: card.lapses,
            lastReviewedAt: card.lastReview,
        )
    }

}
