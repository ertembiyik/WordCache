public import Foundation
public import WordModelKit

/// When to remind, and how many words each reminder can promise. Days with nothing to review get no reminder.
public struct ReminderPlan: Equatable, Sendable {

    public struct Reminder: Equatable, Sendable {
        public let date: Date
        public let wordCount: Int
    }

    /// iOS keeps at most 64 pending local notifications per app; a week ahead stays far below that.
    public static let horizonDays = 7

    public let reminders: [Reminder]

    /// `dueDates` are the next reviews of studied words; `unstudiedCount` words wait to be introduced.
    public init(settings: AppSettings, dueDates: [Date], unstudiedCount: Int, now: Date, calendar: Calendar = .current) {
        guard settings.remindersEnabled else {
            self.reminders = []
            return
        }

        let newWords = min(unstudiedCount, settings.newWordsPerDay)
        let startOfToday = calendar.startOfDay(for: now)
        self.reminders = (0..<Self.horizonDays).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: startOfToday),
                  settings.reminderWeekdays.contains(weekday: calendar.component(.weekday, from: day)),
                  let date = calendar.date(byAdding: .minute, value: settings.reminderMinute, to: day),
                  date > now else {
                return nil
            }

            let wordCount = dueDates.count { $0 <= date } + newWords
            return wordCount > 0 ? Reminder(date: date, wordCount: wordCount) : nil
        }
    }

}
