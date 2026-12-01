import Foundation

enum ReminderTime {

    /// "7:00 PM" for 1140, in the person's own clock style.
    static func formatted(minute: Int, calendar: Calendar = .current) -> String {
        Self.date(minute: minute, calendar: calendar).formatted(date: .omitted, time: .shortened)
    }

    static func date(minute: Int, calendar: Calendar = .current) -> Date {
        calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date()) ?? Date()
    }

    static func minute(of date: Date, calendar: Calendar = .current) -> Int {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        return (components.hour ?? 0) * 60 + (components.minute ?? 0)
    }

}
