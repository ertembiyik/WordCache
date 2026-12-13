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
        expectNoDifference(reverse.featured.count + reverse.remaining.count, 25)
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
                let words = try WordsRequest(language: language, stage: nil).fetch(db)
                expectNoDifference(words.words.count, visible ? 2 : 0)
                expectNoDifference(words.counts[.learning], visible ? 1 : 0)
            }
        }
    }
}
