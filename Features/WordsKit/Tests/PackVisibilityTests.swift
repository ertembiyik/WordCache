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
                expectNoDifference(row.cover, "Ei")
                expectNoDifference([row.total, row.fresh, row.learning, row.mastered], [2, 1, 1, 0])
                let page = try PackRequest(id: snapshot.pack.id, stage: .learning).fetch(db)
                expectNoDifference(page.cover, row.cover)
                expectNoDifference(page.words.count, 1)
                expectNoDifference(page.counts[.new], 1)
                let words = try WordsRequest(language: language, stage: nil).fetch(db)
                expectNoDifference(words.words.count, visible ? 2 : 0)
                expectNoDifference(words.counts[.learning], visible ? 1 : 0)
            }
        }
    }
}
