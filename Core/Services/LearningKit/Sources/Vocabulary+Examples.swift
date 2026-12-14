public import Foundation
import SQLiteData
public import WordModelKit

extension Vocabulary {
    public func modelBecameUnavailable() throws {
        try self.database.write { db in
            try ExampleAttempt.where { $0.state.eq(ExampleAttempt.State.failed) }
                .update { $0.state = ExampleAttempt.State.retry }.execute(db)
        }
    }

    public func missingExamples(supportedCodes: Set<String>, limit: Int) async throws -> [Word.ID] {
        try await self.database.read { db in
            let languages = try Word.select(\.sourceLanguage).distinct().fetchAll(db)
                .filter { supportedCodes.contains($0.languageCode?.identifier ?? "") }
            return try Self.pendingExamples.where { $0.sourceLanguage.in(languages) }
                .order { $0.createdAt.desc() }.limit(limit).select(\.id).fetchAll(db)
        }
    }

    private static var pendingExamples: Where<Word> {
        Word.where { word in
            !word.id.in(WordExample.select(\.wordID))
                && !word.id.in(ExampleAttempt.where { $0.state.neq(ExampleAttempt.State.retry) }.select(\.wordID))
        }
    }

    public func pendingExample(for id: Word.ID) async throws -> Word? {
        try await self.database.read { db in
            guard try AppSettings.find().fetchOne(db)?.exampleSentencesEnabled == true else {
                return nil
            }
            return try Self.pendingExamples.where { $0.id.eq(id) }.fetchOne(db)
        }
    }

    public func saveExample(for word: Word, sentence: String?, translation: String?) async throws {
        try await self.database.write { db in
            try Task.checkCancellation()
            guard try AppSettings.find().fetchOne(db)?.exampleSentencesEnabled == true,
                  let current = try Self.pendingExamples.where({ $0.id.eq(word.id) }).fetchOne(db),
                  current.term == word.term,
                  current.translation == word.translation,
                  current.sourceLanguage == word.sourceLanguage,
                  current.targetLanguage == word.targetLanguage else {
                return
            }
            if let sentence {
                try WordExample.insert {
                    WordExample(wordID: word.id, sentence: sentence, translation: translation)
                }.execute(db)
                try ExampleAttempt.find(word.id).delete().execute(db)
            } else {
                let retry = try ExampleAttempt.find(word.id).fetchOne(db) != nil
                try ExampleAttempt.upsert {
                    ExampleAttempt(wordID: word.id, state: retry ? .finished : .failed)
                }.execute(db)
            }
        }
    }

    public func removeExample(for id: Word.ID) throws {
        try self.database.write { db in
            try WordExample.find(id).update {
                $0.sentence = #bind(nil)
                $0.translation = #bind(nil)
            }.execute(db)
            try ExampleAttempt.upsert { ExampleAttempt(wordID: id, state: .finished) }.execute(db)
        }
    }
}
