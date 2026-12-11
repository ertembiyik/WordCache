import Charts
import ComponentKit
import LearningKit
import SQLiteData
public import SwiftUI
import WordModelKit

private struct StatisticsTaskID: Hashable {
    let language: Locale.Language?
    let period: Statistics.Period
}

/// What was added, reviewed and mastered in the selected language over a week, a month or a year. A page for a navigation stack.
public struct StatisticsView: View {

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @Fetch private var response = StatisticsRequest.Value()

    @State private var period = Statistics.Period.week

    @State private var metric = Statistics.Metric.mastered

    @State private var error: any Error?

    @State private var isSharing = false

    @State private var isShowingShareHint = false

    public init() { }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Picker(StatsKitStrings.Statistics.Period.label, selection: self.$period) {
                    ForEach(Statistics.Period.allCases, id: \.self) { period in
                        Text(period.title)
                    }
                }
                .pickerStyle(.segmented)
                #if os(macOS)
                .labelsHidden()
                #endif

                HStack(spacing: 8) {
                    ForEach(Statistics.Metric.allCases, id: \.self) { metric in
                        CountTile(
                            count: self.response.statistics.total(metric),
                            title: metric.title,
                            color: metric.color,
                            isSelected: self.metric == metric,
                        ) {
                            withAnimation(.snappy) {
                                self.metric = metric
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 16) {
                    Text(self.period.range)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)

                    StatisticsChart(statistics: self.response.statistics, metric: self.metric)
                }

                AllTimeSection(response: self.response)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .softEdges()
        .navigationTitle(StatsKitStrings.Statistics.title)
        .inlineNavigationTitle()
        .toolbar {
            ToolbarItem(placement: .barTrailing) {
                // With nothing worth sharing the button stays, dimmed, and says what it's waiting for.
                Button(StatsKitStrings.Statistics.Share.title, systemImage: "square.and.arrow.up") {
                    if self.cards.isEmpty {
                        self.isShowingShareHint = true
                    } else {
                        self.isSharing = true
                    }
                }
                .opacity(self.cards.isEmpty ? 0.35 : 1)
                .popover(isPresented: self.$isShowingShareHint) {
                    Text(StatsKitStrings.Statistics.Share.hint)
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(16)
                        .frame(width: 260)
                        .presentationCompactAdaptation(.popover)
                }
            }
        }
        .sheet(isPresented: self.$isSharing) {
            StatsShareView(cards: self.cards)
        }
        .task(id: StatisticsTaskID(language: self.settings?.selectedLanguage, period: self.period)) {
            await self.load()
        }
        .errorAlert(self.$error)
    }

    private var cards: [StatsCard] {
        guard let language = self.settings?.selectedLanguage else {
            return []
        }

        return StatsCard.cards(for: self.response, language: language, range: self.period.range)
    }

    private func load() async {
        guard let language = self.settings?.selectedLanguage else {
            return
        }

        do {
            try await self.$response.load(StatisticsRequest(language: language, period: self.period), animation: .default)
        } catch {
            self.error = error
        }
    }

}

private struct AllTimeSection: View {

    let response: StatisticsRequest.Value

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(StatsKitStrings.Statistics.AllTime.header)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .padding(.bottom, 4)

            self.row(StatsKitStrings.Statistics.AllTime.words, self.response.wordCount.formatted())
            DashedDivider()
            self.row(StatsKitStrings.Statistics.AllTime.mastered, self.response.masteredCount.formatted())
            DashedDivider()
            self.row(StatsKitStrings.Statistics.AllTime.reviews, self.response.reviewCount.formatted())
            if self.response.reviewCount > 0 {
                DashedDivider()
                self.row(
                    StatsKitStrings.Statistics.AllTime.remembered,
                    (Double(self.response.rememberedCount) / Double(self.response.reviewCount))
                        .formatted(.percent.precision(.fractionLength(0))),
                )
            }
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        LabeledContent(title) {
            Text(value)
                .font(.system(.body, design: .rounded, weight: .semibold))
                .foregroundStyle(.primary)
                .contentTransition(.numericText())
        }
        .padding(.vertical, 14)
    }

}

extension Statistics.Period {

    fileprivate var title: String {
        switch self {
        case .week:
            StatsKitStrings.Statistics.Period.week
        case .month:
            StatsKitStrings.Statistics.Period.month
        case .year:
            StatsKitStrings.Statistics.Period.year
        }
    }

    fileprivate var range: String {
        switch self {
        case .week:
            StatsKitStrings.Statistics.Range.week
        case .month:
            StatsKitStrings.Statistics.Range.month
        case .year:
            StatsKitStrings.Statistics.Range.year
        }
    }

}

extension Statistics.Metric {

    var title: String {
        switch self {
        case .added:
            StatsKitStrings.Statistics.Metric.added
        case .reviewed:
            StatsKitStrings.Statistics.Metric.reviewed
        case .mastered:
            StatsKitStrings.Statistics.Metric.mastered
        }
    }

    /// The colours of the stages the metric moves a word through: added is new, a review is learning, mastered is mastered.
    var color: Color {
        switch self {
        case .added:
            Stage.new.color
        case .reviewed:
            Stage.learning.color
        case .mastered:
            Stage.mastered.color
        }
    }

}
