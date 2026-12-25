import CustomDump
import Dependencies
import DependenciesTestSupport
import DueForecastKit
import Foundation
import SQLiteData
import Testing
import WordModelKit
@testable import LearningKit

@Suite(.timeLimit(.minutes(1)), .dependencies { try $0.bootstrapDatabase() })
struct LearningTests {

    @Dependency(\.defaultDatabase) private var database

    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    private func word(_ term: String, createdAt: Date? = nil) -> Word {
        Word(
            term: term,
            translation: term.uppercased(),
            sourceLanguage: Locale.Language(identifier: "de"),
            targetLanguage: Locale.Language(identifier: "en"),
            createdAt: createdAt ?? self.start,
        )
    }

    @Test(arguments: [0, 1, 2, 5, 10])
    func `A first round balances both directions even when every card is new`(count: Int) {
        let words = (0..<count).map { self.word("word \($0)") }
        let plan = SessionPlan(due: [], unstudied: words, introducedToday: 0, settings: .default(locale: .current))
        let reversed = plan.reversedWordIDs()
        expectNoDifference(reversed.count, count / 2)
        #expect(reversed.isSubset(of: Set(plan.words.map(\.id))))
    }

    @Test
    func `A forgotten new word comes back within minutes`() throws {
        let (graded, review) = try Scheduler().grade(self.word("Hund"), .forgot, at: self.start)
        #expect(graded.memory.state == .learning)
        #expect(graded.memory.dueAt.timeIntervalSince(self.start) <= 60)
        #expect(review.stateBefore == .new)
        #expect(review.grade == .forgot)
    }

    @Test
    func `Remembering a word again and again spaces it out to mastered`() throws {
        let scheduler = Scheduler()
        var word = self.word("Hund")
        var intervals = [TimeInterval]()
        var now = self.start
        for _ in 0..<8 {
            word = try scheduler.grade(word, .remembered, at: now).word
            intervals.append(word.memory.dueAt.timeIntervalSince(now))
            now = word.memory.dueAt
        }
        #expect(intervals == intervals.sorted())
        #expect(word.stage == .mastered)
    }

    @Test
    func `A session mixes new words within today's allowance`() {
        let due = (1...3).map { self.word("due\($0)") }
        let unstudied = (1...10).map { self.word("new\($0)") }
        var settings = AppSettings(
            selectedLanguage: Locale.Language(identifier: "de"),
            translationLanguage: Locale.Language(identifier: "en"),
        )
        settings.cardsPerSession = 6
        settings.newWordsPerDay = 5

        let plan = SessionPlan(due: due, unstudied: unstudied, introducedToday: 3, settings: settings)
        expectNoDifference(plan.words.map(\.term), ["due1", "new10", "due2", "new1", "due3"])
        expectNoDifference(plan.dueRemaining, 0)

        settings.cardsPerSession = 2
        let full = SessionPlan(due: due, unstudied: unstudied, introducedToday: 0, settings: settings)
        expectNoDifference(full.words.map(\.term), ["due1", "new10"])
        expectNoDifference(full.dueRemaining, 2)
    }

    @Test
    func `A full backlog leaves space for recent captures and older waiting words`() {
        let due = (1...35).map { self.word("due\($0)") }
        let waiting = (1...31).map { self.word("new\($0)") }
        let settings = AppSettings.default(locale: .current)
        let plan = SessionPlan(due: due, unstudied: waiting, introducedToday: 0, settings: settings)
        expectNoDifference(plan.words.count, 20)
        expectNoDifference(plan.dueRemaining, 20)
        expectNoDifference([1, 5, 9, 13, 17].map { plan.words[$0].term }, ["new31", "new1", "new30", "new2", "new29"])
        expectNoDifference(plan.words.filter { $0.term.hasPrefix("due") }, Array(due.prefix(15)))
        let capped = SessionPlan(due: due, unstudied: waiting, introducedToday: 10, settings: settings)
        expectNoDifference(capped.words, Array(due.prefix(20)))
    }

