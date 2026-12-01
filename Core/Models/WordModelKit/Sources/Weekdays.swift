public import SQLiteData

/// Days of the week as `Calendar` numbers them (Sunday is 1), stored as a bitmask.
public struct Weekdays: OptionSet, Hashable, Sendable, QueryBindable {

    public static let all = Weekdays(rawValue: 0b111_1111)

    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public init(weekday: Int) {
        self.init(rawValue: 1 << (weekday - 1))
    }

    public func contains(weekday: Int) -> Bool {
        self.contains(Weekdays(weekday: weekday))
    }

    /// `Calendar` weekday numbers in the set, ascending.
    public var weekdays: [Int] {
        (1...7).filter { self.contains(weekday: $0) }
    }

}
