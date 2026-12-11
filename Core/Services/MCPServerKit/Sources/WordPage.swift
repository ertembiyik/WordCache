/// One page of a list of words, with what a client needs to ask for the next.
struct WordPage: Codable, Equatable, Sendable {

    static let defaultLimit = 50

    static let limitRange = 1...200

    /// Every word that matches, on all pages.
    let total: Int

    let offset: Int

    let hasMore: Bool

    /// Pass as `offset` for the next page; nil on the last.
    let nextOffset: Int?

    let words: [WordRecord]

    enum CodingKeys: String, CodingKey {
        case total
        case offset
        case hasMore = "has_more"
        case nextOffset = "next_offset"
        case words
    }

    init(total: Int, offset: Int, words: [WordRecord]) {
        self.total = total
        self.offset = offset
        self.words = words
        let end = offset + words.count
        self.hasMore = end < total
        self.nextOffset = end < total ? end : nil
    }

}
