import CustomDump
import Dependencies
import DependenciesTestSupport
import Foundation
import SQLiteData
import Testing
import WordModelKit
@testable import LearningKit

@MainActor
@Suite(.timeLimit(.minutes(1)), .dependencies { try $0.bootstrapDatabase() })
struct PracticeModelTests {

    @Dependency(\.defaultDatabase) private var database

    private let german = Locale.Language(identifier: "de")
    private let english = Locale.Language(identifier: "en")

    private func vocabulary() throws -> Vocabulary {
        let vocabulary = Vocabulary(database: self.database)
        try vocabulary.updateSettings {
            $0.selectedLanguage = self.german
            $0.translationLanguage = self.english
        }
        return vocabulary
    }

    @Test
    func `loads examples, grades cards, awaits writes and hides replay when caught up`() async throws {
        let vocabulary = try self.vocabulary()
        let first = try vocabulary.add(
            term: "der Schlüssel",
            translation: "the key",
            sourceLanguage: self.german,
            targetLanguage: self.english,
        )
        try await vocabulary.saveExample(for: first, sentence: "Ich brauche den Schlüssel.", translation: "I need the key.")

        var finishedCount = 0
        let model = PracticeModel(vocabulary: vocabulary) {
            finishedCount += 1
        }
        await model.load()
        #expect(model.canStartOver)

        guard case .session(let session) = model.phase else {
            Issue.record("Expected active session")
            return
        }
        let card = try #require(session.currentCard)
        expectNoDifference(card.position, 1)
        expectNoDifference(card.total, 1)
        #expect(card.highlightedExample != nil)

        await model.gradeCurrent(.remembered)
        #expect(!model.canStartOver)
        expectNoDifference(finishedCount, 1)

        guard case .summary(let summary) = model.phase else {
            Issue.record("Expected summary after grading final card")
            return
        }
        expectNoDifference(summary.score, 1)
        expectNoDifference(summary.total, 1)
        expectNoDifference(summary.tier, .perfect)
        #expect(!summary.canReplay)
    }

    @Test
    func `summary enables replay when additional words remain in the daily plan`() async throws {
        let vocabulary = try self.vocabulary()
        try vocabulary.updateSettings {
            $0.cardsPerSession = 1
            $0.newWordsPerDay = 5
        }
        try vocabulary.add(term: "Hund", translation: "dog", sourceLanguage: self.german, targetLanguage: self.english)
        try vocabulary.add(term: "Katze", translation: "cat", sourceLanguage: self.german, targetLanguage: self.english)

        let model = PracticeModel(vocabulary: vocabulary)
        await model.load()
        await model.gradeCurrent(.remembered)

        guard case .summary(let summary) = model.phase else {
            Issue.record("Expected summary")
            return
        }
        #expect(summary.canReplay)
    }

    @Test
    func `removing the only card reloads into caught up`() async throws {
        let vocabulary = try self.vocabulary()
        let word = try vocabulary.add(
            term: "Baum",
            translation: "tree",
            sourceLanguage: self.german,
            targetLanguage: self.english,
        )

        let model = PracticeModel(vocabulary: vocabulary)
        await model.load()
        await model.remove(word, deleting: false)

        guard case .caughtUp(let stats) = model.phase else {
            Issue.record("Expected caughtUp after archiving the only word")
            return
        }
        expectNoDifference(stats.wordCount, 0)
    }

    @Test(arguments: [false, true])
    func `A round that fails to load can be tried again`(afterSummary: Bool) async throws {
        let vocabulary = try self.vocabulary()
        try vocabulary.updateSettings { $0.cardsPerSession = 1 }
        try vocabulary.add(term: "Hund", translation: "dog", sourceLanguage: self.german, targetLanguage: self.english)
        try vocabulary.add(term: "Katze", translation: "cat", sourceLanguage: self.german, targetLanguage: self.english)
        let model = PracticeModel(vocabulary: vocabulary)
        if afterSummary {
            await model.load()
            await model.gradeCurrent(.remembered)
            model.startRound()
            model.startRound()
        }
        let requests = model.roundRequest
        expectNoDifference(requests, afterSummary ? 1 : 0)

        try await self.renameReviews("reviews", to: "hidden")
        await model.load()
        guard case .failed = model.phase else {
            Issue.record("Expected the failure")
            return
        }
        #expect(model.error == nil)

        try await self.renameReviews("hidden", to: "reviews")
        model.startRound()
        model.startRound()
        expectNoDifference(model.roundRequest, requests + 1)
        guard case .loading = model.phase else {
            Issue.record("Expected loading right after the tap")
            return
        }
        await model.load()
        guard case .session = model.phase else {
            Issue.record("Expected a round after the retry")
            return
        }
    }

    @Test
    func `A load cancelled with its screen shows no failure`() async throws {
        let model = PracticeModel(vocabulary: try self.vocabulary())
        try await self.renameReviews("reviews", to: "hidden")
        // Runs up to the read before it is cancelled.
        let load = Task.immediate { await model.load() }
        load.cancel()
        await load.value
        guard case .loading = model.phase else {
            Issue.record("Expected loading")
            return
        }
    }

    private func renameReviews(_ name: String, to newName: String) async throws {
        try await self.database.write { db in
            try db.execute(sql: #"ALTER TABLE "\#(name)" RENAME TO "\#(newName)""#)
        }
    }
}
