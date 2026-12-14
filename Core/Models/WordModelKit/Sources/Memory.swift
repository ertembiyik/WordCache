public import Foundation
public import SQLiteData

/// The spaced-repetition state of one word, stored inline in `words`. LearningKit is its only writer.
@Selection
public struct Memory: Hashable, Sendable {

    /// Anki calls a card mature at a 21-day interval; a word whose memory lasts that long counts as mastered.
    public static let masteredStability: Double = 21

    public var state: MemoryState

    @Column(as: Date.SecondsRepresentation.self) public var dueAt: Date

    public var stability: Double

    public var difficulty: Double

    public var elapsedDays: Double

    public var scheduledDays: Double

    public var learningSteps: Int

    public var reps: Int

    public var lapses: Int

    @Column(as: Date.SecondsRepresentation?.self) public var lastReviewedAt: Date?

    public init(state: MemoryState = .new,
                dueAt: Date,
                stability: Double = 0,
                difficulty: Double = 0,
                elapsedDays: Double = 0,
                scheduledDays: Double = 0,
                learningSteps: Int = 0,
                reps: Int = 0,
                lapses: Int = 0,
                lastReviewedAt: Date? = nil) {
        self.state = state
        self.dueAt = dueAt
        self.stability = stability
        self.difficulty = difficulty
        self.elapsedDays = elapsedDays
        self.scheduledDays = scheduledDays
        self.learningSteps = learningSteps
        self.reps = reps
        self.lapses = lapses
        self.lastReviewedAt = lastReviewedAt
    }

    public var stage: Stage {
        switch self.state {
        case .new:
            .new
        case .learning, .relearning:
            .learning
        case .review:
            self.stability >= Self.masteredStability ? .mastered : .learning
        }
    }

    /// How far the word is from mastered, 0...1, for the stage icon.
    public var mastery: Double {
        switch self.state {
        case .new:
            return 0
        case .learning:
            return self.learningSteps > 0 ? 0.25 : 0.12
        case .relearning:
            return 0.12
        case .review:
            // Give short intervals more visible space as the first successful recalls accumulate.
            let ratio = Swift.min(Swift.max(self.stability / Self.masteredStability, 0), 1)
            return 0.35 + 0.65 * ratio.squareRoot()
        }
    }

}
