public import Foundation
public import SQLiteData
public import WordModelKit

public struct PackSnapshot: Sendable, Equatable {
    public let pack: WordPack
    public let words: [Word]
    public let examples: [UUID: WordExample]

    public init(_ id: UUID, in db: Database) throws {
        guard let pack = try WordPack.find(id).fetchOne(db) else {
            throw WordPackDocument.Failure.unavailable
        }
        self.pack = pack
        let words = Word.where { $0.packID.eq(id) }
        self.words = try words.order { ($0.createdAt, $0.id) }.fetchAll(db)
        self.examples = try Dictionary(uniqueKeysWithValues: WordExample.where { $0.wordID.in(words.select(\.id)) }
            .fetchAll(db).map { ($0.wordID, $0) })
    }

    public func document() throws -> WordPackDocument {
        let theme = WordPack.theme(starterKey: self.pack.starterKey, title: self.pack.title)
        return try WordPackDocument(
            title: self.pack.title,
            color: self.pack.color ?? theme.0,
            icon: self.pack.icon ?? theme.1,
            author: self.pack.author,
            learn: self.pack.learn,
            speak: self.pack.speak,
            reminders: self.pack.times.isEmpty ? nil : self.pack.times,
            cards: self.words.map { word in
                let example = self.examples[word.id]
                return .init(
                    word: word.term,
                    translation: word.translation,
                    example: example?.sentence,
                    exampleTranslation: example?.translation,
                )
            },
        )
    }
}
