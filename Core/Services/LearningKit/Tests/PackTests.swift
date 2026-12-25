import CustomDump
import Dependencies
import DependenciesTestSupport
import DueForecastKit
import Foundation
import SQLiteData
import Testing
import WordModelKit
@testable import LearningKit

@Suite(.timeLimit(.minutes(1)), .dependencies { try $0.bootstrapDatabase() })
struct PackTests {
    @Dependency(\.defaultDatabase) private var database
    private let german = Locale.Language(identifier: "de")
    private let english = Locale.Language(identifier: "en")

    private func document() throws -> WordPackDocument {
        try WordPackDocument(
            title: "Food",
            color: .orange,
            icon: .food,
            author: "Anna",
            learn: "de",
            speak: "en",
            reminders: ["00:00", "23:59"],
            cards: [
                .init(
                    word: "Brot",
                    translation: "bread",
                    example: "Das ist Brot.",
                    exampleTranslation: "This is bread.",
                ),
                .init(word: "Tee", translation: "tea"),
            ],
        )
    }

    @Test
    func `upload failures`() async throws {
        let document = try self.document()
        for status in [400, 413, 429, 503] {
            let client = PackClient { _ in (Data(), status) }
            await #expect(throws: PackClient.UploadFailure.rejected(status)) {
                try await client.upload(document)
            }
        }
        let client = PackClient { _ in (Data(), 201) }
        await #expect(throws: PackClient.UploadFailure.invalidReceipt) {
            try await client.upload(document)
        }
    }

    @Test
    func starters() {
        let packs = StarterPack.offered(learn: self.german, speak: self.english)
        expectNoDifference(packs.map(\.id), ["everyday", "food", "travel", "home", "work", "feelings"])
        let reversed = StarterPack.offered(learn: self.english, speak: self.german)
        for (pack, other) in zip(packs, reversed) {
            expectNoDifference(pack.document.cards.count, 20)
            expectNoDifference(pack.document.cards.map(\.translation), other.document.cards.map(\.word))
        }
        #expect(StarterPack.offered(learn: .init(identifier: "zxx"), speak: self.english).isEmpty)
    }

    @Test
    func `mixed starter levels import in selection order and replay without duplicates`() async throws {
        let vocabulary = Vocabulary(database: self.database)
        let packs = StarterPack.discover(learn: self.german, speak: self.english)
        let choices = try [StarterPack.Level.advanced, .starter, .intermediate].map { level in
            try #require(packs.first { $0.level == level })
        }
        let imported = try await vocabulary.importStarterPacks(choices)
        expectNoDifference(imported.compactMap { $0.pack.starterKey }, choices.map(\.id))
        expectNoDifference(imported.map { $0.words.map(\.term) }, choices.map { $0.document.cards.map(\.word) })
        let replay = try await vocabulary.importStarterPacks(choices)
        expectNoDifference(replay, imported)
    }

    @Test
    func `invalidated starter rolls back the whole selection`() async throws {
        let vocabulary = Vocabulary(database: self.database)
        let packs = StarterPack.discover(learn: self.german, speak: self.english)
        let existing = try #require(packs.first)
        let fresh = try #require(packs.last)
        let saved = try await vocabulary.importPack(existing.document, origin: .starter, starterKey: existing.id)
        try vocabulary.delete(saved.words.map(\.id))
        await #expect(throws: WordPackDocument.Failure.invalid) {
            try await vocabulary.importStarterPacks([fresh, existing])
        }
        let ids = try await self.database.read { try WordPack.all.fetchAll($0).map(\.id) }
        expectNoDifference(ids, [saved.pack.id])
    }

    @Test
    func `The catalog follows the languages asked for`() {
        let simplified = Locale.Language(identifier: "zh")
        let traditional = Locale.Language(identifier: "zh-Hant")
        for _ in 0..<2 {
            for (learn, speak) in [
                (self.german, self.english),
                (self.english, self.german),
                (simplified, self.english),
                (traditional, self.english),
            ] {
                let document = StarterPack.discover(learn: learn, speak: speak).first?.document
                expectNoDifference(document?.learn, learn.id)
                expectNoDifference(document?.speak, speak.id)
            }
        }
        let word = { StarterPack.discover(learn: $0, speak: self.english).flatMap(\.document.cards).map(\.word) }
        #expect(word(simplified) != word(traditional))
    }

    @Test
    func `expanded catalog`() {
        for source in ["de", "en", "ru"] {
            for target in ["de", "en", "ru"] where target != source {
                let packs = StarterPack.discover(learn: .init(identifier: source), speak: .init(identifier: target))
                #expect(Set(packs.map(\.id)).count >= 150)
                #expect(packs.allSatisfy { $0.document.cards.count >= 5 })
                let words = packs.flatMap(\.document.cards).map { $0.word.lowercased() }
                #expect(Set(words).count == words.count)
            }
        }
    }

    @Test
    func conversations() {
        #expect(StarterPack.discover(learn: .init(identifier: "en-GB"), speak: .init(identifier: "en-US")).isEmpty)
        #expect(!StarterPack.sameLanguage(.init(identifier: "zh-Hant"), .init(identifier: "zh-Hans")))
        let codes = "ar da de en es fi fr he hi id it ja ko ms nb nl pl pt ru sv th tr uk vi zh zh-Hant"
        for code in codes.split(separator: " ") {
            let language = Locale.Language(identifier: String(code))
            let other = code == "en" ? self.german : self.english
            let packs = StarterPack.discover(learn: language, speak: other).prefix(25).filter { $0.level != .starter }
            expectNoDifference(packs.prefix(4).map(\.id), ["plans", "reactions", "nuance", "idioms"])
            expectNoDifference(packs.count, 19)
            let additions = packs.dropFirst(4).flatMap(\.document.cards)
            expectNoDifference(additions.count, 150)
            expectNoDifference(Set(additions.map(\.word)).count, 150)
            expectNoDifference(packs.flatMap(\.document.cards).count, 182)
        }
    }

    @Test
    func `starter language variants`() async throws {
        let vocabulary = Vocabulary(database: self.database)
        func add(_ learn: String, _ speak: String) async throws -> WordPack {
            let starter = try #require(StarterPack.offered(
                learn: .init(identifier: learn),
                speak: .init(identifier: speak),
            ).first)
            return try await vocabulary.importPack(starter.document, origin: .starter, starterKey: starter.id).pack
        }
        let first = try await add("es", "en-GB")
        let replay = try await add("es", "en")
        expectNoDifference(first.id, replay.id)
        let simplified = try await add("zh-Hans", "en")
        let traditional = try await add("zh-Hant", "en")
        #expect(simplified.id != traditional.id)
    }

    @Test(arguments: [false, true])
    func changes(deleteWords: Bool) async throws {
        let vocabulary = Vocabulary(database: self.database)
        let document = try self.document()
        let pack = try await vocabulary.importPack(document)
        expectNoDifference(try pack.document(), document)
        #expect(!pack.pack.remindersEnabled)
        var additions = vocabulary.addedWordIDs.makeAsyncIterator()
        let addition = await additions.next()
        expectNoDifference(addition, pack.words.first?.id)
        let first = try #require(pack.words.first)
        let other = try vocabulary.add(term: "Ei", translation: "egg", sourceLanguage: self.german, targetLanguage: self.english)
        let changed = try await vocabulary.updatePack(
            pack,
            title: "Breakfast",
            author: nil,
            times: [],
            color: .rgb(12, 48, 255),
            icon: .coffee,
            attach: [other.id],
            remove: [first.id],
            add: [document.cards[1]],
        )
        let exported = try WordPackDocument.decode(changed.document().data())
        expectNoDifference(exported.color?.rawValue, "#0C30FF")
        #expect(WordPack.Tint(rawValue: "#FFF") == nil)
        #expect(WordPack.Tint(rawValue: "#00xx00") == nil)
        expectNoDifference(exported.icon, .coffee)
        expectNoDifference(changed.pack.title, "Breakfast")
        expectNoDifference(changed.words.count, 2)
        let edited = try await vocabulary.editCard(other.id, in: changed, card: .init(word: "das Ei", translation: "egg"))
        #expect(edited.words.contains { $0.term == "das Ei" })
        await #expect(throws: WordPackDocument.Failure.changed) { try await vocabulary.deletePack(changed, deleteWords: true) }
        try await vocabulary.deletePack(edited, deleteWords: deleteWords)
        let remaining = try await self.database.read { try Word.all.fetchAll($0) }
        expectNoDifference(remaining.count, deleteWords ? 1 : 3)
        #expect(remaining.allSatisfy { $0.packID == nil })
    }

    @Test
    func scope() async throws {
        let vocabulary = Vocabulary(database: self.database)
        try vocabulary.updateSettings { $0.selectedLanguage = Locale.Language(identifier: "de") }
        let ordinary = try vocabulary.add(
            term: "Ei",
            translation: "egg",
            sourceLanguage: self.german,
            targetLanguage: self.english,
        )
        let pack = try await vocabulary.importPack(self.document())
        let initialCount = try await vocabulary.sessionPlan().words.count
        expectNoDifference(initialCount, 3)
        try vocabulary.updateSettings { $0.showPackWords = false }
        let ordinaryIDs = try await vocabulary.sessionPlan().words.map(\.id)
        expectNoDifference(Set(ordinaryIDs), Set([ordinary.id] + pack.words.map(\.id)))
        let plan = try await vocabulary.sessionPlan(packIDs: [pack.pack.id])
        expectNoDifference(plan.words.map(\.id), pack.words.map(\.id))
        expectNoDifference(plan.examples.count, 1)
        try await vocabulary.grade(try #require(plan.words.first), .remembered)
        let forecast = try await self.database.read { try DueForecastRequest().fetch($0) }
        expectNoDifference(forecast.count(at: Date()), 2)
    }

    @Test
    func `multiple packs`() async throws {
        let vocabulary = Vocabulary(database: self.database)
        try vocabulary.updateSettings {
            $0.selectedLanguage = self.german
            $0.showPackWords = false
            $0.newWordsPerDay = 2
        }
        let first = try await vocabulary.importPack(self.document())
        let second = try await vocabulary.importPack(WordPackDocument(
            title: "Travel",
            learn: "de",
            speak: "en",
            cards: [.init(word: "Zug", translation: "train")],
        ))
        let ids: Set<UUID> = [first.pack.id, second.pack.id]
        _ = try vocabulary.add(term: "Haus", translation: "house", sourceLanguage: self.german, targetLanguage: self.english)
        let stats = try await vocabulary.stats(packIDs: ids)
        expectNoDifference(stats.wordCount, 3)
        let plan = try await vocabulary.sessionPlan(packIDs: ids)
        expectNoDifference(plan.words.count, 2)
        expectNoDifference(Set(plan.words.compactMap(\.packID)), ids)
        try await vocabulary.grade(try #require(plan.words.first), .remembered)
        let next = try await vocabulary.sessionPlan(packIDs: ids)
        expectNoDifference(next.words.count, 1)
        #expect(next.words.allSatisfy { $0.packID.map(ids.contains) == true })
        let single = try await vocabulary.sessionPlan(packIDs: [second.pack.id])
        expectNoDifference(single.words.map(\.term), ["Zug"])
    }

    @Test
    func links() async throws {
        let id = "01234abcDE"
        let url = try PackClient.url(id)
        expectNoDifference(PackLink(url), .shared(id))
        expectNoDifference(PackLink(try #require(URL(string: "wordcache://p/01234abcDE"))), .shared(id))
        let file = URL(filePath: "/tmp/Pack.wordpack")
        expectNoDifference(PackLink(file), .file(file))
        for value in [
            "https://other.example/p/01234abcDE",
            "https://wordcache.app/p/01234abcDE.json",
            "wordcache://p/short",
            "wordcache://p/01234abcD!",
            "http://wordcache.app/p/01234abcDE",
        ] {
            #expect(PackLink(try #require(URL(string: value))) == nil)
        }
        let doc = try self.document()
        let client = PackClient { request in
            switch request.httpMethod {
            case "GET":
                expectNoDifference(request.url?.path, "/p/01234abcDE.json")
                return try (doc.data(), 200)

            case "POST":
                expectNoDifference(request.url?.path, "/api/packs")
                expectNoDifference(try WordPackDocument.decode(request.httpBody ?? Data()), doc)
                return (Data(#"{"id":"01234abcDE","url":"https://wordcache.app/p/01234abcDE","deleteToken":"secret"}"#.utf8), 201)

            default:
                expectNoDifference(request.httpMethod, "DELETE")
                expectNoDifference(request.url?.path, "/api/packs/01234abcDE")
                expectNoDifference(request.value(forHTTPHeaderField: "Authorization"), "Bearer secret")
                return (Data(), 204)
            }
        }
        let vocabulary = Vocabulary(database: self.database)
        let pack = try await vocabulary.importPack(doc)
        let link = try await vocabulary.share(pack, using: client)
        expectNoDifference(link, url)
        let fetched = try await client.fetch(id)
        expectNoDifference(fetched, doc)
        let published = try #require(try await vocabulary.sharedPack(id))
        try await vocabulary.revoke(published, using: client)
        #expect(try await vocabulary.sharedPack(id) == nil)
    }

    @Test
    func `A link published while its page closes can still be revoked`() async throws {
        let (uploads, uploaded) = AsyncStream<Void>.makeStream()
        let (closings, closed) = AsyncStream<Void>.makeStream()
        let client = PackClient { request in
            guard request.httpMethod == "POST" else {
                try Task.checkCancellation()
                return (Data(), 204)
            }
            // The server has the pack; the page closes before its answer arrives.
            uploaded.finish()
            for await _ in closings { }
            try Task.checkCancellation()
            return (Data(#"{"id":"01234abcDE","url":"https://wordcache.app/p/01234abcDE","deleteToken":"secret"}"#.utf8), 201)
        }
        let vocabulary = Vocabulary(database: self.database)
        let pack = try await vocabulary.importPack(self.document())
        let sharing = Task { try await vocabulary.share(pack, using: client) }
        for await _ in uploads { }
        sharing.cancel()
        closed.finish()
        _ = await sharing.result

        let published = try #require(try await vocabulary.sharedPack("01234abcDE"))
        expectNoDifference(published.deleteToken, "secret")
    }
}
