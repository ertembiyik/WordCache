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

    static func interleaved(_ words: [Word]) -> [Word] {
        var offsets = [WordPack.ID: Int]()
        var rounds = [[Word]]()
        for word in words {
            guard let id = word.packID else {
                continue
            }
            let offset = offsets[id, default: 0]
            if offset == rounds.count {
                rounds.append([])
            }
            rounds[offset].append(word)
            offsets[id] = offset + 1
        }
        return rounds.flatMap { $0 }
    }

    public var isEmpty: Bool {
        self.words.isEmpty
    }

}
