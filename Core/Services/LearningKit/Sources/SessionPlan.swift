public import WordModelKit

/// Which words a practice session shows: mix new words into overdue reviews.
public struct SessionPlan: Equatable, Sendable {

    public let words: [Word]

    public internal(set) var examples = [Word.ID: WordExample]()

    /// Due words left out because the session is full.
    public let dueRemaining: Int

    public init(due: [Word], unstudied: [Word], introducedToday: Int, settings: AppSettings) {
        let size = settings.cardsPerSession
        let allowance = max(settings.newWordsPerDay - introducedToday, 0)
        let reserved = (size + 2) / 4
        let count = min(unstudied.count, allowance, max(reserved, size - due.count))
        var words = Array(due.prefix(size - count))
        self.dueRemaining = due.count - words.count
        let total = words.count + count
        let additions = Self.additions(from: unstudied, count: count)
        for (index, word) in additions.enumerated() {
            let position = min(1 + index * total / count, words.count)
            words.insert(word, at: position)
        }
        self.words = words
    }

    /// Alternate recent personal captures with the oldest waiting words, preserving pack order.
    private static func additions(from waiting: [Word], count: Int) -> [Word] {
        let recent = waiting.reversed().lazy.filter { $0.packID == nil }.prefix((count + 1) / 2)
        let ids = Set(recent.map(\.id))
        var additions = Array(waiting.lazy.filter { !ids.contains($0.id) }.prefix(count - ids.count))
        for (index, word) in recent.enumerated() {
            additions.insert(word, at: index * 2)
        }
        return additions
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

    public func reversedWordIDs() -> Set<Word.ID> {
        let count = self.words.count
        guard count > 1 else {
            return self.words.first.map { $0.memory.state != .new && Bool.random() ? [$0.id] : [] } ?? []
        }
        return Set(self.words.shuffled().prefix(count / 2).map(\.id))
    }

    public var isEmpty: Bool {
        self.words.isEmpty
    }

}
