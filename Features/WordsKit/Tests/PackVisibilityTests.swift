import CustomDump
import Dependencies
import DependenciesTestSupport
import Foundation
import LearningKit
import SQLiteData
import Testing
import WordModelKit
@testable import WordsKit

@Suite(.timeLimit(.minutes(1)), .dependencies { try $0.bootstrapDatabase() })
struct PackVisibilityTests {
    @Dependency(\.defaultDatabase) private var database

    @Test
    @MainActor
    func `pack search`() throws {
        let catalog = StarterPack.discover(learn: .init(identifier: "en"), speak: .init(identifier: "ru"))
        let karaoke = try #require(catalog.first { $0.id == "karaoke" })
        #expect(karaoke.matches("KARAOKE"))
        #expect(karaoke.matches("chorus"))
        #expect(karaoke.matches("припев"))
        #expect(karaoke.matches(karaoke.topic.title))
        #expect(!karaoke.matches("espresso"))
    }

    @Test
    @MainActor
    func topics() {
        let catalog = StarterPack.discover(learn: .init(identifier: "en"), speak: .init(identifier: "ru"))
        let keys = PackTopic.allCases.flatMap { $0.packs(in: catalog).map(\.id) }
        #expect(Set(keys).count >= 150)
        expectNoDifference(keys.sorted(), catalog.map(\.id).sorted())
        expectNoDifference(PackTopic.food.packs(in: catalog).prefix(3).map(\.id), ["food", "cafe", "cooking"])
        #expect(PackTopic.travel.packs(in: PackTopic.food.packs(in: catalog)).isEmpty)
    }

    @Test
    @MainActor
    func recommendations() throws {
        let learn = Locale.Language(identifier: "en")
        let speak = Locale.Language(identifier: "ru")
        let catalog = StarterPack.discover(learn: learn, speak: speak)
        func row(_ starter: StarterPack, fresh: Int = 0) -> PacksRequest.Row {
            .init(
                pack: WordPack(document: starter.document, origin: .starter, starterKey: starter.id),
                total: starter.document.cards.count,
                fresh: fresh,
                mastered: 0,
            )
        }
        let game = try #require(catalog.first { $0.id == "game-night" })
        let saved = row(game)
        let suggestion = PackDiscovery.next(after: saved.pack.id, rows: [saved])
        #expect(suggestion?.topic == .entertainment)
        #expect(suggestion?.id != game.id)
        let food = try #require(catalog.first { $0.id == "food" })
        let partial = row(food, fresh: 1)
        #expect(PackDiscovery.next(after: partial.pack.id, rows: [partial]) == nil)
        let complete = row(food)
        expectNoDifference(PackDiscovery.next(after: complete.pack.id, rows: [complete])?.id, "cooking")
        let cooking = try #require(catalog.first { $0.id == "cooking" })
        expectNoDifference(PackDiscovery.next(after: complete.pack.id, rows: [complete, row(cooking)])?.id, "cafe")
        let all = catalog.map { row($0) }
        #expect(PackDiscovery(learn: learn, speak: speak, rows: all).featured.isEmpty)
        let reverse = PackDiscovery(learn: speak, speak: learn, rows: all)
        expectNoDifference(reverse.featured.count, 3)
        expectNoDifference(reverse.featured.count + reverse.remaining.count, catalog.count)
        expectNoDifference(Set((reverse.featured + reverse.remaining).map(\.id)), Set(catalog.map(\.id)))
        let lastTwo = PackDiscovery(learn: learn, speak: speak, rows: Array(all.dropLast(2)))
        expectNoDifference(lastTwo.featured.count, 2)
        #expect(lastTwo.remaining.isEmpty)
    }

