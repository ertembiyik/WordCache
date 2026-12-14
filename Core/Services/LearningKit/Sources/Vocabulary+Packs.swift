public import Foundation
import SQLiteData
public import WordModelKit

extension Vocabulary {
    public func snapshot(_ id: UUID) async throws -> PackSnapshot {
        try await self.database.read { try PackSnapshot(id, in: $0) }
    }

    public func sharedPack(_ shareID: String) async throws -> WordPack? {
        try await self.database.read { db in try WordPack.where { $0.shareID.eq(shareID) }.fetchOne(db) }
    }

    @discardableResult
    public func importPack(_ document: WordPackDocument,
                           origin: WordPack.Origin = .own,
                           starterKey: String? = nil,
                           shareID: String? = nil,
                           remindersEnabled: Bool = false,
                           moving: Word? = nil,
                           existing: Set<UUID> = []) async throws -> PackSnapshot {
        let pack = WordPack(
            document: document,
            origin: origin,
            starterKey: starterKey,
            shareID: shareID,
            remindersEnabled: remindersEnabled,
        )
        return try await self.writePack { db in
            if let shareID, let found = try WordPack.where({ $0.shareID.eq(shareID) }).fetchOne(db) {
                return (found.id, [])
            }
            if let starterKey,
               let found = try WordPack
                   .where({ $0.starterKey.eq(starterKey) }).fetchAll(db)
                   .first(where: { StarterPack.matches($0, key: starterKey, learn: pack.learn, speak: pack.speak) }) {
                return (found.id, [])
            }
            try WordPack.insert { pack }.execute(db)
            if let moving {
                try Self.assign(moving, to: pack.id, in: db)
            }
            try Self.attach(existing, to: pack, in: db)
            return (pack.id, try Self.insert(document.cards, into: pack, in: db))
        }
    }

