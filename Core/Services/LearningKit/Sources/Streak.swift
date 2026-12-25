public import Foundation
public import SQLiteData
public import WordModelKit

public enum Streak {

    /// Days in a row with at least one review, counting back from today, or from yesterday when today hasn't been
    /// practised yet: the day isn't over.
    public static func days(reviewedAt dates: [Date], now: Date = Date(), calendar: Calendar = .current) -> Int {
        let days = Set(dates.map { calendar.startOfDay(for: $0) })
        return Self.days(now: now, calendar: calendar, isPractised: days.contains)
    }

    /// The same for the reviews of `words`, asking the database about one day at a time: it reads the streak's days,
    /// not every review there ever was.
    public static func days(reviewing words: Where<Word>,
                            in db: Database,
                            now: Date = Date(),
                            calendar: Calendar = .current) throws -> Int {
        try Self.days(now: now, calendar: calendar) { day in
            guard let interval = calendar.dateInterval(of: .day, for: day), interval.start == day else {
                return false
            }

            let review = Review.where { review in
                review.reviewedAt.gte(Date.SecondsRepresentation(queryOutput: interval.start))
                    && review.reviewedAt.lt(Date.SecondsRepresentation(queryOutput: interval.end))
                    && words.where { $0.id.eq(review.wordID) }.exists()
            }
            return try review.select(\.id).limit(1).fetchOne(db) != nil
        }
    }

    private static func days(now: Date, calendar: Calendar, isPractised: (Date) throws -> Bool) rethrows -> Int {
        let today = calendar.startOfDay(for: now)
        var day = try isPractised(today) ? today : calendar.date(byAdding: .day, value: -1, to: today) ?? today
        var count = 0
        while try isPractised(day) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else {
                break
            }

            day = previous
        }
        return count
    }

}
