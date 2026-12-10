import ComponentKit
import SwiftUI
import WordModelKit

/// The numbers written on a ruled index card lying on a desk, with a second card under it.
struct IndexCardStyle: View {

    let card: StatsCard

    private static let paper = Color(red: 0.99, green: 0.97, blue: 0.91)

    private static let ink = Color(red: 0.17, green: 0.16, blue: 0.2)

    private static let rule = Color(red: 0.45, green: 0.62, blue: 0.86).opacity(0.45)

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.86, green: 0.7, blue: 0.5), Color(red: 0.66, green: 0.47, blue: 0.3)],
                startPoint: .top,
                endPoint: .bottom,
            )

            RoundedRectangle(cornerRadius: 18)
                .fill(Self.paper.mix(with: .black, by: 0.06))
                .frame(width: 296, height: 430)
                .rotationEffect(.degrees(5))
                .shadow(color: .black.opacity(0.18), radius: 10, y: 6)

            self.paperCard
                .rotationEffect(.degrees(-3))
                .shadow(color: .black.opacity(0.25), radius: 16, y: 10)

            Text(verbatim: "WordCache")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.92))
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, 34)
        }
    }

    private var paperCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text(self.card.language.titleWithFlag)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(self.card.range)
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .opacity(0.55)
            }
            .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)

            Rectangle()
                .fill(Color(red: 0.86, green: 0.25, blue: 0.22).opacity(0.75))
                .frame(height: 2)

            self.row(StatsKitStrings.Statistics.Metric.added, self.card.added.formatted(), Stage.new.color)
            self.row(StatsKitStrings.Statistics.Metric.reviewed, self.card.reviewed.formatted(), Stage.learning.color)
            self.row(StatsKitStrings.Statistics.Metric.mastered, self.card.mastered.formatted(), Stage.mastered.color)
            self.row(StatsKitStrings.Statistics.AllTime.words, self.card.words.formatted(), Self.ink)
            if let remembered = self.card.rememberedText {
                self.row(StatsKitStrings.Statistics.AllTime.remembered, remembered, Self.ink)
            }
        }
        .foregroundStyle(Self.ink)
        .padding(.horizontal, 24)
        .padding(.bottom, 22)
        .frame(width: 300)
        .background(Self.paper, in: .rect(cornerRadius: 18))
        .environment(\.colorScheme, .light)
    }

    private func row(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 19, weight: .medium, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 8)
                Text(value)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(color)
            }
            .frame(height: 59)

            Rectangle()
                .fill(Self.rule)
                .frame(height: 1)
        }
    }

}
