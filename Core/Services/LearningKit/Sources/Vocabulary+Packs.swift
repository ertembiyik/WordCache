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
                           moving: [Word] = [],
                           existing: Set<UUID> = []) async throws -> PackSnapshot {
        let pack = WordPack(
            document: document,
            origin: origin,
            starterKey: starterKey,
            shareID: shareID,
            remindersEnabled: remindersEnabled,
        )
        return try await self.writePack { db in
            try Self.insertPack(pack, cards: document.cards, moving: moving, existing: existing, in: db)
        }
    }

    public func importStarterPacks(_ starters: [StarterPack]) async throws -> [PackSnapshot] {
        try await self.writePacks { db in
            try starters.map { starter in
                try Task.checkCancellation()
                let pack = WordPack(document: starter.document, origin: .starter, starterKey: starter.id)
                return try Self.insertPack(pack, cards: starter.document.cards, in: db)
            }
        }
    }

    private static func insertPack(_ pack: WordPack,
                                   cards: [WordPackDocument.Card],
                                   moving: [Word] = [],
                                   existing: Set<UUID> = [],
                                   in db: Database) throws -> (UUID, [UUID]) {
        if let shareID = pack.shareID, let found = try WordPack.where({ $0.shareID.eq(shareID) }).fetchOne(db) {
            return (found.id, [])
        }
        if let starterKey = pack.starterKey,
           let found = try WordPack
               .where({ $0.starterKey.eq(starterKey) }).fetchAll(db)
               .first(where: { StarterPack.matches($0, key: starterKey, learn: pack.learn, speak: pack.speak) }) {
            return (found.id, [])
        }
        try WordPack.insert { pack }.execute(db)
        try Self.assign(moving, to: pack.id, in: db)
        try Self.attach(existing, to: pack, in: db)
        return (pack.id, try Self.insert(cards, into: pack, in: db))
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
        let snapshots = try await self.writePacks { db in [try change(db)] }
        guard let snapshot = snapshots.first else {
            throw WordPackDocument.Failure.unavailable
        }
        return snapshot
    }

    private func writePacks(_ changes: @Sendable (Database) throws -> [(UUID, [UUID])]) async throws -> [PackSnapshot] {
        let (snapshots, added) = try await self.database.write { db in
            try Task.checkCancellation()
            let packs = try changes(db)
            let snapshots = try packs.map { id, _ in
                try Task.checkCancellation()
                let snapshot = try PackSnapshot(id, in: db)
                _ = try snapshot.document()
                return snapshot
            }
            return (snapshots, packs.flatMap { $0.1 })
        }
        for id in added { self.additions.continuation.yield(id) }
        return snapshots
    }

    public func assign(_ word: Word, to packID: UUID?) async throws {
        try await self.assign([word], to: packID)
    }

    public func assign(_ words: [Word], to packID: UUID?) async throws {
        try await self.database.write { db in
            try Task.checkCancellation()
            try Self.assign(words, to: packID, in: db)
            if let packID {
                _ = try PackSnapshot(packID, in: db).document()
            }
        }
    }

    private static func assign(_ words: [Word], to packID: UUID?, in db: Database) throws {
        guard !words.isEmpty else {
            return
        }
        let ids = words.map(\.id)
        let rows = Word.where { $0.id.in(ids) }
        let current = try Dictionary(uniqueKeysWithValues: rows.fetchAll(db).map { ($0.id, $0) })
        guard words.allSatisfy({ word in
            guard let saved = current[word.id] else {
                return false
            }
            return !saved.isArchived && saved.packID == word.packID && saved.term == word.term &&
                saved.translation == word.translation && saved.sourceLanguage == word.sourceLanguage &&
                saved.targetLanguage == word.targetLanguage
        }) else {
            throw WordPackDocument.Failure.changed
        }
        if let packID {
            guard let pack = try WordPack.find(packID).fetchOne(db) else {
                throw WordPackDocument.Failure.unavailable
            }
            let members = try Word.where { $0.packID.eq(packID) }.fetchAll(db)
            var seen = Set(members.map { [$0.term, $0.translation] })
            for word in words where word.packID != packID {
                guard word.sourceLanguage.id == Locale.Language(identifier: pack.learn).id,
                      word.targetLanguage.id == Locale.Language(identifier: pack.speak).id,
                      seen.insert([word.term, word.translation]).inserted else {
                    throw WordPackDocument.Failure.invalid
                }
            }
        }
        let changed = words.filter { $0.packID != packID }.map(\.id)
        let now = Date()
        try Word.where { $0.id.in(changed) }.update {
            $0.packID = #bind(packID)
            $0.updatedAt = Date.SecondsRepresentation(queryOutput: now)
        }.execute(db)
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
