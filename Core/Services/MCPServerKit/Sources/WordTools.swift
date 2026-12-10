import Foundation
import LearningKit
import SQLiteData
import WordModelKit

/// What the MCP tools do, as plain functions: reads are queries on the app's database, and every write goes through
/// `Vocabulary`, as in the app.
struct WordTools: Sendable {

    /// Translates text between two languages on device, or throws when it can't without asking the person.
    typealias Translate = @Sendable (_ text: String, _ source: Locale.Language, _ target: Locale.Language) async throws -> String

    /// A language the Mac can translate from on device, and whether it can right now without a download.
    struct OnDeviceLanguage: Equatable, Sendable {
        let language: Locale.Language
        let isInstalled: Bool
    }

    /// The languages that translate into a language on device.
    typealias TranslationLanguages = @Sendable (_ target: Locale.Language) async -> [OnDeviceLanguage]

    private let vocabulary: Vocabulary

    private let database: any DatabaseReader

    private let translate: Translate

    private let translationLanguages: TranslationLanguages

    private let now: @Sendable () -> Date

    private let calendar: Calendar

    init(vocabulary: Vocabulary,
         database: any DatabaseReader,
         translate: @escaping Translate,
         translationLanguages: @escaping TranslationLanguages,
         now: @escaping @Sendable () -> Date = { Date() },
         calendar: Calendar = .current) {
        self.vocabulary = vocabulary
        self.database = database
        self.translate = translate
        self.translationLanguages = translationLanguages
        self.now = now
        self.calendar = calendar
    }

    // MARK: Writing

    func addWord(_ input: WordToolInputs.AddWord) async throws -> WordRecord {
        let term = input.term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else {
            throw WordToolError.emptyTerm
        }

        let settings = try await self.vocabulary.settings()
        let source = try Self.language(input.language) ?? settings.selectedLanguage
        let target = try Self.language(input.translationLanguage) ?? settings.translationLanguage

        // SQLite compares only ASCII without case, so the saved words of the language are compared here.
        let saved = try await self.database.read { db in
            try Word.active(in: source).fetchAll(db)
        }
        if let existing = saved.first(where: { $0.term.compare(term, options: [.caseInsensitive]) == .orderedSame }) {
            throw WordToolError.alreadySaved(term: existing.term, id: existing.id.uuidString)
        }

        var translation = input.translation?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if translation.isEmpty {
            do {
                translation = try await self.translate(term, source, target)
            } catch {
                throw WordToolError.translationUnavailable(from: source.minimalIdentifier, to: target.minimalIdentifier)
            }
        }

        let word = try self.vocabulary.add(
            term: term,
            translation: translation,
            sourceLanguage: source,
            targetLanguage: target,
            at: self.now(),
        )
        return WordRecord(word)
    }

    func recordReview(_ input: WordToolInputs.RecordReview) async throws -> WordToolOutputs.Review {
        guard let id = UUID(uuidString: input.wordID) else {
            throw WordToolError.invalidWordID(input.wordID)
        }

        let grade: Grade
        switch input.result {
        case "remembered":
            grade = .remembered
        case "forgot":
            grade = .forgot
        default:
            throw WordToolError.invalidArgument(name: "result", expected: "\"remembered\" or \"forgot\"")
        }

        let word = try await self.database.read { db in
            try Word.find(id).fetchOne(db)
        }
        guard let word else {
            throw WordToolError.wordNotFound(input.wordID)
        }
        guard !word.isArchived else {
            throw WordToolError.wordArchived(input.wordID)
        }

        let graded = try await self.vocabulary.grade(word, grade, at: self.now())
        return WordToolOutputs.Review(word: WordRecord(graded), result: input.result)
    }

    // MARK: Reading

    func searchWords(_ input: WordToolInputs.SearchWords) async throws -> WordPage {
        let language = try await self.language(input.language)
        let (limit, offset) = try Self.page(limit: input.limit, offset: input.offset)
        let stage = try input.stage.map { name in
            guard let stage = Stage(toolName: name) else {
                throw WordToolError.invalidArgument(name: "stage", expected: "\"new\", \"learning\" or \"mastered\"")
            }

            return stage
        }

        let query = input.query?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !query.isEmpty else {
            return try await self.database.read { db in
                let words = stage.map { Word.active(in: language, stage: $0) } ?? Word.active(in: language)
                return WordPage(
                    total: try words.fetchCount(db),
                    offset: offset,
                    words: try words.order { $0.createdAt.desc() }.limit(limit).offset(offset).fetchAll(db).map(WordRecord.init),
                )
            }
        }

        // SQLite's LIKE folds only ASCII, and a search must find "Über" for "über": the text is matched here.
        let words = try await self.database.read { db in
            let words = stage.map { Word.active(in: language, stage: $0) } ?? Word.active(in: language)
            return try words.order { $0.createdAt.desc() }.fetchAll(db)
        }
        let matches = words.filter {
            $0.term.localizedStandardContains(query) || $0.translation.localizedStandardContains(query)
        }
        return WordPage(
            total: matches.count,
            offset: offset,
            words: matches.dropFirst(offset).prefix(limit).map(WordRecord.init),
        )
    }

    func listDueWords(_ input: WordToolInputs.ListDueWords) async throws -> WordToolOutputs.DueWords {
        let language = try await self.language(input.language)
        let (limit, offset) = try Self.page(limit: input.limit, offset: input.offset)
        let now = self.now()
        let endOfToday = self.calendar.dateInterval(of: .day, for: now)?.end ?? now
        return try await self.database.read { db in
            let due = Word.due(in: language, by: endOfToday)
            return WordToolOutputs.DueWords(
                language: language.minimalIdentifier,
                due: WordPage(
                    total: try due.fetchCount(db),
                    offset: offset,
                    words: try due.order { $0.memory.dueAt }.limit(limit).offset(offset).fetchAll(db).map(WordRecord.init),
                ),
                newWordsWaiting: try Word.unstudied(in: language).fetchCount(db),
            )
        }
    }

