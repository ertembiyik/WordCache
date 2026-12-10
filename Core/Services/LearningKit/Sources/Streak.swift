public import Foundation

public enum Streak {

    /// Days in a row with at least one review, counting back from today, or from yesterday when today hasn't been
    /// practised yet: the day isn't over.
    public static func days(reviewedAt dates: [Date], now: Date = Date(), calendar: Calendar = .current) -> Int {
        let days = Set(dates.map { calendar.startOfDay(for: $0) })
        let today = calendar.startOfDay(for: now)
        var day = days.contains(today) ? today : calendar.date(byAdding: .day, value: -1, to: today) ?? today
        var count = 0
        while days.contains(day) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else {
                break
            }

            day = previous
        }
        return count
    }

}
