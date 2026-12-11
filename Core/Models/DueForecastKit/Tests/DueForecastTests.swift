import CustomDump
import Foundation
import Testing
@testable import DueForecastKit

@Suite(.timeLimit(.minutes(1)))
struct DueForecastTests {

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }

    /// 10:00 UTC on a day that starts at a multiple of 86 400 seconds.
    private let now = Date(timeIntervalSince1970: 1_800_000_000 - 1_800_000_000.truncatingRemainder(dividingBy: 86_400) + 36_000)

    private func hours(_ hours: Double) -> Date {
        self.now.addingTimeInterval(hours * 3_600)
    }

    @Test
    func `Counts what is due now and each time another word comes due`() {
        let forecast = DueForecast(
            dueDates: [self.hours(-5), self.hours(-1), self.hours(2), self.hours(30)],
            unstudiedCount: 0,
            newWordsPerDay: 10,
            introducedToday: 0,
            now: self.now,
            calendar: self.calendar,
        )
        expectNoDifference(forecast.points, [
            DueForecast.Point(date: self.now, count: 2),
            DueForecast.Point(date: self.hours(2), count: 3),
            DueForecast.Point(date: self.hours(30), count: 4),
        ])
        expectNoDifference(forecast.count(at: self.hours(1)), 2)
        expectNoDifference(forecast.count(at: self.hours(3)), 3)
        expectNoDifference(forecast.count(at: self.hours(-1)), 2)
        expectNoDifference(forecast.nextReview(after: self.now), self.hours(2))
        expectNoDifference(forecast.nextReview(after: self.hours(40)), nil)
    }

    @Test
    func `New words count within today's allowance, which is whole again at midnight`() {
        let forecast = DueForecast(
            dueDates: [],
            unstudiedCount: 8,
            newWordsPerDay: 5,
            introducedToday: 3,
            now: self.now,
            calendar: self.calendar,
        )
        expectNoDifference(forecast.points, [
            DueForecast.Point(date: self.now, count: 2),
            DueForecast.Point(date: self.hours(14), count: 5),
        ])
    }

    @Test
    func `Reviews falling due minutes apart share a quarter hour, and those past the week are left out`() {
        let forecast = DueForecast(
            dueDates: [self.hours(1.02), self.hours(1.1), self.hours(1.2), self.hours(24 * 8)],
            unstudiedCount: 0,
            newWordsPerDay: 0,
            introducedToday: 0,
            now: self.now,
            calendar: self.calendar,
        )
        expectNoDifference(forecast.points, [
            DueForecast.Point(date: self.now, count: 0),
            DueForecast.Point(date: self.hours(1.25), count: 3),
        ])
    }

    @Test
    func `A forecast survives the file it is handed over in`() throws {
        let forecast = DueForecast(
            dueDates: [self.hours(2)],
            unstudiedCount: 1,
            newWordsPerDay: 1,
            introducedToday: 0,
            now: self.now,
            calendar: self.calendar,
        )
        let decoded = try JSONDecoder().decode(DueForecast.self, from: JSONEncoder().encode(forecast))
        expectNoDifference(decoded, forecast)
    }

}