    func listLanguages(_ input: WordToolInputs.ListLanguages) async throws -> WordToolOutputs.Languages {
        let settings = try await self.vocabulary.settings()
        let target = try Self.language(input.translationLanguage) ?? settings.translationLanguage
        let onDevice = await self.translationLanguages(target)
        let saved = try await self.database.read { db in
            try Word.where { !$0.isArchived }.select(\.sourceLanguage).fetchAll(db)
        }
        let wordCounts = Dictionary(saved.map { ($0.minimalIdentifier, 1) }, uniquingKeysWith: +)
        let installed = Dictionary(onDevice.map { ($0.language.minimalIdentifier, $0.isInstalled) }) { first, _ in first }

        // English names, like the rest of what a tool says.
        let english = Locale(identifier: "en")
        let codes = Set(wordCounts.keys).union(installed.keys).union([settings.selectedLanguage.minimalIdentifier])
        let languages = codes
            .map { code in
                WordToolOutputs.Languages.Language(
                    code: code,
                    name: english.localizedString(forIdentifier: code) ?? code,
                    words: wordCounts[code] ?? 0,
                    onDeviceTranslation: installed[code].map { $0 ? "installed" : "not_installed" } ?? "unsupported",
                )
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        return WordToolOutputs.Languages(
            selectedLanguage: settings.selectedLanguage.minimalIdentifier,
            translationLanguage: target.minimalIdentifier,
            languages: languages,
        )
    }

    func statistics(_ input: WordToolInputs.GetStatistics) async throws -> WordToolOutputs.Statistics {
        let language = try await self.language(input.language)
        let period: Statistics.Period
        switch input.period ?? "week" {
        case "week":
            period = .week
        case "month":
            period = .month
        case "year":
            period = .year
        default:
            throw WordToolError.invalidArgument(name: "period", expected: "\"week\", \"month\" or \"year\"")
        }

        let now = self.now()
        let periodStart = period.start(now: now, calendar: self.calendar)
        let calendar = self.calendar
        return try await self.database.read { db in
            let start = Date.SecondsRepresentation(queryOutput: periodStart)
            let words = Word.where { $0.sourceLanguage.eq(language) }
            let reviews = Review
                .join(Word.all) { $0.wordID.eq($1.id) }
                .where { $1.sourceLanguage.eq(language) }
            let reviewCount = try reviews.select { review, _ in review.id.count() }.fetchOne(db) ?? 0
            let rememberedCount = try reviews.where { review, _ in review.grade.eq(Grade.remembered) }
                .select { review, _ in review.id.count() }
                .fetchOne(db) ?? 0
            return WordToolOutputs.Statistics(
                language: language.minimalIdentifier,
                period: WordToolOutputs.Statistics.Period(
                    name: input.period ?? "week",
                    added: try words.where { $0.createdAt.gte(start) }.fetchCount(db),
                    reviews: try reviews.where { review, _ in review.reviewedAt.gte(start) }
                        .select { review, _ in review.id.count() }
                        .fetchOne(db) ?? 0,
                    mastered: try words.where { $0.masteredAt.gte(Optional(start)) }.fetchCount(db),
                ),
                stages: WordToolOutputs.Statistics.Stages(
                    new: try Word.active(in: language, stage: .new).fetchCount(db),
                    learning: try Word.active(in: language, stage: .learning).fetchCount(db),
                    mastered: try Word.active(in: language, stage: .mastered).fetchCount(db),
                ),
                archived: try Word.archived(in: language).fetchCount(db),
                dueNow: try Word.due(in: language, by: now).fetchCount(db),
                reviewsAllTime: reviewCount,
                rememberedRate: reviewCount > 0 ? Double(rememberedCount) / Double(reviewCount) : nil,
                streakDays: Streak.days(
                    reviewedAt: try reviews.select { review, _ in review.reviewedAt }.fetchAll(db),
                    now: now,
                    calendar: calendar,
                ),
            )
        }
    }

    // MARK: Arguments

    /// The language a tool was asked about, or the one selected in the app.
    private func language(_ code: String?) async throws -> Locale.Language {
        if let language = try Self.language(code) {
            return language
        }

        return try await self.vocabulary.settings().selectedLanguage
    }

    private static func language(_ code: String?) throws -> Locale.Language? {
        guard let code = code?.trimmingCharacters(in: .whitespacesAndNewlines), !code.isEmpty else {
            return nil
        }

        let language = Locale.Language(identifier: code)
        guard let languageCode = language.languageCode, languageCode.isISOLanguage else {
            throw WordToolError.unknownLanguage(code)
        }

        return language
    }

    private static func page(limit: Int?, offset: Int?) throws -> (limit: Int, offset: Int) {
        let limit = limit ?? WordPage.defaultLimit
        guard WordPage.limitRange.contains(limit) else {
            throw WordToolError.invalidArgument(
                name: "limit",
                expected: "between \(WordPage.limitRange.lowerBound) and \(WordPage.limitRange.upperBound)",
            )
        }

        let offset = offset ?? 0
        guard offset >= 0 else {
            throw WordToolError.invalidArgument(name: "offset", expected: "0 or more")
        }

        return (limit, offset)
    }

}
