import CustomDump
import Dependencies
import DependenciesTestSupport
import Foundation
import LearningKit
import SQLiteData
import Testing
import WordModelKit
@testable import ExamplesKit

@MainActor
@Suite(.timeLimit(.minutes(1)), .dependencies { try $0.bootstrapDatabase() })
struct ExampleQueueTests {
    @Dependency(\.defaultDatabase) private var database

    @Test
    func `a practice word outside the newest five goes first`() async throws {
        let vocabulary = Vocabulary(database: self.database)
        let words = try ["Brot", "Milch", "Hund", "Wald", "Baum", "Buch"].map { term in
            try vocabulary.add(
                term: term,
                translation: "test",
                sourceLanguage: Locale.Language(identifier: "de"),
                targetLanguage: Locale.Language(identifier: "en"),
            )
        }
        let events = AsyncStream<String>.makeStream()
        var iterator = events.stream.makeAsyncIterator()
        let queue = ExampleQueue(vocabulary: Vocabulary(database: self.database), supportedCodes: { ["de"] }) { word in
            events.continuation.yield(word.term)
            return nil
        }
        queue.setState(.active)
        queue.prioritize([words[0].id])
        let first = await iterator.next()
        queue.setState(.paused)
        expectNoDifference(first, "Brot")
    }

    @Test
    func `cancellation and replacement`() async throws {
        let vocabulary = Vocabulary(database: self.database)
        let german = Locale.Language(identifier: "de")
        let english = Locale.Language(identifier: "en")
        let first = try vocabulary.add(term: "Hund", translation: "dog", sourceLanguage: german, targetLanguage: english)
        let events = AsyncStream<String>.makeStream()
        var iterator = events.stream.makeAsyncIterator()
        let gate = AsyncStream<Void>.makeStream()
        let queue = ExampleQueue(vocabulary: vocabulary, supportedCodes: { ["de"] }) { word in
            events.continuation.yield("start \(word.term)")
            for await _ in gate.stream { break }
            events.continuation.yield("end \(word.term)")
            return nil
        }
        queue.setState(.active)
        let start = await iterator.next()
        expectNoDifference(start, "start Hund")
        queue.setState(.paused)
        let end = await iterator.next()
        expectNoDifference(end, "end Hund")
        #expect(try await vocabulary.pendingExample(for: first.id) != nil)
        queue.setState(.active)
        let replacement = await iterator.next()
        expectNoDifference(replacement, "start Hund")
        gate.continuation.finish()
        _ = await iterator.next()
        try vocabulary.add(
            term: "собака",
            translation: "dog",
            sourceLanguage: Locale.Language(identifier: "ru"),
            targetLanguage: english,
        )
        try vocabulary.add(term: "Katze", translation: "cat", sourceLanguage: german, targetLanguage: english)
        let addition = await iterator.next()
        expectNoDifference(addition, "start Katze")
        queue.setState(.paused)
    }
}
