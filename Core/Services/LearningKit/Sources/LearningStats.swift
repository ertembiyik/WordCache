public import Foundation

/// What the Learn tab says about the selected language when there's no session to show.
public struct LearningStats: Equatable, Sendable {

    public let wordCount: Int

    public let nextReviewAt: Date?

    public init(wordCount: Int, nextReviewAt: Date?) {
        self.wordCount = wordCount
        self.nextReviewAt = nextReviewAt
    }

}
