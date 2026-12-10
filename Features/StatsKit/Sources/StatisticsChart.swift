import Charts
import LearningKit
import SwiftUI

/// One bar per day, or per month over a year.
struct StatisticsChart: View {

    let statistics: Statistics

    let metric: Statistics.Metric

    var body: some View {
        let buckets = self.statistics.buckets(self.metric)
        let unit = self.statistics.period.bucket
        Chart(buckets) { bucket in
            BarMark(
                x: .value(StatsKitStrings.Statistics.Chart.date, bucket.start, unit: unit),
                y: .value(self.metric.title, bucket.count),
            )
            .foregroundStyle(self.metric.color)
            .cornerRadius(4)
        }
        .chartXAxis {
            switch self.statistics.period {
            case .week:
                AxisMarks(values: .stride(by: .day)) {
                    AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
                }

            case .month:
                AxisMarks(values: .stride(by: .day, count: 7)) {
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                }

            case .year:
                AxisMarks(values: .stride(by: .month)) {
                    AxisValueLabel(format: .dateTime.month(.narrow), centered: true)
                }
            }
        }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) {
                AxisGridLine(stroke: StrokeStyle(lineWidth: 1, dash: [1, 5]))
                AxisValueLabel()
            }
        }
        // An empty period still draws its grid.
        .chartYScale(domain: 0...max(buckets.map(\.count).max() ?? 0, 4))
        .frame(height: 220)
    }

}
