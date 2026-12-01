import CustomDump
import Dependencies
import DependenciesTestSupport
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
    func `A session shows due words first, then new words within today's allowance`() {
        let due = (1...3).map { self.word("due\($0)") }
        let unstudied = (1...10).map { self.word("new\($0)") }
        var settings = AppSettings(
            selectedLanguage: Locale.Language(identifier: "de"),
            translationLanguage: Locale.Language(identifier: "en"),
        )
        settings.cardsPerSession = 6
        settings.newWordsPerDay = 5

        let plan = SessionPlan(due: due, unstudied: unstudied, introducedToday: 3, settings: settings)
        expectNoDifference(plan.words.map(\.term), ["due1", "due2", "due3", "new1", "new2"])
        expectNoDifference(plan.dueRemaining, 0)

        settings.cardsPerSession = 2
        let full = SessionPlan(due: due, unstudied: unstudied, introducedToday: 0, settings: settings)
        expectNoDifference(full.words.map(\.term), ["due1", "due2"])
        expectNoDifference(full.dueRemaining, 1)
    }

    @Test
    func `A streak counts back from today or yesterday`() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let day: TimeInterval = 86_400
        let today = self.start

        #expect(Streak.days(reviewDates: [today, today - day, today - 2 * day], now: today, calendar: calendar) == 3)
        #expect(Streak.days(reviewDates: [today - day, today - 2 * day], now: today, calendar: calendar) == 2)
        #expect(Streak.days(reviewDates: [today - 2 * day], now: today, calendar: calendar) == 0)
        #expect(Streak.days(reviewDates: [Date](), now: today, calendar: calendar) == 0)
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

        let graded = try vocabulary.grade(word, .remembered, at: self.start)
        let next = try await vocabulary.sessionPlan(at: self.start)
        #expect(next.words.isEmpty)

        let later = try await vocabulary.sessionPlan(at: graded.memory.dueAt)
        expectNoDifference(later.words.map(\.id), [word.id])
    }

}
