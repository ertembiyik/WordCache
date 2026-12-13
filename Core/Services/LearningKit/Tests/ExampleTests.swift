import CustomDump
import Dependencies
import DependenciesTestSupport
import Foundation
import SQLiteData
import Testing
import WordModelKit
@testable import LearningKit

@Suite(.timeLimit(.minutes(1)), .dependencies { try $0.bootstrapDatabase() })
struct ExampleTests {
    @Dependency(\.defaultDatabase) private var database

    private var vocabulary: Vocabulary {
        Vocabulary(database: self.database)
    }

    private func add(_ term: String, language: String = "de", time: TimeInterval = 0) throws -> Word {
        try self.vocabulary.add(
            term: term,
            translation: "dog",
            sourceLanguage: Locale.Language(identifier: language),
            targetLanguage: Locale.Language(identifier: "en"),
            at: Date(timeIntervalSince1970: time),
        )
    }

    @Test
    func `backfill limits eligible words only`() async throws {
        let old = try self.add("Hund")
        let new = try self.add("Katze", time: 1)
        _ = try self.add("собака", language: "ru", time: 2)
        let ids = try await self.vocabulary.missingExamples(supportedCodes: ["de"], limit: 1)
        expectNoDifference(ids, [new.id])
        try await self.vocabulary.saveExample(for: new, sentence: "Die Katze schläft.", translation: nil)
        try await self.vocabulary.saveExample(for: new, sentence: "Duplicate", translation: "Duplicate")
        let example = try await self.database.read { db in try WordExample.find(new.id).fetchOne(db) }
        expectNoDifference(example?.sentence, "Die Katze schläft.")
        #expect(example?.translation == nil)
        let remaining = try await self.vocabulary.missingExamples(supportedCodes: ["de"], limit: 3)
        expectNoDifference(remaining, [old.id])
    }

    @Test
    func `disabling leaves examples readable and blocks late writes`() async throws {
        let vocabulary = self.vocabulary
        let saved = try self.add("Hund")
        let pending = try self.add("Katze")
        try vocabulary.updateSettings { $0.selectedLanguage = Locale.Language(identifier: "de") }
        let initial = try await vocabulary.sessionPlan()
        #expect(initial.examples.isEmpty)
        try await vocabulary.saveExample(for: saved, sentence: "Der Hund schläft.", translation: "The dog sleeps.")
        try vocabulary.updateSettings { $0.exampleSentencesEnabled = false }
        try await vocabulary.saveExample(for: pending, sentence: "Late", translation: nil)
        let plan = try await vocabulary.sessionPlan()
        expectNoDifference(plan.examples[saved.id]?.translation, "The dog sleeps.")
        #expect(plan.examples[pending.id] == nil)
        #expect(try await vocabulary.pendingExample(for: pending.id) == nil)
        try vocabulary.updateSettings { $0.exampleSentencesEnabled = true }
        #expect(try await vocabulary.pendingExample(for: pending.id) == pending)
    }

    @Test
    func `retry once after model recovery`() async throws {
        let word = try self.add("Hund")
        let vocabulary = self.vocabulary
        try await vocabulary.saveExample(for: word, sentence: nil, translation: nil)
        #expect(try await vocabulary.pendingExample(for: word.id) == nil)
        try vocabulary.modelBecameUnavailable()
        #expect(try await vocabulary.pendingExample(for: word.id) == word)
        try await vocabulary.saveExample(for: word, sentence: nil, translation: nil)
        try vocabulary.modelBecameUnavailable()
        #expect(try await vocabulary.pendingExample(for: word.id) == nil)
    }

    @Test
    func `removal and deletion win against late results`() async throws {
        let word = try self.add("Hund")
        let vocabulary = self.vocabulary
        try await vocabulary.saveExample(for: word, sentence: "Der Hund schläft.", translation: "The dog sleeps.")
        try vocabulary.removeExample(for: word.id)
        try vocabulary.modelBecameUnavailable()
        try await vocabulary.saveExample(for: word, sentence: "Late", translation: nil)
        #expect(try await vocabulary.pendingExample(for: word.id) == nil)
        let removed = try await self.database.read { db in try WordExample.find(word.id).fetchOne(db) }
        #expect(removed?.sentence == nil && removed?.translation == nil)
        try vocabulary.delete([word.id])
        try await vocabulary.saveExample(for: word, sentence: "Late", translation: nil)
        let counts = try await self.database.read { db in
            try [WordExample.fetchCount(db), ExampleAttempt.fetchCount(db)]
        }
        expectNoDifference(counts, [0, 0])
    }
}
