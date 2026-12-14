public import Foundation
public import SQLiteData
public import WordModelKit

/// The one writer of words, reviews, examples and settings. Screens read the same tables through `@FetchAll` / `@FetchOne`.
public struct Vocabulary: Sendable {

    let database: any DatabaseWriter

    let additions = AsyncStream<Word.ID>.makeStream()

    public var addedWordIDs: AsyncStream<Word.ID> {
        self.additions.stream
    }

    private let scheduler: Scheduler

    public init(database: any DatabaseWriter, scheduler: Scheduler = Scheduler()) {
        self.database = database
        self.scheduler = scheduler
    }

    // MARK: Words

    @discardableResult
    public func add(term: String,
                    translation: String,
                    sourceLanguage: Locale.Language,
                    targetLanguage: Locale.Language,
                    at date: Date = Date()) throws -> Word {
        let word = Word(
            term: term.trimmingCharacters(in: .whitespacesAndNewlines),
            translation: translation.trimmingCharacters(in: .whitespacesAndNewlines),
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage,
            createdAt: date,
            updatedAt: date,
        )
        try self.database.write { db in
            try Word.insert { word }.execute(db)
        }
        self.additions.continuation.yield(word.id)
        return word
    }

    public func delete(_ ids: [Word.ID]) throws {
        try self.database.write { db in
            try Word.where { $0.id.in(ids) }.delete().execute(db)
        }
    }

    /// Archived words leave practice and reminders; restoring one starts it over as new.
    public func setArchived(_ isArchived: Bool, ids: [Word.ID], at date: Date = Date()) throws {
        try self.database.write { db in
            try Word.where { $0.id.in(ids) }
                .update {
                    $0.isArchived = isArchived
                    $0.updatedAt = Date.SecondsRepresentation(queryOutput: date)
                    if !isArchived {
                        $0.memory = Memory(dueAt: date)
                        $0.masteredAt = #bind(nil)
                    }
                }
                .execute(db)
        }
    }

    /// Records an answer and moves the word to its next review.
    @discardableResult
    public func grade(_ word: Word, _ grade: Grade, at date: Date = Date()) async throws -> Word {
        let (graded, review) = try self.scheduler.grade(word, grade, at: date)
        try await self.database.write { db in
            try Word.find(word.id).update {
                $0.memory = graded.memory
                $0.masteredAt = #bind(graded.masteredAt)
                $0.updatedAt = Date.SecondsRepresentation(queryOutput: graded.updatedAt)
            }.execute(db)
            try Review.insert { review }.execute(db)
        }
        return graded
    }

    // MARK: Sessions

    /// Today's session for the selected language, read in one transaction.
    public func sessionPlan(packIDs: Set<UUID> = [],
                            at date: Date = Date(),
                            calendar: Calendar = .current) async throws -> SessionPlan {
        try await self.database.read { db in
            try Self.plan(in: db, packIDs: packIDs, at: date, calendar: calendar)
        }
    }

    public static func plan(in db: Database,
                            packIDs: Set<UUID>,
                            at date: Date = Date(),
                            calendar: Calendar = .current) throws -> SessionPlan {
        let settings = try AppSettings.find().fetchOne(db) ?? AppSettings.default(locale: .current)
        let language = settings.selectedLanguage
        let active = Word.practice(in: language, packIDs: packIDs)
        let due = try active
            .where {
                $0.memory.state.neq(MemoryState.new) && $0.memory.dueAt.lte(Date.SecondsRepresentation(queryOutput: date))
            }
            .order { $0.memory.dueAt }.fetchAll(db)
        var unstudied = try Word.filtered(active, stage: .new).order { $0.createdAt }.fetchAll(db)
        if packIDs.count > 1 {
            unstudied = SessionPlan.interleaved(unstudied)
        }
        let scope = Word.practiceScope(packIDs: packIDs)
        let introducedToday = try Review.introductions(since: calendar.startOfDay(for: date))
            .where { $0.wordID.in(scope.select(\.id)) }.fetchCount(db)
        var plan = SessionPlan(due: due, unstudied: unstudied, introducedToday: introducedToday, settings: settings)
        let ids = plan.words.map(\.id)
        let examples = try WordExample.where { $0.wordID.in(ids) && $0.sentence.isNot(nil) }.fetchAll(db)
        plan.examples = Dictionary(uniqueKeysWithValues: examples.map { ($0.wordID, $0) })
        return plan
    }

    public func stats(packIDs: Set<UUID> = []) async throws -> LearningStats {
        try await self.database.read { db in
            let settings = try AppSettings.find().fetchOne(db) ?? AppSettings.default(locale: .current)
            let language = settings.selectedLanguage
            let wordCount = try Word.practice(in: language, packIDs: packIDs).fetchCount(db)
            let nextReviewAt = try Word.practice(in: language, packIDs: packIDs)
                .where { $0.memory.state.neq(MemoryState.new) }
                .select { $0.memory.dueAt.min() }
                .fetchOne(db) ?? nil
            return LearningStats(wordCount: wordCount, nextReviewAt: nextReviewAt)
        }
    }

    // MARK: Settings

    public func settings() async throws -> AppSettings {
        try await self.database.read { db in
            try AppSettings.find().fetchOne(db) ?? AppSettings.default(locale: .current)
        }
    }

    /// Languages with words to practise, the one with the newest word first.
    public func languagesWithWords() async throws -> [Locale.Language] {
        try await self.database.read { db in
            try Self.languagesWithWords(db)
        }
    }

    /// For a device that can't add words (Apple Watch): when the selected language has no words to practise, selects
    /// the one with the newest word, which is most likely what the person is learning on their iPhone.
    public func selectLanguageWithWords() async throws {
        try await self.database.write { db in
            let languages = try Self.languagesWithWords(db)
            var settings = try AppSettings.find().fetchOne(db) ?? AppSettings.default(locale: .current)
            guard let newest = languages.first, !languages.contains(settings.selectedLanguage) else {
                return
            }

            settings.selectedLanguage = newest
            try AppSettings.upsert { settings }.execute(db)
        }
    }

    private static func languagesWithWords(_ db: Database) throws -> [Locale.Language] {
        try Word.library.where { !$0.isArchived }
            .group(by: \.sourceLanguage)
            .order { $0.createdAt.max().desc() }
            .select(\.sourceLanguage)
            .fetchAll(db)
    }

    public func updateSettings(_ change: @Sendable (inout AppSettings) -> Void) throws {
        try self.database.write { db in
            var settings = try AppSettings.find().fetchOne(db) ?? AppSettings.default(locale: .current)
            let previous = settings.showPackWords
            change(&settings)
            if previous != settings.showPackWords {
                try PackVisibility.upsert { PackVisibility(show: settings.showPackWords) }.execute(db)
            }
            try AppSettings.upsert { settings }.execute(db)
        }
    }

}
