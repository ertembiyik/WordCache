public import WordModelKit

/// Which words a practice session shows: everything due first, then new words while today's allowance lasts.
public struct SessionPlan: Equatable, Sendable {

    public let words: [Word]

    public internal(set) var examples = [Word.ID: WordExample]()

    /// Due words left out because the session is full.
    public let dueRemaining: Int

    public init(due: [Word], unstudied: [Word], introducedToday: Int, settings: AppSettings) {
        let size = settings.cardsPerSession
        let dueWords = Array(due.prefix(size))
        let newAllowance = max(settings.newWordsPerDay - introducedToday, 0)
        let newWords = unstudied.prefix(min(newAllowance, size - dueWords.count))
        self.words = dueWords + newWords
        self.dueRemaining = due.count - dueWords.count
    }

    public var isEmpty: Bool {
        self.words.isEmpty
    }

}