    @Test
    func `Successful early steps visibly advance mastery after a miss`() throws {
        let scheduler = Scheduler()
        var word = try scheduler.grade(self.word("Hund"), .forgot, at: self.start).word
        for _ in 0..<3 {
            let before = word.memory.mastery
            word = try scheduler.grade(word, .remembered, at: word.memory.dueAt).word
            #expect(word.memory.mastery > before)
        }
    }

    @Test
    func `Grading writes the word and its review`() async throws {
        let vocabulary = Vocabulary(database: self.database)
        let word = try vocabulary.add(
            term: " Hund ",
            translation: "dog",
            sourceLanguage: Locale.Language(identifier: "de"),
            targetLanguage: Locale.Language(identifier: "en"),
            at: self.start,
        )
        expectNoDifference(word.term, "Hund")

        try vocabulary.updateSettings { $0.selectedLanguage = Locale.Language(identifier: "de") }
        let first = try await vocabulary.sessionPlan(at: self.start)
        expectNoDifference(first.words.map(\.id), [word.id])

        let graded = try await vocabulary.grade(word, .remembered, at: self.start)
        let next = try await vocabulary.sessionPlan(at: self.start)
        #expect(next.words.isEmpty)

        let later = try await vocabulary.sessionPlan(at: graded.memory.dueAt)
        expectNoDifference(later.words.map(\.id), [word.id])
    }

    @Test
    func `The path to mastered ends when the word is mastered, and a lapse takes the date away`() throws {
        let scheduler = Scheduler()
        let path = try scheduler.pathToMastered(for: self.word("Hund"), from: self.start)
        #expect(path == path.sorted())
        #expect(path.count < 12)

        var word = self.word("Hund")
        var now = self.start
        for due in path {
            #expect(word.masteredAt == nil)
            word = try scheduler.grade(word, .remembered, at: now).word
            now = due
        }
        #expect(word.stage == .mastered)
        #expect(word.masteredAt != nil)

        word = try scheduler.grade(word, .forgot, at: word.memory.dueAt).word
        #expect(word.masteredAt == nil)
    }

