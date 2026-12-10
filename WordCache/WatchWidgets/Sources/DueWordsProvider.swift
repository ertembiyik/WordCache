import DueForecastKit
import Foundation
import OSLog
import WidgetKit

/// Turns the forecast the Watch app saved into a timeline: an entry each time the count changes.
struct DueWordsProvider: TimelineProvider {

    func placeholder(in _: Context) -> DueWordsEntry {
        DueWordsEntry(date: Date(), count: 12)
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (DueWordsEntry) -> Void) {
        completion(context.isPreview
            ? self.placeholder(in: context)
            : self.entries(from: Date()).first ?? self.placeholder(in: context))
    }

    func getTimeline(in _: Context, completion: @escaping @Sendable (Timeline<DueWordsEntry>) -> Void) {
        completion(Timeline(entries: self.entries(from: Date()), policy: .atEnd))
    }

    private func entries(from now: Date) -> [DueWordsEntry] {
        let forecast: DueForecast?
        do {
            forecast = try DueForecastStore().load()
        } catch {
            Logger(subsystem: "com.ertembiyik.WordCache", category: "complication")
                .error("Couldn't read the forecast: \(error, privacy: .public)")
            forecast = nil
        }
        guard let forecast else {
            return [DueWordsEntry(date: now, count: nil)]
        }

        let dates = [now] + forecast.points.map(\.date).filter { $0 > now }
        return dates.map { date in
            DueWordsEntry(date: date, count: forecast.count(at: date), nextReviewAt: forecast.nextReview(after: date))
        }
    }

}
