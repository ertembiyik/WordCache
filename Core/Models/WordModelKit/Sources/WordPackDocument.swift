public import Foundation

public struct WordPackDocument: Codable, Hashable, Sendable {
    public enum Failure: Error, Equatable {
        case invalid
        case oversized
        case unavailable
        case changed
    }

    public struct Card: Codable, Hashable, Sendable {
        public let word: String
        public let translation: String
        public let example: String?
        public let exampleTranslation: String?

        public init(word: String, translation: String, example: String? = nil, exampleTranslation: String? = nil) {
            self.word = word
            self.translation = translation
            self.example = example
            self.exampleTranslation = exampleTranslation
        }

        public func validate() throws {
            guard valid(self.word, 200),
                  valid(self.translation, 200),
                  self.example.map({ valid($0, 300) }) ?? true,
                  self.exampleTranslation.map({ self.example != nil && valid($0, 300) }) ?? true else {
                throw Failure.invalid
            }
        }
    }

    public static let byteLimit = 256 * 1024
    public let wordcache: Int
    public let title: String
    public let color: WordPack.Tint?
    public let icon: WordPack.Icon?
    public let author: String?
    public let learn: String
    public let speak: String
    public let reminders: [String]?
    public let cards: [Card]

    public init(title: String,
                color: WordPack.Tint? = nil,
                icon: WordPack.Icon? = nil,
                author: String? = nil,
                learn: String,
                speak: String,
                reminders: [String]? = nil,
                cards: [Card]) throws {
        self.wordcache = 1
        self.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        self.color = color
        self.icon = icon
        self.author = author
        self.learn = learn
        self.speak = speak
        self.reminders = reminders
        self.cards = cards
        let times = reminders ?? []
        guard valid(self.title, 80),
              author.map({ valid($0, 60) }) ?? true,
              [learn, speak].allSatisfy({ $0.wholeMatch(of: /[A-Za-z0-9-]{2,35}/) != nil }),
              times.count <= 2,
              times.allSatisfy({ $0.wholeMatch(of: /([01][0-9]|2[0-3]):[0-5][0-9]/) != nil }),
              (1...500).contains(cards.count) else {
            throw Failure.invalid
        }
        try cards.forEach { try $0.validate() }
        _ = try self.data()
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        guard try values.decode(Int.self, forKey: .wordcache) == 1 else {
            throw Failure.invalid
        }
        try self.init(
            title: values.decode(String.self, forKey: .title),
            color: values.decodeIfPresent(WordPack.Tint.self, forKey: .color),
            icon: values.decodeIfPresent(WordPack.Icon.self, forKey: .icon),
            author: values.decodeIfPresent(String.self, forKey: .author),
            learn: values.decode(String.self, forKey: .learn),
            speak: values.decode(String.self, forKey: .speak),
            reminders: values.decodeIfPresent([String].self, forKey: .reminders),
            cards: values.decode([Card].self, forKey: .cards),
        )
    }

    public static func decode(_ data: Data) throws -> Self {
        guard data.count <= Self.byteLimit else {
            throw Failure.oversized
        }
        guard String(data: data, encoding: .utf8) != nil else {
            throw Failure.invalid
        }
        return try JSONDecoder().decode(Self.self, from: data)
    }

    public func data() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.withoutEscapingSlashes]
        let data = try encoder.encode(self)
        guard data.count <= Self.byteLimit else {
            throw Failure.oversized
        }
        return data
    }
}

private func valid(_ value: String, _ limit: Int) -> Bool {
    !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && value.unicodeScalars.count <= limit
}
