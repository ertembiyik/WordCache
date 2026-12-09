public import Foundation

/// What happened in a period, counted per day (or per month over a year) for the selected language.
public struct Statistics: Equatable, Sendable {

    public enum Period: CaseIterable, Hashable, Sendable {
        case week
        case month
        case year

        /// The first moment the period covers: it ends with today (or with this month, over a year).
        public func start(now: Date, calendar: Calendar) -> Date {
            let today = calendar.startOfDay(for: now)
            switch self {
            case .week:
                return calendar.date(byAdding: .day, value: -6, to: today) ?? today

            case .month:
                return calendar.date(byAdding: .day, value: -29, to: today) ?? today

            case .year:
                let month = calendar.dateInterval(of: .month, for: now)?.start ?? today
                return calendar.date(byAdding: .month, value: -11, to: month) ?? month
            }
        }

        public var bucket: Calendar.Component {
            self == .year ? .month : .day
        }
    }

    public enum Metric: CaseIterable, Hashable, Sendable {
        case added
        case reviewed
        case mastered
    }

    public struct Bucket: Identifiable, Equatable, Sendable {

        public let start: Date

        public var count: Int

        public var id: Date {
            self.start
        }

    }

    public let period: Period

    private let buckets: [Metric: [Bucket]]

    public init(period: Period = .week, dates: [Metric: [Date]] = [:], now: Date = Date(), calendar: Calendar = .current) {
        let start = period.start(now: now, calendar: calendar)
        var starts = [Date]()
        var bucketStart = start
        while bucketStart <= now {
            starts.append(bucketStart)
            guard let next = calendar.date(byAdding: period.bucket, value: 1, to: bucketStart) else {
                break
            }

            bucketStart = next
        }

        self.period = period
        self.buckets = Dictionary(uniqueKeysWithValues: Metric.allCases.map { metric in
            var counts = [Date: Int]()
            for date in dates[metric] ?? [] where date >= start && date <= now {
                counts[calendar.dateInterval(of: period.bucket, for: date)?.start ?? date, default: 0] += 1
            }
            return (metric, starts.map { Bucket(start: $0, count: counts[$0] ?? 0) })
        })
    }

    public func buckets(_ metric: Metric) -> [Bucket] {
        self.buckets[metric] ?? []
    }

    public func total(_ metric: Metric) -> Int {
        self.buckets(metric).reduce(0) { $0 + $1.count }
    }

}
