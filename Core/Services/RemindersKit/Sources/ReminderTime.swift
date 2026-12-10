public import Foundation

/// A reminder time as stored: minutes after midnight, local time.
public enum ReminderTime {

    public static let morning = 9 * 60

    public static let evening = 20 * 60

    /// "7:00 PM" for 1140, in the person's own clock style.
    public static func formatted(minute: Int, calendar: Calendar = .current) -> String {
        Self.date(minute: minute, calendar: calendar).formatted(date: .omitted, time: .shortened)
    }

    public static func date(minute: Int, calendar: Calendar = .current) -> Date {
        calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date()) ?? Date()
    }

    public static func minute(of date: Date, calendar: Calendar = .current) -> Int {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        return (components.hour ?? 0) * 60 + (components.minute ?? 0)
    }

}
