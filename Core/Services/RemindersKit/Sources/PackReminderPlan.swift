public import Foundation
public import WordModelKit

public struct PackReminderPlan: Sendable {
    public let reminders: [ReminderPlan.Reminder]

    public init(pack: WordPack,
                settings: AppSettings,
                dueDates: [Date],
                unstudiedCount: Int,
                introducedToday: Int,
                now: Date,
                calendar: Calendar = .current) {
        guard pack.remindersEnabled else {
            self.reminders = []
            return
        }
        self.reminders = Set(pack.minutes).flatMap { minute -> [ReminderPlan.Reminder] in
            var daily = settings
            daily.remindersEnabled = true
            daily.reminderMinute = minute
            daily.reminderWeekdays = .all
            let plan = ReminderPlan(
                settings: daily,
                dueDates: dueDates,
                unstudiedCount: unstudiedCount,
                now: now,
                calendar: calendar,
            )
            return plan.reminders.compactMap { reminder in
                guard calendar.isDate(reminder.date, inSameDayAs: now) else {
                    return reminder
                }
                let available = max(0, daily.newWordsPerDay - introducedToday)
                let count = reminder.wordCount - min(unstudiedCount, daily.newWordsPerDay) + min(unstudiedCount, available)
                return count > 0 ? .init(date: reminder.date, wordCount: count) : nil
            }
        }.sorted { $0.date < $1.date }
    }
}
