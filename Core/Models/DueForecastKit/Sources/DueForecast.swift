public import Foundation

/// How many words wait for review, now and each time that changes over the coming week, assuming nothing is reviewed meanwhile.
public struct DueForecast: Codable, Equatable, Sendable {

    public struct Point: Codable, Equatable, Sendable {

        public let date: Date

        public let count: Int

        public init(date: Date, count: Int) {
            self.date = date
            self.count = count
        }

    }

    public static let horizonDays = 7

    /// WidgetKit asks for timeline entries at least five minutes apart; reviews falling due are grouped by quarter hour.
    static let step: TimeInterval = 15 * 60

    /// A week of quarter hours is 672 points at most; a timeline this long reloads sooner instead.
    static let maximumPoints = 96

    /// In date order; the first is when the forecast was made.
    public let points: [Point]

    public init(points: [Point] = []) {
        self.points = points
    }

    /// `dueDates` are the next reviews of studied words; `unstudiedCount` words wait to be introduced, `newWordsPerDay`
    /// a day, of which `introducedToday` are used up.
    public init(dueDates: [Date],
                unstudiedCount: Int,
                newWordsPerDay: Int,
                introducedToday: Int,
                now: Date,
                calendar: Calendar = .current) {
        let startOfToday = calendar.startOfDay(for: now)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: startOfToday) ?? now.addingTimeInterval(86_400)
        let horizon = calendar.date(byAdding: .day, value: Self.horizonDays, to: now) ?? now.addingTimeInterval(7 * 86_400)
        let newToday = min(unstudiedCount, max(newWordsPerDay - introducedToday, 0))
        let newLater = min(unstudiedCount, newWordsPerDay)

        let changes = dueDates
            .filter { $0 > now && $0 <= horizon }
            .map { Date(timeIntervalSinceReferenceDate: ($0.timeIntervalSinceReferenceDate / Self.step).rounded(.up) * Self.step)
            }
        let moments = Set(changes + [tomorrow]).sorted()

        var points = [Point(date: now, count: dueDates.count { $0 <= now } + newToday)]
        for moment in moments {
            let count = dueDates.count { $0 <= moment } + (moment < tomorrow ? newToday : newLater)
            if count != points.last?.count {
                points.append(Point(date: moment, count: count))
            }
        }
        self.points = Array(points.prefix(Self.maximumPoints))
    }

    /// The count the forecast holds for `date`; before its first point, that point's count.
    public func count(at date: Date) -> Int {
        (self.points.last { $0.date <= date } ?? self.points.first)?.count ?? 0
    }

    /// When the next word comes due after `date`, if the week ahead has one.
    public func nextReview(after date: Date) -> Date? {
        let count = self.count(at: date)
        return self.points.first { $0.date > date && $0.count > count }?.date
    }

}
