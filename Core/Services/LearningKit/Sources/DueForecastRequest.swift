public import DueForecastKit
import Foundation
public import SQLiteData
import WordModelKit

/// The selected language's forecast as of the moment it is fetched; `@Fetch` runs it again whenever words, reviews or
/// settings change.
public struct DueForecastRequest: FetchKeyRequest {

    public init() { }

    public func fetch(_ db: Database) throws -> DueForecast {
        let now = Date()
        let calendar = Calendar.current
        let settings = try AppSettings.find().fetchOne(db) ?? AppSettings.default(locale: .current)
        let language = settings.selectedLanguage
        return DueForecast(
            dueDates: try Word.practice(in: language)
                .where { $0.memory.state.neq(MemoryState.new) }
                .select { $0.memory.dueAt }
                .fetchAll(db),
            unstudiedCount: try Word.filtered(Word.practice(in: language), stage: .new).fetchCount(db),
            newWordsPerDay: settings.newWordsPerDay,
            introducedToday: try Review.introductions(since: calendar.startOfDay(for: now))
                .where { $0.wordID.in(Word.practiceScope(in: language).select(\.id)) }.fetchCount(db),
            now: now,
            calendar: calendar,
        )
    }

}
