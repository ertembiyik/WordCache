import CustomDump
import Dependencies
import Foundation
import SQLiteData
import Testing
import UserNotifications
import WordModelKit
@testable import RemindersKit

@Suite(.timeLimit(.minutes(1)))
struct ReminderPlanTests {

    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()

    /// Monday 2027-01-04, 08:00 UTC.
    private let now = Date(timeIntervalSince1970: 1_799_020_800 + 8 * 3600)

    private func settings(weekdays: Weekdays = .all, newWordsPerDay: Int = 0) -> AppSettings {
        var settings = AppSettings(
            selectedLanguage: Locale.Language(identifier: "de"),
            translationLanguage: Locale.Language(identifier: "en"),
        )
        settings.remindersEnabled = true
        settings.reminderMinute = 9 * 60
        settings.reminderWeekdays = weekdays
        settings.newWordsPerDay = newWordsPerDay
        return settings
    }

    @Test
    func `Reminders only come on days with words to review`() {
        let tomorrowNoon = self.now.addingTimeInterval(28 * 3600)
        let plan = ReminderPlan(
            settings: self.settings(),
            dueDates: [self.now, tomorrowNoon],
            unstudiedCount: 0,
            now: self.now,
            calendar: self.calendar,
        )
        expectNoDifference(plan.reminders.map(\.wordCount), [1, 1, 2, 2, 2, 2, 2])
        expectNoDifference(plan.reminders.first?.date, self.now.addingTimeInterval(3600))
    }

    @Test
    func `Nothing due and nothing new means no reminders`() {
        let plan = ReminderPlan(
            settings: self.settings(),
            dueDates: [],
            unstudiedCount: 0,
            now: self.now,
            calendar: self.calendar,
        )
        #expect(plan.reminders.isEmpty)
    }

    @Test
    func `New words count up to the daily allowance, on chosen weekdays only`() {
        let weekdays = Weekdays(weekday: 2).union(Weekdays(weekday: 4))
        let plan = ReminderPlan(
            settings: self.settings(weekdays: weekdays, newWordsPerDay: 5),
            dueDates: [],
            unstudiedCount: 12,
            now: self.now,
            calendar: self.calendar,
        )
        expectNoDifference(plan.reminders.map(\.wordCount), [5, 5])
        expectNoDifference(plan.reminders.map { self.calendar.component(.weekday, from: $0.date) }, [2, 4])
    }

    @Test
    func `Turned off, there are no reminders`() {
        var settings = self.settings()
        settings.remindersEnabled = false
        let plan = ReminderPlan(
            settings: settings,
            dueDates: [self.now],
            unstudiedCount: 3,
            now: self.now,
            calendar: self.calendar,
        )
        #expect(plan.reminders.isEmpty)
    }

    @Test
    func `pack times`() throws {
        let document = try WordPackDocument(
            title: "Food",
            learn: "de",
            speak: "en",
            reminders: ["09:00", "19:00"],
            cards: [.init(word: "Ei", translation: "egg")],
        )
        var pack = WordPack(document: document, origin: .shared)
        func plan() -> PackReminderPlan {
            PackReminderPlan(
                pack: pack,
                settings: self.settings(),
                dueDates: [self.now.addingTimeInterval(28 * 3600)],
                unstudiedCount: 0,
                introducedToday: 0,
                now: self.now,
                calendar: self.calendar,
            )
        }
        #expect(plan().reminders.isEmpty)
        pack.remindersEnabled = true
        expectNoDifference(plan().reminders.count, 11)
        expectNoDifference(plan().reminders.first?.date, self.now.addingTimeInterval(35 * 3600))
        expectNoDifference(Reminders.packID(for: "review.\(pack.id).123"), pack.id)
        #expect(Reminders.packID(for: "review.123") == nil)
    }

    @Test
    func `Daily reminders omit the language subtitle while pack reminders keep the pack title`() async throws {
        try await withDependencies {
            try $0.bootstrapDatabase()
        } operation: {
            @Dependency(\.defaultDatabase) var database
            let document = try WordPackDocument(
                title: "Food",
                learn: "de",
                speak: "en",
                reminders: ["10:00"],
                cards: [.init(word: "Ei", translation: "egg")],
            )
            var pack = WordPack(document: document, origin: .shared)
            pack.remindersEnabled = true
            let savedPack = pack
            try await database.write { db in
                let settings = self.settings(newWordsPerDay: 5)
                try AppSettings.upsert { settings }.execute(db)
                try WordPack.insert { savedPack }.execute(db)
                let dailyWord = Word(
                    term: "Hund",
                    translation: "dog",
                    sourceLanguage: Locale.Language(identifier: "de"),
                    targetLanguage: Locale.Language(identifier: "en"),
                    createdAt: self.now,
                    updatedAt: self.now,
                )
                var packWord = Word(
                    term: "Ei",
                    translation: "egg",
                    sourceLanguage: Locale.Language(identifier: "de"),
                    targetLanguage: Locale.Language(identifier: "en"),
                    createdAt: self.now,
                    updatedAt: self.now,
                )
                packWord.packID = savedPack.id
                let savedPackWord = packWord
                try Word.insert { dailyWord }.execute(db)
                try Word.insert { savedPackWord }.execute(db)
            }

            let entries = try await Reminders(database: database).plannedEntries(now: self.now, calendar: self.calendar)
            let dailyEntry = try #require(entries.first { $0.prefix == Reminders.identifierPrefix })
            let packEntry = try #require(entries.first { $0.prefix == "\(Reminders.identifierPrefix)\(savedPack.id)." })

            let dailyContent = Reminders.content(for: dailyEntry)
            expectNoDifference(dailyContent.title, "Time to practice")
            expectNoDifference(dailyContent.subtitle, "")
            expectNoDifference(dailyContent.body, "2 words ready to review")

            let packContent = Reminders.content(for: packEntry)
            expectNoDifference(packContent.title, "Time to practice")
            expectNoDifference(packContent.subtitle, "Food")
            expectNoDifference(packContent.body, "1 word ready to review")
        }
    }
}
