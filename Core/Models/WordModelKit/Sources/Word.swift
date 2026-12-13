public import Foundation
public import SQLiteData

@Table("words")
public struct Word: Identifiable, Hashable, Sendable {

    public let id: UUID

    public var packID: UUID?

    public var term: String

    public var translation: String

    public var sourceLanguage: Locale.Language

    public var targetLanguage: Locale.Language

    public var isArchived: Bool

    @Column(as: Date.SecondsRepresentation.self) public var createdAt: Date

    @Column(as: Date.SecondsRepresentation.self) public var updatedAt: Date

    /// When the word last became mastered; `nil` while it's new or being learned. Statistics count these.
    @Column(as: Date.SecondsRepresentation?.self) public var masteredAt: Date?

    public var memory: Memory

    public init(id: UUID = UUID(),
                term: String,
                translation: String,
                sourceLanguage: Locale.Language,
                targetLanguage: Locale.Language,
                isArchived: Bool = false,
                createdAt: Date = Date(),
                updatedAt: Date = Date(),
                masteredAt: Date? = nil,
                memory: Memory? = nil) {
        self.id = id
        self.term = term
        self.translation = translation
        self.sourceLanguage = sourceLanguage
        self.targetLanguage = targetLanguage
        self.isArchived = isArchived
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.masteredAt = masteredAt
        self.memory = memory ?? Memory(dueAt: createdAt)
    }

    public var stage: Stage {
        self.memory.stage
    }

}
