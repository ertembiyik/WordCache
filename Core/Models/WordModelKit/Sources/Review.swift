public import Foundation
public import SQLiteData

/// One answer in a practice session. Streaks, today's new-word count and future FSRS optimisation read these.
@Table("reviews")
public struct Review: Identifiable, Hashable, Sendable {

    public let id: UUID

    public var wordID: Word.ID

    public var grade: Grade

    public var stateBefore: MemoryState

    @Column(as: Date.SecondsRepresentation.self) public var reviewedAt: Date

    public var elapsedDays: Double

    public var scheduledDays: Double

    public init(id: UUID = UUID(),
                wordID: Word.ID,
                grade: Grade,
                stateBefore: MemoryState,
                reviewedAt: Date,
                elapsedDays: Double,
                scheduledDays: Double) {
        self.id = id
        self.wordID = wordID
        self.grade = grade
        self.stateBefore = stateBefore
        self.reviewedAt = reviewedAt
        self.elapsedDays = elapsedDays
        self.scheduledDays = scheduledDays
    }

}
