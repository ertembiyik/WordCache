import ComponentKit
import LearningKit
import SQLiteData
public import SwiftUI
import WordModelKit

/// Offers this week's cards after a practice session: only when the week has something worth sharing, and on one
/// session a day at most.
public struct ShareProgressButton: View {

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @Fetch private var response = StatisticsRequest.Value()

    /// The day the offer was last shown, as the start of that day.
    @AppStorage("share.lastOfferedDay") private var lastOfferedDay = 0.0

    /// Set once this summary has made the offer, so it stays while the summary is on screen.
    @State private var isOffering = false

    @State private var isSharing = false

    public init() { }

    public var body: some View {
        // A stack, not a group: it exists with nothing in it, so the task below runs before there's a button.
        VStack(spacing: 0) {
            if self.isOffering, !self.cards.isEmpty {
                Button {
                    self.isSharing = true
                } label: {
                    Label(StatsKitStrings.Statistics.Share.title, systemImage: "square.and.arrow.up")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundStyle(.primary)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 20)
                        .fixedSize()
                }
                .buttonStyle(.glass)
            }
        }
        .task(id: self.settings?.selectedLanguage) {
            await self.load()
        }
        .sheet(isPresented: self.$isSharing) {
            StatsShareView(cards: self.cards)
        }
    }

    private static var today: Double {
        Calendar.current.startOfDay(for: Date()).timeIntervalSinceReferenceDate
    }

    private var cards: [StatsCard] {
        guard let language = self.settings?.selectedLanguage else {
            return []
        }

        return StatsCard.cards(for: self.response, language: language, range: StatsKitStrings.Statistics.Range.week)
    }

    private func load() async {
        guard let language = self.settings?.selectedLanguage else {
            return
        }

        guard self.isOffering || self.lastOfferedDay != Self.today else {
            return
        }

        do {
            try await self.$response.load(StatisticsRequest(language: language, period: .week))
        } catch {
            return
        }

        let today = Self.today
        guard !self.cards.isEmpty, self.lastOfferedDay != today else {
            return
        }

        self.lastOfferedDay = today
        self.isOffering = true
    }

}