    @discardableResult
    public func updatePack(_ snapshot: PackSnapshot,
                           title: String,
                           author: String?,
                           times: [String],
                           color: WordPack.Tint? = nil,
                           icon: WordPack.Icon? = nil,
                           attach: Set<UUID> = [],
                           remove: Set<UUID> = [],
                           add: [WordPackDocument.Card] = []) async throws -> PackSnapshot {
        try await self.writePack { db in
            try Self.check(snapshot, in: db)
            var pack = snapshot.pack
            guard pack.origin == .own,
                  times.count <= 2,
                  remove.isSubset(of: snapshot.words.map(\.id)) else {
                throw WordPackDocument.Failure.invalid
            }
            pack.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
            pack.author = author
            pack.color = color ?? pack.color
            pack.icon = icon ?? pack.icon
            if pack.times != times {
                pack.remindersEnabled = false
            }
            pack.firstTime = times.first
            pack.secondTime = times.dropFirst().first
            try WordPack.update(pack).execute(db)
            try Word.where { $0.id.in(Array(remove)) }.update { $0.packID = #bind(nil) }.execute(db)
            try Self.attach(attach, to: pack, in: db)
            return (pack.id, try Self.insert(add, into: pack, in: db))
        }
    }

    public func setPackReminders(_ enabled: Bool, pack: WordPack) async throws {
        try await self.database.write { db in
            guard var current = try WordPack.find(pack.id).fetchOne(db),
                  current.times == pack.times else {
                throw WordPackDocument.Failure.changed
            }
            current.remindersEnabled = enabled && !current.times.isEmpty
            try WordPack.update(current).execute(db)
        }
    }

    @discardableResult
    public func editCard(_ id: UUID, in snapshot: PackSnapshot, card: WordPackDocument.Card) async throws -> PackSnapshot {
        try await self.writePack { db in
            try Self.check(snapshot, in: db)
            guard snapshot.pack.origin == .own,
                  var word = snapshot.words.first(where: { $0.id == id }) else {
                throw WordPackDocument.Failure.invalid
            }
            try card.validate()
            word.term = card.word
            word.translation = card.translation
            word.updatedAt = Date()
            try Word.update(word).execute(db)
            try WordExample.find(id).delete().execute(db)
            try ExampleAttempt.find(id).delete().execute(db)
            try Self.saveExample(card, id: id, in: db)
            return (snapshot.pack.id, [id])
        }
    }

    public func deletePack(_ snapshot: PackSnapshot, deleteWords: Bool) async throws {
        try await self.database.write { db in
            try Self.check(snapshot, in: db)
            guard snapshot.pack.deleteToken == nil else {
                throw WordPackDocument.Failure.invalid
            }
            let words = Word.where { $0.packID.eq(snapshot.pack.id) }
            if deleteWords {
                try words.delete().execute(db)
            } else {
                try words.update { $0.packID = #bind(nil) }.execute(db)
            }
            try WordPack.find(snapshot.pack.id).delete().execute(db)
        }
    }

    private static func check(_ snapshot: PackSnapshot, in db: Database) throws {
        guard try PackSnapshot(snapshot.pack.id, in: db) == snapshot else {
            throw WordPackDocument.Failure.changed
        }
    }

    private func writePack(_ change: @Sendable (Database) throws -> (UUID, [UUID])) async throws -> PackSnapshot {
        let (snapshot, added) = try await self.database.write { db in
            try Task.checkCancellation()
            let (id, added) = try change(db)
            let result = try PackSnapshot(id, in: db)
            _ = try result.document()
            return (result, added)
        }
        for id in added { self.additions.continuation.yield(id) }
        return snapshot
    }

    public func assign(_ word: Word, to packID: UUID?) async throws {
        try await self.database.write { db in
            try Task.checkCancellation()
            try Self.assign(word, to: packID, in: db)
            if let packID {
                _ = try PackSnapshot(packID, in: db).document()
            }
        }
    }

    private static func assign(_ word: Word, to packID: UUID?, in db: Database) throws {
        guard var current = try Word.find(word.id).fetchOne(db),
              !current.isArchived,
              current.packID == word.packID,
              current.term == word.term,
              current.translation == word.translation else {
            throw WordPackDocument.Failure.changed
        }
        if let packID {
            guard let pack = try WordPack.find(packID).fetchOne(db),
                  current.sourceLanguage.id == Locale.Language(identifier: pack.learn).id,
                  current.targetLanguage.id == Locale.Language(identifier: pack.speak).id,
                  try Word.where({
                      $0.packID.eq(packID) && $0.term.eq(word.term) && $0.translation.eq(word.translation)
                  }).fetchCount(db) == 0 else {
                throw WordPackDocument.Failure.invalid
            }
        }
        current.packID = packID
        current.updatedAt = Date()
        try Word.update(current).execute(db)
    }

    private static func attach(_ ids: Set<UUID>, to pack: WordPack, in db: Database) throws {
        guard !ids.isEmpty else {
            return
        }
        let available = Word.where {
            $0.id.in(Array(ids)) && $0.packID.is(nil) && !$0.isArchived
                && $0.sourceLanguage.eq(Locale.Language(identifier: pack.learn))
                && $0.targetLanguage.eq(Locale.Language(identifier: pack.speak))
        }
        guard try available.fetchCount(db) == ids.count else {
            throw WordPackDocument.Failure.changed
        }
        try available.update { $0.packID = #bind(pack.id) }.execute(db)
    }

    private static func insert(_ cards: [WordPackDocument.Card], into pack: WordPack, in db: Database) throws -> [UUID] {
        guard !cards.isEmpty else {
            return []
        }
        let existing = try Word.where { $0.packID.eq(pack.id) }.fetchAll(db)
        var seen = Set(existing.map { [$0.term, $0.translation] })
        var added = [UUID]()
        let start = Date()
        for card in cards where seen.insert([card.word, card.translation]).inserted {
            try card.validate()
            let date = start.addingTimeInterval(Double(added.count) / 1000000)
            var word = Word(
                term: card.word,
                translation: card.translation,
                sourceLanguage: Locale.Language(identifier: pack.learn),
                targetLanguage: Locale.Language(identifier: pack.speak),
                createdAt: date,
                updatedAt: date,
            )
            word.packID = pack.id
            try Word.insert { word }.execute(db)
            try Self.saveExample(card, id: word.id, in: db)
            added.append(word.id)
        }
        return added
    }

    private static func saveExample(_ card: WordPackDocument.Card, id: UUID, in db: Database) throws {
        guard let example = card.example else {
            return
        }
        try WordExample.insert { WordExample(
            wordID: id,
            sentence: example,
            translation: card.exampleTranslation,
            source: .imported,
        ) }.execute(db)
    }
}
