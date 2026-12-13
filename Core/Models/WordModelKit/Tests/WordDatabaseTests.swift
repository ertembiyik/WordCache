import CustomDump
import Dependencies
import DependenciesTestSupport
import Foundation
import SQLiteData
import Testing
@testable import WordModelKit

@Suite(.timeLimit(.minutes(1)), .dependencies { try $0.bootstrapDatabase() })
struct WordDatabaseTests {

    @Dependency(\.defaultDatabase) private var database

    @Test
    func `A database from before spaced repetition keeps its words and settings`() throws {
        let database = try DatabaseQueue()
        let old = Schema.migrator()
        try old.migrate(database, upTo: "Add learning settings")
        try database.write { db in
            try db.execute(sql: """
                INSERT INTO "words" ("id", "term", "translation", "sourceLanguage", "targetLanguage", "progress", "isLearning", "createdAt", "updatedAt")
                VALUES ('00000000-0000-0000-0000-000000000001', 'Hund', 'dog', 'de', 'en', 0.6, 1, 1000, 1000),
                       ('00000000-0000-0000-0000-000000000002', 'Katze', 'cat', 'de', 'en', 1, 0, 2000, 2000),
                       ('00000000-0000-0000-0000-000000000003', 'fathom', 'осознать', 'English', 'russian', 0, 1, 3000, 3000)
                """)
            try db.execute(sql: """
                INSERT INTO "appSettings" ("id", "selectedLanguageIdentifier", "defaultTranslationLanguageIdentifier", "maxSwipeSessionCards", "swipesToLearn")
                VALUES ('main', 'de', 'en', 3, 5)
                """)
        }

        try Schema.migrator().migrate(database)

        let legacy = try #require(try database.read { db in try Word.where { $0.term.eq("fathom") }.fetchOne(db) })
        expectNoDifference([legacy.sourceLanguage.id, legacy.targetLanguage.id], ["en", "ru"])

        let words = try database.read { db in try Word.where { $0.term.neq("fathom") }.order(by: \.term).fetchAll(db) }
        expectNoDifference(words.map(\.term), ["Hund", "Katze"])
        expectNoDifference(words.map(\.isArchived), [false, true])
        expectNoDifference(words.map(\.memory.state), [.new, .new])
        expectNoDifference(words.map(\.memory.dueAt), [Date(timeIntervalSince1970: 1000), Date(timeIntervalSince1970: 2000)])

        let settings = try #require(try database.read { db in try AppSettings.find().fetchOne(db) })
        expectNoDifference(settings.selectedLanguage.id, "de")
        expectNoDifference(settings.translationLanguage.id, "en")
        expectNoDifference(settings.cardsPerSession, 5)
        #expect(settings.showPackWords)
        expectNoDifference(settings.reminderWeekdays, .all)
    }

    @Test
    func `A new database has its settings row`() throws {
        let settings = try self.database.read { db in try AppSettings.find().fetchOne(db) }
        #expect(settings != nil)
    }

    @Test
    func `Default settings translate into the person's language`() {
        let russian = AppSettings.default(locale: Locale(identifier: "ru_RU"))
        expectNoDifference(russian.translationLanguage.id, "ru")
        expectNoDifference(russian.selectedLanguage.id, "en")

        let english = AppSettings.default(locale: Locale(identifier: "en_GB"))
        expectNoDifference(english.selectedLanguage.id, "es")
        expectNoDifference(AppSettings.learnedLanguage(speaking: Locale.Language(identifier: "en-GB")).id, "es")
        expectNoDifference(AppSettings.learnedLanguage(speaking: Locale.Language(identifier: "de")).id, "en")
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

    @Test
    func `The SQL stage filter matches each word's stage`() throws {
        let german = Locale.Language(identifier: "de")
        let english = Locale.Language(identifier: "en")
        let now = Date(timeIntervalSince1970: 0)
        let memories = [
            Memory(dueAt: now),
            Memory(state: .learning, dueAt: now, stability: 1),
            Memory(state: .relearning, dueAt: now, stability: 40),
            Memory(state: .review, dueAt: now, stability: 5),
            Memory(state: .review, dueAt: now, stability: 21),
        ]
        let words = memories.map { Word(
            term: "w",
            translation: "t",
            sourceLanguage: german,
            targetLanguage: english,
            createdAt: now,
            memory: $0,
        ) }
        try self.database.write { db in
            try Word.insert { words }.execute(db)
        }

        for stage in Stage.allCases {
            let ids = try self.database.read { db in try Word.active(in: german, stage: stage).fetchAll(db).map(\.id) }
            expectNoDifference(Set(ids), Set(words.filter { $0.stage == stage }.map(\.id)), "\(stage)")
        }
    }

    @Test
    func `The schema meets iCloud sync's rules`() throws {
        _ = try Schema.syncEngine(for: self.database)
    }

}
