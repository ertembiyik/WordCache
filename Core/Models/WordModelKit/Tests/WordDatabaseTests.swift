import CustomDump
import Foundation
import SQLiteData
import Testing
@testable import WordModelKit

@Suite(.timeLimit(.minutes(1)))
struct WordDatabaseTests {

    @Test
    func `A database from before spaced repetition keeps its words and settings`() throws {
        let database = try DatabaseQueue()
        var old = WordDatabase.migrator()
        try old.migrate(database, upTo: "Add learning settings")
        try database.write { db in
            try db.execute(sql: """
                INSERT INTO "words" ("id", "term", "translation", "sourceLanguage", "targetLanguage", "progress", "isLearning", "createdAt", "updatedAt")
                VALUES ('00000000-0000-0000-0000-000000000001', 'Hund', 'dog', 'de', 'en', 0.6, 1, 1000, 1000),
                       ('00000000-0000-0000-0000-000000000002', 'Katze', 'cat', 'de', 'en', 1, 0, 2000, 2000)
                """)
            try db.execute(sql: """
                INSERT INTO "appSettings" ("id", "selectedLanguageIdentifier", "defaultTranslationLanguageIdentifier", "maxSwipeSessionCards", "swipesToLearn")
                VALUES ('main', 'de', 'en', 3, 5)
                """)
        }

        try WordDatabase.migrator().migrate(database)

        let words = try database.read { db in try Word.order(by: \.term).fetchAll(db) }
        expectNoDifference(words.map(\.term), ["Hund", "Katze"])
        expectNoDifference(words.map(\.isArchived), [false, true])
        expectNoDifference(words.map(\.memory.state), [.new, .new])
        expectNoDifference(words.map(\.memory.dueAt), [Date(timeIntervalSince1970: 1000), Date(timeIntervalSince1970: 2000)])

        let settings = try #require(try database.read { db in try AppSettings.find().fetchOne(db) })
        expectNoDifference(settings.selectedLanguage.id, "de")
        expectNoDifference(settings.translationLanguage.id, "en")
        expectNoDifference(settings.cardsPerSession, 5)
        expectNoDifference(settings.reminderWeekdays, .all)
    }

    @Test
    func `A new database has its settings row`() throws {
        let database = try WordDatabase.make()
        let settings = try database.read { db in try AppSettings.find().fetchOne(db) }
        #expect(settings != nil)
    }

    @Test
    func `Default settings translate into the person's language`() {
        let russian = AppSettings.default(locale: Locale(identifier: "ru_RU"))
        expectNoDifference(russian.translationLanguage.id, "ru")
        expectNoDifference(russian.selectedLanguage.id, "en")

        let english = AppSettings.default(locale: Locale(identifier: "en_GB"))
        expectNoDifference(english.selectedLanguage.id, "es")
    }

    @Test
    func `Stages follow the memory`() {
        let now = Date(timeIntervalSince1970: 0)
        expectNoDifference(Memory(dueAt: now).stage, .new)
        expectNoDifference(Memory(state: .learning, dueAt: now, stability: 1).stage, .learning)
        expectNoDifference(Memory(state: .review, dueAt: now, stability: 5).stage, .learning)
        expectNoDifference(Memory(state: .review, dueAt: now, stability: 30).stage, .mastered)
        expectNoDifference(Memory(state: .review, dueAt: now, stability: 30).mastery, 1)
    }

    @Test
    func `Flags come from the language's likely region`() {
        expectNoDifference(Locale.Language(identifier: "en").flag, "🇺🇸")
        expectNoDifference(Locale.Language(identifier: "pt-BR").flag, "🇧🇷")
        expectNoDifference(Locale.Language(identifier: "ja").flag, "🇯🇵")
    }

}
