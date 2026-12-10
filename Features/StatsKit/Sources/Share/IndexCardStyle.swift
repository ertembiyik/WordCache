import SwiftUI
import WordModelKit

/// The period's words written on a ruled index card lying on a desk, with a second card under it.
struct IndexCardStyle: View {

    let card: StatsCard

    let label: String

    let count: Int

    let words: [Word]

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
                .frame(width: 296, height: 470)
                .rotationEffect(.degrees(5))
                .shadow(color: .black.opacity(0.18), radius: 10, y: 6)

            self.paperCard
                .rotationEffect(.degrees(-3))
                .shadow(color: .black.opacity(0.25), radius: 16, y: 10)
                .padding(.bottom, 24)

            Text(verbatim: "WordCache")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.92))
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, 30)
        }
    }

    private var paperCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(self.card.language.titleWithFlag)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    if let caption = self.card.caption {
                        Text(caption)
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .opacity(0.55)
                    }
                }

                Spacer(minLength: 0)

                VStack(alignment: .trailing, spacing: -2) {
                    Text(self.count, format: .number)
                        .font(.system(size: 40, weight: .heavy, design: .rounded))
                        .foregroundStyle(self.card.color)
                    Text(self.label)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .opacity(0.55)
                        .lineLimit(1)
                }
                .fixedSize()
            }
            .frame(minHeight: 92)

            Rectangle()
                .fill(Color(red: 0.86, green: 0.25, blue: 0.22).opacity(0.75))
                .frame(height: 2)

            ForEach(self.words) { word in
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(word.term)
                            .font(.system(size: 21, weight: .bold, design: .rounded))
                        Text(word.translation)
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .opacity(0.55)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity, minHeight: 55, alignment: .leading)

                    Rectangle()
                        .fill(Self.rule)
                        .frame(height: 1)
                }
            }
        }
        .foregroundStyle(Self.ink)
        .padding(.horizontal, 24)
        .padding(.bottom, 22)
        .frame(width: 300)
        .background(Self.paper, in: .rect(cornerRadius: 18))
        .environment(\.colorScheme, .light)
    }

}
