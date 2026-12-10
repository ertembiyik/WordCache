import ComponentKit
import SwiftUI
import WordModelKit

/// The app's own look on black: the three stage colours as large tiles over a strip of the period's reviews.
struct TilesCardStyle: View {

    let card: StatsCard

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(self.card.language.titleWithFlag)
                .font(.system(size: 38, weight: .heavy, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(self.card.range)
                .font(.system(size: 17, weight: .medium, design: .rounded))
                .opacity(0.55)
                .padding(.top, 2)

            VStack(spacing: 10) {
                self.tile(StatsKitStrings.Statistics.Metric.added, self.card.added, Stage.new.color)
                self.tile(StatsKitStrings.Statistics.Metric.reviewed, self.card.reviewed, Stage.learning.color)
                self.tile(StatsKitStrings.Statistics.Metric.mastered, self.card.mastered, Stage.mastered.color)
            }
            .padding(.top, 26)

            self.activity
                .padding(.top, 26)

            Spacer(minLength: 0)

            HStack {
                Text(verbatim: "WordCache")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                Spacer()
                if let remembered = self.card.rememberedText {
                    HStack(spacing: 6) {
                        Text(StatsKitStrings.Statistics.AllTime.remembered)
                        Text(remembered)
                    }
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .opacity(0.55)
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 26)
        .padding(.top, 54)
        .padding(.bottom, 32)
        .background(.black)
        .environment(\.colorScheme, .dark)
    }

    private func tile(_ title: String, _ count: Int, _ color: Color) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(count, format: .number)
                .font(.system(size: 50, weight: .heavy, design: .rounded))
            Spacer(minLength: 8)
            Text(title)
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .foregroundStyle(.black)
        .padding(.horizontal, 22)
        .frame(height: 92)
        .background(color, in: .rect(cornerRadius: 26))
    }

    /// One bar for each day or month; a period with no reviews still shows its dots.
    private var activity: some View {
        let peak = max(self.card.activity.max() ?? 0, 1)
        return HStack(alignment: .bottom, spacing: self.card.activity.count > 14 ? 3 : 8) {
            ForEach(Array(self.card.activity.enumerated()), id: \.offset) { _, count in
                Capsule()
                    .fill(.white.opacity(count > 0 ? 0.9 : 0.25))
                    .frame(height: 6 + 54 * CGFloat(count) / CGFloat(peak))
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 60, alignment: .bottom)
    }

}