    @Test
    func `Statistics count what happened per day, and per month over a year`() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 15)))
        let day: TimeInterval = 86_400
        let dates: [Statistics.Metric: [Date]] = [
            .added: [now, now.addingTimeInterval(-day), now.addingTimeInterval(-day), now.addingTimeInterval(-40 * day)],
            .mastered: [now.addingTimeInterval(-6 * day), now.addingTimeInterval(-7 * day)],
        ]

        let week = Statistics(period: .week, dates: dates, now: now, calendar: calendar)
        expectNoDifference(week.buckets(.added).map(\.count), [0, 0, 0, 0, 0, 2, 1])
        expectNoDifference(week.total(.mastered), 1)
        expectNoDifference(week.total(.reviewed), 0)

        let year = Statistics(period: .year, dates: dates, now: now, calendar: calendar)
        expectNoDifference(year.buckets(.added).map(\.count), [0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 3])
        expectNoDifference(year.total(.mastered), 2)
    }

    @Test
    func `Turning iCloud sync off stops the engine and is remembered; on starts it again`() async throws {
        @Dependency(\.defaultSyncEngine) var engine
        let cloudSync = CloudSync(engine: engine, vocabulary: Vocabulary(database: self.database))

        try await cloudSync.setEnabled(false)
        #expect(!engine.isRunning)
        #expect(try await self.database.read { db in try AppSettings.find().fetchOne(db)?.iCloudSyncEnabled } == false)

        try await cloudSync.setEnabled(true)
        #expect(engine.isRunning)
        #expect(try await self.database.read { db in try AppSettings.find().fetchOne(db)?.iCloudSyncEnabled } == true)
    }

    @Test
    func `A device that can't add words follows the language of the newest word, and keeps a language that has words`() async throws {
        let vocabulary = Vocabulary(database: self.database)
        try vocabulary.updateSettings { $0.selectedLanguage = Locale.Language(identifier: "ja") }

        try await vocabulary.selectLanguageWithWords()
        var selected = try await vocabulary.settings().selectedLanguage
        expectNoDifference(selected, Locale.Language(identifier: "ja"))

        let english = Locale.Language(identifier: "en")
        try vocabulary.add(
            term: "chien",
            translation: "dog",
            sourceLanguage: Locale.Language(identifier: "fr"),
            targetLanguage: english,
            at: self.start,
        )
        try vocabulary.add(
            term: "Hund",
            translation: "dog",
            sourceLanguage: Locale.Language(identifier: "de"),
            targetLanguage: english,
            at: self.start.addingTimeInterval(60),
        )
        let archived = try vocabulary.add(
            term: "perro",
            translation: "dog",
            sourceLanguage: Locale.Language(identifier: "es"),
            targetLanguage: english,
            at: self.start.addingTimeInterval(120),
        )
        try vocabulary.setArchived(true, ids: [archived.id])
        let languages = try await vocabulary.languagesWithWords()
        expectNoDifference(languages, [Locale.Language(identifier: "de"), Locale.Language(identifier: "fr")])

        try await vocabulary.selectLanguageWithWords()
        selected = try await vocabulary.settings().selectedLanguage
        expectNoDifference(selected, Locale.Language(identifier: "de"))

        try vocabulary.updateSettings { $0.selectedLanguage = Locale.Language(identifier: "fr") }
        try await vocabulary.selectLanguageWithWords()
        selected = try await vocabulary.settings().selectedLanguage
        expectNoDifference(selected, Locale.Language(identifier: "fr"))
    }

    @Test
    func `The forecast counts the selected language's due reviews and the new words today has room for`() async throws {
        let vocabulary = Vocabulary(database: self.database)
        let german = Locale.Language(identifier: "de")
        let english = Locale.Language(identifier: "en")
        try vocabulary.updateSettings {
            $0.selectedLanguage = german
            $0.newWordsPerDay = 2
        }
        let past = Date().addingTimeInterval(-86_400 * 30)
        let studied = try vocabulary.add(
            term: "Hund",
            translation: "dog",
            sourceLanguage: german,
            targetLanguage: english,
            at: past,
        )
        try await vocabulary.grade(studied, .remembered, at: past)
        for term in ["Katze", "Maus", "Vogel"] {
            try vocabulary.add(term: term, translation: term, sourceLanguage: german, targetLanguage: english, at: past)
        }
        let french = try vocabulary.add(
            term: "chien",
            translation: "dog",
            sourceLanguage: Locale.Language(identifier: "fr"),
            targetLanguage: english,
            at: past,
        )

        try await vocabulary.grade(french, .remembered)
        let plan = try await vocabulary.sessionPlan()
        expectNoDifference(plan.words.count, 3)
        let forecast = try await self.database.read { db in try DueForecastRequest().fetch(db) }
        expectNoDifference(forecast.points.first?.count, 3)
    }

    @Test
    func `A streak counts days in a row and forgives a today not practised yet`() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        let day: TimeInterval = 86400
        let now = self.start
        let reviews = [0, 1, 2, 4].map { now.addingTimeInterval(-day * Double($0)) }
        expectNoDifference(Streak.days(reviewedAt: reviews, now: now, calendar: calendar), 3)
        expectNoDifference(Streak.days(reviewedAt: reviews, now: now.addingTimeInterval(day), calendar: calendar), 3)
        expectNoDifference(Streak.days(reviewedAt: reviews, now: now.addingTimeInterval(day * 2), calendar: calendar), 0)
        expectNoDifference(Streak.days(reviewedAt: [], now: now, calendar: calendar), 0)
    }

    /// Berlin changes its clocks around these days; Santiago skips the midnight of 6 September 2026.
    @Test(arguments: [
        ("UTC", 1_800_000_000),
        ("Europe/Berlin", 1_774_900_000),
        ("Europe/Berlin", 1_793_000_000),
        ("America/Santiago", 1_788_900_000),
    ])
    func `The database counts the same streak as the dates`(zone: String, seconds: Int) async throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: zone))
        let now = Date(timeIntervalSince1970: TimeInterval(seconds))
        let today = calendar.startOfDay(for: now)
        let word = self.word("Hund")
        var other = self.word("chien")
        other.sourceLanguage = Locale.Language(identifier: "fr")
        try await self.database.write { [other] db in try Word.insert { [word, other] }.execute(db) }
        let german = Word.practiceScope(in: word.sourceLanguage)

        func day(_ offset: Int) throws -> Date {
            calendar.startOfDay(for: try #require(calendar.date(byAdding: .day, value: -offset, to: today)))
        }
        let histories: [[Date]] = try [
            [],
            [now],
            [day(1)],
            [day(2)],
            (0..<8).map(day),
            (1..<8).map { try day($0).addingTimeInterval(-1) },
            [0, 1, 2, 4].map(day) + [now.addingTimeInterval(86400 * 2)],
        ]
        for dates in histories {
            let streak = try await self.database.write { [other, calendar] db in
                try Review.delete().execute(db)
                func review(_ word: Word, _ date: Date) -> Review {
                    Review(wordID: word.id, grade: .forgot, stateBefore: .new, reviewedAt: date, elapsedDays: 0, scheduledDays: 1)
                }
                try Review.insert { dates.map { review(word, $0) } + (0..<9).map { review(
                    other,
                    now.addingTimeInterval(-86400 * Double($0)),
                ) } }
                .execute(db)
                return try Streak.days(reviewing: german, in: db, now: now, calendar: calendar)
            }
            expectNoDifference(streak, Streak.days(reviewedAt: dates, now: now, calendar: calendar))
        }
    }

    @Test
    func `Only today's first reviews of the practised words count as introduced`() async throws {
        let german = Locale.Language(identifier: "de")
        var archived = self.word("Archiv")
        archived.isArchived = true
        var french = self.word("chien")
        french.sourceLanguage = Locale.Language(identifier: "fr")
        let words = [self.word("Hund"), self.word("Katze"), archived, french]
        let midnight = Calendar.current.startOfDay(for: self.start)
        let reviews: [(Int, MemoryState, TimeInterval)] = [
            (0, .new, 0),
            (0, .new, 60),
            (0, .review, 60),
            (1, .new, -1),
            (2, .new, 60),
            (3, .new, 60),
        ]
        let counts = try await self.database.write { db in
            try Word.insert { words }.execute(db)
            try Review.insert {
                reviews.map { index, state, offset in
                    Review(
                        wordID: words[index].id,
                        grade: .remembered,
                        stateBefore: state,
                        reviewedAt: midnight.addingTimeInterval(offset),
                        elapsedDays: 0,
                        scheduledDays: 1,
                    )
                }
            }.execute(db)
            return try [Word.practiceScope(in: german), Word.find(words[1].id)].map {
                try Review.introductions(of: $0, since: midnight).fetchCount(db)
            }
        }
        expectNoDifference(counts, [3, 0])
    }

    @Test
    func `Practice reads go through the indexes that keep them fast`() async throws {
        let german = Locale.Language(identifier: "de")
        let (introductions, due) = try await self.database.read { db in
            func plan(_ query: some Statement) throws -> String {
                var explained: QueryFragment = "EXPLAIN QUERY PLAN "
                explained.append(query.query)
                return try SQLQueryExpression(explained, as: (Int, Int, Int, String).self).fetchAll(db).map(\.3).joined()
            }
            return (
                try plan(Review.introductions(of: Word.practiceScope(in: german), since: self.start).select(\.id)),
                try plan(Word.due(in: german, by: self.start).select(\.id)),
            )
        }
        #expect(introductions.contains("reviews_reviewedAt"))
        #expect(due.contains("isArchived=?"))
    }

}