    @Test
    func membership() async throws {
        let vocabulary = Vocabulary(database: self.database)
        let de = Locale.Language(identifier: "de")
        let en = Locale.Language(identifier: "en")
        let word = try vocabulary.add(term: "Ei", translation: "egg", sourceLanguage: de, targetLanguage: en)
        let graded = try await vocabulary.grade(word, .remembered, at: Date(timeIntervalSince1970: 1_800_000_000))
        let document = try WordPackDocument(
            title: "Food",
            learn: "de",
            speak: "en",
            cards: [.init(word: "Tee", translation: "tea")],
        )
        let first = try await vocabulary.importPack(document, origin: .starter)
        let second = try await vocabulary.importPack(document, origin: .shared)
        try await vocabulary.assign(graded, to: first.pack.id)
        await #expect(throws: WordPackDocument.Failure.changed) {
            try await vocabulary.assign(graded, to: second.pack.id)
        }
        let saved = try await vocabulary.snapshot(first.pack.id)
        let attached = try #require(saved.words.first { $0.id == word.id })
        try await vocabulary.assign(attached, to: second.pack.id)
        let moved = try await vocabulary.snapshot(second.pack.id)
        try await vocabulary.assign(try #require(moved.words.first { $0.id == word.id }), to: nil)
        try vocabulary.setArchived(true, ids: [first.words[0].id])
        try await self.database.read { db in
            let mine = try WordsRequest(language: de, source: .personal, stage: nil).fetch(db)
            expectNoDifference(mine.words.map(\.id), [word.id])
            expectNoDifference(mine.words.first?.memory, graded.memory)
            expectNoDifference(mine.archivedCount, 0)
            let packs = try WordsRequest(language: de, source: .packs, stage: .new).fetch(db)
            expectNoDifference(packs.words.map(\.id), [second.words[0].id])
            expectNoDifference(packs.archivedCount, 1)
            expectNoDifference(packs.counts[.new], 1)
            let source = WordSource.pack(second.pack.id)
            expectNoDifference(WordSource(rawValue: source.rawValue), source)
            let selected = try WordsRequest(language: de, source: source, stage: nil).fetch(db)
            expectNoDifference(selected.words.map(\.id), [second.words[0].id])
            expectNoDifference(selected.archivedCount, 0)
            let archived = try WordsRequest(language: de, source: .pack(first.pack.id), stage: nil).fetch(db)
            expectNoDifference(archived.words.count, 0)
            expectNoDifference(archived.archivedCount, 1)
        }
        let wrong = try vocabulary.add(term: "one", translation: "eins", sourceLanguage: en, targetLanguage: de)
        await #expect(throws: WordPackDocument.Failure.invalid) {
            try await vocabulary.assign(wrong, to: second.pack.id)
        }
    }

    @Test
    func `batch membership preserves progress and rolls back on a stale or incompatible word`() async throws {
        let vocabulary = Vocabulary(database: self.database)
        let de = Locale.Language(identifier: "de")
        let en = Locale.Language(identifier: "en")
        let first = try vocabulary.add(term: "Ei", translation: "egg", sourceLanguage: de, targetLanguage: en)
        let second = try vocabulary.add(term: "Milch", translation: "milk", sourceLanguage: de, targetLanguage: en)
        let graded = try await vocabulary.grade(first, .remembered, at: Date(timeIntervalSince1970: 1_800_000_000))
        let wrong = try vocabulary.add(
            term: "Eis",
            translation: "лёд",
            sourceLanguage: de,
            targetLanguage: .init(identifier: "ru"),
        )
        let document = try WordPackDocument(
            title: "Food",
            learn: "de",
            speak: "en",
            cards: [.init(word: "Tee", translation: "tea")],
        )
        let original = try await vocabulary.importPack(document)
        let destination = original.pack.id
        await #expect(throws: WordPackDocument.Failure.invalid) {
            try await vocabulary.assign([first, wrong], to: destination)
        }
        let untouched = try await vocabulary.snapshot(destination)
        expectNoDifference(untouched, original)
        try await vocabulary.assign([first, second] + original.words, to: destination)
        let assigned = try await vocabulary.snapshot(destination)
        expectNoDifference(assigned.words.count, 3)
        expectNoDifference(assigned.words.first { $0.id == first.id }?.memory, graded.memory)
        await #expect(throws: WordPackDocument.Failure.changed) {
            try await vocabulary.assign(original.words + [first], to: nil)
        }
        let unchanged = try await vocabulary.snapshot(destination)
        expectNoDifference(unchanged, assigned)

        let moved = try await vocabulary.importPack(document, moving: assigned.words)
        expectNoDifference(Set(moved.words.map(\.id)), Set(assigned.words.map(\.id)))
        try await vocabulary.assign(moved.words, to: nil)
        let remaining = try await vocabulary.snapshot(moved.pack.id)
        #expect(remaining.words.isEmpty)
    }

    @Test
    func `bulk archive restore and delete affect only selected words`() async throws {
        let vocabulary = Vocabulary(database: self.database)
        let de = Locale.Language(identifier: "de")
        let en = Locale.Language(identifier: "en")
        let words = try ["eins", "zwei", "drei"].enumerated().map { index, term in
            try vocabulary.add(term: term, translation: String(index + 1), sourceLanguage: de, targetLanguage: en)
        }
        let ids = words.prefix(2).map(\.id)
        let request = WordsRequest(language: de, source: .all, stage: nil)
        try vocabulary.setArchived(true, ids: ids)
        let archived = try await self.database.read { try request.fetch($0) }
        expectNoDifference(archived.archivedCount, 2)
        expectNoDifference(archived.words.map(\.id), [words[2].id])
        try vocabulary.setArchived(false, ids: ids)
        let restored = try await self.database.read { try request.fetch($0) }
        expectNoDifference(restored.words.count, 3)
        try vocabulary.delete(ids)
        let deleted = try await self.database.read { try request.fetch($0) }
        expectNoDifference(deleted.words.map(\.id), [words[2].id])
        expectNoDifference(deleted.archivedCount, 0)
    }

    @Test
    func visibility() async throws {
        let vocabulary = Vocabulary(database: self.database)
        let language = Locale.Language(identifier: "de")
        let document = try WordPackDocument(
            title: "Food",
            learn: "de",
            speak: "en",
            cards: [.init(word: "Ei", translation: "egg"), .init(word: "Tee", translation: "tea")],
        )
        let snapshot = try await vocabulary.importPack(document)
        try await vocabulary.grade(try #require(snapshot.words.first), .remembered)
        for visible in [true, false] {
            try vocabulary.updateSettings { $0.showPackWords = visible }
            try await self.database.read { db in
                let list = try PacksRequest().fetch(db)
                let row = try #require(list.first)
                expectNoDifference([row.total, row.fresh, row.learning, row.mastered], [2, 1, 1, 0])
                let page = try PackRequest(id: snapshot.pack.id).fetch(db)
                expectNoDifference(page.words.count, 2)
                expectNoDifference(page.mastered, 0)
                let words = try WordsRequest(language: language, source: .all, stage: nil).fetch(db)
                expectNoDifference(words.words.count, 2)
                expectNoDifference(words.counts[.learning], 1)
            }
        }
    }
}
