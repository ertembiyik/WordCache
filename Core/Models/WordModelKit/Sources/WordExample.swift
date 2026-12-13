public import Foundation
public import SQLiteData

@Table("examples")
public struct WordExample: Sendable, Equatable {
    public enum Source: String, QueryBindable, Sendable {
        case generated
        case imported
    }

    @Column(primaryKey: true) public let wordID: Word.ID
    // Removing the text syncs the decision, so another device won't regenerate it.
    public var sentence: String?
    public var translation: String?
    public let source: Source
    @Column(as: Date.SecondsRepresentation.self) public let createdAt: Date

    public init(wordID: Word.ID, sentence: String, translation: String?, source: Source = .generated, createdAt: Date = Date()) {
        self.wordID = wordID
        self.sentence = sentence
        self.translation = translation
        self.source = source
        self.createdAt = createdAt
    }
}
